# Templates

A **template** is a look for the TV's Home screen. It is a patch against a pinned cleanyourtv commit, plus the binary
assets and the config values that go with it. Any template works with any TV profile in `tvs/`.

The short user guide is `templates/README.md`. This page is the reference for the format and the contents.

## Folder layout

```text
templates/<name>/
├── template.json          manifest: name, base commit, patch and asset paths, canvas, config values, licences
├── launcher.patch         code and layout changes, a git diff against launcher/ at base.commit
├── assets/res/           binary files copied into the launcher's res/ (fonts, wallpapers, sounds, drawables)
├── assets/*.txt          licence files for those assets, copied to the launcher root
├── preview-*.png         screenshots taken on a real TV (optional)
├── README.md             what the template looks like and how to build it
└── (optional)            generators and helpers, e.g. generate_move_swoosh.py, assets/logos/
```

`templates/extreme/` has no patch or assets of its own. Its manifest points at `../starter/`.

## `template.json` schema

| Key | Type | Required | Meaning |
|---|---|---|---|
| `name` | string | yes | Folder name and the argument to `apply-template.sh`. |
| `title` | string | yes | Display name. |
| `description` | string | yes | One paragraph. |
| `base` | object | yes | `{ "repo": "<url>", "commit": "<sha>" }`. The cleanyourtv commit the patch was made against. `apply-template.sh` reads `base.commit`. |
| `patch` | path | no | Default `launcher.patch`. Relative to the manifest folder. Can point at another template (`../starter/launcher.patch`). |
| `assets` | path | no | Default `assets/res`. Same rule. |
| `canvas` | object | no | `width_px`, `height_px` (the design frame, 1920x1080 for all templates here) and `design_width_dp` (the dp width the layout is drawn in). |
| `config` | object | no | Config values, layer 1 of the configuration. Keys must exist in the launcher's `config.xml`. See [CONFIG.md](CONFIG.md). |
| `licenses` | object | no | Human-readable licence entries for code, font, icons, wallpaper and sounds. Check these before publishing a template. |

The build reads only `base.commit`, `patch` and `assets` from the manifest. The rest is documentation or config.

## The four templates

| Template | Look | Patch lines | Config highlights | Licence notes |
|---|---|---|---|---|
| `dreamos-cinema` | Dark forest wallpaper, flat black app tiles with white marks, liquid-glass dock, optional weather, restrained transitions, D-pad swoosh | 2814 | `dock_top_dp` 411, `columns` 6, `ui_sounds` on (move only), `brand_name` empty, `boot_splash` off, `show_weather` off, `design_width_dp` 960 | Code MIT (derived from cleanyourtv). Font Inter Tight (OFL 1.1). Icons Lucide (ISC). Wallpaper and sounds generated for this project. |
| `dreamos` | Photo wallpaper that blurs over the app grid, glass dock and settings button, Inter Tight, DreamOS boot splash and sounds | 1803 | `brand_name` "DreamOS", `boot_splash` on, `dock_top_dp` 424, `columns` 4, `design_width_dp` 960 | Wallpaper and sounds are the owner's artwork. Check terms before redistributing. |
| `starter` | cleanyourtv's stock look with the branding switches added | 962 | `ambient_glow` true, `header_pills` true, `dock_top_dp` -1, `builtin_wallpaper` false, `ui_sounds` false, `design_width_dp` 0 | Wallpaper and sounds generated with ffmpeg for this repository (MIT). |
| `extreme` | The stock layout with every animation, effect, glow, wallpaper, splash and sound off | Uses starter's | `animations` false, `advanced_effects` false, `reduced_motion` true, `sky_intensity` 0, `show_stats` false, `cinematic_home` false | Code MIT (derived from cleanyourtv). |

The `starter` manifest's description says "Every switch starts off". Its `config` sets `ambient_glow` and `header_pills`
to `true`. The description and the values disagree. See [DEVELOPMENT.md](DEVELOPMENT.md#known-issues).

## How a build uses a template

`apply-template.sh <name>` runs these steps. Each one is recorded in [SCRIPTS.md](SCRIPTS.md#apply-templatesh).

1. Reads `base.commit`, `patch`, `assets` from `template.json`.
2. Checks out that cleanyourtv commit in `build/<name>/` (resetting it).
3. Applies `launcher.patch` with `git apply`.
4. Copies `assets/res/` into the launcher's `res/` and licence `*.txt` files into `launcher/`.
5. Writes config values: `template.json:config`, then the TV profile, then `--dock` and `--set`.
6. Builds with Gradle, or installs with `build-and-install.sh`.

## Making a template

Starting point: copy `starter/` (it has the most switches and no look of its own).

1. Copy the folder to `templates/<name>/`. Set `name`, `title` and `description` in `template.json`. Keep `base` as
   it is unless you are moving to a newer cleanyourtv commit.
2. Build it: `scripts/apply-template.sh <name> --tv <profile>`. The working copy is `build/<name>/`.
3. Edit the code in `build/<name>/launcher`. The `android-tv-launcher-design` skill walks through a Figma frame.
   Replace the files under `assets/res/`.
4. Regenerate the patch from the working copy. Binary files stay out of the patch and live in `assets/res/`:

   ```bash
   cd build/<name>
   git add -A launcher
   git diff --cached -- launcher ':(exclude)*.ttf' ':(exclude)*.jpg' ':(exclude)*.png' ':(exclude)*.ogg' \
     > ../../templates/<name>/launcher.patch
   ```

5. Rebuild from scratch to prove the patch applies: delete `build/<name>/` and run step 2 again.
6. Lay out for a 1920x1080 frame, and keep `design_width_dp` at 960 so the template looks the same on TVs that report
   a different density. Verify on a real TV (see the design skill's verification section).

## Changing a template

Edits made directly in `build/<name>/launcher` are lost the next time `apply-template.sh` runs, because the working
copy is reset. Capture them into `launcher.patch` (step 4 above) first. Then keep the source of truth in the patch.

## Upgrading the cleanyourtv base

The patch is a diff against one commit. To move a template to a newer cleanyourtv commit:

1. Change `base.commit` in `template.json`.
2. Run `apply-template.sh <name>`. The patch must apply cleanly. A failure means the upstream files it touches changed.
3. Fix the conflicting hunks in the working copy, then regenerate the patch (step 4 above).

Nothing in this repository automates that. It is a manual procedure.
