#!/bin/bash
# ==============================================================================
# MELES OS: KARŞILAMA VE BAŞLANGIÇ MERKEZİ (FULL INTEGRATED EDITION)
# Standart: Saf Bash + YAD/GTK3 | Tam Koyu Mod & Eksiksiz Entegrasyon
# ==============================================================================

# shc ile ELF'e derlenmiş betiklerde BASH_SOURCE güvenilir olmayabilir.
# Önce betiğin gerçek dizinini, olmazsa standart Meles kurulum dizinini kullan.
_meles_bul_dizin() {
    local hedef="$1" aday src="${BASH_SOURCE[0]:-}"
    if [ -n "$src" ] && [ -f "$src" ]; then
        aday="$(cd "$(dirname "$src")" && pwd)"
        [ -f "$aday/$hedef" ] && { printf '%s\n' "$aday"; return 0; }
    fi
    if [ -n "${0:-}" ] && [ -f "$0" ]; then
        aday="$(cd "$(dirname "$0")" && pwd)"
        [ -f "$aday/$hedef" ] && { printf '%s\n' "$aday"; return 0; }
    fi
    for aday in "/usr/local/share/meles_karsilama" "$HOME/.local/share/meles_karsilama"; do
        [ -f "$aday/$hedef" ] && { printf '%s\n' "$aday"; return 0; }
    done
    if [ -n "$src" ] && [ -f "$src" ]; then
        (cd "$(dirname "$src")" && pwd)
    elif [ -n "${0:-}" ] && [ -f "$0" ]; then
        (cd "$(dirname "$0")" && pwd)
    else
        printf '%s\n' "/usr/local/share/meles_karsilama"
    fi
}
SCRIPT_DIR="$(_meles_bul_dizin "meles_karsilama_ui.py")"
BELGELER_DIR="$SCRIPT_DIR/belgeler"
AUTOSTART_DIR="$HOME/.config/autostart"
AUTOSTART_FILE="$AUTOSTART_DIR/meles-karsilama.desktop"
ILK_ACILIS=false

ILK_ACILIS_FLAG="$HOME/.config/meles-karsilama-goruldu"
if [ "${1:-}" == "--first-run" ]; then
    ILK_ACILIS=true
    # Karşılama ekranı yalnızca ilk oturumda bir kez açılır; sonraki oturumlarda
    # autostart çalıştırsa bile hemen çıkar ve kullanıcı autostart girdisini temizler.
    if [ -f "$ILK_ACILIS_FLAG" ]; then
        rm -f "$AUTOSTART_FILE"
        exit 0
    fi
    mkdir -p "$(dirname "$ILK_ACILIS_FLAG")"
    : > "$ILK_ACILIS_FLAG"
    rm -f "$AUTOSTART_FILE"
fi

# ------------------------------------------------------------------------------
# 1. ENTEGRE AKSİYONLAR VE BUTON ÇAĞRICILARI
# ------------------------------------------------------------------------------

# Akıllı Belge Açıcı (Türkçe karakter ve soru işareti toleranslı)
belge_ac() {
    local hedef="$1"
    local desen="$2"
    if [ -f "$hedef" ]; then
        xdg-open "$hedef" 2>/dev/null &
    else
        local alternatif=$(ls "$BELGELER_DIR"/$desen 2>/dev/null | head -n 1)
        if [ -n "$alternatif" ] && [ -f "$alternatif" ]; then
            xdg-open "$alternatif" 2>/dev/null &
        else
            yad --warning --title="Belge Bulunamadı" \
                --text="Belge dosyası tespit edilemedi:\n$hedef\n\nLütfen 'belgeler' klasörünü kontrol edin." \
                --center --button="Tamam:0"
        fi
    fi
}

# [ 1 ] Meles OS Nedir? Belgesi
if [ "$1" == "--act-1" ]; then
    belge_ac "$BELGELER_DIR/Melesnedir?.odt" "*Melesnedir*"
    exit 0

# [ 2 ] Kullanım Kılavuzu Belgesi
elif [ "$1" == "--act-2" ]; then
    belge_ac "$BELGELER_DIR/Kılavuz.odt" "*K*lavuz*"
    exit 0

# [ 13 ] Linux ve Meles Belgesi (uzun rehber)
elif [ "$1" == "--act-linux" ]; then
    belge_ac "$BELGELER_DIR/Linux_ve_Meles.md" "*Linux*Meles*"
    exit 0

# [ 3 ] GitHub Deposu
elif [ "$1" == "--act-3" ]; then
    xdg-open "https://github.com/ODE-CEO/Meles-Os" 2>/dev/null &
    exit 0

