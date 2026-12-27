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
| **Nordic Slate** | `nordic-slate` | Dark | Floating rounded Scandinavian slate cards, smooth bars, frost cyan |
| **Amber Cockpit** | `amber-cockpit` | Dark | Zero-blue-light warm avionics amber, double bezels, vertical pill bars |
| **Swiss Editorial** | `swiss-editorial` | Light | Daylight warm paper, deep ink, architectural top rules, vermilion thin rails |
| **Cobalt Glass** | `cobalt-glass` | Dark | Midnight sapphire HUD, floating blue cards, electric sky-cyan smooth bars |

## Repository Structure

```text
MiraLite-Plugins/
├── registry.json                      # Master catalog loaded by MiraLite
└── plugins/
    └── <plugin-id>/
        ├── manifest.json              # Plugin metadata & file list
        ├── icon.png                   # 128×128 PNG icon
        ├── screenshots/               # Gallery PNG screenshots (1280×480 / 480×1280)
        └── ...                        # Optional companion files (e.g. Lua addons, assets)
```

## Contributing a Widget

1. Create a folder under `plugins/<your-plugin-id>/` with `manifest.json`, `icon.png` (`128×128`), and at least one PNG under `screenshots/`.
2. Add your plugin entry to `registry.json` (keeping all `path`/`source`/`target` values relative without `..`).
3. Open a Pull Request!

## License

MIT License — see [LICENSE](LICENSE).
