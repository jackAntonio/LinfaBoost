#!/bin/bash
# clean.sh - Nettoyage disque Linux complet

echo "================================"
echo "  LinfaBoost - Nettoyage Linux"
echo "================================"

if [ "$EUID" -ne 0 ]; then
    echo "Lance en tant que root : sudo bash clean.sh"
    exit 1
fi

total_freed=0

get_size() {
    du -sb "$1" 2>/dev/null | awk '{print $1}'
}

# --- CACHE APT/DNF/PACMAN ---
echo ""
echo "Nettoyage cache paquets..."

if command -v apt &>/dev/null; then
    size=$(get_size /var/cache/apt)
    apt clean -y 2>/dev/null
    apt autoremove -y 2>/dev/null
    echo "  [OK] APT nettoye - $(( size / 1024 / 1024 ))MB liberes"
    total_freed=$((total_freed + size))
fi

if command -v dnf &>/dev/null; then
    size=$(get_size /var/cache/dnf)
    dnf clean all 2>/dev/null
    echo "  [OK] DNF nettoye - $(( size / 1024 / 1024 ))MB liberes"
    total_freed=$((total_freed + size))
fi

if command -v pacman &>/dev/null; then
    size=$(get_size /var/cache/pacman)
    pacman -Sc --noconfirm 2>/dev/null
    echo "  [OK] Pacman nettoye - $(( size / 1024 / 1024 ))MB liberes"
    total_freed=$((total_freed + size))
fi

# --- FICHIERS TEMPORAIRES ---
echo ""
echo "Nettoyage fichiers temporaires..."

temp_dirs=(
    "/tmp"
    "/var/tmp"
    "/var/cache/thumbnails"
    "$HOME/.cache"
    "/root/.cache"
)

for dir in "${temp_dirs[@]}"; do
    if [ -d "$dir" ]; then
        size=$(get_size "$dir")
        find "$dir" -type f -atime +7 -delete 2>/dev/null
        echo "  [OK] $dir nettoye - $(( size / 1024 / 1024 ))MB liberes"
        total_freed=$((total_freed + size))
    fi
done

# --- LOGS SYSTEME ---
echo ""
echo "Nettoyage logs..."
size=$(get_size /var/log)
journalctl --vacuum-time=7d 2>/dev/null
journalctl --vacuum-size=100M 2>/dev/null
find /var/log -name "*.gz" -delete 2>/dev/null
find /var/log -name "*.old" -delete 2>/dev/null
find /var/log -name "*.log" -size +100M -exec truncate -s 10M {} \; 2>/dev/null
echo "  [OK] Logs nettoyes"
total_freed=$((total_freed + size))

# --- SNAP ---
if command -v snap &>/dev/null; then
    echo ""
    echo "Nettoyage snaps obsoletes..."
    snap list --all | awk '/disabled/{print $1, $3}' | while read snapname revision; do
        snap remove "$snapname" --revision="$revision" 2>/dev/null
        echo "  [OK] Snap $snapname r$revision supprime"
    done
fi

# --- NOYAUX LINUX ANCIENS ---
echo ""
echo "Nettoyage anciens noyaux..."
if command -v apt &>/dev/null; then
    current=$(uname -r)
    dpkg -l 'linux-image-*' | grep '^ii' | awk '{print $2}' | grep -v "$current" | while read kernel; do
        apt remove -y "$kernel" 2>/dev/null
        echo "  [OK] Noyau $kernel supprime"
    done
fi

# --- RAPPORT ---
total_mb=$(( total_freed / 1024 / 1024 ))
total_gb=$(( total_freed / 1024 / 1024 / 1024 ))
echo ""
echo "================================"
echo "NETTOYAGE TERMINE !"
echo "Espace libere : ${total_mb}MB (~${total_gb}GB)"
echo "================================"