# [ 4 ] Meles Araçlar Merkezi
elif [ "$1" == "--act-4" ]; then
    if command -v meles-araclar &>/dev/null; then
        meles-araclar &
    elif [ -x "$SCRIPT_DIR/meles_araclar.sh" ]; then
        "$SCRIPT_DIR/meles_araclar.sh" &
    else
        yad --error --title="Meles Araçlar" \
            --text="Meles Araçlar Merkezi bulunamadı." --center
    fi
    exit 0

# [ 5 ] Özelleştirme ve İnce Ayar
elif [ "$1" == "--act-5" ]; then
    if command -v meles-ince-ayar &>/dev/null; then
        meles-ince-ayar &
    elif [ -x "$SCRIPT_DIR/meles_ince_ayar.sh" ]; then
        "$SCRIPT_DIR/meles_ince_ayar.sh" &
    else
        yad --error --title="Meles İnce Ayar" \
            --text="İnce Ayar uygulaması bulunamadı." --center
    fi
    exit 0

# [ 6 ] Discord Topluluğu
elif [ "$1" == "--act-6" ]; then
    xdg-open "https://discord.gg" 2>/dev/null &
    exit 0

# [ 7 ] Tanıtım Videoları
elif [ "$1" == "--act-7" ]; then
    xdg-open "https://youtube.com" 2>/dev/null &
    exit 0

# [ 8 ] Katkıda Bulunun (Destek Belgesi)
elif [ "$1" == "--act-8" ]; then
    belge_ac "$BELGELER_DIR/destek.odt" "*destek*"
    exit 0

# [ 9 ] Uygulamalar Kurun (Mağaza & Paket Yöneticisi)
elif [ "$1" == "--act-9" ]; then
    PAKET_MERKEZI="/usr/local/bin/meles-hizli-yukleyici.sh"
    if [ -x "$PAKET_MERKEZI" ]; then
        "$PAKET_MERKEZI" &
    elif command -v synaptic-pkexec &>/dev/null; then
        synaptic-pkexec &
    else
        yad --error --title="Meles Paket Merkezi" \
            --text="Grafik paket yöneticisi bulunamadı. Synaptic paketinin kurulu olduğunu doğrulayın." \
            --center
    fi
    exit 0

# [ 10 ] İşletim Sistemi Turu (PyQt5 sistem turu; tüm Meles uygulamalarını anlatır)
elif [ "$1" == "--act-10" ]; then
    if [ -f "$SCRIPT_DIR/meles_tur_ui.py" ] && python3 -c "import PyQt5" >/dev/null 2>&1; then
        python3 "$SCRIPT_DIR/meles_tur_ui.py" &
    elif [ -x "$SCRIPT_DIR/meles_tur.sh" ]; then
        "$SCRIPT_DIR/meles_tur.sh" &
    else
        yad --info --text="Meles OS Turu başlatılıyor..." --center --timeout=2 --no-buttons
    fi
    exit 0

# [ 11 ] Meles Merkez
elif [ "$1" == "--act-merkez" ]; then
    if [ -x /usr/local/bin/meles_merkez.py ]; then
        if file /usr/local/bin/meles_merkez.py 2>/dev/null | grep -qi 'ELF'; then
            /usr/local/bin/meles_merkez.py &
        else
            python3 /usr/local/bin/meles_merkez.py &
        fi
    else
        yad --error --title="Meles Merkez" \
            --text="Meles Merkez uygulaması bulunamadı." --center
    fi
    exit 0

# [ 12 ] Telefon Bağlantısı (KDE Connect / GSConnect)
elif [ "$1" == "--act-telefon" ]; then
    if [ -x /usr/local/bin/meles-telefon ]; then
        /usr/local/bin/meles-telefon &
    elif command -v kdeconnect-app &>/dev/null; then
        kdeconnect-app &
    else
        yad --info --title="Telefon Bağlantısı" \
            --text="KDE Connect veya GSConnect kurulu değil.\nMeles Paket Merkezi'nden kurabilirsiniz." --center
    fi
    exit 0

# Hakkında Penceresi
elif [ "$1" == "--act-hakkinda" ]; then
    yad --about --title="Meles OS Hakkında" \
        --name="Meles OS" \
        --version="26S03" \
        --comments="Debian Tabanlı Modern, Hafif ve Güçlü İşletim Sistemi Dağıtımı" \
        --copyright="© 2026 Meles OS Ekibi" \
        --website="https://github.com/ODE-CEO/Meles-Os" \
        --center
    exit 0
fi

# ------------------------------------------------------------------------------
# 2. MODERN PyQt5 KARŞILAMA MERKEZİ (VARSAYILAN)
# ------------------------------------------------------------------------------
if [ -f "$SCRIPT_DIR/meles_karsilama_ui.py" ]; then
    if [ -x "$SCRIPT_DIR/meles_karsilama_ui.py" ] && file "$SCRIPT_DIR/meles_karsilama_ui.py" 2>/dev/null | grep -qi 'ELF'; then
        exec "$SCRIPT_DIR/meles_karsilama_ui.py" "$@"
    elif command -v python3 >/dev/null 2>&1 && python3 -c "import PyQt5" >/dev/null 2>&1; then
        exec python3 "$SCRIPT_DIR/meles_karsilama_ui.py" "$@"
    fi
