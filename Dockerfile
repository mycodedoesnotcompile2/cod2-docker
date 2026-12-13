FROM --platform=linux/amd64 debian:bookworm-20251020-slim AS build-base

ARG APT="apt-get -y -q --no-install-recommends -o APT::Keep-Downloaded-Packages=false -o Dpkg::Use-Pty=0 -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold"

# enable non-free and contrib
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
RUN git clone --depth=1 "https://github.com/callofduty2x/CoD2x.git"

WORKDIR /tmp/CoD2x
RUN mkdir -p bin/linux && make build_linux DEBUG=0
