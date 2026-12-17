#!/bin/bash
set -euo pipefail

if [ "$EUID" -ne 0 ]; then
    echo "Bu işlem pkexec ile yönetici yetkisiyle çalıştırılmalıdır." >&2
    exit 1
fi

case "${1:-}" in
    install-drivers)
        if ! command -v lspci >/dev/null 2>&1; then
            echo "Donanım taraması için pciutils/lspci kurulu değil." >&2
            exit 1
        fi
        DEVICES=$(lspci -nn | grep -Ei 'VGA|3D controller|Display controller' || true)
        if [ -z "$DEVICES" ]; then
            echo "Ekran kartı algılanamadı; sürücü kurulumu iptal edildi." >&2
            exit 1
        fi

        PACKAGES=()
        if grep -Eqi 'NVIDIA|10de:' <<< "$DEVICES"; then
            PACKAGES+=(nvidia-driver firmware-misc-nonfree)
        fi
        if grep -Eqi 'AMD|ATI|1002:' <<< "$DEVICES"; then
            PACKAGES+=(firmware-amd-graphics mesa-vulkan-drivers xserver-xorg-video-amdgpu)
        fi
        if grep -Eqi 'Intel|8086:' <<< "$DEVICES"; then
            PACKAGES+=(mesa-vulkan-drivers intel-media-va-driver)
        fi
        if [ "${#PACKAGES[@]}" -eq 0 ]; then
            echo "Algılanan ekran kartı için desteklenen paket profili bulunamadı." >&2
            exit 1
        fi

        apt-get update
        DEBIAN_FRONTEND=noninteractive apt-get install -y "${PACKAGES[@]}"
        echo "Sürücü paketleri kuruldu. NVIDIA gibi çekirdek sürücülerinde yeniden başlatma gerekebilir."
        ;;
    install-driver-packages)
        shift
        if [ "$#" -eq 0 ]; then
            echo "Kurulacak paket belirtilmedi." >&2
            exit 2
        fi
        VALID_PKGS=()
        for pkg in "$@"; do
            if printf '%s' "$pkg" | grep -Eq '^[a-z0-9][a-z0-9+.-]+$'; then
                VALID_PKGS+=("$pkg")
            fi
        done
        if [ "${#VALID_PKGS[@]}" -eq 0 ]; then
            echo "Geçerli sürücü paketi bulunamadı." >&2
            exit 2
        fi
        if [ -f /etc/apt/sources.list ]; then
            sed -i -E 's/^(deb(\-src)?[[:space:]]+[^#]*[[:space:]]+main)([[:space:]]*)$/\1 contrib non-free non-free-firmware\3/' /etc/apt/sources.list 2>/dev/null || true
        fi
        apt-get update
        DEBIAN_FRONTEND=noninteractive apt-get install -y "${VALID_PKGS[@]}"
        echo "Seçilen sürücü paketleri başarıyla kuruldu."
        ;;
    memory-on)
        MISSING=()
        for package in zram-tools earlyoom; do
            if ! dpkg-query -W -f='${db:Status-Status}' "$package" 2>/dev/null |
                grep -Fxq installed; then
                MISSING+=("$package")
            fi
        done
        if [ "${#MISSING[@]}" -gt 0 ]; then
            apt-get update
            DEBIAN_FRONTEND=noninteractive apt-get install -y "${MISSING[@]}"
        fi
        systemctl enable --now zramswap.service earlyoom.service
        echo "ZRAM ve Early OOM etkinleştirildi."
        ;;
    memory-off)
        systemctl disable --now zramswap.service earlyoom.service
        echo "ZRAM ve Early OOM devre dışı bırakıldı."
        ;;
    *)
        echo "Kullanım: $0 {install-drivers|memory-on|memory-off}" >&2
        exit 2
        ;;
esac
