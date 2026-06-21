#!/bin/bash
#
# ALLOS Build Script
# Builds the ALLOS live ISO image using Podman and livecd-creator.
#
# Usage: ./scripts/build.sh
#
# Prerequisites:
#   - Podman must be installed (run scripts/setup-host.sh first)
#   - Sufficient disk space (~10GB recommended)
#

set -euo pipefail

# ─────────────────────────────────────────────
# Configuration
# ─────────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
IMAGE_NAME="allos-builder"
ISO_NAME="ALLOS-1.0-x86_64"
OUTPUT_DIR="$PROJECT_DIR/iso-output"
KICKSTART_FILE="/build/kickstart/allos.ks"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# ─────────────────────────────────────────────
# Helper Functions
# ─────────────────────────────────────────────
log_info()    { echo -e "${BLUE}[INFO]${NC} $*"; }
log_success() { echo -e "${GREEN}[OK]${NC} $*"; }
log_warn()    { echo -e "${YELLOW}[WARN]${NC} $*"; }
log_error()   { echo -e "${RED}[ERROR]${NC} $*"; }
log_step()    { echo -e "${CYAN}[STEP]${NC} $*"; }

# ─────────────────────────────────────────────
# Step 1: Check if Podman is Installed
# ─────────────────────────────────────────────
log_step "Checking for Podman..."

if ! command -v podman &> /dev/null; then
    log_error "Podman is not installed!"
    echo ""
    echo "  Install Podman first by running:"
    echo "    ./scripts/setup-host.sh"
    echo ""
    exit 1
fi

PODMAN_VERSION=$(podman --version 2>/dev/null | awk '{print $3}')
log_success "Podman found: v${PODMAN_VERSION}"

# ─────────────────────────────────────────────
# Step 2: Build the Container Image
# ─────────────────────────────────────────────
log_step "Building container image '${IMAGE_NAME}'..."

# Ensure we're in the project directory for build context
cd "$PROJECT_DIR"

# Create branding directory if it doesn't exist (needed for COPY in Containerfile)
mkdir -p "$PROJECT_DIR/branding"

podman build \
    --tag "${IMAGE_NAME}" \
    --file Containerfile \
    .

if [ $? -eq 0 ]; then
    log_success "Container image '${IMAGE_NAME}' built successfully."
else
    log_error "Failed to build container image."
    exit 1
fi

# ─────────────────────────────────────────────
# Step 3: Create Output Directory
# ─────────────────────────────────────────────
log_step "Preparing output directory..."

mkdir -p "$OUTPUT_DIR"
log_success "Output directory: $OUTPUT_DIR"

# ─────────────────────────────────────────────
# Step 4: Run the Builder Container
# ─────────────────────────────────────────────
log_step "Starting ISO build inside container..."
log_info "This may take a while depending on your internet speed and hardware."
echo ""

# Ensure the loop kernel module is loaded on the host
log_info "Loading loop kernel module..."
sudo modprobe loop 2>/dev/null || log_warn "Could not load loop module (may already be loaded)"

# Create a cache directory on the host for faster rebuilds
mkdir -p "$PROJECT_DIR/.cache/live"

# livecd-creator requires real root access for loop device mounting.
# Rootless Podman cannot allocate loop devices even with --privileged.
# We must use sudo podman for the build step.
log_info "Importing container image into root's Podman store..."
podman save "${IMAGE_NAME}" | sudo podman load 2>/dev/null || true

log_info "Running ISO build as root (required for loop device access)..."
sudo podman run \
    --rm \
    --privileged \
    --security-opt label=disable \
    --volume "$OUTPUT_DIR":/output \
    --volume "$PROJECT_DIR/.cache/live":/var/cache/live \
    "${IMAGE_NAME}" \
    /bin/bash -c "
        set -euo pipefail

        echo '=========================================='
        echo ' ALLOS ISO Build Starting'
        echo '=========================================='
        echo ''

        # Validate the kickstart file
        echo '[BUILD] Validating kickstart file...'
        ksvalidator ${KICKSTART_FILE} || echo '[WARN] Kickstart validation had warnings (continuing...)'

        # Create cache directory
        mkdir -p /var/cache/live

        # Run livecd-creator
        echo '[BUILD] Running livecd-creator...'
        livecd-creator \
            --verbose \
            --config=${KICKSTART_FILE} \
            --fslabel=${ISO_NAME} \
            --cache=/var/cache/live

        # Move the ISO to the output directory
        echo '[BUILD] Moving ISO to output directory...'
        mv ${ISO_NAME}.iso /output/${ISO_NAME}.iso

        # Generate checksum
        echo '[BUILD] Generating SHA256 checksum...'
        sha256sum /output/${ISO_NAME}.iso > /output/${ISO_NAME}.iso.sha256

        echo ''
        echo '=========================================='
        echo ' ALLOS ISO Build Complete!'
        echo '=========================================='
        echo ''
        echo \" ISO: /output/${ISO_NAME}.iso\"
        echo \" SHA256: /output/${ISO_NAME}.iso.sha256\"
        echo ''
    "

BUILD_EXIT=$?

# ─────────────────────────────────────────────
# Final Summary
# ─────────────────────────────────────────────
echo ""
if [ $BUILD_EXIT -eq 0 ]; then
    log_success "Build completed successfully!"
    echo ""
    log_info "Output files:"
    ls -lh "$OUTPUT_DIR"/${ISO_NAME}.* 2>/dev/null || log_warn "ISO files not found in output directory."
    echo ""
    log_info "To write the ISO to a USB drive:"
    echo "  sudo dd if=$OUTPUT_DIR/${ISO_NAME}.iso of=/dev/sdX bs=4M status=progress oflag=sync"
    echo ""
    log_info "To test in a VM:"
    echo "  qemu-system-x86_64 -m 4096 -cdrom $OUTPUT_DIR/${ISO_NAME}.iso -boot d -enable-kvm"
else
    log_error "Build failed with exit code: $BUILD_EXIT"
    log_info "Check the logs above for details."
    exit $BUILD_EXIT
fi
