#!/usr/bin/env bash
# Chromium-Gost в песочнице без root: systemd --user.
# Сайт не видит домашний каталог и устройства. Сеть ограничивается только
# при запуске через firejail (см. README).
set -euo pipefail

BIN="${CHROMIUM_GOST_BIN:-$HOME/.local/bin/chromium-gost}"
UID_NUM="$(id -u)"
BASE="/run/user/$UID_NUM/chromium-gost"
PROFILE="$BASE/profile"
FAKE_HOME="$BASE/home"

mkdir -p "$PROFILE" "$FAKE_HOME"

PROPS=(
  # Файлы: только отдельный профиль, реальный /home полностью скрыт.
  -p "ProtectHome=tmpfs"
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

  # IPAddressDeny= работает только в системном менеджере (нужен root).
  # В user-менеджере systemd 262 он молча игнорируется, поэтому здесь
  # localhost не блокируется — для этого поставь firejail (см. README).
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
