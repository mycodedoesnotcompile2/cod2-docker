# --- Build libCoD2x.so ---
FROM --platform=linux/amd64 debian:bookworm-slim AS build

ARG APT="apt-get -y -qq --no-install-recommends -o APT::Keep-Downloaded-Packages=false -o Dpkg::Use-Pty=0 -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold"
RUN sed -i 's/Components: main/Components: main contrib non-free non-free-firmware/' /etc/apt/sources.list.d/debian.sources
RUN set -eux; \
    export DEBIAN_FRONTEND=noninteractive; \
    dpkg --add-architecture i386; \
    $APT update; \
    $APT install ca-certificates gpgv wget git make cmake ninja-build g++-multilib libssl-dev:i386; \
    $APT full-upgrade; \
    $APT purge 'exim4*' 'bsd-mailx*'; \
    $APT autoremove --purge; \
    $APT autoclean; \
    $APT clean; \
    rm -rf /var/lib/apt/lists/*

WORKDIR /tmp/
RUN git clone --depth=1 "https://github.com/callofduty2x/CoD2x.git" "CoD2x"

WORKDIR /tmp/CoD2x
RUN mkdir -p bin/linux && make build_linux DEBUG=0

# --- Server image --- #
FROM --platform=linux/amd64 debian:bookworm-slim AS server

ARG DOCKER_IMAGE_VERSION=1.0
ARG PROJECT_NAME="cod2x-docker"
ARG PROJECT_URL="https://github.com/mycodedoesnotcompile2/cod2x-docker"

LABEL \
    org.opencontainers.image.title="${PROJECT_NAME}" \
    org.opencontainers.image.description="${PROJECT_NAME} docker image" \
    org.opencontainers.image.version="${DOCKER_IMAGE_VERSION:-unknown}" \
    org.opencontainers.image.documentation="${PROJECT_URL}" \
    org.opencontainers.image.source="${PROJECT_URL}" \
    org.opencontainers.image.url="${PROJECT_URL}"

# Create non-root user for running the server
ENV SERVER_USER="cod2srvuser"
WORKDIR /home/${SERVER_USER}
ENV HOME=/home/${SERVER_USER}

RUN groupadd --gid 1000 ${SERVER_USER} && \
    useradd --uid 1000 --gid ${SERVER_USER} --create-home --shell /bin/sh ${SERVER_USER}

ARG APT="apt-get -y -qq --no-install-recommends -o APT::Keep-Downloaded-Packages=false -o Dpkg::Use-Pty=0 -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold"
RUN set -eux; \
    export DEBIAN_FRONTEND=noninteractive; \
    dpkg --add-architecture i386; \
    $APT update; \
    $APT install ca-certificates procps wget libc6-i386 libstdc++5:i386; \
    $APT full-upgrade; \
    $APT purge 'exim4*' 'bsd-mailx*'; \
    $APT autoremove --purge; \
    $APT autoclean; \
    $APT clean; \
    rm -rf /var/lib/apt/lists/*

RUN wget -nv "https://github.com/callofduty2x/CoD2x/raw/refs/heads/main/bin/linux/cod2_lnxded" -O "./cod2_lnxded" && \
    echo "6a3e0482e5c0ddb06e424c3c33dc9bdb719189a0b323447e5efcf758cc550ad69bf2e82f5fc9a4c24ed689bdbf1bbd382088474e5d363c2669b82ea0744ed1b8 cod2_lnxded" | sha512sum -c

COPY --from=build /tmp/CoD2x/bin/linux/libCoD2x.so ./libCoD2x.so
RUN chown ${SERVER_USER}:${SERVER_USER} cod2_lnxded libCoD2x.so && chmod +x cod2_lnxded libCoD2x.so

# Server log (fs_homepath is ~/.callofduty2) goes to the container output
RUN mkdir -p /home/${SERVER_USER}/.callofduty2/main && \
 ln -sf /dev/stdout /home/${SERVER_USER}/.callofduty2/main/games_mp.log && \
 chown -R ${SERVER_USER}:${SERVER_USER} /home/${SERVER_USER}/.callofduty2

 # Game files (original CoD2 .iwd files, server.cfg) and mods (loaded with fs_game mods/<name>) are mounted here
VOLUME [ "/home/${SERVER_USER}/main", "/home/${SERVER_USER}/mods" ]

# Game port (UDP)
EXPOSE 28960/udp

# Health checks :
# - check server process is running and responsive
# - check games log are written to file (Uses -e to check symlink/file exists)
HEALTHCHECK --interval=5s --timeout=1s --start-period=5s --retries=3 \
  CMD [ "/bin/sh", "-c", "pgrep cod2_lnxded > /dev/null && test -e /home/${SERVER_USER}/.callofduty2/main/games_mp.log || exit 1" ]

# Switch to non-root user
USER ${SERVER_USER}

# LD_PRELOAD is set only for the server process, not for the whole container
ENTRYPOINT [ "env", "LD_PRELOAD=/home/cod2srvuser/libCoD2x.so", "./cod2_lnxded" ]

# Auto-update is disabled: the image is rebuilt to update CoD2x (the updater can't replace files in the image)
CMD [ "+set", "dedicated", "2", "+set", "net_port", "28960", "+set", "sv_update", "0", "+exec", "server.cfg" ]
