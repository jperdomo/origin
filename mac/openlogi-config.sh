#!/bin/bash
set -e

# Applies mac/openlogi.toml to the MX Master 4 connected to this Mac.
# Button settings already in OpenLogi are kept unless --force is given.

FORCE=0
case "${1:-}" in
    "") ;;
    --force) FORCE=1 ;;
    *) echo "Usage: $0 [--force]" >&2; exit 2 ;;
esac

SOURCE="$(cd "$(dirname "$0")" && pwd)/openlogi.toml"
APP="${OPENLOGI_APP:-/Applications/OpenLogi.app}"
CLI="$APP/Contents/MacOS/openlogi"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/openlogi/config.toml"

if [ ! -x "$CLI" ]; then
    echo "OpenLogi is not installed. Run mac/basics-mac.sh first." >&2
    exit 1
fi

# OpenLogi files settings under the mouse's serial, or its unit ID when it
# reports no serial. b042 is the MX Master 4.
mouse_ids() {
    { "$CLI" list 2>/dev/null || true; } | awk '
        /model_ids=\[[0-9a-f,]*b042/ {
            serial = ""; unit = ""
            for (i = 1; i <= NF; i++) {
                if ($i ~ /^serial=/) serial = tolower(substr($i, 8))
                if ($i ~ /^unit_id=/) unit = tolower(substr($i, 9))
            }
            if (serial ~ /^[0-9a-z]+$/) print "serial:" serial
            else if (unit ~ /^[0-9a-f]+$/ && unit != "00000000") print "unit:" unit
        }' | sort -u
}

app_open() {
    pgrep -f "$APP/Contents/MacOS/openlogi-desktop" >/dev/null
}

MOUSE="$(mouse_ids)"
if [ -z "$MOUSE" ]; then
    open "$APP"
    echo "Turn on the MX Master 4 and allow Accessibility and Input Monitoring for OpenLogi Agent."
fi
while [ -z "$MOUSE" ]; do
    if ! read -r -p "Press Enter to look for the mouse, or type s to skip: " REPLY || [ "$REPLY" = "s" ]; then
        echo "Mouse settings not applied. Run mac/openlogi-config.sh later." >&2
        exit 1
    fi
    MOUSE="$(mouse_ids)"
done
if [ "$(printf '%s\n' "$MOUSE" | wc -l)" -gt 1 ]; then
    echo "More than one MX Master 4 is connected. Turn one off and run this again." >&2
    exit 1
fi

if [ "$FORCE" -eq 0 ] && grep -qsF "[devices.\"$MOUSE\".bindings" "$CONFIG"; then
    echo "OpenLogi already has button settings for this mouse, keeping them."
    echo "To replace them: bash mac/openlogi-config.sh --force"
    exit 0
fi

# The app will not save over a file that changed while it was open, so close it
if app_open; then
    osascript -e 'tell application id "org.openlogi.openlogi" to quit' >/dev/null 2>&1 || true
    for _ in 1 2 3 4 5 6 7 8 9 10; do
        app_open || break
        sleep 1
    done
    if app_open; then
        echo "Quit OpenLogi (Command+Q in its window), then run mac/openlogi-config.sh again." >&2
        exit 1
    fi
fi

mkdir -p "$(dirname "$CONFIG")"
NEW="$(mktemp "$CONFIG.XXXXXX")"
trap 'rm -f "$NEW"' EXIT
if [ -f "$CONFIG" ]; then
    BACKUP="$CONFIG.origin-$(date +%Y%m%d-%H%M%S)"
    cp -p "$CONFIG" "$BACKUP"
    echo "Backup: $BACKUP"
    # Drop only this mouse's button settings; everything else stays
    awk -v prefix="[devices.\"$MOUSE\".bindings" '
        /^[[:space:]]*\[/ {
            line = $0
            sub(/^[[:space:]]*/, "", line)
            drop = (index(line, prefix) == 1)
        }
        !drop' "$CONFIG" > "$NEW"
else
    echo "schema_version = 11" > "$NEW"
fi
{ echo; grep -v '^#' "$SOURCE" | sed "s/@MOUSE@/$MOUSE/"; } >> "$NEW"
mv "$NEW" "$CONFIG"

# Opening the app makes its background agent load the new file
open "$APP"
echo "MX Master 4 buttons set in $CONFIG"

STATUS=""
for _ in 1 2 3 4 5 6 7 8 9 10; do
    STATUS="$("$CLI" api status 2>/dev/null || true)"
    case "$STATUS" in *'"ok":true'*) break ;; esac
    sleep 1
done
case "$STATUS" in
    *'"accessibility_granted":true'*) ;;
    *) echo "Allow OpenLogi Agent (not OpenLogi) in System Settings > Privacy & Security > Accessibility, or the buttons will not work." ;;
esac
case "$STATUS" in
    *'"input_monitoring_granted":true'*) ;;
    *) echo "Allow OpenLogi Agent (not OpenLogi) in System Settings > Privacy & Security > Input Monitoring." ;;
esac
