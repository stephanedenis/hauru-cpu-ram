# CPU et mémoire — 2× Xeon E5-2687W v3, 128 Go DDR4-2133 ECC

> **En une phrase.** Vingt cœurs Haswell-EP répartis sur deux sockets et 128 Go de DDR4 ECC en quatre barrettes de 32 Go : la puissance de calcul et la base NUMA de Hauru.

**Fiche autonome** : tout ce qui est nécessaire pour identifier, diagnostiquer, remplacer et remettre en service ce composant de **Hauru** sans Internet. Dernière vérification : **2026-11-28** — openSUSE Tumbleweed (snapshot 20260919), noyau `7.2.6-1-default`.

> ⚠️ Les barrettes sont en **DDR4 ECC RDIMM** : ne jamais mélanger avec de la DDR4 non-ECC ou de la LRDIMM sans vérifier le support du BIOS.
>
> ⚠️ Un Xeon E5-2687W v3 consomme **160 W** : le refroidissement et l'alimentation doivent être dimensionnés pour deux sockets à pleine charge.

## 1. Identité

| Champ | Valeur |
|---|---|
| **CPU** | 2× Intel Xeon E5-2687W v3 @ 3,10 GHz (Haswell-EP, LGA2011-3) |
| **Cœurs / threads** | 10 cœurs / 20 threads par socket → **20 cœurs / 40 threads** |
| **Fréquences** | 3,10 GHz de base, 3,50 GHz turbo max, 1,20 GHz mini |
| **Cache** | 25 Mo L3 par socket (50 Mo au total), 256 Ko L2 par cœur |
| **TDP** | 160 W par socket |
| **Microcode** | `0x49` (révision BIOS Dell A34) |
| **NUMA** | 2 nœuds : CPU 1 = `0-9,20-29`, CPU 2 = `10-19,30-39` |
| **Mémoire** | 128 Go utiles (130 Go en ligne), 4× 32 Go DDR4-2133 ECC |
| **Barrettes** | DIMM1_CPU1, DIMM3_CPU1, DIMM2_CPU2, DIMM4_CPU2 |
| **Slots mémoire** | 16 au total (8 par CPU), max 512 Go |
| **ECC** | Multi-bit ECC ; `ce_count=0`, `ue_count=0` sur les deux contrôleurs |
| **Virtualisation** | VT-x actif, VT-d exposé par le chipset |

## 2. Rôle et emplacement dans la machine

Les deux Xeon exécutent tout : compilation, CUDA, machines virtuelles, services. Leur découpage NUMA n'est pas décoratif — il détermine où sont les cartes :

| Nœud | CPU | Cartes rattachées | Mémoire locale |
|---|---|---|---|
| 0 | socket 1 (`0-9,20-29`) | HBA SAS3008, Fanxiang S660, 2× Quadro RTX 5000, I210 | 64 Go |
| 1 | socket 2 (`10-19,30-39`) | Radeon HD 7750, 4× Patriot P320 (carte 4× M.2) | 64 Go |

Un processus qui parle à la Radeon ou à la grappe `IA` a intérêt à tourner sur le nœud 1 ; un processus CUDA sur les Quadro, sur le nœud 0. `numactl --hardware` et `nvidia-smi topo -m` donnent l'état réel.

### Emplacement

Deux sockets LGA2011-3 côte à côte, sous deux ventirads Dell. Les barrettes occupent les slots **DIMM1 et DIMM3** du CPU 1, **DIMM2 et DIMM4** du CPU 2 — une population volontairement symétrique (2 barrettes par CPU, un canal sur deux). Laisser les slots libres pour un futur passage à 256 Go, en respectant les règles de population du manuel Dell.

## 3. Caractéristiques techniques

| Caractéristique | Valeur |
|---|---|
| **Architecture** | Haswell-EP, 22 nm, jeu d'instructions AVX2, FMA, AES-NI |
| **Cœurs physiques** | 20 (2× 10) |
| **Threads** | 40 (SMT actif) |
| **Fréquence turbo** | 3,5 GHz (2 cœurs), 3,3 GHz (tous cœurs selon charge) |
| **Mémoire max par CPU** | 768 Go selon le contrôleur (plateforme Dell : 512 Go) |
| **Canaux mémoire** | 4 canaux DDR4 par CPU (2 barrettes installées par CPU) |
| **Vitesse mémoire** | 2133 MT/s (DDR4-2133) |
| **ECC** | RDIMM ECC, correction simple / détection double |
| **TDP total** | 320 W pour les deux CPU |
| **Températures** | 39–58 °C au repos (relevé du 28/11) |

## 4. Pilotes, firmware et configuration

| Élément | Valeur |
|---|---|
| **Gestion de fréquence** | `intel_pstate` / `acpi-cpufreq` selon le noyau ; `cpupower` |
| **Microcode** | `microcode` chargé au démarrage, révision `0x49` |
| **ECC** | `edac_core`, `sb_edac` (Haswell), exposé dans `/sys/devices/system/edac/` |
| **NUMA** | `numa`, `numactl` ; `AutoNUMA` actif |
| **Températures** | `coretemp` (package + cœurs), `dell_smm` (entrée CPU) |
| **Vulnérabilités** | mitigations noyau actives (MDS, L1TF, Spectre, Meltdown) |

Aucun réglage persistant propre aux CPU. Le profil d'énergie est celui du système ; pour vérifier sans root :

```bash
cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor
cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq
```

