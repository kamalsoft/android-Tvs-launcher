# Development guide

How to change this repository safely: conventions, the checks that exist, the procedures for each kind of change, and
the known issues found while writing these docs.

## Ground rules

1. **Reversible by default.** A change to a TV must have a restore path. Scripts disable packages, never uninstall
   them. Settings are recorded before they change.
2. **Owner data stays out.** Never commit IP addresses, Wi-Fi names, account names, or personal locations. This
   includes weather cities. Local-only folders (`build/`, `backup/`, `extreme-state-*.txt`) are git-ignored or
   kept out of the repository.
3. **Small, verified steps.** Change one thing, run the check for it, then the next.
4. **No new dependencies.** Scripts use Bash and the Python standard library. Do not add a package manager, a Python
   requirement, or a build step to this repository.

## Conventions

### Shell scripts

- Start with `#!/usr/bin/env bash` and `set -euo pipefail`.
- The header comment block is the documentation. It has a one-line purpose, a `Usage:` line, and the environment
  variables read. `tv-remote.sh` prints its own usage from its header with `sed -n '2,13p' "$0"`.
- Resolve the repository root from the script's location: `ROOT="$(cd "$(dirname "$0")/.." && pwd)"`. Do not assume
  the current directory, except for `CYT` and `STATE`, which are documented as defaulting to it.
- Require TV-facing variables explicitly: `: "${TV_HOST:?set TV_HOST to the TV IP}"`.
- Anything that changes a TV supports `--dry-run` or prints the commands before running them (see
  `extreme-performance.sh`).
- Use `tv.py` (through `CYT`) for ADB, not the `adb` binary, unless the feature needs `adb` or `scrcpy` (see
  `tv-remote.sh`).

### Python

- Run with `python3 -I` (isolated mode: ignores the environment and the current directory on `sys.path`). Scripts and
  skills document this in their usage lines.
- Standard library only. Pixel tools read PNGs by hand (`px.py`) so Pillow is not needed.
- Module docstring or leading comment gives the usage.

### Skills

- Each skill has `SKILL.md` with `name` and `description` frontmatter. The description lists the trigger situations.
- Refer to paths as `<skill>` and `<repo>`, as the existing skills do.
- A playbook says what to ask the owner, what to check after each step, and how to restore.

### Templates and profiles

See [TEMPLATES.md](TEMPLATES.md) and [TV-PROFILES.md](TV-PROFILES.md). Patches are generated from the working copy,
not written by hand. Binary assets go in `assets/res/`.

## Checks that exist

No automated test suite exists for this repository's own code. The checks below are what it currently supports. Each
was run while writing these docs.

| Check | Command | What it proves | Last result |
|---|---|---|---|
| Shell syntax | `for f in scripts/*.sh skills/*/scripts/*.sh; do bash -n "$f"; done` | Every shell script parses | All 14 passed |
| Python syntax | `python3 -m py_compile scripts/*.py skills/*/scripts/*.py templates/*/generate_move_swoosh.py` | Every Python file compiles | All passed (remove the generated `__pycache__` afterwards) |
| Prerequisites | `scripts/doctor.sh` | Python, git, nc, JDK 17+, SDK 34, ffmpeg | Passed on the documenting machine |
| Index is current | Run `build_tv_index.py` on a copy of `tvs/`, then `diff` against `tvs/INDEX.md` | The generator reproduces the committed index | Identical |
| Config keys are validated | `launcher_config.py <config.xml> --set no_such_key=1` | Unknown keys fail | Fails with `config.xml has no key` |
| Profile lookup | `scripts/find-tv-profile.sh <words>` | Matching works | Returns the expected folders |
| Upstream launcher tests | In a built copy, `python3 -m unittest discover -s tests -v` | cleanyourtv's launcher and tool guards | 58 tests: 1 error and 1 failure, both in `test_hebrew_resources` |

The upstream tests are cleanyourtv's, not this repository's. They run against a local build in `build/`. Their current
Hebrew-resource failures belong to that build and are not caused by anything in this repository. Fix them upstream or
in the template's patch, and record the result.

To run a check that changes files, copy the files first. `build_tv_index.py` writes `tvs/INDEX.md` in place.

Recommended checks for TV-facing changes, which cannot be automated: run `extreme-performance.sh status` and
`--dry-run` before `apply`, and take a screenshot with `shot.sh` after each batch.

## Procedures

### Adding or changing a script

