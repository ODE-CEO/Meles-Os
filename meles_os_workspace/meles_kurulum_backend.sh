#!/bin/bash
# ==============================================================================
# MELES OS KURULUM - ARKA PLAN KURULUM MOTORU
# Canlı ISO (filesystem.squashfs) ortamında gerçek disk kurulumu yapar.
# ==============================================================================

set -euo pipefail

MODE="${1:-}"
if [ "$MODE" != "--install" ]; then
    echo "Kullanım: $0 --install <disk> <kullanici> <sifre_b64> <hostname> <autologin> <sistem_turu> <paketler_csv> <surucu_kur> <timezone> <keymap> <dconf_dump_file> <masaustu:gnome|xfce|kde|macos|flutbox> <dil:kodu> [meles_kaldir_csv]" >&2
    exit 1
fi

DISK="${2:-}"
USERNAME="${3:-meles}"
PASS_B64="${4:-}"
HOSTNAME_NEW="${5:-meles-pc}"
AUTOLOGIN="${6:-1}"
SYSTEM_TYPE="${7:-Masaüstü}"
PACKAGES_CSV="${8:-}"
INSTALL_DRIVERS="${9:-0}"
TIMEZONE="${10:-Europe/Istanbul}"
KEYMAP="${11:-tr}"
DCONF_DUMP="${12:-}"
DESKTOP="${13:-gnome}"
case "$DESKTOP" in
    gnome|xfce|kde|macos|flutbox) ;;
    *) DESKTOP="gnome" ;;
esac
LANG_CODE="${14:-tr}"
# Kurulum sırasında hedef sisteme kurulmaması istenen Meles uygulama kimlikleri
# (virgülle ayrılmış, ör. "meles-turbo,meles-suite"). Boşsa tümü kurulu kalır.
MELES_KALDIR_CSV="${15:-}"
case "$LANG_CODE" in
    tr) LOCALE="tr_TR.UTF-8"; LANG_NAME="tr_TR:tr" ;;
    en) LOCALE="en_US.UTF-8"; LANG_NAME="en_US:en" ;;
    de) LOCALE="de_DE.UTF-8"; LANG_NAME="de_DE:de" ;;
    fr) LOCALE="fr_FR.UTF-8"; LANG_NAME="fr_FR:fr" ;;
    es) LOCALE="es_ES.UTF-8"; LANG_NAME="es_ES:es" ;;
    ar) LOCALE="ar_SA.UTF-8"; LANG_NAME="ar_SA:ar" ;;
    pt) LOCALE="pt_BR.UTF-8"; LANG_NAME="pt_BR:pt" ;;
    it) LOCALE="it_IT.UTF-8"; LANG_NAME="it_IT:it" ;;
    ru) LOCALE="ru_RU.UTF-8"; LANG_NAME="ru_RU:ru" ;;
    nl) LOCALE="nl_NL.UTF-8"; LANG_NAME="nl_NL:nl" ;;
    pl) LOCALE="pl_PL.UTF-8"; LANG_NAME="pl_PL:pl" ;;
    sv) LOCALE="sv_SE.UTF-8"; LANG_NAME="sv_SE:sv" ;;
    el) LOCALE="el_GR.UTF-8"; LANG_NAME="el_GR:el" ;;
    ja) LOCALE="ja_JP.UTF-8"; LANG_NAME="ja_JP:ja" ;;
    ko) LOCALE="ko_KR.UTF-8"; LANG_NAME="ko_KR:ko" ;;
    zh) LOCALE="zh_CN.UTF-8"; LANG_NAME="zh_CN:zh" ;;
    hi) LOCALE="hi_IN.UTF-8"; LANG_NAME="hi_IN:hi" ;;
    uk) LOCALE="uk_UA.UTF-8"; LANG_NAME="uk_UA:uk" ;;
    fa) LOCALE="fa_IR.UTF-8"; LANG_NAME="fa_IR:fa" ;;
    id) LOCALE="id_ID.UTF-8"; LANG_NAME="id_ID:id" ;;
    *) LANG_CODE="tr"; LOCALE="tr_TR.UTF-8"; LANG_NAME="tr_TR:tr" ;;
esac
TARGET="/mnt/meles_target"
POLICY_RC="$TARGET/usr/sbin/policy-rc.d"

# ------------------------------------------------------------------------------
# Kalıcı kurulum günlüğü
# Arayüz yalnızca son satırları gösterir; sorun çıktığında tam günlük hem canlı
# sistemde hem de kurulan sistemde /var/log/meles-kurulum.log olarak kalır.
# ------------------------------------------------------------------------------
LOG_FILE="/var/log/meles-kurulum.log"
if ! { mkdir -p /var/log && : > "$LOG_FILE"; } 2>/dev/null; then
    LOG_FILE="/tmp/meles-kurulum.log"
    { : > "$LOG_FILE"; } 2>/dev/null || LOG_FILE=""
fi
if [ -n "$LOG_FILE" ]; then
    exec > >(tee -a "$LOG_FILE" 2>/dev/null || true) 2>&1
    echo "==== Meles OS Kurulum günlüğü: $(date '+%Y-%m-%d %H:%M:%S') ===="
    echo "BILGI: Kurulum günlüğü: $LOG_FILE"
fi

# ------------------------------------------------------------------------------
# Argüman doğrulama (chroot içine gömülen değerler ve paket adları için)
# Türkçe yerel ayarda [A-Za-z] aralıkları I/İ sıralamasından etkilenebileceği
# için doğrulama sırasında LC_COLLATE=C / LC_CTYPE=C kullanılır.
# ------------------------------------------------------------------------------
_OLD_LC_ALL="${LC_ALL:-}"
export LC_ALL=C
if ! [[ "$USERNAME" =~ ^[a-z_][a-z0-9_-]{0,30}$ ]]; then
    echo "ERROR: Geçersiz kullanıcı adı: '$USERNAME'. Küçük harf, rakam, '-' ve '_' kullanın." >&2
    exit 14
fi
if ! [[ "$HOSTNAME_NEW" =~ ^[A-Za-z0-9][A-Za-z0-9-]{0,62}$ ]]; then
    echo "ERROR: Geçersiz bilgisayar adı: '$HOSTNAME_NEW'." >&2
    exit 14
fi
if ! [[ "$TIMEZONE" =~ ^[A-Za-z0-9_+-][A-Za-z0-9_+.-]*(/[A-Za-z0-9_+-][A-Za-z0-9_+.-]*)*$ ]] \
   || [ ! -f "/usr/share/zoneinfo/$TIMEZONE" ]; then
    echo "ERROR: Geçersiz saat dilimi: '$TIMEZONE'." >&2
    exit 14
fi
if ! [[ "$KEYMAP" =~ ^[A-Za-z0-9_-]+$ ]]; then
    echo "ERROR: Geçersiz klavye düzeni: '$KEYMAP'." >&2
    exit 14
