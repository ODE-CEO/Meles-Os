#!/bin/bash

set -u

SCRIPT_PATH="$(readlink -f "$0")"
TITLE="Meles Paket Kurma ve Güncelleme Merkezi."

if [[ "${1:-}" == "--refresh-index" ||
    "${1:-}" == "--apply-upgrades" ||
    "${1:-}" == "--install-packages" ]]; then
    if [[ "$EUID" -ne 0 ]]; then
        printf 'Paket işlemleri yönetici yetkisi gerektirir.\n' >&2
        exit 1
    fi

    case "$1" in
        --refresh-index)
            apt-get update -qq
            exit $?
            ;;
        --apply-upgrades)
            apt-get update -qq || exit $?
            DEBIAN_FRONTEND=noninteractive apt-get \
                -o Dpkg::Options::=--force-confdef \
                -o Dpkg::Options::=--force-confold \
                upgrade -y
            exit $?
            ;;
        --install-packages)
            shift
            if [[ "$#" -eq 0 ]]; then
                printf 'Kurulacak paket seçilmedi.\n' >&2
                exit 2
            fi

            needs_i386=0
            for package in "$@"; do
                if [[ ! "$package" =~ ^[a-z0-9][a-z0-9+.-]*(:[a-z0-9]+)?$ ]]; then
                    printf 'Geçersiz paket adı: %s\n' "$package" >&2
                    exit 2
                fi
                case "$package" in
                    steam-installer|wine|wine32|wine64|wine32:i386)
                        needs_i386=1
                        ;;
                esac
            done

            if [[ "$needs_i386" -eq 1 ]] &&
                ! dpkg --print-foreign-architectures | grep -qx i386; then
                dpkg --add-architecture i386 || exit $?
            fi
            apt-get update -qq || exit $?
            DEBIAN_FRONTEND=noninteractive apt-get install -y -- "$@"
            exit $?
            ;;
    esac
fi

if ! command -v yad >/dev/null 2>&1; then
    printf 'Hata: YAD yüklü değil. Paket yükleyici olarak Synaptic kullanılabilir.\n' >&2
    exit 1
fi

run_privileged() {
    local mode="$1"
    local message="$2"
    shift 2

    local log_file status_file runner status
    log_file=$(mktemp)
    status_file=$(mktemp)

    if command -v pkexec >/dev/null 2>&1; then
        (
            pkexec env \
                DISPLAY="${DISPLAY:-}" \
                XAUTHORITY="${XAUTHORITY:-}" \
                DEBIAN_FRONTEND=noninteractive \
                /bin/bash "$SCRIPT_PATH" "$mode" "$@" >"$log_file" 2>&1
            printf '%s\n' "$?" >"$status_file"
        ) &
        runner=$!
    else
        yad --error --title="$TITLE" --center \
            --text="Grafiksel yönetici yetkilendirmesi (pkexec) bulunamadı."
        rm -f "$log_file" "$status_file"
        return 1
    fi

    (
        while [[ ! -s "$status_file" ]]; do
            printf '# %s\n' "$message"
            sleep 1
        done
        printf '100\n# İşlem tamamlandı.\n'
    ) | yad --progress --title="$TITLE" --center --width=480 \
        --pulsate --auto-close --no-buttons --text="$message"

    wait "$runner"
    status=$(cat "$status_file" 2>/dev/null || printf '1')
    if [[ "$status" != "0" ]]; then
        yad --text-info --title="Paket İşlemi Hatası" --center \
            --width=760 --height=500 --filename="$log_file" \
            --button="Kapat:0"
    else
        yad --info --title="$TITLE" --center \
            --text="Paket işlemi başarıyla tamamlandı."
    fi

    rm -f "$log_file" "$status_file"
    [[ "$status" == "0" ]]
}

while true; do
    UPGRADABLE=$(apt list --upgradable 2>/dev/null |
        sed '1d' | cut -d/ -f1 | sed '/^$/d')
    PACKAGE_COUNT=$(printf '%s\n' "$UPGRADABLE" | sed '/^$/d' | wc -l)
    if [[ "$PACKAGE_COUNT" -eq 0 ]]; then
        UPDATE_STATUS="Bekleyen paket güncellemesi görünmüyor."
    else
        UPDATE_STATUS="$PACKAGE_COUNT paket güncellemesi hazır."
    fi

    PACKAGE_ROWS=()
    while IFS='|' read -r package name category description; do
        [[ -n "$package" ]] || continue
        if dpkg-query -W -f='${db:Status-Status}' "$package" 2>/dev/null |
            grep -qx installed; then
            state="Kurulu"
        else
            state="Kurulu değil"
        fi
        PACKAGE_ROWS+=(
            FALSE "$name ($package)" "$category" "$package" \
                "$state — $description"
        )
    done <<'CATALOG'
