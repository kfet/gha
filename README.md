# kfet/gha

Shared GitHub Actions for kfet repos.

## `release-guard` (composite)

Add to a tag-triggered `release.yml`, **after** `actions/checkout`, **before**
the build/publish steps. Pin by full commit SHA (supply-chain safety):

```yaml
      - name: Guard release version
        uses: kfet/gha/release-guard@<full-40-char-sha>
```

It fails the release if the pushed tag `vX.Y.Z` does not equal the `VERSION`
file (when one exists) or is not the strictly-highest semver tag in the repo.
It no-ops on non-tag events, so it is safe in workflows that also run on
`workflow_dispatch`.

## Bumping consumers

Consumers are pinned by SHA and enumerated in [`CONSUMERS.txt`](./CONSUMERS.txt).
After cutting a new `kfet/gha` release, roll the pin out everywhere:

```bash
scripts/bump-consumers.sh            # bump all consumers to origin/main HEAD
scripts/bump-consumers.sh <sha>      # bump to a specific commit
scripts/bump-consumers.sh --dry-run  # preview
```

## Releasing kfet/gha itself

Bump `VERSION` + `CHANGELOG.md`, commit, tag `vX.Y.Z`, push the tag. Its own
release workflow dogfoods `./release-guard`.
