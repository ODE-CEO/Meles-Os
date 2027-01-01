#!/bin/bash
# ==============================================================================
# MELES OS: UYGULAMA VE KISAYOL ENJEKTÖRÜ (BÖLÜM 1)
# ==============================================================================

echo ">>> [APP.SH - PART 1] Meles Temel Uygulamalar ve Kontrol Merkezi hazırlanıyor..."

# SUDO TUZAĞINI BOZAN DİNAMİK DİZİN TESPİTİ
if [ -n "$ASIL_DIZIN" ]; then
    KAYNAK_DIZIN="$ASIL_DIZIN"
elif [ -d "$HOME/meles_os_workspace" ]; then
    KAYNAK_DIZIN="$HOME/meles_os_workspace"
else
    KAYNAK_DIZIN="/home/yagiz/meles_os_workspace"
fi

export KAYNAK_DIZIN
export ASIL_DIZIN="$KAYNAK_DIZIN"

HEDEF_BIN="config/includes.chroot/usr/local/bin"
HEDEF_SHARE="config/includes.chroot/usr/local/share"
HEDEF_APPS="config/includes.chroot/usr/share/applications"
HEDEF_AUTOSTART="config/includes.chroot/etc/skel/.config/autostart"
HEDEF_XDG_AUTOSTART="config/includes.chroot/etc/xdg/autostart"
HEDEF_NAUTILUS_SCRIPTS="config/includes.chroot/etc/skel/.local/share/nautilus/scripts"

mkdir -p "$HEDEF_APPS" "$HEDEF_BIN" "$HEDEF_SHARE" "$HEDEF_AUTOSTART" "$HEDEF_XDG_AUTOSTART" "$HEDEF_NAUTILUS_SCRIPTS"

# Sistemin Varsayılan Versiyonunu İşleme
mkdir -p config/includes.chroot/etc
echo "26S03" > config/includes.chroot/etc/meles-version

# 1. Meles UI Görünüm Motoru
mkdir -p "$HEDEF_SHARE/meles_gorunum"
if [ -d "$KAYNAK_DIZIN/meles_gorunum" ]; then
    cp -r "$KAYNAK_DIZIN/meles_gorunum/"* "$HEDEF_SHARE/meles_gorunum/" 2>/dev/null || true
fi

# 2. MELES KARŞILAMA VE ARAÇLAR MERKEZİ (WELCOME SUITE)
if [ -d "$KAYNAK_DIZIN/Meles_Karsilama" ]; then
    echo ">>> [APP.SH] Meles Karşılama ve Araçlar Merkezi sisteme işleniyor..."
    mkdir -p "$HEDEF_SHARE/meles_karsilama"
    cp -r "$KAYNAK_DIZIN/Meles_Karsilama/"* "$HEDEF_SHARE/meles_karsilama/" 2>/dev/null || true

    # Binary Komut Sarmalayıcıları (/usr/local/bin)
    cat << 'BIN_EOF' > "$HEDEF_BIN/meles-karsilama"
#!/bin/bash
exec /usr/local/share/meles_karsilama/meles_karsilama.sh "$@"
BIN_EOF

    cat << 'BIN_EOF' > "$HEDEF_BIN/meles-araclar"
#!/bin/bash
exec /usr/local/share/meles_karsilama/meles_araclar.sh "$@"
BIN_EOF

    cat << 'BIN_EOF' > "$HEDEF_BIN/meles-ince-ayar"
#!/bin/bash
exec /usr/local/share/meles_karsilama/meles_ince_ayar.sh "$@"
BIN_EOF

    cat << 'BIN_EOF' > "$HEDEF_BIN/meles-tur"
#!/bin/bash
exec /usr/local/share/meles_karsilama/meles_tur.sh "$@"
BIN_EOF

    cat << 'BIN_EOF' > "$HEDEF_BIN/meles-home"
#!/bin/bash
exec xdg-open "$HOME"
BIN_EOF

    chmod +x "$HEDEF_BIN"/meles-*
    chmod +x "$HEDEF_BIN/meles-home"

    # Başlat Menüsü Kısayolu (ArcMenu Arama İndeksi)
    K_WELCOME="$HEDEF_APPS/Meles_Karsilama.desktop"
    cat << DSK_EOF > "$K_WELCOME"
