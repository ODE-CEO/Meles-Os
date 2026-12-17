#!/bin/bash
# ==============================================================================
# MELES OS KURULUM - ARKA PLAN KURULUM MOTORU
# Canlı ISO (filesystem.squashfs) ortamında gerçek disk kurulumu yapar.
# ==============================================================================

set -euo pipefail

MODE="${1:-}"
if [ "$MODE" != "--install" ]; then
    echo "Kullanım: $0 --install <disk> <kullanici> <sifre_b64> <hostname> <autologin> <sistem_turu> <paketler_csv> <surucu_kur> <timezone> <keymap> <dconf_dump_file>" >&2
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

TARGET="/mnt/meles_target"
SQUASHFS=""
for candidate in \
    /run/live/medium/live/filesystem.squashfs \
    /lib/live/mount/medium/live/filesystem.squashfs \
    /run/live/rootfs/filesystem.squashfs; do
    if [ -f "$candidate" ]; then
        SQUASHFS="$candidate"
        break
    fi
done

log_pct() {
    local pct="$1"
    local msg="$2"
    printf 'PROGRESS:%s:%s\n' "$pct" "$msg"
}

cleanup() {
    set +e
    for mp in "$TARGET/sys/firmware/efi/efivars" "$TARGET/dev/pts" "$TARGET/dev" "$TARGET/proc" "$TARGET/sys" "$TARGET/run" "$TARGET/boot/efi" "$TARGET"; do
        if mountpoint -q "$mp" 2>/dev/null; then
            umount -lf "$mp" 2>/dev/null || true
        fi
    done
}
trap cleanup EXIT

if [ -z "$SQUASHFS" ]; then
    echo "ERROR: Canlı sistem görüntüsü (filesystem.squashfs) bulunamadı. Gerçek kurulum yalnızca Meles OS Canlı ISO oturumunda yapılabilir." >&2
    exit 2
fi

if [ "$EUID" -ne 0 ]; then
    echo "ERROR: Gerçek disk kurulumu yönetici (root) yetkisi gerektirir." >&2
    exit 3
fi

if [ -z "$DISK" ] || [ ! -b "$DISK" ]; then
    echo "ERROR: Geçerli bir hedef disk seçilmedi: '$DISK'" >&2
    exit 4
fi

PASSWORD=$(printf '%s' "$PASS_B64" | base64 -d 2>/dev/null || true)
[ -n "$PASSWORD" ] || PASSWORD="meles"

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
sleep 2

if [[ "$DISK" == *"nvme"* ]] || [[ "$DISK" == *"mmcblk"* ]] || [[ "$DISK" == *"loop"* ]]; then
    EFI_PART="${DISK}p2"
    ROOT_PART="${DISK}p3"
else
    EFI_PART="${DISK}2"
    ROOT_PART="${DISK}3"
fi

log_pct 12 "Dosya sistemleri biçimlendiriliyor (FAT32 EFI + EXT4 Kök)..."
mkfs.fat -F 32 -n MELES_EFI "$EFI_PART"
mkfs.ext4 -F -L MELES_OS "$ROOT_PART"

mkdir -p "$TARGET"
mount "$ROOT_PART" "$TARGET"
mkdir -p "$TARGET/boot/efi"
mount "$EFI_PART" "$TARGET/boot/efi"

log_pct 20 "Meles OS temel sistemi hedef diske aktarılıyor (unsquashfs)..."
TOTAL_FILES=$(unsquashfs -l "$SQUASHFS" 2>/dev/null | wc -l || echo 100000)
[ "$TOTAL_FILES" -lt 100 ] && TOTAL_FILES=100000

unsquashfs -f -d "$TARGET" "$SQUASHFS" &
UNSQUASH_PID=$!
while kill -0 "$UNSQUASH_PID" 2>/dev/null; do
    EXTRACTED=$(find "$TARGET" -xdev 2>/dev/null | wc -l || echo 0)
    PCT=$((20 + (EXTRACTED * 45) / TOTAL_FILES))
    [ "$PCT" -gt 65 ] && PCT=65
    log_pct "$PCT" "Sistem dosyaları kopyalanıyor... (%$PCT)"
    sleep 2
done
wait "$UNSQUASH_PID"

log_pct 68 "fstab ve çekirdek dosya sistemi bağlamaları oluşturuluyor..."
ROOT_UUID=$(blkid -s UUID -o value "$ROOT_PART")
EFI_UUID=$(blkid -s UUID -o value "$EFI_PART")
cat > "$TARGET/etc/fstab" << FSTAB_EOF
# /etc/fstab: Meles OS Kurulum tarafından oluşturuldu
UUID=$ROOT_UUID  /          ext4  errors=remount-ro  0  1
UUID=$EFI_UUID   /boot/efi  vfat  umask=0077         0  1
FSTAB_EOF

