# syntax=docker/dockerfile:1

FROM ubuntu:resolute

# set version label
ARG BUILD_DATE
ARG VERSION
ARG CODE_RELEASE
LABEL build_version="Linuxserver.io version:- ${VERSION} Build-date:- ${BUILD_DATE}"
LABEL maintainer="aptalca"

# environment settings
ARG DEBIAN_FRONTEND="noninteractive"
ENV HOME="/config" \
    PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

# 1. Base OS Packages (Rarely change)
RUN \
  echo "**** install core dependencies ****" && \
  apt-get update && \
  apt-get install -y \
    bash \
    ca-certificates \
    curl \
    gnupg \
    software-properties-common \
    wget \
    xz-utils

# 2. User and Shim Setup
RUN \
  echo "**** create abc user ****" && \
  useradd -u 911 -U -d /config -s /bin/false abc && \
  usermod -G users abc && \
  echo "**** add lsiown shim ****" && \
  echo '#!/bin/sh\nchown "$@"' > /usr/local/bin/lsiown && \
  chmod +x /usr/local/bin/lsiown

# 3. Third-party Repos (GitHub CLI)
RUN \
  echo "**** add github cli repo ****" && \
  mkdir -p -m 755 /etc/apt/keyrings && \
  curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | tee /etc/apt/keyrings/githubcli-archive-keyring.gpg > /dev/null && \
  chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg && \
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | tee /etc/apt/sources.list.d/github-cli.list > /dev/null

# 4. Large Development Toolset (Install once and cache)
RUN \
  echo "**** install development tools ****" && \
  apt-get update && \
  apt-get install -y \
    build-essential \
    bzip2 \
    cargo \
    coreutils \
    debianutils \
    default-jdk \
    gdb \
    gh \
    git \
    gzip \
    jq \
    less \
    libatomic1 \
    nano \
    net-tools \
    netcat-openbsd \
    nodejs \
    npm \
    openssh-client \
    rustc \
    sqlite3 \
    sudo \
    texlive \
    zlib1g \
    zlib1g-dev \
    bash-completion

# 5. Fast-changing components (uv, s6-overlay, code-server)
ARG OVERLAY_VERSION="v3.2.0.2"
ARG OVERLAY_ARCH="x86_64"
RUN \
  echo "**** install uv ****" && \
  curl -LsSf https://astral.sh/uv/install.sh | UV_INSTALL_DIR=/usr/local/bin sh && \
  echo "**** install s6-overlay ****" && \
  curl -o /tmp/s6-overlay-noarch.tar.xz -L "https://github.com/just-containers/s6-overlay/releases/download/${OVERLAY_VERSION}/s6-overlay-noarch.tar.xz" && \
  curl -o /tmp/s6-overlay-${OVERLAY_ARCH}.tar.xz -L "https://github.com/just-containers/s6-overlay/releases/download/${OVERLAY_VERSION}/s6-overlay-${OVERLAY_ARCH}.tar.xz" && \
  tar -C / -Jxpf /tmp/s6-overlay-noarch.tar.xz && \
  tar -C / -Jxpf /tmp/s6-overlay-${OVERLAY_ARCH}.tar.xz && \
  rm /tmp/s6-overlay-noarch.tar.xz /tmp/s6-overlay-${OVERLAY_ARCH}.tar.xz && \
  echo "**** install code-server ****" && \
  if [ -z ${CODE_RELEASE+x} ]; then \
    CODE_RELEASE=$(curl -sX GET https://api.github.com/repos/coder/code-server/releases/latest \
      | awk '/tag_name/{print $4;exit}' FS='[""]' | sed 's|^v||'); \
  fi && \
  mkdir -p /app/code-server && \
  curl -o \
    /tmp/code-server.tar.gz -L \
    "https://github.com/coder/code-server/releases/download/v${CODE_RELEASE}/code-server-${CODE_RELEASE}-linux-amd64.tar.gz" && \
  tar xf /tmp/code-server.tar.gz -C \
    /app/code-server --strip-components=1 && \
  printf "Linuxserver.io version: ${VERSION}\nBuild-date: ${BUILD_DATE}" > /build_version && \
  echo "**** clean up ****" && \
  apt-get clean && \
  rm -rf \
    /config/* \
    /tmp/* \
    /var/lib/apt/lists/* \
    /var/tmp/*

# add local files
COPY /root /

# ports and volumes
EXPOSE 8443

ENTRYPOINT ["/init"]