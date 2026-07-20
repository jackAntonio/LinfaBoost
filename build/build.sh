#!/bin/bash
# build.sh - Genere l ISO bootable LinfaBoost
# Lance sur Linux uniquement

set -e

echo "================================"
echo "  LinfaBoost - Build ISO"
echo "================================"

# Dependances
apt-get install -y grub-pc-bin grub-efi-amd64-bin xorriso mtools 2>/dev/null || \
dnf install -y grub2-tools xorriso 2>/dev/null || \
pacman -S --noconfirm grub xorriso 2>/dev/null

WORK_DIR="/tmp/LinfaBoost_build"
ISO_DIR="$WORK_DIR/iso"
OUTPUT="LinfaBoost.iso"

rm -rf "$WORK_DIR"
mkdir -p "$ISO_DIR/boot/grub"
mkdir -p "$ISO_DIR/LinfaBoost/core/linux"
mkdir -p "$ISO_DIR/LinfaBoost/core/windows"
mkdir -p "$ISO_DIR/LinfaBoost/ui"

# Copier les scripts
cp -r core "$ISO_DIR/LinfaBoost/"
cp -r ui "$ISO_DIR/LinfaBoost/"

# Config GRUB
cat > "$ISO_DIR/boot/grub/grub.cfg" << 'GRUB'
set timeout=5
set default=0

menuentry "LinfaBoost - Optimiser cet ordinateur" {
    linux /boot/vmlinuz boot=live quiet splash
    initrd /boot/initrd.img
}

menuentry "LinfaBoost - Mode sans echec" {
    linux /boot/vmlinuz boot=live nomodeset
    initrd /boot/initrd.img
}

menuentry "Demarrer sur le disque dur" {
    chainloader +1
}
GRUB

# Generer ISO avec support BIOS + UEFI
grub-mkrescue -o "$OUTPUT" "$ISO_DIR" \
    --modules="normal iso9660 linux echo all_video test" \
    2>/dev/null

echo ""
echo "[OK] ISO generee : $OUTPUT"
echo ""
echo "Pour graver sur cle USB :"
echo "  Linux : sudo dd if=$OUTPUT of=/dev/sdX bs=4M status=progress"
echo "  Windows : utilise Rufus (rufus.ie)"
echo ""
echo "Taille ISO :"
du -sh "$OUTPUT"
