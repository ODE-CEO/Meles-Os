#!/bin/bash
# ==============================================================================
# MODÜL 4: MELES UYGULAMALARI, KISAYOLLAR VE SÜRÜCÜ KURUCU (BAŞLAT MENÜSÜ İNDEKSLEMESİ)
# ==============================================================================

set -e
echo "========================================================================"
echo ">>> [MODÜL 4] MELES UYGULAMALARI VE SİSTEM ARAÇLARI EKLENİYOR..."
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
meles ALL=(root) NOPASSWD: /usr/local/share/meles_kurulum/meles_kurulum_backend.sh, /usr/local/bin/meles-medya-cikar, /usr/local/bin/meles-kurtarma-test, /usr/local/libexec/meles-usb-yazici-yardimci.py, /usr/bin/systemctl reboot, /usr/bin/systemctl reboot --ignore-inhibitors, /usr/bin/systemctl poweroff, /usr/bin/systemctl poweroff --ignore-inhibitors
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

# Eski/çakışan MX isimli araç dosyasını temizle
rm -f config/includes.chroot/usr/local/bin/meles_mx_araclari.py

for ARAc in meles_glass_center.py meles_surucu_merkezi.py meles-sistem-araci.sh meles_merkez.py meles_first_run.py meles-sistem-onarim.py meles-post-install.sh meles_guncelleme_merkezi.py meles_arac_kutusu.py meles_flutbox_panel_menu.py meles_usb_yazici.py meles_ayarlar.py; do
    if [ ! -f "$KAYNAK_DIZIN/$ARAc" ]; then
        echo "Meles Kontrol Merkezi kaynağı bulunamadı: $ARAc" >&2
        exit 1
    fi
    cp "$KAYNAK_DIZIN/$ARAc" "config/includes.chroot/usr/local/bin/$ARAc"
    chmod 0755 "config/includes.chroot/usr/local/bin/$ARAc"
done

# Donanım denetimi ve düşük kaynak uyumu
if [ -f "$KAYNAK_DIZIN/meles_donanim_denetimi.sh" ]; then
    cp "$KAYNAK_DIZIN/meles_donanim_denetimi.sh" config/includes.chroot/usr/local/bin/meles-donanim-denetimi.sh
    chmod 0755 config/includes.chroot/usr/local/bin/meles-donanim-denetimi.sh
fi
mkdir -p config/includes.chroot/etc/systemd/system/graphical.target.wants
cat << 'DONANIM_SERVICE_EOF' > config/includes.chroot/etc/systemd/system/meles-donanim-denetimi.service
[Unit]
Description=Meles OS Donanim Denetimi ve Dusuk Kaynak Uyumu
After=local-fs.target
Before=display-manager.service gdm3.service lightdm.service sddm.service

[Service]
Type=oneshot
ExecStart=/usr/local/bin/meles-donanim-denetimi.sh --apply
RemainAfterExit=yes
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=graphical.target
DONANIM_SERVICE_EOF
ln -sfn ../meles-donanim-denetimi.service \
    config/includes.chroot/etc/systemd/system/graphical.target.wants/meles-donanim-denetimi.service

# USB ISO yazıcı root yardımcı betiği
mkdir -p config/includes.chroot/usr/local/libexec
if [ ! -f "$KAYNAK_DIZIN/meles_usb_yazici_yardimci.py" ]; then
    echo "USB yazıcı yardımcı betiği bulunamadı: meles_usb_yazici_yardimci.py" >&2
    exit 1
fi
cp "$KAYNAK_DIZIN/meles_usb_yazici_yardimci.py" \
    config/includes.chroot/usr/local/libexec/meles-usb-yazici-yardimci.py
chmod 0755 config/includes.chroot/usr/local/libexec/meles-usb-yazici-yardimci.py

cat << 'USBWDESKTOPEOF' > config/includes.chroot/usr/share/applications/Meles_USB_Yazici.desktop
[Desktop Entry]
Name=Meles USB Yazıcı
Comment=ISO dosyasını çıkarılabilir USB belleğe yazın ve doğrulayın
Exec=python3 /usr/local/bin/meles_usb_yazici.py
Icon=drive-removable-media
Type=Application
Terminal=false
Categories=System;Utility;
StartupNotify=true
USBWDESKTOPEOF
chmod 0755 config/includes.chroot/usr/share/applications/Meles_USB_Yazici.desktop

