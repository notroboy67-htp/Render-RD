# NRB RDP — Render experiment

This is an experimental XFCE browser desktop for a Render Docker Web Service.

## Upload to GitHub
Upload `Dockerfile`, `render.yaml`, `start.sh`, and `README.md` to the repository root.

## Deploy
1. In Render choose **New + → Blueprint**.
2. Connect your GitHub repository.
3. Set `VNC_PASSWORD` to a strong password of at least 8 characters.
4. Deploy and open the generated Render URL.
5. The noVNC page should appear. Enter your VNC password to open XFCE.

## Important limitations
- Browser access uses Render URL → noVNC → XFCE.
- XRDP is started inside the container as an experiment, but Render Web Services generally expose an HTTP-facing service port, not arbitrary public TCP ports. Native RDP to `HOST:3389` is therefore not guaranteed and should not be assumed to work.
- This is not a full VM: no KVM, nested virtualization, guaranteed systemd, or unrestricted VPS capabilities.
- Free services may sleep, and container filesystem changes are ephemeral unless persistent storage is configured.
- This is a single-user demo, not a production multi-user hosting panel.

## Security
Keep `VNC_PASSWORD` in Render Environment only. Never commit it to GitHub. Use a unique password.