for d in dev dev/pts proc sys run; do
    mkdir -p "$TARGET/$d"
done
mount --bind /dev "$TARGET/dev"
mount --bind /dev/pts "$TARGET/dev/pts"
mount --bind /proc "$TARGET/proc"
mount --bind /sys "$TARGET/sys"
if [ -d /sys/firmware/efi/efivars ]; then
    mount --bind /sys/firmware/efi/efivars "$TARGET/sys/firmware/efi/efivars" 2>/dev/null || true
fi
cp -L /etc/resolv.conf "$TARGET/etc/resolv.conf" 2>/dev/null || true

log_pct 74 "Bilgisayar adı, saat dilimi, klavye ve kullanıcı hesabı yapılandırılıyor..."
echo "$HOSTNAME_NEW" > "$TARGET/etc/hostname"
sed -i "s/demo/$HOSTNAME_NEW/g; s/debian/$HOSTNAME_NEW/g" "$TARGET/etc/hosts" 2>/dev/null || true
if ! grep -q "$HOSTNAME_NEW" "$TARGET/etc/hosts" 2>/dev/null; then
    printf '127.0.1.1\t%s\n' "$HOSTNAME_NEW" >> "$TARGET/etc/hosts"
fi

chroot "$TARGET" /bin/bash -c "
    set -e
    ln -sf /usr/share/zoneinfo/$TIMEZONE /etc/localtime
    echo '$TIMEZONE' > /etc/timezone
    if [ -f /etc/default/keyboard ]; then
        sed -i 's/^XKBLAYOUT=.*/XKBLAYOUT=\"$KEYMAP\"/' /etc/default/keyboard
    fi
    if id meles >/dev/null 2>&1 && [ '$USERNAME' != 'meles' ]; then
        userdel -r meles 2>/dev/null || true
    fi
    if ! id '$USERNAME' >/dev/null 2>&1; then
        useradd -m -s /bin/bash -G sudo,audio,video,dialout,plugdev,netdev,users '$USERNAME'
    fi
    echo '$USERNAME:$PASSWORD' | chpasswd
    cp -a /etc/skel/. '/home/$USERNAME/' 2>/dev/null || true
    chown -R '$USERNAME:$USERNAME' '/home/$USERNAME'
"

# GDM3 (GNOME) autologin yapılandırması
if [ -f "$TARGET/etc/gdm3/custom.conf" ]; then
    if [ "$AUTOLOGIN" = "1" ]; then
        sed -i '/^AutomaticLoginEnable=/d; /^AutomaticLogin=/d' "$TARGET/etc/gdm3/custom.conf"
        if grep -q '^\[daemon\]' "$TARGET/etc/gdm3/custom.conf"; then
            sed -i "/^\[daemon\]/a AutomaticLoginEnable=true\nAutomaticLogin=$USERNAME" "$TARGET/etc/gdm3/custom.conf"
        fi
    else
        sed -i 's/^AutomaticLoginEnable=.*/AutomaticLoginEnable=false/' "$TARGET/etc/gdm3/custom.conf"
    fi
fi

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
user-session=xfce
LIGHTDM_INST_EOF
    else
        cat > "$TARGET/etc/lightdm/lightdm.conf.d/10-meles.conf" << 'LIGHTDM_INST_EOF'
[Seat:*]
user-session=xfce
LIGHTDM_INST_EOF
    fi
fi

# Kullanıcının canlı masaüstünde Meles İnce Ayar ile yaptığı dconf tercihlerini aktar
if [ -n "$DCONF_DUMP" ] && [ -f "$DCONF_DUMP" ]; then
    mkdir -p "$TARGET/etc/dconf/db/local.d"
    cp "$DCONF_DUMP" "$TARGET/etc/dconf/db/local.d/90-meles-installer-tweaks"
    chroot "$TARGET" dconf update 2>/dev/null || true
fi

log_pct 80 "Canlı oturum paketleri temizleniyor ve seçilen yazılımlar kontrol ediliyor..."
chroot "$TARGET" /bin/bash -c "
    apt-mark manual plymouth plymouth-themes plymouth-label 2>/dev/null || true
    DEBIAN_FRONTEND=noninteractive apt-get purge -y live-boot live-config live-config-systemd live-tools 2>/dev/null || true
    DEBIAN_FRONTEND=noninteractive apt-get autoremove -y 2>/dev/null || true
"

# Sistem türü ve seçilen ek paketler (internet varsa kur, yoksa kuruluma zarar verme)
EXTRA_PKGS=""
case "$SYSTEM_TYPE" in
    "Oyun"*)
        EXTRA_PKGS="steam-installer lutris wine winetricks cabextract gamemode mangohud goverlay"
        ;;
    "Geliştirici"*)
        EXTRA_PKGS="geany git build-essential python3-venv python3-pip meld shellcheck vim"
        ;;
    "Sunucu"*)
        EXTRA_PKGS="openssh-server htop tmux ufw curl"
        ;;
