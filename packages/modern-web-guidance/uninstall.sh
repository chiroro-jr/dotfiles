#!/bin/sh
# Modern Web Guidance Uninstaller Script
# Removes the Modern Web Guidance CLI from the global mise config and uninstalls it

set -e

# Check if mise is installed
if ! command -v mise >/dev/null 2>&1; then
    echo "Mise not installed. Run packages/mise/install.sh first."
    exit 1
fi

# Remove the CLI from the global config and uninstall it
mise unuse -g npm:modern-web-guidance@latest
mise uninstall npm:modern-web-guidance@latest
