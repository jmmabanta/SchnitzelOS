ARG FEDORA_VERSION=45

FROM ghcr.io/ublue-os/akmods-nvidia-open:ogc-${FEDORA_VERSION} AS akmods-nvidia
FROM ghcr.io/ublue-os/brew:latest AS brew

# Build umbriel-vram-booster
FROM fedora:${FEDORA_VERSION} as uvb
RUN dnf5 install -y \
  cargo \
  gcc \
  git \
  rust
RUN git clone --depth=1 https://github.com/sachesi/umbriel-vram-booster /src
WORKDIR /src/daemon
RUN cargo fetch --locked --target "$(rustc --print host-tuple)"
RUN cargo build --release --frozen

# Allow build scripts to be referenced without being copied into the final image
FROM scratch AS ctx
COPY --from=brew /system_files /system_files
COPY system_files /system_files
COPY build_files /

FROM quay.io/fedora-ostree-desktops/kinoite:${FEDORA_VERSION}

ARG FEDORA_VERSION
ENV FEDORA_VERSION=${FEDORA_VERSION}

COPY --from=uvb \
  /src/daemon/target/release/umbriel-vram-booster \
  /usr/libexec/umbriel-vram-booster
COPY --from=uvb \
  /src/daemon/target/release/umbriel-vram-boosterctl \
  /usr/bin/umbriel-vram-boosterctl
COPY --from=uvb \
  /src/data/umbriel-vram-booster.service \
  /usr/lib/systemd/user/umbriel-vram-booster.service

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
  --mount=type=cache,dst=/var/cache \
  --mount=type=cache,dst=/var/log \
  --mount=type=tmpfs,dst=/tmp \
  --mount=type=bind,from=akmods-nvidia,src=/kernel-rpms,dst=/tmp/kernel-rpms \
  --mount=type=bind,from=akmods-nvidia,src=/rpms,dst=/tmp/rpms/nvidia \
  /ctx/00-versionlock.sh && \
  /ctx/10-kernel.sh && \
  /ctx/20-packages.sh && \
  /ctx/30-nvidia.sh && \
  /ctx/40-services.sh && \
  /ctx/50-image-info.sh && \
  /ctx/60-build-initramfs.sh

RUN --network=none \
  --mount=type=bind,from=ctx,source=/,target=/ctx \
  --mount=type=cache,dst=/var/cache \
  --mount=type=cache,dst=/var/log \
  --mount=type=tmpfs,dst=/tmp \
  /ctx/70-cleanup.sh && \
  /ctx/80-chunkah.sh

### LINTING
## Verify final image and contents are correct.
RUN bootc container lint
