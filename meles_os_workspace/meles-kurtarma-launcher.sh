#!/bin/bash
# ==============================================================================
# MELES AYARLAR VE KURTARMA MENÜSÜ BAŞLATICI
# Görsel C++/Qt5 kurtarma menüsünü tty1 üzerinde X11 ile açar. Görsel arayüz
# kullanılamazsa veya ayarlardan kapatıldıysa metin kurtarma menüsüne düşer.
# --bsod / MELES_KURTARMA_BSOD=1 / çekirdek komut satırında meles_bsod=1
# verilirse önce mor-mavi hata (BSOD) ekranı gösterilir, ardından Meles
# Ayarlar ve Kurtarma Menüsü açılır.
# ==============================================================================
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export LC_ALL=C.UTF-8
export TERM=linux

ISLEM="${MELES_KURTARMA_ISLEM:-/usr/local/sbin/meles-kurtarma-islem.sh}"
TEXT="${MELES_KURTARMA_METIN_BETIK:-/usr/local/sbin/meles-kurtarma.sh}"
UI="${MELES_KURTARMA_UI:-/usr/local/share/meles-kurtarma/meles-kurtarma-ui}"
XCLIENT="${MELES_KURTARMA_XCLIENT:-/usr/local/share/meles-kurtarma/meles-kurtarma-x.sh}"
SONUC="${MELES_KURTARMA_SONUC:-/run/meles-kurtarma-sonuc}"
BSOD_ISTEK="/var/lib/meles-kurtarma/bsod-istek"
export MELES_KURTARMA_ISLEM="$ISLEM"
export MELES_KURTARMA_UI="$UI"
export MELES_KURTARMA_SONUC="$SONUC"

HATA_MOD=0
BSOD_MOD=0
for arg in "$@"; do
    case "$arg" in
        --hata) HATA_MOD=1 ;;
        --bsod) BSOD_MOD=1; HATA_MOD=1 ;;
    esac
done
[ "${MELES_KURTARMA_HATA:-0}" = "1" ] && HATA_MOD=1
[ -n "${MELES_KURTARMA_BSOD:-}" ] && [ "${MELES_KURTARMA_BSOD}" != "0" ] && {
    BSOD_MOD=1
    HATA_MOD=1
}

# Kalıcı BSOD isteği (kernel panic / OOM / aşırı yük / test sonrası kurtarma)
if [ -f "$BSOD_ISTEK" ]; then
    while IFS='=' read -r _k _v || [ -n "$_k" ]; do
        [ -n "$_k" ] || continue
        case "$_k" in
            mesaj) [ -n "$_v" ] && export MELES_KURTARMA_BSOD_MESAJ="$_v" ;;
            kod) [ -n "$_v" ] && export MELES_KURTARMA_BSOD_KOD="$_v" ;;
            detay) [ -n "$_v" ] && export MELES_KURTARMA_BSOD_DETAY="$_v" ;;
            sure) [ -n "$_v" ] && export MELES_KURTARMA_BSOD_SURESI="$_v" ;;
            rapor)
                if [ -n "$_v" ]; then
                    if [ -f "$_v" ]; then
                        export MELES_KURTARMA_HATA_RAPORU="$_v"
                        mkdir -p /run 2>/dev/null || true
                        cp -f "$_v" /run/meles-kurtarma-hata.txt 2>/dev/null || true
                    fi
                fi
                ;;
        esac
    done < "$BSOD_ISTEK"
    rm -f "$BSOD_ISTEK" 2>/dev/null || true
    BSOD_MOD=1
    HATA_MOD=1
fi

# Test veya kexec ile çekirdek komut satırından BSOD isteği.
if grep -qw 'meles_bsod=1' /proc/cmdline 2>/dev/null; then
    BSOD_MOD=1
    HATA_MOD=1
    if [ -z "${MELES_KURTARMA_BSOD_MESAJ:-}" ]; then
        export MELES_KURTARMA_BSOD_MESAJ="Bilgisayarınızda bir hata oluştu. Kurtarma Menüsü Test uygulaması hata ekranını başlattı."
    fi
    if [ -z "${MELES_KURTARMA_BSOD_KOD:-}" ]; then
        export MELES_KURTARMA_BSOD_KOD="MELES_TEST_HATASI"
    fi
    if [ -z "${MELES_KURTARMA_BSOD_DETAY:-}" ]; then
        export MELES_KURTARMA_BSOD_DETAY="Hata: Kurtarma Menüsü Test uygulaması çalıştırıldı.
Ayrıntı: Bu ekran bir hata benzetimidir; ardından Meles Ayarlar ve Kurtarma Menüsü açılır."
    fi
fi

if [ "$BSOD_MOD" = "1" ]; then
    export MELES_KURTARMA_BSOD=1
    export MELES_KURTARMA_HATA=1
    if [ -z "${MELES_KURTARMA_BSOD_MESAJ:-}" ]; then
        export MELES_KURTARMA_BSOD_MESAJ="Bilgisayarınızda bir hata oluştu. Kurtarma menüsüne yönlendirildiniz."
    fi
    if [ -z "${MELES_KURTARMA_BSOD_KOD:-}" ]; then
        export MELES_KURTARMA_BSOD_KOD="MELES_SISTEM_HATASI"
    fi
elif [ "$HATA_MOD" = "1" ]; then
    export MELES_KURTARMA_BSOD=0
    export MELES_KURTARMA_HATA=1
else
    export MELES_KURTARMA_BSOD=0
    export MELES_KURTARMA_HATA=0
fi

GRAFIK=1
if [ -x "$ISLEM" ]; then
    while IFS= read -r satir; do
        k=${satir%%=*}
        v=${satir#*=}
        case "$k" in
            grafik) GRAFIK="$v" ;;
        esac
    done < <("$ISLEM" ayar-oku 2>/dev/null || true)
