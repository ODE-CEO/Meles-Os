#!/bin/bash
# ==============================================================================
# MELES AYARLAR VE KURTARMA MENÜSÜ - AÇILIŞ HATA DENETLEYİCİSİ
# Önceki açılışta kernel panic, OOM, beklenmeyen kapanma veya pstore kaydı
# olup olmadığını denetler. Bulursa BSOD isteği ve hata raporu oluşturur;
# meles-bsod-boot.service mor-mavi hata ekranını gösterip kurtarma menüsünü açar.
# ==============================================================================
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export LC_ALL=C.UTF-8

DURUM_DIR="/var/lib/meles-kurtarma"
ISRAR="$DURUM_DIR/acik-oturum"
ISTEK="$DURUM_DIR/bsod-istek"
RAPOR="/run/meles-kurtarma-hata.txt"
LOG="/var/log/meles-kurtarma.log"

kaydet() {
    mkdir -p /var/log 2>/dev/null || true
    printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$LOG" 2>/dev/null || true
}

mkdir -p "$DURUM_DIR" /run /var/log 2>/dev/null || true

# Kurtarma modunda çalışırken yeniden hata ekranı açma.
if grep -qw 'meles_mode=recovery' /proc/cmdline 2>/dev/null; then
    exit 0
fi

# Test kısayolu veya başka bir tetikleyici önceden BSOD isteği bıraktıysa koru.
if [ -f "$ISTEK" ]; then
    : > "$ISRAR" 2>/dev/null || true
    exit 0
fi

DELIL=""
KAYNAK=""
PSTORE_ARCHIVE=""

# 1) Firmware / pstore kalıntıları (kernel panic, oops, OOM)
for dizin in /sys/fs/pstore /var/lib/systemd/pstore; do
    [ -d "$dizin" ] || continue
    dosyalar=$(find "$dizin" -maxdepth 2 -type f 2>/dev/null || true)
    [ -n "$dosyalar" ] || continue
    icerik=$(for dosya in $dosyalar; do cat "$dosya" 2>/dev/null || true; done)
    [ -n "$icerik" ] || continue
    if [ -z "$PSTORE_ARCHIVE" ]; then
        mkdir -p /var/log 2>/dev/null || true
        PSTORE_ARCHIVE="/var/log/meles-kurtarma-pstore-$(date '+%Y%m%d-%H%M%S').txt"
        printf '%s\n' "$icerik" > "$PSTORE_ARCHIVE" 2>/dev/null || true
    fi
    satirlar=$(printf '%s\n' "$icerik" |
        grep -iE 'Kernel panic|Oops:|BUG:|general protection|Out of memory|oom-kill|Killed process|hard LOCKUP|soft lockup|watchdog: BUG|RIP:' |
        tail -n 25 || true)
    if [ -n "$satirlar" ]; then
        DELIL="$satirlar"
        KAYNAK="pstore"
    fi
    # İşlenen pstore kayıtlarını temizle ki sonraki açılışlarda tekrar tetiklenmesin.
    for dosya in $dosyalar; do
        rm -f "$dosya" 2>/dev/null || true
    done
    [ -n "$DELIL" ] && break
done

# 2) Önceki açılış temiz kapanmadıysa günlükte kernel panic/OOM ara
if [ -f "$ISRAR" ]; then
    GECMIS=""
    if command -v journalctl >/dev/null 2>&1; then
        GECMIS=$(journalctl -b -1 -k --no-pager 2>/dev/null |
            grep -iE 'Kernel panic|Oops:|BUG:|general protection|Out of memory|oom-kill|Killed process|hard LOCKUP|soft lockup' |
            tail -n 25 || true)
    fi
    if [ -z "$DELIL" ] && [ -n "$GECMIS" ]; then
        DELIL="$GECMIS"
        KAYNAK="journal"
    elif [ -z "$DELIL" ]; then
        DELIL="Sistem düzgün kapanmadan yeniden başladı. Çekirdek paniği, beklenmeyen güç kesintisi veya aşırı RAM/CPU yükü nedeniyle sistem yanıt verememiş olabilir."
        KAYNAK="beklenmeyen_kapanma"
    fi
fi

if [ -n "$DELIL" ]; then
    KOD="BEKLENMEYEN_KAPANMA"
    MESAJ="Bilgisayarınızda bir hata oluştu. Sistem düzgün kapanmadan yeniden başladı."
    if printf '%s' "$DELIL" | grep -qiE 'Out of memory|oom-kill|Killed process'; then
        KOD="BELLEK_TUKENDI"
        MESAJ="Bilgisayarınızda bir hata oluştu. Bellek tükendi (OOM)."
    elif printf '%s' "$DELIL" | grep -qiE 'Kernel panic|Oops:|BUG:|general protection|LOCKUP|lockup|panic'; then
        KOD="KERNEL_PANIC"
        MESAJ="Bilgisayarınızda bir hata oluştu. Kernel panic (çekirdek paniği) algılandı."
    fi

    mkdir -p /run /var/log "$DURUM_DIR" 2>/dev/null || true
    {
        echo "MELES AYARLAR VE KURTARMA MENÜSÜ - AÇILIŞ HATA RAPORU - $(date '+%Y-%m-%d %H:%M:%S')"
        echo "Hata kodu: $KOD"
        echo "Mesaj: $MESAJ"
        echo "Kaynak: $KAYNAK"
        echo
        echo "== Tespit edilen hata ayrıntısı =="
        printf '%s\n' "$DELIL"
        echo
        echo "== Önceki açılış çekirdek günlüğü (son satırlar) =="
        journalctl -b -1 -k --no-pager 2>/dev/null | tail -n 50 || true
        echo
        echo "== Çekirdek komut satırı =="
        cat /proc/cmdline 2>/dev/null || true
        if [ -n "$PSTORE_ARCHIVE" ]; then
            echo
            echo "== pstore yedeği =="
            echo "$PSTORE_ARCHIVE"
        fi
    } > "$RAPOR" 2>/dev/null || true

    {
        echo "mesaj=$MESAJ"
        echo "kod=$KOD"
        echo "rapor=$RAPOR"
    } > "$ISTEK" 2>/dev/null || true

    cp -f "$RAPOR" "/var/log/meles-kurtarma-hata-$(date '+%Y%m%d-%H%M%S').txt" 2>/dev/null || true
    kaydet "Önceki açılış hatası algılandı: kod=$KOD kaynak=$KAYNAK"
fi

# Bu açılış için açık oturum işaretini bırak. Normal kapanmada
# meles-bekci.service ExecStop bu dosyayı siler.
: > "$ISRAR" 2>/dev/null || true
exit 0