esac

if [ -n "$PACKAGES_CSV" ]; then
    EXTRA_PKGS="$EXTRA_PKGS ${PACKAGES_CSV//,/ }"
fi

if [ "$INSTALL_DRIVERS" = "1" ] && command -v lspci >/dev/null 2>&1; then
    if lspci | grep -qi nvidia; then
        EXTRA_PKGS="$EXTRA_PKGS nvidia-driver firmware-misc-nonfree"
    elif lspci | grep -Eqi 'amd|radeon'; then
        EXTRA_PKGS="$EXTRA_PKGS xserver-xorg-video-amdgpu firmware-amd-graphics mesa-vulkan-drivers"
    elif lspci | grep -qi intel; then
        EXTRA_PKGS="$EXTRA_PKGS xserver-xorg-video-intel mesa-vulkan-drivers intel-media-va-driver"
    fi
fi

if [ -n "${EXTRA_PKGS// /}" ]; then
    log_pct 85 "Seçilen ek yazılımlar ve sürücüler kuruluyor..."
    chroot "$TARGET" /bin/bash -c "
        if ping -q -c 1 -W 2 8.8.8.8 >/dev/null 2>&1; then
            dpkg --add-architecture i386 2>/dev/null || true
            DEBIAN_FRONTEND=noninteractive apt-get update -qq || true
            for pkg in $EXTRA_PKGS; do
                if [[ \"\$pkg\" == flatpak:* ]]; then
                    flatpak install -y --noninteractive flathub \"\${pkg#flatpak:}\" 2>/dev/null || true
                else
                    DEBIAN_FRONTEND=noninteractive apt-get install -y \"\$pkg\" 2>/dev/null || true
                fi
            done
        else
            echo 'İnternet bağlantısı yok; çevrimiçi ek paketler atlandı.'
        fi
    "
fi

log_pct 92 "Boot animasyonu (Plymouth) ve önyükleyici (GRUB) yapılandırılıyor..."
chroot "$TARGET" /bin/bash -c "
    set -e
    glib-compile-schemas /usr/share/glib-2.0/schemas/ 2>/dev/null || true
    dconf update 2>/dev/null || true
    [ -x /usr/local/bin/meles-post-install.sh ] && /usr/local/bin/meles-post-install.sh || true

    # Kurulum kısayollarını kurulan sistemden temizle
    rm -f /home/*/Desktop/Meles_OS_Kurulum.desktop \
          /home/*/Masaüstü/Meles_OS_Kurulum.desktop \
          /usr/share/applications/Meles_OS_Kurulum.desktop \
          /etc/skel/Desktop/Meles_OS_Kurulum.desktop \
          /etc/skel/Masaüstü/Meles_OS_Kurulum.desktop 2>/dev/null || true

    systemctl disable meles-kiosk.service 2>/dev/null || true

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
        plymouth-set-default-theme meles 2>/dev/null || true
    fi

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
GRUB_DISTRIBUTOR=\"Meles OS\"
GRUB_CMDLINE_LINUX_DEFAULT=\"quiet splash loglevel=3 systemd.show_status=false rd.systemd.show_status=false vt.global_cursor_default=0\"
GRUB_CMDLINE_LINUX=\"\"
GRUB_GFXMODE=auto
GRUB_GFXPAYLOAD_LINUX=keep
GRUB_THEME=\"/usr/share/grub/themes/meles/theme.txt\"
GRUB_DEF_EOF

    # GRUB araçları hedef sistemde yoksa canlı ortam paketlerinden kur
    if ! command -v grub-install >/dev/null 2>&1 || [ ! -d /usr/lib/grub/i386-pc ]; then
        DEBIAN_FRONTEND=noninteractive apt-get install -y grub-pc-bin grub-efi-amd64-bin 2>/dev/null || true
    fi
    mkdir -p /boot/efi
    GRUB_OK=0
    if [ -d /sys/firmware/efi ]; then
        if grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=MelesOS --recheck; then
            GRUB_OK=1
        fi
    fi
    if [ \"\$GRUB_OK\" -eq 0 ]; then
        grub-install --target=i386-pc '$DISK' --recheck && GRUB_OK=1
    fi
    update-initramfs -u -k all 2>/dev/null || true
    update-grub
    if [ \"\$GRUB_OK\" -ne 1 ]; then
        echo 'UYARI: GRUB kurulumu tamamlanamadı; sistem açılmayabilir.' >&2
    fi
"

log_pct 100 "Kurulum başarıyla tamamlandı!"
exit 0
