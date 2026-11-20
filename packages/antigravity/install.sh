#!/bin/sh
# Antigravity CLI Installer Script
# Installs/updates Antigravity CLI globally via mise

set -e

# Check if mise is installed
if ! command -v mise >/dev/null 2>&1; then
    echo "Mise not installed. Run packages/mise/install.sh first."
    exit 1
fi

# 'mise use' both installs the latest version and sets it in the global config
mise use -g agy@latest