1. Write the header comment (purpose, usage, environment, side effects).
2. Make it safe to run twice. Check for an existing state file before writing another.
3. Run `bash -n` or `py_compile`.
4. Add it to [SCRIPTS.md](SCRIPTS.md) (or [SKILLS.md](SKILLS.md) for skill scripts), and to the table in the README.
5. If it changes a TV, add the restore step to the playbook that uses it.

### Adding a skill

1. Create `skills/<name>/SKILL.md` with frontmatter.
2. Put scripts in `skills/<name>/scripts/` and references in `skills/<name>/references/`.
3. Add the skill to `AGENTS.md`, `README.md` and [SKILLS.md](SKILLS.md).
4. If the skill is part of the makeover flow, add its phase to `skills/android-tv-makeover/SKILL.md`.

### Adding a template

Follow [TEMPLATES.md](TEMPLATES.md#making-a-template). Then add the template to the table in `templates/README.md`,
`AGENTS.md` and the README.

### Adding a TV profile

Follow [TV-PROFILES.md](TV-PROFILES.md#adding-a-tv). Then regenerate `tvs/INDEX.md` and check its diff.

### Syncing upstream TV lists

Run `scripts/sync-tv-profiles.sh`. The script rebuilds `tvs/INDEX.md` itself. Review the diff for overwritten files,
and commit upstream changes separately from local edits to `profile.json` and `notes.md`.

### Updating the cleanyourtv base

See [TEMPLATES.md](TEMPLATES.md#upgrading-the-cleanyourtv-base).

### Committing

Use one logical change per commit. Keep generated and local files out of the commit: `build/` is ignored, and the
state files and screenshots from a run should not be added.

## Known issues

These were found while writing the documentation. Each is confirmed unless marked otherwise. None is fixed by this
documentation work.

1. **Untracked files need a decision.** `git status` shows three untracked files:
   - `recent-row.patch` (repository root, 2835 lines): a launcher patch that adds a recent-apps row. It contains a line
     a `weather_city` string set to a real city, a personal location. Do not commit it as it is. Remove the
     location, or keep the file out of the repository.
   - `scripts/tv-remote.sh`: a complete script, documented in [SCRIPTS.md](SCRIPTS.md#tv-remotesh). Commit it if it
     should ship.
   - `tv.png` (repository root): nothing references it. Delete it or reference it.
2. **Plugin metadata still names another repository.** The README now uses `kamalsoft/android-Tvs-launcher` for
   cloning and plugin install. `.claude-plugin/plugin.json` and `marketplace.json` still name `paisanos-io`. Update
   them to the same repository.
3. **Few profiles have `profile.json`.** `tvs/README.md` says folders this repository adds "also have" a
   `profile.json`. Only `hitachi-cdh-le504ksmart20` does. `apply-template.sh --tv` prints a note for the others.
4. **The `starter` description and values disagree.** Its description says "Every switch starts off", but its
   `config` sets `ambient_glow` and `header_pills` to `true`. The `templates/README.md` table repeats the claim.
   Decide which is intended and fix the other.
5. **A misspelled nested config path is silent.** `launcher_config.py --json template.json:confg` prints `set nothing`
   and exits 0 (reproduced). A typo in the layer path builds a launcher with the wrong config and no error. Fix:
   make `launcher_config.py` fail when a nested key is missing.
6. **`doctor.sh` does not check everything the docs require.** It omits `rsync` (needed by `sync-tv-profiles.sh`), `adb`
   and `scrcpy` (needed by `tv-remote.sh`), and the cleanyourtv clone with its `tools/venv`.
7. **`sync-tv-profiles.sh` overwrites local edits to upstream-owned files.** It runs `rsync` without `--delete` and
   without a check. Local changes to `debloat.txt` in a folder upstream also has are overwritten. Review the diff, or
   change the script to refuse on a dirty tree.
8. **`tvs/*/config.json` is not read by the build.** Several folders have one, and it looks like it configures the
   launcher. `apply-template.sh` reads only `profile.json`. Either document the file as reference only, or read it.
9. **Licence caution for `dreamos`.** Its `licenses` entry says the wallpaper and sounds are the owner's artwork, to
   be checked before redistributing. Do not publish that template's assets until the terms are confirmed.

## Privacy

Before any commit or public share, search the changed files for:

- IP addresses (`192.168.`, `10.`, `172.16.` to `172.31.`)
- Wi-Fi or SSID names taken from `dumpsys wifi` output
- Account or profile names from the TV
- Personal locations (weather cities, addresses)

Replace them with placeholders such as `192.168.x.x` and `<city>`.
