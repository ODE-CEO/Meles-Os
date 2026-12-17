#!/bin/bash
# ==============================================================================
# MODÜL 4: MELES AI, KISAYOLLAR VE SÜRÜCÜ KURUCU (BAŞLAT MENÜSÜ İNDEKSLEMESİ)
# ==============================================================================

set -e
MELES_MASAUSTU="${MELES_MASAUSTU:-gnome}"
echo "========================================================================"
echo ">>> [MODÜL 4] MELES ÖZEL UYGULAMALARI VE MODERN ARAÇLAR EKLENİYOR..."
echo "========================================================================"

mkdir -p config/includes.chroot/etc/xdg/autostart
mkdir -p config/includes.chroot/usr/local/bin
mkdir -p config/includes.chroot/etc/skel/Masaüstü
mkdir -p config/includes.chroot/etc/skel/Desktop
mkdir -p config/includes.chroot/etc/skel/.config/autostart
mkdir -p config/includes.chroot/usr/share/applications

# ==============================================================================
# ŞİFRESİZ SUDO
# ==============================================================================
mkdir -p config/includes.chroot/etc/sudoers.d
rm -f config/includes.chroot/etc/sudoers.d/meles-nopasswd 2>/dev/null || true
cat << 'SUDOEOF' > config/includes.chroot/etc/sudoers.d/meles-nopasswd
meles ALL=(root) NOPASSWD: /usr/local/share/meles_kurulum/meles_kurulum_backend.sh
SUDOEOF
chmod 0440 config/includes.chroot/etc/sudoers.d/meles-nopasswd

KAYNAK_DIZIN="${ASIL_DIZIN:-$(pwd)}"
if [ -f "$KAYNAK_DIZIN/meles-hizli-yukleyici.sh" ]; then
    cp "$KAYNAK_DIZIN/meles-hizli-yukleyici.sh" config/includes.chroot/usr/local/bin/meles-hizli-yukleyici.sh
else
    echo "Hızlı paket kurucu kaynağı bulunamadı: meles-hizli-yukleyici.sh" >&2
    exit 1
fi
chmod +x config/includes.chroot/usr/local/bin/meles-hizli-yukleyici.sh

for ARAc in meles_glass_center.py meles_surucu_merkezi.py meles-sistem-araci.sh meles_merkez.py meles_first_run.py meles-sistem-onarim.py meles-post-install.sh; do
    if [ ! -f "$KAYNAK_DIZIN/$ARAc" ]; then
        echo "Meles Kontrol Merkezi kaynağı bulunamadı: $ARAc" >&2
        exit 1
    fi
    cp "$KAYNAK_DIZIN/$ARAc" "config/includes.chroot/usr/local/bin/$ARAc"
    chmod 0755 "config/includes.chroot/usr/local/bin/$ARAc"
done

cat << 'DRVWRAPEOF' > config/includes.chroot/usr/local/bin/meles-surucu-merkezi
#!/bin/bash
export QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-xcb}"
export QT_XCB_GL_INTEGRATION="${QT_XCB_GL_INTEGRATION:-none}"
export QT_STYLE_OVERRIDE="${QT_STYLE_OVERRIDE:-Fusion}"
exec python3 /usr/local/bin/meles_surucu_merkezi.py "$@"
DRVWRAPEOF
chmod 0755 config/includes.chroot/usr/local/bin/meles-surucu-merkezi

if [ ! -f "$KAYNAK_DIZIN/guncelleme_merkezi.sh" ]; then
    echo "Meles Güncelleme Merkezi kaynağı bulunamadı: guncelleme_merkezi.sh" >&2
    exit 1
fi
cp "$KAYNAK_DIZIN/guncelleme_merkezi.sh" \
    config/includes.chroot/usr/local/bin/meles-guncelleme-merkezi
chmod 0755 config/includes.chroot/usr/local/bin/meles-guncelleme-merkezi