fi
if [ -n "$PACKAGES_CSV" ]; then
    # Hem virgülle hem boşlukla ayrılmış paket listelerini tekil adlara böl
    IFS=',' read -r -a _meles_groups <<< "$PACKAGES_CSV"
    for _group in "${_meles_groups[@]}"; do
        for _pkg in $_group; do
            [ -n "$_pkg" ] || continue
            if [[ "$_pkg" == flatpak:* ]]; then
                _app="${_pkg#flatpak:}"
                if ! [[ "$_app" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; then
                    echo "ERROR: Geçersiz Flatpak uygulama kimliği: '$_pkg'." >&2
                    exit 14
                fi
            elif ! [[ "$_pkg" =~ ^[a-z0-9][a-z0-9+.-]*(:[a-z0-9]+)?$ ]]; then
                echo "ERROR: Geçersiz paket adı: '$_pkg'." >&2
                exit 14
            fi
        done
    done
    unset _meles_groups _group _pkg _app
fi
if [ -n "$MELES_KALDIR_CSV" ]; then
    IFS=',' read -r -a _meles_kaldir_ids <<< "$MELES_KALDIR_CSV"
    for _app_id in "${_meles_kaldir_ids[@]}"; do
        [ -n "$_app_id" ] || continue
        if ! [[ "$_app_id" =~ ^[a-z0-9-]+$ ]]; then
            echo "ERROR: Geçersiz Meles uygulama kimliği: '$_app_id'." >&2
            exit 14
        fi
    done
    unset _meles_kaldir_ids _app_id
fi
if [ -n "$_OLD_LC_ALL" ]; then
    export LC_ALL="$_OLD_LC_ALL"
else
    unset LC_ALL
fi
unset _OLD_LC_ALL

PASS_B64_CLEAN=$(printf '%s' "$PASS_B64" | tr -d '[:space:]')
# Sondaki nöbetçi karakter, komut ikamesinin parola sonundaki satır sonlarını
# sessizce kırpmasını engeller; böylece CR/LF her konumda reddedilir.
_DECODED_B64="$(printf '%s' "$PASS_B64_CLEAN" | base64 -d 2>/dev/null; printf x)"
PASSWORD="${_DECODED_B64%x}"
unset _DECODED_B64
if [[ "$PASSWORD" == *$'\n'* ]] || [[ "$PASSWORD" == *$'\r'* ]]; then
    echo "ERROR: Parola satır sonu veya satır başı karakteri içeremez." >&2
    exit 14
fi
[ -n "$PASSWORD" ] || PASSWORD="meles"

find_live_squashfs() {
    # Explicit override is useful for testing and unusual remaster layouts.
    if [ -n "${MELES_SQUASHFS:-}" ] && [ -f "$MELES_SQUASHFS" ]; then
        printf '%s\n' "$MELES_SQUASHFS"
        return 0
    fi

    for candidate in \
        /run/live/medium/live/filesystem.squashfs \
        /lib/live/mount/medium/live/filesystem.squashfs \
        /usr/lib/live/mount/medium/live/filesystem.squashfs \
        /run/live/rootfs/filesystem.squashfs \
        /lib/live/mount/rootfs/filesystem.squashfs \
        /usr/lib/live/mount/rootfs/filesystem.squashfs \
        /live/medium/live/filesystem.squashfs \
        /cdrom/live/filesystem.squashfs \
        /media/cdrom/live/filesystem.squashfs; do
        if [ -f "$candidate" ]; then
            printf '%s\n' "$candidate"
            return 0
        fi
    done

    # Inspect every live/ISO mount point.  live-boot has used both
    # /run/live/... and /lib/live/mount/... layouts over time.
    while IFS= read -r mp; do
        [ -n "$mp" ] || continue
        for rel in live/filesystem.squashfs filesystem.squashfs \
                   casper/filesystem.squashfs LiveOS/filesystem.squashfs; do
            if [ -f "$mp/$rel" ]; then
                printf '%s\n' "$mp/$rel"
                return 0
            fi
        done
    done < <(awk '$2 ~ /^\/(run\/live|lib\/live|usr\/lib\/live|cdrom|media)/ { gsub(/\\040/, " ", $2); print $2 }' /proc/mounts 2>/dev/null || true)

    # Last resort for remastered media with a non-standard mount name.
    for root in /run/live /lib/live/mount /usr/lib/live/mount /cdrom /media; do
        [ -d "$root" ] || continue
        found=$(timeout 5 find "$root" -maxdepth 5 -type f -name filesystem.squashfs 2>/dev/null | head -n 1 || true)
        if [ -n "$found" ] && [ -f "$found" ]; then
            printf '%s\n' "$found"
            return 0
        fi
    done
    return 0
}

SQUASHFS="$(find_live_squashfs)"

# Canlı ortamın bulunduğu fiziksel diski bul (loop/ISO dosyası dahil).
live_medium_disk() {
    local src="$1" disk back file_src
    disk="$(lsblk -s -n -l -o NAME,TYPE "$src" 2>/dev/null | awk '$2=="disk" {print "/dev/"$1; exit}')"
    if [ -z "$disk" ] && [[ "$src" == /dev/loop* ]]; then
        back="$(losetup -n -O BACK-FILE "$src" 2>/dev/null || true)"
        if [ -n "$back" ] && [ -e "$back" ]; then
            file_src="$(df --output=source "$back" 2>/dev/null | tail -n 1 | tr -d '[:space:]')"
            if [ -n "$file_src" ] && [ -b "$file_src" ]; then
                disk="$(lsblk -s -n -l -o NAME,TYPE "$file_src" 2>/dev/null | awk '$2=="disk" {print "/dev/"$1; exit}')"
            fi
        fi
    fi
    printf '%s\n' "$disk"
}

log_pct() {
    local pct="$1"
    local msg="$2"
    printf 'PROGRESS:%s:%s\n' "$pct" "$msg"
}

unmount_target_tree() {
    local mp
    while IFS= read -r mp; do
        [ -n "$mp" ] || continue
        umount "$mp" 2>/dev/null || umount -l "$mp" 2>/dev/null || umount -lf "$mp" 2>/dev/null || true
    done < <(awk -v t="$TARGET" '$2 ~ "^"t"/" { gsub(/\\040/, " ", $2); print $2 }' /proc/mounts 2>/dev/null | LC_ALL=C sort -r || true)

    for mp in "$TARGET/sys/firmware/efi/efivars" "$TARGET/dev/shm" "$TARGET/dev/pts" \
              "$TARGET/dev" "$TARGET/proc" "$TARGET/sys" "$TARGET/run" \
              "$TARGET/boot/efi" "$TARGET"; do
        if mountpoint -q "$mp" 2>/dev/null || grep -qsF " $mp " /proc/mounts; then
            umount "$mp" 2>/dev/null || umount -l "$mp" 2>/dev/null || umount -lf "$mp" 2>/dev/null || true
        fi
    done
}

cleanup() {
    set +e
    if [ -f "${POLICY_RC}.meles-backup" ]; then
        mv -f "${POLICY_RC}.meles-backup" "$POLICY_RC" 2>/dev/null || true
    elif [ -f "$POLICY_RC" ]; then
        rm -f "$POLICY_RC" 2>/dev/null || true
    fi
    unmount_target_tree
}

on_exit() {
    local rc=$?
    trap - EXIT
    set +e
    cleanup
    exit "$rc"
}
trap on_exit EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

# Önceki başarısız kurulum denemesinden kalan bağları temizle.
# unmount_target_tree tüm komutları kendi içinde hata güvenli çalıştırdığı için
# burada set +e kullanılmaz; errexit ana kurulum boyunca etkin kalmalıdır.
preclean_stale_mounts() {
    unmount_target_tree
}
preclean_stale_mounts

if [ -z "$SQUASHFS" ]; then
    echo "ERROR: Canlı sistem görüntüsü (filesystem.squashfs) bulunamadı. Gerçek kurulum yalnızca Meles OS Canlı ISO oturumunda yapılabilir." >&2
    exit 2
fi

echo "BILGI: Canlı sistem görüntüsü: $SQUASHFS"
echo "BILGI: Hedef disk: $DISK"

if [ "$EUID" -ne 0 ]; then
    echo "ERROR: Gerçek disk kurulumu yönetici (root) yetkisi gerektirir." >&2
    exit 3
fi

if [ -z "$DISK" ] || [ ! -b "$DISK" ]; then
    echo "ERROR: Geçerli bir hedef disk seçilmedi: '$DISK'" >&2
    exit 4
fi

# Canlı ISO'nun bulunduğu diski hedef olarak reddet. Aksi halde kurulum kendi
# USB belleğini biçimlendirir, dahili disk boş kalır ve GRUB menüsü hiç gelmez.
LIVE_SRC="$(awk '$2=="/run/live/medium" || $2=="/lib/live/mount/medium" || $2=="/usr/lib/live/mount/medium" || $2=="/cdrom" || $2=="/media/cdrom" {print $1; exit}' /proc/mounts 2>/dev/null || true)"
if [ -n "$LIVE_SRC" ] && [ -b "$LIVE_SRC" ]; then
    LIVE_DISK="$(live_medium_disk "$LIVE_SRC")"
    if [ -n "$LIVE_DISK" ] && [ "$(readlink -f "$LIVE_DISK")" = "$(readlink -f "$DISK")" ]; then
        echo "ERROR: Seçilen disk ($DISK) canlı Meles OS ortamının bulunduğu disk. Kurulum bu diske yazılamaz; lütfen dahili diski seçin." >&2
        exit 13
    fi
fi

log_pct 5 "Hedef disk bölümleri hazırlanıyor ($DISK)..."
for part in $(lsblk -lnpo NAME "$DISK" | tail -n +2); do
    umount -lf "$part" 2>/dev/null || true
    swapoff "$part" 2>/dev/null || true
done

parted -s "$DISK" mklabel gpt
# BIOS boot partition (2 MiB) + EFI System Partition (512 MiB) + Root ext4
parted -s "$DISK" mkpart primary 1MiB 3MiB
parted -s "$DISK" set 1 bios_grub on
parted -s "$DISK" mkpart ESP fat32 3MiB 515MiB
parted -s "$DISK" set 2 esp on
parted -s "$DISK" mkpart primary ext4 515MiB 100%

partprobe "$DISK" 2>/dev/null || true
udevadm settle 2>/dev/null || true
sleep 2

if [[ "$DISK" == *"nvme"* ]] || [[ "$DISK" == *"mmcblk"* ]] || [[ "$DISK" == *"loop"* ]] || [[ "$DISK" == *"nbd"* ]] || [[ "$DISK" == *"md"* ]]; then
    EFI_PART="${DISK}p2"
    ROOT_PART="${DISK}p3"
else
    EFI_PART="${DISK}2"
    ROOT_PART="${DISK}3"
fi

# Bölüm aygıt düğümlerinin çekirdek tarafından oluşturulmasını bekle
for _i in 1 2 3 4 5; do
    if [ -b "$EFI_PART" ] && [ -b "$ROOT_PART" ]; then
        break
    fi
    partprobe "$DISK" 2>/dev/null || true
    udevadm settle 2>/dev/null || true
    sleep 2
done

if [ ! -b "$EFI_PART" ] || [ ! -b "$ROOT_PART" ]; then
    mapfile -t _PARTS < <(lsblk -lnpo NAME "$DISK" | tail -n +2)
    if [ "${#_PARTS[@]}" -ge 3 ]; then
        EFI_PART="${_PARTS[1]}"
        ROOT_PART="${_PARTS[2]}"
    fi
fi

if [ ! -b "$EFI_PART" ] || [ ! -b "$ROOT_PART" ]; then
    echo "ERROR: Hedef disk bölümleri ($EFI_PART / $ROOT_PART) oluşturulamadı veya algılanamadı." >&2
    exit 6
fi

log_pct 12 "Dosya sistemleri biçimlendiriliyor (FAT32 EFI + EXT4 Kök)..."
mkfs.fat -F 32 -n MELES_EFI "$EFI_PART"
mkfs.ext4 -F -L MELES_OS "$ROOT_PART"

mkdir -p "$TARGET"
mount "$ROOT_PART" "$TARGET"
mkdir -p "$TARGET/boot/efi"
mount "$EFI_PART" "$TARGET/boot/efi"

log_pct 20 "Meles OS temel sistemi hedef diske aktarılıyor (unsquashfs)..."
TOTAL_FILES="$(unsquashfs -s "$SQUASHFS" 2>/dev/null | awk '/^Number of inodes[[:space:]]+[0-9]+$/ {print $4; exit}' || true)"
if ! [[ "$TOTAL_FILES" =~ ^[0-9]+$ ]] || [ "$TOTAL_FILES" -lt 100 ]; then
    TOTAL_FILES=100000
fi

unsquashfs -no-progress -f -d "$TARGET" "$SQUASHFS" &
UNSQUASH_PID=$!
while kill -0 "$UNSQUASH_PID" 2>/dev/null; do
    EXTRACTED=$(find "$TARGET" -xdev 2>/dev/null | wc -l 2>/dev/null || echo 0)
    [[ "$EXTRACTED" =~ ^[0-9]+$ ]] || EXTRACTED=0
    PCT=$((20 + (EXTRACTED * 45) / TOTAL_FILES))
    [ "$PCT" -gt 65 ] && PCT=65
    log_pct "$PCT" "Sistem dosyaları kopyalanıyor... (%$PCT)"
    sleep 3
done
UNSQUASH_RC=0
wait "$UNSQUASH_PID" || UNSQUASH_RC=$?
if [ "$UNSQUASH_RC" -ne 0 ]; then
    echo "ERROR: Sistem dosyaları diske açılamadı (unsquashfs çıkış kodu: $UNSQUASH_RC)." >&2
    exit 7
fi

if [ ! -x "$TARGET/usr/bin/bash" ] || [ ! -f "$TARGET/etc/os-release" ]; then
    echo "ERROR: Canlı sistem görüntüsü hedefe eksik açıldı (bash veya os-release yok). Disk yazma işlemi yarıda kaldı." >&2
    exit 7
fi

# ------------------------------------------------------------------------------
# Kullanıcının kurulum ekranında işaretini kaldırdığı Meles uygulamalarını
# hedef sistemden kaldır (kendi uygulamalarımız dpkg paketi değildir; uygulama
# dosyası, menü/masaüstü kısayolları ve otomatik başlatma girdileri silinir).
# Kullanıcı ev dizini kopyalanmadan önce çalıştığı için skel temizlenince
# yeni kullanıcının masaüstü/menüsüne de kısayol eklenmez.
# ------------------------------------------------------------------------------
remove_meles_apps() {
    [ -n "$MELES_KALDIR_CSV" ] || return 0
    echo "BILGI: Kurulmayacak Meles uygulamaları hedef sistemden çıkarılıyor: $MELES_KALDIR_CSV"
    local _app_id _rel _paths _meles_app_ids
    IFS=',' read -r -a _meles_app_ids <<< "$MELES_KALDIR_CSV"
    for _app_id in "${_meles_app_ids[@]}"; do
        [ -n "$_app_id" ] || continue
        _paths=()
        case "$_app_id" in
            meles-merkez)
                _paths=(
                    "/usr/local/bin/meles_merkez.py"
                    "/usr/share/applications/Meles_Merkez.desktop"
                    "/etc/skel/Desktop/Meles_Merkez.desktop"
                    "/etc/skel/Masaüstü/Meles_Merkez.desktop"
                ) ;;
            meles-guncelleme)
                # Meles Güncelleme Merkezi zorunlu bileşendir; kurulum arayüzü
                # kaldırılmasına izin vermez. Yine de savunma amaçlı olarak
                # kaldırma listesinde gelirse dokunmadan atla.
                echo "BILGI: Meles Guncelleme Merkezi zorunludur; kaldırma isteği yok sayıldı." >&2
                continue
                ;;
            meles-karsilama)
                _paths=(
                    "/usr/local/share/meles_karsilama"
                    "/usr/local/bin/meles-karsilama"
                    "/usr/local/bin/meles-araclar"
                    "/usr/local/bin/meles-ince-ayar"
                    "/usr/local/bin/meles-tur"
                    "/usr/share/applications/Meles_Karsilama.desktop"
                    "/etc/skel/.config/autostart/meles-karsilama.desktop"
                ) ;;
            meles-surucu)
                _paths=(
                    "/usr/local/bin/meles_surucu_merkezi.py"
                    "/usr/local/bin/meles-surucu-merkezi"
                    "/usr/share/applications/Meles_Surucu_Merkezi.desktop"
                ) ;;
            meles-kontrol)
                _paths=(
                    "/usr/local/bin/meles_glass_center.py"
                    "/usr/share/applications/Meles_Kontrol_Merkezi.desktop"
                ) ;;
            meles-paket-guncelleme)
                _paths=(
                    "/usr/local/bin/meles-guncelleme-merkezi"
                    "/usr/share/applications/Meles_Paket_Guncelleme.desktop"
                ) ;;
            meles-paket-merkezi)
                _paths=(
                    "/usr/local/bin/meles-hizli-yukleyici.sh"
                    "/usr/share/applications/Meles_Paket_Yukleyici.desktop"
                ) ;;
            meles-sistem-onarim)
                _paths=(
                    "/usr/local/bin/meles-sistem-onarim.py"
                    "/usr/local/bin/meles-sistem-onarim.sh"
                    "/usr/share/applications/Meles_Sistem_Onarim.desktop"
                ) ;;
            meles-tasking)
                _paths=(
                    "/usr/local/bin/meles-tasking"
                    "/usr/share/applications/Meles_Tasking.desktop"
                ) ;;
            meles-ekran-alintisi)
                _paths=(
                    "/usr/local/bin/meles-ekran-alintisi"
                    "/usr/share/applications/Meles_Ekran_Alintisi.desktop"
                ) ;;
            meles-gelismis-ayarlar)
                _paths=(
                    "/usr/local/bin/meles-ayarlar-gui"
                    "/usr/local/bin/meles-ayarlar"
                    "/usr/share/applications/Meles_Gelismis_Ayarlar.desktop"
                ) ;;
            meles-suite)
                _paths=(
                    "/usr/local/bin/meles-suite"
                    "/usr/share/applications/Meles_Suite.desktop"
                ) ;;
            meles-app)
                _paths=(
                    "/usr/local/bin/meles-app"
                    "/usr/share/applications/Meles_App.desktop"
                ) ;;
            meles-baglanti)
                _paths=(
                    "/usr/local/bin/meles-baglanti"
                    "/usr/share/applications/Meles_Cihaz_Baglanti_Merkezi.desktop"
                ) ;;
            meles-telefon)
                _paths=(
                    "/usr/local/bin/meles-telefon"
                    "/usr/share/applications/Meles_Telefon_Baglantisi.desktop"
                ) ;;
            meles-yedekleme)
                _paths=(
                    "/usr/local/bin/meles-yedekleme"
                    "/usr/share/applications/Meles_Yedekleme.desktop"
                ) ;;
            meles-ilk-acilis)
                _paths=(
                    "/usr/local/bin/meles_first_run.py"
                    "/usr/share/applications/Meles_Ilk_Acilis.desktop"
                ) ;;
            meles-turbo)
                _paths=(
                    "/usr/local/bin/meles-turbo.sh"
                    "/usr/local/bin/meles-turbo-launcher.sh"
                    "/usr/local/bin/meles-turbo-tray.sh"
                    "/etc/xdg/autostart/meles-turbo-tray.desktop"
                    "/etc/skel/.config/autostart/meles-turbo-tray.desktop"
                    "/usr/share/applications/Meles_Turbo.desktop"
                ) ;;
            meles-exe-runner)
                _paths=(
                    "/usr/local/bin/meles-exe-runner.sh"
                    "/usr/share/applications/meles-exe-runner.desktop"
                ) ;;
            meles-kurtarma-test)
                _paths=(
                    "/usr/local/bin/meles-kurtarma-test"
                    "/usr/share/applications/Kurtarma_Menusu_Test.desktop"
                    "/etc/skel/Desktop/Kurtarma_Menusu_Test.desktop"
                    "/etc/skel/Masaüstü/Kurtarma_Menusu_Test.desktop"
                ) ;;
            *)
                echo "UYARI: Bilinmeyen Meles uygulama kimliği atlandı: $_app_id"
                continue ;;
        esac
        for _rel in "${_paths[@]}"; do
            if [ -e "$TARGET$_rel" ] || [ -L "$TARGET$_rel" ]; then
                rm -rf -- "$TARGET$_rel"
                echo "BILGI: Kaldırıldı: $_rel"
            fi
        done
    done
}
remove_meles_apps

