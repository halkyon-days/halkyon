#!/bin/sh
# A new instance in a few minutes (ADR 0057, D3): asks for what only its operator can
# say (the apps and their domains, the mail account, who may sign up, where the data is
# kept), makes every secret through the servers' own images, writes .env (mode 600),
# pins and starts the newest released images (./update.sh). Never overwrites an .env.
#
# Before: Docker with Compose, curl and gpg on a host reachable on ports 80 and 443, and
# each domain's DNS pointing here (Caddy gets the certificates as the sites start).
set -eu
cd "$(dirname "$0")"

fail() {
  echo "setup.sh: $*" >&2
  exit 1
}

[ ! -e .env ] || fail ".env exists already: this instance is set up (edit .env, then ./update.sh)"
for tool in docker curl gpg od; do
  command -v "$tool" >/dev/null || fail "needs $tool"
done
docker compose version >/dev/null 2>&1 || fail "needs Docker's Compose plugin (docker compose)"
docker info >/dev/null 2>&1 || fail "Docker's daemon doesn't answer (is it running, may you use it?)"

# ask <variable> <question> [default]: what is typed, or the default.
ask() {
  printf '%s' "$2${3:+ [$3]}: "
  read -r answer || {
    answer=
    ended=1
  }
  eval "$1=\${answer:-\${3:-}}"
}
# need <variable> <question> [default]: as ask, asked again until answered.
need() {
  while :; do
    ask "$@"
    eval "[ -n \"\${$1}\" ]" && return
    [ -z "${ended:-}" ] || fail "no answer to: $2"
    echo "  This is needed."
  done
}
# yes <question> <y|n>: whether answered yes; asked again until y or n.
yes() {
  while :; do
    ask reply "$1 (y/n)" "$2"
    case $reply in
      [yY] | [yY][eE][sS]) return 0 ;;
      [nN] | [nN][oO]) return 1 ;;
    esac
    [ -z "${ended:-}" ] || fail "no answer to: $1"
    echo "  y or n, please."
  done
}
# secret <variable> <question>: as need, not shown.
secret() {
  while :; do
    printf '%s: ' "$2"
    stty -echo 2>/dev/null || true
    read -r answer || {
      answer=
      ended=1
    }
    stty echo 2>/dev/null || true
    echo
    eval "$1=\$answer"
    [ -n "$answer" ] && return
    [ -z "${ended:-}" ] || fail "no answer to: $2"
    echo "  This is needed."
  done
}
hex() {
  od -An -N32 -tx1 /dev/urandom | tr -d ' \n'
}

echo "Which apps should this instance serve? Each needs a domain of its own whose DNS"
echo "points to this host (e.g. halkyon.example.org)."
files=compose.yaml
wiring=
settings=
apps=
for app in halkyon myrmex taygete enhydra; do
  case $app in
    halkyon) about="Halkyon, studysets and flashcards" default=y ;;
    myrmex) about="Myrmex, tasks and projects" default=y ;;
    taygete) about="Taygete, training" default=n ;;
    enhydra) about="Enhydra, meditation" default=n ;;
  esac
  # Only an app with a release has images to run.
  released=$(./update.sh --released "$app") || exit 1
  if [ -z "$released" ]; then
    echo "$about: no release yet. Add it once it has one (README: Another app or sidecar later)."
    continue
  fi
  yes "$about?" "$default" || continue
  APP=$(echo "$app" | tr a-z A-Z)
  need domain "  $app's domain"
  apps="$apps $app"
  files="$files:$app.yaml"
  settings="$settings
${APP}_DOMAIN=$domain"
  case $app in
    halkyon | myrmex)
      if yes "  $app in the browser too (a web app, on a domain of its own)?" n; then
        need web "  the web app's domain"
        wiring="$wiring:$app-web.yaml"
        settings="$settings
${APP}_WEB_ORIGIN=https://$web"
      fi
      ;;
  esac
  case $app in
    halkyon)
      if yes "  Grammar checks for Halkyon (LanguageTool, some 2 GB of memory)?" n; then
        wiring="$wiring:languagetool.yaml"
      fi
      if yes "  Jellyfin, whose films and series Halkyon suggests?" n; then
        need jellyfin "  Jellyfin's domain"
        need media "  the folder of media on this host"
        wiring="$wiring:jellyfin.yaml"
        settings="$settings
JELLYFIN_DOMAIN=$jellyfin
JELLYFIN_MEDIA=$media"
      fi
      ;;
    myrmex)
      if yes "  Place search for Myrmex from this host (Photon, some 8 GB of memory)?" n; then
        places=1
        wiring="$wiring:myrmex-places.yaml"
      fi
      ;;
    taygete)
      if yes "  Taygete's map from this host (Europe: some 90 GB of disk)?" n; then
        wiring="$wiring:maps.yaml"
        settings="$settings
MAP_KEY_SECRET=$(hex)"
      fi
      if yes "  Routes from this host (BRouter)?" n; then
        wiring="$wiring:routing.yaml"
      fi
      if yes "  Place search for Taygete from this host (Photon, some 8 GB of memory)?" n; then
        places=1
        wiring="$wiring:taygete-places.yaml"
      fi
      ;;
    enhydra)
      if yes "  A library of guided meditations from a folder on this host?" n; then
        need library "  the library's folder"
        wiring="$wiring:enhydra-library.yaml"
        settings="$settings
