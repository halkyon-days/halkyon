# Todo's server image (ADR 0033, step 5). Built from the repository root (the build
# context), because the workspace's root pubspec and lockfile live there:
#
#   docker build -f apps/myrmex/halkyone_myrmex_server/Dockerfile .
#
# Taygete's server image (apps/taygete/halkyone_taygete_server/Dockerfile) for Todo, as
# Learn's: the same Dart, the same Ubuntu runtime and start command; no git, no
# repositories folder, no data of its own.

# ── Build stage: compile the server to a native executable ────────────────────────
FROM dart:3.13.4 AS build
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
COPY tool/workspace_only.sh tool/
COPY apps/myrmex/halkyone_myrmex_server apps/myrmex/halkyone_myrmex_server
COPY packages/halkyone_base_server packages/halkyone_base_server
COPY packages/halkyone_base_client packages/halkyone_base_client
COPY packages/halkyone_core packages/halkyone_core
COPY packages/halkyone_sync_server packages/halkyone_sync_server
COPY packages/halkyone_llm packages/halkyone_llm
# The page the app on Linux opens for a passkey (ADR 0077, D11), compiled below.
COPY packages/halkyone_passkey_page packages/halkyone_passkey_page

# The workspace root with only the server and the modules it builds on, as Learn's
# image has it (the reasons there).
RUN sh tool/workspace_only.sh apps/myrmex/halkyone_myrmex_server packages/halkyone_base_server packages/halkyone_base_client packages/halkyone_core packages/halkyone_sync_server packages/halkyone_llm packages/halkyone_passkey_page
RUN dart pub get
# tool/src/passkey_page.dart's compile, into the folder the server serves it from.
RUN dart compile js packages/halkyone_passkey_page/web/main.dart -o apps/myrmex/halkyone_myrmex_server/web/passkey/page.js -O2 --no-source-maps
WORKDIR /app/apps/myrmex/halkyone_myrmex_server
RUN dart build cli --target bin/main.dart --output build
RUN mv build/bundle/bin/main build/bundle/bin/server
# The operator's commands (ADR 0057, D4), built on their own and put beside the
# server: they build its pod with the same code, quiet.
RUN dart build cli --target bin/instance.dart --output build-instance
RUN mv build-instance/bundle/bin/instance build/bundle/bin/instance
RUN mkdir -p config migrations

# ── Runtime stage ─────────────────────────────────────────────────────────────────
# Ubuntu 24.04 as Learn's; CA certificates for outgoing TLS (the operator's
# assistants, which the module forwards, ADR 0021).
FROM ubuntu:24.04
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /app

ENV runmode=production
ENV serverid=default
ENV logging=normal
ENV role=monolith

COPY --from=build /app/apps/myrmex/halkyone_myrmex_server/build/bundle/ ./
COPY --from=build /app/apps/myrmex/halkyone_myrmex_server/config/ config/
COPY --from=build /app/apps/myrmex/halkyone_myrmex_server/migrations/ migrations/
COPY --from=build /app/apps/myrmex/halkyone_myrmex_server/web/passkey/page.js web/passkey/page.js
COPY --from=build /app/apps/myrmex/halkyone_myrmex_server/lib/src/generated/protocol.yaml lib/src/generated/protocol.yaml

# No root rights needed: it listens on 8080 and 8082 and writes nothing.
RUN useradd --system --no-create-home --shell /usr/sbin/nologin app
USER app

# The API server, and the web server the register tells of accounts gone (ADR
# 0016), reached on the instance's own network alone.
EXPOSE 8080 8082

ENTRYPOINT ["/bin/sh", "-c", "exec ./bin/server --mode=$runmode --server-id=$serverid --logging=$logging --role=$role \"$@\"", "--"]
CMD []
