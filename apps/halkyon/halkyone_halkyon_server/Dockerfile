# The server image. Built from the repository root (the build context), because the
# workspace's root pubspec and lockfile live there:
#
#   docker build -f apps/halkyon/halkyone_halkyon_server/Dockerfile .
#
# Based on Serverpod's template, with three changes: Dart 3.13 (our SDK floor), an
# Ubuntu 24.04 runtime instead of alpine + Dart's minimal glibc runtime (same
# distribution as our servers; complete glibc, which Serverpod 4's bundled SQLite
# libraries need), and a start command that passes Docker's stop signal on.

# ── Build stage: compile the server to a native executable ────────────────────────
FROM dart:3.13.4 AS build
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
COPY tool/workspace_only.sh tool/
COPY apps/halkyon/halkyone_halkyon_server apps/halkyon/halkyone_halkyon_server
COPY packages/halkyone_base_server packages/halkyone_base_server
COPY packages/halkyone_base_client packages/halkyone_base_client
COPY packages/halkyone_core packages/halkyone_core
COPY packages/halkyone_sync_server packages/halkyone_sync_server
COPY packages/halkyone_llm packages/halkyone_llm
# The page the app on Linux opens for a passkey (ADR 0077, D11), compiled below.
COPY packages/halkyone_passkey_page packages/halkyone_passkey_page

# The workspace root with only the server and the modules it builds on (halkyone_base,
# and the sync engine's shared half, halkyone_sync_server), with halkyone_core, whose
# BIP-39 list halkyone_base takes a matching code from, and halkyone_llm, which it
# forwards the operator's assistants with: neither the other apps nor Learn's client
# package are needed to build the server, and the Flutter packages would need Flutter.
# The base module's client comes along only because the module's tests depend on it
# (SRP's two halves, held to each other), and pub resolves every member's dev
# dependencies; the server never imports it. Everything else stays as the
# repository has it, above all the dependency overrides.
RUN sh tool/workspace_only.sh apps/halkyon/halkyone_halkyon_server packages/halkyone_base_server packages/halkyone_base_client packages/halkyone_core packages/halkyone_sync_server packages/halkyone_llm packages/halkyone_passkey_page
RUN dart pub get
# tool/src/passkey_page.dart's compile, into the folder the server serves it from.
RUN dart compile js packages/halkyone_passkey_page/web/main.dart -o apps/halkyon/halkyone_halkyon_server/web/passkey/page.js -O2 --no-source-maps
WORKDIR /app/apps/halkyon/halkyone_halkyon_server
RUN dart build cli --target bin/main.dart --output build
RUN mv build/bundle/bin/main build/bundle/bin/server
# The operator's commands (ADR 0057, D4), built on their own and put beside the
# server: they build its pod with the same code, quiet.
RUN dart build cli --target bin/instance.dart --output build-instance
RUN mv build-instance/bundle/bin/instance build/bundle/bin/instance
RUN mkdir -p config migrations

# ── Runtime stage ─────────────────────────────────────────────────────────────────
# Ubuntu 24.04: glibc 2.39 (the bundled binaries need at most 2.34, measured) and
# libgcc_s (needed by libsqlite3_connection_pool, a Rust library; a server running
# against Postgres never loads it, but a future code path might). CA certificates
# for outgoing TLS, e.g. mail and the operator's assistants. git for the published studysets' releases
# (ADR 0005, rule 3), which the server writes through the git command.
FROM ubuntu:24.04
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates git \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /app

ENV runmode=production
ENV serverid=default
ENV logging=normal
ENV role=monolith

COPY --from=build /app/apps/halkyon/halkyone_halkyon_server/build/bundle/ ./
COPY --from=build /app/apps/halkyon/halkyone_halkyon_server/config/ config/
COPY --from=build /app/apps/halkyon/halkyone_halkyon_server/migrations/ migrations/
COPY --from=build /app/apps/halkyon/halkyone_halkyon_server/web/passkey/page.js web/passkey/page.js
# Mozilla's Public Suffix List, for the Jellyfin server the instance suggests.
COPY --from=build /app/apps/halkyon/halkyone_halkyon_server/data/ data/
COPY --from=build /app/apps/halkyon/halkyone_halkyon_server/lib/src/generated/protocol.yaml lib/src/generated/protocol.yaml

# The server needs no root rights (it listens on 8080 and writes only into the
# repositories folder), so it runs as an unprivileged system user. The folder is the
# app user's, and a new volume mounted on it takes that over.
RUN useradd --system --no-create-home --shell /usr/sbin/nologin app \
 && mkdir repositories && chown app:app repositories
USER app

# The API server, and the web server with its pages (profiles, privacy, joining links,
# the device dictionaries, passkeys), both behind Caddy.
EXPOSE 8080 8082

# `exec` makes the server PID 1, so it receives Docker's SIGTERM and shuts down
# cleanly; extra arguments (e.g. --apply-migrations) come from the container command.
ENTRYPOINT ["/bin/sh", "-c", "exec ./bin/server --mode=$runmode --server-id=$serverid --logging=$logging --role=$role \"$@\"", "--"]
CMD []
