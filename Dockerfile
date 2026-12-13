# --- Build libCoD2x.so ---
FROM --platform=linux/amd64 debian:bookworm-slim AS build

ARG APT="apt-get -y -qq --no-install-recommends -o APT::Keep-Downloaded-Packages=false -o Dpkg::Use-Pty=0 -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold"
RUN sed -i 's/Components: main/Components: main contrib non-free non-free-firmware/' /etc/apt/sources.list.d/debian.sources
RUN set -eux; \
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

WORKDIR /home/cod2
ENV HOME=/home/cod2

ARG APT="apt-get -y -qq --no-install-recommends -o APT::Keep-Downloaded-Packages=false -o Dpkg::Use-Pty=0 -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold"
RUN set -eux; \
    dpkg --add-architecture i386; \
    $APT update; \
    $APT install ca-certificates wget libc6-i386 libstdc++5:i386; \
    $APT full-upgrade; \
    $APT purge 'exim4*' 'bsd-mailx*'; \
    $APT autoremove --purge; \
    $APT autoclean; \
    $APT clean; \
    rm -rf /var/lib/apt/lists/*

RUN wget -nv "https://github.com/callofduty2x/CoD2x/raw/refs/heads/main/bin/linux/cod2_lnxded" -O "./cod2_lnxded" && \
    echo "05e774a3ee9fb487d4ec8a3d7d8d8e667f8ae459653e3c9e60a1c55604d5a3a7 cod2_lnxded" | sha256sum -c

COPY --from=build /tmp/CoD2x/bin/linux/libCoD2x.so ./libCoD2x.so
RUN chmod +x cod2_lnxded libCoD2x.so

# Server log (fs_homepath is ~/.callofduty2) goes to the container output
RUN mkdir -p .callofduty2/main \
 && ln -sf /dev/stdout .callofduty2/main/games_mp.log

 # Game files (original CoD2 .iwd files, server.cfg) and mods (loaded with fs_game mods/<name>) are mounted here
VOLUME [ "/home/cod2/main", "/home/cod2/mods" ]

# Game port (UDP)
EXPOSE 28960/udp

# LD_PRELOAD is set only for the server process, not for the whole container
ENTRYPOINT [ "env", "LD_PRELOAD=/home/cod2/libCoD2x.so", "./cod2_lnxded" ]

# Auto-update is disabled: the image is rebuilt to update CoD2x (the updater can't replace files in the image)
CMD [ "+set", "dedicated", "2", "+set", "net_port", "28960", "+set", "sv_update", "0", "+exec", "server.cfg" ]