log_pct 68 "fstab ve çekirdek dosya sistemi bağlamaları oluşturuluyor..."
ROOT_UUID=$(blkid -s UUID -o value "$ROOT_PART")
EFI_UUID=$(blkid -s UUID -o value "$EFI_PART")
cat > "$TARGET/etc/fstab" << FSTAB_EOF
# /etc/fstab: Meles OS Kurulum tarafından oluşturuldu
UUID=$ROOT_UUID  /          ext4  errors=remount-ro  0  1
UUID=$EFI_UUID   /boot/efi  vfat  umask=0077         0  1
FSTAB_EOF

for d in dev dev/pts dev/shm proc sys run run/lock usr/sbin; do
    mkdir -p "$TARGET/$d"
done
mount --bind /dev "$TARGET/dev"
mount --bind /dev/pts "$TARGET/dev/pts"
mount -t tmpfs -o mode=1777,nosuid,nodev tmpfs "$TARGET/dev/shm"
mount --bind /proc "$TARGET/proc"
mount --bind /sys "$TARGET/sys"
if [ -d /sys/firmware/efi/efivars ]; then
    mount --bind /sys/firmware/efi/efivars "$TARGET/sys/firmware/efi/efivars" 2>/dev/null || true
fi
# Canlı sistemin /run dizinini chroot'a taşıma! Aksi halde hedefte çalışan
# systemctl ve paket betikleri canlı oturumun systemd/D-Bus servislerini etkiler.
mount -t tmpfs -o mode=0755,nosuid,nodev tmpfs "$TARGET/run"
mkdir -p "$TARGET/run/lock"
chmod 1777 "$TARGET/run/lock"
if [ -f "$POLICY_RC" ]; then
    mv -f "$POLICY_RC" "${POLICY_RC}.meles-backup"
