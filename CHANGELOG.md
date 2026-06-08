# Changelog

## [Unreleased]

## [0.1.0] - 2026-06-07

### Added

- **`release-guard` composite action.** Fails a tag-push release unless the
  pushed tag equals the repo's `VERSION` file (when present) and is the
  strictly-highest semver tag — preventing a release commit from overwriting a
  higher `VERSION` with a lower one (the bug that let poe-acp `v0.18.3` publish
  after `v0.19.0`). No-ops on non-tag events. Self-fetches tags, so it is
  independent of checkout depth.
- **`CONSUMERS.txt`** manifest of repos that pin this action, plus
  **`scripts/bump-consumers.sh`** to roll a new `kfet/gha` SHA out to all of
  them on demand.