cat << 'DESKTOPEOF' > config/includes.chroot/usr/share/applications/Firefox.desktop
[Desktop Entry]
Name=Firefox
Comment=Web tarayıcısı
Exec=firefox-esr %u
Icon=firefox-esr
Type=Application
Terminal=false
Categories=Network;WebBrowser;
StartupNotify=true
DESKTOPEOF
rm -f config/includes.chroot/usr/share/applications/Meles_Browser.desktop
rm -f config/includes.chroot/usr/share/applications/Meles_Hizli_Yukleyici.desktop
rm -f config/includes.chroot/usr/share/applications/Meles_Paket_Merkezi.desktop
rm -f config/includes.chroot/usr/local/bin/melesbrowser.py

rm -f config/includes.chroot/usr/share/applications/Meles_OS_Kur.desktop \
      config/includes.chroot/usr/share/applications/melestestkurulum.desktop \
      config/includes.chroot/usr/local/bin/melestestkurulum \
      config/includes.chroot/usr/local/bin/melestestkurulum.sh \
      config/includes.chroot/usr/local/bin/meleskurulum.sh
rm -rf config/includes.chroot/usr/local/share/meles_test_kurulum

if [ -f "$KAYNAK_DIZIN/meles_kurulum_ui.py" ] && [ -f "$KAYNAK_DIZIN/meles_kurulum_backend.sh" ]; then
    mkdir -p config/includes.chroot/usr/local/share/meles_kurulum
    cp "$KAYNAK_DIZIN/meles_kurulum_ui.py" config/includes.chroot/usr/local/share/meles_kurulum/meles_kurulum_ui.py
    cp "$KAYNAK_DIZIN/meles_kurulum_backend.sh" config/includes.chroot/usr/local/share/meles_kurulum/meles_kurulum_backend.sh
    [ -f "$KAYNAK_DIZIN/meleslogo.png" ] && cp "$KAYNAK_DIZIN/meleslogo.png" config/includes.chroot/usr/local/share/meles_kurulum/meleslogo.png
    chmod 0755 config/includes.chroot/usr/local/share/meles_kurulum/meles_kurulum_ui.py \
               config/includes.chroot/usr/local/share/meles_kurulum/meles_kurulum_backend.sh
    cat << 'WRAPEOF' > config/includes.chroot/usr/local/bin/meles-kurulum
#!/bin/bash
export QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-xcb}"
export QT_XCB_GL_INTEGRATION="${QT_XCB_GL_INTEGRATION:-none}"
export QT_STYLE_OVERRIDE="${QT_STYLE_OVERRIDE:-Fusion}"
exec python3 /usr/local/share/meles_kurulum/meles_kurulum_ui.py "$@"
WRAPEOF
    chmod 0755 config/includes.chroot/usr/local/bin/meles-kurulum

    cat << 'DESKTOPEOF' > config/includes.chroot/usr/share/applications/Meles_OS_Kurulum.desktop
[Desktop Entry]
Name=Meles OS Kurulum
Comment=Meles OS'i bilgisayarınıza kalıcı olarak kurun
Exec=/usr/local/bin/meles-kurulum
Icon=/usr/share/icons/meleslogo.png
Type=Application
Terminal=false
Categories=System;Settings;
StartupNotify=true
DESKTOPEOF
else
    echo "Meles OS Kurulum kaynakları bulunamadı!" >&2
    exit 1
fi

rm -f config/includes.chroot/usr/share/applications/Meles_Surucu_Kurucu.desktop
cat << 'DESKTOPEOF' > config/includes.chroot/usr/share/applications/Meles_Surucu_Merkezi.desktop
[Desktop Entry]
Name=Meles Sürücü Kurma Merkezi
Comment=Ekran kartı, Wi-Fi/ağ, ses ve sistem sürücülerini algılayıp kurun
Exec=/usr/local/bin/meles-surucu-merkezi
Icon=preferences-system
Type=Application
Terminal=false
Categories=System;Settings;HardwareSettings;
StartupNotify=true
DESKTOPEOF

