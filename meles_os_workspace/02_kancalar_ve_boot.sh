#!/bin/bash
# ------------------------------------------------------------------------------
# MODÜL 2: SİSTEM KANCALARI, BOOT ANİMASYONU VE GRUB/ISOLINUX HACKLERİ
# ------------------------------------------------------------------------------
echo ">>> [6/11] Sistem kancaları (Hooks) oluşturuluyor..."
mkdir -p config/hooks/normal

# Optional gaming packages are installed only when selected in Meles Kurulum.
rm -f config/hooks/normal/00-multiarch-wine-gaming.hook.chroot

MELES_MASAUSTU="${MELES_MASAUSTU:-gnome}"

# Kanca 2: Wayland'i Kapatıp X11 Zorlama (GNOME/GDM3)
# Kanca 2b: Otomatik oturum açma (GNOME/GDM3, KDE/SDDM veya XFCE/LightDM)
if [ "$MELES_MASAUSTU" = "kde" ]; then
    rm -f config/hooks/normal/01-disable-wayland.hook.chroot
    cat << 'HOOKEOF' > config/hooks/normal/01-enable-autologin.hook.chroot
#!/bin/sh
# KDE Plasma için SDDM: X11 oturumu ve otomatik giriş (meles / Plasma X11)
mkdir -p /etc/sddm.conf.d
cat > /etc/sddm.conf.d/10-meles.conf << 'SDDM_EOF'
[Autologin]
User=meles
Session=plasma.desktop
Relogin=false

[General]
DisplayServer=x11
Numlock=on

[Theme]
Current=meles
SDDM_EOF
HOOKEOF
    chmod +x config/hooks/normal/01-enable-autologin.hook.chroot
elif [ "$MELES_MASAUSTU" = "xfce" ]; then
    rm -f config/hooks/normal/01-disable-wayland.hook.chroot
    cat << 'HOOKEOF' > config/hooks/normal/01-enable-autologin.hook.chroot
#!/bin/sh
# XFCE için LightDM: otomatik giriş (meles / xfce) ve koyu tema
mkdir -p /etc/lightdm/lightdm.conf.d
cat > /etc/lightdm/lightdm.conf.d/10-meles.conf << 'LIGHTDM_EOF'
[Seat:*]
autologin-user=meles
autologin-user-timeout=0
user-session=xfce
greeter-session=lightdm-gtk-greeter
LIGHTDM_EOF

cat > /etc/lightdm/lightdm-gtk-greeter.conf << 'GREETER_EOF'
[greeter]
theme-name=Arc-Dark
icon-theme-name=Papirus-Dark
font-name=Inter 11
background=/usr/share/backgrounds/meles/arkaplan5.png
default-user-image=/usr/share/icons/meleslogo.png
position=50%,center 50%,center
indicators=~host;~spacer;~clock;~spacer;~power
clock-format=%H:%M
GREETER_EOF
HOOKEOF
    chmod +x config/hooks/normal/01-enable-autologin.hook.chroot
else
    cat << 'HOOKEOF' > config/hooks/normal/01-disable-wayland.hook.chroot
#!/bin/sh
for CONF in /etc/gdm3/daemon.conf /etc/gdm3/custom.conf; do
    [ -f "$CONF" ] || continue
    sed -i '/^WaylandEnable=/d; /^#WaylandEnable=/d' "$CONF"
    if grep -q '^\[daemon\]' "$CONF"; then
        sed -i '/^\[daemon\]/a WaylandEnable=false' "$CONF"
    else
        printf '\n[daemon]\nWaylandEnable=false\n' >> "$CONF"
    fi
done
HOOKEOF
    chmod +x config/hooks/normal/01-disable-wayland.hook.chroot

    cat << 'HOOKEOF' > config/hooks/normal/01-enable-autologin.hook.chroot
#!/bin/sh
CONF=/etc/gdm3/custom.conf
mkdir -p /etc/gdm3
touch "$CONF"
sed -i '/^AutomaticLoginEnable=/d; /^AutomaticLogin=/d' "$CONF"
if grep -q '^\[daemon\]' "$CONF"; then
    sed -i '/^\[daemon\]/a AutomaticLoginEnable=true\nAutomaticLogin=meles' "$CONF"
else
    cat >> "$CONF" << 'GDM_EOF'
[daemon]
AutomaticLoginEnable=true
AutomaticLogin=meles
GDM_EOF
fi
HOOKEOF
    chmod +x config/hooks/normal/01-enable-autologin.hook.chroot
