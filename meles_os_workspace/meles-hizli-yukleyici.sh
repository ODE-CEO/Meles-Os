#!/bin/bash
set -e

if ! command -v synaptic-pkexec >/dev/null 2>&1; then
    zenity --error --title="Meles Paket Merkezi" \
        --text="Synaptic paket yöneticisi kurulu değil. Sistem yöneticinize başvurun."
    exit 1
fi

exec synaptic-pkexec "$@"
