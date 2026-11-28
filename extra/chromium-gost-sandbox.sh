#!/usr/bin/env bash
# Chromium-Gost в песочнице без root: bwrap.
# Скрывает реальный /home, даёт браузеру отдельные /tmp, /dev и PID-namespace.
# Сеть НЕ изолируется: для блокировки localhost/LAN нужен firejail (см. README).
set -euo pipefail

UID_NUM="$(id -u)"
SOURCE="${CHROMIUM_GOST_SOURCE:-$HOME/.local/lib/chromium-gost}"

if [ ! -x "$SOURCE/chromium-gost" ]; then
  echo "Не найден браузер: $SOURCE/chromium-gost" >&2
  echo "Укажите CHROMIUM_GOST_SOURCE=/путь/к/каталогу/с/chromium-gost" >&2
  exit 1
fi

exec bwrap \
  --unshare-all --share-net \
  --ro-bind / / \
  --bind /proc /proc \
  --dev /dev \
  --tmpfs /home \
  --tmpfs /tmp \
  --bind "/run/user/$UID_NUM" "/run/user/$UID_NUM" \
  --ro-bind "$SOURCE" /opt \
  --setenv HOME /tmp/fakehome \
  --dir /tmp/fakehome \
  --setenv XDG_RUNTIME_DIR "/run/user/$UID_NUM" \
  --setenv WAYLAND_DISPLAY "${WAYLAND_DISPLAY:-wayland-0}" \
  --setenv DBUS_SESSION_BUS_ADDRESS "unix:path=/run/user/$UID_NUM/bus" \
  --setenv CRGOST_EGRESS log \
  /opt/chromium-gost \
  --no-sandbox \
  --disable-gpu \
  --disable-breakpad \
  --disable-crash-reporter \
  --disable-dev-shm-usage \
  --user-data-dir=/tmp/chromium-gost-profile \
  --no-first-run --no-default-browser-check --password-store=basic \
  "$@"