fi

# Kanca 3: PipeWire Otomatik Başlatma
cat << 'HOOKEOF' > config/hooks/normal/02-enable-pipewire.hook.chroot
#!/bin/sh
systemctl --global enable pipewire.socket || true
systemctl --global enable pipewire-pulse.socket || true
systemctl --global enable wireplumber.service || true
HOOKEOF
chmod +x config/hooks/normal/02-enable-pipewire.hook.chroot

# Kanca 4: Plymouth Font Ve Çevre Hazırlığı
cat << 'HOOKEOF' > config/hooks/normal/03-configure-plymouth-env.hook.chroot
#!/bin/sh
apt-get update -qq || true
apt-get install -y fonts-dejavu-core plymouth-label || true
mkdir -p /usr/share/plymouth/themes/meles
HOOKEOF
chmod +x config/hooks/normal/03-configure-plymouth-env.hook.chroot

# Kanca 5: Plymouth (Siyah-Beyaz Boot Ekranı)
cat << 'HOOKEOF' > config/hooks/normal/04-setup-plymouth.hook.chroot
#!/bin/sh
mkdir -p /etc/plymouth /etc/initramfs-tools/conf.d
cat > /etc/plymouth/plymouthd.conf << 'PLYCONF_EOF'
[Daemon]
Theme=meles
ShowDelay=0
DeviceTimeout=5
PLYCONF_EOF
echo "FRAMEBUFFER=y" > /etc/initramfs-tools/conf.d/splash
plymouth-set-default-theme meles
update-initramfs -u -k all || true
HOOKEOF
chmod +x config/hooks/normal/04-setup-plymouth.hook.chroot

rm -f config/hooks/normal/05-fix-calamares-purge.hook.chroot

# Kanca 7: Global Oyun Çevre Değişkenleri
cat << 'HOOKEOF' > config/hooks/normal/07-gaming-env-vars.hook.chroot
#!/bin/sh
echo "export MESA_GL_THREAD=true" >> /etc/environment
echo "export RADV_PERFTEST=aco" >> /etc/environment
HOOKEOF
chmod +x config/hooks/normal/07-gaming-env-vars.hook.chroot

# ==============================================================================
# SYSTEMD ACİL MOD TANILAMA EKRANI (GERÇEK KERNEL PANIC'İ DEĞİL)
# ==============================================================================
mkdir -p config/includes.chroot/usr/local/sbin
mkdir -p config/includes.chroot/etc/systemd/system/emergency.target.d
cp "$ASIL_DIZIN/meles-bsod.sh" config/includes.chroot/usr/local/sbin/meles-bsod.sh
chmod 0755 config/includes.chroot/usr/local/sbin/meles-bsod.sh

cat << 'BSOD_SERVICE_EOF' > config/includes.chroot/etc/systemd/system/meles-bsod.service
[Unit]
Description=Meles OS boot failure diagnostics
After=systemd-journald.service
Before=emergency.service
ConditionPathExists=/usr/local/sbin/meles-bsod.sh

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/meles-bsod.sh
StandardInput=tty
StandardOutput=tty
StandardError=tty
TTYPath=/dev/tty1
TTYReset=yes
TimeoutStartSec=40
BSOD_SERVICE_EOF

cat << 'BSOD_TARGET_EOF' > config/includes.chroot/etc/systemd/system/emergency.target.d/meles-bsod.conf
[Unit]
Wants=meles-bsod.service
BSOD_TARGET_EOF

# ==============================================================================
# KURTARMA MENÜSÜ (GRUB ve ISOLINUX'taki "Kurtarma menüsüne git" seçeneği)
# ==============================================================================
mkdir -p config/includes.chroot/usr/local/sbin
cp "$ASIL_DIZIN/meles-kurtarma.sh" config/includes.chroot/usr/local/sbin/meles-kurtarma.sh
chmod 0755 config/includes.chroot/usr/local/sbin/meles-kurtarma.sh

cat << 'RECOVERY_SERVICE_EOF' > config/includes.chroot/etc/systemd/system/meles-recovery.service
[Unit]
Description=Meles OS Kurtarma Menüsü
ConditionKernelCommandLine=meles_mode=recovery
After=local-fs.target plymouth-quit.service
Before=getty@tty1.service

[Service]
Type=oneshot
ExecStartPre=-/bin/plymouth quit
ExecStart=/usr/local/sbin/meles-kurtarma.sh
StandardInput=tty-force
StandardOutput=tty
StandardError=tty
TTYPath=/dev/tty1
TTYReset=yes
TTYVHangup=yes
TimeoutSec=0