fi
printf '#!/bin/sh\nexit 101\n' > "$POLICY_RC"
chmod 0755 "$POLICY_RC"
cp -L /etc/resolv.conf "$TARGET/etc/resolv.conf" 2>/dev/null || true

log_pct 74 "Bilgisayar adı, saat dilimi, klavye ve kullanıcı hesabı yapılandırılıyor..."
echo "$HOSTNAME_NEW" > "$TARGET/etc/hostname"
if [ -f "$TARGET/etc/hosts" ]; then
    if [ -s "$TARGET/etc/hosts" ] && [ "$(tail -c 1 "$TARGET/etc/hosts" | wc -l)" -eq 0 ]; then
        printf '\n' >> "$TARGET/etc/hosts"
    fi
    sed -i '/^127\.0\.1\.1[[:space:]]/d' "$TARGET/etc/hosts"
    if ! grep -qE '^127\.0\.0\.1[[:space:]]+localhost([[:space:]]|$)' "$TARGET/etc/hosts"; then
        printf '127.0.0.1\tlocalhost\n' >> "$TARGET/etc/hosts"
    fi
else
    printf '127.0.0.1\tlocalhost\n' > "$TARGET/etc/hosts"
fi
printf '127.0.1.1\t%s\n' "$HOSTNAME_NEW" >> "$TARGET/etc/hosts"

mkdir -p "$TARGET/etc/default"
if [ -f "$TARGET/etc/locale.gen" ]; then
    sed -i "s/^# *${LOCALE} UTF-8/${LOCALE} UTF-8/" "$TARGET/etc/locale.gen"
    if ! grep -q "^${LOCALE} UTF-8" "$TARGET/etc/locale.gen"; then
        printf '%s UTF-8\n' "$LOCALE" >> "$TARGET/etc/locale.gen"
    fi
else
    printf '%s UTF-8\n' "$LOCALE" > "$TARGET/etc/locale.gen"
fi
cat > "$TARGET/etc/default/locale" << LOCALE_EOF
LANG=$LOCALE
LANGUAGE=$LANG_NAME
LC_ALL=
LOCALE_EOF
if [ -f "$TARGET/etc/default/keyboard" ]; then
    sed -i "s/^XKBLAYOUT=.*/XKBLAYOUT=\"$KEYMAP\"/" "$TARGET/etc/default/keyboard"
else
    printf 'XKBLAYOUT="%s"\n' "$KEYMAP" > "$TARGET/etc/default/keyboard"
fi
chroot "$TARGET" /bin/bash -s -- "$TIMEZONE" "$USERNAME" << 'CHROOT_USER_EOF'
    set -e
    TZ_NAME="$1"
    USER_NAME="$2"
    ln -sf "/usr/share/zoneinfo/$TZ_NAME" /etc/localtime
    printf '%s\n' "$TZ_NAME" > /etc/timezone
    if command -v locale-gen >/dev/null 2>&1; then locale-gen >/dev/null 2>&1 || true; fi
    if id meles >/dev/null 2>&1 && [ "$USER_NAME" != "meles" ]; then
        # Canlı oturumun süreçlerini öldürme: /proc paylaşıldığı için pkill
        # canlı masaüstünü ve kurulum arayüzünü de sonlandırabilir.
        userdel -rf meles 2>/dev/null || true
    fi
    if ! id "$USER_NAME" >/dev/null 2>&1; then
        SUPP_GROUPS=""
        for grp in sudo audio video dialout plugdev netdev users; do
            if getent group "$grp" >/dev/null 2>&1; then
                SUPP_GROUPS="${SUPP_GROUPS:+$SUPP_GROUPS,}$grp"
            fi
        done
        if [ -n "$SUPP_GROUPS" ]; then
            useradd -m -s /bin/bash -G "$SUPP_GROUPS" "$USER_NAME"
        else
            useradd -m -s /bin/bash "$USER_NAME"
        fi
    fi
    cp -a /etc/skel/. "/home/$USER_NAME/" 2>/dev/null || true
    chown -R "$USER_NAME:$USER_NAME" "/home/$USER_NAME"
CHROOT_USER_EOF
printf '%s:%s\n' "$USERNAME" "$PASSWORD" | chroot "$TARGET" chpasswd

# Masaüstü ortamına göre oturum yöneticisi, oturum türü ve otomatik giriş
case "$DESKTOP" in
    xfce)
        DM_UNIT="lightdm"
        DM_PATH="/usr/sbin/lightdm"
        SESSION_NAME="xfce"
        ;;
    macos)
        # Meles Aqua: KDE Plasma tabanlı ayrı oturum (xsessions/meles-macos.desktop)
        DM_UNIT="lightdm"
        DM_PATH="/usr/sbin/lightdm"
        SESSION_NAME="meles-macos"
        ;;
    flutbox)
        # Flutbox: Fluxbox tabanlı ultra hafif ayrı oturum (xsessions/flutbox.desktop)
        DM_UNIT="lightdm"
        DM_PATH="/usr/sbin/lightdm"
        SESSION_NAME="flutbox"
        ;;
    kde)
        DM_UNIT="sddm"
        DM_PATH="/usr/sbin/sddm"
        SESSION_NAME="plasma.desktop"
        ;;
    *)
        DM_UNIT="gdm3"
        DM_PATH="/usr/sbin/gdm3"
        SESSION_NAME="gnome-xorg"
        ;;
esac

mkdir -p "$TARGET/etc/X11"
printf '%s\n' "$DM_PATH" > "$TARGET/etc/X11/default-display-manager"
chmod 0644 "$TARGET/etc/X11/default-display-manager"

# Kullanıcının grafik oturumunu seçilen masaüstüne sabitle (AccountsService)
mkdir -p "$TARGET/var/lib/AccountsService/users"
cat > "$TARGET/var/lib/AccountsService/users/$USERNAME" << ACCOUNTS_INST_EOF
[User]
Session=$SESSION_NAME
XSession=$SESSION_NAME
SystemAccount=false
ACCOUNTS_INST_EOF
chmod 0600 "$TARGET/var/lib/AccountsService/users/$USERNAME"
chown root:root "$TARGET/var/lib/AccountsService/users/$USERNAME" 2>/dev/null || true

