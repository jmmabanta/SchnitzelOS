#!/usr/bin/env bash

echo "::group:: ===$(basename "$0")==="

set -eoux pipefail

systemctl enable bootc-enforce-sigpolicy.service

systemctl preset brew-setup.service
# Add linuxbrew to the list of paths usable by `sudo`
# not a sudoers.d override because we want to get updates from upstream and not break everything
sed -Ei "s/secure_path = (.*)/secure_path = \1:\/home\/linuxbrew\/.linuxbrew\/bin/" /etc/sudoers

systemctl enable flatpak-preinstall.service
systemctl --global enable bazaar-daemon.service

systemctl enable sync-nvidia-flatpak.service

# Plasma Login is buggy (often black screen) so I replaced it with greetd
systemctl enable greetd.service

# Use ublue-os/uupd for automatic updates, not rpm-ostree
systemctl enable uupd.timer
systemctl disable rpm-ostreed-automatic.timer

# Better gaming networking
systemctl enable bpfrag.service
systemctl enable bpftune.service

# Auto-sets niceness of games
systemctl enable ananicy-cpp.service

systemctl enable dmemcg-booster-system.service
systemctl --global enable dmemcg-booster-user.service
systemctl --global enable umbriel-vram-booster.service

systemctl enable docker.socket
systemctl enable podman.socket

systemctl enable cockpit.socket

# Regenerate CA trust and crypto policies.
systemctl enable bootc-update-ca-trust.service
systemctl enable bootc-update-crypto-policies.service

# Disable unneeded services that can slowdown boot
# https://github.com/ublue-os/bazzite/commit/d6334b34d3a75bd70082581d1337cbec849e695c
systemctl mask iscsi
# https://github.com/ublue-os/bazzite/pull/4279
systemctl mask systemd-remount-fs.service
# https://github.com/ublue-os/bazzite/pull/5449
systemctl mask fedora-atomic-desktop-appstream-cache-refresh

echo "::endgroup::"
