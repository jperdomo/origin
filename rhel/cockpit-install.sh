#!/bin/bash
set -e
#Update
sudo dnf upgrade --refresh -y

#Install
sudo dnf install -y dnf-plugins-core
sudo dnf install -y cockpit cockpit-selinux

#Enable Services
sudo systemctl enable --now cockpit.socket

#Status
systemctl status cockpit.socket --no-pager || true

#Firewall
sudo firewall-cmd --permanent --add-service=cockpit
sudo firewall-cmd --reload