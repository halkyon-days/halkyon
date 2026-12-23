#!/bin/sh
# Brings this kit up to the newest release's, then pins, pulls and starts the newest
# released images of every enabled app (ADR 0057, D2a, D5, D7). The kit: the newest
# release of any app carries it (halkyone-instance-<version>.tar.gz), checked against that
# release's signed SHA256SUMS, its files put over this folder's (never .env, images.env,
# assistants.env, backups/ or web/, which no kit holds), and this script run again as
# that kit's (kit.version names its release). For each app .env's COMPOSE_FILE names, it
# finds the app's newest release on
# the project's forge, checks that release's SHA256SUMS against the keys this kit carries
# (release-keys.asc, allowed-signers) and its images.txt against SHA256SUMS, and writes
# the images it lists, by digest, into images.env; a web app's build (halkyon-web.yaml,
# myrmex-web.yaml) is fetched and checked likewise into web/<app>/. Then: a backup of
# every database (./backup.sh), the pull, the migrations, the servers.
#
#   ./update.sh                   all of it
#   ./update.sh --kit             the kit alone, nothing pinned or started
#   ./update.sh --pin             images.env and the web builds alone, nothing started
#   ./update.sh --released <app>  the app's newest release's tag, or nothing without one
#
# Needs Docker with Compose, curl, gpg, sha256sum and tar. Nothing moves unless this runs:
# images are pinned by digest, never by a tag that could move.
set -eu
cd "$(dirname "$0")"

# The project's forge, whose releases the images and web builds come from, and its API
# (ADR 0086, D16): GitHub, asked without an account (60 requests an hour, far more than
# an update asks).
FORGE=${HALKYONE_FORGE:-https://github.com}
API=${HALKYONE_FORGE_API:-https://api.github.com}
REPOSITORY=${HALKYONE_REPOSITORY:-halkyon-days/halkyon}

fail() {
  echo "update.sh: $*" >&2
  exit 1
}

# The newest release of app $1, by version: its tag on stdout.
newest_tag() {
  page=1
  tags=
  while [ $page -le 10 ]; do
    json=$(curl -fsSL --proto '=https' \
      "$API/repos/$REPOSITORY/releases?per_page=50&page=$page") ||
      fail "couldn't ask $API for its releases"
    # GitHub's JSON has a space after each colon.
    found=$(printf '%s' "$json" | grep -o "\"tag_name\": *\"$1-v[0-9]*\.[0-9]*\.[0-9]*\"" |
      sed 's/.*"\(.*\)"$/\1/') || true
    tags="$tags $found"
    # Newest first: the first page naming the app holds its newest.
    [ -n "$found" ] && break
    printf '%s' "$json" | grep -q '"tag_name"' || break
    page=$((page + 1))
  done
  printf '%s\n' $tags | grep . | sort -V | tail -n 1
}

pin_only=
kit_only=
case ${1:-} in
  '') ;;
  --pin) pin_only=1 ;;
  --kit) kit_only=1 ;;
  # This script as the new kit's, run again by the old one's (update_kit).
  --kit-done) kit_done=1 ;;
  --released)
    # Asked by ./setup.sh, which offers an app only once it has a release.
    newest_tag "${2:?which app?}"
    exit 0
    ;;
  *) fail "unknown argument $1 (./update.sh, ./update.sh --kit, ./update.sh --pin or ./update.sh --released <app>)" ;;
esac

for tool in docker curl gpg sha256sum tar; do
  command -v "$tool" >/dev/null || fail "needs $tool"
done

# One update at a time, and never beside ./backup.sh run from cron (it waits for this).
if [ -z "${HALKYONE_LOCKED:-}" ] && command -v flock >/dev/null; then
  exec 9>.lock
  flock -n 9 || fail "another ./update.sh or ./backup.sh runs: try again once it ended"
  HALKYONE_LOCKED=1
  export HALKYONE_LOCKED
fi

