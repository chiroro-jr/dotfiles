#!/usr/bin/env bash

set -euo pipefail

INSTALL_DIR="$HOME/.local/share/mausbot"
DESKTOP_DIR="$HOME/.local/share/applications"
DESKTOP_FILE="$DESKTOP_DIR/mausbot.desktop"
BIN_PATH="$HOME/.local/bin/mausbot"
ICON_PATH="$HOME/.local/share/icons/hicolor/512x512/apps/mausbot.png"

info() {
  echo "[INFO] $*"
}

remove_path() {
  local path="$1"

  if [ -e "$path" ] || [ -L "$path" ]; then
    rm -rf "$path"
    info "Removed: $path"
  fi
}

main() {
  info "Uninstalling MausBot..."

  # The app runs its own local server too; stop both before removing the files.
  if pkill -f "^$INSTALL_DIR/app/" 2>/dev/null; then
    info "Stopped running MausBot."
  fi

  remove_path "$INSTALL_DIR"
  remove_path "$DESKTOP_FILE"
  remove_path "$BIN_PATH"
  remove_path "$ICON_PATH"

  if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$DESKTOP_DIR" >/dev/null 2>&1 || true
  fi

  info "MausBot uninstalled. Its local data in ~/.openmausbot and app settings in ~/.config were kept."
}

main "$@"
