#!/bin/bash
# ==============================================================================
# MELES AYARLAR VE KURTARMA MENÜSÜ TEST
# Masaüstündeki "Kurtarma Menüsü Test" uygulamasıdır. Windows hata ekranına
# (BSOD) benzeyen mor-mavi bir hata ekranı gösterir: "Bilgisayarınızda bir hata
# oluştu. Kurtarma menüsüne yönlendirildiniz." mesajı ve hatanın kendisi
# yazılır; süre sonunda veya Enter/Boşluk/tıklamayla Meles Ayarlar ve Kurtarma
# Menüsü açılır.
#   - Masaüstü oturumu açıksa: aynı ekranda görsel C++/Qt5 arayüz doğrudan
#     çalıştırılır (BSOD -> kurtarma menüsü).
#   - Ekran yoksa: kurulu sistemde GRUB'un sonraki açılışını kurtarma menüsüne
#     ayarlayıp yeniden başlatır; canlı ISO'da kexec ile aynı çekirdek/initrd'yi
#     meles_mode=recovery ve meles_bsod=1 ile yükler. Kalıcı BSOD isteği
#     /var/lib/meles-kurtarma/bsod-istek dosyasına yazılır.
# ==============================================================================
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export LC_ALL=C.UTF-8

ISLEM=/usr/local/sbin/meles-kurtarma-islem.sh
LAUNCHER=/usr/local/sbin/meles-kurtarma-launcher.sh
KENDI="/usr/local/bin/meles-kurtarma-test"
[ -x "$KENDI" ] || KENDI="$0"

BSOD_MESAJ="Bilgisayarınızda bir hata oluştu. Kurtarma menüsüne yönlendirildiniz."
BSOD_KOD="MELES_TEST_HATASI"
BSOD_DETAY="Hata: Kurtarma Menüsü Test uygulaması bir sistem hatası benzetimi başlattı.
Ayrıntı: Hata ekranı ve kurtarma menüsü akışını doğrulamak için çalıştırıldı.
Etkilenen bileşen: Meles Ayarlar ve Kurtarma Menüsü test akışı"
BSOD_SURE="${MELES_KURTARMA_TEST_SURESI:-10}"

hata_goster() {
    local mesaj="$1"
    if [ -z "$mesaj" ]; then
        mesaj="Hata ekranı başlatılamadı."
    fi
    if command -v zenity >/dev/null 2>&1; then
        zenity --error --title="Kurtarma Menüsü Test" --no-wrap --text="$mesaj" 2>/dev/null ||
            printf '%s\n' "$mesaj" >&2
    elif command -v yad >/dev/null 2>&1; then
        yad --error --title="Kurtarma Menüsü Test" --text="$mesaj" 2>/dev/null ||
            printf '%s\n' "$mesaj" >&2
    elif command -v notify-send >/dev/null 2>&1; then
        notify-send -u critical "Kurtarma Menüsü Test" "$mesaj" 2>/dev/null || true
        printf '%s\n' "$mesaj" >&2
    else
        printf '%s\n' "$mesaj" >&2
    fi
}

canli_mod() {
    grep -qw 'boot=live' /proc/cmdline 2>/dev/null && return 0
    [ -d /run/live/medium ] && return 0
    [ -d /lib/live/mount/medium ] && return 0
    [ -d /usr/lib/live/mount/medium ] && return 0
    return 1
}

if [ "${1:-}" = "--kontrol" ]; then
    if canli_mod; then
        echo "canli=1"
    else
        echo "canli=0"
    fi
    exit 0
fi

EKRAN=""
XAUTH=""
XDG_RT=""
for arg in "$@"; do
    case "$arg" in
        --ekran=*) EKRAN="${arg#*=}" ;;
        --xauth=*) XAUTH="${arg#*=}" ;;
        --xdg=*) XDG_RT="${arg#*=}" ;;
    esac
done

