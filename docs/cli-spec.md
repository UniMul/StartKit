# CLI Specification

## Commands

- `start-kit init`
- `start-kit help`
- `start-kit install module <name> [--version <value>] [--yes] [--dry-run]`
- `start-kit install profile <name> [--yes] [--dry-run]`
- `start-kit doctor`
- `start-kit doctor module <name>`
- `start-kit doctor profile <name>`
- `start-kit list modules`
- `start-kit list profiles`
- `start-kit new module <name> [--custom <root>]`
- `start-kit new profile <name> [--custom <root>]`
- `start-kit version`
- `start-kit --version`
- `start-kit -v`

## Names

Module and profile names may contain letters, digits, `.`, `_` and `-`, and must start with a letter or digit. Other names (for example `../x` or names with spaces) are rejected.

## Install options

| Option | Meaning |
|---|---|
| `--yes` | Install missing dependencies without asking |
| `--dry-run` | Show what would be installed. Module files are still sourced and `plan()` runs; `install()` does not |
| `--version <value>` | `install module` only. Passed to the module as `START_KIT_VERSION`. Fails unless the module sets `MODULE_SUPPORTS_VERSION=true` |

## List

`list modules` and `list profiles` show every name that `install` can resolve: core, `custom/` and every valid root in `custom/paths.txt`.

## Doctor

`start-kit doctor`, `start-kit doctor module <name>` and `start-kit doctor profile <name>` report every check as `[OK]`, `[WARN]` or `[FAIL]`.

| Command | Checks |
|---|---|
| `doctor` | StartKit version, platform, selected package manager, package manager command |
| `doctor module <name>` | the module's `doctor()` (skipped with `[WARN]` when the module does not support the platform) |
| `doctor profile <name>` | `doctor()` of every module in `PROFILE_MODULES`, followed by a summary line. Optional modules are listed but not checked |

A module's `doctor()` returns `0` for OK, `2` for WARN and any other status for FAIL.

Exit status:

- `1` if at least one check failed
- `0` otherwise (warnings do not change the exit status)

`doctor profile` checks every module even after a failure, so the summary shows all problems at once.
