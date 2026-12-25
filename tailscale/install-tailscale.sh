#!/bin/bash
set -e

TS_INSTALLER=$(mktemp)
trap 'rm -f "$TS_INSTALLER"' EXIT
# Pinned commit: update TS_COMMIT and the checksum together
TS_COMMIT=6384c5362f1e90bed038436d28f586fb14d2954b
curl -fsSL "https://raw.githubusercontent.com/tailscale/tailscale/$TS_COMMIT/scripts/installer.sh" -o "$TS_INSTALLER"
echo "361bef21cb4bd5d6a5d09d00863231dec9da07a0d17a8cd9f39bc55e62628558  $TS_INSTALLER" | sha256sum -c - >/dev/null
sh "$TS_INSTALLER"