# Meles Ayarlar: kategori tabanlı sistem, güvenlik ve kişiselleştirme merkezi
cat << 'AYARLARWRAPEOF' > config/includes.chroot/usr/local/bin/meles-ayarlar-merkez
#!/bin/bash
export QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-xcb}"
export QT_XCB_GL_INTEGRATION="${QT_XCB_GL_INTEGRATION:-none}"
export QT_STYLE_OVERRIDE="${QT_STYLE_OVERRIDE:-Fusion}"
exec python3 /usr/local/bin/meles_ayarlar.py "$@"
AYARLARWRAPEOF
chmod 0755 config/includes.chroot/usr/local/bin/meles-ayarlar-merkez

cat << 'AYARLARDESKTOPEOF' > config/includes.chroot/usr/share/applications/Meles_Ayarlar.desktop
[Desktop Entry]
Name=Meles Ayarlar
Comment=Sistem, güvenlik, ağ, donanım ve kişiselleştirme ayarları
Exec=python3 /usr/local/bin/meles_ayarlar.py
Icon=preferences-system
Type=Application
Terminal=false
Categories=Settings;System;
StartupNotify=true
AYARLARDESKTOPEOF
chmod 0755 config/includes.chroot/usr/share/applications/Meles_Ayarlar.desktop

# Kendi araçlarımızın menüde yalnızca bir kez görünmesi için örtüşen eski
# kısayolları her derlemede temizle (arka uç betikleri korunur).
for _dup_desktop in \
    Meles_Gelismis_Ayarlar.desktop Meles_Ince_Ayar.desktop \
    Meles_Kontrol_Merkezi.desktop Meles_Arac_Kutusu.desktop \
    Meles_Flutbox_Panel.desktop Kurtarma_Menusu_Test.desktop \
    Meles_Paket_Guncelleme.desktop Meles_Paket_Yukleyici.desktop
do
    rm -f "config/includes.chroot/usr/share/applications/$_dup_desktop" \
          "config/includes.chroot/etc/skel/Desktop/$_dup_desktop" \
          "config/includes.chroot/etc/skel/Masaüstü/$_dup_desktop"
done
unset _dup_desktop

if [ -f "$KAYNAK_DIZIN/melesguncelleme.sh" ]; then
    mkdir -p config/includes.chroot/usr/local/share/meles_guncelleme
    cp "$KAYNAK_DIZIN/melesguncelleme.sh" config/includes.chroot/usr/local/share/meles_guncelleme/melesguncelleme.sh
    chmod 0755 config/includes.chroot/usr/local/share/meles_guncelleme/melesguncelleme.sh
    printf '26S03\n' > config/includes.chroot/etc/meles-version
fi

cat << 'DRVWRAPEOF' > config/includes.chroot/usr/local/bin/meles-surucu-merkezi
#!/bin/bash
export QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-xcb}"
export QT_XCB_GL_INTEGRATION="${QT_XCB_GL_INTEGRATION:-none}"
export QT_STYLE_OVERRIDE="${QT_STYLE_OVERRIDE:-Fusion}"
TARGET="/usr/local/bin/meles_surucu_merkezi.py"
if [ -x "$TARGET" ] && [ "$(head -c 4 "$TARGET" 2>/dev/null | od -An -tx1 2>/dev/null | tr -d ' \n')" = "7f454c46" ]; then
    exec "$TARGET" "$@"
fi
exec python3 "$TARGET" "$@"
DRVWRAPEOF
chmod 0755 config/includes.chroot/usr/local/bin/meles-surucu-merkezi

cat << 'UPDWRAPEOF' > config/includes.chroot/usr/local/bin/meles-os-guncelleme
#!/bin/bash
export QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-xcb}"
export QT_XCB_GL_INTEGRATION="${QT_XCB_GL_INTEGRATION:-none}"
export QT_STYLE_OVERRIDE="${QT_STYLE_OVERRIDE:-Fusion}"
TARGET="/usr/local/bin/meles_guncelleme_merkezi.py"
if [ -x "$TARGET" ] && [ "$(head -c 4 "$TARGET" 2>/dev/null | od -An -tx1 2>/dev/null | tr -d ' \n')" = "7f454c46" ]; then
    exec "$TARGET" "$@"
fi
exec python3 "$TARGET" "$@"
UPDWRAPEOF
chmod 0755 config/includes.chroot/usr/local/bin/meles-os-guncelleme

