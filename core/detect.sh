#!/bin/bash
# detect.sh - Detecte OS, disque, RAM, CPU

detect_os() {
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        echo "LINUX:$ID:$VERSION_ID"
    elif [ -d /mnt/windows ]; then
        echo "WINDOWS"
    else
        echo "UNKNOWN"
    fi
}

detect_disk() {
    # Detecte type de disque
    for disk in /sys/block/sd* /sys/block/nvme* /sys/block/mmcblk*; do
        [ -d "$disk" ] || continue
        name=$(basename $disk)
        rotational=$(cat "$disk/queue/rotational" 2>/dev/null)
        size=$(cat "$disk/size" 2>/dev/null)
        size_gb=$(( ${size:-0} * 512 / 1024 / 1024 / 1024 ))

        if echo "$name" | grep -q "nvme"; then
            echo "DISK:NVMe:$name:${size_gb}GB"
        elif [ "$rotational" = "0" ]; then
            echo "DISK:SSD:$name:${size_gb}GB"
        else
            echo "DISK:HDD:$name:${size_gb}GB"
        fi
    done
}

detect_ram() {
    total=$(grep MemTotal /proc/meminfo | awk '{print $2}')
    total_gb=$(( total / 1024 / 1024 ))
    echo "RAM:${total_gb}GB"
}

detect_cpu() {
    model=$(grep "model name" /proc/cpuinfo | head -1 | cut -d: -f2 | xargs)
    cores=$(grep -c processor /proc/cpuinfo)
    echo "CPU:$cores cores:$model"
}

# Export resultats
OS=$(detect_os)
DISK=$(detect_disk | head -1)
RAM=$(detect_ram)
CPU=$(detect_cpu)

echo "================================"
echo "  LinfaBoost - Detection"
echo "================================"
echo "OS   : $OS"
echo "DISK : $DISK"
echo "RAM  : $RAM"
echo "CPU  : $CPU"
echo "================================"

# Adapter optimisation selon disque
DISK_TYPE=$(echo $DISK | cut -d: -f2)
export OS DISK DISK_TYPE RAM CPU