[Install]
WantedBy=multi-user.target
RECOVERY_SERVICE_EOF

mkdir -p config/includes.chroot/etc/systemd/system/multi-user.target.wants
ln -sfn ../meles-recovery.service \
    config/includes.chroot/etc/systemd/system/multi-user.target.wants/meles-recovery.service

# ==============================================================================
# KIOSK KURULUM MODU (BİRLEŞMİŞ KURULUM KÖPRÜSÜ AKTİF)
# ==============================================================================
mkdir -p config/includes.chroot/etc/systemd/system
mkdir -p config/includes.chroot/usr/local/bin

cat << 'SYSEOF' > config/includes.chroot/etc/systemd/system/meles-kiosk.service
[Unit]
Description=Meles OS doğrudan kurulum arayüzü
After=systemd-user-sessions.service plymouth-quit-wait.service
ConditionKernelCommandLine=meles_mode=install

[Service]
User=root
Environment=DISPLAY=:0
ExecStart=/usr/local/bin/meles-kiosk-session.sh
Type=simple
StandardInput=tty-force
StandardOutput=journal
StandardError=journal
TTYPath=/dev/tty1
TTYReset=yes

[Install]
WantedBy=multi-user.target
SYSEOF

cat << 'SESSION_EOF' > config/includes.chroot/usr/local/bin/meles-kiosk-session.sh
#!/bin/bash
ACTION_FILE=/run/meles-install-action
rm -f "$ACTION_FILE"

/usr/bin/xinit /usr/local/bin/meles-kiosk.sh -- :0 vt1
ACTION=$(cat "$ACTION_FILE" 2>/dev/null || true)
rm -f "$ACTION_FILE"

case "$ACTION" in
   reboot)
       systemctl reboot
       ;;
   shutdown)
       systemctl poweroff
       ;;
   desktop|cancel|"")
       if systemctl list-unit-files --type=service 2>/dev/null | awk '{print $1}' | grep -qx 'sddm.service'; then
           systemctl start sddm.service
       elif systemctl list-unit-files --type=service 2>/dev/null | awk '{print $1}' | grep -qx 'lightdm.service'; then
           systemctl start lightdm.service
       else
           systemctl start gdm3.service
       fi
       ;;
esac
SESSION_EOF
chmod +x config/includes.chroot/usr/local/bin/meles-kiosk-session.sh

cat << 'SH_EOF' > config/includes.chroot/usr/local/bin/meles-kiosk.sh
#!/bin/bash
export DISPLAY=:0
export QT_QPA_PLATFORM=xcb
export QT_XCB_GL_INTEGRATION=none
if [ -d /usr/share/themes/Adwaita-dark ]; then
    export GTK_THEME="Adwaita-dark"
elif [ -d /usr/share/themes/Breeze-Dark ]; then
    export GTK_THEME="Breeze-Dark"
fi
export QT_STYLE_OVERRIDE="Fusion"
xsetroot -solid "#030508" -cursor_name left_ptr

if command -v mutter >/dev/null 2>&1; then
    dbus-run-session mutter --sm-disable &
    COMPOSITOR_PID=$!
elif command -v kwin_x11 >/dev/null 2>&1; then
    dbus-run-session kwin_x11 --replace &
    COMPOSITOR_PID=$!
elif command -v xfwm4 >/dev/null 2>&1; then
    dbus-run-session xfwm4 --compositor=on &
    COMPOSITOR_PID=$!
else
    COMPOSITOR_PID=""
fi
sleep 1

if [ -x /usr/local/bin/meles-kurulum ]; then
    /usr/local/bin/meles-kurulum --boot
else
    echo "Meles OS Kurulum başlatıcısı bulunamadı." >&2
    exit 1
fi

if [ -n "$COMPOSITOR_PID" ]; then
    kill "$COMPOSITOR_PID" 2>/dev/null || true
fi

echo "Kurulum arayüzü kapandı."
exit 0
SH_EOF
chmod +x config/includes.chroot/usr/local/bin/meles-kiosk.sh

rm -f config/includes.chroot/usr/local/bin/meles_install_controls.py

cat << 'INSTALL_UI_EOF' > config/includes.chroot/usr/local/bin/meles-install-ui.sh
#!/bin/bash
if ! grep -qw 'boot=live' /proc/cmdline; then
    exit 0
fi

# Install-mode boots use the dedicated kiosk service, not a second desktop
# autostart instance.
if grep -qw 'meles_mode=install' /proc/cmdline; then
    exit 0
