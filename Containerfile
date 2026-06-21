#
# ALLOS Builder Containerfile
# Builds a Fedora-based container with all tools needed
# to create the ALLOS live ISO image.
#
# Usage:
#   podman build -t allos-builder .
#   podman run --privileged -v ./iso-output:/output allos-builder
#

FROM fedora:latest

LABEL maintainer="ALLOS Team"
LABEL description="ALLOS ISO Builder Environment"
LABEL version="1.0"

# Install all required build dependencies
RUN dnf install -y --skip-unavailable \
    livecd-tools \
    pykickstart \
    lorax \
    anaconda \
    squashfs-tools \
    git \
    wget \
    make \
    rpm-build \
    createrepo_c \
    genisoimage \
    syslinux \
    isomd5sum \
    xorriso \
    && dnf clean all \
    && rm -rf /var/cache/dnf

# Copy kickstart configuration
COPY kickstart/ /build/kickstart/

# Copy branding assets
COPY branding/ /build/branding/

# Set the working directory
WORKDIR /build

# Default command — print usage instructions
CMD echo "=================================================="; \
    echo " ALLOS Builder Container"; \
    echo "=================================================="; \
    echo ""; \
    echo " This container includes all tools required to"; \
    echo " build the ALLOS live ISO image."; \
    echo ""; \
    echo " To build the ISO, run:"; \
    echo ""; \
    echo "   livecd-creator \\"; \
    echo "     --verbose \\"; \
    echo "     --config=/build/kickstart/allos.ks \\"; \
    echo "     --fslabel=ALLOS-1.0-x86_64 \\"; \
    echo "     --cache=/var/cache/live"; \
    echo ""; \
    echo " Or use the build script:"; \
    echo "   ./scripts/build.sh"; \
    echo "=================================================="
