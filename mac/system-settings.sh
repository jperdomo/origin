#!/bin/bash
set -e

defaults write com.apple.screencapture location ~/Downloads
# Two finger right click, built-in trackpad and Magic Trackpad (corner click off)
defaults write com.apple.AppleMultitouchTrackpad "TrackpadRightClick" -bool "true"
defaults write com.apple.AppleMultitouchTrackpad "TrackpadCornerSecondaryClick" -int 0
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad "TrackpadRightClick" -bool "true"
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad "TrackpadCornerSecondaryClick" -int 0
defaults -currentHost write NSGlobalDomain "com.apple.trackpad.enableSecondaryClick" -bool "true"
defaults -currentHost write NSGlobalDomain "com.apple.trackpad.trackpadCornerClickBehavior" -int 0
echo "Log out and back in for two finger right click to take effect."
defaults write com.apple.dock "autohide" -bool "true"
defaults write com.apple.finder "ShowPathbar" -bool "true"
defaults write com.apple.finder "FXDefaultSearchScope" -string "SCcf"
# Ask Terminal itself: while open, it can overwrite a defaults write when it quits
if osascript \
    -e 'tell application "Terminal"' \
    -e 'set default settings to settings set "Pro"' \
    -e 'set startup settings to settings set "Pro"' \
    -e 'try' \
    -e 'set current settings of tabs of windows to settings set "Pro"' \
    -e 'end try' \
    -e 'end tell' >/dev/null; then
    echo "Terminal now uses the Pro profile."
else
    echo "Could not set the Pro profile. In Terminal > Settings > Profiles, select Pro and click Default."
fi
# Terminal font. Homebrew may not be on PATH yet on a new Mac
PLEX="$HOME/Library/Fonts/IBMPlexMono-Regular.otf"
if [ ! -f "$PLEX" ]; then
    PATH="$PATH:/opt/homebrew/bin:/usr/local/bin" brew install --cask font-ibm-plex-mono || true
fi
if [ ! -f "$PLEX" ]; then
    echo "Skipped the Terminal font: IBM Plex Mono did not install. Run mac/homebrew-setup.sh, then run this again."
else
    echo "Setting the Terminal font. This can take a minute or two."
    # macOS does not always notice new font files, so register them and wait
    swift - <<'SWIFT' || echo "macOS has not picked up IBM Plex Mono yet."
import AppKit
import CoreText

let dir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Fonts")
let files = try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)
for file in files where file.lastPathComponent.hasPrefix("IBMPlexMono-") {
    // Fails harmlessly if the font is already registered
    _ = CTFontManagerRegisterFontsForURL(file as CFURL, .user, nil)
}
for _ in 0..<20 {
    if NSFont(name: "IBMPlexMono", size: 13) != nil { exit(0) }
    RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.5))
}
exit(1)
SWIFT
    # Terminal ignores a font it cannot find without an error, so read it back
    FONT=""
    for _ in 1 2 3 4 5; do
        FONT=$(osascript \
            -e 'tell application "Terminal"' \
            -e 'set font name of settings set "Pro" to "IBMPlexMono"' \
            -e 'set font size of settings set "Pro" to 13' \
            -e 'set font antialiasing of settings set "Pro" to true' \
            -e 'delay 1' \
            -e 'return font name of settings set "Pro"' \
            -e 'end tell') || FONT=""
        case "$FONT" in *Plex*) break ;; esac
    done
    case "$FONT" in
        *Plex*) echo "Terminal now uses IBM Plex Mono 13." ;;
        *) echo "Terminal font NOT changed to IBM Plex Mono. It is using: ${FONT:-unknown}. Log out and back in, then run this again." ;;
    esac
fi
# macOS only allows this write if the terminal app has Full Disk Access
if ! defaults write com.apple.universalaccess "showWindowTitlebarIcons" -bool "true" 2>/dev/null; then
    echo "Skipped window title icons: macOS blocked the change. This is cosmetic and optional."
fi

# Restart once, after every setting is written
killall Dock || true
killall Finder || true
