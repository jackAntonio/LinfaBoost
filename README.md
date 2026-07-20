# LinfaBoost

Optimiseur de démarrage universel — ISO bootable qui détecte l'OS installé (Linux ou Windows), analyse le matériel et applique un nettoyage + une optimisation adaptés, sans rien installer sur la machine.

## Fonctionnement

1. On démarre le PC sur la clé USB / l'ISO LinfaBoost.
2. `core/detect.sh` identifie l'OS, le type de disque (SSD / HDD / NVMe), la RAM et le CPU.
3. `ui/menu.sh` propose les actions disponibles pour la machine détectée.
4. Les scripts de `core/linux` ou `core/windows` effectuent le nettoyage et l'optimisation.

## Structure

```
boot/
  grub/        Configuration GRUB (démarrage UEFI)
  isolinux/    Configuration ISOLINUX (démarrage BIOS)
build/
  build.sh     Génère l'ISO bootable (à lancer sous Linux)
core/
  detect.sh    Détection OS / disque / RAM / CPU
  linux/       clean.sh, optimize.sh
  windows/     clean.ps1, optimize.ps1
ui/
  menu.sh      Interface principale
```

## Construire l'ISO

À lancer sur une machine Linux, avec les droits root :

```bash
sudo bash build/build.sh
```

Dépendances installées automatiquement selon la distribution : `grub-pc-bin`, `grub-efi-amd64-bin`, `xorriso`, `mtools` (Debian/Ubuntu), `grub2-tools` + `xorriso` (Fedora), `grub` + `xorriso` (Arch).

Le fichier `LinfaBoost.iso` est produit à la racine du projet.

## Écrire l'ISO sur une clé USB

```bash
sudo dd if=LinfaBoost.iso of=/dev/sdX bs=4M status=progress && sync
```

Remplacer `/dev/sdX` par le périphérique de la clé — vérifier avec `lsblk` avant, l'écriture est destructive.

## Avertissement

Les scripts de nettoyage suppriment des fichiers et modifient des paramètres système. Tester sur une machine non critique et sauvegarder les données importantes avant utilisation.

## Licence

MIT
