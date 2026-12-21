---
name: release
description: "Release a new version of TideReport: verify tests/lint, bump _tide_report_version, tag, create GitHub release with notes, and repoint the rolling v1 tag."
---

# TideReport Release Procedure

Follow these steps whenever the user asks to release, publish, or cut a new version of TideReport.

## Steps

1. **Pre-check:** Verify the working tree is clean (`git status`). Stop and ask the user if uncommitted changes exist.
2. **Verify quality gates:**
   ```fish
   fish -n conf.d/*.fish functions/*.fish completions/*.fish scripts/*.fish
   fish scripts/run_tests_isolated.fish
   env RUN_SLOW_TESTS=1 fish scripts/run_tests_isolated.fish
   ```
3. **Determine previous and next version:**
   - Find the previous release tag dynamically:
     ```fish
     git describe --tags --abbrev=0 --match 'v[0-9]*'
     ```
   - Confirm the next version tag (`vX.Y.Z`) with the user if unclear.
4. **Bump version:**
   - Update `set -g _tide_report_version "X.Y.Z"` (no `v` prefix) in `conf.d/tide_report.fish`.
   - Commit the bump following the commit format in `AGENTS.md`.
5. **Tag and push:**
   - Create tag: `git tag vX.Y.Z`
   - Push branch and tag: `git push origin main && git push origin vX.Y.Z`
6. **Create GitHub release:**
   - Write descriptive release notes (Highlights + Changes since previous tag, derived from `git log <prev>..vX.Y.Z --oneline`) to a temporary file.
   - Publish with a clear title:
     ```fish
     gh release create vX.Y.Z --title "Version X.Y.Z - <short description>" --notes-file <notes.md>
     ```
   - Never leave a release with only the default changelog link.
7. **Repoint the rolling `v2` tag** (so `fisher install MrBasa/TideReport@v2` installs the new release; leave `v1` at `v1.7.0` for Fish 3.x users):
   ```fish
   git tag -f v2 vX.Y.Z
   git push origin v2 --force
   ```

## One-off `v2` repoint only

```fish
git tag -f v2 <commit-or-version-tag>
git push origin v2 --force
```