# Yalnızca seçilen masaüstünün oturum yöneticisini etkinleştir
log_pct 77 "Masaüstü oturum servisleri yapılandırılıyor ($DM_UNIT)..."
for dm in gdm3 lightdm sddm; do
    SYSTEMD_OFFLINE=1 systemctl --root="$TARGET" disable "$dm.service" >/dev/null 2>&1 || true
done
SYSTEMD_OFFLINE=1 systemctl --root="$TARGET" enable "$DM_UNIT.service" >/dev/null 2>&1 || true

# GDM3 (GNOME) autologin yapılandırması (Debian daemon.conf + custom.conf)
for gdm_conf in "$TARGET/etc/gdm3/daemon.conf" "$TARGET/etc/gdm3/custom.conf"; do
    [ -f "$gdm_conf" ] || continue
    sed -i '/^AutomaticLoginEnable=/d; /^AutomaticLogin=/d; /^TimedLoginEnable=/d; /^TimedLogin=/d; /^TimedLoginDelay=/d' "$gdm_conf"
    if [ "$AUTOLOGIN" = "1" ]; then
        if grep -q '^\[daemon\]' "$gdm_conf"; then
            sed -i "/^\[daemon\]/a AutomaticLoginEnable=true\nAutomaticLogin=$USERNAME" "$gdm_conf"
        else
            printf '\n[daemon]\nAutomaticLoginEnable=true\nAutomaticLogin=%s\n' "$USERNAME" >> "$gdm_conf"
        fi
    else
        if grep -q '^\[daemon\]' "$gdm_conf"; then
            sed -i '/^\[daemon\]/a AutomaticLoginEnable=false' "$gdm_conf"
        else
            printf '\n[daemon]\nAutomaticLoginEnable=false\n' >> "$gdm_conf"
        fi
    fi
done

# SDDM (KDE Plasma) autologin yapılandırması
if [ -d "$TARGET/etc/sddm.conf.d" ] || [ -f "$TARGET/etc/sddm.conf" ]; then
    mkdir -p "$TARGET/etc/sddm.conf.d"
    if [ "$AUTOLOGIN" = "1" ]; then
        cat > "$TARGET/etc/sddm.conf.d/10-meles.conf" << SDDM_INST_EOF
[Autologin]
User=$USERNAME
Session=plasma.desktop
Relogin=false

[General]
DisplayServer=x11
Numlock=on

[Theme]
Current=meles
SDDM_INST_EOF
    else
        cat > "$TARGET/etc/sddm.conf.d/10-meles.conf" << 'SDDM_INST_EOF'
[General]
DisplayServer=x11
Numlock=on

[Theme]
Current=meles
SDDM_INST_EOF
    fi
fi

# LightDM (XFCE) autologin yapılandırması
if [ -d "$TARGET/etc/lightdm" ]; then
    mkdir -p "$TARGET/etc/lightdm/lightdm.conf.d"
    if [ "$AUTOLOGIN" = "1" ]; then
        cat > "$TARGET/etc/lightdm/lightdm.conf.d/10-meles.conf" << LIGHTDM_INST_EOF
[Seat:*]
autologin-user=$USERNAME
autologin-user-timeout=0
autologin-session=$SESSION_NAME
user-session=$SESSION_NAME
LIGHTDM_INST_EOF
    else
        cat > "$TARGET/etc/lightdm/lightdm.conf.d/10-meles.conf" << LIGHTDM_INST_EOF
[Seat:*]
user-session=$SESSION_NAME
LIGHTDM_INST_EOF
    fi
fi

# Kullanıcının canlı masaüstünde Meles İnce Ayar ile yaptığı dconf tercihlerini aktar
if [ -n "$DCONF_DUMP" ] && [ -f "$DCONF_DUMP" ]; then
    mkdir -p "$TARGET/etc/dconf/db/local.d"
    install -m 0644 "$DCONF_DUMP" "$TARGET/etc/dconf/db/local.d/90-meles-installer-tweaks"
    # Kullanıcı düzeyindeki eski dconf veritabanı sistem varsayılanlarını ezmesin.
    rm -f "$TARGET/home/$USERNAME/.config/dconf/user"
    if ! chroot "$TARGET" dconf update; then
        echo "UYARI: Meles İnce Ayar dconf tercihleri sistem veritabanına yazılamadı." >&2
    fi
fi

log_pct 80 "Canlı oturum paketleri temizleniyor..."
chroot "$TARGET" apt-mark manual plymouth plymouth-themes plymouth-label >/dev/null 2>&1 || true
LIVE_TO_PURGE=""
for pkg in live-boot live-config live-config-systemd live-tools live-boot-initramfs-tools; do
    if chroot "$TARGET" dpkg-query -W -f='${Status}' "$pkg" 2>/dev/null | grep -q "install ok installed"; then
        LIVE_TO_PURGE="$LIVE_TO_PURGE $pkg"
    fi
done
if [ -n "${LIVE_TO_PURGE// /}" ]; then
    log_pct 82 "Canlı oturum paketleri kaldırılıyor:${LIVE_TO_PURGE}"
    chroot "$TARGET" env DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none NEEDRESTART_MODE=a \
        dpkg --configure -a </dev/null >/dev/null 2>&1 || true
    if ! chroot "$TARGET" env DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none NEEDRESTART_MODE=a timeout 240 \
        apt-get purge -y -o APT::Get::AutomaticRemove=false \
        -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" \
        $LIVE_TO_PURGE </dev/null; then
        echo "UYARI: Canlı oturum paketlerinin bir kısmı kaldırılamadı; dpkg onarılıyor ve kurulum devam ediyor."
        chroot "$TARGET" env DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none NEEDRESTART_MODE=a \
            dpkg --configure -a </dev/null >/dev/null 2>&1 || true
    fi
fi

# Yalnızca kullanıcının seçtiği ek paketler ve isteğe bağlı sürücüler kurulur.
EXTRA_PKGS=""
if [ -n "$PACKAGES_CSV" ]; then
    EXTRA_PKGS="${PACKAGES_CSV//,/ }"
fi

NVIDIA_REQ=0
if [ "$INSTALL_DRIVERS" = "1" ] && command -v lspci >/dev/null 2>&1; then
    if lspci | grep -qi nvidia; then
        NVIDIA_REQ=1
    elif lspci | grep -Eqi 'amd|radeon'; then
        EXTRA_PKGS="$EXTRA_PKGS xserver-xorg-video-amdgpu firmware-amd-graphics mesa-vulkan-drivers"
    elif lspci | grep -qi intel; then
        EXTRA_PKGS="$EXTRA_PKGS xserver-xorg-video-intel mesa-vulkan-drivers intel-media-va-driver"
    fi
fi

APT_PKGS=""
FLATPAK_PKGS=""
for pkg in $EXTRA_PKGS; do
    case "$pkg" in
        flatpak:*) FLATPAK_PKGS="$FLATPAK_PKGS ${pkg#flatpak:}" ;;
        *) APT_PKGS="$APT_PKGS $pkg" ;;
    esac
done
APT_PKGS="${APT_PKGS# }"
FLATPAK_PKGS="${FLATPAK_PKGS# }"

# Flathub'dan kurulamayan OnlyOffice için resmi DEB deposu yedeği.
onlyoffice_deb_kur() {
    log_pct 91 "OnlyOffice resmi DEB deposundan kuruluyor..."
    echo "BILGI: OnlyOffice için resmi DEB deposu (download.onlyoffice.com) yapılandırılıyor."
    mkdir -p "$TARGET/var/log" 2>/dev/null || true
    if chroot "$TARGET" /bin/bash -s << 'ONLYOFFICE_EOF' 2>&1 | tee -a "$TARGET/var/log/meles-kurulum.log"
set -e
export DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none NEEDRESTART_MODE=a
mkdir -p /usr/share/keyrings /etc/apt/sources.list.d
if ! command -v gpg >/dev/null 2>&1 || ! command -v curl >/dev/null 2>&1 || [ ! -s /etc/ssl/certs/ca-certificates.crt ]; then
    apt-get update -qq || true
    apt-get install -y --no-install-recommends ca-certificates curl gnupg || true
fi
update-ca-certificates >/dev/null 2>&1 || true
curl -fsSL --retry 3 --connect-timeout 20 https://download.onlyoffice.com/repo/onlyoffice.key |
    gpg --dearmor --yes -o /usr/share/keyrings/onlyoffice.gpg
chmod 0644 /usr/share/keyrings/onlyoffice.gpg
echo 'deb [signed-by=/usr/share/keyrings/onlyoffice.gpg] https://download.onlyoffice.com/repo/debian squeeze main' \
    > /etc/apt/sources.list.d/onlyoffice.list
apt-get update -qq || true
if ! apt-get install -y --no-install-recommends \
    -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" \
    onlyoffice-desktopeditors; then
    dpkg --configure -a || true
    apt-get -f install -y --no-install-recommends || true
fi
ONLYOFFICE_EOF
    then
        if chroot "$TARGET" dpkg-query -W -f='${Status}' onlyoffice-desktopeditors 2>/dev/null | grep -q 'install ok installed'; then
            echo "BILGI: OnlyOffice DEB deposundan kuruldu ve doğrulandı."
            return 0
        fi
    fi
    echo "UYARI: OnlyOffice resmi DEB deposundan da kurulamadı; /var/log/meles-kurulum.log dosyasını inceleyin."
    return 1
}

