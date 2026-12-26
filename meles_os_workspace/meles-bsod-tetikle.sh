#!/bin/bash
# ==============================================================================
# MELES AYARLAR VE KURTARMA MENÜSÜ - BSOD TETİKLEYİCİ
# Kernel panic, OOM, aşırı RAM/CPU yükü, acil durum veya test sonrası mor-mavi
# hata ekranını (BSOD) açar ve ardından Meles Ayarlar ve Kurtarma Menüsü'ne
# yönlendirir. --baslangic açılışta bsod-istek dosyasını tüketir.
# ==============================================================================
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export LC_ALL=C.UTF-8

LAUNCHER="/usr/local/sbin/meles-kurtarma-launcher.sh"
DURUM_DIR="/var/lib/meles-kurtarma"
ISTEK="$DURUM_DIR/bsod-istek"
RAPOR="/run/meles-kurtarma-hata.txt"
KILIT="/run/meles-kurtarma-bsod.lock"
LOG="/var/log/meles-kurtarma.log"

kaydet() {
    mkdir -p /var/log 2>/dev/null || true
    printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$LOG" 2>/dev/null || true
}

BASLANGIC=0
KOD=""
MESAJ=""
DETAY=""
SURE=""
KAYNAK_RAPOR=""
for arg in "$@"; do
    case "$arg" in
        --baslangic) BASLANGIC=1 ;;
        --kod=*) KOD="${arg#*=}" ;;
        --mesaj=*) MESAJ="${arg#*=}" ;;
        --detay=*) DETAY="${arg#*=}" ;;
        --rapor=*) KAYNAK_RAPOR="${arg#*=}" ;;
        --sure=*) SURE="${arg#*=}" ;;
    esac
done

if [ -f "$ISTEK" ]; then
    while IFS='=' read -r _k _v || [ -n "$_k" ]; do
        [ -n "$_k" ] || continue
        case "$_k" in
            mesaj) [ -n "$_v" ] && MESAJ="$_v" ;;
            kod) [ -n "$_v" ] && KOD="$_v" ;;
            detay) [ -n "$_v" ] && DETAY="$_v" ;;
            sure) [ -n "$_v" ] && SURE="$_v" ;;
            rapor) [ -n "$_v" ] && KAYNAK_RAPOR="$_v" ;;
        esac
    done < "$ISTEK"
    rm -f "$ISTEK" 2>/dev/null || true
elif [ "$BASLANGIC" = "1" ] && [ -z "$KOD$MESAJ$DETAY" ]; then
    exit 0
fi

[ -n "$MESAJ" ] || MESAJ="Bilgisayarınızda bir hata oluştu. Kurtarma menüsüne yönlendirildiniz."
[ -n "$KOD" ] || KOD="MELES_SISTEM_HATASI"

# Aynı anda ikinci bir BSOD başlatmayı engelle.
mkdir -p /run 2>/dev/null || true
if ! mkdir "$KILIT" 2>/dev/null; then
    exit 0
fi
trap 'rmdir "$KILIT" 2>/dev/null || true' EXIT

mkdir -p "$(dirname "$RAPOR")" /var/log "$DURUM_DIR" 2>/dev/null || true
if [ -n "$KAYNAK_RAPOR" ] && [ -s "$KAYNAK_RAPOR" ]; then
    if [ "$KAYNAK_RAPOR" != "$RAPOR" ]; then
        cp -f "$KAYNAK_RAPOR" "$RAPOR" 2>/dev/null || true
    fi
fi
if [ ! -s "$RAPOR" ] || [ -n "$DETAY" ]; then
    {
        echo "MELES AYARLAR VE KURTARMA MENÜSÜ - HATA RAPORU - $(date '+%Y-%m-%d %H:%M:%S')"
        echo "Hata kodu: $KOD"
        echo "Mesaj: $MESAJ"
        if [ -n "$DETAY" ]; then
            echo
            echo "== Hata ayrıntısı =="
            printf '%s\n' "$DETAY"
        fi
        echo
        echo "== Çekirdek komut satırı =="
        cat /proc/cmdline 2>/dev/null || true
        echo
        echo "== Son çekirdek hata mesajları =="
        dmesg -T 2>/dev/null |
            grep -iE 'panic|Oops|BUG:|Out of memory|oom-kill|Killed process|lockup|stall|I/O error|error|fail' |
            tail -n 30 || true
        echo
        echo "== Başarısız systemd servisleri =="
        systemctl --failed --no-pager 2>&1 || true
    } > "$RAPOR" 2>/dev/null || true
