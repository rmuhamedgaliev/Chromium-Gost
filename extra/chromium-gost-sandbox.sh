#!/usr/bin/env bash
# Chromium-Gost в песочнице без root: systemd --user + cgroup-файерволл.
# Сайт не видит домашний каталог, устройства, localhost и LAN.
set -euo pipefail

BIN="${CHROMIUM_GOST_BIN:-/opt/chromium-gost/chromium-gost}"
UID_NUM="$(id -u)"
BASE="/run/user/$UID_NUM/chromium-gost"
PROFILE="$BASE/profile"
FAKE_HOME="$BASE/home"

mkdir -p "$PROFILE" "$FAKE_HOME"

PROPS=(
  # Файлы: только отдельный профиль, реальный /home — только для чтения.
  -p "ProtectHome=read-only"
  -p "ProtectSystem=strict"
  -p "PrivateTmp=yes"
  -p "PrivateDevices=yes"
  -p "ReadWritePaths=$BASE"
  -p "Environment=HOME=$FAKE_HOME"
  -p "Environment=XDG_RUNTIME_DIR=/run/user/$UID_NUM"
  -p "Environment=WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-wayland-0}"
  # Видно всё, что не страница: CRGOST_EGRESS=log пишет в stderr.
  -p "Environment=CRGOST_EGRESS=log"

  # Ядро/система.
  -p "ProtectKernelTunables=yes"
  -p "ProtectKernelModules=yes"
  -p "ProtectKernelLogs=yes"
  -p "ProtectControlGroups=yes"
  -p "ProtectClock=yes"
  -p "ProtectHostname=yes"
  -p "LockPersonality=yes"
  -p "RestrictRealtime=yes"
  -p "NoNewPrivileges=yes"
  -p "RestrictSUIDSGID=yes"
  -p "CapabilityBoundingSet="
  -p "AmbientCapabilities="

  # Сеть: интернет да, свой комп и локальная сеть нет.
  -p "IPAddressAllow=ANY"
  -p "IPAddressDeny=127.0.0.0/8"
  -p "IPAddressDeny=::1/128"
  -p "IPAddressDeny=10.0.0.0/8"
  -p "IPAddressDeny=172.16.0.0/12"
  -p "IPAddressDeny=192.168.0.0/16"
  -p "IPAddressDeny=169.254.0.0/16"
  -p "IPAddressDeny=fc00::/7"
  -p "IPAddressDeny=fe80::/10"
)

# ГОСТ TLS через msspi грузит /opt/cprocsp/lib/amd64/libssp.so.
if [ -d /opt/cprocsp ]; then
  PROPS+=(-p "BindReadOnlyPaths=/opt/cprocsp")
fi

exec systemd-run --user --scope --unit="chromium-gost-$RANDOM" \
  "${PROPS[@]}" \
  "$BIN" \
  --user-data-dir="$PROFILE" \
  --no-first-run --no-default-browser-check --disable-gpu \
  --disable-breakpad --password-store=basic \
  "$@"
