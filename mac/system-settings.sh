#!/bin/bash
set -e

defaults write com.apple.screencapture location ~/Downloads
defaults write com.apple.dock "autohide" -bool "true" && killall Dock
defaults write com.apple.finder "ShowPathbar" -bool "true" && killall Finder
defaults write com.apple.finder "FXDefaultSearchScope" -string "SCcf" && killall Finder
defaults write com.apple.Terminal "Default Window Settings" -string "Pro"
defaults write com.apple.Terminal "Startup Window Settings" -string "Pro"
echo "New Terminal windows use the Pro profile after Terminal is restarted."
defaults write com.apple.universalaccess "showWindowTitlebarIcons" -bool "true" && killall Finder