if [ -n "$APT_PKGS$FLATPAK_PKGS" ] || [ "$NVIDIA_REQ" -eq 1 ]; then
    log_pct 85 "Seçilen ek yazılımlar ve sürücüler kuruluyor..."
    # contrib / non-free / non-free-firmware alanlarının sources.list içinde etkin
    # olduğundan emin ol (steam-installer, nikto, nvidia-driver vb. için gerekli).
    if [ -f "$TARGET/etc/apt/sources.list" ]; then
        sed -i -E 's/^(deb(-src)?[[:space:]]+[^#[:space:]]+[[:space:]]+[^[:space:]]+[[:space:]]+main)([[:space:]]*)$/\1 contrib non-free non-free-firmware\3/' "$TARGET/etc/apt/sources.list" 2>/dev/null || true
    fi
    log_pct 86 "Paket dizinleri güncelleniyor..."
    APT_UPDATED=0
    if chroot "$TARGET" env DEBIAN_FRONTEND=noninteractive timeout 180 \
        apt-get update -qq </dev/null; then
        APT_UPDATED=1
    else
        echo "UYARI: apt-get update tam başarıyla tamamlanamadı; mevcut dizinler ve yedek kaynaklarla kurulum deneniyor."
    fi
    if [ -n "$APT_PKGS" ]; then
        case " $APT_PKGS " in
            *" steam"*|*" lutris"*|*" wine"*|*" winetricks"*|*" cabextract"*)
                chroot "$TARGET" dpkg --add-architecture i386 >/dev/null 2>&1 || true
                chroot "$TARGET" env DEBIAN_FRONTEND=noninteractive timeout 180 \
                    apt-get update -qq </dev/null || true
                ;;
        esac
        log_pct 88 "Seçilen paketler kuruluyor: $APT_PKGS"
        if ! chroot "$TARGET" env DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none NEEDRESTART_MODE=a timeout 1200 \
            apt-get install -y --no-install-recommends \
            -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" \
            $APT_PKGS </dev/null; then
            echo "UYARI: Toplu paket kurulumu başarısız oldu; paketler tek tek kuruluyor..."
            chroot "$TARGET" env DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none NEEDRESTART_MODE=a \
                dpkg --configure -a </dev/null >/dev/null 2>&1 || true
            for _pkg in $APT_PKGS; do
                if ! chroot "$TARGET" env DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none NEEDRESTART_MODE=a timeout 600 \
                    apt-get install -y --no-install-recommends \
                    -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" \
                    "$_pkg" </dev/null; then
                    echo "UYARI: Seçilen paket kurulamadı: $_pkg"
                    chroot "$TARGET" env DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none NEEDRESTART_MODE=a \
                        dpkg --configure -a </dev/null >/dev/null 2>&1 || true
                fi
            done
        fi
    fi
    if [ "$NVIDIA_REQ" -eq 1 ]; then
        TARGET_KVER="$(ls -1 "$TARGET/lib/modules" 2>/dev/null | sort -V | tail -n 1 || true)"
        if [ -n "$TARGET_KVER" ] \
           && chroot "$TARGET" apt-cache show "linux-headers-${TARGET_KVER}" 2>/dev/null | grep -q '^Package: '; then
            NVIDIA_PKGS="linux-headers-${TARGET_KVER} nvidia-driver firmware-misc-nonfree"
            log_pct 89 "NVIDIA sürücüsü ve çekirdek başlıkları kuruluyor: $NVIDIA_PKGS"
            if ! chroot "$TARGET" env DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none NEEDRESTART_MODE=a timeout 1200 \
                apt-get install -y --no-install-recommends \
                -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" \
                $NVIDIA_PKGS </dev/null; then
                echo "UYARI: NVIDIA sürücüsü kurulamadı ($NVIDIA_PKGS); sürücü atlanıyor ve dpkg onarılıyor." >&2
                chroot "$TARGET" env DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none NEEDRESTART_MODE=a \
                    apt-get purge -y nvidia-driver nvidia-kernel-dkms </dev/null >/dev/null 2>&1 || true
                chroot "$TARGET" env DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none NEEDRESTART_MODE=a \
                    dpkg --configure -a </dev/null >/dev/null 2>&1 || true
            fi
        elif [ -z "$TARGET_KVER" ]; then
            echo "UYARI: Hedef çekirdek sürümü belirlenemedi; NVIDIA sürücüsü atlanıyor." >&2
        else
            echo "UYARI: Hedef çekirdek ($TARGET_KVER) için eşleşen linux-headers-${TARGET_KVER} paketi bulunamadı; NVIDIA sürücüsü atlanıyor." >&2
        fi
    fi
    if [ -n "$FLATPAK_PKGS" ]; then
        mkdir -p "$TARGET/var/log" 2>/dev/null || true
        HEDEF_LOG="$TARGET/var/log/meles-kurulum.log"
        : >> "$HEDEF_LOG" 2>/dev/null || true
        log_pct 89 "Flatpak altyapısı ve sertifikaları hazırlanıyor..."
        if ! chroot "$TARGET" sh -c 'command -v flatpak >/dev/null 2>&1 && [ -s /etc/ssl/certs/ca-certificates.crt ]' 2>&1 | tee -a "$HEDEF_LOG"; then
            if ! chroot "$TARGET" env DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none NEEDRESTART_MODE=a timeout 600 \
                apt-get install -y --no-install-recommends flatpak ca-certificates </dev/null 2>&1 | tee -a "$HEDEF_LOG"; then
                echo "UYARI: Hedef sisteme flatpak/ca-certificates kurulamadı; yedek kurulum yöntemleri denenecek." | tee -a "$HEDEF_LOG"
            fi
        fi
        chroot "$TARGET" update-ca-certificates 2>&1 | tee -a "$HEDEF_LOG" >/dev/null || true
        FLATHUB_HAZIR=0
        if chroot "$TARGET" command -v flatpak >/dev/null 2>&1; then
            for deneme in 1 2 3; do
                if chroot "$TARGET" flatpak remote-add --system --if-not-exists flathub \
                    https://dl.flathub.org/repo/flathub.flatpakrepo 2>&1 | tee -a "$HEDEF_LOG"; then
                    FLATHUB_HAZIR=1
                    break
                fi
                echo "UYARI: Flathub deposu eklenemedi (deneme $deneme/3)." | tee -a "$HEDEF_LOG"
                sleep 2
            done
        fi
        if [ "$FLATHUB_HAZIR" -eq 1 ]; then
            echo "BILGI: Flathub deposu sistem genelinde hazır." | tee -a "$HEDEF_LOG"
        else
            echo "UYARI: Flathub deposu eklenemedi; Flatpak uygulamaları kurulamayabilir." | tee -a "$HEDEF_LOG"
        fi
        for app in $FLATPAK_PKGS; do
            log_pct 90 "Flatpak uygulaması kuruluyor: $app"
            FLATPAK_OK=0
            if [ "$FLATHUB_HAZIR" -eq 1 ] && \
               chroot "$TARGET" env DEBIAN_FRONTEND=noninteractive timeout 900 \
                   flatpak install --system -y --noninteractive flathub "$app" </dev/null 2>&1 | tee -a "$HEDEF_LOG"; then
                if chroot "$TARGET" flatpak info --system "$app" >/dev/null 2>&1; then
                    FLATPAK_OK=1
                    echo "BILGI: Flatpak uygulaması kuruldu ve doğrulandı: $app" | tee -a "$HEDEF_LOG"
                    if compgen -G "$TARGET/var/lib/flatpak/exports/share/applications/$app*.desktop" >/dev/null 2>&1; then
                        echo "BILGI: Masaüstü girdisi dışa aktarıldı: $app" | tee -a "$HEDEF_LOG"
                    else
                        echo "UYARI: Flatpak masaüstü girdisi dışa aktarılmadı: $app" | tee -a "$HEDEF_LOG"
                    fi
                else
                    echo "UYARI: Flatpak kurulumu doğrulanamadı: $app" | tee -a "$HEDEF_LOG"
                fi
            else
                echo "UYARI: Flatpak uygulaması Flathub'dan kurulamadı: $app" | tee -a "$HEDEF_LOG"
            fi
            if [ "$FLATPAK_OK" -ne 1 ]; then
                case "$app" in
                    org.onlyoffice.desktopeditors)
                        onlyoffice_deb_kur || true
                        ;;
                esac
            fi
        done
    fi
    if [ "$APT_UPDATED" -eq 0 ] && [ -n "$APT_PKGS" ]; then
        echo "UYARI: Paket dizinleri güncellenemediği için bazı seçilen paketler kurulamamış olabilir."
    fi
