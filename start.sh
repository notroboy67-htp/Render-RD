#!/bin/bash
set -euo pipefail
: "${PORT:=10000}"
if [[ -z "${VNC_PASSWORD:-}" ]]; then
  echo "ERROR: Set VNC_PASSWORD in Render Environment."
  exit 1
fi
if [[ ${#VNC_PASSWORD} -lt 8 ]]; then
  echo "ERROR: VNC_PASSWORD must be at least 8 characters."
  exit 1
fi
mkdir -p /root/.vnc /var/run/dbus
x11vnc -storepasswd "$VNC_PASSWORD" /root/.vnc/passwd >/dev/null
Xvfb :0 -screen 0 1280x800x24 -ac +extension GLX +render -noreset &
sleep 2
dbus-daemon --system --fork || true
export DISPLAY=:0
startxfce4 >/tmp/xfce.log 2>&1 &
x11vnc -display :0 -rfbauth /root/.vnc/passwd -forever -shared \
  -rfbport 5900 -listen 127.0.0.1 -noxdamage -repeat >/tmp/x11vnc.log 2>&1 &
# XRDP is started internally for experimentation; public TCP/3389 is not
# generally exposed by Render Web Services.
xrdp-sesman || true
xrdp || true
sleep 2
echo "NRB desktop starting on Render HTTP port ${PORT}"
exec websockify --web=/usr/share/novnc "${PORT}" 127.0.0.1:5900
