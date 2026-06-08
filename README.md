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

Consumers are pinned by SHA and **discovered live** (no manifest) — the script
enumerates kfet repos and inspects each `release.yml`. After cutting a new
`kfet/gha` release, roll the pin out everywhere:

```bash
scripts/bump-consumers.sh            # bump all consumers to origin/main HEAD
scripts/bump-consumers.sh <sha>      # bump to a specific commit
scripts/bump-consumers.sh --dry-run  # preview
```

Discovery deliberately avoids `gh search code` (its index lags fresh pushes);
it enumerates `gh repo list kfet` and reads each repo's `release.yml`.

## Releasing kfet/gha itself

Bump `VERSION` + `CHANGELOG.md`, commit, tag `vX.Y.Z`, push the tag. Its own
release workflow dogfoods `./release-guard`.

## `release` skill

This repo ships a fir skill at `.fir/skills/release/SKILL.md` covering how to
cut a kfet release and propagate pin bumps. Install it anywhere with
`install_package github.com/kfet/gha`.