## 5. Diagnostic

`lscpu` et `numactl` suffisent à l'identification. Les compteurs ECC sont lisibles sans root ; `dmidecode -t 17` exige root pour le détail des barrettes (fabricant, numéro de série, rang).

Le script [`scripts/01-identifier.sh`](scripts/01-identifier.sh) rejoue l'identification ; [`scripts/02-sante.sh`](scripts/02-sante.sh) contrôle la santé. Les deux sont en **lecture seule**.

**Résumé CPU**

```bash
lscpu
```

**Topologie NUMA**

```bash
numactl -H
```

**Cœurs en ligne**

```bash
cat /sys/devices/system/cpu/online; cat /sys/devices/system/cpu/offline
```

**Microcode**

```bash
grep -m1 microcode /proc/cpuinfo
```

**Vulnérabilités**

```bash
grep . /sys/devices/system/cpu/vulnerabilities/*
```

**Mémoire**

```bash
free -h; lsmem --summary 2>/dev/null; numactl -H | head -8
```

**Compteurs ECC**

```bash
for m in /sys/devices/system/edac/mc/mc*; do echo "$(basename $m) $(cat $m/mc_name) size=$(cat $m/size_mb)MB ce=$(cat $m/ce_count) ue=$(cat $m/ue_count)"; done
```

## 6. Pannes connues et remèdes

**Microcode ancien** — la révision `0x49` est celle du BIOS A34 (2020). Les mitigations logicielles du noyau compensent, au prix de performance. Ne pas flasher un microcode hors BIOS sans savoir ce qu'on fait.

**MDS / SMT** — les mitigations désactivent partiellement SMT pour certaines charges ; `mitigations=auto` est le compromis actuel. Ne pas ajouter `mitigations=off` sur une machine exposée.

**Barrettes mal appairées** — un mélange de rangs ou de vitesses peut empêcher le démarrage ou désactiver l'ECC. Vérifier `dmidecode -t 17` avant d'ajouter de la mémoire.

**Refroidissement** — les deux ventirads Dell sont spécifiques au 7910 ; un ventilateur arrêté fait throttler le CPU en quelques minutes. Surveiller `Processor Fan` (2 700 tr/min au repos).

**Température SODIMM** — les sondes `SODIMM` du `dell_smm` ne correspondent pas aux barrettes DDR4 de la tour ; ne pas les prendre pour la température mémoire.

## 7. Remplacer ou remettre en service

1. Mémoire : hors tension, dégager le carénage, ouvrir les clips, insérer la barrette jusqu'au clic. Respecter les slots indiqués par le manuel Dell (population symétrique).
2. Après ajout : vérifier `lsmem`, `numactl -H`, `ce_count`/`ue_count`, puis lancer `memtest86+` si un doute subsiste.
3. CPU : démonter le ventirad (vis en diagonale), nettoyer la pâte, poser le nouveau processeur dans le bon sens (repère triangle), pâte fine, remonter en croix.
4. Après remontage : `lscpu` doit voir 40 threads ; sinon vérifier l'alimentation CPU (connecteurs 8 broches) et le siège du processeur.
5. Un CPU absent ou mal enfiché laisse le BIOS en code mémoire ; consulter les voyants du manuel de service.

## 8. Références hors-ligne

Les fichiers listés ci-dessous sont versionnés dans [`references/`](references/). Les URL et empreintes sont dans [`references/SOURCES.md`](references/SOURCES.md).

| Référence | Usage | Fichier local |
|---|---|---|
| Datasheet Intel Xeon E5-2687W v3 (volume 1) | spécifications, tensions, ordres | `intel-xeon-e5-2687w-v3-datasheet-vol1.pdf` |
| Fiche ARK du E5-2687W v3 | résumé public des caractéristiques | `intel-ark-e5-2687w-v3.html` |
| Manuel du propriétaire Dell T7910 | règles de population mémoire | `dell-t7910-owners-manual.pdf` |
| Manuel du propriétaire Dell T7910 | règles de population mémoire | `dell-t7910-owners-manual.pdf` |

## 9. Journal des interventions

## 2026-11-28 — création de la fiche

- Relevé `lscpu`, `numactl`, `lsmem`, compteurs EDAC : aucun CE/UE.
- Population mémoire confirmée par `inxi -m` : 4× 32 Go, slots DIMM1/3 CPU1 et DIMM2/4 CPU2.


---

## 10. Naviguer dans le corpus

| Document | Contenu |
|---|---|
| [`equipment-hauru/hardware/README.md`](https://github.com/stephanedenis/equipment-hauru/blob/main/hardware/README.md) | index des cartes, topologie et schéma de bus |
| [`equipment-hauru/docs/AUTONOMIE-HORS-LIGNE.md`](https://github.com/stephanedenis/equipment-hauru/blob/main/docs/AUTONOMIE-HORS-LIGNE.md) | fonctionnement prolongé sans Internet, sauvegardes, vérifications |
| [`equipment-hauru/AGENTS.md`](https://github.com/stephanedenis/equipment-hauru/blob/main/AGENTS.md) | état de la machine et pièges connus |

> **Cette fiche est autonome.** Les manuels constructeur sont dans
> [`references/`](references/) avec leurs empreintes SHA-256 : si un lien
> externe meurt, la copie locale reste la source de vérité.

*Fiche générée le 2026-11-28 — toute modification manuelle doit être reportée dans
le générateur `scripts/hardware/cartes/` du dépôt parent.*
