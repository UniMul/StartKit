# Module Specification

## Metadata

```bash
MODULE_NAME=""
MODULE_DESCRIPTION=""
MODULE_DEPENDS=()
MODULE_MANUAL_DOCS=()
MODULE_SUPPORTS_VERSION=false
MODULE_SUPPORTED_PLATFORMS=("macos" "windows")
MODULE_PACKAGE_BREW=""
MODULE_PACKAGE_WINGET=""
MODULE_PACKAGE_SCOOP=""
```

## Dependencies

`MODULE_DEPENDS` lists module names that must be installed first.

When `start-kit install module <name>` runs:

1. The module's own `MODULE_SUPPORTED_PLATFORMS` is checked. Unsupported modules fail before any dependency is installed.
2. Missing dependencies are collected recursively and shown once for confirmation (skipped with `--yes`; `--dry-run` only lists them).
3. Dependencies are installed depth-first. A module shared by several dependencies is installed once per command.
4. The module itself is installed (`check` → `plan` → `install` → `post_install`) and verified with `doctor`.

Circular dependencies, including a module depending on itself, fail with `circular dependency detected: A -> B -> A`.

Modules are loaded into one shared shell context. Module code must not rely on variables or functions defined by another module.

## Functions

Every module must define these functions. A missing function makes the module fail to load.

| Function | Purpose |
|---|---|
| `check()` | Succeed when the tool is already installed. Install steps are skipped then |
| `plan()` | Describe what will be done (also runs in `--dry-run`) |
| `install()` | Install the tool, usually with `pm_install_module_package` |
| `post_install()` | Optional setup after installing |
| `doctor()` | Return `0` (OK), `2` (WARN) or another status (FAIL) |

## Optional metadata

- `MODULE_SUPPORTS_VERSION=true` allows `install module <name> --version <value>`; the value is available as `START_KIT_VERSION`.
- `MODULE_MANUAL_DOCS` lists files (relative to the module directory) with manual steps. Their paths are shown after installing and in `--dry-run`.
