# Pantum Linux Driver for Raspberry Pi (Universal Installer)

This installer has been rewritten to support Raspberry Pi (ARM64/ARMHF) by utilizing QEMU User Emulation to run the official x86_64 Pantum driver binaries.

## Supported Models
- **P2516** (Select "Pantum P2500 Series" in CUPS)
- P2500 Series
- M6500 Series
- P3000 Series
- And others included in the original V1.1.99-1 package.

## Requirements
- Internet connection (to download QEMU and libraries).
- `sudo` privileges.
- Standard Raspberry Pi OS (Debian based) or Ubuntu/Debian on ARM.

## How it works
The script performs the following on ARM systems:
1. Installs `qemu-user-static` and `binfmt-support` to enable running x86 executables.
2. Enables `amd64` multi-architecture support in `dpkg`/`apt`.
3. Installs necessary x86_64 shared libraries (libc6, libcups2, etc.).
4. Forces the installation of the provided AMD64 driver package (`.deb`).

## Installation
Run the installer script:
```bash
sudo ./install.sh
```

## After Installation
1. Connect your printer via USB.
2. Go to **Settings -> Printers** or open **CUPS** (http://localhost:631).
3. Add a new printer.
4. Select **Pantum P2500 Series** driver.
