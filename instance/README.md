# An instance of Halkyon Days

This kit runs your own instance of Halkyon, Myrmex, Taygete and Enhydra, or any of
them, on one host with Docker. It uses the images of the project's signed releases.

## What you need

- **A host** reachable from the internet on ports 80 and 443 (or published by another
  server's proxy: [below](#behind-another-servers-proxy)), with Docker 27 or later and
  its Compose plugin, plus `curl` and `gpg`. Linux on x86-64; the images are built for
  `linux/amd64` alone.
  - Memory: about 1 GB per app.
  - Optional sidecars need more: LanguageTool about 2 GB, place search about 8 GB.
- **A domain for each app**, e.g. `halkyon.example.org`, whose DNS points to the host.
  Caddy gets each site's certificate as the site first starts.
- **A mail account** the servers send sign-up codes and password resets from, over SMTP.

## Setting up

1. Download `halkyone-instance-<version>.tar.gz` from the newest release of any app
   (<https://github.com/halkyon-days/halkyon/releases>), with `SHA256SUMS` and
   `SHA256SUMS.asc` beside it, and check it:

   ```sh
   $ gpg --import release-keys.asc   # from the kit, or the project's page
   $ gpg --verify SHA256SUMS.asc SHA256SUMS
   $ sha256sum -c --ignore-missing SHA256SUMS
   $ tar -xzf halkyone-instance-*.tar.gz && cd halkyone-instance
   ```

2. Run `./setup.sh`. It asks for:
   - the apps and their domains, and the sidecars you want;
   - the mail account;
   - who may sign up (`approval` by default);
   - where the data is kept (for the privacy page).

   It makes every secret, writes `.env` (mode 600) and starts the instance. It never
   overwrites an existing `.env`.
3. Sign up in the app, choosing your instance by its domain. You will wait for approval,
   since there is no operator yet.
4. Name yourself operator, which approves your account:

   ```sh
   $ ./instance halkyon operator you@example.org
   ```

   From then on you approve others in the app (Settings › Operator).
5. **Copy `.env` somewhere safe**, such as a password manager. Without its secrets, no
   backup can be restored.

## Running it

- **`./compose`** is Docker Compose with `.env` and `images.env`, for example:

  ```sh
  $ ./compose ps
  $ ./compose logs -f halkyon-server
  ```

- **`./instance <app> …`** runs a server's own commands:

  ```sh
  $ ./instance halkyon operators                       # who operates
  $ ./instance halkyon operator --remove a@example.org # never the last one
  $ ./instance halkyon waiting                         # who waits, with their four words
  $ ./instance halkyon approve a@example.org           # as the operator's screen does
  ```

- **Updating:** run `./update.sh`. In order, it:
  1. puts the newest release's kit over this folder, checked as below, where it is
     another (`kit.version` names it), and runs again as the new kit's;
  2. finds each enabled app's newest release;
  3. checks the release's `SHA256SUMS` against the keys in `release-keys.asc` and
     `allowed-signers`;
  4. pins its images by digest in `images.env`;
  5. dumps every database (`./backup.sh`);
  6. pulls the images;
  7. applies the migrations.

  The new servers replace the old ones only once their migrations succeed. Nothing
  changes unless you run it. The kit's files are the release's: keep your settings in
  `.env` (and `assistants.env`), which no kit holds, never in the kit's own files.
  `./update.sh --kit` updates the kit alone.
- **Changing a setting:** edit `.env`, then run `./update.sh`, or `./compose up -d` to
  apply it without updating.
- **Another app or sidecar later:**
  1. Add its files to `COMPOSE_FILE` in `.env` (`.env.example` lists them, and what each
     needs), along with its domain.
  2. For an app, pin its image and append its secrets:

     ```sh
     $ ./update.sh --pin
     $ ./instance myrmex secrets >> .env
     ```

  3. Run `./update.sh`.

  The app's database is made as it first starts.
- **Assistants:** Halkyon's assistants for language models are set up in
  `assistants.env`, as `assistants.env.example` describes.

## From halkyond

Releases from 30 November to December 2026 ran every app on halkyond, a server in Go
with a sync network of its own. Since ADR 0084 the kit runs Serverpod's servers again.
They can't read what halkyond held (its data is sealed for the devices alone), so each
app starts empty and its data moves by export. `./update.sh` refuses to go on for an app
whose network's ports are still in `.env`, so nothing moves by itself.

1. **Export** each app's data from a device that has all of it, on the release it runs
   now, and look at the files before going on. Whatever isn't in them stays behind. Do it
   before the app updates: a release since ADR 0084 can't read what halkyond held, and
   snaps update by themselves (`sudo snap refresh --hold halkyon` keeps one as it is).
2. Save halkyond's side once more with the kit you have (`./backup.sh`): the new kit's
   backs up databases alone.
3. Take the new kit and its images, nothing started yet:

   ```sh
   $ ./update.sh --kit && ./update.sh --pin
   ```

4. Add to `.env` the secrets it lacks: the lines of `./instance halkyon secrets` whose
   names aren't there yet, keeping those that are (`HALKYON_POSTGRES_PASSWORD`,
   `HALKYON_PUSH_VAPID_PRIVATE_KEY`). So for each app. And the mail account
   (`EMAIL_SMTP_HOST` to `EMAIL_FROM`), which sign-up needs again.
5. Stop everything, never with `-v`, which would delete the volumes, and put each app's
   database aside:

   ```sh
   $ ./compose down --remove-orphans
   $ ./compose up -d --wait postgres
   $ ./compose exec -T postgres psql -U postgres -c 'ALTER DATABASE halkyon RENAME TO halkyon_halkyond'
   ```

6. Take each app's `…_SYNC_…` lines out of `.env`, then run `./update.sh`.
7. Sign up again in each app, name yourself operator, import the export, and compare
   what is there with what you had.

halkyond's databases (`halkyon_halkyond`) and its networks' volumes
(`halkyone_halkyon_syncnode` and the others) stay until you delete them, so the way back
is the kit and `images.env` of before with the database's old name. The networks' ports
can be closed in the firewall.

## Backups

`./backup.sh` writes into `backups/` (or `BACKUP_DIR`) and keeps the newest 7 of each
(`BACKUP_KEEP`). It dumps every app's database (people's files included) and bundles
Halkyon's published studysets. `./update.sh` runs it before each update.