fi

# Ayrıntıyı rapordan türet (BSOD ekranında gösterilecek hata metni).
if [ -z "$DETAY" ] && [ -s "$RAPOR" ]; then
    DETAY=$(grep -v '^MELES AYARLAR VE KURTARMA MENÜSÜ - HATA RAPORU' "$RAPOR" 2>/dev/null | head -n 16)
fi
[ -n "$DETAY" ] || DETAY="Hata kodu: $KOD. Ayrıntılı rapor: $RAPOR"

cp -f "$RAPOR" "/var/log/meles-kurtarma-hata-$(date '+%Y%m%d-%H%M%S').txt" 2>/dev/null || true
kaydet "BSOD tetiklendi: kod=$KOD baslangic=$BASLANGIC"
if command -v plymouth >/dev/null 2>&1; then
    timeout 3 plymouth quit >/dev/null 2>&1 || true
fi

# Masaüstü oturumu açıksa aktif X11/XWayland ekranını bul.
EKRAN=""
XAUTH=""
XDG_RT=""
ekran_bul() {
    local sock n uid home auth
    for sock in /tmp/.X11-unix/X*; do
        [ -S "$sock" ] || continue
        n="${sock##*X}"
        for uid in $(stat -c '%u' "$sock" 2>/dev/null || true) $(ls /run/user 2>/dev/null | grep -E '^[0-9]+$' || true); do
            [ -d "/run/user/$uid" ] || continue
            for auth in /run/user/"$uid"/.mutter-Xwaylandauth.* /run/user/"$uid"/xauth_* /run/user/"$uid"/.Xauthority; do
                [ -f "$auth" ] || continue
                if command -v xdpyinfo >/dev/null 2>&1; then
                    DISPLAY=":$n" XAUTHORITY="$auth" timeout 2 xdpyinfo >/dev/null 2>&1 || continue
                fi
                EKRAN=":$n"
                XAUTH="$auth"
                XDG_RT="/run/user/$uid"
                return 0
            done
            home=$(getent passwd "$uid" 2>/dev/null | cut -d: -f6 || true)
            if [ -n "$home" ] && [ -f "$home/.Xauthority" ]; then
                auth="$home/.Xauthority"
                if command -v xdpyinfo >/dev/null 2>&1; then
                    DISPLAY=":$n" XAUTHORITY="$auth" timeout 2 xdpyinfo >/dev/null 2>&1 || continue
                fi
                EKRAN=":$n"
                XAUTH="$auth"
                XDG_RT="/run/user/$uid"
                return 0
            fi
        done
    done
    return 1
}

# Açılışta veya X ekranı yoksa tty üzerinden göster (launcher xinit ile açar).
BSOD_GOSTER_ENV=(
    "MELES_KURTARMA_BSOD=1"
    "MELES_KURTARMA_HATA=1"
    "MELES_KURTARMA_BSOD_MESAJ=$MESAJ"
    "MELES_KURTARMA_BSOD_KOD=$KOD"
    "MELES_KURTARMA_BSOD_DETAY=$DETAY"
    "MELES_KURTARMA_HATA_RAPORU=$RAPOR"
)
[ -n "$SURE" ] && BSOD_GOSTER_ENV+=("MELES_KURTARMA_BSOD_SURESI=$SURE")

if [ "$BASLANGIC" != "1" ] && ekran_bul; then
    env "${BSOD_GOSTER_ENV[@]}" \
        DISPLAY="$EKRAN" XAUTHORITY="$XAUTH" XDG_RUNTIME_DIR="$XDG_RT" \
        MELES_KURTARMA_EKRAN_DOGRUDAN=1 \
        "$LAUNCHER" --bsod
    RC=$?
    if [ "$RC" -eq 0 ]; then
        exit 0
    fi
    kaydet "Aktif ekranda BSOD açılamadı (çıkış $RC); tty üzerinden denenecek."
fi

if [ "$BASLANGIC" != "1" ]; then
    # Masaüstü farklı bir VT kullanıyorsa boş bir VT seç.
    AKTIF_VT=$(cat /sys/class/tty/tty0/active 2>/dev/null || true)
    for n in 1 2 3 4 5 6; do
        if [ "$AKTIF_VT" != "tty$n" ]; then
            export MELES_KURTARMA_VT="vt$n"
            break
        fi
    done
fi

env "${BSOD_GOSTER_ENV[@]}" "$LAUNCHER" --bsod
exit $?
