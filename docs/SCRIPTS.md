# Script reference

Reference for the scripts in `scripts/`. Scripts in `skills/*/scripts/` are documented in [SKILLS.md](SKILLS.md).

Every script prints its usage from its header comment. Read the header first: it is the authoritative short form.

## Summary

| Script | Purpose | Changes a TV? | Changes files? |
|---|---|---|---|
| [`doctor.sh`](#doctorsh) | Checks the computer has the tools a build needs | No | No |
| [`apply-template.sh`](#apply-templatesh) | Builds a launcher from a template for a TV profile, optionally installs it | Only with `--install` | Writes `build/<template>/` |
| [`launcher_config.py`](#launcher_configpy) | Writes config values into a launcher's `config.xml` | No | Edits one `config.xml` |
| [`extreme-performance.sh`](#extreme-performancesh) | Turns off system animations and background runs, with an undo record | Yes (`apply`, `undo`) | Writes a state file |
| [`find-tv-profile.sh`](#find-tv-profilesh) | Finds the tested TV profiles closest to a given TV | No | No |
| [`sync-tv-profiles.sh`](#sync-tv-profilessh) | Pulls TV lists from cleanyourtv and rebuilds the index | No | Updates `tvs/` |
| [`build_tv_index.py`](#build_tv_indexpy) | Regenerates `tvs/INDEX.md` from the folders | No | Writes `tvs/INDEX.md` |
| [`tv-remote.sh`](#tv-remotesh) | Mirrors the TV, types text, sends remote keys, takes screenshots over network ADB | Sends input | Writes screenshots |

`tv-remote.sh` is not yet committed (it is untracked in git). Its code is documented here as it stands.

---

## `doctor.sh`

Checks that the computer has what the skills and scripts need, and prints how to fix anything missing.

```bash
scripts/doctor.sh
```

Checks, in order:

| Group | Check | Fix suggested when missing |
|---|---|---|
| Everything | `python3`, `git`, `nc` | Package manager install |
| Launcher build | JDK 17 or newer (uses `$JAVA_HOME`, then `/usr/libexec/java_home -v 17+`, then `java` on `PATH`) | Temurin 17, or `openjdk-17-jdk` |
| Launcher build | Android SDK platform 34 under `$ANDROID_HOME`, `~/Library/Android/sdk` or `~/Android/Sdk` | Android Studio SDK Manager, or `sdkmanager` |
| UI sounds | `ffmpeg` | Package manager install |

Exit status is 0 only when everything is present. `doctor.sh` does **not** check `rsync`, `adb`, `scrcpy` or the
cleanyourtv clone. See [DEVELOPMENT.md](DEVELOPMENT.md#known-issues).

---

## `apply-template.sh`

Builds a launcher from one of `templates/` for one TV profile. Optionally installs it on the TV.

```bash
scripts/apply-template.sh <template> [options]
```

| Option | Meaning |
|---|---|
| `--tv <profile>` | A folder in `tvs/`. Its `profile.json` `launcher` object is applied as layer 2. Folders without `profile.json` print a note; set `live_tv_package` and `hidden_apps` with `--set` instead. |
| `--dock a,b,c,d` | Dock apps in order. Written to `dock_apps`. |
| `--set key=value` | Any key that exists in `config.xml`. Repeatable. |
| `--work <dir>` | Working copy location. Default `build/<template>`. Reset on every run. |
| `--cleanyourtv <src>` | Clone source. Default GitHub. A local clone is faster and works offline. |
| `--install` | Build and install on the TV at `$TV_HOST` (requires it). Without this, build only. |

Environment:

| Variable | Used for |
|---|---|
| `TV_HOST` | Required with `--install`. The TV's IP address. |
| `STOCK_LAUNCHER` | Passed through to `build-and-install.sh`. `none` keeps the stock launcher enabled. |
| `JAVA_HOME`, `ANDROID_HOME` | Optional. Detected if unset. |

Steps, as the script runs them:

1. Read `template.json` for `base.commit`, `patch` and `assets` (via `python3 -I`).
2. Clone the cleanyourtv source if the working copy does not exist. Fetch, check out the pinned commit with `--force`,
   reset hard, and clean untracked files under `launcher/`.
3. `git apply` the template's patch. Copy the assets into `launcher/app/src/main/res/`. Copy licence `*.txt` files
   into `launcher/`.
4. Apply config layers with `launcher_config.py`: `template.json:config`, then `profile.json:launcher` (if `--tv` has
   one), then `--dock` and `--set`.
5. Create `tools/venv` and install `tools/requirements.txt` if the venv is missing.
6. Either run `./build-and-install.sh` (with `--install`) or write `local.properties` if absent and run
   `./gradlew assembleRelease`.

Output with no `--install`: `build/<template>/launcher/app/build/outputs/apk/release/app-release.apk`.

Examples:

```bash
# Build only, on the PC. The TV is not touched.
scripts/apply-template.sh dreamos-cinema --tv hitachi-cdh-le504ksmart20

# Opt in to weather for a city you choose (sent to Open-Meteo, not device location).
scripts/apply-template.sh dreamos-cinema --tv <profile> --set show_weather=true --set 'weather_city=Your city'

# First TV test: make the launcher Home but leave the stock launcher enabled.
STOCK_LAUNCHER=none TV_HOST=192.168.x.x scripts/apply-template.sh dreamos-cinema --tv <profile> --install
```

Exit codes: non-zero on any failed step (`set -euo pipefail`). A missing template prints `no template at ...`.

---

## `launcher_config.py`

Writes values into a launcher's `res/values/config.xml`, keeping the file's comments and formatting.

```bash
python3 -I scripts/launcher_config.py <config.xml> [--json FILE[:KEY]]... [--dock list] [--set key=value]...
```

Layer handling:

| Flag | Input | Effect |
|---|---|---|
| `--json FILE[:KEY]` | A JSON object. `KEY` is a dotted path to a nested object, e.g. `template.json:config` | Every key in the object is written. |
| `--dock a,b,c` | Comma list | Written to `dock_apps`. |
| `--set key=value` | One pair. Split at the first `=` | Written to `key`. `true`/`false` for booleans, digits for integers, comma lists for arrays. |

Rendering rules: string arrays and integer arrays become one `<item>` per element. Booleans become `true` or `false`.
Strings are XML-escaped.

Two behaviors to know:

- **Unknown keys fail.** A key that is not already in `config.xml` stops the script with `config.xml has no key '...'`.
  The file is not written.
- **Unknown nested paths are silent.** `--json template.json:confg` (a typo) prints `set nothing` and exits 0.
  This was reproduced while writing these docs. See [DEVELOPMENT.md](DEVELOPMENT.md#known-issues).

Output on success: the path and the list of keys set.

---

## `extreme-performance.sh`

System-side companion to the `extreme` template. Reversible through a recorded state file.

```bash
TV_HOST=<tv ip> CYT=<cleanyourtv clone> scripts/extreme-performance.sh apply [pkg,pkg,...] [--dry-run]
TV_HOST=<tv ip> CYT=<cleanyourtv clone> scripts/extreme-performance.sh undo [--dry-run]
TV_HOST=<tv ip> CYT=<cleanyourtv clone> scripts/extreme-performance.sh status [pkg,pkg,...]
```

| Action | Does |
|---|---|
| `status` | Prints the three animation scales and, for each named app, its background-run mode and standby bucket. Read only. |
| `apply` | Records the current values to `$STATE` (default `extreme-state-<TV_HOST>.txt` in the current directory). Then sets window, transition and animator scales to 0. For each named app: `appops RUN_ANY_IN_BACKGROUND ignore` and `am set-standby-bucket rare`. Then `pm trim-caches 999G`. |
| `undo` | Restores every recorded value, then renames the state file to `<STATE>.undone`. |

`--dry-run` prints the commands instead of running them. For `apply` it still reads the current state from the TV.

`apply` refuses to run if a state file already exists (unless `--dry-run`). Run `undo` first, or move the file away.

The script never names the launcher, keyboard, music or casting apps as safe to restrict. The header says to avoid
them: music players, `com.google.android.apps.mediashell`, the launcher, keyboards, and TV or input services.

Environment: `TV_HOST` (required), `CYT` (defaults to the current directory, must contain `tools/tv.py` and its
venv), `STATE` (overrides the state file path).

---

## `find-tv-profile.sh`

Finds the closest tested TV profiles to a description.

```bash
scripts/find-tv-profile.sh <word> [word ...]
scripts/find-tv-profile.sh tcl beyondtv android 11
```

How it scores: for each `tvs/<folder>` with a `debloat.txt`, it counts how many of the given words appear (case
insensitive) in the folder name, the first 40 lines of `debloat.txt`, and `profile.json`. The top 8 are printed with
their first two header lines and the key launcher lines (stock launcher, live TV app, hidden apps, DO NOT DISABLE).
A `[profile.json]` marker shows folders the build can use directly.

Words that match best: brand, model number, chip or board (`rtd2851`, `mt9221`), Android version, and the platform
name the TV announces on the network (`BeyondTV`, `PatchWall`).

---

## `sync-tv-profiles.sh`

Pulls the latest TV lists from cleanyourtv's `examples/` into `tvs/`, then rebuilds `tvs/INDEX.md`.

```bash
scripts/sync-tv-profiles.sh [cleanyourtv clone or URL]
```

Steps:

1. Clone cleanyourtv (shallow, with a full-clone fallback) into a temporary directory. The directory is removed on exit.
2. `rsync -a --exclude README.md` the `examples/` folder into `tvs/`. The upstream README is copied to
   `tvs/UPSTREAM-README.md`.
3. Run `build_tv_index.py`.
4. Print which upstream commit was synced.

Behavior to know before you run it:

- `rsync` runs **without `--delete`**. Folders removed upstream stay here.
- Files with the same name are **overwritten**, including any local edits to upstream-owned files such as
  `debloat.txt`. Files this repository adds (`profile.json`, `notes.md`) are kept, because upstream does not have them.
- Review the diff before committing. The script's own header says so.

`rsync` is required but not checked by `doctor.sh`.

---

## `build_tv_index.py`

Regenerates `tvs/INDEX.md` from the header comments of every `tvs/<folder>/debloat.txt`.

```bash
python3 -I scripts/build_tv_index.py
```

Columns: folder link, device name, Android version, chip, stock home package, and a `profile` marker when
`profile.json` exists. The device, Android and chip values are extracted with heuristics (a `CHIP` regular
expression, a list of known launcher packages). The header says the columns are best-effort.

Running it on an unchanged tree reproduces the committed `INDEX.md` byte for byte. This was verified on a scratch copy
while writing these docs, so it is a safe check after editing a folder.

---

## `tv-remote.sh`

Controls a TV from the computer over network ADB: mirror it, type text, send remote keys, take screenshots.

```bash
TV_HOST=<tv ip> scripts/tv-remote.sh connect
TV_HOST=<tv ip> scripts/tv-remote.sh mirror              # opens a scrcpy window; keyboard types on the TV
TV_HOST=<tv ip> scripts/tv-remote.sh type "text here"    # ASCII only
TV_HOST=<tv ip> scripts/tv-remote.sh key BACK            # HOME, BACK, ENTER, DPAD_UP, SEARCH, ...
TV_HOST=<tv ip> scripts/tv-remote.sh shot out.png
TV_HOST=<tv ip> scripts/tv-remote.sh disconnect          # close network ADB when done
```

| Command | Does |
|---|---|
| `connect` / `disconnect` | `adb connect` / `adb disconnect` to `$TV_HOST:5555` |
| `mirror` | `scrcpy -s <host>:5555 --window-title "TV <host>"` plus any extra arguments |
| `type "..."` | Sends each character through `adb shell input text`. Spaces become `%s`. Other shell metacharacters are backslash-escaped. Non-ASCII is dropped by `input text`; use `mirror` for it. |
| `key NAME` | `adb shell input keyevent KEYCODE_<NAME>` |
| `shot FILE` | `screencap` to `/sdcard/tv-remote-shot.png`, pulled to `FILE`, then removed from the TV |

Requirements: network ADB on the TV, the same Wi-Fi, `adb` and (for `mirror`) `scrcpy` on the computer. Like the
other TV scripts, it sends commands to a device on the LAN. Turn network ADB off when you finish
(`disconnect`, then the TV's setting).

---

## Environment variables across scripts

| Variable | Scripts | Meaning |
|---|---|---|
| `TV_HOST` | Most TV scripts | IP address of the TV. Required. |
| `CYT` | Skill scripts, `extreme-performance.sh` | Path to the cleanyourtv clone (its `tools/tv.py` and venv). Defaults to the current directory. |
| `STOCK_LAUNCHER` | `apply-template.sh --install`, `build-and-install.sh` | Package to disable as the stock launcher. `none` disables nothing. |
| `INPUT_KEY_SERVICE`, `HOME_KEY_SERVICE` | `build-and-install.sh` | `1` turns on the accessibility services for the remote's Input and Home buttons. Off by default. |
| `STATE` | `extreme-performance.sh` | State file path. |
| `REBOOT`, `WAIT` | `metrics.sh` | `REBOOT=1` reboots the TV before sampling. Default wait 150 s. |
| `PKG`, `SEQS` | `measure.sh` | Package under test and key sequences. |