cat << 'DESKTOPEOF' > config/includes.chroot/usr/share/applications/Meles_Kontrol_Merkezi.desktop
[Desktop Entry]
Name=Meles Kontrol Merkezi
Comment=Cam görünümlü donanım ve kaynak yönetimi
Exec=python3 /usr/local/bin/meles_glass_center.py
Icon=preferences-system
Type=Application
Terminal=false
Categories=System;
StartupNotify=true
DESKTOPEOF

cat << 'DESKTOPEOF' > config/includes.chroot/usr/share/applications/Meles_Merkez.desktop
[Desktop Entry]
Name=Meles Merkez
Comment=Meles uygulamalarını tek yerden açın
Exec=python3 /usr/local/bin/meles_merkez.py
Icon=applications-system
Type=Application
Terminal=false
Categories=System;
StartupNotify=true
DESKTOPEOF

if [ "$MELES_MASAUSTU" = "kde" ]; then
    HEROIC_EXEC="plasma-discover --search heroic"
    MAGAZA_EXEC="plasma-discover"
    TASKING_EXEC="plasma-systemmonitor"
    SCREENSHOT_EXEC="spectacle -r"
    TERMINAL_EXEC="konsole --hold -e bash -c \"echo 'Masaüstü öldürülüyor... Geri dönmek için siyah ekrana masaustu-ac yazın.'; sleep 3; sudo systemctl isolate multi-user.target\""
elif [ "$MELES_MASAUSTU" = "xfce" ]; then
    HEROIC_EXEC="gnome-software --search=Heroic"
    MAGAZA_EXEC="gnome-software"
    TASKING_EXEC="xfce4-taskmanager"
    SCREENSHOT_EXEC="xfce4-screenshooter -r"
    TERMINAL_EXEC="xfce4-terminal -H -e \"bash -c 'echo Masaüstü öldürülüyor... Geri dönmek için siyah ekrana masaustu-ac yazın.; sleep 3; sudo systemctl isolate multi-user.target'\""
else
    HEROIC_EXEC="gnome-software --search=Heroic"
    MAGAZA_EXEC="gnome-software"
    TASKING_EXEC="gnome-system-monitor"
    SCREENSHOT_EXEC="gnome-screenshot --interactive"
    TERMINAL_EXEC="gnome-terminal -- bash -c \"echo 'Masaüstü öldürülüyor... Geri dönmek için siyah ekrana masaustu-ac yazın.'; sleep 3; sudo systemctl isolate multi-user.target\""
fi

cat << DESKTOPEOF > config/includes.chroot/usr/share/applications/Meles_Heroic.desktop
[Desktop Entry]
Name=Heroic Games Launcher
Comment=Heroic'i grafik uygulama mağazasında bulup kurun
Exec=$HEROIC_EXEC
Icon=applications-games
Type=Application
Terminal=false
Categories=Game;
StartupNotify=true
DESKTOPEOF

cat << DESKTOPEOF > config/includes.chroot/usr/share/applications/Meles_Uygulama_Magazasi.desktop
[Desktop Entry]
Name=Uygulama Mağazası
Comment=Uygulamaları grafik arayüzle bulun ve kurun
Exec=$MAGAZA_EXEC
Icon=system-software-install
Type=Application
Terminal=false
Categories=System;
StartupNotify=true
DESKTOPEOF

# --- TELEFON BAĞLANTISI: SEÇİLEN MASAÜSTÜNÜN HAZIR PAKETİ (GSConnect / KDE Connect) ---
if [ "$MELES_MASAUSTU" = "kde" ] || [ "$MELES_MASAUSTU" = "xfce" ]; then
cat << 'DESKTOPEOF' > config/includes.chroot/usr/local/bin/meles-telefon
#!/bin/bash
# Meles OS telefon bağlantısı başlatıcısı (KDE Connect).
if command -v kdeconnect-app >/dev/null 2>&1; then
    exec kdeconnect-app
elif command -v kdeconnect-cli >/dev/null 2>&1; then
    exec kdeconnect-cli -l
