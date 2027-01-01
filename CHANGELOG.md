# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

## [Unreleased]

### Added
- mac/basics-mac.sh: install Signal, Handy, Obsidian, OpenLogi and the Hermes desktop app, and set Brave as the default browser
- mac/openlogi-config.sh and mac/openlogi.toml: set the MX Master 4 buttons in OpenLogi; run by mac/basics-mac.sh
- mac/azure-vpn-setup.sh: set up, connect, check and undo an Azure point-to-site VPN with OpenVPN and a client certificate; all values come from a private settings file
- mac/system-settings.sh: two finger right click on the trackpad, and the Pro profile as the Terminal default
- mac/system-settings.sh: install IBM Plex Mono and use it at size 13, with smoothing on, in the Terminal Pro profile
- `bazzite/scripts/no-sleep.sh` (via the `nosleep` option): never suspend or hibernate, so SSH/Cockpit stay reachable. Masks all five sleep targets, which sits under the actual culprit on Bazzite — Steam Game Mode's own idle timer calls suspend over DBus through logind, and `logind`'s `IdleAction` / KDE PowerDevil are both innocent. `--revert` / `--status`; warns on laptops (use `lidserver` instead) and when VMs are running
- `bazzite/configure-bazzite.sh`: grouped two-phase TUI configurator for a fresh Bazzite install (pick sections, then toggle items per section); idempotent, re-runnable, with a `NO_TUI` numbered fallback. Options: brave, ptyxis, perf, dboost, asus, lighting, m4key, virt, cockpit, ollama, theme, kde-dark, nmtui
- G14 asusctl setup: `g14/asusd-deploy.sh` (deploy the asusd root daemon on atomic Bazzite, since the brew cask postflight can't sudo), `g14/lighting.sh` + `g14/lighting-service.sh` (slash solid/dimmed + keyboard colour, re-applied at login), `g14/m4-bind.sh` (bind the M4 key / XF86Launch1 to ROG Control Center)
- `bazzite/kde-macos-theme.sh` + helpers (`kde-remove-full-bottom-panel.py`, `kde-remove-mac-panels.py`, `kde-dock-launchers.py`, `pin-to-dock.sh`): WhiteSur macOS look applied non-destructively (no `--resetLayout`) with a native top bar + floating dock, persistent panel edits (stop plasmashell → edit config → restart), and lock-screen wallpaper sync
- `bazzite/kde-default-dark.sh`: revert to stock KDE Breeze Dark and the default bottom-bar layout, preserving pinned apps and the Bazzite launcher logo
- Ptyxis terminal setup (via `configure-bazzite.sh`): rpm-ostree layer (reboot), set as default terminal, dark, and first in the dock
- `wg-rsync/` directory: generic file-transfer harness over containerized WireGuard with SSH bootstrap, multi-path batching, and `.env` configuration
- NixOS declarative system configuration (flake) with Hyprland desktop
- `.claude/` to .gitignore for Claude Code local settings
- MIT LICENSE file
- .gitignore entries for #archive/, editor files, .vscode/, .idea/, Thumbs.db
- `set -e` to all scripts (exit on error)

### Changed
- rhel/auto-dnf.sh: schedule daily updates with a systemd timer on dnf4 and dnf5, instead of updating once
- mac/basics-mac.sh: update the app list, including Rancher Desktop and standalone Tailscale; replace RunCat with RunCat Neo; remove Elgato Stream Deck, Zed and the App Store Tailscale
- ubuntu/claude-install.sh: install from Anthropic's signed apt repo
- Replace iperf with iperf3 in the mac, Ubuntu and Debian basics scripts
- alpine/basics-alpine.sh: replace neofetch, which Alpine dropped, with fastfetch
- ubuntu/make-vm.sh: new VMs check out the latest pushed commit of the local clone instead of a fixed one; Ubuntu ISOs moved to 26.04.1 and Fido to v1.72
- g14/setup-g14-ubuntu.sh: build asusctl from its new home on GitHub
- g14/setup-g14.sh: rewrite the asusctl section for atomic Bazzite (brew casks + `asusd-deploy.sh`, not dnf/COPR); asusd owns the platform profile so tuned/tuned-ppd are masked
- bazzite/ollama-podman.sh: make idempotent (start the existing container instead of erroring if it already exists)
- Enable NVIDIA Dynamic Boost (`nvidia-powerd`) via the `dboost` option — fixes the RTX 5070 Ti mobile pinned at 180 MHz under load on the G14
- Reorganize .gitignore with categories and add .env and Excel temp file exclusions
- Update mac/basics-mac.sh: add zed, remove monitorcontrol/utm/webstorm/TickTick, clean up dead code
- win/install-winget.ps1: ExecutionPolicy Unrestricted → RemoteSigned
- bazzite/ollama-podman.sh: bind port 11434 to 127.0.0.1 instead of 0.0.0.0
- Standardize all root checks to use `$EUID` instead of `whoami`/`$UID`
- tailscale/tailscale-routing.sh: interactive subnet input instead of hardcoded values
- Rename dockge/dockage-deploy.sh → dockge-deploy.sh (typo fix)

### Fixed
- Stale installer checksums: `mac/homebrew-setup.sh`, `tailscale/install-tailscale.sh`, `ubuntu/tailscale-install.sh` and the rustup step in `g14/setup-g14-ubuntu.sh` now pin a fixed version with its matching checksum
- mac/basics-mac.sh: keep going past a failed install and list the failures at the end; mac/auto-brew.sh: write a valid plist and do not stop when no job is loaded yet
- mac/system-settings.sh: no longer stops when macOS blocks the window title icons setting; restart the Dock and Finder once, at the end
- rhel/avahi-install.sh: no longer renames the machine to `gamma-openbao`
- rhel/dnf-speedup.sh: `installonly_limit` was turned from 3 into 33
- rhel/docker-install.sh, rhel/brave-install.sh: work with both dnf4 and dnf5
- rhel/nvidia-drivers.sh: replace `groupupdate`, which dnf5 removed
- rhel/cockpit-install.sh: a failed status check no longer stops the firewall step
- tailscale/tailscale-rocky.sh: use the repo for the running RHEL version instead of always 9, and exit 1 when not root
- debian/docker-user.sh, debian/sudo-user.sh: no longer stop in a `newgrp` subshell
- debian/basics-debian.sh: install neofetch or fastfetch, whichever the release has
- ubuntu/docker-install.sh, ubuntu/vscode-apt.sh: can be re-run when the keyring already exists
- ubuntu/docker-install.sh, ubuntu/ssh-enable.sh: status output no longer opens a pager
- ubuntu/lid-ignore.sh: reload logind instead of restarting it, which could crash the desktop session
- ubuntu/make-vm.sh: run the repo checkout inside the installed Ubuntu system instead of the installer environment
- nixos/modules/desktop.nix: update package and option names that nixos-unstable renamed or removed
- G14 scripts: update for the current asusctl commands, cask layout and desktop file name; lighting, daemon deploy and the M4 key also still work with the older cask
- Fix unicode en-dash in proxmox/nvidia-proxmox-drivers-container-toolkit.sh (command was silently failing)
- Quote variables in git/git-setup.sh, debian/sudo-user.sh, debian/user-add.sh
- Quote hostnames in ubuntu/hostname-set.sh, rhel/hostname-set.sh
- Hide token input in ubuntu/livepatch.sh (read -rs)
- tailscale/tailscale-rocky.sh: `wait 3` → `sleep 3`
- bazzite/cockpit-bazzite.sh: `mkdir` → `mkdir -p`
- rhel/media-codecs.sh: add missing `-y` flag to `dnf install`
- debian/flatpak-install.sh: fix "Flatak" typo

### Removed
- Remove zed/ (the installer linked to a deleted settings file)
- Remove win/runcat/runcat-install.ps1 (broken)
- win/win-basics.ps1: remove NVIDIA GeForce Experience and Remote Desktop Manager Free, which are no longer in winget
- Remove mac/ai-setup.sh (OrbStack and Ollama no longer wanted)
- Remove others/ directory (misc scripts, selector)
- Remove mac/#archive/ directory (contained hardcoded personal info)
- Remove rclone/ directory (hardcoded personal paths)
- Remove rsync/ directory (hardcoded IP, example script)
- Remove rhel/virt-user_reset.sh (hardcoded username, broken sudo redirect)
- Remove ubuntu/gnome-extensions.sh (both implementations broken)
- Remove mac/office-install.sh commented-out dead code
- Remove REVIEW.md (all items resolved)
