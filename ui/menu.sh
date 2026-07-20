#!/bin/bash
# menu.sh - Interface principale LinfaBoost

source /tmp/LinfaBoost_detect 2>/dev/null

clear
cat << "EOF"
  _____ _                 _      ____                  _
 / ____| |               | |    |  _ \                | |
| |    | | __ _ _   _  __| | ___| |_) | ___   ___  ___| |_
| |    | |/ _` | | | |/ _` |/ _ \  _ < / _ \ / _ \/ __| __|
| |____| | (_| | |_| | (_| |  __/ |_) | (_) | (_) \__ \ |_
 \_____|_|\__,_|\__,_|\__,_|\___|____/ \___/ \___/|___/\__|

        Optimiseur de demarrage universel
EOF

echo ""
echo "  OS detecte   : $OS"
echo "  Disque       : $DISK_TYPE"
echo "  RAM          : $RAM"
echo "  CPU          : $CPU"
echo ""
echo "================================"
echo "  1. Optimisation complete"
echo "  2. Nettoyage disque seulement"
echo "  3. Optimisation sans nettoyage"
echo "  4. Rapport systeme"
echo "  5. Quitter"
echo "================================"
echo -n "Choix : "
read choice

SCRIPT_DIR="$(dirname "$0")"

case $choice in
    1)
        echo "Optimisation complete..."
        bash "$SCRIPT_DIR/core/linux/optimize.sh"
        bash "$SCRIPT_DIR/core/linux/clean.sh"
        ;;
    2)
        bash "$SCRIPT_DIR/core/linux/clean.sh"
        ;;
    3)
        bash "$SCRIPT_DIR/core/linux/optimize.sh"
        ;;
    4)
        bash "$SCRIPT_DIR/core/detect.sh"
        ;;
    5)
        exit 0
        ;;
    *)
        echo "Choix invalide"
        ;;
esac

echo ""
echo "Appuie sur Entree pour continuer..."
read