fi

if [ ! -e /run/live/medium ] && [ ! -e /lib/live/mount/medium ]; then
    exit 0
fi
exec /usr/local/bin/meles-kurulum
INSTALL_UI_EOF
chmod +x config/includes.chroot/usr/local/bin/meles-install-ui.sh

# Install-mode boots use the kiosk service. Live desktops must never launch
# Calamares automatically or the live user will be interrupted by pkexec.
mkdir -p config/includes.chroot/etc/xdg/autostart
rm -f config/includes.chroot/etc/xdg/autostart/meles-kurulum-live.desktop

for eski_baslatici in meles-kurulum.desktop meles-auto-install.desktop; do
    cat > "config/includes.chroot/etc/xdg/autostart/$eski_baslatici" << 'AUTOSTART_EOF'
[Desktop Entry]
Type=Application
Hidden=true
NoDisplay=true
AUTOSTART_EOF
done

cat << 'HOOKEOF' > config/hooks/normal/08-enable-kiosk.hook.chroot
#!/bin/sh
echo "allowed_users=anybody" > /etc/X11/Xwrapper.config
echo "needs_root_rights=yes" >> /etc/X11/Xwrapper.config
systemctl enable meles-kiosk.service
HOOKEOF
chmod +x config/hooks/normal/08-enable-kiosk.hook.chroot

# ==============================================================================
# GNOME Animasyonları, Koyu Tema ve Şeffaflık (Blur) Kilidi (GNOME görünümü)
# ==============================================================================
if [ "$MELES_MASAUSTU" != "gnome" ]; then
    rm -f config/includes.chroot/usr/share/glib-2.0/schemas/98-meles-animations.gschema.override \
          config/hooks/normal/06-compile-animations.hook.chroot
else
mkdir -p config/includes.chroot/usr/share/glib-2.0/schemas
cat << 'GSCHEMAEOF' > config/includes.chroot/usr/share/glib-2.0/schemas/98-meles-animations.gschema.override
[org.gnome.desktop.interface]
enable-animations=true
color-scheme='prefer-dark'
gtk-theme='Adwaita-dark'

[org.gnome.mutter]
edge-tiling=true
attach-modal-dialogs=true
center-new-windows=true

[org.gnome.shell.extensions.blur-my-shell]
sigma=30
brightness=0.60
color=rgba(0, 0, 0, 0.40)
noise-amount=0.00
noise-lightness=0.00
hacks-level=1
blur-dash=true
blur-overview=true
blur-panel=true
blur-lockscreen=true

[org.gnome.shell.extensions.blur-my-shell.appfolder]
blur=true

[org.gnome.shell.extensions.blur-my-shell.panel]
blur=true
GSCHEMAEOF

cat << 'HOOKEOF' > config/hooks/normal/06-compile-animations.hook.chroot
#!/bin/sh
glib-compile-schemas /usr/share/glib-2.0/schemas/
HOOKEOF
chmod +x config/hooks/normal/06-compile-animations.hook.chroot
fi

echo ">>> [7/11] Özel uygulamalar ve Boot animasyonu enjekte ediliyor..."
mkdir -p config/includes.chroot/usr/share/plymouth/themes/meles

if [ -f "$ASIL_DIZIN/meleslogo.png" ]; then
    convert "$ASIL_DIZIN/meleslogo.png" -colorspace sRGB \
        "config/includes.chroot/usr/share/plymouth/themes/meles/meleslogo.png"
fi

THEME_DIR="config/includes.chroot/usr/share/plymouth/themes/meles"
    convert "$THEME_DIR/meleslogo.png" \
        -colorspace sRGB -trim +repage \
        -resize 112x112 -background '#000000' -gravity center -extent 128x128 \
        PNG32:"$THEME_DIR/meles-mark.png"
convert -size 72x72 xc:none \
    -stroke '#555555' -strokewidth 5 -fill none \
    -draw 'circle 36,36 36,5' \
    -stroke white -strokewidth 5 \
    -draw 'arc 5,5 67,67 0,95' \
    "$THEME_DIR/spinner-base.png"
for frame in $(seq 0 11); do
    angle=$((frame * 30))
    convert "$THEME_DIR/spinner-base.png" -background none -rotate "$angle" \
        -gravity center -extent 72x72 "$THEME_DIR/spinner-frame-$frame.png"
