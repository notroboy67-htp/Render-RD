#!/usr/bin/env bash
set -Eeuo pipefail

log() { echo "[$(date -u +'%Y-%m-%dT%H:%M:%SZ')] $*"; }
fail() { log "ERROR: $*"; exit 1; }

: "${VNC_PASSWORD:?Set VNC_PASSWORD in Render Environment (minimum 8 characters).}"
if [ "${#VNC_PASSWORD}" -lt 8 ]; then
  fail "VNC_PASSWORD must contain at least 8 characters."
fi

PORT="${PORT:-10000}"
RDP_USERNAME="${RDP_USERNAME:-nrb}"
RDP_PASSWORD="${RDP_PASSWORD:-$VNC_PASSWORD}"
TS_HOSTNAME="${TS_HOSTNAME:-nrb-rdp}"
TS_AUTHKEY="${TS_AUTHKEY:-}"

if [ "${#RDP_PASSWORD}" -lt 8 ]; then
  fail "RDP_PASSWORD must contain at least 8 characters."
fi

# Configure the desktop account used by XRDP.
if ! id "$RDP_USERNAME" >/dev/null 2>&1; then
  useradd -m -s /bin/bash "$RDP_USERNAME"
  echo "$RDP_USERNAME ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/$RDP_USERNAME"
  chmod 0440 "/etc/sudoers.d/$RDP_USERNAME"
fi
echo "$RDP_USERNAME:$RDP_PASSWORD" | chpasswd
printf '%s\n' 'startxfce4' > "/home/$RDP_USERNAME/.xsession"
chown "$RDP_USERNAME:$RDP_USERNAME" "/home/$RDP_USERNAME/.xsession"

# Start a shared XFCE desktop for browser-based VNC access.
log "Starting D-Bus and virtual X display..."
mkdir -p /run/dbus
dbus-daemon --system --fork || true
Xvfb :0 -screen 0 1280x800x24 -ac +extension RANDR &
sleep 2
su - "$RDP_USERNAME" -c 'export DISPLAY=:0; dbus-run-session -- startxfce4' &
sleep 4

# VNC password is stored in a file readable only by root.
x11vnc -storepasswd "$VNC_PASSWORD" /root/.vnc-pass
chmod 600 /root/.vnc-pass
log "Starting VNC server..."
x11vnc -display :0 -forever -shared -rfbauth /root/.vnc-pass \
  -rfbport 5900 -listen 127.0.0.1 -noxdamage -repeat &

# Start native XRDP for clients that support RDP.
log "Starting XRDP..."
service xrdp-sesman start
service xrdp start

# Tailscale runs in userspace mode: no /dev/net/tun device is required.
# Use an ephemeral auth key because Render containers can be recreated.
if [ -n "$TS_AUTHKEY" ]; then
  log "Starting Tailscale userspace networking..."
  tailscaled \
    --tun=userspace-networking \
    --state=mem: \
    --socket=/var/run/tailscale/tailscaled.sock \
    --socks5-server=127.0.0.1:1055 \
    >/tmp/tailscaled.log 2>&1 &
  for i in $(seq 1 30); do
    if tailscale --socket=/var/run/tailscale/tailscaled.sock status >/dev/null 2>&1; then
      break
    fi
    sleep 1
  done

  tailscale --socket=/var/run/tailscale/tailscaled.sock up \
    --auth-key="$TS_AUTHKEY" \
    --hostname="$TS_HOSTNAME" \
    --accept-dns=false \
    --reset

  # Expose XRDP only to devices authorized on this tailnet.
  tailscale --socket=/var/run/tailscale/tailscaled.sock \
    serve --tcp=3389 tcp://127.0.0.1:3389

  log "Tailscale IPv4 address:"
  tailscale --socket=/var/run/tailscale/tailscaled.sock ip -4 || true
  tailscale --socket=/var/run/tailscale/tailscaled.sock status || true
else
  log "WARNING: TS_AUTHKEY is not set. Browser VNC will work, but private Tailscale RDP will not start."
fi

# Render forwards its public HTTP(S) traffic to PORT. noVNC is served here.
log "Starting noVNC/websockify on port ${PORT}..."
exec websockify --web=/usr/share/novnc "0.0.0.0:${PORT}" 127.0.0.1:5900
