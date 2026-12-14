#!/bin/bash

BLACK_WHITE=$'\033[40;97m'
RESET=$'\033[0m'
BOLD=$'\033[1m'

printf '\033[2J\033[H'
printf '%s%s' "$BLACK_WHITE" "$BOLD"
printf ' MELES OS | SISTEM KURTARMA\n\n'
printf 'Sistem acil moda gecti. Baslatilamayan birimler:\n\n'
if ! systemctl --failed --no-legend --plain 2>&1 | head -n 8; then
    printf 'Hata veren servis listesi alinamadi.\n'
fi
printf '\nSon sistem hata kayitlari:\n\n'
if ! journalctl -b -p err..emerg -n 10 --no-pager -o short-precise 2>&1; then
    printf 'Bu acil oturumda sistem gunlugu okunamadi.\n'
fi
printf '\nHata gunlugu: journalctl -b -p err..emerg\n'
printf 'Kurtarma kabugu acilacak. Yardim icin bu hata bilgilerini not edin.\n'
printf 'Devam etmek icin Enter tusuna basin.\n'
printf '%s' "$RESET"

if [ -t 0 ]; then
    IFS= read -r -t 30 _
fi