done
cat << 'PLYMOUTHEOF' > config/includes.chroot/usr/share/plymouth/themes/meles/meles.plymouth
[Plymouth Theme]
Name=Meles
Description=Siyah arka plan, M logosu ve dairesel yukleme animasyonu
ModuleName=script

[script]
ImageDir=/usr/share/plymouth/themes/meles
ScriptFile=/usr/share/plymouth/themes/meles/meles.script
PLYMOUTHEOF

cat << 'SCRIPTEOF' > config/includes.chroot/usr/share/plymouth/themes/meles/meles.script
Window.SetBackgroundTopColor(0, 0, 0);
Window.SetBackgroundBottomColor(0, 0, 0);

screen_width = Window.GetWidth();
screen_height = Window.GetHeight();
frame_count = 12;
for (i = 0; i < frame_count; i++)
    spinner_frames[i] = Image("spinner-frame-" + i + ".png");

logo_image = Image("meles-mark.png");
logo_sprite = Sprite(logo_image);
logo_x = screen_width / 2 - logo_image.GetWidth() / 2;
logo_y = screen_height / 2 - 105;
logo_sprite.SetPosition(logo_x, logo_y, 10);

spinner_sprite = Sprite(spinner_frames[0]);
spinner_sprite.SetPosition(screen_width / 2 - 36,
                           screen_height / 2 + 45, 10);
frame_counter = 0;
fun refresh_callback () {
    frame_counter++;
    t = frame_counter / 50.0;
    frame_index = Math.Int(t * 12) % frame_count;
    spinner_sprite.SetImage(spinner_frames[frame_index]);
}
Plymouth.SetRefreshFunction(refresh_callback);
SCRIPTEOF

# ==============================================================================
# GİZLİ EASTER EGG: GÜVENLİ MOD + Y/N/M PROTOKOLÜ (FLAPPY BIRD YAMASI)
# ==============================================================================
echo ">>> [HOOK] Gizli Ayarlar ve Güvenli Mod Y/N/M Protokolü Ekleniyor..."
cat << 'HOOKEOF' > config/hooks/normal/13-meles-secret.hook.chroot
#!/bin/sh
cat << 'SECRETEOF' > /usr/local/bin/meles-secret.sh
#!/bin/bash
export TERM=linux
exec < /dev/tty1 > /dev/tty1 2>&1

if command -v plymouth &> /dev/null; then
    plymouth quit
fi

clear
echo -e "\n\e[36m[ Meles System ]\e[0m Guvenli Mod Baslangici\n"
echo -ne "\e[33mGerçekten güvenli modda başlatmak istiyormusunuz? y/n: \e[0m"
IFS= read -r -n 1 key
echo ""

if [[ "$key" == "y" || "$key" == "Y" ]]; then
    echo -e "\e[32m[+] Guvenli mod baslatiliyor...\e[0m"
    sleep 1
    clear
    exit 0
elif [[ "$key" == "n" || "$key" == "N" ]]; then
    echo -e "\e[31m[-] Iptal edildi. Boot menusune donuluyor...\e[0m"
    sleep 1
    systemctl reboot -ff
elif [[ "$key" == "m" || "$key" == "M" ]]; then
    echo -e "\e[35m[!] Ozel protokol devrede...\e[0m"
    sleep 1
else
    echo -e "\e[33mGecersiz secim yapildi. Guvenli modla devam ediliyor...\e[0m"
    sleep 1
    clear
    exit 0
fi

