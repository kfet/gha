# Changelog

## [Unreleased]

## [0.2.3] - 2026-06-07

### Fixed

- **Drop `pipefail` in `bump-consumers.sh`.** `fetch_release_yml | grep -q`
  let `grep -q` close the pipe on first match, sending SIGPIPE (141) to the
  upstream `printf`; under `pipefail` that became the pipeline's status, so the
  `if` silently dropped any consumer whose `release.yml` was large enough to
  match before the write finished (fir, harb, til, poe-acp, airan, burnbox).
  Short files (firpty, slack-acp) slipped through, masking the bug. Discovery
  is now reliably 8/8.

## [0.2.2] - 2026-06-07

### Fixed

- **Discovery rides out secondary rate limits.** `bump-consumers.sh` fetch now
  distinguishes 404 (file absent, skip) from transient/abuse-rate-limit failures
  (exponential backoff 1-32s) and warns loudly if a repo still cannot be read,
  so a bump never silently misses a consumer. Verified stable at 8/8 across
  repeated runs.

## [0.2.1] - 2026-06-07

### Fixed

- **Robust consumer discovery.** `bump-consumers.sh` now fetches each
  `release.yml` via the GitHub raw media type with retries (the prior base64
  pipeline under `pipefail` silently dropped repos, finding only 2-3 of 8).
  Discovery is now stable. Note: `kfet/harborrs` is a redirect alias of
  `kfet/harb` (same repo id) so there are 8 distinct consumers, not 9.

## [0.2.0] - 2026-06-07

### Changed

- **Consumer discovery is now dynamic — `CONSUMERS.txt` removed.**
  `scripts/bump-consumers.sh` enumerates kfet repos via `gh repo list` and
  inspects each `release.yml` (GitHub code search is deliberately avoided — its
  index lags fresh pushes and under-reports). Added a `release` fir skill at
  `.fir/skills/release/SKILL.md` documenting release + rollout.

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
