#!/bin/bash

# Pantum Driver Installer for Linux (Universal Support)
# Supports x86_64, i386, and ARM (via QEMU emulation for Raspberry Pi)

# Detect architecture
ARCH=$(uname -m)
echo "Detected architecture: $ARCH"

# Determine script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RESOURCES_DIR="$SCRIPT_DIR/Resources"

if [ ! -d "$RESOURCES_DIR" ]; then
    echo "Error: Resources directory not found at $RESOURCES_DIR"
    exit 1
fi

cd "$RESOURCES_DIR" || exit 1

# Function to remove old drivers
remove_old_drivers() {
    echo "Removing old drivers..."
    dpkg -l | grep pantum &> /dev/null
    if [ $? -eq 0 ]; then
        packages=(
            "pantum-series"
            "pantum-p2800-p3300-series"
            "pantum-p2800-p3300-m6700-m7050-m7100-series"
            "pantum-m6500-series"
            "pantum-p3500-series"
            "pantum-p3500-series-ps"
            "pantum-p2500-series"
            "pantum-p3000-series"
            "pantum-p3000-series-ps"
            "pantum-p2000-series"
            "pantum" # Catch-all for the deb name in this package
        )
        for pkg in "${packages[@]}"; do
            sudo dpkg -P "$pkg" &> /dev/null
        done
    fi
}

# Function to install native x86/amd64
install_native() {
    local pattern=$1
    local deb_file=$(ls $pattern 2>/dev/null | head -n 1)

    if [ -z "$deb_file" ]; then
        echo "Error: Driver package matching $pattern not found."
        exit 1
    fi

    remove_old_drivers

    echo "Installing native driver: $deb_file"
    sudo dpkg -i "$deb_file"
    sudo apt-get install -f -y
}

# Function to install on ARM using QEMU emulation
install_arm_qemu() {
    echo "Configuring environment for ARM (Raspberry Pi)..."

    # 1. Install QEMU User Static
    echo "Installing QEMU User Emulation..."
    sudo apt-get update
    sudo apt-get install -y qemu-user-static binfmt-support

    # 2. Enable AMD64 Architecture (Multiarch)
    echo "Enabling x86_64 architecture support..."
    sudo dpkg --add-architecture amd64
    sudo apt-get update

    # 3. Install required x86_64 libraries
    # Based on ldd analysis of pt2500Filter
    REQUIRED_LIBS="libc6:amd64 libcups2:amd64 libcupsimage2:amd64 libdbus-1-3:amd64 libgnutls30:amd64 libavahi-common3:amd64 libavahi-client3:amd64"

    echo "Installing x86_64 libraries: $REQUIRED_LIBS"
    sudo apt-get install -y $REQUIRED_LIBS

    # 4. Install the AMD64 Driver Package
    # We force architecture because we are installing amd64 deb on arm64/armhf
    local deb_file=$(ls *amd64.deb 2>/dev/null | head -n 1)

    if [ -z "$deb_file" ]; then
        echo "Error: AMD64 driver package not found in Resources."
        exit 1
    fi

    remove_old_drivers

    echo "Installing x86_64 driver on ARM: $deb_file"
    sudo dpkg -i --force-architecture "$deb_file"

    # 5. Fix dependencies (might complain but usually fine if we manually installed libs)
    # Warning: running apt-get install -f here might try to remove the package due to arch mismatch.
    # We skip it or handle it carefully.

    # Check if filters allow execution
    # The filters should be executable x86 binaries now.
    # Verify binfmt
    if [ -f /proc/sys/fs/binfmt_misc/qemu-x86_64 ]; then
        echo "QEMU x86_64 emulation is active."
    else
        echo "Warning: QEMU x86_64 emulation might not be active. Driver may fail."
    fi
}

# Main logic
case "$ARCH" in
    x86_64)
        install_native "*amd64.deb"
        ;;
    i*86)
        install_native "*i386.deb"
        ;;
    aarch64|arm64|armv7l|armhf)
        install_arm_qemu
        ;;
    *)
        echo "Unsupported architecture: $ARCH"
        exit 1
        ;;
esac

echo "Reloading udev rules..."
sudo udevadm control --reload-rules
sudo udevadm trigger
sudo service cups restart

echo "Installation completed."
echo "Please add your printer using system settings or CUPS (http://localhost:631)."
echo "Select 'Pantum P2500 Series' for P2516."
