#!/bin/bash
# Executado dentro da VM via SSH (usuário archuser).
set -euo pipefail
PW=archuser

echo "===== 1/2 Atualizando o sistema ====="
echo "$PW" | sudo -S pacman -Syu --noconfirm

echo "===== 2/2 Dependências de build (required + recommended) ====="
echo "$PW" | sudo -S pacman -S --needed --noconfirm \
  base-devel git cmake ninja pkgconf clang python gettext curl minisign \
  wayland wayland-protocols libglvnd mesa libdrm libxkbcommon libinput seatd \
  systemd-libs pam fontconfig freetype2 harfbuzz icu expat libpng libjpeg-turbo \
  zlib libwebp libtiff libheif libjxl openjpeg2 highway abseil-cpp \
  libpipewire ffmpeg libva libxcb \
  libarchive fuse3 libmtp smbclient libssh libzip libxcrypt libxcursor pcre2 gtk3

echo "===== Módulos pkg-config ====="
for m in wayland-client wayland-server wayland-protocols egl glesv2 gbm libdrm \
  xkbcommon libinput libseat libudev libsystemd fontconfig freetype2 harfbuzz \
  icu-uc icu-i18n libpng libjpeg zlib libwebp libtiff-4 libheif libjxl libjxl_threads \
  lcms2 libopenjp2 libhwy absl_flat_hash_set libpipewire-0.3 libspa-0.2 \
  libavcodec libavformat libavutil libswscale libva xcb xcb-composite xcb-xfixes \
  xcb-shape xcb-sync libarchive fuse3 libmtp smbclient libssh libxcursor libpcre2-8; do
  if ! pkg-config --exists "$m"; then echo "FALTA: $m"; fi
done
echo "DEPS_OK"
