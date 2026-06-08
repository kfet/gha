#!/usr/bin/env bash
# Discover every kfet repo that pins kfet/gha/release-guard and bump the pin to
# a target SHA. Discovery is dynamic — it enumerates kfet repos and reads each
# release.yml via the GitHub API. It distinguishes a missing file (404, skip)
# from transient/secondary-rate-limit failures (exponential-backoff retry), and
# warns loudly if a repo can't be read after retries (so misses are never
# silent). GitHub *code search* is NOT used: its index lags fresh pushes.
#
# Usage: scripts/bump-consumers.sh [<sha>] [--dry-run]
#   <sha> defaults to kfet/gha origin/main HEAD.
set -uo pipefail
DRY=0; SHA=""
for a in "$@"; do case "$a" in --dry-run) DRY=1;; *) SHA="$a";; esac; done
[ -n "$SHA" ] || SHA="$(git ls-remote https://github.com/kfet/gha main | cut -f1)"
echo "Target: kfet/gha/release-guard@$SHA  (dry-run=$DRY)"

# raw release.yml on a repo's default branch. 404 => absent (return empty).
# other failures => exponential backoff (1,2,4,8,16,32s) to ride out secondary
# rate limits; warn to stderr if still failing.
fetch_release_yml() {
  local repo="$1" i delay=1 body rc err
  err="$(mktemp)"
  for i in 1 2 3 4 5 6; do
    body="$(gh api "repos/$repo/contents/.github/workflows/release.yml" -H "Accept: application/vnd.github.raw" 2>"$err")"; rc=$?
    if [ $rc -eq 0 ]; then printf '%s' "$body"; rm -f "$err"; return 0; fi
    if grep -qiE 'not found|HTTP 404' "$err"; then rm -f "$err"; return 0; fi
    sleep "$delay"; delay=$((delay*2))
  done
  echo "WARN: $repo: release.yml fetch failed after retries: $(tail -1 "$err")" >&2
  rm -f "$err"; return 0
}

echo "Discovering consumers across kfet repos..."
CONSUMERS=()
for repo in $(gh repo list kfet --limit 300 --no-archived --json nameWithOwner -q '.[].nameWithOwner'); do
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
  if git -C "$d" diff --quiet; then echo "  $repo: already at $SHA"; continue; fi
  if [ "$DRY" = 1 ]; then echo "  $repo: WOULD bump -> $SHA"; continue; fi
  git -C "$d" commit -qam "ci: bump kfet/gha/release-guard to $SHA"
  git -C "$d" push -q origin HEAD:main && echo "  $repo: bumped -> $SHA"
done
echo "Done."