A backup on the same disk is no backup. Where `.env` names a restic repository
(`RESTIC_REPOSITORY`, `RESTIC_PASSWORD`; `./setup.sh` asks), each run also sends its dumps
there, encrypted, and keeps 24 hourly, 7 daily, 4 weekly and 3 monthly snapshots; the run
in the 03:00 hour also frees what was forgotten and checks the repository. It needs
restic on this host. Run it regularly, e.g. hourly from cron:

```
0 * * * * /path/to/backup.sh
```

It never runs beside `./update.sh`: each waits for the other.

To add the repository to an instance set up without one:

```sh
$ export RESTIC_REPOSITORY='sftp:u1234@u1234.your-storagebox.de:halkyone'
$ export RESTIC_PASSWORD=$(openssl rand -hex 32)
$ restic init
$ printf "RESTIC_REPOSITORY='%s'\nRESTIC_PASSWORD=%s\n" "$RESTIC_REPOSITORY" "$RESTIC_PASSWORD" >> .env
```

Then keep `.env` somewhere safe again: without the password, the backups can't be read.
To restore from the repository, `restic restore latest --target /tmp/restore` with the
same two variables gives back the dumps.

To restore a database, here Myrmex's, into an instance set up with the same `.env`:

```sh
$ ./compose stop myrmex-server
$ ./compose exec -T postgres dropdb -U postgres --force myrmex
$ ./compose run --rm databases
$ ./compose exec -T postgres pg_restore -U postgres -d myrmex --no-owner --role=myrmex < backups/myrmex-<time>.dump
$ ./compose up -d
```

## Sidecars

| File | What | Needs |
|---|---|---|
| `halkyon-web.yaml`, `myrmex-web.yaml` | the app in a browser | a domain of its own (`…_WEB_ORIGIN`) |
| `languagetool.yaml` | Halkyon's grammar checks | ~2 GB of memory |
| `jellyfin.yaml` | Jellyfin, whose films Halkyon suggests | `JELLYFIN_DOMAIN`, `JELLYFIN_MEDIA` |
| `maps.yaml` | Taygete's map from this host | ~90 GB of disk for Europe (45 GB, twice while refreshing), up to 1.5 GB of memory while it refreshes, a month apart |
| `routing.yaml` | Taygete's routes (BRouter) | ~7 GB of disk for Europe (3.3 GB, twice while refreshing) |
| `places.yaml` | place search (Photon) | ~8 GB of memory and tens of GB of disk for Europe; with `taygete-places.yaml` and/or `myrmex-places.yaml` |
| `enhydra-library.yaml` | Enhydra's guided meditations | `ENHYDRA_LIBRARY`, a folder (its manifest: `enhydra/library.example.yaml`) |

Jellyfin's first setup is refused from outside. Run it through an SSH tunnel to its
container instead:

```sh
$ ssh -L 8096:172.30.81.10:8096 <host>
```

Then open `http://localhost:8096`.

## Behind another server's proxy

Where the host isn't reachable from the internet itself, another server can publish it:
its proxy passes each TLS connection on, unopened, through a tunnel (WireGuard, say),
with the PROXY header saying whose it is. `forwarded.yaml` does this end, and
`./setup.sh` asks for it:

- Caddy publishes 443 on `FORWARDED_ADDRESS` alone (the tunnel's address here), so
  nothing answers on the host's other networks, and no 80 or HTTP/3.
- It takes each visitor's address from the PROXY header, from `FORWARDED_FROM` alone
  (the proxy's address as a range, `10.0.0.1/32`).
- It gets its certificates through the TLS-ALPN challenge, so the proxy must pass on
  443 unopened. Plain HTTP on 80 is the proxy server's to send on to HTTPS.

The proxy must send the PROXY header (HAProxy: `send-proxy-v2`); without, or from
another address, Caddy refuses the connection.

Where the host's own firewall filters the tunnel, it must let the proxy's new connections
on 443 through to Caddy's address on the instance's network, `172.30.81.2`: Docker has
already sent them there by the time the firewall's forward chain sees them, so a rule for
the tunnel's own address matches nothing. With nftables:

```
iifname "wg0" ip saddr 10.0.0.1 ip daddr 172.30.81.2 tcp dport 443 accept
```

Without it, Caddy never sees a connection, and its certificates fail with *Timeout after
connect*.
