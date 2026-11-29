#!/usr/bin/env bash
# CPU et mémoire — 2× Xeon E5-2687W v3, 128 Go DDR4-2133 ECC
#
# But         : contrôler la santé du composant.
# Effets      : aucun (sortie standard uniquement).
# Mode d'emploi : scripts/02-sante.sh
#
# Ce script est en lecture seule : il n'écrit ni ne modifie rien sur le
# système. Il peut être rejoué hors ligne, sans root, sauf mention
# explicite d'une commande privilégiée.


set -euo pipefail

HOTE="$(hostname)"
echo "=== Santé — CPU et mémoire — 2× Xeon E5-2687W v3, 128 Go DDR4-2133 ECC ==="
echo "Date : $(date -Is)"
echo
as_root() {
  if [ "$(id -u)" -eq 0 ]; then "$@"; else
    echo "(root requis — relancer avec sudo scripts/02-sante.sh)"
  fi
}

echo "--- Fréquences et gouvernance ---"
(
  cpupower frequency-info 2>/dev/null | head -20 || cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor
) 2>&1 || echo "(mesure indisponible)"
echo
echo "--- Températures par cœur ---"
(
  sensors 2>/dev/null | sed -n '/coretemp/,/^$/p'
) 2>&1 || echo "(mesure indisponible)"
echo
echo "--- Throttle CPU ---"
(
  dmesg 2>/dev/null | grep -iE 'thermal|throttle|mce' | tail -20 || true
) 2>&1 || echo "(mesure indisponible)"
echo
echo "--- Détail des barrettes (root) ---"
(
  as_root dmidecode -t 17 2>/dev/null | grep -E 'Locator|Size|Speed|Manufacturer|Part Number|Rank'
) 2>&1 || echo "(mesure indisponible)"
echo
echo "--- Erreurs matérielles (root) ---"
(
  as_root journalctl -k -b 2>/dev/null | grep -iE 'mce|machine check|edac' | tail -20
) 2>&1 || echo "(mesure indisponible)"
echo
echo "=== fin ==="
