#!/bin/sh

set -eu

if ! pacman-conf --repo-list | grep -qx multilib; then
  echo "The multilib repository must be enabled in /etc/pacman.conf." >&2
  exit 1
fi

# Install Wine and its user-facing helper as explicitly installed packages.
yay -S --noconfirm --needed \
  wine-staging \
  winetricks

# Optional Wine runtime libraries. wine-staging is a 64-bit (WoW64) build, so
# it needs no lib32-* packages. Marking these as dependencies allows the
# uninstall script to remove only those no longer needed by another package.
yay -S --noconfirm --needed --asdeps \
  wine-gecko \
  wine-mono \
  cabextract \
  unzip \
  7zip \
  freetype2 \
  ttf-ms-fonts \
  giflib \
  libpng \
  libldap \
  gnutls \
  mpg123 \
  openal \
  v4l-utils \
  libpulse \
  libgpg-error \
  alsa-plugins \
  alsa-lib \
  libjpeg-turbo \
  sqlite \
  libxcomposite \
  libxinerama \
  libgcrypt \
  ncurses \
  ocl-icd \
  libxslt \
  libva \
  gtk3 \
  gst-plugins-base-libs \
  vulkan-icd-loader

echo "Wine installed successfully."
