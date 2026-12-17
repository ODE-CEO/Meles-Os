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
    --apt-secure false \
    --cache true \
    --cache-packages true \
    --cache-stages "bootstrap chroot" \
    --bootappend-live "boot=live components locales=tr_TR.UTF-8 keyboard-layouts=tr quiet splash loglevel=3 systemd.show_status=false rd.systemd.show_status=false vt.global_cursor_default=0 noprompt hostname=demo live-config.hostname=demo live-config.user-fullname=Meles_Os_Kullanici live-config.username=meles"

echo ">>> GRUB ve Syslinux için siyah-beyaz, M logolu açılış görseli hazırlanıyor..."
mkdir -p config/bootloaders/isolinux
mkdir -p config/bootloaders/grub-pc
convert -size 640x480 xc:'#050505' \
    \( "$ASIL_DIZIN/meleslogo.png" -trim +repage -resize 145x145 \) \
    -gravity North -geometry +0+48 -composite \
    -fill white -font DejaVu-Sans-Bold -pointsize 30 \
    -gravity North -annotate +0+218 "MELES OS" \
    -fill '#b8b8b8' -font DejaVu-Sans -pointsize 16 \
    -annotate +0+263 "Canli oturum veya kurulumu secin" \
    -type TrueColor -depth 8 PNG24:config/bootloaders/isolinux/splash.png
convert -size 1600x900 xc:'#050505' \
    \( "$ASIL_DIZIN/meleslogo.png" -trim +repage -resize 220x220 \) \
    -gravity North -geometry +0+150 -composite \
    -fill white -font DejaVu-Sans-Bold -pointsize 52 \
    -gravity North -annotate +0+405 "MELES OS" \
    -fill '#b8b8b8' -font DejaVu-Sans -pointsize 24 \
    -annotate +0+470 "CANLI OTURUM  |  KURULUM" \
    -stroke '#777777' -strokewidth 2 -fill none \
    -draw 'roundrectangle 650,565 950,575 5,5' \
    -stroke none -fill white -draw 'roundrectangle 652,567 720,573 3,3' \
    -type TrueColor -depth 8 \
    PNG24:config/bootloaders/grub-pc/splash.png

echo ">>> [5/11] Zenginleştirilmiş Paket Listeleri Sisteme Dahil Ediliyor..."
mkdir -p config/package-lists

MELES_MASAUSTU="${MELES_MASAUSTU:-gnome}"
if [ "$MELES_MASAUSTU" = "kde" ]; then
    echo ">>> [5/11] Masaüstü görünümü: KDE Plasma paket listesi yazılıyor..."

    cat << 'PKGEOF' > config/package-lists/desktop.list.chroot
firefox-esr
synaptic
zram-tools
earlyoom
power-profiles-daemon
libgtk-3-bin
libnotify-bin

# --- MASAÜSTÜ: KDE PLASMA GÖRÜNÜMÜ ---
sddm
sddm-theme-breeze
kde-plasma-desktop
kde-baseapps
plasma-workspace
plasma-desktop
plasma-nm
plasma-pa
plasma-systemmonitor
plasma-workspace-wallpapers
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
kmenuedit
kfind
dolphin
dolphin-plugins
konsole
kate
gwenview
ark
kde-spectacle
polkit-kde-agent-1
papirus-icon-theme
fonts-noto-core
fonts-inter
fonts-jetbrains-mono
fonts-firacode
fonts-dejavu-core
dconf-cli
uuid-runtime

# --- KIOSK VE X11 GEREKSİNİMLERİ ---
xinit
xserver-xorg
xserver-xorg-legacy
x11-xserver-utils
dbus-x11

# --- SES VE AĞ YÖNETİMİ ---
pipewire
pipewire-audio-client-libraries
pipewire-pulse
wireplumber
alsa-utils
pavucontrol
bluez
bluez-firmware

# --- EKRAN KARTI VE EVRENSEL AĞ SÜRÜCÜLERİ ---
firmware-amd-graphics
xserver-xorg-video-amdgpu
xserver-xorg-video-nouveau
xserver-xorg-video-intel
firmware-misc-nonfree
firmware-iwlwifi
firmware-realtek

# --- UYGULAMA MAĞAZASI VE FLATPAK DESTEĞİ ---
plasma-discover
flatpak