libreoffice|LibreOffice|Ofis|Türkçe ofis belgeleri ve tablolar
libreoffice-l10n-tr|LibreOffice Türkçe|Ofis|Türkçe arayüz ve yazım denetimi
thunderbird|Thunderbird|Ofis|E-posta ve takvim
gimp|GIMP|Grafik|Fotoğraf ve görsel düzenleme
inkscape|Inkscape|Grafik|Vektör çizim ve tasarım
blender|Blender|Grafik|3B modelleme, animasyon ve görselleştirme
evince|Belge Görüntüleyici|Ofis|PDF ve belge okuma
geany|Geany|Yazılım|Hafif kod düzenleyici
git|Git|Yazılım|Sürüm kontrolü
build-essential|Derleme Araçları|Yazılım|C/C++ derleyici ve temel araçlar
python3-venv|Python Sanal Ortamları|Yazılım|Python projeleri için bağımsız ortamlar
python3-pip|Python Paket Yöneticisi|Yazılım|Python kitaplıklarını yönetin
filezilla|FileZilla|İnternet|FTP ve SFTP dosya aktarımı
chromium|Chromium|İnternet|Açık kaynaklı web tarayıcısı
vlc|VLC Medya Oynatıcı|Medya|Video ve müzik oynatıcı
obs-studio|OBS Studio|Medya|Ekran kaydı ve canlı yayın
audacity|Audacity|Medya|Ses kaydı ve düzenleme
steam-installer|Steam|Oyun|Steam oyun platformu
lutris|Lutris|Oyun|Oyun kütüphanesi ve çalıştırıcı
gamemode|GameMode|Oyun|Oyunlar için performans profili
mangohud|MangoHud|Oyun|Oyun içi performans göstergesi
wine|Wine|Oyun|Windows uygulama uyumluluk katmanı
winetricks|Winetricks|Oyun|Wine çalışma ortamı yardımcı aracı
gparted|Disk Bölümleyici|Sistem|Disk bölümlerini grafik arayüzle yönetin
timeshift|Timeshift|Sistem|Sistem anlık görüntülerini yönetin
synaptic|Synaptic|Sistem|Gelişmiş grafik paket yöneticisi
keepassxc|KeePassXC|Güvenlik|Çevrimdışı parola kasası
calibre|Calibre|Ofis|E-kitap arşivi ve okuyucu
handbrake|HandBrake|Medya|Video dönüştürme
CATALOG

    selection=$(yad --list --checklist --title="$TITLE" --center --width=1000 \
        --height=700 \
        --text="$UPDATE_STATUS\n\nKurmak istediklerinizi işaretleyin. Arama kutusuyla uygulama veya paket adı bulun. Kurulu paketler ayrıca belirtilir." \
        --column="Kur:CHK" \
        --column="Uygulama" \
        --column="Kategori" \
        --column="Paket" \
        --column="Durum ve açıklama" \
        --search-column=2 \
        --print-column=4 \
        --separator='|' \
        --button="Seçilen paketleri kur:10" \
        --button="Güncellemeleri uygula:20" \
        --button="Paket listesini yenile:30" \
        --button="Kapat:0" \
        -- "${PACKAGE_ROWS[@]}")
    result=$?

    case "$result" in
        10)
            selected_packages="$selection"
            if [[ -z "$selected_packages" ]]; then
                yad --warning --title="$TITLE" --center \
                    --text="Önce kurmak istediğiniz paketleri işaretleyin."
                continue
            fi
            IFS='|' read -r -a packages_to_install <<< "$selected_packages"
            run_privileged --install-packages \
                "${#packages_to_install[@]} paket kuruluyor..." \
                "${packages_to_install[@]}" || true
            ;;
        20)
            if [[ "$PACKAGE_COUNT" -eq 0 ]]; then
                run_privileged --refresh-index \
                    "Paket listeleri yenileniyor..." || true
                continue
            else
                yad --question --title="$TITLE" --center \
                    --text="$PACKAGE_COUNT paket güncellenecek. Devam edilsin?" \
                    --button="İptal:1" --button="Güncelle:0" || continue
            fi
            run_privileged --apply-upgrades \
                "Paket güncellemeleri indiriliyor ve kuruluyor..." || true
            ;;
        30)
            run_privileged --refresh-index \
                "APT paket listeleri yenileniyor..." || true
            ;;
        *)
            exit 0
            ;;
    esac
done