ENHYDRA_LIBRARY=$library"
      fi
      ;;
  esac
done
[ -n "$apps" ] || fail "no app chosen"
[ -z "${places:-}" ] || files="$files:places.yaml"
files="$files$wiring"

echo
echo "Does another server's proxy publish this host (HAProxy or any proxy sending the PROXY"
echo "header, reaching here through a tunnel)? Most hosts answer on their own: no."
if yes "  behind a proxy?" n; then
  need forwarded_address "  the address on this host the proxy reaches (443 is published there alone)"
  need forwarded_from "  the proxy's own address, as it reaches here"
  echo "  The host's own firewall must let the proxy reach Caddy at 172.30.81.2:443 (README)."
  case $forwarded_from in */*) ;; *:*) forwarded_from="$forwarded_from/128" ;; *) forwarded_from="$forwarded_from/32" ;; esac
  files="$files:forwarded.yaml"
  settings="$settings
FORWARDED_ADDRESS=$forwarded_address
FORWARDED_FROM=$forwarded_from"
fi

echo
echo "The mail account the servers send sign-up codes and resets from (SMTP: 587 with"
echo "STARTTLS, or 465 with TLS). Without it nobody can sign up: an account's address is"
echo "proven by a code mailed to it."
need smtp_host "  SMTP host"
need smtp_port "  SMTP port" 587
need smtp_user "  SMTP user"
secret smtp_password "  SMTP password"
case $smtp_password in
  *"'"*) fail "a password with ' can't be written into .env as it is: put it there by hand, in double quotes" ;;
esac
need mail_from "  sender address" "$smtp_user"
echo
echo "Who may sign up: approval (an operator approves each account), open, or closed."
ask sign_up "  sign-up" approval
case $sign_up in open | approval | closed) ;; *) fail "sign-up is open, approval or closed" ;; esac
echo
echo "Where the data is kept, as the privacy page says it: a country, or a subdivision of"
echo "one (\"Germany (EU)\"). Where the disks are; empty: the page says nothing."
ask data_location "  data location" ""
case $data_location in *"'"*) fail "the data location can't hold '" ;; esac

echo
echo "Backups off this host (README: Backups): every database's dump goes, encrypted, to a"
echo "restic repository elsewhere (an SFTP server, a storage box, S3…) each time ./backup.sh"
echo "runs. Needs restic on this host."
restic_settings=
if yes "  back up to a restic repository?" n; then
  command -v restic >/dev/null || fail "needs restic for that (apt install restic), or answer n and add it later"
  need restic_repository "  the repository (e.g. sftp:u1234@u1234.your-storagebox.de:halkyone)"
  case $restic_repository in *"'"*) fail "the repository can't hold '" ;; esac
  restic_password=$(hex)
  RESTIC_REPOSITORY=$restic_repository RESTIC_PASSWORD=$restic_password restic init ||
    fail "restic couldn't make the repository (does this host reach it, is it empty?)"
  restic_settings="RESTIC_REPOSITORY='$restic_repository'
RESTIC_PASSWORD=$restic_password"
fi

new=.env.new
trap 'rm -f "$new"' EXIT
umask 077
{
  echo "# This instance's settings and secrets (ADR 0057, D3), written by ./setup.sh on"
  echo "# $(date -u +%Y-%m-%d). Keep a copy somewhere safe (a password manager): without"
  echo "# its secrets, no backup can be restored. Changed: ./update.sh applies it."
  echo
  echo "# The apps and sidecars this instance runs: compose.yaml, then the kit's files."
  echo "COMPOSE_FILE=$files"
  echo "$settings" | sed '/^$/d'
  echo
  echo "EMAIL_SMTP_HOST=$smtp_host"
  echo "EMAIL_SMTP_PORT=$smtp_port"
  echo "EMAIL_SMTP_USER=$smtp_user"
  # Single quotes: everything in them as it is (Compose's .env).
  echo "EMAIL_SMTP_PASSWORD='$smtp_password'"
  echo "EMAIL_FROM=$mail_from"
  echo "SIGN_UP=$sign_up"
  echo "DATA_LOCATION='$data_location'"
  [ -z "$restic_settings" ] || echo "$restic_settings"
  echo
  echo "# Secrets: never change one of an instance that runs."
  echo "POSTGRES_PASSWORD=$(hex)"
} >"$new"

echo
echo "Pinning the newest released images…"
COMPOSE_FILE=$files ./update.sh --pin
for app in $apps; do
  APP=$(echo "$app" | tr a-z A-Z)
  image=$(sed -n "s/^${APP}_SERVER_IMAGE=//p" images.env)
  [ -n "$image" ] || fail "images.env pins no image of $app's server"
  docker run --rm --entrypoint ./bin/instance "$image" secrets >>"$new" ||
    fail "$app's image made no secrets"
done
mv "$new" .env
trap - EXIT
echo "Wrote .env."

./update.sh
first=${apps# }
first=${first%% *}
cat <<DONE

The instance runs. Next:
  1. Sign up in the app on this instance, with your address. You wait for approval.
  2. Name yourself operator, which approves you:
       ./instance $first operator you@example.org
     (and in each other app: ./instance <app> operator you@example.org)
  3. Back up .env (a password manager): it holds every secret, the backups' too.
  4. Run ./backup.sh hourly, e.g. from cron: 0 * * * * $PWD/backup.sh
DONE
