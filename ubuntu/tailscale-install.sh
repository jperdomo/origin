#!/bin/bash
set -e

echo "Installing Tailscale..."
TS_INSTALLER=$(mktemp)
trap 'rm -f "$TS_INSTALLER"' EXIT
# Pinned commit: update TS_COMMIT and the checksum together
TS_COMMIT=6384c5362f1e90bed038436d28f586fb14d2954b
curl -fsSL "https://raw.githubusercontent.com/tailscale/tailscale/$TS_COMMIT/scripts/installer.sh" -o "$TS_INSTALLER"
echo "361bef21cb4bd5d6a5d09d00863231dec9da07a0d17a8cd9f39bc55e62628558  $TS_INSTALLER" | sha256sum -c - >/dev/null
sh "$TS_INSTALLER"

echo ""
echo -n "Enter your Tailscale auth key (leave blank to authenticate manually later): "
read -r -s TS_AUTHKEY
echo ""

if [ -z "$TS_AUTHKEY" ]; then
    echo "No auth key provided. Run 'sudo tailscale up' to authenticate."
    exit 0
fi

echo -n "Accept subnet routes from other nodes? (y/n): "
read -r ACCEPT_ROUTES

# Pass the auth key via env var, not --authkey= on the command line
# (argv is world-readable via /proc/<pid>/cmdline).
TS_ARGS="--accept-dns"
if [[ "$ACCEPT_ROUTES" =~ ^[Yy]$ ]]; then
    TS_ARGS="$TS_ARGS --accept-routes"
fi

# shellcheck disable=SC2086
TS_AUTHKEY="$TS_AUTHKEY" sudo -E tailscale up $TS_ARGS

echo ""
tailscale status