# COMPOSE_FILE from the environment (./setup.sh, before .env exists) or from .env.
files=${COMPOSE_FILE:-}
if [ -z "$files" ] && [ -f .env ]; then
  files=$(sed -n 's/^COMPOSE_FILE=//p' .env | tail -n 1)
fi
[ -n "$files" ] || fail "no COMPOSE_FILE in .env: run ./setup.sh first"
enabled() {
  case ":$files:" in *":$1:"*) return 0 ;; esac
  return 1
}

# An app that ran on halkyond here (before ADR 0084) has its data in halkyond's database
# and network, which Serverpod's server can't read: nothing starts over it. Its network's
# ports in .env say so, until the operator has moved the data and taken them out.
if [ -z "$pin_only$kit_only" ] && [ -f .env ]; then
  for app in halkyon myrmex taygete enhydra; do
    enabled "$app.yaml" || continue
    grep -q "^$(echo "$app" | tr a-z A-Z)_SYNC_TREE_PORT=" .env || continue
    fail "$app runs on halkyond here, and its next server starts empty: nothing was changed. Export its data from a device, then follow the README's 'From halkyond'"
  done
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export GNUPGHOME="$work/gnupg"
mkdir -m 700 "$GNUPGHOME"
gpg --quiet --import release-keys.asc 2>/dev/null || fail "release-keys.asc doesn't import"

# Fetches file $2 of release $1 into $work/$1/.
fetch() {
  mkdir -p "$work/$1"
  curl -fsSL --proto '=https' -o "$work/$1/$2" \
    "$FORGE/$REPOSITORY/releases/download/$1/$2"
}

# Checks release $1's SHA256SUMS against the kit's keys, once.
check_sums() {
  [ -f "$work/$1/.checked" ] && return 0
  fetch "$1" SHA256SUMS || fail "couldn't fetch $1's SHA256SUMS"
  fetch "$1" SHA256SUMS.asc || fail "couldn't fetch $1's SHA256SUMS.asc"
  # VALIDSIG's last field is the signing key's primary fingerprint.
  key=$(gpg --status-fd 1 --verify "$work/$1/SHA256SUMS.asc" "$work/$1/SHA256SUMS" \
    2>/dev/null | awk '$2 == "VALIDSIG" { print $NF }')
  [ -n "$key" ] && grep -v '^#' allowed-signers | grep -qx "$key" ||
    fail "$1's SHA256SUMS isn't signed by a key in allowed-signers"
  touch "$work/$1/.checked"
}

# Fetches file $2 of release $1 and checks it against its signed SHA256SUMS.
fetch_checked() {
  check_sums "$1"
  grep -q "  $2\$" "$work/$1/SHA256SUMS" || return 1
  fetch "$1" "$2" || fail "couldn't fetch $2 of $1"
  (cd "$work/$1" && grep "  $2\$" SHA256SUMS | sha256sum -c --quiet -) ||
    fail "$2 doesn't match $1's SHA256SUMS"
}

# The newest release of any app, which carries the newest kit: its tag on stdout. The
# forge lists releases newest first.
newest_release() {
  curl -fsSL --proto '=https' "$API/repos/$REPOSITORY/releases?per_page=20" |
    grep -o '"tag_name": *"\(halkyon\|myrmex\|taygete\|enhydra\)-v[0-9]*\.[0-9]*\.[0-9]*"' |
    head -n 1 | sed 's/.*"\(.*\)"$/\1/'
}

