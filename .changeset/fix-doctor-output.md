---
"start-kit": patch
---

Make `start-kit doctor module` and `start-kit doctor profile` report their results.

- Every module check is shown as `[OK]`, `[WARN]` or `[FAIL]`. Previously these commands printed nothing and only set the exit status.
- `doctor profile` checks every module instead of stopping at the first failure, and prints a summary (`doctor summary: 2 ok, 1 warn, 0 fail`).
- Exit status is `1` when any check fails and `0` otherwise; warnings no longer exit with `2`.
- `start-kit doctor` exits with `1` when the selected package manager is not supported on the platform, and warns on unknown platforms.
- Modules that do not support the current platform are skipped with a warning.