fi

# ------------------------------------------------------------------------------
# 3. ÇİFT SEKME VE SİMETRİK YAD YERLEŞİMİ (1-5 SOL, 6-10 SAĞ)
# ------------------------------------------------------------------------------
KEY=$RANDOM

# SEKME 1: HOŞ GELDİNİZ (ORTALANMIŞ M LOGOSU VE DENGELİ SÜTUNLAR)
yad --plug=$KEY --tabnum=1 --form --columns=2 \
    --text="<span font='32' weight='heavy' color='#38bdf8'><b>        M</b></span>\n<span font='14' weight='bold' color='#f1f5f9'><b>             MELES OS BAŞLANGIÇ MERKEZİ</b></span>\n<span font='10' color='#94a3b8'>       Sisteminizi yapılandırmak, belgeleri incelemek veya araçları açmak için seçin:</span>\n" \
    --field="  [ 1 ]  Meles OS Nedir?:FBTN" "\"$0\" --act-1" \
    --field="  [ 2 ]  Kullanım Kılavuzu:FBTN" "\"$0\" --act-2" \
    --field="  [ 3 ]  GitHub Adresi:FBTN" "\"$0\" --act-3" \
    --field="  [ 4 ]  Meles Araçları:FBTN" "\"$0\" --act-4" \
    --field="  [ 5 ]  Tema ve Özelleştirme:FBTN" "\"$0\" --act-5" \
    --field="":LBL "" \
    --field="  [ 6 ]  Discord Topluluğu:FBTN" "\"$0\" --act-6" \
    --field="  [ 7 ]  Tanıtım Videoları:FBTN" "\"$0\" --act-7" \
    --field="  [ 8 ]  Katkıda Bulunun:FBTN" "\"$0\" --act-8" \
    --field="  [ 9 ]  Uygulamalar ve Paket Kurma:FBTN" "\"$0\" --act-9" \
    --field="  [ 10 ] Sistem Turu (Tüm Meles Uygulamaları):FBTN" "\"$0\" --act-10" \
    --field="  [ 11 ] Meles Merkez'e Git:FBTN" "\"$0\" --act-merkez" \
    --field="  [ 12 ] Telefon Bağlantısı (KDE Connect):FBTN" "\"$0\" --act-telefon" \
    --field="  [ 13 ] Linux ve Meles Belgesi:FBTN" "\"$0\" --act-linux" \
    >/dev/null 2>&1 &

# SEKME 2: SİSTEM HAKKINDA BİLGİ
KERNEL_VER=$(uname -r)
ARCH_VER=$(uname -m)
UPTIME_VAL=$(uptime -p 2>/dev/null || echo "Bilinmiyor")

yad --plug=$KEY --tabnum=2 --form \
    --text="<span font='32' weight='heavy' color='#38bdf8'><b>        M</b></span>\n<span font='14' weight='bold' color='#f1f5f9'><b>             SİSTEM VE MİMARİ BİLGİSİ</b></span>\n<span font='10' color='#94a3b8'>       Meles OS çekirdek ve donanım özeti:</span>\n" \
    --field="İşletim Sistemi:":RO "Meles OS" \
    --field="Sürüm / Kod Adı:":RO "26S03" \
    --field="Taban Altyapı:":RO "Debian GNU/Linux" \
    --field="Sistem Mimarisi:":RO "$ARCH_VER" \
    --field="Linux Çekirdeği:":RO "$KERNEL_VER" \
    --field="Çalışma Süresi:":RO "$UPTIME_VAL" \
    --field="Meles Proje Detayları:FBTN" "\"$0\" --act-hakkinda" \
    &

# ------------------------------------------------------------------------------
# 4. ANA PENCERE MOTORU (TAM KOYU MOD)
# ------------------------------------------------------------------------------
yad --notebook --key=$KEY --tab-pos=top \
    --title="Meles OS Karşılama Merkezi" \
    --width=760 --height=530 --center \
    --tab="Hoş Geldiniz" \
    --tab="Hakkında" \
    --button="Hakkında:2" \
    --button="Kapat:0"

RET_CODE=$?

if [ $RET_CODE -eq 2 ]; then
    "$0" --act-hakkinda &
fi

# İlk oturum karşılama bayrağı yukarıda işlendi; autostart dosyası silinir.
# Meles Merkez veya menüdeki "Meles Karşılama" kısayolu her zaman açılabilir.

exit 0
