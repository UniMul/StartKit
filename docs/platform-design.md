# Platform Design

Support **macOS** and **Windows** while keeping modules as platform-neutral as possible.

## Platform detection

| `uname -s` | Platform | Supported package managers (default first) |
|---|---|---|
| `Darwin` | `macos` | `brew` |
| `MINGW*`, `MSYS*`, `CYGWIN*` | `windows` | `winget`, `scoop` |
| anything else | `unknown` | none |

## Package manager selection

- Without `START_KIT_PM`, the default package manager of the platform is used.
- `START_KIT_PM=<name>` selects another package manager. It must be supported on the current platform; otherwise installs fail and `start-kit doctor` reports `[FAIL]`.

## Package name mapping

Modules declare one package name per package manager:

```bash
MODULE_PACKAGE_BREW="git"
MODULE_PACKAGE_WINGET="Git.Git"
MODULE_PACKAGE_SCOOP="git"

install() { pm_install_module_package; }
```

An empty mapping for the selected package manager makes `pm_install_module_package` fail with `No package mapping for module ...`.
