# Configuration reference

The launcher's behavior is set in `res/values/config.xml`, inside cleanyourtv's launcher. This repository writes that
file at build time from three layers (see [ARCHITECTURE.md](ARCHITECTURE.md#5-configuration-layers)). The
authoritative description of each key is the comment above it in `config.xml`. This page summarises the keys the
templates and profiles in this repository use, and the keys people change most often.

Rules that apply to every key:

- A key can be set only if it exists in `config.xml`. Unknown keys fail the build.
- Booleans are `true` or `false`. Integers are plain numbers. Arrays are comma lists on the command line and JSON
  arrays in `template.json` and `profile.json`.
- Values are written into `config.xml` as they are. Comments and layout in the file are kept.

## Keys used by this repository

### Dock and tiles

| Key | Type | What it does |
|---|---|---|
| `dock_apps` | string array | Apps pinned to the dock row, in order. Missing apps are skipped. |
| `home_apps` | string array | Apps placed first below the dock, in order. |
| `hidden_apps` | string array | Apps never shown as tiles (for example the Live TV app, which the Inputs menu covers). |
| `app_labels` | string array | `package=Name`: a tile's name instead of the app's own. |
| `app_banners` | string array | `package=drawable`: a tile's artwork, a `banner_*` drawable bundled with the launcher. |
| `launch_actions` | string array | `package=action`: a tile that opens a screen of the app rather than its start screen. |
| `dock_row` | bool | The dock as its own row (lighter band, no names under tiles). `false` makes the dock apps the first tiles of one grid. |
| `dock_title` | bool | The focused dock app's name in large type above the dock. |
| `dock_top_dp` | integer | Top edge of the dock tiles, in dp from the top. `-1` parks the dock low as usual. |
| `fill_dock` | bool | With fewer dock apps than columns, free dock slots take the first grid apps. |
| `rows_below_dock` | integer | Grid rows visible under the dock. `0` puts the dock at the bottom. |
| `columns` | integer | Tiles per row in the grid. The dock always has this many slots. |
| `design_width_dp` | integer | Width of the layout canvas in dp. `960` gives the same layout on 1080p and 720p TVs. `0` keeps the TV's own density. |

### Header and branding

| Key | Type | What it does |
|---|---|---|
| `brand_name` | string | A name above the greeting on Home. Empty: no name. |
| `boot_splash` | bool | Shows `brand_name` on a black screen for about three seconds when the TV switches on. Needs `brand_name`. |
| `greeting_name` | string | A name after the greeting, for example "GOOD MORNING, NAME". |
| `header_pills` | bool | The Inputs and Wi-Fi pills in the top bar. `false` leaves only Settings. |
| `status_header_icons` | bool | Compact status-style header. |
| `header_input_button` | bool | Input button in the header. |
| `reorder_button` | bool | Reorder button (two arrows) in the top bar. |
| `shamsi_date` | bool | Shows the Solar Hijri date above the Gregorian date. |
| `vpn_app` | string | Package the network pill opens. Empty: Wi-Fi settings. |
| `show_home_settings_shortcut` | bool | Optional default-home tile. |

### Look and motion

| Key | Type | What it does |
|---|---|---|
| `builtin_wallpaper` | bool | Uses `res/drawable-nodpi/home_wallpaper.jpg` behind Home when no wallpaper is pushed. |
| `ambient_glow` | bool | Glow in the focused dock app's colour behind the shelf. Costs a full-screen layer on weak GPUs. |
| `sky_intensity` | integer 0 to 100 | Horizon glow around sunrise and sunset. `0` keeps the plain background. About 60 reads clearly. |
| `cinematic_home` | bool | Larger shelf name, a "Last opened" line, dock position dots, app-coloured focus glow. |
| `module_cards` | bool | Lets apps that declare a card stand in for their tile. |
| `animations` | bool | Basic motion. |
| `advanced_effects` | bool | Opt-in effects. Also settable in the launcher's own Settings screen. |
| `reduced_motion` | bool | Calmer movement: no bounce, shorter fades, no entrance animation on return to Home. |
| `app_library` | bool | Shows installed launchable apps, not only the curated ones. |
| `recent_apps` | bool | Recent-apps frame row above the grid. `false` also skips the usage lookup. |

### Sounds

| Key | Type | What it does |
|---|---|---|
| `ui_sounds` | bool | Plays `sound_startup` (with the splash), `sound_move` (focus moves) and `sound_select` (OK) from `res/raw`, on the media stream. |
| `ui_move_only` | bool | With `ui_sounds`, plays only the movement sound. Selection stays silent. |

### Weather and stats

| Key | Type | What it does |
|---|---|---|
| `show_weather` | bool | Shows current conditions. Off by default in every template here. |
| `weather_city` | string | City for weather. The launcher geocodes it with Open-Meteo. It never reads device location. |
| `weather_effects` | bool | Animates the home screen from the forecast (sun, cloud, rain, snow, storms). Off gives text only. |
| `ambient_light` | bool | Dims the screen at night and under overcast skies, from the forecast. |
| `show_stats` | bool | One line under the clock with CPU, free memory and storage. Nothing is read while this is false. |

Weather sends the chosen city name to Open-Meteo. Turn it on only if you want that.

### TV and inputs

| Key | Type | What it does |
|---|---|---|
| `live_tv_package` | string | The TV's Live TV app, offered at the end of the Inputs menu. Empty omits it. Set by the TV profile. |
| `live_tv_action` | string | An action sent to the Live TV package when it has no leanback entry point. |
| `source_panel_service`, `source_panel_action` | string | A TV's input panel, when it is a service or a dialog. |
| `input_action` | string | Action sent for HDMI and AV rows when the Live TV app does not handle the input's channel URI. |
| `settings_key_keycodes`, `settings_key_scancodes` | integer array | Remote keys that open Settings on TVs whose remote sends an unusual code. |
| `settings_key_panel` | bool | `true` opens a small settings panel instead of the TV's Settings. |
| `input_key_keycodes` | integer array | Remote keys that open the input switcher. |
| `app_keys` | string array | `keycode:package`: a remote button that opens an app. |

The remote and input keys are device-specific. The config.xml comments explain how to find the code for your remote
(`tools/tv.py 'getevent -lt'` or `logcat`).

## Setting a key

On the command line, at build time:

```bash
scripts/apply-template.sh dreamos-cinema --tv <profile> \
  --dock com.netflix.ninja,com.google.android.youtube.tv,com.spotify.tv.android \
  --set brand_name=MyTV --set columns=5
```

In a template, in `template.json` under `config`:

```json
"config": {
  "ui_sounds": true,
  "dock_apps": ["com.netflix.ninja", "com.google.android.youtube.tv"]
}
```

In a TV profile, in `profile.json` under `launcher` (for TV-specific keys such as `live_tv_package` and `hidden_apps`):

```json
"launcher": {
  "live_tv_package": "com.tcl.tv",
  "hidden_apps": ["com.tcl.tv", "com.tcl.partnercustomizer"]
}
```

## Checking a key name

If a key is in doubt, search the launcher's `config.xml` in your build:

```bash
grep -n 'name="<key>"' build/<template>/launcher/app/src/main/res/values/config.xml
```

A key that is not found there will fail the build, so this check is also what `launcher_config.py` relies on.
