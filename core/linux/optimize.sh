#!/bin/bash
# optimize.sh - Optimisation Linux complete

echo "================================"
echo "  LinfaBoost - Optimisation Linux"
echo "================================"

# Verifier root
if [ "$EUID" -ne 0 ]; then
    echo "Lance en tant que root : sudo bash optimize.sh"
    exit 1
fi

# Charger detection
source /tmp/LinfaBoost_env 2>/dev/null || DISK_TYPE="SSD"

# --- SERVICES SYSTEMD A DESACTIVER ---
services_off=(
    "bluetooth"          # Bluetooth si non utilise
    "cups"               # Impression si non utilisee
    "avahi-daemon"       # Discovery reseau local
    "ModemManager"       # Gestionnaire modem
    "NetworkManager-wait-online"  # Ralentit demarrage
    "plymouth"           # Animation demarrage
    "snapd"              # Snap store
    "apt-daily"          # MAJ auto fond
    "apt-daily-upgrade"  # MAJ auto fond
)

echo ""
echo "Desactivation services inutiles..."
for svc in "${services_off[@]}"; do
    if systemctl is-enabled "$svc" 2>/dev/null | grep -q "enabled"; then
        systemctl disable "$svc" --now 2>/dev/null
        echo "  [OK] $svc desactive"
    else
        echo "  [SKIP] $svc deja desactive ou absent"
    fi
done

# --- OPTIMISATION KERNEL ---
echo ""
echo "Optimisation parametres kernel..."

cat >> /etc/sysctl.conf << EOF

# LinfaBoost optimisations
vm.swappiness=10
vm.dirty_ratio=15
vm.dirty_background_ratio=5
kernel.nmi_watchdog=0
net.core.netdev_max_backlog=16384
EOF

sysctl -p >/dev/null 2>&1
echo "  [OK] Parametres kernel optimises"

# --- OPTIMISATION SSD ---
if [ "$DISK_TYPE" = "SSD" ] || [ "$DISK_TYPE" = "NVMe" ]; then
    echo ""
    echo "Optimisations SSD/NVMe..."
    
    # Activer TRIM planifie
    systemctl enable fstrim.timer 2>/dev/null
    systemctl start fstrim.timer 2>/dev/null
    echo "  [OK] TRIM planifie active"
    
    # Scheduler IO optimal pour SSD
    for disk in /sys/block/sd* /sys/block/nvme*; do
        [ -d "$disk" ] || continue
        name=$(basename $disk)
        echo "none" > "$disk/queue/scheduler" 2>/dev/null || \
        echo "mq-deadline" > "$disk/queue/scheduler" 2>/dev/null
        echo "  [OK] Scheduler IO optimise pour $name"
    done
    
    # noatime dans fstab pour SSD
    if ! grep -q "noatime" /etc/fstab; then
        sed -i 's/defaults/defaults,noatime/' /etc/fstab
        echo "  [OK] noatime active dans fstab"
    fi
fi

# --- OPTIMISATION HDD ---
if [ "$DISK_TYPE" = "HDD" ]; then
    echo ""
    echo "Optimisations HDD..."
    
    for disk in /sys/block/sd*; do
        [ -d "$disk" ] || continue
        name=$(basename $disk)
        # Scheduler cfq ou bfq optimal pour HDD
        echo "bfq" > "$disk/queue/scheduler" 2>/dev/null || \
        echo "cfq" > "$disk/queue/scheduler" 2>/dev/null
        # Readahead augmente
        blockdev --setra 256 /dev/$name 2>/dev/null
        echo "  [OK] HDD $name optimise"
    done
fi

# --- OPTIMISATION RAM ---
echo ""
echo "Optimisation RAM..."

RAM_GB=$(free -g | awk '/^Mem:/{print $2}')

# Swappiness selon RAM
if [ "$RAM_GB" -gt 8 ]; then
    sysctl vm.swappiness=5
    echo "  [OK] Swappiness=5 (RAM > 8GB)"
elif [ "$RAM_GB" -gt 4 ]; then
    sysctl vm.swappiness=10
    echo "  [OK] Swappiness=10 (RAM 4-8GB)"
else
    sysctl vm.swappiness=30
    echo "  [OK] Swappiness=30 (RAM < 4GB)"
fi

# zRAM si RAM < 4GB
if [ "$RAM_GB" -lt 4 ]; then
    modprobe zram 2>/dev/null
    echo $((RAM_GB * 512 * 1024 * 1024)) > /sys/block/zram0/disksize 2>/dev/null
    mkswap /dev/zram0 2>/dev/null
    swapon -p 100 /dev/zram0 2>/dev/null
    echo "  [OK] zRAM active (RAM < 4GB)"
fi

# --- DEMARRAGE GRUB ---
echo ""
echo "Optimisation GRUB..."
if [ -f /etc/default/grub ]; then
    sed -i 's/GRUB_TIMEOUT=.*/GRUB_TIMEOUT=2/' /etc/default/grub
    sed -i 's/GRUB_CMDLINE_LINUX_DEFAULT=.*/GRUB_CMDLINE_LINUX_DEFAULT="quiet splash nowatchdog"/' /etc/default/grub
    update-grub 2>/dev/null || grub2-mkconfig -o /boot/grub2/grub.cfg 2>/dev/null
    echo "  [OK] GRUB timeout reduit a 2s"
fi

echo ""
echo "[OK] Optimisation Linux terminee !"
echo "Redemarrage recommande."
