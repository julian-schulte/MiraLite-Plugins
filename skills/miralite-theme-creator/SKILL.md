---
name: miralite-theme-creator
description: Create, validate, preview, and package custom display themes for MiraLite (Mirabox D69 / D69SE USB-HID desk display) compatible with the MiraLite-Plugins registry. Use whenever the user asks to design a new MiraLite theme, customize D69 widget colors/frames/bars, author theme.json or themes.json entries, check contrast for a D69 OLED display, or prepare a theme Pull Request for MiraLite-Plugins.
allowed-tools: read_file, write_file, edit_file, run_command
---

# MiraLite Theme Creator

Design and validate custom display themes for **MiraLite** (`1280×480` landscape / `480×1280` portrait Mirabox D69 / D69SE hardware panels) targeting the [`MiraLite-Plugins`](https://github.com/julian-schulte/MiraLite-Plugins) repository.

MiraLite themes change **visual style only**—widget placement, grid geometry, and data stay identical.

---

## 1. Design Mindset (Before Picking RGB Values)

Before choosing any colors, decide the physical viewing environment and structural grammar:

1. **Lighting context**:
   - *Dark OLED desk / night*: deep low-luma `void_bg` (`#060709`–`#141820`) to eliminate backlight haze.
   - *Evening / zero blue light*: warm charcoal + amber/red phosphor spectrum.
   - *Sunlit / daylight desk*: warm off-white paper (`#F3F2EE`) + near-black ink (`#141413`) to defeat glossy screen glare.
2. **Structural grammar** (pair intentionally—never mix randomly):
   - *Hardware instrument*: `reticle_hairline` or `double_bezel` + `segmented` bars + `square_led`/`pill_bar` + `corner_radius: 0..2`, `cell_gap: 0..4`.
   - *Calm studio HUD*: `soft_card` + `smooth_solid` bars + `round_dot`/`pill_bar` + `corner_radius: 8..12`, `cell_gap: 6..10`.
   - *Editorial / architectural*: `brutalist_rule` + `thin_rail` + `square_led` + `corner_radius: 0`, `cell_gap: 0`.
3. **Typography & hardware legibility**:
   - MiraLite streams frames to the D69SE as **Baseline 4:2:0 JPEG** (`Space Grotesk` + `JetBrains Mono`).
   - 4:2:0 chroma subsampling blurs thin, hyper-saturated red/blue strokes on dark backgrounds. Keep primary numerals (`text_primary`) near-achromatic high-luma (dark mode) or deep ink (light mode), and reserve saturated hues for `accent`, `warning`, and `danger`.

---

## 2. Exact `ThemeStyle` Schema & Non-Obvious Renderer Rules

Every theme lives in `themes/<id>/theme.json` and is indexed in root `themes.json`.

### Required Files
```text
themes/<id>/
├── theme.json      # ThemeEntry metadata + style object
└── preview.png     # 1280×480 PNG rendered on MiraLite's Overview page
```

### Exact `theme.json` Structure
```json
{
  "id": "my-theme-id",
  "name": "My Theme",
  "author": "YourGitHubHandle",
  "version": "1.0.0",
  "mode": "dark",
  "description": "Concise 1-sentence English description.",
  "i18n": {
    "de": {
      "name": "Mein Theme",
      "description": "Kurze deutsche Beschreibung in einem Satz."
    }
  },
  "preview": "themes/my-theme-id/preview.png",
  "theme_file": "themes/my-theme-id/theme.json",
  "style": {
    "void_bg": [10, 12, 16],
    "panel_bg": [18, 22, 30, 240],
    "grid_line": [38, 46, 62],
    "tick_mark": [82, 98, 128],
    "seg_off": [28, 34, 46],
    "trace_bg": [14, 17, 24],
    "text_primary": [240, 244, 248],
    "text_secondary": [152, 164, 182],
    "text_muted": [102, 114, 134],
    "accent": [46, 230, 166],
    "accent_secondary": [168, 200, 236],
    "warning": [242, 169, 59],
    "danger": [240, 72, 72],
    "frame_style": "soft_card",
    "bar_style": "smooth_solid",
    "indicator_style": "round_dot",
    "corner_radius": 8.0,
    "cell_gap": 6.0
  }
}
```

### Critical Renderer & Security Behaviors (Easy to Miss!)

| Rule / Field | Exact MiraLite Behavior |
|---|---|
| `id` | Strictly `^[a-z0-9_-]{1,64}$`. Any uppercase, space, `/` or `..` is rejected by MiraLite's security validator. |
| `mode` vs `void_bg` | MiraLite classifies Light vs Dark via `0.2126*R + 0.7152*G + 0.0722*B > 130.0` on `void_bg`. Keep `mode` (`"dark"` / `"light"`) consistent with `void_bg` luminance. |
| `panel_bg` (RGBA `[R,G,B,A]`) | `soft_card`, `double_bezel`, and `brutalist_rule` **always** paint `panel_bg` inside every non-image widget. `reticle_hairline` only paints `panel_bg` when a custom background image/GIF is active (otherwise `void_bg` shows through). |
| `frame_style` | Exact enum values: `"reticle_hairline"`, `"soft_card"`, `"double_bezel"`, `"brutalist_rule"`, `"ryzone_hex"` (translucent carbon glass + pulsing L-brackets + top neon rail), `"liquid_chrome"` (brushed titanium gradient + animated diagonal chrome sheen), `"minimal_flat"` (zero-noise hairline dividers). |
| `clock_font` (optional) | `"mono"` (default JetBrains Mono), `"ryzone_display"` (Chakra Petch Bold), `"liquid_chrome"` (Audiowide futuristic), `"bold_minimal"` (Archivo Black ultra-chunky). |
| `animation` (optional) | `"none"` (default), `"ryzone_pulse"` (pulsing neon brackets & traveling rail comets), `"liquid_sheen"` (sweeping diagonal chrome reflection). |
| `body_bold`, `font_scale`, `padding_scale` (optional) | `body_bold: bool`, `font_scale: 0.85..=1.35`, `padding_scale: 0.42..=1.30` for high-legibility / dense layouts. |
| `background_gif` (optional) | Relative path to a bundled animated GIF (`themes/<id>/background.gif`, max `8 MiB`) auto-installed & auto-applied when the theme is active (unless the user picks a custom wallpaper). |
| `tick_mark` | In `reticle_hairline`: 8px corner reticles + idle carousel ticks. In `double_bezel`: inner 3px inset hairline (at alpha 110). In **`brutalist_rule`**: **3px bold top accent rule across every widget**—use strong ink/accent here, not pale gray! |
| `bar_style` | Exact enum values: `"segmented"` (discrete LED blocks), `"smooth_solid"` (rounded pill bars), `"thin_rail"` (4px editorial rail with vertical end-tick). |
| `indicator_style` | Exact enum values: `"square_led"`, `"round_dot"`, `"pill_bar"`. |
| `corner_radius` & `cell_gap` | `cell_gap` clamps to `0.0..=12.0` (split evenly per cell). `corner_radius` (`0.0..=14.0`) only rounds panels/borders on `soft_card`; set `0.0` for `reticle_hairline` and `brutalist_rule`. |
| Asset paths (`preview`, `theme_file`) | Must be relative forward-slash paths inside `MiraLite-Plugins` (no `..`, no backslashes, no third-party URLs—MiraLite blocks untrusted hosts and HTTP). Max sizes: `2 MiB` JSON, `8 MiB` PNG. |

---

## 3. Workflow: Create, Validate & Submit

1. **Draft the theme** in `themes/<id>/theme.json` and add the same entry object to the `themes` array in root `themes.json`.
2. **Validate contrast, enums, paths & sync** (MANDATORY before committing):
   ```bash
   python scripts/validate_theme.py themes/<id>/theme.json --registry themes.json
   ```
   Fix every reported error (especially WCAG contrast: `text_primary >= 7.0:1`, `text_secondary >= 4.5:1`, `accent >= 3.5:1` against effective widget surface).
3. **Generate a real `1280×480` preview PNG** (`themes/<id>/preview.png`):
   - **Preferred (exact pixels):** Copy `themes/<id>/theme.json` into `%APPDATA%\miralite\themes\<id>\theme.json` (macOS: `~/Library/Application Support/miralite/themes/<id>/theme.json`), select it in MiraLite with Demo Mode enabled, or run MiraLite's `--render-theme-previews <dir>` after adding it locally.
   - **Fallback (without Rust/MiraLite installed):** Render a clean `1280×480` mockup using exact theme colors, `frame_style`, `bar_style`, and `indicator_style` showing Clock, Weather, System Monitor, Bambu Lab, and Media.
4. **Update `README.md`** in `MiraLite-Plugins` by adding one row to the *Available Display Themes* table, then open a Pull Request (never push personal paths, emails, or unrelated files).

---

## 4. NEVER Do When Designing MiraLite Themes

- **NEVER** clone an existing theme and only shift `accent` hue—change surface contrast, `frame_style`, `bar_style`, or `indicator_style` so the theme earns its slot.
- **NEVER** use muddy low-contrast secondary text (`< 4.5:1`) or neon-on-neon pairings—the D69 is read from 60–100 cm away on a desk.
- **NEVER** set `accent`, `warning`, and `danger` to near-identical hues—CPU/GPU/RAM thermal & Bambu error telemetry relies on instant visual separation between normal (`accent`), elevated (`warning`), and critical (`danger`).
- **NEVER** put `panel_bg` alpha below `210` on `soft_card` or `brutalist_rule`—low alpha ruins contrast when a user has a busy wallpaper or animated GIF enabled.
- **NEVER** reference external image hosts, `http://` URLs, or `..` path segments—MiraLite's security layer intentionally blocks them.
- **NEVER** forget the `i18n.de` translation block—MiraLite supports live EN/DE switching across the entire Themes tab.
