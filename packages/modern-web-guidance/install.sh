#!/bin/sh
# Modern Web Guidance Installer Script
# Installs/updates the Modern Web Guidance CLI globally via mise

set -e

# Check if mise is installed
if ! command -v mise >/dev/null 2>&1; then
    echo "Mise not installed. Run packages/mise/install.sh first."
    exit 1
fi

# Published only on npm, so install it through mise's npm backend
# 'mise use' both installs the version and sets it in the global config
mise use -g npm:modern-web-guidance@latest
