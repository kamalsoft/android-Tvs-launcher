# Architecture

This page explains how the parts of the repository fit together and what happens, step by step, when you run a
makeover, build a launcher, or install one on a TV. For the parameters of each script, see [SCRIPTS.md](SCRIPTS.md).

## 1. What the repository contains

The repository is a toolkit for making over Android TV and Google TV sets from a computer on the same Wi-Fi.
It has four kinds of source:

| Kind | Where | Language | Role |
|---|---|---|---|
| Shell and Python tools | `scripts/`, `skills/*/scripts/` | Bash, Python 3 (standard library only) | Build, install, measure, and back up TVs and launchers |
| Agent playbooks | `skills/*/SKILL.md`, `AGENTS.md`, `CLAUDE.md` | Markdown | Step-by-step procedures a coding agent follows |
| Declarative templates | `templates/` | JSON, unified diff, binary assets | Home-screen designs: config values, a code patch, fonts, wallpapers, sounds |
| Declarative device data | `tvs/` | Text, JSON, Markdown | Tested TV models: what to disable, launcher settings, notes |

The repository **does not contain** the launcher's Java/Gradle source or the ADB client (`tools/tv.py`). Both live in
[cleanyourtv](https://github.com/Gathin23/cleanyourtv) (MIT). This repository pins a cleanyourtv commit in each
template's `template.json`, clones that commit when it builds, and applies the template's patch on top.

## 2. Component map

```mermaid
flowchart LR
    subgraph repo["This repository"]
        AG["AGENTS.md / CLAUDE.md"]
        SK["skills/*/SKILL.md<br/>(playbooks)"]
        SC["scripts/<br/>(build, index, install helpers)"]
        SS["skills/*/scripts/<br/>(diagnose, measure, sound, design)"]
        TP["templates/<name>/<br/>template.json + launcher.patch + assets"]
        TV["tvs/<model>/<br/>debloat.txt, profile.json, notes.md"]
        IDX["tvs/INDEX.md (generated)"]
    end
    CYT[("cleanyourtv clone<br/>pinned commit<br/>launcher/ + tools/tv.py")]
    BUILD[("build/&lt;template&gt;/<br/>working copy (gitignored)")]
    TVDEV[["Android TV / Google TV<br/>over Wi-Fi ADB"]]
    GH[("GitHub")]
    OM[("Open-Meteo<br/>(only if weather is on)")]

    AG --> SK
    SK -->|runs| SS
    SK -->|runs| SC
    SC -->|reads| TP
    SC -->|reads| TV
    SC -->|clone + reset| CYT
    CYT -->|copied to| BUILD
    SC -->|git apply patch, copy assets, write config.xml| BUILD
    SC -->|gradle assembleRelease| BUILD
    SS -->|tools/tv.py over ADB| TVDEV
    SC -->|build-and-install.sh| TVDEV
    SC -->|sync-tv-profiles.sh| GH
    SC -->|build_tv_index.py| IDX
    TVDEV -.->|launcher calls| OM
```

Arrows are "uses" relationships. Dashed arrows happen on the TV, at run time, not during a build.

## 3. The two external tools

Almost every TV-facing script delegates to one of two external programs that must be present:

| Tool | Provided by | Used by | Why it is not the `adb` binary |
|---|---|---|---|
| `tools/tv.py` (pure-Python ADB client) | cleanyourtv, inside its `tools/venv` | `snapshot.sh`, `metrics.sh`, `shot.sh`, `extreme-performance.sh`, `build-and-install.sh`, `measure.sh` | On macOS, Local Network privacy makes `adb connect` fail with "No route to host" even when port 5555 is open. `tv.py` avoids that. |
| `adb` and `scrcpy` | Android platform-tools, Homebrew or apt | `tv-remote.sh`, `find_tv.sh` (through `nc` for port checks) | Mirroring and text input need the real `adb` and `scrcpy` binaries. |

`CYT` (environment variable) points the skill scripts at the cleanyourtv clone. It defaults to the current directory.

## 4. The build pipeline (`scripts/apply-template.sh`)

This is the central orchestration. It turns a template and a TV profile into an installable launcher.

```mermaid
sequenceDiagram
    autonumber
    participant U as User / agent
    participant A as apply-template.sh
    participant P as launcher_config.py
    participant G as git (cleanyourtv clone)
    participant B as build/<template>/launcher
    participant T as TV (optional)

    U->>A: apply-template.sh dreamos-cinema --tv <profile> [--dock] [--set] [--install]
    A->>A: read template.json (base.commit, patch, assets)
    A->>G: clone once, then fetch, checkout --force, reset --hard <commit>
    A->>B: git clean -fd -- launcher (keeps ignored files)
    A->>B: git apply launcher.patch
    A->>B: copy assets/res/ into res/, copy licence *.txt
    A->>P: layer 1 template.json:config, layer 2 profile.json:launcher, CLI --dock/--set
    P->>B: rewrite res/values/config.xml (existing keys only)
    A->>B: create tools/venv once (pip install tools/requirements.txt)
    alt --install
        A->>B: ./build-and-install.sh
        B->>T: ask TV which app owns Home (tv.py), disable stock launcher unless STOCK_LAUNCHER=none
        B->>T: install APK, set default Home, grant permissions
    else build only
        A->>B: ./gradlew assembleRelease
        B-->>U: app/build/outputs/apk/release/app-release.apk
    end
```

Key properties of this pipeline:

- **Reset every run.** `build/<template>/` is reset to the pinned commit on every run. Edits made by hand in the
  working copy are lost unless they are first captured into the template's `launcher.patch` (see
  [TEMPLATES.md](TEMPLATES.md#changing-a-template)).
- **Ignored files survive.** `git clean` does not touch git-ignored files, so `local.properties`, build output
  and `tools/venv` persist between runs.
- **The TV is untouched by default.** Without `--install`, the script only writes files under `build/` and runs
  Gradle.
- **Environment is detected, not assumed.** On macOS it finds JDK 17+ with `/usr/libexec/java_home`. The SDK
  location falls back through `ANDROID_HOME`, `~/Library/Android/sdk` and `~/Android/Sdk` in `build-and-install.sh`.

## 5. Configuration layers

A launcher's behavior is set by `res/values/config.xml` in the built copy. Values reach that file in three layers.
Later layers win.

| Order | Source | Set by | Example |
|---|---|---|---|
| 1 | `templates/<name>/template.json` → `config` | The template author | `"ui_sounds": true` |
| 2 | `tvs/<profile>/profile.json` → `launcher` | The TV profile | `"live_tv_package": "com.tcl.tv"` |
| 3 | Command line | The person building | `--dock a,b,c` and `--set show_weather=true` |

`launcher_config.py` implements the layering. It has one safety rule: **it only writes keys that already exist in
`config.xml`**. A misspelled key fails with `config.xml has no key '...'` instead of being silently ignored.

One gap to know: for `--json FILE:KEY`, a nested key path that does not exist is treated as an empty object. The
script prints `set nothing` and exits 0. It does not fail. See [DEVELOPMENT.md](DEVELOPMENT.md#known-issues).

The full key list is in [CONFIG.md](CONFIG.md).

## 6. The makeover flow (agent-driven)

The makeover is a six-phase playbook in `skills/android-tv-makeover/SKILL.md`. Each phase is owned by one skill, and
each phase must finish before the next begins.

```mermaid
flowchart TD
    P1["1. Find, connect, back up, diagnose<br/>android-tv-debloat<br/>find_tv.sh → snapshot.sh → metrics.sh"]
    P2["2. Debloat in batches<br/>android-tv-debloat<br/>disable packages with tv.py, screenshot after each batch"]
    P3["3. New home screen<br/>android-tv-launcher<br/>apply-template.sh --install"]
    P4["4. Custom look (optional)<br/>android-tv-launcher-design<br/>px.py, bbox.py, frames.py, measure.sh"]
    P5["5. Sounds (optional)<br/>android-tv-ui-sounds<br/>prepare_sound.sh, then sound_* files in res/raw"]
    P6["6. Close up<br/>makeover skill<br/>before/after table, restore command, disable network ADB"]
    P1 --> P2 --> P3 --> P4 --> P5 --> P6
    P3 -. "template only, no custom design" .-> P5
```

The skills enforce the ground rules: reversible changes only, small batches, a check after each batch, and the owner's
approval before anything that depends on their habits.

## 7. The debloat mechanism

Debloating never uninstalls. `tools/disable.sh` (cleanyourtv) runs `pm disable-user` on the packages in a
`debloat.txt` list. Each batch is followed by a screenshot and a check. The restore path is the cleanyourtv
`tools/restore.sh` command, which re-enables what was disabled.

The one guard that matters: the app that owns Home is never disabled. cleanyourtv's test suite checks this
(`test_home_guard.py`, `test_launcher_handover.py`), and `build-and-install.sh` asks the TV which launcher is Home
before it disables anything.

## 8. Extreme performance mode

`scripts/extreme-performance.sh` is the system-side half of the `extreme` template:

1. `status` reads the current window, transition and animator scales and each named app's background permission
   and standby bucket.
2. `apply` writes that state to `extreme-state-<TV_HOST>.txt`, then sets the three animation scales to 0, removes
   background-run permission from the named apps, puts them in the `rare` standby bucket, and trims caches.
3. `undo` reads the state file and restores each recorded value. It then renames the file to `.undone`.

Because `apply` refuses to run while a state file exists, you cannot record "already changed" values by accident.

## 9. Where state lives

| Path | Created by | Lifetime | Notes |
|---|---|---|---|
| `build/<template>/` | `apply-template.sh` | Until deleted; reset on every run | Git-ignored. Holds the cleanyourtv clone, the patched launcher, and the built APK. |
| `build/<template>/tools/venv/` | `apply-template.sh` (first run) | Until deleted | Python environment for `tv.py`. |
| Backup directory (default `backup/<tv>/` in the cleanyourtv clone) | `snapshot.sh` | Keep it; it is the restore record | Holds `getprop`, package lists, all settings, Wi-Fi owners. |
| `extreme-state-<TV_HOST>.txt` | `extreme-performance.sh apply` | Until `undo` | Defaults to the current directory. Rename to `.undone` after a restore. |
| `/sdcard/tv-remote-shot.png`, `/sdcard/...` on the TV | `shot.sh`, `tv-remote.sh shot` | Removed after the pull | Used because `screencap` stdout is corrupted on some firmware. |
| `/tmp/find_tv.*` on the computer | `find_tv.sh` | Removed by the script | Temporary mDNS output. |

## 10. Network access

| Destination | When | Why |
|---|---|---|
| `github.com` (cleanyourtv) | `apply-template.sh` (clone, fetch), `sync-tv-profiles.sh` | Source of the launcher and the TV lists. `--cleanyourtv <path>` uses a local clone instead. |
| Open-Meteo | At run time on the TV, only when `show_weather=true` | Geocodes the chosen city and fetches current conditions, at most every 30 minutes. The launcher never reads device location. |
| The local network | `find_tv.sh` (mDNS, ARP, port 5555), TV control | Discovery and ADB. |

## 11. Design decisions

- **Plain files, no build system for this repo.** Everything here is Bash, Python standard library, JSON and
  Markdown. The only compiled artifact is the launcher, built inside cleanyourtv's Gradle project.
- **Patches, not forks.** A template is a diff against a pinned upstream commit plus binary assets. Upstream
  updates are opt-in: bumping the pin means regenerating the patch.
- **Config keys are validated against the launcher.** The launcher's `config.xml` is the schema. The build refuses
  keys it does not know.
- **Reversibility is a rule, not a feature.** Packages are disabled, not uninstalled. Settings are recorded before
  they change. The agent playbooks require a restore path for every change.
- **Owner data stays out of shared files.** IP addresses, Wi-Fi names and personal locations belong in local
  folders (`build/`, `backup/`), never in `tvs/` or `templates/`. See [DEVELOPMENT.md](DEVELOPMENT.md#privacy).
