#!/usr/bin/env bash
# Runs a release with its signing keys fetched from Proton Pass, where alone they are
# kept (vault "Infra · Signing"): the app's Android keystore and the F-Droid index's,
# each a note's attachment, downloaded into a folder in memory (on Linux in
# $XDG_RUNTIME_DIR, a tmpfs only the own user reads; on macOS, which has none, a RAM disk
# of the run's own, ADR 0085, D3), handed to the release tool by the variables it reads
# their paths from, and removed however the run ends. Their passwords, each item's hidden
# field "Password", go to it in its environment (<keystore variable>_PASSWORD), so it
# asks for none, nor for the GitHub token, a custom item's hidden field in the vault Infra
# (HALKYON_GITHUB_TOKEN); a dry run asks for no secret, and gets none.
#
#   tool/with_signing_keys.sh <app> [release.dart's arguments]
#   tool/with_signing_keys.sh taygete minor --dry-run
#   tool/with_signing_keys.sh taygete:minor halkyon        several, one after another
#   tool/with_signing_keys.sh fdroid [tool/fdroid_repo.sh's arguments]
#
# The last runs tool/fdroid_repo.sh alone, with the F-Droid index's key and its password
# only: to publish the repository again, or a release's APK whose upload failed after its
# release was made (build/release/<tag>/<apk>).
#
# Needs pass-cli, logged in (pass-cli login), and jq; on macOS diskutil (its `image`
# commands, in place of hdiutil's) and newfs_hfs, which it has. Reads of the items take
# their IDs, their attachments' names and, but for a dry run, the field "Password", which
# goes nowhere but into the release tool's environment.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

readonly vault='Infra · Signing'

fail() {
  echo "✗ $*" >&2
  exit 1
}

[ $# -ge 1 ] || fail 'Usage: tool/with_signing_keys.sh <app[:version] … | fdroid> [arguments]'

# Each app released (tool/src/release/apps.dart): the variable its keystore's path goes
# in (its AndroidSigning's keystoreVariable) and the item keeping it, set for the app $1.
key_of() {
  case "$1" in
  halkyon) app_variable=HALKYON_ANDROID_KEYSTORE app_item='Halkyon – Android release keystore' ;;
  taygete) app_variable=TAYGETE_ANDROID_KEYSTORE app_item='Taygete – Android release keystore' ;;
  myrmex) app_variable=MYRMEX_ANDROID_KEYSTORE app_item='Myrmex – Android release keystore' ;;
  enhydra) app_variable=ENHYDRA_ANDROID_KEYSTORE app_item='Enhydra – Android release keystore' ;;
  *) fail "No signing key known for $1." ;;
  esac
}

