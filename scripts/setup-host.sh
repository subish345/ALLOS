#!/bin/bash
#
# ALLOS Host Setup Script
# Installs Podman and verifies the environment is ready
# for building the ALLOS ISO.
#
# Usage: ./scripts/setup-host.sh
#
# Supports:
#   - Fedora / RHEL / CentOS (dnf)
#   - Ubuntu / Debian (apt)
#

set -euo pipefail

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
# Detect Package Manager and Install Podman
# ─────────────────────────────────────────────
install_podman() {
    log_step "Detecting package manager..."

    if command -v podman &> /dev/null; then
        local current_version
        current_version=$(podman --version 2>/dev/null | awk '{print $3}')
        log_success "Podman is already installed (v${current_version})"
        return 0
    fi

    if command -v dnf &> /dev/null; then
        log_info "Detected DNF package manager (Fedora/RHEL/CentOS)"
        log_step "Installing Podman via dnf..."
        sudo dnf install -y podman
    elif command -v apt &> /dev/null; then
        log_info "Detected APT package manager (Ubuntu/Debian)"
        log_step "Updating package lists..."
        sudo apt update
        log_step "Installing Podman via apt..."
        sudo apt install -y podman
    else
        log_error "Unsupported package manager!"
        echo ""
        echo "  This script supports dnf (Fedora/RHEL) and apt (Ubuntu/Debian)."
        echo "  Please install Podman manually for your distribution:"
        echo "    https://podman.io/docs/installation"
        echo ""
        exit 1
    fi
}

# ─────────────────────────────────────────────
# Verify Podman Installation
# ─────────────────────────────────────────────
verify_podman() {
    log_step "Verifying Podman installation..."

    if ! command -v podman &> /dev/null; then
        log_error "Podman installation failed — command not found."
        exit 1
    fi

    local version
    version=$(podman --version 2>/dev/null | awk '{print $3}')
    log_success "Podman v${version} is installed and available."

    # Verify podman can run a basic container
    log_step "Running a quick Podman smoke test..."
    if podman run --rm hello-world &> /dev/null || podman run --rm docker.io/library/hello-world &> /dev/null; then
        log_success "Podman is working correctly."
    else
        log_warn "Podman smoke test failed. This might be due to network or registry issues."
        log_info "Podman is installed but you may need to configure registries."
        log_info "Try: podman run --rm docker.io/library/hello-world"
    fi
}

# ─────────────────────────────────────────────
# Print Next Steps
# ─────────────────────────────────────────────
print_next_steps() {
    echo ""
    echo -e "${GREEN}============================================${NC}"
    echo -e "${GREEN} ALLOS Host Setup Complete!${NC}"
    echo -e "${GREEN}============================================${NC}"
    echo ""
    echo -e " ${CYAN}Next steps to build the ALLOS ISO:${NC}"
    echo ""
    echo "  1. Navigate to the ALLOS project directory:"
    echo "     cd /home/subish/Documents/ALLOS"
    echo ""
    echo "  2. Run the build script:"
    echo "     ./scripts/build.sh"
    echo ""
    echo "  3. Once complete, find your ISO in:"
    echo "     ./iso-output/ALLOS-1.0-x86_64.iso"
    echo ""
    echo -e " ${CYAN}Other useful commands:${NC}"
    echo ""
    echo "  • Validate kickstart:  ksvalidator kickstart/allos.ks"
    echo "  • Check ISO integrity: sha256sum -c iso-output/ALLOS-1.0-x86_64.iso.sha256"
    echo "  • Write to USB:        sudo dd if=iso-output/ALLOS-1.0-x86_64.iso of=/dev/sdX bs=4M status=progress oflag=sync"
    echo ""
}

# ─────────────────────────────────────────────
# Main
# ─────────────────────────────────────────────
main() {
    echo ""
    echo -e "${BLUE}============================================${NC}"
    echo -e "${BLUE} ALLOS Host Setup${NC}"
    echo -e "${BLUE}============================================${NC}"
    echo ""

    install_podman
    verify_podman
    print_next_steps
}

main "$@"