fi
if command -v yad >/dev/null 2>&1; then
    yad --error --title="Telefon Bağlantısı" --center \
        --text="Telefon bağlantı uygulaması bulunamadı.\n\nKDE Connect (kdeconnect) paketinin kurulu olduğunu doğrulayın."
fi
exit 1
DESKTOPEOF
    TELEFON_COMMENT="Telefonunuzu bilgisayara bağlayın (KDE Connect)"
else
cat << 'DESKTOPEOF' > config/includes.chroot/usr/local/bin/meles-telefon
#!/bin/bash
# Meles OS telefon bağlantısı başlatıcısı.
# Uygulamanın kendisi GSConnect (gnome-shell-extension-gsconnect) paketidir;
# burada baştan yazılmaz, mevcut paket kullanılır.
if command -v gnome-extensions >/dev/null 2>&1 &&
    gnome-extensions list 2>/dev/null | grep -q 'gsconnect@andyholmes.github.io'; then
    exec gnome-extensions prefs gsconnect@andyholmes.github.io
fi
if command -v yad >/dev/null 2>&1; then
    yad --error --title="Telefon Bağlantısı" --center \
        --text="Telefon bağlantı uygulaması bulunamadı.\n\nGSConnect (gnome-shell-extension-gsconnect) paketinin kurulu olduğunu doğrulayın."
fi
exit 1
DESKTOPEOF
    TELEFON_COMMENT="Telefonunuzu bilgisayara bağlayın (GSConnect)"
fi
chmod 0755 config/includes.chroot/usr/local/bin/meles-telefon

cat << DESKTOPEOF > config/includes.chroot/usr/share/applications/Meles_Telefon_Baglantisi.desktop
[Desktop Entry]
Name=Telefon Bağlantısı
Comment=$TELEFON_COMMENT
Exec=/usr/local/bin/meles-telefon
Icon=phone
Type=Application
Terminal=false
Categories=Network;Utility;
StartupNotify=true
DESKTOPEOF

# --- YEDEKLEME: HAZIR TIMESHIFT / DEJA-DUP PAKETLERİ ---
cat << 'DESKTOPEOF' > config/includes.chroot/usr/local/bin/meles-yedekleme
#!/bin/bash
# Meles OS yedekleme başlatıcısı.
# Uygulamanın kendisi Timeshift / Déjà Dup paketidir; burada yeniden yazılmaz.
if command -v timeshift-launcher >/dev/null 2>&1; then
    exec timeshift-launcher
elif command -v timeshift-gtk >/dev/null 2>&1; then
    exec pkexec timeshift-gtk
elif command -v deja-dup >/dev/null 2>&1; then
    exec deja-dup
fi
if command -v yad >/dev/null 2>&1; then
    yad --error --title="Meles Yedekleme" --center \
        --text="Yedekleme uygulaması bulunamadı.\n\nTimeshift veya Déjà Dup paketinin kurulu olduğunu doğrulayın."
fi
exit 1
DESKTOPEOF
chmod 0755 config/includes.chroot/usr/local/bin/meles-yedekleme

cat << 'DESKTOPEOF' > config/includes.chroot/usr/share/applications/Meles_Yedekleme.desktop
[Desktop Entry]
Name=Meles Yedekleme
Comment=Timeshift ile sistem yedeği alın veya geri yükleyin
Exec=/usr/local/bin/meles-yedekleme
Icon=timeshift
Type=Application
Terminal=false
Categories=System;Utility;
StartupNotify=true
DESKTOPEOF

cat << DESKTOPEOF > config/includes.chroot/usr/share/applications/Meles_Tasking.desktop
[Desktop Entry]
Name=Meles Görev Yöneticisi
Comment=Sistem Kaynaklarını İzle
Exec=$TASKING_EXEC
Icon=utilities-system-monitor
Type=Application
Terminal=false
Categories=System;
StartupNotify=true
DESKTOPEOF

