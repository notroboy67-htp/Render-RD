FROM debian:bookworm-slim
ENV DEBIAN_FRONTEND=noninteractive DISPLAY=:0
RUN apt-get update && apt-get install -y --no-install-recommends \
    xfce4 xfce4-terminal dbus-x11 xvfb x11vnc xrdp xorgxrdp \
    novnc websockify ca-certificates procps \
    && apt-get clean && rm -rf /var/lib/apt/lists/*
COPY start.sh /usr/local/bin/nrb-start
RUN chmod +x /usr/local/bin/nrb-start
EXPOSE 10000
CMD ["/usr/local/bin/nrb-start"]
