#!/bin/bash
set -e

# Check that we're root; if not, fail out
if [ "$EUID" -ne 0 ]; then
    echo "This script must be run as 'root' or with 'sudo' to function."
    exit 1
fi

# Update + Install
apt update -y

# Debian 12 only has neofetch, Debian 13 only has fastfetch
FETCH=neofetch
if apt-cache show fastfetch >/dev/null 2>&1; then
    FETCH=fastfetch
fi

apt install -y \
sudo \
git \
gh \
nano \
curl \
htop \
bmon \
btop \
stress \
"$FETCH" \
iputils-ping \
net-tools \
iperf3 \
nfs-common
