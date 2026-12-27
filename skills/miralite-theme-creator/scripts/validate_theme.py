#!/usr/bin/env python3
"""Validate MiraLite theme.json files against schema, security, and WCAG contrast rules."""

import argparse
import json
import re
import sys
from pathlib import Path

VALID_ID = re.compile(r"^[a-z0-9_-]{1,64}$")
FRAME_STYLES = {
    "reticle_hairline",
    "soft_card",
    "double_bezel",
    "brutalist_rule",
    "ryzone_hex",
    "liquid_chrome",
    "minimal_flat",
}
BAR_STYLES = {"segmented", "smooth_solid", "thin_rail"}
INDICATOR_STYLES = {"square_led", "round_dot", "pill_bar"}
CLOCK_FONTS = {"mono", "ryzone_display", "liquid_chrome", "bold_minimal"}
THEME_ANIMATIONS = {"none", "ryzone_pulse", "liquid_sheen"}
RGB_FIELDS = [
    "void_bg",
    "grid_line",
    "tick_mark",
    "seg_off",
    "trace_bg",
    "text_primary",
    "text_secondary",
    "text_muted",
    "accent",
    "accent_secondary",
    "warning",
    "danger",
]


def rel_luma(rgb):
    def chan(v):
        s = v / 255.0
        return s / 12.92 if s <= 0.03928 else ((s + 0.055) / 1.055) ** 2.4

    r, g, b = rgb
    return 0.2126 * chan(r) + 0.7152 * chan(g) + 0.0722 * chan(b)


def contrast_ratio(c1, c2):
    l1, l2 = rel_luma(c1), rel_luma(c2)
    hi, lo = max(l1, l2), min(l1, l2)
    return (hi + 0.05) / (lo + 0.05)


def blend_over(fg_rgba, bg_rgb):
    a = fg_rgba[3] / 255.0
    return [round(fg_rgba[i] * a + bg_rgb[i] * (1.0 - a)) for i in range(3)]


def is_u8_list(val, n):
    return isinstance(val, list) and len(val) == n and all(isinstance(x, int) and 0 <= x <= 255 for x in val)


def is_safe_rel_path(p):
    if not isinstance(p, str) or not p.strip():
        return False
    if "\\" in p or ".." in p or p.startswith("/") or p.startswith("http://") or p.startswith("https://"):
        return False
    return True


