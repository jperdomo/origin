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
defaults write com.apple.dock "autohide" -bool "true" && killall Dock
defaults write com.apple.finder "ShowPathbar" -bool "true" && killall Finder
defaults write com.apple.finder "FXDefaultSearchScope" -string "SCcf" && killall Finder
defaults write com.apple.Terminal "Default Window Settings" -string "Pro"
defaults write com.apple.Terminal "Startup Window Settings" -string "Pro"
echo "New Terminal windows use the Pro profile after Terminal is restarted."
# macOS only allows this write if the terminal app has Full Disk Access
if defaults write com.apple.universalaccess "showWindowTitlebarIcons" -bool "true" 2>/dev/null; then
    killall Finder
else
    echo "Skipped window title icons: macOS blocked the change."
    echo "Turn it on in System Settings > Accessibility > Display > Show window title icons."
fi
