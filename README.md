# NRB RDP – Tailscale Edition

Debian 12 + XFCE + XRDP + x11vnc/noVNC, packaged for a Render Docker Web Service.

## What this provides

- Browser desktop through Render HTTPS using noVNC.
- Native XRDP on local TCP port 3389.
- Tailscale userspace networking (does not require `/dev/net/tun`).
- Tailscale Serve TCP forwarding: tailnet TCP port 3389 -> local XRDP `127.0.0.1:3389`.

## Important networking notes

Render's public Web Service URL is HTTP(S), not a public raw RDP endpoint. This project uses Tailscale Serve to make the XRDP listener available to authorized devices in your tailnet.

The Tailscale IPv4 address (usually `100.x.y.z`) is the address of this Render node. On your Android device, install Tailscale and sign in to the same tailnet, then use:

`100.x.y.z:3389`

in an RDP client.

Tailscale userspace networking is used because container platforms may not provide `/dev/net/tun`. See:
- https://tailscale.com/docs/concepts/userspace-networking
- https://tailscale.com/docs/reference/tailscale-cli/serve

## GitHub upload and Render deployment

1. Create a new GitHub repository named `NRB-RDP-Tailscale`.
2. Upload all files from this ZIP to the repository root (not inside an extra nested folder).
3. In Render, choose **New + → Blueprint** and connect the repository.
4. Render reads `render.yaml`. Choose a paid plan if the Free plan is unavailable for the required networking/workload.
5. Add these secret environment variables in Render:
   - `VNC_PASSWORD`: at least 8 characters.
   - `RDP_PASSWORD`: at least 8 characters. If omitted at runtime, it defaults to `VNC_PASSWORD`.
   - `TS_AUTHKEY`: create an ephemeral auth key at https://login.tailscale.com/admin/settings/keys
6. Save and deploy.
7. Install Tailscale on Android and sign in to the same tailnet.
8. Read the `Tailscale IPv4 address` from the Render deploy logs.
9. In your Android RDP app, connect to `100.x.y.z:3389`, using username `nrb` and the password configured as `RDP_PASSWORD` (or `VNC_PASSWORD` if RDP_PASSWORD is not set).

## Browser desktop

Open the Render service's HTTPS URL. noVNC is served on the root path. Enter `VNC_PASSWORD` when prompted.

## Environment variables

| Variable | Required | Description |
|---|---:|---|
| `VNC_PASSWORD` | Yes | noVNC/VNC password, minimum 8 characters |
| `RDP_PASSWORD` | No | XRDP password; defaults to `VNC_PASSWORD` |
| `RDP_USERNAME` | No | Linux login; defaults to `nrb` |
| `TS_AUTHKEY` | For private RDP | Tailscale ephemeral auth key |
| `TS_HOSTNAME` | No | Tailscale device name; defaults to `nrb-rdp` |
| `PORT` | No | Render web port; defaults to `10000` |

## Troubleshooting

- `Set VNC_PASSWORD`: add `VNC_PASSWORD` in Render → Environment.
- No Tailscale IP in logs: check `TS_AUTHKEY`, key expiry, and Tailscale admin console.
- Tailscale device appears but RDP fails: verify the client is signed into the same tailnet, TCP 3389 is permitted by tailnet ACL/grants, and XRDP is running.
- Browser desktop loads slowly: XFCE is resource-intensive; allow startup time and use a paid Render instance with adequate memory/CPU.
- Render restarts: ephemeral Tailscale identity may be recreated after a new container, so an ephemeral auth key is appropriate.

## Security

- Never commit `TS_AUTHKEY`, `VNC_PASSWORD`, or `RDP_PASSWORD` to GitHub.
- Use Render Environment for secrets.
- Keep Tailscale access limited to trusted devices/users.
- This is a remote desktop container, not a full virtual machine. It does not provide a separate kernel or hardware virtualization.
