#!/usr/bin/env bash
# Takes the retired apps (tool/release/fdroid-retired.txt) out of the F-Droid
# repository's working folder: their APKs, icons and listings, from the repository and
# its archive. tool/fdroid_repo.sh runs it before it writes the index; what it uploads
# mirrors the folder, so they leave the published repository with it.
#
#   tool/fdroid_retire.sh <working folder>
#   tool/fdroid_retire.sh --list            (the retired apps' IDs, one a line)
#
# Refuses, removing nothing, a line that is no app ID (nothing a path or a pattern could
# hide in) or names an app the repository lists (tool/release/fdroid/metadata).
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

# Another list, for the tests.
readonly list="${HALKYON_FDROID_RETIRED:-tool/release/fdroid-retired.txt}"

fail() {
  echo "✗ $*" >&2
  exit 1
}

[ $# -eq 1 ] || fail 'Usage: tool/fdroid_retire.sh <working folder> | --list'
[ -f "$list" ] || fail "$list is missing."

ids=()
while IFS= read -r id; do
  [[ "$id" =~ ^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$ ]] || fail "$list: \"$id\" is no app ID."
  [ ! -e "tool/release/fdroid/metadata/$id.yml" ] ||
    fail "$list: $id is listed in the repository."
  ids+=("$id")
done < <(grep -v -e '^#' -e '^$' "$list" || true)

if [ "$1" = --list ]; then
  [ ${#ids[@]} -eq 0 ] || printf '%s\n' "${ids[@]}"
  exit 0
fi

working=$1
[ -d "$working" ] || fail "No folder at $working."
shopt -s nullglob
for id in "${ids[@]}"; do
  gone=()
  for dir in repo archive; do
    gone+=("$working/$dir/${id}_"[0-9]*)
    gone+=("$working/$dir"/icons*/"$id".[0-9]*)
    [ ! -d "$working/$dir/$id" ] || gone+=("$working/$dir/$id")
  done
  [ ! -e "$working/metadata/$id.yml" ] || gone+=("$working/metadata/$id.yml")
  [ ! -d "$working/metadata/$id" ] || gone+=("$working/metadata/$id")
  [ ${#gone[@]} -gt 0 ] || continue
  rm -r -- "${gone[@]}"
  echo "  $id retired"
done
