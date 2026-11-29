# Templates

A template is a look for the Home screen that works on any TV in `tvs/`. Each folder has:

| File | What it is |
|---|---|
| `template.json` | Name, base cleanyourtv commit, and the design's config values (applied after the patch) |
| `launcher.patch` | The code and layout changes, against that cleanyourtv commit |
| `assets/res/` | Binary files copied into the launcher's `res/` (fonts, wallpapers, sounds) |
| `preview-*.png` | Screenshots from a real TV (optional) |

Build one for a TV (`--install` also installs it on `TV_HOST`):

```bash
scripts/find-tv-profile.sh <brand-and-model>
scripts/apply-template.sh dreamos-cinema --tv <matching-profile-folder>
```

The command above builds on the PC only. It leaves the TV untouched and writes the launcher project to
`build/dreamos-cinema/`. Add `--install` only after reviewing the profile and the proposed TV-side actions.
On Windows, run these Bash scripts from Git Bash or WSL. Start with `scripts/doctor.sh` to check PC prerequisites.

For a first TV test that makes the new launcher Home but does not disable the stock launcher package, use:

```bash
STOCK_LAUNCHER=none TV_HOST=<tv-ip> scripts/apply-template.sh dreamos-cinema \
  --tv <matching-profile-folder> --install
```

The selected Home app changes, but the stock package stays enabled. Use `TV_HOST=<tv-ip> tools/restore.sh` from
the generated working copy to return Home to the stock launcher. Review the profile and commands before running
an install.

## Rebuild the published DreamOS Cinema design

Open the repository folder in Codex and ask it to read `AGENTS.md`, this file, and the Android TV makeover,
launcher, and launcher-design skills. Then ask it to identify your TV profile and build `dreamos-cinema` without
connecting to the TV. The default dock is a starting point; use `--dock <comma-separated-package-ids>` to match
the apps installed on your TV. An absent or different package is not installed by the template.

Weather is off by default. To opt in, set both values at build time, for example:

```bash
scripts/apply-template.sh dreamos-cinema --tv <matching-profile-folder> \
  --set show_weather=true --set 'weather_city=Your city'
```

The launcher sends the chosen city to Open-Meteo for geocoding and current weather. It never reads device location.

Config is layered: `template.json` "config", then the TV's `profile.json` "launcher" values, then `--dock` and
`--set key=value`. Every key is documented in the launcher's `res/values/config.xml`.

| Template | Look |
|---|---|
| `dreamos-cinema` | Dark forest wallpaper, flat black app tiles, liquid-glass dock, optional city weather, restrained app animations and D-pad swoosh |
| `dreamos` | Photo wallpaper that blurs over the app grid, glass dock and settings button, Inter Tight, DreamOS splash and sounds |
| `starter` | cleanyourtv's stock look with all branding switches added but off; the base for a new design |
| `extreme` | For very old or weak TVs: the stock layout with every animation, effect, wallpaper and sound off (reuses starter's code) |

## Making a new template

1. Copy `starter/` to `templates/<name>/` and set `name`, `title`, `description` in `template.json`.
2. Build it into a working copy (`scripts/apply-template.sh <name>`), change the code in `build/<name>/launcher`
   (the android-tv-launcher-design skill walks through a Figma frame), and replace the assets.
3. Regenerate the patch from the working copy: `cd build/<name> && git add -A launcher && git diff --cached -- launcher
   ':(exclude)*.ttf' ':(exclude)*.jpg' ':(exclude)*.png' ':(exclude)*.ogg' > ../../templates/<name>/launcher.patch`
   (binary files stay in `assets/res/`), then rebuild from scratch to check it applies.
4. Lay out for a 1920x1080 frame and keep `design_width_dp` at 960, so the template looks the same on TVs that
   report another density.