[Desktop Entry]
Name=Meles Karşılama
Comment=Meles OS Başlangıç ve Karşılama Merkezi
Exec=meles-karsilama --show
Icon=preferences-system
Type=Application
Terminal=false
Categories=Settings;System;Utility;
StartupNotify=true
DSK_EOF
    chmod +x "$K_WELCOME"

    # Karşılama ekranı yalnızca yeni kullanıcının ilk oturumunda bir kez açılır.
    # Betik ilk çalıştırmadan sonra bu kullanıcı autostart girdisini kendisi siler;
    # sistem geneline (etc/xdg/autostart) eklenmez, böylece her oturumda açılmaz.
    cat << AUTO_EOF > "$HEDEF_AUTOSTART/meles-karsilama.desktop"
[Desktop Entry]
Type=Application
Exec=/usr/local/bin/meles-karsilama --first-run
Hidden=false
NoDisplay=false
X-GNOME-Autostart-enabled=true
Name=Meles Karşılama
Comment=Meles OS Başlangıç ve Karşılama Ekranı
Icon=preferences-system
AUTO_EOF
    chmod +x "$HEDEF_AUTOSTART/meles-karsilama.desktop"
    rm -f "$HEDEF_XDG_AUTOSTART/meles-karsilama.desktop"
fi

# 3. Gelişmiş Ayarlar (Kontrol Merkezi & Python Modern Menü)
if [ -f "$KAYNAK_DIZIN/gelismis_ayarlar.sh" ]; then
    echo ">>> [APP.SH] Gelişmiş Ayarlar aracı sisteme işleniyor..."
    cp "$KAYNAK_DIZIN/gelismis_ayarlar.sh" "$HEDEF_BIN/meles-ayarlar"
    chmod +x "$HEDEF_BIN/meles-ayarlar"
fi

if [ -f "$KAYNAK_DIZIN/meles_ayarlar_menu.py" ]; then
    echo ">>> [APP.SH] Gelişmiş Ayarlar arayüzü sisteme işleniyor..."
    cp "$KAYNAK_DIZIN/meles_ayarlar_menu.py" "$HEDEF_BIN/meles-ayarlar-gui"
    chmod +x "$HEDEF_BIN/meles-ayarlar-gui"
    EXEC_CMD="meles-ayarlar-gui"
else
    EXEC_CMD="meles-ayarlar"
fi

# Meles Ayarlar (kategori tabanlı sistem, güvenlik ve kişiselleştirme merkezi)
if [ -f "$KAYNAK_DIZIN/meles_ayarlar.py" ]; then
    cp "$KAYNAK_DIZIN/meles_ayarlar.py" "$HEDEF_BIN/meles_ayarlar.py"
    chmod 0755 "$HEDEF_BIN/meles_ayarlar.py"
    cat << 'AYARLARWRAPEOF' > "$HEDEF_BIN/meles-ayarlar-merkez"
#!/bin/bash
export QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-xcb}"
export QT_XCB_GL_INTEGRATION="${QT_XCB_GL_INTEGRATION:-none}"
export QT_STYLE_OVERRIDE="${QT_STYLE_OVERRIDE:-Fusion}"
exec python3 /usr/local/bin/meles_ayarlar.py "$@"
AYARLARWRAPEOF
    chmod 0755 "$HEDEF_BIN/meles-ayarlar-merkez"
fi

cat << 'AYARLARDESKTOPEOF' > "$HEDEF_APPS/Meles_Ayarlar.desktop"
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
chmod +x "$HEDEF_APPS/Meles_Ayarlar.desktop"

# Meles Araç Kutusu (sistem yönetimi) ve Flutbox görev çubuğu yöneticisi
rm -f "$HEDEF_BIN/meles_mx_araclari.py"
for _yeni_py in meles_arac_kutusu.py meles_flutbox_panel_menu.py; do
    if [ -f "$KAYNAK_DIZIN/$_yeni_py" ]; then
        cp "$KAYNAK_DIZIN/$_yeni_py" "$HEDEF_BIN/$_yeni_py"
        chmod 0755 "$HEDEF_BIN/$_yeni_py"
    fi
done
unset _yeni_py

# Meles Araç Kutusu, Flutbox paneli ve Gelişmiş Ayarlar arka uç olarak kalır;
# menüde yalnızca tek kanonik giriş Meles Ayarlar görünür.
rm -f "$HEDEF_APPS/Meles_Arac_Kutusu.desktop" \
      "$HEDEF_APPS/Meles_Flutbox_Panel.desktop" \
      "$HEDEF_APPS/Meles_Gelismis_Ayarlar.desktop"