def validate_theme(theme_path: Path, registry_path: Path | None):
    errors = []
    warnings = []

    try:
        data = json.loads(theme_path.read_text(encoding="utf-8"))
    except Exception as exc:
        return [f"Invalid JSON in {theme_path}: {exc}"], warnings

    tid = data.get("id", "")
    if not isinstance(tid, str) or not VALID_ID.match(tid):
        errors.append(f"Invalid id '{tid}': must match ^[a-z0-9_-]{{1,64}}$")

    for req in ("name", "author", "version", "description"):
        if not isinstance(data.get(req), str) or not data[req].strip():
            errors.append(f"Missing or empty '{req}'")

    de = (data.get("i18n") or {}).get("de") or {}
    if not de.get("description"):
        warnings.append("Missing i18n.de.description (German UI will fall back to English)")

    for pfield in ("preview", "theme_file"):
        pval = data.get(pfield, "")
        if not is_safe_rel_path(pval):
            errors.append(f"Unsafe or missing relative path in '{pfield}': '{pval}'")

    if data.get("background_gif") is not None:
        if not is_safe_rel_path(data["background_gif"]):
            errors.append(f"Unsafe relative path in 'background_gif': '{data['background_gif']}'")

    style = data.get("style")
    if not isinstance(style, dict):
        errors.append("Missing 'style' object")
        return errors, warnings

    for field in RGB_FIELDS:
        if not is_u8_list(style.get(field), 3):
            errors.append(f"style.{field} must be [R, G, B] ints in 0..255")

    if not is_u8_list(style.get("panel_bg"), 4):
        errors.append("style.panel_bg must be [R, G, B, A] ints in 0..255")

    if style.get("frame_style") not in FRAME_STYLES:
        errors.append(f"style.frame_style must be one of {sorted(FRAME_STYLES)}")
    if style.get("bar_style") not in BAR_STYLES:
        errors.append(f"style.bar_style must be one of {sorted(BAR_STYLES)}")
    if style.get("indicator_style") not in INDICATOR_STYLES:
        errors.append(f"style.indicator_style must be one of {sorted(INDICATOR_STYLES)}")

    cr = style.get("corner_radius", 0.0)
    cg = style.get("cell_gap", 0.0)
    if not isinstance(cr, (int, float)) or not (0.0 <= cr <= 14.0):
        errors.append("style.corner_radius must be in 0.0..14.0")
    if not isinstance(cg, (int, float)) or not (0.0 <= cg <= 12.0):
        errors.append("style.cell_gap must be in 0.0..12.0")

    if "clock_font" in style and style["clock_font"] not in CLOCK_FONTS:
        errors.append(f"style.clock_font must be one of {sorted(CLOCK_FONTS)}")
    if "animation" in style and style["animation"] not in THEME_ANIMATIONS:
        errors.append(f"style.animation must be one of {sorted(THEME_ANIMATIONS)}")
    if "body_bold" in style and not isinstance(style["body_bold"], bool):
        errors.append("style.body_bold must be a boolean")
    fs = style.get("font_scale", 1.0)
    ps = style.get("padding_scale", 1.0)
    if not isinstance(fs, (int, float)) or not (0.85 <= fs <= 1.35):
        errors.append("style.font_scale must be in 0.85..1.35")
    if not isinstance(ps, (int, float)) or not (0.42 <= ps <= 1.30):
        errors.append("style.padding_scale must be in 0.42..1.30")

    if not errors:
        # Mode consistency with MiraLite's is_light() threshold (> 130.0)
        void = style["void_bg"]
        is_light = (0.2126 * void[0] + 0.7152 * void[1] + 0.0722 * void[2]) > 130.0
        expected_mode = "light" if is_light else "dark"
        if data.get("mode") != expected_mode:
            errors.append(f"mode is '{data.get('mode')}' but void_bg luminance implies '{expected_mode}'")

        # Effective widget surface for contrast verification
        if style["frame_style"] == "reticle_hairline":
            surface = void
        else:
            surface = blend_over(style["panel_bg"], void)
            min_alpha = 180 if style["frame_style"] == "ryzone_hex" else 210
            if style["panel_bg"][3] < min_alpha:
                warnings.append(f"panel_bg alpha < {min_alpha} may hurt legibility over custom wallpapers")

        c_primary = contrast_ratio(style["text_primary"], surface)
        c_secondary = contrast_ratio(style["text_secondary"], surface)
        c_accent = contrast_ratio(style["accent"], surface)

        if c_primary < 7.0:
            errors.append(f"text_primary contrast {c_primary:.2f}:1 is below 7.0:1 (AAA)")
        if c_secondary < 4.5:
            errors.append(f"text_secondary contrast {c_secondary:.2f}:1 is below 4.5:1 (AA)")
        if c_accent < 3.5:
            errors.append(f"accent contrast {c_accent:.2f}:1 is below 3.5:1")

    if registry_path and registry_path.is_file():
        reg = json.loads(registry_path.read_text(encoding="utf-8"))
        matches = [t for t in reg.get("themes", []) if t.get("id") == tid]
        if not matches:
            errors.append(f"Theme id '{tid}' not registered in {registry_path}")
        elif matches[0] != data:
            errors.append(f"Entry in {registry_path} differs from {theme_path}")

        preview_file = registry_path.parent / data.get("preview", "")
        if not preview_file.is_file():
            errors.append(f"Preview image missing: {preview_file}")
        elif preview_file.stat().st_size > 8 * 1024 * 1024:
            errors.append(f"Preview image exceeds 8 MiB limit: {preview_file}")

        if data.get("background_gif"):
            bg_file = registry_path.parent / data["background_gif"]
            if not bg_file.is_file():
                errors.append(f"Background GIF missing: {bg_file}")
            elif bg_file.stat().st_size > 8 * 1024 * 1024:
                errors.append(f"Background GIF exceeds 8 MiB limit: {bg_file}")

    return errors, warnings


def main():
    parser = argparse.ArgumentParser(description="Validate a MiraLite theme.json file.")
    parser.add_argument("theme_json", type=Path, help="Path to themes/<id>/theme.json")
    parser.add_argument("--registry", type=Path, default=None, help="Optional path to themes.json")
    args = parser.parse_args()

    errors, warnings = validate_theme(args.theme_json, args.registry)
    for w in warnings:
        print(f"WARN: {w}")
    for e in errors:
        print(f"ERROR: {e}")

    if errors:
        sys.exit(1)
    print(f"OK: {args.theme_json} passed all MiraLite theme checks.")


if __name__ == "__main__":
    main()
