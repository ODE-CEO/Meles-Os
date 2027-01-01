#!/bin/bash
# ------------------------------------------------------------------------------
# MODÜL 1: LIVE-BUILD YAPILANDIRMASI VE PAKET LİSTELERİ (TITANIUM UI EDITION)
# ------------------------------------------------------------------------------
echo ">>> [4/11] lb config ile Debian omurgası inşa ediliyor..."

lb config \
    --distribution bookworm \
    --architecture amd64 \
    --archive-areas "main contrib non-free non-free-firmware" \
    --linux-packages "linux-image" \
    --bootloaders "grub-efi,syslinux" \
    --apt-indices true \
    --apt-recommends false \
    --apt-secure false \
    --cache true \
    --cache-packages true \
    --cache-stages "bootstrap chroot" \
    --bootappend-live "boot=live components locales=tr_TR.UTF-8 keyboard-layouts=tr quiet splash loglevel=3 systemd.show_status=false rd.systemd.show_status=false vt.global_cursor_default=0 panic=10 panic_print=0x3f noprompt hostname=demo live-config.hostname=demo live-config.user-fullname=Meles_Os_Kullanici live-config.username=meles"

echo ">>> GRUB ve Syslinux için siyah-beyaz, M logolu açılış görseli hazırlanıyor..."
mkdir -p config/bootloaders/isolinux
mkdir -p config/bootloaders/grub-pc
convert -size 640x480 xc:'#050a14' -sparse-color Barycentric '0,0 #050a14 0,479 #0d2036' \
    -fill 'rgba(56,189,248,0.10)' -draw 'circle 320,150 320,350' \
    -fill 'rgba(5,10,20,0.45)' -stroke 'rgba(56,189,248,0.45)' -strokewidth 1 \
    -draw 'roundrectangle 40,150 600,452 14,14' \
    \( "$ASIL_DIZIN/meleslogo.png" -trim +repage -resize 108x108 \) \
    -gravity North -geometry +0+20 -composite \
    -fill '#f8fafc' -font DejaVu-Sans-Bold -pointsize 30 \
    -gravity North -annotate +0+138 "MELES OS" \
    -fill '#93c5fd' -font DejaVu-Sans -pointsize 15 \
    -annotate +0+178 "Canli oturum veya kurulum" \
    -type TrueColor -depth 8 PNG24:config/bootloaders/isolinux/splash.png
convert -size 1600x900 xc:'#050a14' -sparse-color Barycentric '0,0 #050a14 0,899 #0d2036' \
    -fill 'rgba(56,189,248,0.09)' -draw 'circle 800,300 800,700' \
    -fill 'rgba(5,10,20,0.50)' -stroke 'rgba(56,189,248,0.45)' -strokewidth 2 \
    -draw 'roundrectangle 380,290 1220,850 24,24' \
    \( "$ASIL_DIZIN/meleslogo.png" -trim +repage -resize 180x180 \) \
    -gravity North -geometry +0+105 -composite \
    -fill '#f8fafc' -font DejaVu-Sans-Bold -pointsize 52 \
    -gravity North -annotate +0+300 "MELES OS" \
    -fill '#93c5fd' -font DejaVu-Sans -pointsize 24 \
    -annotate +0+368 "CANLI OTURUM  |  KURULUM" \
    -type TrueColor -depth 8 \
    PNG24:config/bootloaders/grub-pc/splash.png

echo ">>> [5/11] Zenginleştirilmiş Paket Listeleri Sisteme Dahil Ediliyor..."
mkdir -p config/package-lists

echo ">>> [5/11] Birleşik Meles OS paket listesi yazılıyor (GNOME + XFCE + KDE Plasma, kurulumda seçilir)..."

cat << 'PKGEOF' > config/package-lists/desktop.list.chroot
# Meles OS minimal canli sistem paket listesi.
# Opsiyonel uygulamalar (tarayici, ofis, oyun, gelistirme araclari vb.) canli
# ISO'ya dahil edilmez; kurulumda Ek Yazilim adiminda secilirse hedef sisteme
# internetten kurulur.

# --- TEMEL SISTEM VE GUC YONETIMI ---
synaptic
user-setup
zstd
ca-certificates
zram-tools
earlyoom
power-profiles-daemon
libgtk-3-bin
libnotify-bin
locales
keyboard-configuration
console-setup

# --- GNOME (VARSAYILAN MASAUSTU) ---
gdm3
mutter
gnome-session
gnome-shell
gnome-shell-extension-dashtodock
gnome-shell-extension-arc-menu
gnome-shell-extension-appindicator
gnome-shell-extension-caffeine
gnome-shell-extension-desktop-icons-ng
gir1.2-gmenu-3.0
gnome-screenshot
gnome-system-monitor
gnome-keyring
libpam-gnome-keyring
gnome-themes-extra
gir1.2-ayatanaappindicator3-0.1
gnome-terminal
nautilus

# --- KDE PLASMA ---
sddm
sddm-theme-breeze
plasma-workspace
plasma-desktop
plasma-nm
plasma-pa
plasma-systemmonitor
powerdevil
kscreen
systemsettings
kde-config-gtk-style
kde-config-screenlocker
kde-cli-tools
kde-style-breeze
breeze
breeze-icon-theme
breeze-gtk-theme
kwin-x11
kwin-common
dolphin
konsole
kate
ark
kde-spectacle
polkit-kde-agent-1

