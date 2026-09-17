---
name: release
description: Cut a release for a kfet repo (bump VERSION + CHANGELOG, tag, push) and, for kfet/gha, roll the new release-guard SHA out to every consumer repo discovered live via gh.
---

# release

Release a kfet repo, and propagate `kfet/gha/release-guard` pin bumps.

## Cut a release (any kfet repo)

The `release-guard` CI step **rejects** a tag that isn't `v<VERSION>` or isn't
the strictly-highest semver tag. So:

1. Check the current ceiling first — never reuse or go below it:
   ```bash
   git tag --list 'v*' --sort=-v:refname | head -3
   ```
2. Bump `VERSION` and add a dated `## [X.Y.Z]` section to `CHANGELOG.md`
   (strictly above the previous highest version) by moving the accumulated
   `## [Unreleased]` entries into it.

   **That section IS the GitHub release body**, verbatim — where the release
   workflow derives its notes from `CHANGELOG.md` rather than letting
   GoReleaser generate a commit list. So write the entries for someone reading
   the release page with no access to the diff: what changed and why it
   mattered, not a subject line. An empty or missing section means an
   unreadable release, and repos that wire the extractor into `make publish`
   will refuse to push the tag at all.
3. `git commit -m "release: vX.Y.Z"`, then a signed tag and push:
   ```bash
   git tag -s vX.Y.Z -m vX.Y.Z && git push origin main && git push origin vX.Y.Z
   ```
4. Confirm the `release` workflow is green (`gh run list --workflow release -L1`).
   If the guard fails, you picked a non-monotonic or mismatched version — fix
   `VERSION`/tag and retag.

## Roll out a kfet/gha release to consumers

Consumers pin `uses: kfet/gha/release-guard@<sha>` by **full commit SHA**
(supply-chain safety). After releasing `kfet/gha`, bump every consumer:

```bash
cd <kfet/gha checkout>
scripts/bump-consumers.sh            # bump all to origin/main HEAD
scripts/bump-consumers.sh <sha>      # bump to a specific commit
scripts/bump-consumers.sh --dry-run  # preview
```

The pin SHA to use is the **kfet/gha release commit SHA** (`git rev-parse <tag>`).

## Discovering consumers (no manifest)

There is deliberately no consumer manifest — discover live. **Do not use
`gh search code`**: its index lags fresh pushes and silently under-reports.
Enumerate repos and read each `release.yml` instead:

```bash
for r in $(gh repo list kfet --limit 300 --no-archived --json nameWithOwner -q '.[].nameWithOwner'); do
  gh api "repos/$r/contents/.github/workflows/release.yml" -q .content 2>/dev/null \
    | base64 -d 2>/dev/null | grep -ql 'kfet/gha/release-guard' && echo "$r"
done
```

`bump-consumers.sh` uses exactly this method (with a one-shot retry per repo to
absorb transient API errors).