# The apps the arguments name (`taygete:minor halkyon`, `taygete minor --dry-run`): every
# word but the options and a version on its own, without a version after a colon.
apps=()
if [ "$1" != fdroid ]; then
  for word in "$@"; do
    case "$word" in
    -* | major | minor | patch) ;;
    *) apps+=("${word%%:*}") ;;
    esac
  done
  [ ${#apps[@]} -ge 1 ] || fail 'No app named.'
  for app in "${apps[@]}"; do
    key_of "$app"
  done
fi
# The F-Droid repository's index key, the same for every app listed there.
readonly fdroid_item='Halkyon Days – F-Droid index keystore'
# The GitHub token releases publish with (ADR 0086, D15): fine-grained, for
# halkyon-days/halkyon alone, Contents and Actions read and write, made for this laptop:
# a custom item's hidden field Token in the vault Infra (its folder API Tokens).
readonly token_vault='Infra'
readonly token_item='Halkyon Days – GitHub release token'

for tool in pass-cli jq; do
  command -v "$tool" >/dev/null || fail "$tool is missing."
done
# The folder in memory the keys go to, and on macOS the RAM disk holding it and where
# that is mounted: all three gone however the run ends, the disk's memory freed with it.
keys=''
ram_disk=''
mount_point=''
forget_keys() {
  if [ -n "$keys" ]; then rm -rf "$keys"; fi
  if [ -n "$ram_disk" ]; then
    diskutil eject force "$ram_disk" >/dev/null ||
      echo "✗ The RAM disk $ram_disk is still attached: diskutil eject force $ram_disk" >&2
  fi
  if [ -n "$mount_point" ]; then rmdir "$mount_point" 2>/dev/null || true; fi
}
trap forget_keys EXIT
trap 'exit 130' INT TERM HUP

if [ "$(uname -s)" = Darwin ]; then
  # 16 MiB (ram://32768, in sectors of 512 bytes) for keystores of a few KiB, HFS+ as
  # newfs_hfs makes it without asking for more, mounted out of Finder's sight inside the
  # user's $TMPDIR, which no other user may enter; its memory is never written to the
  # disk but encrypted, as macOS swaps.
  mount_point=$(mktemp -d "${TMPDIR:-/tmp}"/halkyon-keys.XXXXXX)
  ram_disk=$(diskutil image attach --noMount ram://32768 | awk '{ print $1; exit }')
  [ -n "$ram_disk" ] || fail 'No RAM disk to keep the keys in memory.'
  newfs_hfs -v 'Halkyon keys' "$ram_disk" >/dev/null || fail "Can't format the RAM disk $ram_disk."
  diskutil mount -mountOptions nobrowse,nodev,nosuid -mountPoint "$mount_point" "$ram_disk" \
    >/dev/null || fail "Can't mount the RAM disk $ram_disk."
  keys=$(mktemp -d "$mount_point"/keys.XXXXXX)
else
  [ -n "${XDG_RUNTIME_DIR:-}" ] && [ -d "$XDG_RUNTIME_DIR" ] ||
    fail 'No $XDG_RUNTIME_DIR to keep the keys in memory.'
  keys=$(mktemp -d -p "$XDG_RUNTIME_DIR")
fi

# Downloads the attachment named $2 of the item titled $1 to $3.
fetch() {
  local item="$1" name="$2" to="$3" ids
  ids=$(pass-cli item view --vault-name "$vault" --item-title "$item" --output json |
    jq -r --arg name "$name" \
      '[.item.share_id, .item.id, (.attachments[] | select(.content.name == $name) | .id)]
       | select(length == 3) | @tsv') ||
    fail "Can't read the item \"$item\" in $vault (pass-cli login?)."
  [ -n "$ids" ] || fail "The item \"$item\" in $vault has no attachment $name."
  local share item_id attachment
  IFS=$'\t' read -r share item_id attachment <<<"$ids"
  pass-cli item attachment download --share-id "$share" --item-id "$item_id" \
    --attachment-id "$attachment" --output "$to" >/dev/null
  [ -s "$to" ] || fail "The attachment $name of \"$item\" came empty."
}

# The hidden field "Password" of the item titled $1.
password() {
  local item="$1" value
  value=$(pass-cli item view --vault-name "$vault" --item-title "$item" --output json |
    jq -r '.item.content.extra_fields[]? | select(.name == "Password") | .content.Hidden // empty') ||
    fail "Can't read the item \"$item\" in $vault (pass-cli login?)."
  [ -n "$value" ] || fail "The item \"$item\" in $vault has no field Password."
  printf '%s' "$value"
}

# The GitHub token: the field Token of the custom item $token_item in $token_vault.
github_token() {
  local value
  value=$(pass-cli item view --vault-name "$token_vault" --item-title "$token_item" --output json |
    jq -r '[.item.content.extra_fields[]? | select(.name == "Token") | .content.Hidden] | first // empty') ||
    fail "Can't read the item \"$token_item\" in $token_vault (pass-cli login?)."
  [ -n "$value" ] || fail "The item \"$token_item\" in $token_vault has no field Token."
  printf '%s' "$value"
}

if [ "$1" = fdroid ]; then
  shift
  echo "▸ Fetching the F-Droid index's key from $vault"
  fetch "$fdroid_item" fdroid-index.p12 "$keys/fdroid-index.p12"
  export HALKYON_FDROID_KEYSTORE="$keys/fdroid-index.p12"
  fdroid_password=$(password "$fdroid_item")
  export HALKYON_FDROID_KEYSTORE_PASSWORD="$fdroid_password"
  unset fdroid_password
  status=0
  tool/fdroid_repo.sh "$@" || status=$?
  exit "$status"
fi

dry_run=false
for argument in "$@"; do
  [ "$argument" = --dry-run ] && dry_run=true
done

echo "▸ Fetching the signing keys from $vault"
# Each app's keystore under a name of its own, as each has a variable of its own.
for app in "${apps[@]}"; do
  key_of "$app"
  fetch "$app_item" android-release.p12 "$keys/$app-android-release.p12"
  export "$app_variable=$keys/$app-android-release.p12"
  if ! $dry_run; then
    app_password=$(password "$app_item")
    export "${app_variable}_PASSWORD=$app_password"
    unset app_password
  fi
done
fetch "$fdroid_item" fdroid-index.p12 "$keys/fdroid-index.p12"
export HALKYON_FDROID_KEYSTORE="$keys/fdroid-index.p12"
if ! $dry_run; then
  fdroid_password=$(password "$fdroid_item")
  export HALKYON_FDROID_KEYSTORE_PASSWORD="$fdroid_password"
  token=$(github_token)
  export HALKYON_GITHUB_TOKEN="$token"
  unset fdroid_password token
fi
status=0
dart run tool/release.dart "$@" || status=$?
exit "$status"
