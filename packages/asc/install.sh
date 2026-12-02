#!/usr/bin/env bash

set -euo pipefail

REPO="rorkai/App-Store-Connect-CLI"
RELEASE_API_URL="https://api.github.com/repos/${REPO}/releases/latest"
INSTALL_DIR="$HOME/.local/bin"
BIN_PATH="$INSTALL_DIR/asc"
VERSION_DIR="$HOME/.local/share/asc"
VERSION_PATH="$VERSION_DIR/version.txt"

info() {
  echo "[INFO] $*"
}

error() {
  echo "[ERROR] $*" >&2
  exit 1
}

usage() {
  cat <<'EOF'
Usage: ./packages/asc/install.sh

Installs the latest asc (App Store Connect CLI) binary from GitHub Releases to ~/.local/bin/asc.

Options:
  -h, --help  Show this help message.
EOF
}

download_file() {
  local url="$1"
  local out="$2"
  local mode="${3:-quiet}"

  if command -v curl >/dev/null 2>&1; then
    if [ "$mode" = "progress" ]; then
      curl -fL --progress-bar --retry 3 --retry-delay 2 "$url" -o "$out"
    else
      curl -fsSL --retry 3 --retry-delay 2 "$url" -o "$out"
    fi
    return
  fi

  if command -v wget >/dev/null 2>&1; then
    if [ "$mode" = "progress" ]; then
      wget --show-progress -O "$out" "$url"
    else
      wget -qO "$out" "$url"
    fi
    return
  fi

  error "curl or wget is required to download files."
}

download_github_api_file() {
  local url="$1"
  local out="$2"

  if command -v curl >/dev/null 2>&1; then
    local headers=(
      -H "Accept: application/vnd.github+json"
      -H "X-GitHub-Api-Version: 2022-11-28"
    )
    [ -z "${GITHUB_RELEASES_TOKEN:-}" ] || headers+=(-H "Authorization: Bearer $GITHUB_RELEASES_TOKEN")
    curl -fsSL --retry 3 --retry-delay 2 "${headers[@]}" "$url" -o "$out"
    return
  fi

  if command -v wget >/dev/null 2>&1; then
    local headers=(
      --header="Accept: application/vnd.github+json"
      --header="X-GitHub-Api-Version: 2022-11-28"
    )
    [ -z "${GITHUB_RELEASES_TOKEN:-}" ] || headers+=(--header="Authorization: Bearer $GITHUB_RELEASES_TOKEN")
    wget -qO "$out" "${headers[@]}" "$url"
    return
  fi

  error "curl or wget is required to download files."
}

require_tools() {
  command -v python3 >/dev/null 2>&1 || error "python3 is required to parse GitHub release metadata."
  command -v sha256sum >/dev/null 2>&1 || error "sha256sum is required to verify the downloaded binary."
}

resolve_arch() {
  [ "$(uname -s)" = "Linux" ] || error "Only Linux is supported."

  case "$(uname -m)" in
    x86_64|amd64) printf '%s\n' "amd64" ;;
    aarch64|arm64) printf '%s\n' "arm64" ;;
    *) error "Unsupported architecture: $(uname -m)." ;;
  esac
}

resolve_release_metadata() {
  local metadata_path="$1"
  local arch="$2"

  download_github_api_file "$RELEASE_API_URL" "$metadata_path" || return 1

  python3 - "$metadata_path" "$arch" <<'PY'
import json
import sys

path = sys.argv[1]
arch = sys.argv[2]

with open(path, "r", encoding="utf-8") as fh:
    release = json.load(fh)

tag = release["tag_name"]
asset_name = f"asc_{tag}_linux_{arch}"
checksums_name = f"asc_{tag}_checksums.txt"
assets = release.get("assets", [])
asset = next((a for a in assets if a.get("name") == asset_name), None)
checksums = next((a for a in assets if a.get("name") == checksums_name), None)

if asset is None:
    print(f"Asset {asset_name} was not found in latest release.", file=sys.stderr)
    sys.exit(1)
if checksums is None:
    print(f"{checksums_name} was not found in latest release.", file=sys.stderr)
    sys.exit(1)

print(tag)
print(asset_name)
print(asset["browser_download_url"])
print(checksums["browser_download_url"])
PY
}

verify_checksum() {
  local checksums_path="$1"
  local binary_path="$2"
  local asset_name="$3"
  local expected

  expected="$(awk -v name="$asset_name" '$2 == name || $2 == "*" name {print $1}' "$checksums_path")"
  [ -n "$expected" ] || error "Could not find checksum for ${asset_name}."

  printf '%s  %s\n' "$expected" "$binary_path" | sha256sum -c - >/dev/null
}

main() {
  local arch tmp_dir metadata_path tmp_binary checksums_path tag asset_name binary_url checksums_url current_version release_metadata
  local -a release_data

  case "${1:-}" in
    -h|--help)
      usage
      exit 0
      ;;
    "") ;;
    *) error "Unknown option: $1" ;;
  esac

  require_tools
  arch="$(resolve_arch)"

  tmp_dir="$(mktemp -d)"
  trap "rm -rf '$tmp_dir'" EXIT

  metadata_path="$tmp_dir/release.json"

  info "Resolving latest asc release from ${RELEASE_API_URL}..."
  release_metadata="$(resolve_release_metadata "$metadata_path" "$arch")"
  mapfile -t release_data <<< "$release_metadata"

  [ "${#release_data[@]}" -ge 4 ] || error "Could not resolve latest asc release metadata."

  tag="${release_data[0]}"
  asset_name="${release_data[1]}"
  binary_url="${release_data[2]}"
  checksums_url="${release_data[3]}"

  current_version=""
  if [ -f "$VERSION_PATH" ]; then
    current_version="$(cat "$VERSION_PATH")"
  fi

  if [ "$current_version" = "$tag" ] && [ -x "$BIN_PATH" ]; then
    info "asc is already up to date (${tag}). Skipping installation."
    return 0
  fi

  info "Updating asc from ${current_version:-not installed} to ${tag}."

  tmp_binary="$tmp_dir/$asset_name"
  checksums_path="$tmp_dir/checksums.txt"

  info "Downloading ${asset_name}..."
  download_file "$binary_url" "$tmp_binary" "progress"
  download_file "$checksums_url" "$checksums_path"

  info "Verifying checksum..."
  verify_checksum "$checksums_path" "$tmp_binary" "$asset_name"

  mkdir -p "$INSTALL_DIR" "$VERSION_DIR"
  install -m 0755 "$tmp_binary" "$BIN_PATH"
  printf '%s\n' "$tag" > "$VERSION_PATH"

  info "asc installed successfully."
  info "Version: ${tag}"
  info "Path: ${BIN_PATH}"
}

main "$@"