# --- TELEFON BAĞLANTISI (HAZIR PAKETLER) ---
kdeconnect
adb

# --- YEDEKLEME VE KURTARMA ARAÇLARI ---
timeshift
deja-dup
rsync
smartmontools
gparted
parted
testdisk
ntfs-3g
dosfstools
squashfs-tools

# --- OFİS VE ÜRETKENLİK ---
okular

# --- GRAFİK VE DONANIM ARAÇLARI ---
goverlay
mangohud
vkbasalt
mesa-utils
lm-sensors
pciutils
intel-media-va-driver
mesa-vulkan-drivers
vulkan-tools
psmisc
procps

# --- YAZILIM GELİŞTİRME ---
geany
git

# --- PYTHON VE MELES MOTORU GEREKSİNİMLERİ ---
python3
python3-pyqt5
python3-psutil
python3-tk
python3-requests
python3-pip
python3-pil
plymouth
plymouth-themes

# --- SİSTEM ARAÇLARI, HIZLI ERİŞİM VE YÖNETİM ---
grub-pc-bin
grub-efi-amd64-bin
efibootmgr
xdotool
zenity
yad
imagemagick
ghostscript
gsettings-desktop-schemas
wget
curl
unrar
p7zip-full
vlc

# --- RAM VE İŞLEMCİ GÜÇ YÖNETİMİ ---
irqbalance
btop
PKGEOF
elif [ "$MELES_MASAUSTU" = "xfce" ]; then
    echo ">>> [5/11] Masaüstü görünümü: Modern XFCE paket listesi yazılıyor..."

    cat << 'PKGEOF' > config/package-lists/desktop.list.chroot
firefox-esr
synaptic
zram-tools
earlyoom
power-profiles-daemon
libgtk-3-bin
libnotify-bin

# --- MASAÜSTÜ: MODERN XFCE GÖRÜNÜMÜ ---
lightdm
lightdm-gtk-greeter
lightdm-gtk-greeter-settings
xfce4
xfce4-goodies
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
gvfs
gvfs-backends
mousepad
ristretto
evince
network-manager-gnome
blueman
policykit-1-gnome
arc-theme
gnome-themes-extra
papirus-icon-theme
fonts-noto-core
fonts-inter
fonts-jetbrains-mono
fonts-firacode
fonts-dejavu-core
dconf-cli
uuid-runtime

# --- KIOSK VE X11 GEREKSİNİMLERİ ---
xinit
xserver-xorg
xserver-xorg-legacy
x11-xserver-utils
dbus-x11

# --- SES VE AĞ YÖNETİMİ ---
pipewire
pipewire-audio-client-libraries
pipewire-pulse
wireplumber
alsa-utils
pavucontrol
bluez
bluez-firmware

# --- EKRAN KARTI VE EVRENSEL AĞ SÜRÜCÜLERİ ---
firmware-amd-graphics
xserver-xorg-video-amdgpu
xserver-xorg-video-nouveau
xserver-xorg-video-intel
firmware-misc-nonfree
firmware-iwlwifi
firmware-realtek

# --- UYGULAMA MAĞAZASI VE FLATPAK DESTEĞİ ---
gnome-software
gnome-software-plugin-flatpak
flatpak

# --- TELEFON BAĞLANTISI ---
kdeconnect
adb

# --- YEDEKLEME VE KURTARMA ARAÇLARI ---
timeshift
deja-dup
rsync
smartmontools
gparted
parted
testdisk
ntfs-3g
dosfstools
squashfs-tools

# --- GRAFİK VE DONANIM ARAÇLARI ---
goverlay
mangohud
vkbasalt
mesa-utils
lm-sensors
pciutils
intel-media-va-driver
mesa-vulkan-drivers
vulkan-tools
psmisc
procps

# --- YAZILIM GELİŞTİRME ---
geany
git

# --- PYTHON VE MELES MOTORU GEREKSİNİMLERİ ---
python3
python3-pyqt5
python3-psutil
python3-tk
python3-requests
python3-pip
python3-pil
plymouth
plymouth-themes

# --- SİSTEM ARAÇLARI, HIZLI ERİŞİM VE YÖNETİM ---
grub-pc-bin
grub-efi-amd64-bin
efibootmgr
xdotool
zenity
yad
imagemagick
ghostscript
gsettings-desktop-schemas
wget
curl
unrar
p7zip-full
vlc

