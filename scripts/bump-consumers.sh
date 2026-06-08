#!/usr/bin/env bash
# Bump every consumer repo's `kfet/gha/release-guard@<sha>` pin to a target SHA.
#
# Usage:
#   scripts/bump-consumers.sh [<sha>] [--dry-run]
#
# <sha> defaults to the current origin/main HEAD of kfet/gha. Each consumer in
# CONSUMERS.txt is shallow-cloned, its release.yml pin rewritten, committed and
# pushed to main. Repos not yet pinned are reported and skipped (run the initial
# migration first). Requires `gh`/git auth with push rights.
set -euo pipefail

DRY=0; SHA=""
for a in "$@"; do
  case "$a" in
    --dry-run) DRY=1 ;;
    *) SHA="$a" ;;
  esac
done

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
if [ -z "$SHA" ]; then
  SHA="$(git ls-remote https://github.com/kfet/gha main | cut -f1)"
fi
echo "Target pin: kfet/gha/release-guard@$SHA  (dry-run=$DRY)"

WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
grep -vE '^[[:space:]]*#|^[[:space:]]*$' "$ROOT/CONSUMERS.txt" | while read -r repo; do
  repo="$(printf '%s' "$repo" | tr -d '[:space:]')"
  [ -z "$repo" ] && continue
  d="$WORK/$(basename "$repo")"
  git clone -q --depth 1 "https://github.com/$repo" "$d" || { echo "  $repo: clone FAILED"; continue; }
  wf="$d/.github/workflows/release.yml"
  if [ ! -f "$wf" ]; then echo "  $repo: no release.yml, skip"; continue; fi
  if ! grep -q 'kfet/gha/release-guard@' "$wf"; then
    echo "  $repo: not pinned yet (run migration), skip"; continue
  fi
  sed -i.bak -E "s#(kfet/gha/release-guard@)[0-9a-f]{7,40}#\1$SHA#g" "$wf" && rm -f "$wf.bak"
  if git -C "$d" diff --quiet; then echo "  $repo: already at $SHA"; continue; fi
  if [ "$DRY" = 1 ]; then echo "  $repo: WOULD bump -> $SHA"; continue; fi
  git -C "$d" commit -qam "ci: bump kfet/gha/release-guard to $SHA"
  git -C "$d" push -q origin HEAD:main && echo "  $repo: bumped -> $SHA"
done
echo "Done."
