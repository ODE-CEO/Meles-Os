#!/bin/bash
# ==============================================================================
# MELES OS TEST KURULUMU - MASAÜSTÜ KURULUM YÜKLEYİCİ
# Calamares kullanılmadan baştan yazılmıştır. Yalnızca masaüstünde çalışır,
# boot/kiosk modunda yer almaz; orijinal meleskurulum.sh'a dokunulmaz.
# ==============================================================================

set -e

ASIL_DIZIN="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HEDEF_BIN="/usr/local/bin"
HEDEF_SHARE="/usr/local/share/meles_test_kurulum"

echo ">>> [MELES TEST KURULUM] Masaüstü kurulum dosyaları hazırlanıyor..."

# 1. PyQt5 kontrolü
if ! python3 -c "import PyQt5" 2>/dev/null; then
    echo "[!] PyQt5 bulunamadı."
    if [ "$EUID" -eq 0 ]; then
        apt-get update -qq && apt-get install -y python3-pyqt5 -qq || true
    else
        echo "[!] Lütfen 'sudo apt install python3-pyqt5' ile kurun."
    fi
fi

TARGET_USER="${SUDO_USER:-$USER}"
USER_HOME=$(getent passwd "$TARGET_USER" 2>/dev/null | cut -d: -f6 || echo "$HOME")
[ -n "$USER_HOME" ] || USER_HOME="$HOME"

if [ "$EUID" -eq 0 ]; then
    mkdir -p "$HEDEF_SHARE"
    cp "$ASIL_DIZIN/melestestkurulum_ui.py" "$HEDEF_SHARE/melestestkurulum_ui.py"
    cp "$ASIL_DIZIN/melestestkurulum_backend.sh" "$HEDEF_SHARE/melestestkurulum_backend.sh"
    [ -f "$ASIL_DIZIN/meleslogo.png" ] && cp "$ASIL_DIZIN/meleslogo.png" "$HEDEF_SHARE/meleslogo.png"
    chmod 0755 "$HEDEF_SHARE/melestestkurulum_ui.py" "$HEDEF_SHARE/melestestkurulum_backend.sh"

    cat << 'EOF' > "$HEDEF_BIN/melestestkurulum"
#!/bin/bash
export QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-xcb}"
export QT_XCB_GL_INTEGRATION="${QT_XCB_GL_INTEGRATION:-none}"
export QT_STYLE_OVERRIDE="${QT_STYLE_OVERRIDE:-Fusion}"
exec python3 /usr/local/share/meles_test_kurulum/melestestkurulum_ui.py "$@"
EOF
    chmod 0755 "$HEDEF_BIN/melestestkurulum"
    ln -sf "$HEDEF_BIN/melestestkurulum" "$HEDEF_BIN/melestestkurulum.sh"

    EXEC_CMD="melestestkurulum"
    ICON_PATH="$HEDEF_SHARE/meleslogo.png"
    APP_DIR="/usr/share/applications"
else
    EXEC_CMD="python3 $ASIL_DIZIN/melestestkurulum_ui.py"
    ICON_PATH="$ASIL_DIZIN/meleslogo.png"
    APP_DIR="$USER_HOME/.local/share/applications"
fi

# Masaüstü kısayollarını oluştur (hem Desktop hem varsa Masaüstü)
DESKTOP_TARGETS=("$USER_HOME/Desktop")
[ -d "$USER_HOME/Masaüstü" ] && DESKTOP_TARGETS+=("$USER_HOME/Masaüstü")

for D_DIR in "${DESKTOP_TARGETS[@]}"; do
    mkdir -p "$D_DIR"
    cat << DESKTOPEOF > "$D_DIR/Meles_Test_Kurulumu.desktop"
[Desktop Entry]
Name=Meles OS Test Kurulumu
Comment=Meles OS Masaüstü Kurulum Sihirbazı (Calamares kullanmadan)
Exec=$EXEC_CMD
Icon=$ICON_PATH
Type=Application
Terminal=false
Categories=System;Settings;
StartupNotify=true
DESKTOPEOF
    chmod 0755 "$D_DIR/Meles_Test_Kurulumu.desktop"
    if [ "$EUID" -eq 0 ] && [ "$TARGET_USER" != "root" ]; then
        chown "$TARGET_USER:$TARGET_USER" "$D_DIR/Meles_Test_Kurulumu.desktop" 2>/dev/null || true
    fi
    gio set "$D_DIR/Meles_Test_Kurulumu.desktop" metadata::trusted true 2>/dev/null || true
done

mkdir -p "$APP_DIR"
cat << DESKTOPEOF > "$APP_DIR/melestestkurulum.desktop"
[Desktop Entry]
Name=Meles OS Test Kurulumu
Comment=Meles OS Masaüstü Kurulum Sihirbazı (Calamares kullanmadan)
Exec=$EXEC_CMD
Icon=$ICON_PATH
Type=Application
Terminal=false
Categories=System;Settings;
StartupNotify=true
DESKTOPEOF
chmod 0755 "$APP_DIR/melestestkurulum.desktop"

echo ">>> [MELES TEST KURULUM] Masaüstü kısayolu hazırlandı."
echo ">>> [MELES TEST KURULUM] 'Meles OS Test Kurulumu' simgesine çift tıklayarak başlatabilirsiniz."
echo ">>> [MELES TEST KURULUM] Bu kurulum yalnızca masaüstündedir (boot'ta açılmaz) ve Calamares kullanmaz."

exit 0
