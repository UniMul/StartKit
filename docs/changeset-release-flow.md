# Changeset Release Flow

## Goal

Use Changesets as the source of truth for release notes, and update `CHANGELOG.md` automatically during the release process.

---

## Flow

```text
Pull Request
  ↓
Add .changeset/*.md
  ↓
Merge into main
  ↓
Run release workflow
  ↓
npx changeset version
  ↓
CHANGELOG.md updated automatically
  ↓
package.json version updated
  ↓
Commit generated release changes
  ↓
Create git tag
  ↓
Create GitHub Release
```

---

## Required files

- `.changeset/config.json`
- `CHANGELOG.md`
- release workflow

---

## Release workflow behavior

The release workflow (`.github/workflows/release-with-changelog.yml`) runs:

1. stop without changes when `.changeset/` has no pending changeset
2. install Changesets from `devDependencies` (`npm install --no-package-lock`, so `package.json` is not modified)
3. run `npx changeset version`
4. read the version from `package.json`
5. stop if the tag `v<version>` already exists
6. commit `package.json`, `CHANGELOG.md` and `.changeset/`, then push
7. create and push the tag
8. create GitHub Release

---

## Important note

`CHANGELOG.md` should **not** be edited manually for normal releases.

Normal release history should be generated from `.changeset/*.md`.

Manual edits are acceptable only for:
- initial bootstrap
- migration
- correcting obvious formatting issues
