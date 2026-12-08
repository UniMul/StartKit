---
"start-kit": patch
---

Make the `START_KIT_PM` environment variable work, so Windows users can install with Scoop (`START_KIT_PM=scoop`). Previously the value was always reset, and Scoop was never used.

A package manager that is not supported on the current platform (for example `scoop` on macOS) is now rejected with a clear error, and `start-kit doctor` reports it as `[FAIL]`.