fi

log_pct 92 "Canlı servisler devre dışı bırakılıyor ve Plymouth yapılandırılıyor..."
SYSTEMD_OFFLINE=1 systemctl --root="$TARGET" disable meles-kiosk.service >/dev/null 2>&1 || true
chroot "$TARGET" /bin/bash -s << 'CHROOT_POST_EOF'
    set -e
    glib-compile-schemas /usr/share/glib-2.0/schemas/ 2>/dev/null || true
    dconf update 2>/dev/null || true
    if [ -x /usr/local/bin/meles-post-install.sh ]; then
        /usr/local/bin/meles-post-install.sh || true
    fi

    # Kurulum kısayollarını kurulan sistemden temizle
    rm -f /home/*/Desktop/Meles_OS_Kurulum.desktop \
          /home/*/Masaüstü/Meles_OS_Kurulum.desktop \
          /usr/share/applications/Meles_OS_Kurulum.desktop \
          /etc/skel/Desktop/Meles_OS_Kurulum.desktop \
          /etc/skel/Masaüstü/Meles_OS_Kurulum.desktop 2>/dev/null || true

    # Plymouth boot animasyonu yapılandırması (kurulum sonrası kesin çalışması için)
    mkdir -p /etc/plymouth /etc/initramfs-tools/conf.d
    cat > /etc/plymouth/plymouthd.conf << 'PLYCONF_EOF'
[Daemon]
Theme=meles
ShowDelay=0
DeviceTimeout=5
PLYCONF_EOF
    echo 'FRAMEBUFFER=y' > /etc/initramfs-tools/conf.d/splash
    if command -v plymouth-set-default-theme >/dev/null 2>&1; then
        plymouth-set-default-theme meles || true
    fi
CHROOT_POST_EOF

log_pct 94 "initramfs ve GRUB yapılandırması hazırlanıyor..."
chroot "$TARGET" /bin/bash -s << 'CHROOT_GRUB_CFG_EOF'
    set -e
    # /etc/default/grub yoksa oluştur ve Meles splash + tema ayarlarını mühürle
    mkdir -p /etc/default
    touch /etc/default/grub
    sed -i \
        -e '/^GRUB_DEFAULT=/d' \
        -e '/^GRUB_DISTRIBUTOR=/d' \
        -e '/^GRUB_TIMEOUT_STYLE=/d' \
        -e '/^GRUB_TIMEOUT=/d' \
        -e '/^GRUB_CMDLINE_LINUX_DEFAULT=/d' \
        -e '/^GRUB_CMDLINE_LINUX=/d' \
        -e '/^GRUB_GFXMODE=/d' \
        -e '/^GRUB_GFXPAYLOAD_LINUX=/d' \
        -e '/^GRUB_THEME=/d' \
        -e '/^GRUB_BACKGROUND=/d' \
        /etc/default/grub
    cat >> /etc/default/grub << 'GRUB_DEF_EOF'
GRUB_DEFAULT=0
GRUB_TIMEOUT_STYLE=menu
GRUB_TIMEOUT=10
GRUB_DISTRIBUTOR="Meles OS"
GRUB_CMDLINE_LINUX_DEFAULT="quiet splash loglevel=3 systemd.show_status=false rd.systemd.show_status=false vt.global_cursor_default=0 panic=10"
GRUB_CMDLINE_LINUX=""
GRUB_GFXMODE=auto
GRUB_GFXPAYLOAD_LINUX=keep
GRUB_THEME="/usr/share/grub/themes/meles/theme.txt"
GRUB_DEF_EOF

    export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
    # GRUB araçları (grub-install, update-grub) hedef sistemde yoksa kur
    if ! command -v grub-install >/dev/null 2>&1 || ! command -v update-grub >/dev/null 2>&1 || [ ! -d /usr/lib/grub/i386-pc ] || { [ -d /sys/firmware/efi ] && [ ! -d /usr/lib/grub/x86_64-efi ]; }; then
        DEBIAN_FRONTEND=noninteractive timeout 120 apt-get update -qq </dev/null >/dev/null 2>&1 || true
        DEBIAN_FRONTEND=noninteractive timeout 180 apt-get install -y --no-install-recommends grub2-common grub-common grub-pc-bin grub-efi-amd64-bin </dev/null || true
    fi
CHROOT_GRUB_CFG_EOF

log_pct 96 "initramfs güncelleniyor ve önyükleyici (GRUB) diske yazılıyor..."
chroot "$TARGET" /bin/bash -s -- "$DISK" << 'CHROOT_GRUB_INSTALL_EOF'
    set -e
    TARGET_DISK="$1"
    export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
    if ! command -v grub-install >/dev/null 2>&1 || ! command -v update-grub >/dev/null 2>&1; then
        echo 'HATA: grub-install veya update-grub hedef sistemde bulunamadı (grub2-common eksik).' >&2
        exit 127
    fi
    mkdir -p /boot/efi
    UEFI_MODE=0
    if [ -d /sys/firmware/efi ]; then
        UEFI_MODE=1
    fi
    UEFI_OK=0
    BIOS_OK=0
    if [ "$UEFI_MODE" -eq 1 ]; then
        if grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=MelesOS --recheck 2>&1; then
            UEFI_OK=1
        elif grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=MelesOS --removable --no-nvram --recheck 2>&1; then
            UEFI_OK=1
        elif grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=MelesOS --removable --no-nvram --force --recheck 2>&1; then
            UEFI_OK=1
        fi
        if [ "$UEFI_OK" -eq 1 ]; then
            # Mümkünse NVRAM'e dokunmayan çıkarılabilir yolu da yaz.
            grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=MelesOS --removable --no-nvram --recheck >/dev/null 2>&1 || true
            if [ ! -s /boot/efi/EFI/MelesOS/grubx64.efi ] && [ ! -s /boot/efi/EFI/MelesOS/shimx64.efi ] && [ ! -s /boot/efi/EFI/BOOT/BOOTX64.EFI ]; then
                echo 'HATA: UEFI önyükleme dosyaları ESP bölümüne yazılamadı.' >&2
                UEFI_OK=0
            fi
        fi
    fi

    if [ -d /usr/lib/grub/i386-pc ]; then
        if grub-install --target=i386-pc "$TARGET_DISK" --recheck 2>&1; then
            BIOS_OK=1
        elif [ "$UEFI_MODE" -eq 1 ]; then
            echo 'UYARI: BIOS (i386-pc) ikincil GRUB kurulumu başarısız oldu; UEFI kurulumu etkilenmedi.' >&2
        fi
    fi

    if [ "$UEFI_MODE" -eq 1 ] && [ "$UEFI_OK" -ne 1 ]; then
        echo 'HATA: UEFI oturumunda x86_64-efi GRUB diske/ESP bölümüne yazılamadı.' >&2
        exit 5
    fi
    if [ "$UEFI_MODE" -eq 0 ] && [ "$BIOS_OK" -ne 1 ]; then
        echo 'HATA: BIOS (i386-pc) GRUB diske yazılamadı.' >&2
        exit 5
    fi

    timeout 240 update-initramfs -u -k all || echo 'UYARI: initramfs güncellemesi tamamlanamadı.' >&2
    update-grub
    if [ ! -s /boot/grub/grub.cfg ]; then
        echo 'HATA: GRUB menü dosyası (/boot/grub/grub.cfg) oluşturulamadı.' >&2
        exit 8
    fi
    chmod 0644 /boot/grub/grub.cfg
    if ! grep -qE '^[[:space:]]*linux[[:space:]]' /boot/grub/grub.cfg; then
        echo 'HATA: GRUB menü dosyasında önyüklenebilir çekirdek girdisi bulunamadı.' >&2
        exit 8
    fi
    if [ "$UEFI_OK" -eq 1 ] && [ ! -s /boot/efi/EFI/MelesOS/grubx64.efi ] && [ ! -s /boot/efi/EFI/MelesOS/shimx64.efi ] && [ ! -s /boot/efi/EFI/BOOT/BOOTX64.EFI ]; then
        echo 'HATA: UEFI önyükleme dosyaları ESP bölümüne yazılamadı.' >&2
        exit 9
    fi
    echo "BILGI: GRUB menüsü hazır (/boot/grub/grub.cfg)."
