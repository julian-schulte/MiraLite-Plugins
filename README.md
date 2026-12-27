# MiraLite-Plugins

Official public widget and plugin registry for [**MiraLite**](https://github.com/julian-schulte/MiraLite) — the lightweight Rust controller for Mirabox D69 / D69SE USB-HID desk displays.

MiraLite's **Widget Library** fetches [`registry.json`](registry.json) directly from this repository so users can search, preview screenshots, read full descriptions, and install plugins with one click.

## Available Widgets & Plugins

| Plugin | ID | Category | Type | Description |
|--------|----|----------|------|-------------|
| **Bambu Lab** | `bambu-lab` | `hardware` | Optional | Local LAN print telemetry over MQTT/TLS — dual extruder, AMS, layers & ETA. |
| **WoW Forever Bridge** | `wow-forever` | `gaming` | Optional | Live gold, session delta, free bags, durability & mail via included `MiraD69Bridge` addon. |
| **Clock & Date** | `clock-date` | `core` | Built-in | High-contrast local time with optional seconds and localized weekday/date. |
| **Weather (Open-Meteo)** | `weather-openmeteo` | `core` | Built-in | Live temperature, humidity, wind speed & conditions — no API key required. |
| **System Monitor** | `sysmon-telemetry` | `core` | Built-in | Live CPU load & history trace, RAM, network throughput & NVIDIA GPU. |
| **Now Playing** | `now-playing` | `media` | Built-in | Current track title, artist & playback state from Windows SMTC or macOS. |
| **Image / GIF** | `image-gif` | `media` | Built-in | Display static artwork, photos, or animated GIFs inside any grid slot. |


## Available Display Themes (`themes.json`)

| Theme | ID | Mode | Style |
|-------|----|------|-------|
| **Tech Noir** | `tech-noir` | Dark | Obsidian OLED, 1px corner reticles, segmented LED meters, phosphor mint |
| **RYZONE Original** | `ryzone-original` | Dark | Authentic RYZONE Corporate Design (`#1A1A1A` frosted glass, blueprint grid, `#00FE00` rim-light, Teko Bold + Inter) |
| **Liquid Metal** | `liquid-metal` | Dark | Sculpted dark titanium-mercury cards, brushed diagonal chrome sheen, Audiowide clock font |
| **Bold Minimal** | `bold-minimal` | Dark | Extra-legible oversized Archivo Black typography, minimal whitespace, 20:1 contrast |
| **Nordic Slate** | `nordic-slate` | Dark | Floating rounded Scandinavian slate cards, smooth bars, frost cyan |
| **Amber Cockpit** | `amber-cockpit` | Dark | Zero-blue-light warm avionics amber, double bezels, vertical pill bars |
| **Swiss Editorial** | `swiss-editorial` | Light | Daylight warm paper, deep ink, architectural top rules, vermilion thin rails |
| **Cobalt Glass** | `cobalt-glass` | Dark | Midnight sapphire HUD, floating blue cards, electric sky-cyan smooth bars |

## AI Agent Skill: Creating Custom Themes

Want to build your own MiraLite display theme with an AI assistant (Antigravity, Claude Code, Codex, Cursor, etc.)? Load the bundled Agent Skill:

- **Skill:** [`skills/miralite-theme-creator/SKILL.md`](skills/miralite-theme-creator/SKILL.md)
- **Validator:** [`skills/miralite-theme-creator/scripts/validate_theme.py`](skills/miralite-theme-creator/scripts/validate_theme.py)

Copy `skills/miralite-theme-creator/` into your agent's skills directory (e.g. `~/.gemini/config/skills/` or `~/.claude/skills/`), or simply tell your AI assistant to read `skills/miralite-theme-creator/SKILL.md` before designing a theme.

## Repository Structure

```text
MiraLite-Plugins/
├── registry.json                      # Master widget/plugin catalog loaded by MiraLite
├── themes.json                        # Master display theme catalog loaded by MiraLite
├── skills/
│   └── miralite-theme-creator/        # Agent Skill + WCAG/schema validator for theme authors
├── plugins/
│   └── <plugin-id>/
│       ├── manifest.json              # Plugin metadata & file list
│       ├── icon.png                   # 128×128 PNG icon
│       ├── screenshots/               # Gallery PNG screenshots (1280×480 / 480×1280)
│       └── ...                        # Optional companion files (e.g. Lua addons, assets)
└── themes/
    └── <theme-id>/
        ├── theme.json                 # Theme metadata & style tokens
        └── preview.png                # 1280×480 rendered preview
```

## Contributing a Widget

1. Create a folder under `plugins/<your-plugin-id>/` with `manifest.json`, `icon.png` (`128×128`), and at least one PNG under `screenshots/`.
2. Add your plugin entry to `registry.json` (keeping all `path`/`source`/`target` values relative without `..`).
3. Open a Pull Request!

## License

MIT License — see [LICENSE](LICENSE).
