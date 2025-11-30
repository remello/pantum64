#!/bin/bash

# Pantum Driver Installer for Linux
# Rewritten to support Raspberry Pi 4 (ARM) and improve robustness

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
        )
        for pkg in "${packages[@]}"; do
            sudo dpkg -P "$pkg" &> /dev/null
        done
    fi
}

# Function to install deb
install_deb() {
    local pattern=$1
    local arch_name=$2

    # Find the deb file matching the pattern
    # We use ls to find the file.
    deb_file=$(ls $pattern 2>/dev/null | head -n 1)

    if [ -z "$deb_file" ]; then
        echo "Error: No driver package found for $arch_name ($pattern)."
        echo "Please ensure the correct .deb file is in the 'Resources' directory."
        if [[ "$arch_name" == *"ARM"* ]]; then
            echo "For Raspberry Pi 4 / ARM, you need to download the ARM driver from the Pantum website."
            echo "Look for a file named like 'pantum_*_arm64.deb' (for 64-bit) or 'pantum_*_armhf.deb' (for 32-bit)."
            echo "You can find it on the Pantum website or support forums."
        fi
        exit 1
    fi

    echo "Found driver package: $deb_file"

    remove_old_drivers

    echo "Installing $deb_file..."
    sudo dpkg -i "$deb_file"
    if [ $? -ne 0 ]; then
        echo "Dependency missing, trying to fix..."
        sudo apt-get install -f -y

        # Retry install just in case
        sudo dpkg -i "$deb_file"
    fi

    echo "Reloading udev rules..."
    sudo udevadm control --reload-rules
    sudo udevadm trigger

    echo "Installation completed successfully."
}

# Main logic
case "$ARCH" in
    x86_64)
        install_deb "*amd64.deb" "x86_64"
        ;;
    i*86)
        install_deb "*i386.deb" "i386"
        ;;
    aarch64|arm64)
        install_deb "*arm64.deb" "ARM64"
        ;;
    armv7l|armhf)
        install_deb "*armhf.deb" "ARMHF"
        ;;
    *)
        echo "Unsupported architecture: $ARCH"
        exit 1
        ;;
esac
