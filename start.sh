
#!/usr/bin/env bash
set -Eeuo pipefail

# =====================================
# NRB RDP - Render Startup Configuration
# =====================================

# CHANGE THIS PASSWORD before uploading to GitHub.
RDP_USERNAME="nrb"
RDP_PASSWORD="NRB@Desktop2026"
VNC_PASSWORD="NRB@Desktop2026"

PORT="${PORT:-10000}"

log() {
    echo "[$(date -u +'%Y-%m-%dT%H:%M:%SZ')] $*"
}

# Create user if missing
if ! id "$RDP_USERNAME" >/dev/null 2>&1; then
    useradd -m -s /bin/bash "$RDP_USERNAME"
fi

echo "$RDP_USERNAME:$RDP_PASSWORD" | chpasswd

# Runtime directories
mkdir -p /run/dbus /var/run/xrdp /var/log/xrdp
mkdir -p /tmp/.X11-unix
chmod 1777 /tmp /tmp/.X11-unix

# Start D-Bus
if [ -f /usr/share/dbus-1/system.conf ]; then
    dbus-daemon --system --fork || true
fi

# Start virtual display
export DISPLAY=:0

if ! pgrep -f 'Xvfb :0' >/dev/null 2>&1; then
    Xvfb :0 -screen 0 1280x800x24 -ac >/tmp/xvfb.log 2>&1 &
    sleep 3
fi

# Start XFCE
if ! pgrep -u "$RDP_USERNAME" -f xfce4-session >/dev/null 2>&1; then
    su - "$RDP_USERNAME" -c \
      "DISPLAY=:0 dbus-launch --exit-with-session startxfce4" \
      >/tmp/xfce.log 2>&1 &
fi

# Start VNC
x11vnc -storepasswd "$VNC_PASSWORD" /root/.vnc-pass
chmod 600 /root/.vnc-pass

if ! pgrep -x x11vnc >/dev/null 2>&1; then
    x11vnc -display :0 \
      -rfbauth /root/.vnc-pass \
      -rfbport 5900 \
      -listen 127.0.0.1 \
      -forever -shared -noxdamage \
      >/tmp/x11vnc.log 2>&1 &
fi

# Start XRDP directly (no systemd/service command)
command -v xrdp >/dev/null || {
    log "ERROR: xrdp package is missing"
    exit 1
}

command -v xrdp-sesman >/dev/null || {
    log "ERROR: xrdp-sesman is missing"
    exit 1
}

log "Starting XRDP session manager..."
xrdp-sesman --nodaemon >/tmp/xrdp-sesman.log 2>&1 &
sleep 2

log "Starting XRDP..."
xrdp --nodaemon >/tmp/xrdp.log 2>&1 &
sleep 2

# Start Tailscale if an auth key is supplied
if [ -n "${TS_AUTHKEY:-}" ]; then
    log "Starting Tailscale userspace networking..."

    mkdir -p /var/lib/tailscale /var/run/tailscale

    tailscaled \
      --tun=userspace-networking \
      --state=/var/lib/tailscale/tailscaled.state \
      --socket=/var/run/tailscale/tailscaled.sock \
      >/tmp/tailscaled.log 2>&1 &

    for i in $(seq 1 20); do
        [ -S /var/run/tailscale/tailscaled.sock ] && break
        sleep 1
    done

    tailscale --socket=/var/run/tailscale/tailscaled.sock up \
      --authkey="$TS_AUTHKEY" \
      --hostname="${TS_HOSTNAME:-nrb-render-rdp}" \
      --accept-dns=true

    log "Tailscale login command completed."
else
    log "TS_AUTHKEY not configured; Tailscale skipped."
fi

# Start noVNC web access
if [ ! -d /usr/share/novnc ]; then
    log "ERROR: /usr/share/novnc not found"
    exit 1
fi

log "Starting noVNC on port $PORT"

exec websockify \
    --web=/usr/share/novnc \
    "0.0.0.0:$PORT" \
    127.0.0.1:5900
    