# Puts the newest release's kit over this one where it is another; runs this script
# again as the new kit's, with the same arguments, once it did.
update_kit() {
  tag=$(newest_release) || fail "couldn't ask $API for its releases"
  [ -n "$tag" ] || fail "$API lists no release"
  if [ "$(cat kit.version 2>/dev/null)" = "$tag" ]; then
    echo "The kit of $tag is in place already."
    return 0
  fi
  archive="halkyone-instance-${tag##*-v}.tar.gz"
  if ! fetch_checked "$tag" "$archive"; then
    echo "$tag carries no kit (released before ADR 0057): this one stays."
    return 0
  fi
  mkdir "$work/kit"
  tar -xzf "$work/$tag/$archive" -C "$work/kit"
  new="$work/kit/halkyone-instance"
  [ -f "$new/update.sh" ] && [ -f "$new/compose.yaml" ] || fail "$archive holds no kit"
  # Each file copied beside its old one, then renamed over it: a script running (this
  # one) reads on from the old file, never from one half written.
  (cd "$new" && find . -type f) | while read -r file; do
    mkdir -p "$(dirname "$file")"
    cp -p "$new/$file" "$file.kit-new"
    mv -f "$file.kit-new" "$file"
  done
  echo "$tag" >kit.version
  echo "The kit of $tag is in place."
  [ -n "$kit_only" ] && exit 0
  rm -rf "$work"
  trap - EXIT
  exec ./update.sh --kit-done
}

# The variable an image is pinned in: halkyon-server → HALKYON_SERVER_IMAGE.
variable_of() {
  echo "$1" | tr a-z- A-Z_ | sed 's/$/_IMAGE/'
}

# The kit first, but where only images are pinned (./setup.sh, with a kit just unpacked).
[ -n "$pin_only" ] || [ -n "${kit_done:-}" ] || update_kit
[ -n "$kit_only" ] && exit 0

pins="$work/images.env"
{
  echo "# Written by ./update.sh on $(date -u +%Y-%m-%dT%H:%MZ) from the signed releases"
  echo "# below; never edited by hand (the next update writes it anew)."
} >"$pins"
releases=
for app in halkyon myrmex taygete enhydra; do
  enabled "$app.yaml" || continue
  tag=$(newest_tag "$app")
  [ -n "$tag" ] || fail "$app has no release on $FORGE yet: take $app.yaml out of COMPOSE_FILE"
  fetch_checked "$tag" images.txt ||
    fail "$tag publishes no server images (released before ADR 0057): wait for $app's next release"
  echo "# $tag" >>"$pins"
  while read -r line; do
    [ -n "$line" ] || continue
    name=${line##*/}
    name=${name%%:*}
    echo "$(variable_of "$name")=$line" >>"$pins"
  done <"$work/$tag/images.txt"
  releases="$releases $tag"
  # The web app, where enabled: its build, its files checked against its build.sha256.
  if enabled "$app-web.yaml"; then
    archive="$app-web-${tag#"$app"-v}.tar.gz"
    current=$(readlink "web/$app/current" 2>/dev/null || true)
    if [ "$current" = "$tag" ]; then
      echo "The web app of $tag is in place already."
    else
      fetch_checked "$tag" "$archive" || fail "$tag has no web build of $app"
      mkdir -p "web/$app"
      rm -rf "web/$app/$tag.new"
      mkdir "web/$app/$tag.new"
      tar -xzf "$work/$tag/$archive" -C "web/$app/$tag.new"
      (cd "web/$app/$tag.new" && sha256sum -c --quiet --strict build.sha256) ||
        fail "the files of $archive don't match its build.sha256"
      rm -rf "web/$app/$tag"
      mv "web/$app/$tag.new" "web/$app/$tag"
      ln -sfn "$tag" "web/$app/current.new"
      mv -T "web/$app/current.new" "web/$app/current"
      echo "The web app of $tag is in place."
    fi
  fi
done
# An image several releases carry (places) is pinned once, from the last of them.
awk -F= '/^#/ { print; next } { last[$1] = NR; line[NR] = $0; order[NR] = $1 }
  END { for (i = 1; i <= NR; i++) if (i in line && last[order[i]] == i) print line[i] }' \
  "$pins" >images.env.new
mv images.env.new images.env
chmod 644 images.env
echo "Pinned the images of$releases."

[ -n "$pin_only" ] && exit 0

# A dump of every database before anything changes, where the instance runs already.
if ./compose ps --status running --services 2>/dev/null | grep -qx postgres; then
  ./backup.sh
fi
./compose pull --quiet
# The databases, the migrations, then the servers (depends_on), replacing the old ones
# only once their migrations succeeded.
./compose up -d --remove-orphans
./compose ps