# 4. GÜNCELLEME MERKEZİ EKLENİYOR
if [ -f "$KAYNAK_DIZIN/guncelleme_merkezi.sh" ]; then
    echo ">>> [APP.SH] Meles Paket Kurma ve Güncelleme Merkezi sisteme ekleniyor..."
    rm -f "$HEDEF_BIN/meles-guncelle"
    cp "$KAYNAK_DIZIN/guncelleme_merkezi.sh" \
        "$HEDEF_BIN/meles-guncelleme-merkezi"
    chmod +x "$HEDEF_BIN/meles-guncelleme-merkezi"

    # Meles_Guncelleme_Merkezi.desktop tek görünür güncelleme girişidir;
    # paket merkezi Meles Ayarlar kartlarından açılır.
    rm -f "$HEDEF_APPS/Meles_Paket_Guncelleme.desktop" \
          "$HEDEF_APPS/Meles_Paket_Yukleyici.desktop"
fi

# Örtüşen eski Meles araç kısayollarını menüden ve masaüstünden temizle.
rm -f "$HEDEF_APPS/Meles_Gelismis_Ayarlar.desktop" \
      "$HEDEF_APPS/Meles_Ince_Ayar.desktop" \
      "$HEDEF_APPS/Meles_Kontrol_Merkezi.desktop" \
      "$HEDEF_APPS/Meles_Arac_Kutusu.desktop" \
      "$HEDEF_APPS/Meles_Flutbox_Panel.desktop" \
      "$HEDEF_APPS/Kurtarma_Menusu_Test.desktop" \
      "$HEDEF_APPS/Meles_Paket_Guncelleme.desktop" \
      "$HEDEF_APPS/Meles_Paket_Yukleyici.desktop" \
      "config/includes.chroot/etc/skel/Desktop/Kurtarma_Menusu_Test.desktop" \
      "config/includes.chroot/etc/skel/Masaüstü/Kurtarma_Menusu_Test.desktop"

# 5-6. Eski Meles Suite ve Meles App terminal araclari kaldirildi (gereksiz
# bulundu); kalintilari sistemden temizle.
rm -f "$HEDEF_BIN/meles-suite" "$HEDEF_BIN/meles-app" \
      "$HEDEF_APPS/Meles_Suite.desktop" "$HEDEF_APPS/Meles_App.desktop"

# 7. CİHAZ VE BAĞLANTI MERKEZİ EKLENİYOR (Wi-Fi & Bluetooth)
if [ -f "$KAYNAK_DIZIN/cihaz_baglama.sh" ]; then
    echo ">>> [APP.SH] Meles Cihaz Bağlantı Merkezi sisteme işleniyor..."
    cp "$KAYNAK_DIZIN/cihaz_baglama.sh" "$HEDEF_BIN/meles-baglanti"
    chmod +x "$HEDEF_BIN/meles-baglanti"

    K_BAGLANTI="$HEDEF_APPS/Meles_Cihaz_Baglanti_Merkezi.desktop"
    cat << DSK_EOF > "$K_BAGLANTI"
[Desktop Entry]
Name=Cihaz Bağlantı Merkezi
Comment=Wi-Fi ve Bluetooth Aygıt Yöneticisi
Exec=meles-baglanti
Icon=network-wireless
Type=Application
Terminal=false
Categories=Network;Settings;
StartupNotify=true
DSK_EOF
    chmod +x "$K_BAGLANTI"
fi

# 8. SİSTEM VE BİLDİRİM BEKÇİSİ (SYSTEMD SERVİSİ)
# Meles sistem bekçisi (RAM/CPU/OOM/panik izleme, pil ve güncelleme bildirimi)
# 02 modülünde /usr/local/sbin/meles-bekci ve meles-bekci.service olarak
# kurulur. Eski kullanıcı otomatik başlatma kopyası kaldırılır; böylece ikinci
# bir bekçi süreci çalışmaz.
rm -f "$HEDEF_BIN/meles-bekci" \
      "$HEDEF_AUTOSTART/meles-bekci.desktop" \
      "$HEDEF_XDG_AUTOSTART/meles-bekci.desktop"

# BÖLÜM 2'Yİ ÇAĞIR
if [ -f "$KAYNAK_DIZIN/app_part2.sh" ]; then
    chmod +x "$KAYNAK_DIZIN/app_part2.sh"
    bash "$KAYNAK_DIZIN/app_part2.sh"
elif [ -f "./app_part2.sh" ]; then
    chmod +x "./app_part2.sh"
    bash "./app_part2.sh"
fi
