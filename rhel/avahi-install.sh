#!/bin/bash
# Install and configure Avahi (mDNS) for .local hostname resolution
set -e

sudo yum install -y avahi avahi-tools
sudo systemctl enable --now avahi-daemon
sudo firewall-cmd --permanent --add-service=mdns
sudo firewall-cmd --reload
