# Changelog

## 0.3.0

### Minor Changes

- [#13](https://github.com/UniMul/StartKit/pull/13) [`7916c2a`](https://github.com/UniMul/StartKit/commit/7916c2a8910add993d6fabeb68bf0d2fbda6e117) Thanks [@UniMul](https://github.com/UniMul)! - Validate input and make custom roots consistent across commands.

  **Behaviour changes**

  - Module and profile names must use letters, digits, `.`, `_` or `-` and start with a letter or digit. Names such as `../x`, names with spaces or shell characters are rejected by `install`, `doctor` and `new`.
  - `--custom <root>` and entries in `custom/paths.txt` must be names separated by `/`. Invalid entries in `custom/paths.txt` (such as `../x` or `/abs`) are ignored with a warning instead of resolving files outside `custom/`.
  - `install module <name> --version <value>` fails unless the module sets `MODULE_SUPPORTS_VERSION=true`. Previously the value was passed silently.

  **Improvements**

  - `list modules` and `list profiles` include modules and profiles from every root in `custom/paths.txt`.
  - `custom/paths.txt` supports comments after an entry (`personal # my modules`) and files without a final newline.
  - Paths in `MODULE_MANUAL_DOCS` are shown after installing a module and in `--dry-run`.
  - The Platform Smoke Test workflow now runs `scripts/package-manager-smoke-test.sh`.
  - Document `init`, `help`, `--custom`, install options, names and module functions in `docs/`.

### Patch Changes

- [#11](https://github.com/UniMul/StartKit/pull/11) [`0bab70e`](https://github.com/UniMul/StartKit/commit/0bab70efb3bb8309b840686182cf9cb699f05aa6) Thanks [@UniMul](https://github.com/UniMul)! - Make generated modules and profiles work out of the box.

  - Profiles with an empty `PROFILE_MODULES` (such as the one created by `start-kit new profile`) no longer fail with `unbound variable` on macOS's default bash 3.2.
  - The module template created by `start-kit new module` now checks whether the command exists. Previously `check()` always failed, so every install ran the package manager again and `doctor` always reported FAIL.

- [#8](https://github.com/UniMul/StartKit/pull/8) [`37d8fc7`](https://github.com/UniMul/StartKit/commit/37d8fc7f1deb0a4da85dc4870ed9a8354ea148fc) Thanks [@UniMul](https://github.com/UniMul)! - Fix dependency resolution in `start-kit install`.

  - A module with dependencies is now installed itself. Previously only its dependencies were installed, because loading a dependency replaced the parent module's hooks.
  - Circular dependencies are detected and reported (for example `circular dependency detected: A -> B -> A`) instead of recursing forever.
  - The dependency confirmation prompt is shown once for the whole dependency tree instead of once per nesting level.
  - A module's `MODULE_SUPPORTED_PLATFORMS` is checked before its dependencies are installed.
  - Add regression tests (`bash tests/run.sh`) and run them on Linux and on macOS bash 3.2 in PR Check.

- [#10](https://github.com/UniMul/StartKit/pull/10) [`9bb0500`](https://github.com/UniMul/StartKit/commit/9bb05003c6228d3937af26b8193be92d3cc1bb90) Thanks [@UniMul](https://github.com/UniMul)! - Make `start-kit doctor module` and `start-kit doctor profile` report their results.

  - Every module check is shown as `[OK]`, `[WARN]` or `[FAIL]`. Previously these commands printed nothing and only set the exit status.
  - `doctor profile` checks every module instead of stopping at the first failure, and prints a summary (`doctor summary: 2 ok, 1 warn, 0 fail`).
  - Exit status is `1` when any check fails and `0` otherwise; warnings no longer exit with `2`.
  - `start-kit doctor` exits with `1` when the selected package manager is not supported on the platform, and warns on unknown platforms.
  - Modules that do not support the current platform are skipped with a warning.

- [#9](https://github.com/UniMul/StartKit/pull/9) [`62feb25`](https://github.com/UniMul/StartKit/commit/62feb251c41ec8108c7d6d41f5e624fc6d1fa31a) Thanks [@UniMul](https://github.com/UniMul)! - Make the `START_KIT_PM` environment variable work, so Windows users can install with Scoop (`START_KIT_PM=scoop`). Previously the value was always reset, and Scoop was never used.

  A package manager that is not supported on the current platform (for example `scoop` on macOS) is now rejected with a clear error, and `start-kit doctor` reports it as `[FAIL]`.

- [#12](https://github.com/UniMul/StartKit/pull/12) [`ad5e7cf`](https://github.com/UniMul/StartKit/commit/ad5e7cfcc47f2d0d66b7ea3d6db54461f44bd691) Thanks [@UniMul](https://github.com/UniMul)! - Make the release workflow safer.

  - Stop without changes when there is no pending changeset.
  - Stop with an error when the release tag already exists.
  - Install Changesets from `devDependencies` without modifying `package.json`. Previously `npm install` added `dependencies` to `package.json` in the release commit.
  - Use Node.js 22.
  - Document that the version is read from `package.json` (the docs mentioned a `VERSION` file that does not exist).

## 0.2.0

### Minor Changes

- [#2](https://github.com/UniMul/StartKit/pull/2) [`00069a0`](https://github.com/UniMul/StartKit/commit/00069a08f18667c4d841b9bd8999d4775b6575ce) Thanks [@UniMul](https://github.com/UniMul)! - Add the v0.2.0 release with improved setup, customization, and validation workflows.

  This release includes:

  - add `start-kit init` for initial setup flow
  - add custom resolution based on `custom/paths.txt`
  - improve README and setup documentation
  - add `CHANGELOG.md`
  - add package manager smoke test workflow and script

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/)
and this project uses [Changesets](https://github.com/changesets/changesets).

---

## [0.1.0] - Initial release

### Added

- Initial StartKit core
- Module / Profile architecture
- CLI implementation
- Dependency resolution with confirmation UX
- macOS / Windows platform abstraction
- changeset-based release workflow
