#!/usr/bin/env bash
# CPU et mémoire — 2× Xeon E5-2687W v3, 128 Go DDR4-2133 ECC
#
# But         : identifier le composant et son état.
# Effets      : aucun (sortie standard uniquement).
# Mode d'emploi : scripts/01-identifier.sh
#
# Ce script est en lecture seule : il n'écrit ni ne modifie rien sur le
# système. Il peut être rejoué hors ligne, sans root, sauf mention
# explicite d'une commande privilégiée.


set -euo pipefail

HOTE="$(hostname)"
echo "=== ${HOTE} — CPU et mémoire — 2× Xeon E5-2687W v3, 128 Go DDR4-2133 ECC ==="
echo "Date : $(date -Is)"
echo "Noyau: $(uname -r)"
echo
echo "--- Résumé CPU ---"
(
  lscpu
) 2>&1 || echo "(commande indisponible ou périphérique absent)"
echo
echo "--- Topologie NUMA ---"
(
  numactl -H
) 2>&1 || echo "(commande indisponible ou périphérique absent)"
echo
echo "--- Cœurs en ligne ---"
(
  cat /sys/devices/system/cpu/online; cat /sys/devices/system/cpu/offline
) 2>&1 || echo "(commande indisponible ou périphérique absent)"
echo
echo "--- Microcode ---"
(
  grep -m1 microcode /proc/cpuinfo
) 2>&1 || echo "(commande indisponible ou périphérique absent)"
echo
echo "--- Vulnérabilités ---"
(
  grep . /sys/devices/system/cpu/vulnerabilities/*
) 2>&1 || echo "(commande indisponible ou périphérique absent)"
echo
echo "--- Mémoire ---"
(
  free -h; lsmem --summary 2>/dev/null; numactl -H | head -8
) 2>&1 || echo "(commande indisponible ou périphérique absent)"
echo
echo "--- Compteurs ECC ---"
(
  for m in /sys/devices/system/edac/mc/mc*; do echo "$(basename $m) $(cat $m/mc_name) size=$(cat $m/size_mb)MB ce=$(cat $m/ce_count) ue=$(cat $m/ue_count)"; done
) 2>&1 || echo "(commande indisponible ou périphérique absent)"
echo
echo "=== fin ==="
