# DREAM_OS for Android TVs

An open, reproducible Android TV makeover toolkit with the DreamOS Cinema launcher design. Build the same
dark-wallpaper home screen, liquid-glass dock, crisp app tiles, optional weather, and navigation sounds using
Codex or another coding agent.

## Demo

![DreamOS Cinema demo: Home with weather, focus moves, and the app grid](docs/demo/demo.gif)

Recorded on a Hisense SmartTV 4K (Android 11). The weather city is hidden in the recording. The full-quality video is
[docs/demo/demo.mp4](docs/demo/demo.mp4).

## Table of contents

- [Overview](#overview)
- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [Quick start](#quick-start)
- [Usage](#usage)
- [Configuration](#configuration)
- [Results on a real TV](#results-on-a-real-tv)
- [Project structure](#project-structure)
- [Documentation](#documentation)
- [Testing and verification](#testing-and-verification)
- [Safety](#safety)
- [Troubleshooting](#troubleshooting)
- [Contributing](#contributing)
- [Credits and licences](#credits-and-licences)
- [License](#license)

## Overview

The repository includes the TV makeover tools and profiles plus the `dreamos-cinema` template. It does not include a
device address, Wi-Fi details, personal weather location, or PC-installed development tools.

It finds the TV on your network, backs it up, measures why it is slow, disables telemetry, ads and unused apps in
small verified batches, replaces the home screen with a light Apple-TV-style launcher built from a **template**, can
implement your own design from Figma to the pixel, and adds startup and navigation sounds. Nothing is rooted, flashed
or uninstalled: every change can be undone with one command.

Built on [cleanyourtv](https://github.com/Gathin23/cleanyourtv) (MIT), which provides the ADB tools, TV profiles, and
launcher source. DreamOS Cinema is an independently customized template layered over that launcher.

## Features

- **Discovery.** Finds TVs on the local network with mDNS, the ARP table and port 5555.
- **Diagnosis.** Snapshots settings, packages, memory, storage, Wi-Fi and CPU before anything changes. Measures idle
  memory, swap and CPU after a reboot, so before and after numbers are comparable.
- **Debloating.** Disables telemetry, ads and unused apps with `pm disable-user`, in batches, with a check after each.
  Nothing is uninstalled.
- **Launcher templates.** Four looks (`dreamos-cinema`, `dreamos`, `starter`, `extreme`) that work on any tested TV.
- **Design implementation.** Turns a Figma frame or mockup into a template, verified with pixel comparisons, and
  measures the GPU cost on the real TV.
- **UI sounds.** Prepares, trims and encodes startup, move and select sounds, or synthesises them offline with ffmpeg.
- **Extreme performance mode.** For very old or weak TVs: system animations off, heavy apps kept out of the background,
  every change recorded for an exact undo.
- **Agent-agnostic.** Playbooks in `skills/` work with Claude Code, Codex and any agent that can run shell commands.

## Requirements

- A computer on the same Wi-Fi as the TV with Python 3, git and ffmpeg (for sounds).
- To build the launcher: JDK 17 or newer and the Android SDK (platform 34). `scripts/doctor.sh` checks it all.
- On the TV: developer mode and USB debugging switched on. See [docs/SETUP-TV.md](docs/SETUP-TV.md). It takes two minutes.
- Works with Android TV and Google TV (TCL, Hitachi, Philips, Sony, Xiaomi, Hisense Android models, Onn, Chromecast with
  Google TV, Nvidia Shield...). Not with Samsung Tizen, LG webOS, Roku or recent Fire TV OS.
- On Windows, use Git Bash or WSL for the repository's `.sh` scripts.

## Installation

Clone the repository:

```bash
git clone https://github.com/kamalsoft/android-Tvs-launcher.git
cd android-Tvs-launcher
```

Then install the skills for your agent:

| Agent | How |
|---|---|
| Claude Code | `/plugin marketplace add kamalsoft/android-Tvs-launcher` then `/plugin install tv-makeover@tv-makeover-skills`, or copy `skills/*` into `~/.claude/skills/` |
| Codex | Open the repo folder in Codex (it reads `AGENTS.md`), or copy `skills/*` into `~/.codex/skills/` |
| Any other agent | Open the repo and point the agent at `AGENTS.md`; the skills are plain `SKILL.md` files |

Inside the skills, `<repo>` means the cloned repo and `<skill>` the skill's folder, so the scripts resolve the same
way for every agent.

## Quick start

### With an agent (recommended)

1. Install the prerequisites: Git, Python 3, JDK 17+, Android SDK Platform 34 and Platform-Tools. Install FFmpeg if you
   plan to regenerate the navigation sound.
2. Open the cloned folder in your agent.
3. Ask it to read `AGENTS.md`, `README.md`, `templates/README.md`, and the `android-tv-makeover`, `android-tv-launcher`
   and `android-tv-launcher-design` skills. Then ask it to run `scripts/doctor.sh` and build `dreamos-cinema` for your
   TV profile. A useful prompt:

   > Read the repository instructions and launcher skills. Check my PC prerequisites, identify my exact TV profile,
   > and build the `dreamos-cinema` template for that profile. Keep every installed app and TV feature; do not connect
   > to or change the TV until I review the plan.

### Build on the PC only

A PC-only build does not touch the TV:

```bash
scripts/doctor.sh
scripts/find-tv-profile.sh <brand model chip>
scripts/apply-template.sh dreamos-cinema --tv <profile-folder>
```

The output is under `build/dreamos-cinema/launcher/`. To include optional weather for a city you choose, add
`--set show_weather=true --set 'weather_city=City name'`. Weather sends that city to Open-Meteo for geocoding; it does
not use device location. Weather is off by default.

### First install on a TV

For a first TV test that leaves the stock launcher enabled, set `STOCK_LAUNCHER=none` and `TV_HOST` before adding
`--install`. DreamOS becomes the selected Home app while the stock launcher package stays enabled.

```bash
STOCK_LAUNCHER=none TV_HOST=192.168.x.x scripts/apply-template.sh dreamos-cinema --tv <profile-folder> --install
```

Review the profile and the exact actions with your agent before connecting. Use the generated checkout's
`tools/restore.sh` to return Home to stock.

The default dock order is Netflix, YouTube, Prime Video, Max, Spotify, and an HDMI 1 shortcut labeled PlayStation 5.
These app IDs are examples and vary by country and device. Override the dock with `--dock` to match your installed
apps. The template does not disable or uninstall any apps.

## Usage

### Skills

Ask in your own words, for example:

- "My TCL TV is slow and full of ads, make it look like an Apple TV"
- "Connect to my TV over Wi-Fi and tell me why YouTube stutters"
- "Put the DreamOS template on my Xiaomi with Netflix, YouTube, Disney+ and Max in the dock"
- "My TV is a 2017 box with 1 GB of RAM, make it as fast as possible"
- "Make the TV's home screen exactly like this Figma frame: <link>"
- "These three mp3s are the startup, move and select sounds"

| Skill | Does |
|---|---|
| `android-tv-makeover` | The whole flow, start to finish, including closing network ADB at the end |
| `android-tv-debloat` | Find and connect to the TV, back up, diagnose, debloat in batches, extreme performance mode |
| `android-tv-launcher` | Build, configure and install the launcher from a template; name, splash, dock, inputs |
| `android-tv-launcher-design` | Turn a design (Figma, mockup or brief) into a template, verify it to the pixel, measure its GPU cost |
| `android-tv-ui-sounds` | Generate, prepare and wire startup, focus-move and select sounds |

### Scripts

Common commands. Every option and environment variable is in [docs/SCRIPTS.md](docs/SCRIPTS.md).

```bash
scripts/doctor.sh                                    # does this computer have what it needs?
scripts/find-tv-profile.sh tcl beyondtv android 11   # the closest tested TVs to yours
TV_HOST=192.168.x.x scripts/apply-template.sh dreamos --tv <profile> \
  --dock com.netflix.ninja,com.google.android.youtube.tv,com.disney.disneyplus,com.wbd.stream --install
TV_HOST=192.168.x.x CYT=<cleanyourtv clone> scripts/extreme-performance.sh status
python3 -I scripts/build_tv_index.py                 # regenerate tvs/INDEX.md after editing a profile
```

### Templates

A **template** is how the home screen looks; a **TV profile** is what a given model needs (what is safe to disable, its
Live TV app, tiles to hide, firmware quirks). Any template works with any profile.

| Template | Look |
|---|---|
| `dreamos-cinema` | Dark cinematic wallpaper, flat black tiles, liquid-glass dock, optional city weather, restrained transitions and directional sounds |
| `dreamos` | Photo wallpaper that blurs over the app grid, glass dock and settings button, Inter Tight, DreamOS boot splash and sounds |
| `starter` | cleanyourtv's stock look with every branding switch added: the base for your own design |
| `extreme` | For very old or weak TVs: the stock layout with every animation, effect, wallpaper and sound off |

Templates are drawn for a 1920x1080 frame and render the same on TVs that report a different screen density
(`design_width_dp`, verified by forcing 240 dpi on a 320 dpi TV). How to make one: [templates/README.md](templates/README.md)
and [docs/TEMPLATES.md](docs/TEMPLATES.md). How to add your TV: [tvs/README.md](tvs/README.md) and
[docs/TV-PROFILES.md](docs/TV-PROFILES.md).

### Extreme performance mode

For TVs with 1 GB of RAM or less, Mali-400/450-class GPUs or Android 7-9: the `extreme` template plus
`scripts/extreme-performance.sh`, which turns system animations off, keeps the heavy apps you choose from running in
the background (they still open normally) and trims caches. It records every value it changes, and `undo` puts them
back exactly. Run `status` and `--dry-run` first.

## Configuration

Launcher behavior is set by `config.xml` in the built launcher. Values come from three layers, later ones win:

1. The template's `template.json` (`config`).
2. The TV profile's `profile.json` (`launcher`), for values such as the Live TV app and hidden apps.
3. The command line: `--dock` and `--set key=value`.

Only keys that exist in `config.xml` are accepted, so a typo fails the build. The full key reference is in
[docs/CONFIG.md](docs/CONFIG.md).

Weather is opt-in. Set `show_weather=true` and `weather_city` at build time. The launcher reads current conditions from
Open-Meteo at most every 30 minutes and never reads the TV's device location.

## Results on a real TV

Hitachi CDH-LE504KSMART20 (TCL BeyondTV, Android 11, Realtek RTD2851, Mali-470, 2 GB): the voice assistant was using a
third of a CPU core at idle (switching it off took idle CPU from 84% to 95% free); free memory after boot went from
~530-600 MB to ~640-690 MB; the DreamOS home runs at 5-9 ms of CPU and ~13-16 ms of GPU per frame. Debloating alone did
not make apps faster; the launcher, voice and animation changes did.

## Project structure

```text
AGENTS.md          instructions for any coding agent (CLAUDE.md imports it)
CLAUDE.md          imports AGENTS.md for Claude Code
docs/              documentation of the source (start at docs/README.md)
skills/            the five skills, with their scripts and references
templates/         looks for the Home screen: dreamos, dreamos-cinema, starter, extreme
tvs/               124 tested TV profiles (123 from cleanyourtv + Hitachi CDH-LE504KSMART20) and INDEX.md
scripts/           doctor, apply-template, extreme-performance, find-tv-profile, sync-tv-profiles,
                   build_tv_index, launcher_config, tv-remote
.claude-plugin/    Claude Code plugin and marketplace metadata
build/             generated launcher working copies (git-ignored)
```

The launcher's Java and Gradle source is not in this repository. It is cloned from cleanyourtv at the commit each
template pins, then the template's patch is applied. See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Documentation

| Document | Covers |
|---|---|
| [docs/README.md](docs/README.md) | Index of all documentation |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Components, build and install flows, configuration layers, state, network access |
| [docs/SCRIPTS.md](docs/SCRIPTS.md) | Every script in `scripts/`: options, environment, side effects |
| [docs/SKILLS.md](docs/SKILLS.md) | The five skills and their helper scripts and references |
| [docs/TEMPLATES.md](docs/TEMPLATES.md) | Template format, the four templates, making and upgrading one |
| [docs/CONFIG.md](docs/CONFIG.md) | Launcher configuration keys |
| [docs/TV-PROFILES.md](docs/TV-PROFILES.md) | TV profile format, finding, adding and syncing profiles |
| [docs/SETUP-TV.md](docs/SETUP-TV.md) | Turning on developer options and USB debugging on the TV |
| [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) | Conventions, checks, procedures, known issues, privacy |

## Testing and verification

This repository has no automated test suite of its own. Checks that exist and how to run them are in
[docs/DEVELOPMENT.md](docs/DEVELOPMENT.md#checks-that-exist): shell and Python syntax, `doctor.sh`, index regeneration,
and config-key validation.

The launcher's tests belong to cleanyourtv and run against a local build (`python3 -m unittest discover -s tests -v`
in the built launcher). Changes to the TV itself cannot be tested automatically. Verify them on the TV with a screenshot
and a check after each step.

## Safety

Packages are disabled with `pm disable-user`, never uninstalled, in small batches with a screenshot and a check after
each. cleanyourtv's `tools/restore.sh` puts the TV back as it was. At the end the skills ask you to switch network ADB
off: while it is on, port 5555 is open to every device on your Wi-Fi.

Everything this toolkit does to a TV is reversible, and the agent asks before anything that depends on your habits
(apps, dock, voice assistant, casting, sounds) or before a reboot.

## Troubleshooting

- **The TV is not found, or "Allow USB debugging?" keeps appearing:** see [docs/SETUP-TV.md](docs/SETUP-TV.md) and the
  connection notes in `skills/android-tv-debloat/references/quirks.md`.
- **Build fails:** run `scripts/doctor.sh`, then check [docs/SCRIPTS.md](docs/SCRIPTS.md#apply-templatesh).
- **Home is not the new launcher after install:** the install step checks which app owns Home and rolls back if it is
  not the new launcher. See [docs/SKILLS.md](docs/SKILLS.md#android-tv-launcher).
- **Field notes from real TVs:** `skills/android-tv-debloat/references/quirks.md`. cleanyourtv's own troubleshooting
  guide is in its `docs/` folder.

## Contributing

Read [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) first. The rules in brief:

- Keep TV changes reversible and verified, in small batches.
- Never commit owner data: IP addresses, Wi-Fi names, account names, personal locations. Check with the privacy list in
  the development guide.
- Document new scripts in [docs/SCRIPTS.md](docs/SCRIPTS.md) and new skills in [docs/SKILLS.md](docs/SKILLS.md).
- Use Bash and the Python standard library. Do not add dependencies.

## Credits and licences

- This repository was cloned from [ibeythedon/DREAM_OS-for-android-Tvs](https://github.com/ibeythedon/DREAM_OS-for-android-Tvs).
  The repository now lives at [kamalsoft/android-Tvs-launcher](https://github.com/kamalsoft/android-Tvs-launcher).
- [cleanyourtv](https://github.com/Gathin23/cleanyourtv) (MIT, (c) 2026 Gathin): ADB tools, the TV lists in `tvs/` and
  the launcher. The `launcher.patch` files in `templates/` are derived from its code, under the same licence.
- Settings icon in DreamOS: [Lucide](https://lucide.dev) (ISC). Inter Tight: SIL Open Font License 1.1 (licence file next
  to it in `templates/dreamos/assets/`).
- DreamOS Cinema's forest wallpaper and navigation sounds were generated for this template. The starter's wallpaper and
  sounds were generated for this repository (MIT).
- Everything else: MIT (`LICENSE`).

## License

MIT. See [LICENSE](LICENSE). Some bundled assets carry their own licences as noted above; check them before
redistributing a template.
