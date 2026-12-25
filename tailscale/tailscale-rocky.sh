#!/bin/bash
set -e

# Root Check
if [ "$EUID" -eq 0 ]; then
  # Major version of RHEL or a rebuild (Rocky, Alma, CentOS Stream)
  EL_MAJOR=$(rpm -E '%{?rhel}')
  if ! [[ "$EL_MAJOR" =~ ^[0-9]+$ ]]; then
    echo "This script is for RHEL and its rebuilds only."
    exit 1
  fi

  echo "You have ROOT access.

Tailscale RHEL$EL_MAJOR Install starting...

"
sleep 3

#RHEL Repo
dnf config-manager --add-repo "https://pkgs.tailscale.com/stable/rhel/$EL_MAJOR/tailscale.repo"

# Install
dnf install -y tailscale
systemctl enable --now tailscaled
tailscale up

else
echo "

[ MUST RUN AS ROOT! ]

"
exit 1
fi
