---
"start-kit": patch
---

Make generated modules and profiles work out of the box.

- Profiles with an empty `PROFILE_MODULES` (such as the one created by `start-kit new profile`) no longer fail with `unbound variable` on macOS's default bash 3.2.
- The module template created by `start-kit new module` now checks whether the command exists. Previously `check()` always failed, so every install ran the package manager again and `doctor` always reported FAIL.
