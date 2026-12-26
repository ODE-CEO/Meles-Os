#!/bin/bash
# ==============================================================================
# MELES AYARLAR VE KURTARMA MENÜSÜ - ACİL DURUM HATA EKRANI
# systemd emergency.target (acil durum) moduna düştüğünde çalışır.
# Hata bilgilerini toplar, mor-mavi hata (BSOD) ekranını gösterir ve
# ardından Meles Ayarlar ve Kurtarma Menüsü'ne yönlendirir.
# ==============================================================================
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export LC_ALL=C.UTF-8
export TERM=linux

ISLEM=/usr/local/sbin/meles-kurtarma-islem.sh
LAUNCHER=/usr/local/sbin/meles-kurtarma-launcher.sh
RAPOR=/run/meles-kurtarma-hata.txt
MESAJ="Bilgisayarınızda bir hata oluştu. Kurtarma menüsüne yönlendirildiniz."
OTOMATIK=1
TANILAMA=1

if [ ! -t 0 ] || [ ! -t 1 ]; then
    if [ -c /dev/tty1 ]; then
        exec </dev/tty1 >/dev/tty1 2>&1
    fi
fi

mkdir -p /run 2>/dev/null || true

# Kurtarma ayarlarını oku (yardımcı yoksa veya başarısızsa varsayılanlar geçerli).
if [ -x "$ISLEM" ]; then
    while IFS= read -r satir; do
        k=${satir%%=*}
        v=${satir#*=}
        case "$k" in
            otomatik_yonlendirme) [ "$v" = "0" ] || [ "$v" = "1" ] && OTOMATIK="$v" ;;
            tanilama_kaydet) [ "$v" = "0" ] || [ "$v" = "1" ] && TANILAMA="$v" ;;
            hata_mesaji) [ -n "$v" ] && MESAJ="$v" ;;
        esac
    done < <("$ISLEM" ayar-oku 2>/dev/null || true)
fi

# Hata tanılama raporu (kurtarma menüsü bu raporu gösterebilir).
{
    echo "MELES AYARLAR VE KURTARMA MENÜSÜ - HATA TANILAMA RAPORU - $(date '+%Y-%m-%d %H:%M:%S')"
    echo "Çekirdek komut satırı: $(cat /proc/cmdline 2>/dev/null || true)"
    echo
    echo "== Başarısız systemd servisleri =="
    systemctl --failed --no-pager 2>&1 || true
    echo
    echo "== Son çekirdek hata mesajları =="
    dmesg -T 2>/dev/null |
        grep -iE 'error|fail|corrupt|I/O error|panic|segfault|emergency' |
        tail -n 40 || true
    echo
    echo "== Acil durum günlüğü (journal) =="
    journalctl -b -p err..emerg -n 80 --no-pager 2>/dev/null || true
} > "$RAPOR" 2>&1

if [ "$TANILAMA" = "1" ]; then
    mkdir -p /var/log 2>/dev/null || true
    cp "$RAPOR" "/var/log/meles-kurtarma-hata-$(date '+%Y%m%d-%H%M%S').txt" 2>/dev/null || true
fi

# Otomatik yönlendirme kapalıysa veya başlatıcı yoksa: metin hata ekranı + acil kabuk.
if [ "$OTOMATIK" = "0" ] || [ ! -x "$LAUNCHER" ]; then
    clear
    echo -e "\e[1;95m============================================================\e[0m"
    echo -e "\e[1;97m     MELES AYARLAR VE KURTARMA MENÜSÜ\e[0m"
    echo -e "\e[1;95m============================================================\e[0m"
    echo
    echo -e "\e[1;97;45m  ! $MESAJ  \e[0m"
    echo
    if [ "$OTOMATIK" = "0" ]; then
        echo "Otomatik kurtarma yönlendirmesi kurtarma ayarlarından kapatılmış."
    else
        echo "Kurtarma menüsü başlatıcısı bulunamadı: $LAUNCHER"
    fi
    echo
    echo "Başarısız birimler:"
    systemctl --failed --no-legend --plain 2>&1 | head -n 8 || true
    echo
    echo "Tanılama raporu: $RAPOR"
    echo "Acil kurtarma kabuğu açılıyor..."
    sleep 8
    exit 0
fi

export MELES_KURTARMA_HATA=1
export MELES_KURTARMA_BSOD=1
export MELES_KURTARMA_HATA_RAPORU="$RAPOR"
export MELES_KURTARMA_BSOD_KOD="ACIL_DURUM_HATASI"
export MELES_KURTARMA_BSOD_MESAJ="$MESAJ"
export MELES_KURTARMA_BSOD_DETAY="Acil durum (emergency.target) moduna girildi. Ayrıntılı rapor: $RAPOR"
exec "$LAUNCHER" --bsod
