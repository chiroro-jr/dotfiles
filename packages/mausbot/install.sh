#!/usr/bin/env bash

set -euo pipefail

# The MausBot desktop app (OpenMausBot), from the project's own GitHub releases.
REPO="milind-soni/OpenMausBot"
RELEASE_URL="https://github.com/${REPO}/releases/latest/download"
# electron-builder's update manifest: version, AppImage name and its SHA-512.
MANIFEST_URL="$RELEASE_URL/latest-linux.yml"

INSTALL_DIR="$HOME/.local/share/mausbot"
APP_DIR="$INSTALL_DIR/app"
LAUNCHER_PATH="$INSTALL_DIR/mausbot"
VERSION_PATH="$INSTALL_DIR/version.txt"
DESKTOP_DIR="$HOME/.local/share/applications"
DESKTOP_FILE="$DESKTOP_DIR/mausbot.desktop"
BIN_DIR="$HOME/.local/bin"
BIN_PATH="$BIN_DIR/mausbot"
ICON_DIR="$HOME/.local/share/icons/hicolor/512x512/apps"
ICON_PATH="$ICON_DIR/mausbot.png"

info() {
  echo "[INFO] $*"
}

warn() {
  echo "[WARN] $*" >&2
}

error() {
  echo "[ERROR] $*" >&2
  exit 1
}

download_file() {
  curl -fL --progress-bar --retry 3 --retry-delay 2 "$1" -o "$2"
}

# Prints the version, AppImage file name and its SHA-512 (base64) from the manifest.
resolve_release() {
  curl -fsSL --retry 3 "$MANIFEST_URL" | python3 -I -c '
import re
import sys

text = sys.stdin.read()
version = re.search(r"^version:\s*(\S+)", text, re.M)
path = re.search(r"^path:\s*(\S+\.AppImage)", text, re.M)
sha512 = re.search(r"^sha512:\s*(\S+)", text, re.M)
if not (version and path and sha512):
    sys.exit("latest-linux.yml has no AppImage entry")
print(version.group(1))
print(path.group(1))
print(sha512.group(1))
'
}

# The manifest gives the SHA-512 in base64, as electron-builder writes it.
verify_sha512() {
  python3 -I -c '
import base64
import hashlib
import sys

digest = hashlib.sha512()
with open(sys.argv[1], "rb") as fh:
    for chunk in iter(lambda: fh.read(1 << 20), b""):
        digest.update(chunk)
sys.exit(0 if base64.b64encode(digest.digest()).decode() == sys.argv[2] else 1)
' "$1" "$2"
}

write_launcher() {
  # APPIMAGE is deliberately left unset: without it the app's built-in updater stays off, so
  # updates come only from this script, verified against the release's checksum.
  cat > "$LAUNCHER_PATH" <<EOF
#!/bin/sh
export APPDIR="$APP_DIR"
exec "$APP_DIR/AppRun" "\$@"
EOF
  chmod +x "$LAUNCHER_PATH"
}

write_desktop_file() {
  cat > "$DESKTOP_FILE" <<EOF
[Desktop Entry]
Version=1.0
Name=MausBot
Comment=Your team of AI bots, in a chat app
Exec=$LAUNCHER_PATH %U
TryExec=$LAUNCHER_PATH
Icon=$ICON_PATH
Terminal=false
Type=Application
Categories=Network;Chat;Development;
# Lets openmausbot:// pairing links open the app.
MimeType=x-scheme-handler/openmausbot;
StartupNotify=true
StartupWMClass=com.openmausbot.app
EOF
  chmod +x "$DESKTOP_FILE"
}

install_icon() {
  if [ -e "$APP_DIR/.DirIcon" ]; then
    cp -L "$APP_DIR/.DirIcon" "$ICON_PATH"
  else
    warn "AppImage has no .DirIcon; skipping icon install."
  fi
}

refresh_desktop_caches() {
  if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$DESKTOP_DIR" >/dev/null 2>&1 || true
  fi
  if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f "$HOME/.local/share/icons/hicolor" >/dev/null 2>&1 || true
  fi
}

main() {
  local tmp_dir version asset sha512 current_version
  local -a release

  [ "$(uname -m)" = "x86_64" ] || error "This installer only supports x86_64."
  command -v python3 >/dev/null 2>&1 || error "python3 is required to read the release manifest."

  info "Resolving the latest MausBot release..."
  mapfile -t release < <(resolve_release)
  [ "${#release[@]}" -eq 3 ] || error "Could not resolve the latest MausBot release."
  version="${release[0]}"
  asset="${release[1]}"
  sha512="${release[2]}"

  current_version=""
  [ -f "$VERSION_PATH" ] && current_version="$(cat "$VERSION_PATH")"
  if [ "$current_version" = "$version" ] && [ -x "$BIN_PATH" ]; then
    info "MausBot is already up to date (${version})."
    return 0
  fi

  info "Installing MausBot ${version} (was: ${current_version:-not installed})."

  tmp_dir="$(mktemp -d)"
  # Expand now: tmp_dir is local and gone by the time the EXIT trap runs.
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp_dir'" EXIT

  download_file "$RELEASE_URL/$asset" "$tmp_dir/$asset"
  verify_sha512 "$tmp_dir/$asset" "$sha512" || error "SHA-512 mismatch for $asset"
  chmod +x "$tmp_dir/$asset"

  info "Extracting the AppImage for FUSE-free execution..."
  (cd "$tmp_dir" && "./$asset" --appimage-extract >/dev/null)
  [ -x "$tmp_dir/squashfs-root/AppRun" ] || error "AppImage extraction did not produce an executable AppRun."

  if pgrep -f "^$APP_DIR/" >/dev/null 2>&1; then
    warn "MausBot is running; restart it to use ${version}."
  fi

  mkdir -p "$INSTALL_DIR" "$DESKTOP_DIR" "$BIN_DIR" "$ICON_DIR"
  rm -rf "$APP_DIR"
  mv "$tmp_dir/squashfs-root" "$APP_DIR"
  write_launcher
  printf '%s\n' "$version" > "$VERSION_PATH"

  install_icon
  write_desktop_file
  ln -sf "$LAUNCHER_PATH" "$BIN_PATH"
  refresh_desktop_caches

  info "MausBot ${version} installed. Run 'mausbot' or launch it from your application menu."
  info "Connect it to the homelab with + -> Connect to a server and a link from 'openmausbot pair'."
}

main "$@"