cat << 'UPDDESKTOPEOF' > config/includes.chroot/usr/share/applications/Meles_Guncelleme_Merkezi.desktop
[Desktop Entry]
Name=Meles Güncelleme Merkezi
Comment=GitHub sunucusundan yalnızca Meles uygulamalarını kontrol et, indir ve güncelle
Exec=/usr/local/bin/meles-os-guncelleme
Icon=system-software-update
Type=Application
Terminal=false
Categories=System;Settings;
StartupNotify=true
UPDDESKTOPEOF

cat << 'UPDAUTOEOF' > config/includes.chroot/etc/xdg/autostart/meles-guncelleme-bildirim.desktop
[Desktop Entry]
Type=Application
Name=Meles Güncelleme Bildirimi
Exec=/usr/local/bin/meles-os-guncelleme --check-notify
Terminal=false
NoDisplay=true
X-GNOME-Autostart-enabled=true
UPDAUTOEOF

if [ ! -f "$KAYNAK_DIZIN/guncelleme_merkezi.sh" ]; then
    echo "Meles Güncelleme Merkezi kaynağı bulunamadı: guncelleme_merkezi.sh" >&2
    exit 1
fi
cp "$KAYNAK_DIZIN/guncelleme_merkezi.sh" \
    config/includes.chroot/usr/local/bin/meles-guncelleme-merkezi
chmod 0755 config/includes.chroot/usr/local/bin/meles-guncelleme-merkezi

# Firefox ESR is optional and installed from the software catalog only on
# request; it ships its own desktop entry, so do not create a shortcut here.
rm -f config/includes.chroot/usr/share/applications/Firefox.desktop \
      config/includes.chroot/usr/share/applications/Meles_Browser.desktop
rm -f config/includes.chroot/usr/share/applications/Meles_Hizli_Yukleyici.desktop
rm -f config/includes.chroot/usr/share/applications/Meles_Paket_Merkezi.desktop
rm -f config/includes.chroot/usr/local/bin/melesbrowser.py

rm -f config/includes.chroot/usr/share/applications/Meles_OS_Kur.desktop \
      config/includes.chroot/usr/share/applications/melestestkurulum.desktop \
      config/includes.chroot/usr/local/bin/melestestkurulum \
      config/includes.chroot/usr/local/bin/melestestkurulum.sh \
      config/includes.chroot/usr/local/bin/meleskurulum.sh \
      config/includes.chroot/usr/local/bin/meles-kurulum.sh \
      config/includes.chroot/usr/local/bin/meles_kurulum.py
rm -rf config/includes.chroot/usr/local/bin/__pycache__
rm -rf config/includes.chroot/usr/local/share/meles_test_kurulum

