---
"start-kit": minor
---

Validate input and make custom roots consistent across commands.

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
