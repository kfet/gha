#!/usr/bin/env bash
# Discover every kfet repo that pins kfet/gha/release-guard and bump the pin to
# a target SHA. Discovery is dynamic — it enumerates kfet repos and inspects each
# release.yml (GitHub *code search* is NOT used: its index lags fresh pushes).
#
# Usage: scripts/bump-consumers.sh [<sha>] [--dry-run]
#   <sha> defaults to kfet/gha origin/main HEAD.
set -euo pipefail
DRY=0; SHA=""
for a in "$@"; do case "$a" in --dry-run) DRY=1;; *) SHA="$a";; esac; done
[ -n "$SHA" ] || SHA="$(git ls-remote https://github.com/kfet/gha main | cut -f1)"
echo "Target: kfet/gha/release-guard@$SHA  (dry-run=$DRY)"

# release.yml content on a repo's default branch (one retry on transient failure)
fetch_release_yml() {
  local repo="$1" out
  out="$(gh api "repos/$repo/contents/.github/workflows/release.yml" -q .content 2>/dev/null | base64 -d 2>/dev/null || true)"
  [ -n "$out" ] || out="$(gh api "repos/$repo/contents/.github/workflows/release.yml" -q .content 2>/dev/null | base64 -d 2>/dev/null || true)"
  printf '%s' "$out"
}

echo "Discovering consumers across kfet repos..."
mapfile -t ALL < <(gh repo list kfet --limit 300 --no-archived --json nameWithOwner -q '.[].nameWithOwner')
CONSUMERS=()
for repo in "${ALL[@]}"; do
  if fetch_release_yml "$repo" | grep -q 'kfet/gha/release-guard@'; then CONSUMERS+=("$repo"); fi
done
[ "${#CONSUMERS[@]}" -gt 0 ] || { echo "No consumers found."; exit 0; }
printf 'Found %d consumer(s):\n' "${#CONSUMERS[@]}"; printf '  %s\n' "${CONSUMERS[@]}"

work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
for repo in "${CONSUMERS[@]}"; do
  d="$work/$(basename "$repo")"
  git clone -q --depth 1 "https://github.com/$repo" "$d" || { echo "  $repo: clone FAILED"; continue; }
  wf="$d/.github/workflows/release.yml"
  sed -i.bak -E "s#(kfet/gha/release-guard@)[0-9a-f]{7,40}#\1$SHA#g" "$wf" && rm -f "$wf.bak"
  git -C "$d" diff --quiet && { echo "  $repo: already at $SHA"; continue; }
  [ "$DRY" = 1 ] && { echo "  $repo: WOULD bump -> $SHA"; continue; }
  git -C "$d" commit -qam "ci: bump kfet/gha/release-guard to $SHA"
  git -C "$d" push -q origin HEAD:main && echo "  $repo: bumped -> $SHA"
done
echo "Done."