play_flappy() {
    local w=40 h=15 bx=10 by=8 px=40 py=8 score=0 vel=0
    local old_tty=$(stty -g)
    stty -echo -icanon min 0 time 0
    tput civis
    
    clear
    echo -e "\n\e[33mOyun basliyor...\e[0m"
    for i in 3 2 1; do
        echo -ne "\r\e[32m$i...\e[0m "
        sleep 1
    done
    echo -e "\n\e[31mBASLA!\e[0m"
    sleep 0.5
    
    while true; do
        IFS= read -r -t 0.1 -n 1 input
        if [[ "$input" == $'\e' ]]; then break; fi
        if [[ "$input" == " " || "$input" == "w" || "$input" == "W" ]]; then vel=-2; fi
        
        by=$((by + vel))
        vel=$((vel + 1))
        px=$((px - 2))
        
        if [ $px -le 0 ]; then
            px=$w
            py=$((RANDOM % 7 + 4))
            score=$((score + 1))
        fi
        
        if [ $by -le 0 ] || [ $by -ge $h ]; then break; fi
        if [ $px -le $bx ] && [ $((px + 3)) -ge $bx ]; then
            if [ $by -lt $((py - 3)) ] || [ $by -gt $((py + 3)) ]; then break; fi
        fi
        
        local buffer="\e[H\n\e[36m Meles OS Failsafe\e[0m | \e[32mSkor: $score\e[0m | [Zipla: BOSLUK | Cikis: ESC]\n\n"
        for ((y=1; y<=h; y++)); do
            local line="  "
            for ((x=1; x<=w; x++)); do
                if [ $x -eq $bx ] && [ $y -eq $by ]; then
                    line+="\e[33m@\e[0m"
                elif [ $x -ge $px ] && [ $x -le $((px + 3)) ] && { [ $y -le $((py - 3)) ] || [ $y -ge $((py + 3)) ]; }; then
                    line+="\e[32m|\e[0m"
                else
                    line+=" "
                fi
            done
            buffer+="$line\n"
        done
        echo -ne "$buffer"
    done
    
    stty "$old_tty"
    tput cnorm
    clear
    echo -e "\n\e[31m   --- OYUN BITTI ---\e[0m\n"
    echo "   Skorun: $score"
    echo -e "\n   Devam etmek icin bir tusa basin..."
    IFS= read -r -n 1 -s
}

while true; do
    clear
    echo -e "\e[31m=========================================\e[0m"
    echo -e "\e[31m          GIZLI AYARLAR MENUSU           \e[0m"
    echo -e "\e[31m=========================================\e[0m"
    echo ""
    echo " 1) Baslatmaya Geri Don (Sistemi Ac)"
    echo " 2) Boot Menusune Geri Don (Yeniden Baslat)"
    echo " 3) Guvenli Modu 'Guvenli' Modda Ac"
    echo ""
    read -p " Seciminiz [1-3]: " secim

    case $secim in
        1) clear; exit 0 ;;
        2) clear; systemctl reboot -ff ;;
        3) play_flappy ;;
    esac
done
SECRETEOF
chmod +x /usr/local/bin/meles-secret.sh

cat << 'SYSEOF' > /etc/systemd/system/meles-secret.service
[Unit]
Description=Meles Secret Easter Egg
DefaultDependencies=no
After=sysinit.target local-fs.target
Before=basic.target
ConditionKernelCommandLine=meles_secret=1

[Service]
Type=oneshot
ExecStartPre=-/bin/plymouth quit
ExecStart=/usr/local/bin/meles-secret.sh
StandardInput=tty-force
StandardOutput=tty
TTYPath=/dev/tty1
TimeoutSec=0

[Install]
WantedBy=multi-user.target
SYSEOF
systemctl enable meles-secret.service
HOOKEOF
chmod +x config/hooks/normal/13-meles-secret.hook.chroot

# ==============================================================================
# BOOT MENÜSÜ HACK (UEFI VE LEGACY İÇİN DÜZELTME VE GİZLİ TETİKLEYİCİ)
# ==============================================================================
echo ">>> [HOOK] Orijinal Boot Menüsü Meles seçenekleriyle değiştiriliyor..."
mkdir -p config/hooks/live
cat << 'HOOKEOF' > config/hooks/live/99-meles-bootmenu.hook.binary
#!/bin/sh
if [ -d binary/boot/grub ] && [ -f config/bootloaders/grub-pc/grub.cfg ]; then
    cp config/bootloaders/grub-pc/grub.cfg binary/boot/grub/grub.cfg
    mkdir -p binary/boot/grub/meles
    cp config/bootloaders/grub-pc/theme.txt binary/boot/grub/meles/theme.txt
    cp config/bootloaders/grub-pc/splash.png binary/boot/grub/meles/splash.png
    cp config/bootloaders/grub-pc/selected.png binary/boot/grub/meles/selected.png
    cp config/bootloaders/grub-pc/meles-title.pf2 binary/boot/grub/meles/meles-title.pf2
    cp config/bootloaders/grub-pc/meles-brand.pf2 binary/boot/grub/meles/meles-brand.pf2
    cp config/bootloaders/grub-pc/meles-menu.pf2 binary/boot/grub/meles/meles-menu.pf2
fi

if [ -d binary/isolinux ] && [ -f config/bootloaders/isolinux/menu.cfg ]; then
    cp config/bootloaders/isolinux/menu.cfg binary/isolinux/menu.cfg
    cp config/bootloaders/isolinux/splash.png binary/isolinux/splash.png
fi
HOOKEOF
chmod +x config/hooks/live/99-meles-bootmenu.hook.binary
