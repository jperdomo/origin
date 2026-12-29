#!/bin/bash
set -e

# Installs keep going past a failure; anything that failed is listed at the end
FAILED=()

formula() {
    brew install "$1" || FAILED+=("$1")
}

# cask <token> [app path]: skipped if the app is already there
cask() {
    if [ -n "${2:-}" ] && [ -d "$2" ]; then
        echo "$1: $2 already installed, skipping"
        return 0
    fi
    brew install --cask "$1" || FAILED+=("$1")
}

app_store() {
    mas install "$1" || FAILED+=("$2")
}

# A new Homebrew install is not on PATH until the shell profile is set up
if ! command -v brew >/dev/null 2>&1; then
    for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
        if [ -x "$b" ]; then
            eval "$("$b" shellenv)"
            break
        fi
    done
fi
if ! command -v brew >/dev/null 2>&1; then
    echo "Homebrew not found. Run mac/homebrew-setup.sh first." >&2
    exit 1
fi

# Homebrew Update & Upgrade
brew update || FAILED+=("brew update")
brew upgrade || FAILED+=("brew upgrade")

# Homebrew CLI
for f in \
    git \
    gh \
    watch \
    stress \
    htop \
    bmon \
    btop \
    fastfetch \
    curl \
    iperf3 \
    nvtop \
    mas
do
    formula "$f"
done

echo "
| Homebrew CLI Complete |
"

# Homebrew Casks
cask remote-desktop-manager
cask cyberduck
cask brave-browser
cask rancher "/Applications/Rancher Desktop.app"
cask hermes-desktop "/Applications/Hermes Agent.app"
# Standalone Tailscale; it cannot sit alongside the App Store version
cask tailscale-app "/Applications/Tailscale.app"
cask signal "/Applications/Signal.app"
# Offline speech to text
cask handy "/Applications/Handy.app"
cask obsidian "/Applications/Obsidian.app"
# Terminal font, applied by system-settings.sh
cask font-ibm-plex-mono
cask openlogi "/Applications/OpenLogi.app"

echo "
| Homebrew Casks Complete |
"

# Default browser. Brave ignores --make-default-browser when it is already
# running, so ask macOS directly (needs macOS 12 or later)
if [ -d "/Applications/Brave Browser.app" ]; then
    echo "Setting Brave as the default browser. If macOS asks, click Use Brave."
    osascript -l JavaScript \
        -e 'ObjC.import("AppKit")' \
        -e 'const app = $.NSURL.fileURLWithPath("/Applications/Brave Browser.app")' \
        -e '$.NSWorkspace.sharedWorkspace.setDefaultApplicationAtURLToOpenURLsWithSchemeCompletionHandler(app, ObjC.wrap("http"), err => {})' \
        -e 'delay(1)' || FAILED+=("Brave as default browser")
fi

# MAS - https://github.com/mas-cli/mas
# RunCat Neo (needs macOS 26 or later)
app_store 6757801838 "RunCat Neo"
app_store 441258766 "Magnet"
app_store 905953485 "NordVPN"
app_store 425264550 "Blackmagic Disk Speed Test"
app_store 1289583905 "Pixelmator Pro"
app_store 404705039 "Graphic"
app_store 411643860 "DaisyDisk"
# Displays wattage
app_store 1642732100 "Watt"

echo "
| App Store Basics Complete |
"

# Mouse buttons. Last, because it may wait for OpenLogi's permissions
if [ -d "/Applications/OpenLogi.app" ]; then
    bash "$(dirname "$0")/openlogi-config.sh" || FAILED+=("OpenLogi mouse settings")
fi

if [ "${#FAILED[@]}" -gt 0 ]; then
    echo "Failed:" >&2
    printf '  %s\n' "${FAILED[@]}" >&2
    exit 1
fi
