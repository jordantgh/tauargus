# syntax=docker/dockerfile:1

ARG DEBIAN_VERSION=bookworm-slim

FROM debian:${DEBIAN_VERSION} AS components
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates git \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /src/tauargus
COPY . .
RUN TAUARGUS_COMPONENTS_DIR=/src sh superbuild/fetch-components.sh

FROM debian:${DEBIAN_VERSION} AS toolchain
ARG MAKEJOBS=2
ARG TAUARGUS_VERSION=unreleased
ENV DEBIAN_FRONTEND=noninteractive \
    TAUARGUS_ROOT=/src/tauargus \
    TAUARGUS_BUILD_ROOT=/build/tauargus \
    TAUARGUS_COMPONENTS_DIR=/src \
    TAUARGUS_STAGE_DIR=/opt/tauargus \
    TAUARGUS_VERSION=${TAUARGUS_VERSION}
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ant \
        build-essential \
        ca-certificates \
        git \
        openjdk-17-jdk-headless \
        perl \
        python3 \
        swig \
        wget \
    && rm -rf /var/lib/apt/lists/*

FROM toolchain AS prepared
COPY --from=components /src /src

FROM prepared AS build
ARG MAKEJOBS=2
RUN MAKEJOBS=${MAKEJOBS} sh /src/tauargus/superbuild/linux/build-native.sh
RUN sh /src/tauargus/superbuild/verify-component-sources.sh
RUN sh /src/tauargus/superbuild/build-java.sh
RUN sh /src/tauargus/superbuild/verify-component-sources.sh
RUN TAUARGUS_INCLUDE_JRE=1 sh /src/tauargus/superbuild/stage-runtime.sh

FROM build AS test
# The public checkTauArgus fixtures exercise both frequency and magnitude batch
# processing, including native suppression and rounding library loading.
RUN sh /src/tauargus/superbuild/run-smoke-tests.sh

FROM scratch AS artifact
COPY --from=test /opt/tauargus/ /