cat << DESKTOPEOF > config/includes.chroot/usr/share/applications/Meles_Ekran_Alintisi.desktop
[Desktop Entry]
Name=Hızlı Ekran Alıntısı
Comment=Ekranın bir bölümünü veya tamamını kaydet
Exec=$SCREENSHOT_EXEC
Icon=camera-photo
Type=Application
Terminal=false
Categories=Utility;Graphics;
StartupNotify=true
DESKTOPEOF

cat << DESKTOPEOF > config/includes.chroot/usr/share/applications/Meles_Terminal_Modu.desktop
[Desktop Entry]
Name=Saf Terminal (Arayüzü Kapat)
Comment=RAM'i boşaltmak için tüm masaüstünü kapatır
Exec=$TERMINAL_EXEC
Icon=utilities-terminal
Type=Application
Terminal=false
Categories=System;
StartupNotify=true
DESKTOPEOF

cat << 'DESKTOPEOF' > config/includes.chroot/usr/share/applications/Meles_Paket_Yukleyici.desktop
[Desktop Entry]
Name=Meles Paket Merkezi
Comment=Depolardaki tüm paketleri arayın, kurun veya kaldırın
Exec=/usr/local/bin/meles-hizli-yukleyici.sh
Icon=system-software-install
Type=Application
Terminal=false
Categories=System;
StartupNotify=true
DESKTOPEOF

rm -f config/includes.chroot/usr/share/applications/Meles_Guncelleme_Merkezi.desktop
cat << 'DESKTOPEOF' > config/includes.chroot/usr/share/applications/Meles_Paket_Guncelleme.desktop
[Desktop Entry]
Name=Meles Paket Kurma ve Güncelleme Merkezi
Comment=Uygulamaları arayın, paket kurun ve sistemi güncelleyin
Exec=/usr/local/bin/meles-guncelleme-merkezi
Icon=system-software-install
Type=Application
Terminal=false
Categories=System;
StartupNotify=true
DESKTOPEOF

cat << 'DESKTOPEOF' > config/includes.chroot/usr/share/applications/Meles_Sistem_Onarim.desktop
[Desktop Entry]
Name=Meles Sistem Onarımı
Comment=Paket, önyükleme ve sürücü tanılaması
Exec=python3 /usr/local/bin/meles-sistem-onarim.py
Icon=preferences-system
Type=Application
Terminal=false
Categories=System;
StartupNotify=true
DESKTOPEOF

cp "$KAYNAK_DIZIN/meles-sistem-onarim.sh" \
    config/includes.chroot/usr/local/bin/meles-sistem-onarim.sh
chmod 0755 config/includes.chroot/usr/local/bin/meles-sistem-onarim.sh

for desktop in \
    Meles_AI.desktop Meles_Browser.desktop Meles_Ekran_Alintisi.desktop \
    Meles_Hizli_Yukleyici.desktop Meles_Kontrol_Merkezi.desktop \
    Meles_OS_Kur.desktop Meles_Test_Kurulumu.desktop Meles_OS_Kurulum.desktop \
    Meles_Surucu_Kurucu.desktop Meles_Surucu_Merkezi.desktop Meles_Tasking.desktop \
    Meles_Terminal_Modu.desktop Meles_Sistem_Onarim.desktop \
    Meles_Paket_Yukleyici.desktop Meles_Heroic.desktop \
    Meles_Paket_Merkezi.desktop Meles_Uygulama_Magazasi.desktop
do
    rm -f "config/includes.chroot/etc/skel/Desktop/$desktop"
    rm -f "config/includes.chroot/etc/skel/Masaüstü/$desktop"
done

# Debian installer / Calamares "Install Debian" masaüstü simgeleri asla görünmesin.
for installer in \
    debian-installer-launcher.desktop install-debian.desktop \
    calamares-install-debian.desktop calamares.desktop
do
    rm -f "config/includes.chroot/etc/skel/Desktop/$installer"
    rm -f "config/includes.chroot/etc/skel/Masaüstü/$installer"
    rm -f "config/includes.chroot/usr/share/applications/$installer"
done

