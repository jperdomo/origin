#!/bin/bash
set -e

# Update now, then install updates every day. Never reboots on its own.
sudo dnf upgrade -y

# Fedora 41+ uses dnf5, RHEL and its rebuilds use dnf4
if dnf --version 2>/dev/null | grep "^dnf5 version" >/dev/null; then
    sudo dnf install -y dnf5-plugin-automatic
    CONF=/etc/dnf/automatic.conf
    # Without apply_updates, dnf5 only downloads the updates
    if [ ! -s "$CONF" ]; then
        printf '[commands]\napply_updates = yes\n' | sudo tee "$CONF" >/dev/null
    elif ! grep -qiE '^[[:space:]]*apply_updates[[:space:]]*=[[:space:]]*(yes|true|1|on)[[:space:]]*$' "$CONF"; then
        echo "$CONF already exists without apply_updates = yes. Set it under [commands], then run this again." >&2
        exit 1
    fi
    TIMER=dnf5-automatic.timer
else
    sudo dnf install -y dnf-automatic
    TIMER=dnf-automatic-install.timer
fi

sudo systemctl enable --now "$TIMER"
systemctl list-timers --no-pager "$TIMER" || true
echo "Automatic updates are on ($TIMER). Reboot yourself after kernel updates."
