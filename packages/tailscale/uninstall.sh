#!/bin/sh
# Tailscale Uninstaller Script
# Stops the daemon and removes Tailscale and its WARP routing drop-in. This machine stays
# registered in the tailnet (state in /var/lib/tailscale is kept); run `sudo tailscale logout`
# first to remove it.

set -e

sudo systemctl disable --now tailscaled 2>/dev/null || true
sudo rm -f /etc/systemd/system/tailscaled.service.d/10-warp-routing.conf
sudo rmdir /etc/systemd/system/tailscaled.service.d 2>/dev/null || true
sudo systemctl daemon-reload
yay -Rns --noconfirm tailscale || true