for desktop_dir in config/includes.chroot/etc/skel/Desktop config/includes.chroot/etc/skel/Masaüstü; do
    mkdir -p "$desktop_dir"
    cp config/includes.chroot/usr/share/applications/Meles_Merkez.desktop "$desktop_dir/Meles_Merkez.desktop"
    cp config/includes.chroot/usr/share/applications/Meles_OS_Kurulum.desktop "$desktop_dir/Meles_OS_Kurulum.desktop"
    cp config/includes.chroot/usr/share/applications/Meles_Yedekleme.desktop "$desktop_dir/Meles_Yedekleme.desktop"
    cp config/includes.chroot/usr/share/applications/Meles_Telefon_Baglantisi.desktop "$desktop_dir/Meles_Telefon_Baglantisi.desktop"
    cat > "$desktop_dir/Kisisel_Klasor.desktop" << 'HOME_DESKTOP_EOF'
[Desktop Entry]
Name=Kişisel Klasör
Comment=Kullanıcı dosyalarınızı açın
Exec=/usr/local/bin/meles-home
Icon=folder-home
Type=Application
Terminal=false
Categories=Utility;
StartupNotify=true
HOME_DESKTOP_EOF
    chmod 0755 \
        "$desktop_dir/Meles_Merkez.desktop" \
        "$desktop_dir/Meles_OS_Kurulum.desktop" \
        "$desktop_dir/Meles_Yedekleme.desktop" \
        "$desktop_dir/Meles_Telefon_Baglantisi.desktop" \
        "$desktop_dir/Kisisel_Klasor.desktop"
done

cat << 'DESKTOPEOF' > config/includes.chroot/usr/share/applications/Meles_Ilk_Acilis.desktop
[Desktop Entry]
Name=Meles Başlangıç Yardımcısı
Comment=Oyun, ofis, öğrenci ve geliştirici uygulamalarını keşfedin
Exec=python3 /usr/local/bin/meles_first_run.py
Icon=help-contents
Type=Application
Terminal=false
Categories=Utility;
StartupNotify=true
DESKTOPEOF

rm -f \
    config/includes.chroot/etc/skel/.config/autostart/meles-first-run.desktop \
    config/includes.chroot/etc/xdg/autostart/meles-first-run.desktop

cat << 'CLEANEOF' > config/includes.chroot/usr/local/bin/meles-masaustu-temizle
#!/bin/bash
# Masaüstü simgelerini güvenilir işaretle ve Debian installer simgelerini kaldır.
for dizin in "$HOME/Desktop" "$HOME/Masaüstü"; do
    [ -d "$dizin" ] || continue
    rm -f "$dizin/debian-installer-launcher.desktop" \
          "$dizin/install-debian.desktop" \
          "$dizin/calamares-install-debian.desktop"
    for dosya in "$dizin"/*.desktop; do
        [ -f "$dosya" ] || continue
        chmod +x "$dosya" 2>/dev/null || true
        gio set "$dosya" metadata::trusted true 2>/dev/null || true
    done
done
CLEANEOF
chmod 0755 config/includes.chroot/usr/local/bin/meles-masaustu-temizle

cat << 'TRUSTEOF' > config/includes.chroot/etc/xdg/autostart/meles-trust.desktop
[Desktop Entry]
Type=Application
Name=Trust Meles Icons
Exec=/usr/local/bin/meles-masaustu-temizle
Hidden=false
NoDisplay=true
X-GNOME-Autostart-Phase=Desktop
X-GNOME-Autostart-enabled=true
TRUSTEOF

# ==============================================================================
# EKRAN KARTI SÜRÜCÜ KURUCU
# ==============================================================================
cat << 'DRVSCRIPTEOF' > config/includes.chroot/usr/local/bin/meles-surucu-kur.sh
#!/bin/bash
exec python3 /usr/local/bin/meles_surucu_merkezi.py "$@"
DRVSCRIPTEOF
chmod +x config/includes.chroot/usr/local/bin/meles-surucu-kur.sh

echo ">>> [MODÜL 4] BAŞARIYLA TAMAMLANDI!"
