---
"start-kit": patch
---

Make the release workflow safer.

- Stop without changes when there is no pending changeset.
- Stop with an error when the release tag already exists.
- Install Changesets from `devDependencies` without modifying `package.json`. Previously `npm install` added `dependencies` to `package.json` in the release commit.
- Use Node.js 22.
- Document that the version is read from `package.json` (the docs mentioned a `VERSION` file that does not exist).
