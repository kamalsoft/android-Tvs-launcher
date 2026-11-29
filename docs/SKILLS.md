# Skills reference

The repository ships five agent skills under `skills/`. Each is a folder with a `SKILL.md` playbook, and sometimes
`scripts/` and `references/`. Skills are plain Markdown, so any agent that can read files and run shell commands can
follow them.

## Conventions

- **Frontmatter.** Every `SKILL.md` starts with `name` and `description`. The description is what an agent matches
  against user requests, so it lists the situations that should trigger the skill.
- **Paths.** Inside a skill, `<skill>` means the skill's own folder and `<repo>` means the repository root (two
  levels above `skills/<name>/`). Scripts resolve paths from their own location, so they work from any directory.
- **Remote tools.** Skill scripts talk to the TV through cleanyourtv's `tools/tv.py`, located by `CYT`.
- **Reversibility.** Each playbook requires a restore path before a change, and a check after each batch.

## The skills at a glance

| Skill | Use it for | Helper scripts | References |
|---|---|---|---|
| [`android-tv-makeover`](#android-tv-makeover) | The whole flow, start to finish | None (delegates) | None |
| [`android-tv-debloat`](#android-tv-debloat) | Finding and connecting to the TV, backup, diagnosis, debloat batches, extreme mode | `find_tv.sh`, `snapshot.sh`, `metrics.sh`, `shot.sh` | `quirks.md` |
| [`android-tv-launcher`](#android-tv-launcher) | Building and installing a launcher from a template; config; branding | None (uses `scripts/apply-template.sh`) | None |
| [`android-tv-launcher-design`](#android-tv-launcher-design) | Turning a Figma frame or mockup into a template, verified to the pixel | `px.py`, `bbox.py`, `frames.py`, `measure.sh`, `crop_to_frame.sh`, `svg_to_vector.py`, `fvar.py` | `figma-to-launcher.md` |
| [`android-tv-ui-sounds`](#android-tv-ui-sounds) | Startup, move and select sounds | `prepare_sound.sh`, `synth_ui_sound.sh` | `UiSounds.java` |

Plugin packaging: `.claude-plugin/plugin.json` describes the plugin `tv-makeover` (version 1.0.0, MIT).
`.claude-plugin/marketplace.json` lists it under the marketplace `tv-makeover-skills`. `CLAUDE.md` imports
`AGENTS.md`, so Claude Code reads the same instructions as other agents.

---

## `android-tv-makeover`

The orchestrator. It coordinates the other four and owns the **close-up**.

Phases (from its `SKILL.md`):

| Phase | Skill that does it | Result |
|---|---|---|
| 1. Find, connect, back up, diagnose | `android-tv-debloat` | Snapshot, baseline numbers, the real cause of slowness |
| 2. Debloat in batches | `android-tv-debloat` | Telemetry, ads and unused apps disabled, verified after each batch |
| 3. New home screen | `android-tv-launcher` | Launcher installed as Home, dock and inputs configured |
| 4. Custom look (optional) | `android-tv-launcher-design` | Template or new design, verified |
| 5. Sounds (optional) | `android-tv-ui-sounds` | Startup, move and select sounds |
| 6. Close up | This skill | Network ADB off, before/after table, restore instructions |

Before touching anything it has the agent: clone cleanyourtv and set up its venv; find the model among the `tvs/`
profiles with `find-tv-profile.sh`; run `doctor.sh`; identify the platform from the network name; set honest
expectations; and ask the owner to enable USB debugging and accept the computer with "Always allow".

Close-up checklist: before/after table (idle free memory, swap, idle CPU), the restore command, an offer to contribute
the debloat list back to cleanyourtv, and disabling network ADB (port 5555 is open to the whole LAN while it is on).
The agent checks from the computer that `nc -vz <tv ip> 5555` fails after a reboot.

---

## `android-tv-debloat`

Connect, back up, diagnose and debloat. Sections: 1 find and connect, 2 back up and diagnose (read-only), 3 ask, then
debloat in batches, 4 small safe speed-ups, 5 extreme performance mode.

Helper scripts in `skills/android-tv-debloat/scripts/`:

| Script | Purpose | Changes the TV? |
|---|---|---|
| `find_tv.sh` | Lists TV-like mDNS services (`_androidtvremote2`, `_googlecast`, `_adb-tls-connect`), the ARP table, and hosts answering on port 5555. Uses `dns-sd` (macOS) or `avahi-browse` (Linux). | No |
| `snapshot.sh <out_dir>` | One `tv.py --batch` session that saves `getprop`, package lists (`pm list packages -f`, `-d`, `-3`), all `settings`, Home and its claimants, memory, storage, CPU, GPU, display, TV inputs and Wi-Fi state. Prints a summary: model, Android, firmware, GPU, memory, Wi-Fi band and RSSI, top CPU users. | No (read only) |
| `metrics.sh <label> <out_dir>` | Samples `MemAvailable`, swap and idle CPU after a settle period. `REBOOT=1` reboots the TV first and waits for `sys.boot_completed` plus `WAIT` seconds (default 150). | **Yes, with `REBOOT=1`** |
| `shot.sh <out.png>` | Screenshot through `/sdcard` and prints the front activity. A black or 0-byte image over Netflix, HDMI or Live TV is the secure video layer, not a fault. | No |

Notes from the playbook: use `tv.py`, not the `adb` binary, because of macOS Local Network privacy. A `tv.py` probe
that hangs for 120 s usually means the TV is showing the "Allow USB debugging?" prompt. Compare measurements only
when taken the same way (after a reboot, with the same wait).

Field notes are in `references/quirks.md`: authorisation behavior, network ADB after reboot, Wi-Fi band isolation,
misleading load averages on Realtek and MediaTek, and the `gfxinfo` histogram artifact.

---

## `android-tv-launcher`

Builds, configures and installs the cleanyourtv launcher. The playbook sections are build prerequisites, configure
(`config.xml`), install and verify, and branding (name, splash, wallpaper, sounds).

It drives `scripts/apply-template.sh` and documents the `build-and-install.sh` behavior that the script calls:

- Asks the TV which app owns Home (`cmd package resolve-activity`), then disables that stock launcher unless
  `STOCK_LAUNCHER` says otherwise.
- Recognises four stock launchers: `com.google.android.tvlauncher`, `com.google.android.apps.tv.launcherx`,
  `com.google.android.leanbacklauncher`, `com.mitv.tvhome`. Anything else stops the install with a message.
- When Home is Android's chooser (two launchers tie), it selects the single known stock launcher among the claimants,
  or stops and asks.
- Optional accessibility services, off by default: `INPUT_KEY_SERVICE=1` (remote's Input button) and
  `HOME_KEY_SERVICE=1` (a Home button that sends `KEYCODE_ALL_APPS`).
- Rolls back Home if the new launcher does not become Home.

---

## `android-tv-launcher-design`

Turns a design (Figma frame, screenshot or brief) into a template and proves it matches. Sections: read the design,
units, assets, effects the TV cannot draw live, motion, verify against the design, measure the cost.

Helper scripts in `skills/android-tv-launcher-design/scripts/`:

| Script | Usage | Purpose |
|---|---|---|
| `px.py` | `python3 -I px.py design.png tv.png X,Y [X,Y ...]` | Prints the RGB at each point in both 8-bit RGB/RGBA PNGs. Pure Python, no Pillow. |
| `bbox.py` | `python3 -I bbox.py X0,Y0,X1,Y1 THRESHOLD image.png [...]` | Bounding box of near-white pixels in a region, per image. Checks text and icon placement. Threshold 245 to 250 for white text. |
| `frames.py` | `python3 -I frames.py dump1.txt [...]` | Per-frame CPU time (intended vsync to frame completed) and GPU time (draw start to GPU completed) from `dumpsys gfxinfo <pkg> framestats`. Use it instead of the gfxinfo GPU histogram. |
| `measure.sh <label> <out_dir>` | `TV_HOST=... CYT=... [PKG=com.gathin.tvhome] measure.sh label out` | Goes Home, resets gfxinfo, sends remote keys 0.45 s apart, dumps framestats, and summarises all runs with `frames.py`. The default `SEQS` is three runs separated by `|` (`22 22 22 21 21 21|20 22 22 20 21 21|19 19 22 20 22 19`); key codes are 19 up, 20 down, 21 left, 22 right. Sends input to the TV. |
| `crop_to_frame.sh <src> <out.jpg> NODE_W NODE_H LEFT TOP [FRAME_W FRAME_H] [QUALITY]` | Reproduces a Figma background as placed (object-cover, clipped to the frame). Often easier to download the export from Figma. |
| `svg_to_vector.py <icon.svg> <out.xml> [--density 2] [--color '#FFFFFFFF']` | Converts a simple SVG (Figma/Lucide export) to an Android VectorDrawable. Handles path, circle, rect, line, polyline and polygon. No group transforms: export flattened. |
| `fvar.py <font.ttf>...` | Prints the variation axes of a variable font. |

Reference `references/figma-to-launcher.md` maps a 1920x1080 frame to the launcher's layout and design units.

---

## `android-tv-ui-sounds`

Creates, prepares and wires three sounds: `sound_startup` (boot splash), `sound_move` (focus moves), `sound_select`
(OK). Sections: get the sounds, prepare each file, wire them into the launcher, verify.

Helper scripts in `skills/android-tv-ui-sounds/scripts/`:

| Script | Usage | Purpose |
|---|---|---|
| `prepare_sound.sh` | `prepare_sound.sh <in> <out.ogg> [PEAK_DB]` | Reports loudness and silences, trims silence at both ends, adds a 20 ms fade-out, optionally sets the peak (for example `-18` for move sounds), encodes OGG Vorbis. Needs ffmpeg and ffprobe. |
| `synth_ui_sound.sh` | `synth_ui_sound.sh move\|select\|startup <out.wav>` | Synthesises a starting point with ffmpeg alone (sine partials with envelopes). Then run `prepare_sound.sh`. |

The launcher side is `references/UiSounds.java`: a Java snippet from the launcher package `com.gathin.tvhome` that loads
the three sounds into a `SoundPool` with media-stream attributes, so they play at the TV's volume and a key press does
not touch the disk.

The playbook's section 1 includes AI sound-generator prompts for each role, and the rule to keep the owner's choice if
two files are identical or the move sound is much louder than select.

The `dreamos-cinema` template also ships `generate_move_swoosh.py`, which writes a 260 ms mono PCM source for the
navigation swoosh. FFmpeg then encodes the bundled OGG.
