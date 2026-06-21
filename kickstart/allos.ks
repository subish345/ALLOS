#
# ALLOS 1.0 - Custom Fedora-based Linux Distribution
# Kickstart Configuration File
# https://github.com/allos-linux
#

# ─────────────────────────────────────────────
# System Configuration
# ─────────────────────────────────────────────
lang en_US.UTF-8
keyboard us
timezone UTC
selinux --enforcing
firewall --enabled --service=mdns
rootpw --lock

# ─────────────────────────────────────────────
# Bootloader Configuration
# ─────────────────────────────────────────────
bootloader --timeout=5

# ─────────────────────────────────────────────
# Live Image Partition Layout
# ─────────────────────────────────────────────
part / --size=8192 --fstype=ext4

# ─────────────────────────────────────────────
# Repositories
# ─────────────────────────────────────────────
repo --name=fedora --mirrorlist=https://mirrors.fedoraproject.org/mirrorlist?repo=fedora-$releasever&arch=$basearch
repo --name=updates --mirrorlist=https://mirrors.fedoraproject.org/mirrorlist?repo=updates-released-f$releasever&arch=$basearch

# ─────────────────────────────────────────────
# Packages
# ─────────────────────────────────────────────
%packages

# --- KDE Plasma Desktop Environment ---
@kde-desktop-environment
@kde-apps
@kde-media
sddm
plasma-workspace
plasma-desktop
plasma-nm
plasma-pa
kde-gtk-config
kvantum

# --- Core System ---
@core
@standard
@hardware-support
NetworkManager
bluez
cups

# --- Performance & System Optimization ---
zram-generator
irqbalance
earlyoom
thermald

# --- Windows Application Support ---
wine
winetricks

# --- Flatpak & AppImage Support ---
flatpak
fuse
fuse-libs

# --- Applications ---
firefox
kate
dolphin
konsole
ark
gwenview
okular
spectacle
kcalc
filelight

# --- Development & CLI Tools ---
git
curl
wget
htop
fastfetch

# --- Multimedia Codecs ---
gstreamer1-plugins-base
gstreamer1-plugins-good
gstreamer1-plugins-ugly
gstreamer1-plugins-bad-free
ffmpeg-free

# --- Excluded Packages ---
-abrt*
-sendmail
-kwrite

%end

# ─────────────────────────────────────────────
# Post-Install Script
# ─────────────────────────────────────────────
%post --log=/root/allos-post-install.log

echo "============================================"
echo " ALLOS Post-Install Configuration Starting"
echo "============================================"

# ─────────────────────────────────────────────
# 1. Add Flathub Repository
# ─────────────────────────────────────────────
echo "[ALLOS] Adding Flathub repository..."
flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo

# ─────────────────────────────────────────────
# 2. Install Bottles via Flatpak
# ─────────────────────────────────────────────
echo "[ALLOS] Installing Bottles..."
flatpak install -y --noninteractive flathub com.usebottles.bottles

# ─────────────────────────────────────────────
# 3. Configure ZRAM with zstd Compression
# ─────────────────────────────────────────────
echo "[ALLOS] Configuring ZRAM..."
mkdir -p /etc/systemd
cat > /etc/systemd/zram-generator.conf << 'ZRAMEOF'
[zram0]
compression-algorithm = zstd
zram-size = ram / 2
swap-priority = 100
fs-type = swap
ZRAMEOF

# ─────────────────────────────────────────────
# 4. Sysctl Performance Optimizations
# ─────────────────────────────────────────────
echo "[ALLOS] Applying sysctl optimizations..."
cat > /etc/sysctl.d/99-allos-performance.conf << 'SYSCTLEOF'
# ALLOS Performance Tuning
# Reduce swappiness - prefer keeping data in RAM
vm.swappiness = 10

# Reduce vfs_cache_pressure - keep directory/inode caches longer
vm.vfs_cache_pressure = 50

# Dirty page writeback tuning for better I/O performance
vm.dirty_ratio = 10
vm.dirty_background_ratio = 5

# Network optimization - use fq qdisc for better pacing
net.core.default_qdisc = fq

# TCP BBR congestion control for improved throughput
net.ipv4.tcp_congestion_control = bbr
SYSCTLEOF

# ─────────────────────────────────────────────
# 5. Disable Bluetooth and CUPS by Default
# ─────────────────────────────────────────────
echo "[ALLOS] Disabling bluetooth and cups services..."
systemctl disable bluetooth.service
systemctl disable cups.service

# ─────────────────────────────────────────────
# 6. Enable Essential Services
# ─────────────────────────────────────────────
echo "[ALLOS] Enabling essential services..."
systemctl enable sddm.service
systemctl enable NetworkManager.service
systemctl enable earlyoom.service
systemctl enable irqbalance.service
systemctl enable fstrim.timer

# ─────────────────────────────────────────────
# 7. Write /etc/os-release for ALLOS 1.0
# ─────────────────────────────────────────────
echo "[ALLOS] Writing os-release..."
cat > /etc/os-release << 'OSRELEASEEOF'
NAME="ALLOS"
VERSION="1.0"
ID=allos
ID_LIKE=fedora
VERSION_ID=1.0
PRETTY_NAME="ALLOS 1.0"
ANSI_COLOR="0;34"
HOME_URL="https://allos.dev"
BUG_REPORT_URL="https://github.com/allos-linux/allos/issues"
SUPPORT_URL="https://github.com/allos-linux/allos/discussions"
VARIANT="KDE Plasma"
VARIANT_ID=kde
OSRELEASEEOF