# ------------------------------------------------------------------------------
# ROOT OLMAYAN ÇAĞRI: masaüstü ekran bilgisini argümanla root çağrıya taşı
# ------------------------------------------------------------------------------
if [ "${EUID:-$(id -u)}" -ne 0 ]; then
    [ -n "$EKRAN" ] || EKRAN="${DISPLAY:-}"
    [ -n "$XAUTH" ] || XAUTH="${XAUTHORITY:-}"
    [ -n "$XDG_RT" ] || XDG_RT="${XDG_RUNTIME_DIR:-}"
    OUT=$(mktemp /tmp/meles-kurtarma-test.XXXXXX 2>/dev/null) || OUT="/tmp/meles-kurtarma-test.$$"
    RC=1
    if command -v sudo >/dev/null 2>&1; then
        if sudo -n "$KENDI" --bsod --ekran="$EKRAN" --xauth="$XAUTH" --xdg="$XDG_RT" >"$OUT" 2>&1; then
            RC=0
        fi
    fi
    if [ "$RC" -ne 0 ] && command -v pkexec >/dev/null 2>&1 &&
       grep -q '^sudo:' "$OUT" 2>/dev/null; then
        if pkexec "$KENDI" --bsod --ekran="$EKRAN" --xauth="$XAUTH" --xdg="$XDG_RT" >"$OUT" 2>&1; then
            RC=0
        fi
    fi
    if [ "$RC" -eq 0 ]; then
        rm -f "$OUT"
        exit 0
    fi
    MESAJ=$(cat "$OUT" 2>/dev/null || true)
    rm -f "$OUT"
    hata_goster "${MESAJ:-Hata ekranı başlatılamadı; yönetici yetkisi alınamadı veya görsel arayüz açılamadı.}"
    exit 1
fi

# ------------------------------------------------------------------------------
# ROOT: aynı ekranda BSOD -> kurtarma menüsü veya sonraki açılışa hazırla
# ------------------------------------------------------------------------------
xauth_bul() {
    local aday
    if [ -n "$XAUTH" ] && [ -f "$XAUTH" ]; then
        printf '%s\n' "$XAUTH"
        return 0
    fi
    for aday in /run/user/*/.mutter-Xwaylandauth.* /run/user/*/xauth_* \
        /run/user/*/gdm/Xauthority /home/*/.Xauthority; do
        [ -f "$aday" ] || continue
        if command -v xdpyinfo >/dev/null 2>&1; then
            DISPLAY="$EKRAN" XAUTHORITY="$aday" timeout 2 xdpyinfo >/dev/null 2>&1 || continue
        fi
        printf '%s\n' "$aday"
        return 0
    done
    return 1
}

