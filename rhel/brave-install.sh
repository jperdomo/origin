#!/bin/bash
set -e
sudo dnf install -y dnf-plugins-core
BRAVE_REPO=https://brave-browser-rpm-release.s3.brave.com/brave-browser.repo
# Fedora 41+ uses dnf5, RHEL and its rebuilds use dnf4. The syntax differs.
if dnf --version 2>/dev/null | grep "^dnf5 version" >/dev/null; then
    sudo dnf config-manager addrepo --overwrite --from-repofile="$BRAVE_REPO"
else
    sudo dnf config-manager --add-repo "$BRAVE_REPO"
fi
sudo rpm --import https://brave-browser-rpm-release.s3.brave.com/brave-core.asc
sudo dnf install -y brave-browser