# ─────────────────────────────────────────────
# 8. Write /etc/issue with ALLOS ASCII Art
# ─────────────────────────────────────────────
echo "[ALLOS] Writing /etc/issue banner..."
cat > /etc/issue << 'ISSUEEOF'

     █████╗ ██╗     ██╗      ██████╗ ███████╗
    ██╔══██╗██║     ██║     ██╔═══██╗██╔════╝
    ███████║██║     ██║     ██║   ██║███████╗
    ██╔══██║██║     ██║     ██║   ██║╚════██║
    ██║  ██║███████╗███████╗╚██████╔╝███████║
    ╚═╝  ╚═╝╚══════╝╚══════╝ ╚═════╝ ╚══════╝

    ALLOS 1.0 — Built on Fedora
    Kernel \r on \m (\l)

ISSUEEOF

# ─────────────────────────────────────────────
# 9. Create Wallpapers Directory
# ─────────────────────────────────────────────
echo "[ALLOS] Creating wallpapers directory..."
mkdir -p /usr/share/wallpapers/ALLOS

# ─────────────────────────────────────────────
# 10. Configure SDDM with Breeze Theme
# ─────────────────────────────────────────────
echo "[ALLOS] Configuring SDDM..."
mkdir -p /etc/sddm.conf.d
cat > /etc/sddm.conf.d/allos.conf << 'SDDMEOF'
[Theme]
Current=breeze

[General]
InputMethod=

[Users]
MaximumUid=60513
MinimumUid=1000
SDDMEOF

# ─────────────────────────────────────────────
# 11. Create AppImage Helper Script
# ─────────────────────────────────────────────
echo "[ALLOS] Creating AppImage helper script..."
cat > /usr/local/bin/appimage-helper << 'APPIMAGEEOF'
#!/bin/bash
#
# ALLOS AppImage Helper
# Automatically watches directories for new AppImage files
# and makes them executable using inotifywait.
#
# Usage: appimage-helper [directory]
#   directory: Path to watch (default: ~/Applications)
#

WATCH_DIR="${1:-$HOME/Applications}"

# Create the watch directory if it doesn't exist
mkdir -p "$WATCH_DIR"

echo "[ALLOS AppImage Helper] Watching $WATCH_DIR for new AppImages..."

# Check if inotifywait is available
if ! command -v inotifywait &> /dev/null; then
    echo "[ERROR] inotifywait not found. Install inotify-tools:"
    echo "  sudo dnf install inotify-tools"
    exit 1
fi

# Process any existing AppImages first
find "$WATCH_DIR" -maxdepth 1 -name "*.AppImage" ! -perm -u+x -exec chmod +x {} \; -exec echo "[ALLOS] Made executable: {}" \;
find "$WATCH_DIR" -maxdepth 1 -name "*.appimage" ! -perm -u+x -exec chmod +x {} \; -exec echo "[ALLOS] Made executable: {}" \;

# Watch for new AppImage files and auto-chmod them
inotifywait -m -e create -e moved_to --format '%f' "$WATCH_DIR" | while read -r FILENAME; do
    if [[ "$FILENAME" == *.AppImage ]] || [[ "$FILENAME" == *.appimage ]]; then
        FILEPATH="$WATCH_DIR/$FILENAME"
        # Small delay to ensure the file write is complete
        sleep 1
        chmod +x "$FILEPATH"
        echo "[ALLOS] Made executable: $FILEPATH"
    fi
done
APPIMAGEEOF
chmod +x /usr/local/bin/appimage-helper

# ─────────────────────────────────────────────
# 12. Create Welcome Dialog Autostart
# ─────────────────────────────────────────────
echo "[ALLOS] Creating welcome dialog autostart..."
mkdir -p /etc/skel/.config/autostart

cat > /etc/skel/.config/autostart/allos-welcome.desktop << 'DESKTOPEOF'
[Desktop Entry]
Type=Application
Name=ALLOS Welcome
Comment=Welcome to ALLOS - First run setup dialog
Exec=/usr/local/bin/allos-welcome
Icon=preferences-system
Terminal=false
X-GNOME-Autostart-enabled=true
X-KDE-autostart-after=panel
DESKTOPEOF

cat > /usr/local/bin/allos-welcome << 'WELCOMEEOF'
#!/bin/bash
#
# ALLOS Welcome Dialog
# Shows a welcome message on first login for new users.
# Self-disables after first run.
#

WELCOME_FLAG="$HOME/.config/allos-welcomed"

# Only show welcome once
if [ -f "$WELCOME_FLAG" ]; then
    exit 0
fi

kdialog --title "Welcome to ALLOS" \
    --msgbox "$(cat << 'MSG'
<h2>Welcome to ALLOS 1.0!</h2>
<p>Thank you for choosing ALLOS — a custom Fedora-based distribution built for performance and simplicity.</p>
<br>
<b>Quick Start:</b>
<ul>
  <li><b>Software:</b> Use Discover or Flatpak to install applications</li>
  <li><b>Windows Apps:</b> Bottles is pre-installed for running Windows software</li>
  <li><b>AppImages:</b> Drop .AppImage files into ~/Applications — they'll be auto-configured</li>
  <li><b>Terminal:</b> Press Ctrl+Alt+T to open Konsole</li>
  <li><b>System Info:</b> Run <code>fastfetch</code> in the terminal</li>
</ul>
<br>
<p><i>Performance optimizations including ZRAM, BBR, and earlyoom are already active.</i></p>
MSG
)"

# Mark as welcomed so it doesn't show again
mkdir -p "$(dirname "$WELCOME_FLAG")"
touch "$WELCOME_FLAG"

# Remove autostart entry for this user
rm -f "$HOME/.config/autostart/allos-welcome.desktop"
WELCOMEEOF
chmod +x /usr/local/bin/allos-welcome

echo "============================================"
echo " ALLOS Post-Install Configuration Complete"
echo "============================================"

%end