[ -n "$EKRAN" ] || EKRAN="${DISPLAY:-}"
if [ -n "$EKRAN" ] && [ -x "$LAUNCHER" ]; then
    ROOT_XAUTH="$(xauth_bul || true)"
    XDG_RT_DIR="${XDG_RT:-}"
    if [ -z "$XDG_RT_DIR" ]; then
        for d in /run/user/*; do
            [ -d "$d" ] || continue
            XDG_RT_DIR="$d"
            break
        done
    fi
    if [ -z "$XDG_RT_DIR" ]; then
        XDG_RT_DIR="/run/meles-kurtarma"
    fi
    mkdir -p "$XDG_RT_DIR" 2>/dev/null || true
    chmod 700 "$XDG_RT_DIR" 2>/dev/null || true
    export DISPLAY="$EKRAN"
    [ -n "$ROOT_XAUTH" ] && export XAUTHORITY="$ROOT_XAUTH"
    export XDG_RUNTIME_DIR="$XDG_RT_DIR"
    export MELES_KURTARMA_EKRAN_DOGRUDAN=1
    export MELES_KURTARMA_BSOD=1
    export MELES_KURTARMA_HATA=1
    export MELES_KURTARMA_BSOD_MESAJ="$BSOD_MESAJ"
    export MELES_KURTARMA_BSOD_KOD="$BSOD_KOD"
    export MELES_KURTARMA_BSOD_DETAY="$BSOD_DETAY"
    export MELES_KURTARMA_BSOD_SURESI="$BSOD_SURE"
    export QT_QPA_PLATFORM=xcb
    export QT_XCB_GL_INTEGRATION=none
    export QT_STYLE_OVERRIDE=Fusion
    echo "Hata ekranı açılıyor..."
    RC=0
    "$LAUNCHER" --bsod || RC=$?
    if [ "$RC" -eq 0 ]; then
        exit 0
    fi
    echo "HATA: Görsel hata ekranı açılamadı (çıkış kodu: $RC)." >&2
    exit "$RC"
fi

# Ekran yoksa (ya da görsel başlatıcı yoksa) sonraki açılışta BSOD + kurtarma
# menüsü göstermek için kalıcı istek bırak.
DETAY_TEK=$(printf '%s' "$BSOD_DETAY" | tr '\n' ' ')
mkdir -p /var/lib/meles-kurtarma 2>/dev/null || true
{
    printf 'mesaj=%s\n' "$BSOD_MESAJ"
    printf 'kod=%s\n' "$BSOD_KOD"
    printf 'detay=%s\n' "$DETAY_TEK"
    printf 'sure=%s\n' "$BSOD_SURE"
} > /var/lib/meles-kurtarma/bsod-istek

canli_hazirla() {
    local kexec_bin vmlinuz initrd dizin append
    kexec_bin=$(command -v kexec 2>/dev/null || true)
    if [ -z "$kexec_bin" ]; then
        echo "HATA: kexec-tools kurulu değil. Canlı ISO'da kurtarma menüsüne yeniden başlatma yapılamıyor."
        return 1
    fi
    vmlinuz=""
    initrd=""
    for dizin in /run/live/medium /lib/live/mount/medium /usr/lib/live/mount/medium /cdrom /media/cdrom; do
        if [ -f "$dizin/live/vmlinuz" ] && [ -f "$dizin/live/initrd.img" ]; then
            vmlinuz="$dizin/live/vmlinuz"
            initrd="$dizin/live/initrd.img"
            break
        fi
    done
    if [ -z "$vmlinuz" ] || [ -z "$initrd" ]; then
        echo "HATA: Canlı ortam çekirdeği (vmlinuz/initrd.img) bulunamadı. Kurtarma menüsüne yeniden başlatma yapılamıyor."
        return 1
    fi
    append="boot=live components locales=tr_TR.UTF-8 keyboard-layouts=tr quiet splash loglevel=3 systemd.show_status=false rd.systemd.show_status=false vt.global_cursor_default=0 panic=10 panic_print=0x3f meles_mode=recovery systemd.unit=multi-user.target systemd.mask=getty@tty1.service meles_bsod=1 live-config.username=meles"
    echo "Kurtarma menüsü çekirdeği yükleniyor: $vmlinuz"
    if ! "$kexec_bin" -l "$vmlinuz" --initrd="$initrd" --append="$append"; then
        echo "HATA: kexec çekirdeği yükleyemedi (güvenli önyükleme etkin olabilir)."
        return 1
    fi
    echo "Bilgisayar hata ekranı ve kurtarma menüsüne yeniden başlatılıyor..."
    sync
    if command -v systemctl >/dev/null 2>&1 && systemctl kexec; then
        return 0
    fi
    "$kexec_bin" -e || {
        echo "HATA: kexec ile yeniden başlatma başarısız oldu."
        return 1
    }
    return 0
}

kurulu_hazirla() {
    if [ ! -x "$ISLEM" ]; then
        echo "HATA: Kurtarma işlem yardımcısı bulunamadı: $ISLEM"
        return 1
    fi
    if ! "$ISLEM" sonraki-kurtarma; then
        echo "HATA: GRUB'un sonraki açılış girdisi kurtarma menüsüne ayarlanamadı."
        return 1
    fi
    echo "Bilgisayar hata ekranı ve kurtarma menüsüne yeniden başlatılıyor..."
    sync
    systemctl reboot
    return 0
}

if canli_mod; then
    canli_hazirla
    exit $?
else
    kurulu_hazirla
    exit $?
fi
