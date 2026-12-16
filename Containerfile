ARG FEDORA_VERSION=45

FROM ghcr.io/ublue-os/akmods-nvidia-open:main-${FEDORA_VERSION} AS akmods-nvidia
FROM ghcr.io/ublue-os/brew:latest AS brew

# Allow build scripts to be referenced without being copied into the final image
FROM scratch AS ctx
COPY --from=brew /system_files /system_files
COPY system_files /system_files
COPY build_files /

FROM quay.io/fedora-remix-atomic-desktops-preview/kde:${FEDORA_VERSION}

ARG FEDORA_VERSION
ENV FEDORA_VERSION=${FEDORA_VERSION}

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
