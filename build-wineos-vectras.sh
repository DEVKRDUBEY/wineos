#!/bin/bash
# WineOS (Vectras VM edition): halka Debian 13 live ISO + latest WineHQ Wine.
# Phone par QEMU emulation se chalta hai, isliye installer/GPU extras hata diye hain.
# 32-bit + 64-bit x86 Windows apps dono supported.
#
# Kaise chalayein (Debian/Ubuntu x86_64 PC par, internet chahiye):
#   sudo bash build-wineos-vectras.sh
# Output: wineos-vectras/live-image-amd64.hybrid.iso
#
# WINE_BRANCH: devel = latest, staging, ya stable
WINE_BRANCH="${WINE_BRANCH:-devel}"

set -e

apt-get update
apt-get install -y live-build debian-archive-keyring

mkdir -p wineos-vectras && cd wineos-vectras

lb config \
  --distribution trixie \
  --architectures amd64 \
  --archive-areas "main contrib non-free-firmware" \
  --binary-images iso-hybrid \
  --debian-installer none \
  --iso-volume "WineOS" \
  --bootappend-live "boot=live components quiet"

mkdir -p config/package-lists
cat > config/package-lists/wineos.list.chroot <<'EOF'
xorg
openbox
lightdm
lightdm-gtk-greeter
pcmanfm
xterm
network-manager
wget
ca-certificates
gnupg
cabextract
EOF

# WineHQ repo + Wine (64-bit + 32-bit)
mkdir -p config/hooks/normal
cat > config/hooks/normal/0010-winehq.hook.chroot <<EOF
#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive

dpkg --add-architecture i386

mkdir -pm755 /etc/apt/keyrings
wget -O /etc/apt/keyrings/winehq-archive.key https://dl.winehq.org/wine-builds/winehq.key
wget -NP /etc/apt/sources.list.d/ https://dl.winehq.org/wine-builds/debian/dists/trixie/winehq-trixie.sources

apt-get update
apt-get install -y --install-recommends winehq-${WINE_BRANCH}
apt-get install -y winetricks
EOF
chmod +x config/hooks/normal/0010-winehq.hook.chroot

# Auto-login
mkdir -p config/includes.chroot/etc/lightdm/lightdm.conf.d
cat > config/includes.chroot/etc/lightdm/lightdm.conf.d/autologin.conf <<'EOF'
[Seat:*]
autologin-user=user
autologin-session=openbox
EOF

# Login ke baad Wine explorer + file manager
mkdir -p config/includes.chroot/etc/xdg/openbox
cat > config/includes.chroot/etc/xdg/openbox/autostart <<'EOF'
wine explorer &
EOF

lb build

echo "Done! ISO: $(pwd)/live-image-amd64.hybrid.iso"