# --- RAM VE İŞLEMCİ GÜÇ YÖNETİMİ ---
irqbalance
btop
PKGEOF
else
    echo ">>> [5/11] Masaüstü görünümü: GNOME paket listesi yazılıyor..."

    cat << 'PKGEOF' > config/package-lists/desktop.list.chroot
firefox-esr
synaptic
gnome-system-monitor
zram-tools
earlyoom
power-profiles-daemon
libgtk-3-bin

# --- MASAÜSTÜ, GÖRÜNÜM VE WINDOWS ARAYÜZ MOTORLARI ---
gdm3
gnome-session
gnome-shell
gnome-tweaks
gnome-shell-extension-dash-to-panel
gnome-shell-extension-arc-menu
gnome-shell-extension-appindicator
gnome-shell-extension-desktop-icons-ng
gnome-shell-extension-caffeine
gnome-screenshot
papirus-icon-theme
fonts-noto-core
fonts-inter
fonts-cantarell
fonts-jetbrains-mono
fonts-firacode
fonts-dejavu-core
dconf-cli
uuid-runtime

# --- KIOSK VE X11 GEREKSİNİMLERİ ---
mutter
xinit
xserver-xorg
xserver-xorg-legacy
x11-xserver-utils
dbus-x11

# --- SES VE AĞ YÖNETİMİ ---
pipewire
pipewire-audio-client-libraries
pipewire-pulse
wireplumber
alsa-utils
pavucontrol
bluez
bluez-firmware

# --- EKRAN KARTI VE EVRENSEL AĞ SÜRÜCÜLERİ ---
firmware-amd-graphics
xserver-xorg-video-amdgpu
xserver-xorg-video-nouveau
xserver-xorg-video-intel
firmware-misc-nonfree
firmware-iwlwifi
firmware-realtek

# --- UYGULAMA MAĞAZASI, APPINDICATOR VE FLATPAK DESTEĞİ ---
gnome-software
gnome-software-plugin-flatpak
flatpak
gir1.2-ayatanaappindicator3-0.1

# --- TELEFON BAĞLANTISI (HAZIR PAKETLER) ---
gnome-shell-extension-gsconnect
adb

# --- YEDEKLEME VE KURTARMA ARAÇLARI ---
timeshift
deja-dup
rsync
smartmontools
gparted
parted
testdisk
ntfs-3g
dosfstools
squashfs-tools

# --- OFİS VE ÜRETKENLİK ---
evince

# --- GRAFİK VE DONANIM ARAÇLARI ---
goverlay
mangohud
vkbasalt
mesa-utils
lm-sensors
pciutils
intel-media-va-driver
mesa-vulkan-drivers
vulkan-tools
psmisc
procps

# --- YAZILIM GELİŞTİRME ---
geany
git

# --- PYTHON VE MELES MOTORU GEREKSİNİMLERİ ---
python3
python3-pyqt5
python3-psutil
python3-tk
python3-requests
python3-pip
python3-pil
plymouth
plymouth-themes

# --- SİSTEM ARAÇLARI, HIZLI ERİŞİM VE YÖNETİM ---
grub-pc-bin
grub-efi-amd64-bin
efibootmgr
xdotool
zenity
yad
imagemagick
ghostscript
gsettings-desktop-schemas
policykit-1-gnome
wget
curl
unrar
p7zip-full
gnome-terminal
nautilus
gedit
vlc

# --- RAM VE İŞLEMCİ GÜÇ YÖNETİMİ ---
zram-tools
earlyoom
irqbalance
power-profiles-daemon
btop
PKGEOF
fi

# ==============================================================================
# FLATPAK FLATHUB DEPOSUNU DOĞRUDAN SİSTEME GÖMME KANCASI
# ==============================================================================
mkdir -p config/hooks/normal
cat << 'FLATOEF' > config/hooks/normal/06-flathub-setup.hook.chroot
#!/bin/sh
echo "[HOOK-06] Flathub resmi deposu sisteme kalıcı olarak tanıtılıyor..."
flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo || true
FLATOEF
chmod +x config/hooks/normal/06-flathub-setup.hook.chroot
