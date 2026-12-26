#!/bin/bash
# ==============================================================================
# MELES OS GÜNCELLEME SÜRÜM MANİFESTOSU
# ==============================================================================
# Sunucuda (GitHub) meles_os_workspace/melesguncelleme.sh olarak bulunur.
# Meles Güncelleme Merkezi bu dosyadaki MELES_SURUM değerini yerel sürümle
# karşılaştırır. Örneğin 26S03 -> 26S04 olduğunda güncelleme algılanır.
#
# NOT: Bu dosya herkese açık GitHub deposunda düz metin (.sh) olarak
# duracaksa içine ASLA şifre, token veya gizli anahtar yazmayın.
# ==============================================================================

MELES_SURUM="26S03"
MELES_KANAL="beta"
MELES_REPO="ODE-CEO/Meles-Os"
MELES_BRANCH="main"
MELES_SUBDIR="meles_os_workspace"
MELES_ACIKLAMA="Meles OS 26S03 kararli temel surum"

if [ "${1:-}" = "--version" ]; then
    printf '%s\n' "$MELES_SURUM"
    exit 0
fi

printf 'Meles OS Surum: %s (Kanal: %s)\n' "$MELES_SURUM" "$MELES_KANAL"