fi

metin_menu() {
    if [ -x "$TEXT" ]; then
        exec "$TEXT"
    fi
    echo "Metin kurtarma menüsü bulunamadı: $TEXT" >&2
    echo "Kurtarma kabuğu açılıyor..."
    exec /bin/bash --login
}

gorsel_uygun() {
    if [ "$GRAFIK" = "0" ]; then
        echo "Görsel kurtarma menüsü ayarlardan kapatılmış; metin menüsü açılıyor..."
        sleep 1
        return 1
    fi
    if [ "${MELES_KURTARMA_METIN:-0}" = "1" ]; then
        return 1
    fi
    if [ ! -x "$UI" ] || [ ! -x "$XCLIENT" ]; then
        echo "Görsel kurtarma menüsü dosyaları bulunamadı veya çalıştırılabilir değil."
        echo "  Arayüz: $UI"
        echo "  X11 istemcisi: $XCLIENT"
        return 1
    fi
    return 0
}

# Masaüstü oturumu açıkken doğrudan mevcut X11 ekranında çalıştırma.
# Watchdog/test betikleri DISPLAY ve XAUTHORITY'yi ayarlayıp bu kipi kullanır.
if [ "${MELES_KURTARMA_EKRAN_DOGRUDAN:-0}" = "1" ] && [ -n "${DISPLAY:-}" ]; then
    if [ "$GRAFIK" != "0" ] && [ -x "$UI" ]; then
        mkdir -p "$(dirname "$SONUC")" 2>/dev/null || true
        rm -f "$SONUC" 2>/dev/null || true
        export QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-xcb}"
        export QT_XCB_GL_INTEGRATION=none
        export QT_STYLE_OVERRIDE=Fusion
        export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/meles-kurtarma}"
        mkdir -p "$XDG_RUNTIME_DIR" 2>/dev/null || true
        chmod 700 "$XDG_RUNTIME_DIR" 2>/dev/null || true
        if [ "$BSOD_MOD" = "1" ]; then
            echo "Bilgisayarınızda bir hata oluştu. Hata ekranı açılıyor..."
        else
            echo "Meles Ayarlar ve Kurtarma Menüsü açılıyor..."
        fi
        ui_rc=0
        "$UI" "$@" || ui_rc=$?
        sonuc_degeri=""
        [ -f "$SONUC" ] && sonuc_degeri=$(cat "$SONUC" 2>/dev/null || true)
        case "$sonuc_degeri" in
            tamam) exit 0 ;;
            metin) metin_menu ;;
            *)
                if [ "$BSOD_MOD" = "1" ] && [ "$ui_rc" -ne 0 ]; then
                    echo "Görsel hata ekranı beklenmedik biçimde kapandı (çıkış kodu: $ui_rc)." >&2
                fi
                exit "$ui_rc"
                ;;
        esac
    fi
    if [ "$BSOD_MOD" = "1" ]; then
        echo "Bilgisayarınızda bir hata oluştu. Görsel hata ekranı açılamadı."
    fi
fi

# systemd servisi tty1 sağlar; elle çalıştırılırsa tty1'e bağlan.
if [ ! -t 0 ] || [ ! -t 1 ]; then
    if [ -c /dev/tty1 ]; then
        exec </dev/tty1 >/dev/tty1 2>&1
    fi
fi

if ! gorsel_uygun; then
    metin_menu
fi
if ! command -v xinit >/dev/null 2>&1; then
    echo "xinit bulunamadı; görsel kurtarma menüsü açılamıyor."
    metin_menu
fi
if [ ! -c /dev/tty1 ]; then
    echo "/dev/tty1 bulunamadı; görsel kurtarma menüsü açılamıyor."
    metin_menu
fi

# Kullanılabilir ilk X ekranını seç.
DISP=":0"
for n in 0 1 2 3 4 5; do
    if [ ! -e "/tmp/.X11-unix/X$n" ]; then
        DISP=":$n"
        break
    fi
done

# Bulunduğumuz sanal terminali kullan (recovery servisinde tty1).
VT="${MELES_KURTARMA_VT:-vt1}"
TTY_ADI=$(tty 2>/dev/null || true)
case "$TTY_ADI" in
    /dev/tty[0-9]*) VT="vt${TTY_ADI#/dev/tty}" ;;
esac

mkdir -p "$(dirname "$SONUC")" 2>/dev/null || true
rm -f "$SONUC" 2>/dev/null || true
mkdir -p /run/meles-kurtarma 2>/dev/null || true
chmod 700 /run/meles-kurtarma 2>/dev/null || true

if [ "$BSOD_MOD" = "1" ]; then
    echo "Bilgisayarınızda bir hata oluştu. Hata ekranı açılıyor..."
elif [ "$HATA_MOD" = "1" ]; then
    echo "Bilgisayarınızda bir hata oluştu. Kurtarma menüsü açılıyor..."
else
    echo "Meles Ayarlar ve Kurtarma Menüsü açılıyor..."
fi

xinit "$XCLIENT" -- "$DISP" "$VT" -nolisten tcp
XINIT_RC=$?

SONUC_DEGERI=$(cat "$SONUC" 2>/dev/null || true)
case "$SONUC_DEGERI" in
    tamam)
        exit 0
        ;;
    metin)
        metin_menu
        ;;
    *)
        echo
        echo "Görsel kurtarma menüsü başlatılamadı veya beklenmedik biçimde kapandı (xinit çıkış kodu: $XINIT_RC)."
        echo "Metin kurtarma menüsü açılıyor..."
        sleep 2
        metin_menu
        ;;
esac
