FROM debian:12-slim

ENV DEBIAN_FRONTEND=noninteractive
ENV LANG=en_US.UTF-8
ENV LC_ALL=en_US.UTF-8

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl gnupg2 dirmngr \
    xfce4 xfce4-terminal dbus-x11 \
    xrdp xorgxrdp \
    xvfb x11vnc novnc websockify \
    sudo procps iproute2 net-tools \
    && install -d -m 0755 /usr/share/keyrings \
    && curl -fsSL https://pkgs.tailscale.com/stable/debian/bookworm.noarmor.gpg \
       -o /usr/share/keyrings/tailscale-archive-keyring.gpg \
    && curl -fsSL https://pkgs.tailscale.com/stable/debian/bookworm.tailscale-keyring.list \
       -o /etc/apt/sources.list.d/tailscale.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends tailscale \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

RUN useradd -m -s /bin/bash nrb \
    && echo "nrb ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/nrb \
    && chmod 0440 /etc/sudoers.d/nrb \
    && mkdir -p /var/run/dbus /var/run/xrdp /var/run/tailscale

COPY start.sh /usr/local/bin/start.sh
RUN chmod +x /usr/local/bin/start.sh

EXPOSE 10000 3389
CMD ["/usr/local/bin/start.sh"]