if [ -f "$KAYNAK_DIZIN/meles_kurulum_ui.py" ] && [ -f "$KAYNAK_DIZIN/meles_kurulum_backend.sh" ]; then
    mkdir -p config/includes.chroot/usr/local/share/meles_kurulum
    cp "$KAYNAK_DIZIN/meles_kurulum_ui.py" config/includes.chroot/usr/local/share/meles_kurulum/meles_kurulum_ui.py
    cp "$KAYNAK_DIZIN/meles_kurulum_backend.sh" config/includes.chroot/usr/local/share/meles_kurulum/meles_kurulum_backend.sh
    [ -f "$KAYNAK_DIZIN/meleslogo.png" ] && cp "$KAYNAK_DIZIN/meleslogo.png" config/includes.chroot/usr/local/share/meles_kurulum/meleslogo.png
    if [ -d "$KAYNAK_DIZIN/meles_kurulum_previews" ]; then
        mkdir -p config/includes.chroot/usr/local/share/meles_kurulum/previews
        cp -f "$KAYNAK_DIZIN/meles_kurulum_previews"/*.png config/includes.chroot/usr/local/share/meles_kurulum/previews/ 2>/dev/null || true
    fi
    chmod 0755 config/includes.chroot/usr/local/share/meles_kurulum/meles_kurulum_ui.py \
               config/includes.chroot/usr/local/share/meles_kurulum/meles_kurulum_backend.sh
    if [ ! -f "$KAYNAK_DIZIN/meles_medya_cikar.py" ]; then
        echo "Meles medya çıkarma yardımcısı kaynağı bulunamadı: meles_medya_cikar.py" >&2
        exit 1
    fi
    cp "$KAYNAK_DIZIN/meles_medya_cikar.py" config/includes.chroot/usr/local/share/meles_kurulum/meles_medya_cikar.py
    chmod 0755 config/includes.chroot/usr/local/share/meles_kurulum/meles_medya_cikar.py
    cat << 'MEDYAWRAPEOF' > config/includes.chroot/usr/local/bin/meles-medya-cikar
#!/bin/sh
if [ -f /usr/local/share/meles_kurulum/meles_medya_cikar.pyc ]; then
    exec python3 /usr/local/share/meles_kurulum/meles_medya_cikar.pyc "$@"
fi
exec python3 /usr/local/share/meles_kurulum/meles_medya_cikar.py "$@"
MEDYAWRAPEOF
    chmod 0755 config/includes.chroot/usr/local/bin/meles-medya-cikar
    cat << 'WRAPEOF' > config/includes.chroot/usr/local/bin/meles-kurulum
#!/bin/bash
export QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-xcb}"
export QT_XCB_GL_INTEGRATION="${QT_XCB_GL_INTEGRATION:-none}"
export QT_STYLE_OVERRIDE="${QT_STYLE_OVERRIDE:-Fusion}"
TARGET="/usr/local/share/meles_kurulum/meles_kurulum_ui.py"
if [ -x "$TARGET" ] && [ "$(head -c 4 "$TARGET" 2>/dev/null | od -An -tx1 2>/dev/null | tr -d ' \n')" = "7f454c46" ]; then
    exec "$TARGET" "$@"
fi
exec python3 "$TARGET" "$@"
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

# Tek kanonik ayar girişi Meles Ayarlar'dır; Meles Kontrol Merkezi, Meles
# Araç Kutusu, Flutbox paneli, İnce Ayar ve paket araçları Meles Ayarlar
# kartlarından açılan arka uç araçlardır ve ayrı menü girdisi oluşturmaz.
rm -f config/includes.chroot/usr/share/applications/Meles_Kontrol_Merkezi.desktop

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

# Meles Araç Kutusu Meles Ayarlar kartından açılır; ayrı .desktop oluşturulmaz.
rm -f config/includes.chroot/usr/share/applications/Meles_Arac_Kutusu.desktop

# Flutbox panel ayarları Meles Ayarlar / panel kartından açılır; ayrı .desktop oluşturulmaz.
rm -f config/includes.chroot/usr/share/applications/Meles_Flutbox_Panel.desktop

# Masaüstü test kısayolu: mor-mavi hata (BSOD) ekranını gösterir, ardından
# Meles Ayarlar ve Kurtarma Menüsü'nü açar. Görsel menü C++/Qt5'tir.
if [ ! -f "$KAYNAK_DIZIN/meles-kurtarma-test.sh" ]; then
    echo "Kurtarma menüsü test betiği bulunamadı: meles-kurtarma-test.sh" >&2
    exit 1
fi
cp "$KAYNAK_DIZIN/meles-kurtarma-test.sh" \
    config/includes.chroot/usr/local/bin/meles-kurtarma-test
chmod 0755 config/includes.chroot/usr/local/bin/meles-kurtarma-test

# Kurtarma menüsü testi Meles Ayarlar kartından çalıştırılır; masaüstü/menü
# kısayolu oluşturulmaz, eski kopyalar kaldırılır.
rm -f config/includes.chroot/usr/share/applications/Kurtarma_Menusu_Test.desktop \
      config/includes.chroot/etc/skel/Desktop/Kurtarma_Menusu_Test.desktop \
      config/includes.chroot/etc/skel/Masaüstü/Kurtarma_Menusu_Test.desktop

mkdir -p config/includes.chroot/usr/local/bin

cat << 'HELPEREOF' > config/includes.chroot/usr/local/bin/meles-tasking
#!/bin/bash
# Meles Görev Yöneticisi: tüm masaüstlerinde tek görev yöneticisi giriş noktası.
case "${XDG_CURRENT_DESKTOP:-}" in
    *KDE*)
        if command -v plasma-systemmonitor >/dev/null 2>&1; then
            exec plasma-systemmonitor "$@"
        fi
        ;;
    *XFCE*)
        if command -v xfce4-taskmanager >/dev/null 2>&1; then
            exec xfce4-taskmanager "$@"
        fi
        ;;
esac
if [ -x /usr/bin/gnome-system-monitor ]; then
    exec /usr/bin/gnome-system-monitor "$@"
fi
if command -v plasma-systemmonitor >/dev/null 2>&1; then
    exec plasma-systemmonitor "$@"
fi
if command -v xfce4-taskmanager >/dev/null 2>&1; then
    exec xfce4-taskmanager "$@"
fi
if command -v top >/dev/null 2>&1; then
    exec top "$@"
fi
echo "HATA: Meles Görev Yöneticisi için sistem izleme uygulaması bulunamadı." >&2
exit 1
HELPEREOF

cat << 'HELPEREOF' > config/includes.chroot/usr/local/bin/meles-ekran-alintisi
#!/bin/bash
case "${XDG_CURRENT_DESKTOP:-}" in
    *KDE*) exec spectacle -r "$@" ;;
    *XFCE*) exec xfce4-screenshooter -r "$@" ;;
    *) exec gnome-screenshot --interactive "$@" ;;
esac
HELPEREOF

chmod 0755 \
    config/includes.chroot/usr/local/bin/meles-tasking \
    config/includes.chroot/usr/local/bin/meles-ekran-alintisi

# Eski/yinelenen magaza kisayollari kaldirildi (paket merkezi zaten mevcut).
rm -f config/includes.chroot/usr/local/bin/meles-heroic \
      config/includes.chroot/usr/local/bin/meles-magaza \
      config/includes.chroot/usr/share/applications/Meles_Heroic.desktop \
      config/includes.chroot/usr/share/applications/Meles_Uygulama_Magazasi.desktop

# Meles İnce Ayar Meles Ayarlar kişiselleştirme kartlarından açılır; ayrı
# .desktop oluşturulmaz. Meles Sistem Turu tek başına menüde kalır.
rm -f config/includes.chroot/usr/share/applications/Meles_Ince_Ayar.desktop
cat << 'DESKTOPEOF' > config/includes.chroot/usr/share/applications/Meles_Sistem_Turu.desktop
[Desktop Entry]
Name=Meles Sistem Turu
Comment=Sistem ve masaüstü araçlarını adım adım tanıyın
Exec=/usr/local/bin/meles-tur
Icon=help-browser
Type=Application
Terminal=false
Categories=Utility;Settings;
StartupNotify=true
DESKTOPEOF
chmod 0755 config/includes.chroot/usr/share/applications/Meles_Sistem_Turu.desktop

# --- TELEFON BAĞLANTISI: MASAÜSTÜNE GÖRE KDE CONNECT / GSCONNECT ---
cat << 'DESKTOPEOF' > config/includes.chroot/usr/local/bin/meles-telefon
#!/bin/bash
# Meles OS telefon bağlantısı başlatıcısı.
# Telefon baglantisi uygulamalari (GSConnect / KDE Connect) istege baglidir;
# gerekirse Meles Paket Merkezi'nden kurulur.
case "${XDG_CURRENT_DESKTOP:-}" in
    *KDE*|*XFCE*)
        if command -v kdeconnect-app >/dev/null 2>&1; then
            exec kdeconnect-app
        elif command -v kdeconnect-cli >/dev/null 2>&1; then
            exec kdeconnect-cli -l
        fi
        ;;
    *)
        if command -v gnome-extensions >/dev/null 2>&1 &&
            gnome-extensions list 2>/dev/null | grep -q 'gsconnect@andyholmes.github.io'; then
            exec gnome-extensions prefs gsconnect@andyholmes.github.io
        fi
        if command -v kdeconnect-app >/dev/null 2>&1; then
            exec kdeconnect-app
        fi
        ;;
esac
if command -v yad >/dev/null 2>&1; then
    yad --error --title="Telefon Bağlantısı" --center \
        --text="Telefon bağlantı uygulaması bulunamadı.\n\nMeles Paket Merkezi'nden KDE Connect veya GSConnect paketini kurun."
fi
exit 1
DESKTOPEOF
chmod 0755 config/includes.chroot/usr/local/bin/meles-telefon

cat << DESKTOPEOF > config/includes.chroot/usr/share/applications/Meles_Telefon_Baglantisi.desktop
[Desktop Entry]
Name=Telefon Bağlantısı
Comment=Telefonunuzu bilgisayara bağlayın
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
        --text="Yedekleme uygulaması bulunamadı.\n\nTimeshift veya Déjà Dup paketini Meles Paket Merkezi'nden kurun."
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
Exec=/usr/local/bin/meles-tasking
Icon=utilities-system-monitor
Type=Application
Terminal=false
Categories=System;
StartupNotify=true
DESKTOPEOF

# Masaüstlerinin kendi görev yöneticisi kısayollarını gizle: yalnızca
# "Meles Görev Yöneticisi" görünür kalır (tek görev yöneticisi).
mkdir -p config/includes.chroot/usr/local/share/applications
for _tm in gnome-system-monitor.desktop org.gnome.SystemMonitor.desktop \
           xfce4-taskmanager.desktop plasma-systemmonitor.desktop \
           org.kde.plasma-systemmonitor.desktop ksysguard.desktop \
           org.kde.ksysguard.desktop; do
    cat << 'TMOVERRIDE' > "config/includes.chroot/usr/local/share/applications/$_tm"
[Desktop Entry]
Type=Application
Name=Görev Yöneticisi (Meles Görev Yöneticisi kullanır)
Comment=Meles Görev Yöneticisi kısayolunu kullanın
Exec=/usr/local/bin/meles-tasking
Icon=utilities-system-monitor
Terminal=false
NoDisplay=true
Hidden=true
TMOVERRIDE
done
unset _tm

cat << DESKTOPEOF > config/includes.chroot/usr/share/applications/Meles_Ekran_Alintisi.desktop
[Desktop Entry]
Name=Hızlı Ekran Alıntısı
Comment=Ekranın bir bölümünü veya tamamını kaydet
Exec=/usr/local/bin/meles-ekran-alintisi
Icon=camera-photo
Type=Application
Terminal=false
Categories=Utility;Graphics;
StartupNotify=true
DESKTOPEOF

# Paket araçları yalnızca Meles Ayarlar kartlarından açılır; GitHub tabanlı
# Meles_Guncelleme_Merkezi.desktop tek görünür güncelleme girişidir.
rm -f config/includes.chroot/usr/share/applications/Meles_Paket_Yukleyici.desktop \
      config/includes.chroot/usr/share/applications/Meles_Paket_Guncelleme.desktop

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
    Meles_OS_Kur.desktop Meles_Test_Kurulumu.desktop \
    Meles_Surucu_Kurucu.desktop Meles_Surucu_Merkezi.desktop Meles_Tasking.desktop \
    Meles_Terminal_Modu.desktop Meles_Sistem_Onarim.desktop \
    Meles_Paket_Yukleyici.desktop Meles_Heroic.desktop Meles_App.desktop \
    Meles_Paket_Merkezi.desktop Meles_Uygulama_Magazasi.desktop Meles_Suite.desktop
do
    rm -f "config/includes.chroot/etc/skel/Desktop/$desktop"
    rm -f "config/includes.chroot/etc/skel/Masaüstü/$desktop"
done

# Eski terminal tabanli Meles App / Meles Suite araclari kaldirildi.
rm -f config/includes.chroot/usr/local/bin/meles-app \
      config/includes.chroot/usr/local/bin/meles-suite \
      config/includes.chroot/usr/share/applications/Meles_App.desktop \
      config/includes.chroot/usr/share/applications/Meles_Suite.desktop

# Masaüstünü kapatıp kullanıcıyı siyah ekranda bırakan eski "Saf Terminal"
# aracı kaldırıldı; kalıntı dosyalar ISO'ya girmez.
rm -f config/includes.chroot/usr/local/bin/meles-terminal-modu \
      config/includes.chroot/usr/share/applications/Meles_Terminal_Modu.desktop

# Debian installer / Calamares "Install Debian" masaüstü simgeleri asla görünmesin.
for installer in \
    debian-installer-launcher.desktop install-debian.desktop \
    calamares-install-debian.desktop calamares.desktop
do
    rm -f "config/includes.chroot/etc/skel/Desktop/$installer"
    rm -f "config/includes.chroot/etc/skel/Masaüstü/$installer"
    rm -f "config/includes.chroot/usr/share/applications/$installer"
done

# Canlı oturum masaüstünde Meles Merkez ve Meles OS Kurulum kısayolları bulunur;
# kurulum sonrasında Meles OS Kurulum kısayolu hedef sistemden kaldırılır.
cat << 'DESKTOPEOF' > config/includes.chroot/usr/share/applications/Meles_Kisisel_Klasor.desktop
[Desktop Entry]
Name=Kişisel Klasör
Comment=Kullanıcı dosyalarınızı açın
Exec=/usr/local/bin/meles-home
Icon=folder-home
Type=Application
Terminal=false
Categories=Utility;
StartupNotify=true
DESKTOPEOF

for desktop_dir in config/includes.chroot/etc/skel/Desktop config/includes.chroot/etc/skel/Masaüstü; do
    mkdir -p "$desktop_dir"
    rm -f \
        "$desktop_dir/Meles_Yedekleme.desktop" \
        "$desktop_dir/Meles_Telefon_Baglantisi.desktop" \
        "$desktop_dir/Kisisel_Klasor.desktop" \
        "$desktop_dir/Meles_Test_Kurulumu.desktop"
    cp config/includes.chroot/usr/share/applications/Meles_Merkez.desktop "$desktop_dir/Meles_Merkez.desktop"
    cp config/includes.chroot/usr/share/applications/Meles_OS_Kurulum.desktop "$desktop_dir/Meles_OS_Kurulum.desktop"
    cp config/includes.chroot/usr/share/applications/Meles_Guncelleme_Merkezi.desktop "$desktop_dir/Meles_Guncelleme_Merkezi.desktop"
    cp config/includes.chroot/usr/share/applications/Meles_USB_Yazici.desktop "$desktop_dir/Meles_USB_Yazici.desktop"
    rm -f "$desktop_dir/Kurtarma_Menusu_Test.desktop"
    chmod 0755 "$desktop_dir/Meles_Merkez.desktop" "$desktop_dir/Meles_OS_Kurulum.desktop" \
               "$desktop_dir/Meles_Guncelleme_Merkezi.desktop" "$desktop_dir/Meles_USB_Yazici.desktop"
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
# Masaüstü simgelerini ilk oturumda güvenilir işaretle, Debian installer
# simgelerini kaldır ve canlı oturumda Meles OS Kurulum kısayolunu koru.
# Sonraki oturumlarda hemen çıkarak RAM/CPU tüketmez.
FLAG="$HOME/.config/meles-trust-goruldu"
[ -f "$FLAG" ] && exit 0

IS_LIVE=0
if grep -qw 'boot=live' /proc/cmdline 2>/dev/null || [ -e /run/live/medium ] || [ -e /lib/live/mount/medium ]; then
    IS_LIVE=1
fi

for dizin in "$HOME/Desktop" "$HOME/Masaüstü"; do
    [ -d "$dizin" ] || continue
    rm -f "$dizin/debian-installer-launcher.desktop" \
          "$dizin/install-debian.desktop" \
          "$dizin/calamares-install-debian.desktop" \
          "$dizin/Meles_Yedekleme.desktop" \
          "$dizin/Meles_Telefon_Baglantisi.desktop" \
          "$dizin/Kisisel_Klasor.desktop" \
          "$dizin/Meles_Test_Kurulumu.desktop"
    if [ "$IS_LIVE" -eq 1 ]; then
        if [ -f /usr/share/applications/Meles_OS_Kurulum.desktop ] && [ ! -f "$dizin/Meles_OS_Kurulum.desktop" ]; then
            cp /usr/share/applications/Meles_OS_Kurulum.desktop "$dizin/Meles_OS_Kurulum.desktop"
        fi
    else
        rm -f "$dizin/Meles_OS_Kurulum.desktop"
    fi
    rm -f "$dizin/Kurtarma_Menusu_Test.desktop" \
          "$dizin/Meles_Gelismis_Ayarlar.desktop" \
          "$dizin/Meles_Ince_Ayar.desktop" \
          "$dizin/Meles_Kontrol_Merkezi.desktop" \
          "$dizin/Meles_Arac_Kutusu.desktop" \
          "$dizin/Meles_Flutbox_Panel.desktop" \
          "$dizin/Meles_Paket_Guncelleme.desktop" \
          "$dizin/Meles_Paket_Yukleyici.desktop"
    for dosya in "$dizin"/*.desktop; do
        [ -f "$dosya" ] || continue
        chmod +x "$dosya" 2>/dev/null || true
        gio set "$dosya" metadata::trusted true 2>/dev/null || true
    done
done
mkdir -p "$(dirname "$FLAG")"
: > "$FLAG"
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
