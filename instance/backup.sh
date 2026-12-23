#!/bin/sh
# Dumps every app's database, and Halkyon's release repositories, into BACKUP_DIR (unset:
# ./backups), keeping the newest BACKUP_KEEP of each (unset: 7). ./update.sh runs it before
# every update; run it from cron too. People's files are in the databases (ADR 0057, D8),
# so the dumps hold them too. Restoring: README.
#
# Off this host, where .env names a restic repository (RESTIC_REPOSITORY and its
# RESTIC_PASSWORD): each run's dumps go there too, encrypted, and restic keeps 24 hourly,
# 7 daily, 4 weekly and 3 monthly snapshots; the run in the 03:00 hour also frees what
# was forgotten and checks the repository, on Sundays a tenth of its data too (ADR 0057,
# step 6, as halkyon.li's own backup did since 3 Oct 2026). A backup on the same disk is
# no backup. Needs restic on the host then.
set -eu
cd "$(dirname "$0")"

# Never beside an update (./update.sh holds the lock and runs this itself): its
# migrations would wait for the dump, or the dump for them.
if [ -z "${HALKYONE_LOCKED:-}" ] && command -v flock >/dev/null; then
  exec 9>.lock
  flock 9
fi

# A setting from the environment, else from .env.
setting() {
  eval "value=\${$1:-}"
  [ -n "$value" ] || value=$(sed -n "s/^$1=//p" .env 2>/dev/null | tail -n 1)
  # Compose's .env may quote a value; the shell reads it bare.
  case $value in
    \'*\') value=${value#\'} value=${value%\'} ;;
    \"*\") value=${value#\"} value=${value%\"} ;;
  esac
  printf '%s' "$value"
}

dir=$(setting BACKUP_DIR)
dir=${dir:-backups}
keep=$(setting BACKUP_KEEP)
keep=${keep:-7}
repository=$(setting RESTIC_REPOSITORY)
if [ -n "$repository" ]; then
  command -v restic >/dev/null || {
    echo "backup.sh: .env names a restic repository, but restic isn't installed" >&2
    exit 1
  }
  RESTIC_REPOSITORY=$repository
  RESTIC_PASSWORD=$(setting RESTIC_PASSWORD)
  [ -n "$RESTIC_PASSWORD" ] || {
    echo "backup.sh: .env names a restic repository but no RESTIC_PASSWORD" >&2
    exit 1
  }
  export RESTIC_REPOSITORY RESTIC_PASSWORD
fi
stamp=$(date -u +%Y%m%dT%H%M%SZ)
umask 077
mkdir -p "$dir"

databases=$(./compose exec -T postgres psql -U postgres -X -A -t -c \
  "SELECT datname FROM pg_database WHERE datname IN ('halkyon', 'myrmex', 'taygete', 'enhydra') ORDER BY 1")
for db in $databases; do
  file="$dir/$db-$stamp.dump"
  # Uncompressed where restic takes it: restic finds what hasn't changed since the last
  # run and stores it once, and compresses what it stores.
  ./compose exec -T postgres pg_dump -U postgres -Fc ${repository:+-Z 0} "$db" >"$file.partial"
  mv "$file.partial" "$file"
  echo "Dumped $db to $file ($(du -h "$file" | cut -f1))."
  made="${made:-} $file"
done

# Halkyon's release repositories (the studysets people publish), bundled where it runs.
if ./compose ps --status running --services | grep -qx halkyon-server; then
  file="$dir/repositories-$stamp.tar"
  ./compose exec -T halkyon-server sh -c '
    out=$(mktemp -d)
    for repository in /app/repositories/*.git; do
      [ -d "$repository" ] || continue
      git -C "$repository" bundle create --quiet \
        "$out/$(basename "$repository" .git).bundle" --all ||
        echo "Not bundled: $repository" >&2
    done
    tar -C "$out" -cf - .
    rm -rf "$out"
  ' >"$file.partial"
  mv "$file.partial" "$file"
  echo "Bundled the release repositories to $file."
  made="${made:-} $file"
fi

# The newest $keep of each kind. (The names are ours: letters, digits, dashes.)
for kind in $databases repositories; do
  # shellcheck disable=SC2012
  ls -1t "$dir/$kind"-*.* 2>/dev/null | tail -n +"$((keep + 1))" | xargs -r rm --
done

[ -n "$repository" ] || exit 0
[ -n "${made:-}" ] || {
  echo "backup.sh: nothing dumped, nothing sent off this host" >&2
  exit 1
}
# shellcheck disable=SC2086 # the files of this run, one a word (our names, no spaces)
restic backup --quiet --tag halkyone $made
# By host alone, every snapshot of this host's (an earlier backup's too): the files'
# names change every run, and restic groups by paths too, so snapshots would never be
# forgotten, a deleted account kept in them for good.
restic forget --quiet --group-by host \
  --keep-hourly 24 --keep-daily 7 --keep-weekly 4 --keep-monthly 3
if [ "$(date +%H)" = 03 ]; then
  restic prune --quiet
  if [ "$(date +%u)" = 7 ]; then
    restic check --read-data-subset=10%
  else
    restic check
  fi
fi
echo "Sent off this host, to $RESTIC_REPOSITORY:"
restic snapshots --compact --latest 1 --tag halkyone
