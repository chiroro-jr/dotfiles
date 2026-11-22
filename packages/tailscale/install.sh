#!/bin/sh
# Tailscale Installer Script
# Installs Tailscale from the official Arch repository and starts its daemon.
# Not via mise: tailscaled runs as root, so its binary must not live in a user-writable folder.

set -e

REPO_ROOT="$(cd -- "$(dirname -- "$0")/../.." && pwd)"

yay -S --noconfirm --needed tailscale

# Route Tailscale's own traffic through Cloudflare WARP when it is connected (see the file).
sudo install -D -m 0644 "$REPO_ROOT/config/tailscale/10-warp-routing.conf" \
    /etc/systemd/system/tailscaled.service.d/10-warp-routing.conf
sudo systemctl daemon-reload
sudo systemctl enable tailscaled
sudo systemctl restart tailscaled

echo "Tailscale is running. Join your tailnet with: sudo tailscale up"
