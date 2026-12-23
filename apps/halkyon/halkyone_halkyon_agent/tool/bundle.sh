#!/usr/bin/env bash
# Packs Halkyon's agent as an MCP Bundle for Claude Desktop (ADR 0068, D1,
# D2), for this machine's system and architecture alone, as `dart build
# cli` builds for it:
#
#   apps/halkyon/halkyone_halkyon_agent/tool/bundle.sh [output folder]
#
# writes halkyon-agent-<version>-<os>-<arch>.mcpb there (build/ unless
# given). The bundle is a zip: manifest.json (manifest version 0.3), the
# icon, and the build under server/. Claude Desktop asks for the token in
# its form, keeps it as sensitive, and hands it over in
# HALKYON_AGENT_TOKEN, never as an argument.
set -euo pipefail

package=$(cd "$(dirname "$0")/.." && pwd)
out=$(realpath -m "${1:-$package/build}")
version=$(sed -n 's/^version: *//p' "$package/pubspec.yaml")
case "$(uname -s)" in
  Linux) os=linux ;;
  Darwin) os=darwin ;;
  *) os=win32 ;;
esac
arch=$(uname -m)

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
(cd "$package" && dart build cli -o "$work/build")
mkdir -p "$work/bundle"
cp -r "$work/build/bundle" "$work/bundle/server"
cp "$package/../halkyone_halkyon_flutter/assets/icon/halkyon_icon.png" \
  "$work/bundle/icon.png"
cp "$package/LICENSE" "$work/bundle/LICENSE"

cat > "$work/bundle/manifest.json" <<EOF
{
  "manifest_version": "0.3",
  "name": "halkyon",
  "display_name": "Halkyon",
  "version": "$version",
  "description": "Reads the studysets you share with your Halkyon agent, and suggests changes, cards and notes for you to accept in Halkyon.",
  "author": { "name": "Halkyon Days" },
  "license": "AGPL-3.0-only",
  "icon": "icon.png",
  "server": {
    "type": "binary",
    "entry_point": "server/bin/halkyon_agent",
    "mcp_config": {
      "command": "\${__dirname}/server/bin/halkyon_agent",
      "args": ["--instance", "\${user_config.instance}", "mcp"],
      "env": { "HALKYON_AGENT_TOKEN": "\${user_config.token}" }
    }
  },
  "user_config": {
    "token": {
      "type": "string",
      "title": "Agent token",
      "description": "Copy it in Halkyon: Profile › Agents › Copy token.",
      "sensitive": true,
      "required": true
    },
    "instance": {
      "type": "string",
      "title": "Instance",
      "description": "Where your Halkyon account is.",
      "default": "https://halkyon.li",
      "required": true
    }
  },
  "compatibility": { "platforms": ["$os"] }
}
EOF

mkdir -p "$out"
file="$out/halkyon-agent-$version-$os-$arch.mcpb"
rm -f "$file"
# zip keeps the executable's mode, which the server needs to start.
(cd "$work/bundle" && zip -qr "$file" .)
echo "Packed $file." >&2