# --- XFCE ---
lightdm
lightdm-gtk-greeter
lightdm-gtk-greeter-settings
xfce4
xfce4-whiskermenu-plugin
xfce4-pulseaudio-plugin
xfce4-power-manager
xfce4-notifyd
xfce4-screenshooter
xfce4-taskmanager
xfce4-terminal
thunar
thunar-archive-plugin
thunar-volman
mousepad
ristretto

# --- MELES AQUA MASAUSTU ---
plank

# --- FLUTBOX (ULTRA HAFIF MASAUSTU) ---
# Fluxbox tabanli hafif oturum: alt panel tint2, baslatici rofi, terminal xterm, duvar kagidi feh.
# xcompmgr: yuvarlatilmis ve yari saydam tint2 panel koseleri ile hafif golgeler icin kompozitor.
# lxappearance/arandr: arka planda RAM harcamayan hazir GTK tema/simge ve ekran ayar araclari.
# xterm ayrica gorsel kurtarma menusunun terminal eylemi icin de kullanilir.
fluxbox
tint2
rofi
xterm
feh
xcompmgr
lxappearance
arandr

# --- ORTAK MASAUSTU BILESENLERI ---
gvfs
gvfs-backends
librsvg2-common
network-manager-gnome
policykit-1-gnome
udisks2
upower
at-spi2-core
xdg-user-dirs
arc-theme

# --- UYGULAMA MAGAZASI ALTYAPISI (GNOME SOFTWARE YOK, HAFIF FLATPAK CLI) ---
flatpak

# --- TEMA, SIMGE VE YAZI TIPLERI ---
papirus-icon-theme
fonts-inter
fonts-cantarell
fonts-jetbrains-mono
fonts-dejavu-core
dconf-cli
uuid-runtime

# --- KIOSK VE X11 GEREKSINIMLERI ---
xinit
xserver-xorg
xserver-xorg-legacy
x11-xserver-utils
x11-xkb-utils
xinput
dbus-x11

# --- SES VE AG YONETIMI ---
pipewire
pipewire-audio-client-libraries
pipewire-pulse
wireplumber
alsa-utils
pavucontrol
bluez
bluez-firmware

# --- EKRAN KARTI VE EVRENSEL AG SURUCULERI ---
firmware-amd-graphics
xserver-xorg-video-amdgpu
xserver-xorg-video-nouveau
xserver-xorg-video-intel
firmware-misc-nonfree
firmware-iwlwifi
firmware-realtek

# --- YEDEKLEME VE KURTARMA ARACLARI ---
rsync
smartmontools
parted
ntfs-3g
dosfstools
squashfs-tools
kexec-tools

# --- KURTARMA MENUSU (C++/Qt5) VE IKILI DERLEME ARACLARI ---
build-essential
pkg-config
qtbase5-dev
shc
cython3
python3-dev
file

# --- GRAFIK VE DONANIM ARACLARI ---
mesa-utils
lm-sensors
pciutils
intel-media-va-driver
mesa-vulkan-drivers
vulkan-tools
psmisc
procps

# --- PYTHON VE MELES MOTORU GEREKSINIMLERI ---
python3
python3-pyqt5
python3-psutil
python3-pil
plymouth
plymouth-themes
plymouth-label

# --- SISTEM ARACLARI, HIZLI ERISIM VE YONETIM ---
grub2-common
grub-common
grub-pc-bin
grub-efi-amd64-bin
os-prober
efibootmgr
zenity
yad
jq
imagemagick
gsettings-desktop-schemas
wget
curl
p7zip-full
PKGEOF

# ==============================================================================
# FLATPAK FLATHUB DEPOSUNU DOĞRUDAN SİSTEME GÖMME KANCASI
# ==============================================================================
mkdir -p config/hooks/normal
cat << 'FLATOEF' > config/hooks/normal/06-flathub-setup.hook.chroot
#!/bin/sh
echo "[HOOK-06] Flathub resmi deposu sisteme kalıcı olarak tanıtılıyor..."
if command -v update-ca-certificates >/dev/null 2>&1; then
    update-ca-certificates >/dev/null 2>&1 || true
fi
if command -v flatpak >/dev/null 2>&1; then
    mkdir -p /var/lib/flatpak /etc/flatpak/remotes.d 2>/dev/null || true
    i=1
    while [ "$i" -le 3 ]; do
        if flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo; then
            break
        fi
        echo "[HOOK-06] UYARI: Flathub deposu eklenemedi (deneme $i/3)." >&2
        sleep 2
        i=$((i + 1))
    done
    flatpak remotes --system 2>/dev/null || true
else
    echo "[HOOK-06] UYARI: flatpak komutu bulunamadı; Flathub deposu eklenemedi." >&2
fi
exit 0
FLATOEF
chmod +x config/hooks/normal/06-flathub-setup.hook.chroot

cat << 'CLEANHOOKEOF' > config/hooks/normal/98-cleanup-apt.hook.chroot
#!/bin/sh
echo "[HOOK-98] Paket önbelleği ve geçici dosyalar temizleniyor..."
apt-get clean || true
rm -rf /var/cache/apt/archives/*.deb /var/cache/apt/archives/partial/*.deb /tmp/* /var/tmp/* 2>/dev/null || true
CLEANHOOKEOF
chmod +x config/hooks/normal/98-cleanup-apt.hook.chroot
