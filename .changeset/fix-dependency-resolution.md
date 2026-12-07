---
"start-kit": patch
---

Fix dependency resolution in `start-kit install`.

- A module with dependencies is now installed itself. Previously only its dependencies were installed, because loading a dependency replaced the parent module's hooks.
- Circular dependencies are detected and reported (for example `circular dependency detected: A -> B -> A`) instead of recursing forever.
- The dependency confirmation prompt is shown once for the whole dependency tree instead of once per nesting level.
- A module's `MODULE_SUPPORTED_PLATFORMS` is checked before its dependencies are installed.
- Add regression tests (`bash tests/run.sh`) and run them on Linux and on macOS bash 3.2 in PR Check.