CHROOT_GRUB_INSTALL_EOF

# ------------------------------------------------------------------------------
# Secure Boot uyumluluğu (en iyi çaba)
# Canlı ISO'nun Microsoft imzalı shim + Debian imzalı GRUB ikilisini ESP'deki
# /EFI/BOOT yedeğine kopyala. Önce PE (MZ) başlığı doğrulanır, mevcut dosyalar
# yedeklenir. Signed GRUB'ın önek yolu /boot/grub olduğundan hedef grub.cfg
# ESP içindeki boot/grub/grub.cfg konumuna da yazılır.
# ------------------------------------------------------------------------------
if [ -d /sys/firmware/efi ]; then
    SB_ENABLED=0
    for sbvar in /sys/firmware/efi/efivars/SecureBoot-*; do
        if [ -f "$sbvar" ]; then
            SB_BYTE="$(od -An -tu1 -j4 -N1 "$sbvar" 2>/dev/null | tr -d '[:space:]' || true)"
            if [ "$SB_BYTE" = "1" ]; then
                SB_ENABLED=1
            fi
            break
        fi
    done

    EFI_FALLBACK_DONE=0
    for med in /run/live/medium /lib/live/mount/medium /usr/lib/live/mount/medium /cdrom /media/cdrom; do
        [ -d "$med" ] || continue
        SRC_BOOT=""
        for rel in EFI/BOOT EFI/boot efi/boot efi/BOOT; do
            if [ -s "$med/$rel/bootx64.efi" ] || [ -s "$med/$rel/BOOTX64.EFI" ]; then
                SRC_BOOT="$med/$rel"
                break
            fi
        done
        [ -n "$SRC_BOOT" ] || continue

        SRC_SHIM=""
        for cand in "$SRC_BOOT/bootx64.efi" "$SRC_BOOT/BOOTX64.EFI"; do
            if [ -s "$cand" ]; then
                SRC_SHIM="$cand"
                break
            fi
        done
        SRC_GRUB=""
        for cand in "$SRC_BOOT/grubx64.efi" "$SRC_BOOT/GRUBX64.EFI"; do
            if [ -s "$cand" ]; then
                SRC_GRUB="$cand"
                break
            fi
        done
        if [ -z "$SRC_SHIM" ] || [ -z "$SRC_GRUB" ]; then
            echo "UYARI: Canlı medyadaki EFI/BOOT dizininde shim+GRUB çifti eksik; Secure Boot yedeği kopyalanmadı ($med)." >&2
            continue
        fi
        SHIM_MAGIC="$(head -c 2 "$SRC_SHIM" 2>/dev/null || true)"
        GRUB_MAGIC="$(head -c 2 "$SRC_GRUB" 2>/dev/null || true)"
        if [ "$SHIM_MAGIC" != "MZ" ] || [ "$GRUB_MAGIC" != "MZ" ]; then
            echo "UYARI: Canlı medyadaki EFI dosyaları geçerli PE ikilisi değil; Secure Boot yedeği kopyalanmadı ($med)." >&2
            continue
        fi

        DST_BOOT="$TARGET/boot/efi/EFI/BOOT"
        DST_CFG_DIR="$TARGET/boot/efi/boot/grub"
        mkdir -p "$DST_BOOT" "$DST_CFG_DIR"
        for mevcut in BOOTX64.EFI grubx64.efi; do
            if [ -s "$DST_BOOT/$mevcut" ] && [ ! -f "$DST_BOOT/$mevcut.meles-bak" ]; then
                cp -f "$DST_BOOT/$mevcut" "$DST_BOOT/$mevcut.meles-bak" 2>/dev/null || true
            fi
        done
        TMP_SHIM="$DST_BOOT/BOOTX64.EFI.meles-new"
        TMP_GRUB="$DST_BOOT/grubx64.efi.meles-new"
        if cp -f "$SRC_SHIM" "$TMP_SHIM" 2>/dev/null && cp -f "$SRC_GRUB" "$TMP_GRUB" 2>/dev/null \
           && mv -f "$TMP_SHIM" "$DST_BOOT/BOOTX64.EFI" 2>/dev/null && mv -f "$TMP_GRUB" "$DST_BOOT/grubx64.efi" 2>/dev/null; then
            rm -f "$TMP_SHIM" "$TMP_GRUB" 2>/dev/null || true
            if ! cmp -s "$SRC_SHIM" "$DST_BOOT/BOOTX64.EFI" || ! cmp -s "$SRC_GRUB" "$DST_BOOT/grubx64.efi"; then
                echo "UYARI: Kopyalanan shim/GRUB dosyaları kaynakla eşleşmedi ($med)." >&2
                continue
            fi
            for extra in mmx64.efi MMX64.EFI BOOTX64.CSV bootx64.csv; do
                if [ -s "$SRC_BOOT/$extra" ]; then
                    cp -f "$SRC_BOOT/$extra" "$DST_BOOT/$extra" 2>/dev/null || true
                fi
            done
            if [ -s "$TARGET/boot/grub/grub.cfg" ]; then
                if cp -f "$TARGET/boot/grub/grub.cfg" "$DST_CFG_DIR/grub.cfg" 2>/dev/null \
                   && cp -f "$TARGET/boot/grub/grub.cfg" "$DST_BOOT/grub.cfg" 2>/dev/null \
                   && cmp -s "$TARGET/boot/grub/grub.cfg" "$DST_CFG_DIR/grub.cfg" \
                   && cmp -s "$TARGET/boot/grub/grub.cfg" "$DST_BOOT/grub.cfg"; then
                    chmod 0644 "$DST_CFG_DIR/grub.cfg" "$DST_BOOT/grub.cfg" 2>/dev/null \
                        || echo "UYARI: ESP üzerindeki GRUB menü dosyasının izinleri ayarlanamadı." >&2
                else
                    echo "UYARI: Hedef GRUB menüsü ESP'ye kopyalanamadı veya doğrulanamadı ($med)." >&2
                fi
            else
                echo "UYARI: Hedef /boot/grub/grub.cfg bulunamadı; ESP kopyası oluşturulmadı ($med)." >&2
            fi
            echo "BILGI: İmzalı shim/GRUB ESP/EFI/BOOT yedeğine kopyalandı (SecureBoot=$SB_ENABLED, $med)."
            EFI_FALLBACK_DONE=1
            break
        else
            rm -f "$TMP_SHIM" "$TMP_GRUB" 2>/dev/null || true
            echo "UYARI: İmzalı shim/GRUB ESP/EFI/BOOT yedeğine kopyalanamadı ($med)." >&2
        fi
    done
    if [ "$EFI_FALLBACK_DONE" -ne 1 ]; then
        echo "BILGI: İmzalı Secure Boot yedeği kopyalanmadı; UEFI kurulumu ESP/EFI/MelesOS ile devam ediyor."
    fi
fi

# ------------------------------------------------------------------------------
# Kurulum sonu doğrulaması: gerçekten diske yazıldı mı?
# Bu kontrol olmadan arayüz başarı göstermemeli.
# ------------------------------------------------------------------------------
if [ ! -s "$TARGET/boot/grub/grub.cfg" ]; then
    echo "ERROR: Kurulum tamamlanamadı: hedefte /boot/grub/grub.cfg oluşmadı." >&2
    exit 10
fi
if [ ! -f "$TARGET/etc/os-release" ]; then
    echo "ERROR: Kurulum tamamlanamadı: hedef sistemde /etc/os-release bulunamadı." >&2
    exit 11
fi
if ! compgen -G "$TARGET/boot/vmlinuz*" >/dev/null 2>&1 && [ ! -e "$TARGET/boot/vmlinuz" ]; then
    echo "ERROR: Kurulum tamamlanamadı: hedefte çekirdek görüntüsü (/boot/vmlinuz*) bulunamadı." >&2
    exit 12
fi
if ! compgen -G "$TARGET/boot/initrd.img*" >/dev/null 2>&1 && [ ! -e "$TARGET/boot/initrd.img" ]; then
    echo "ERROR: Kurulum tamamlanamadı: hedefte başlangıç ramdiski (/boot/initrd.img*) bulunamadı." >&2
    exit 15
fi

sync
log_pct 100 "Kurulum başarıyla tamamlandı! GRUB menüsü ve sistem dosyaları doğrulandı."
echo "INSTALL_OK"

# tee'nin son satırları diske yazması için kısa bekleme; ardından günlüğü
# hedef sisteme tam haliyle kopyala.
sleep 0.2
mkdir -p "$TARGET/var/log"
if [ -n "$LOG_FILE" ] && [ -f "$LOG_FILE" ]; then
    cp -f "$LOG_FILE" "$TARGET/var/log/meles-kurulum.log" 2>/dev/null || true
    chmod 0644 "$TARGET/var/log/meles-kurulum.log" 2>/dev/null || true
fi
sync
exit 0
