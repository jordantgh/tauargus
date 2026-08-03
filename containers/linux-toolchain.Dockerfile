# syntax=docker/dockerfile:1

ARG DEBIAN_SNAPSHOT=20260601T000000Z
ARG DEBIAN_DIGEST=sha256:7b140f374b289a7c2befc338f42ebe6441b7ea838a042bbd5acbfca6ec875818
ARG TAUARGUS_COMMIT=working-tree
FROM debian:bookworm-slim@${DEBIAN_DIGEST}

ARG DEBIAN_SNAPSHOT
ARG TAUARGUS_COMMIT
ENV DEBIAN_FRONTEND=noninteractive \
    TZ=UTC \
    TAUARGUS_DEBIAN_SNAPSHOT=${DEBIAN_SNAPSHOT}

RUN printf '%s\n' \
      "deb [check-valid-until=no] http://snapshot.debian.org/archive/debian/${DEBIAN_SNAPSHOT}/ bookworm main" \
      "deb [check-valid-until=no] http://snapshot.debian.org/archive/debian-security/${DEBIAN_SNAPSHOT}/ bookworm-security main" \
      > /etc/apt/sources.list \
    && rm -f /etc/apt/sources.list.d/debian.sources \
    && rm -rf /var/lib/apt/lists/* \
    && printf 'Acquire::Check-Valid-Until "false";\n' > /etc/apt/apt.conf.d/99snapshot \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
       ant binutils ca-certificates cmake g++ gcc git make ninja-build \
       openjdk-17-jdk-headless patchelf python3 swig wget \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
COPY . /src
RUN cmake --preset linux-release \
      -DTAUARGUS_TOOLCHAIN_IMAGE_DIGEST=sha256:7b140f374b289a7c2befc338f42ebe6441b7ea838a042bbd5acbfca6ec875818 \
      -DTAUARGUS_DEBIAN_SNAPSHOT=${DEBIAN_SNAPSHOT} \
      -DTAUARGUS_SOURCE_COMMIT=${TAUARGUS_COMMIT} \
    && cmake --build --preset linux-release --parallel \
    && ctest --preset linux-release --output-on-failure \
    && cmake --install .tauargus-build/cmake-release --prefix /opt/tauargus \
    && cpack --config .tauargus-build/cmake-release/CPackConfig.cmake
