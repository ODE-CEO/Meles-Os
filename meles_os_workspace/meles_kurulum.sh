#!/bin/bash
# ==============================================================================
# MELES OS KURULUM - MASAÜSTÜ VE BOOT KURULUM YÜKLEYİCİ
# ==============================================================================

set -e

ASIL_DIZIN="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HEDEF_BIN="/usr/local/bin"
HEDEF_SHARE="/usr/local/share/meles_kurulum"

echo ">>> [MELES OS KURULUM] Kurulum dosyaları hazırlanıyor..."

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
    for f in meles_kurulum_ui.py meles_kurulum_backend.sh; do
        if [ -f "$ASIL_DIZIN/$f" ]; then
            cp "$ASIL_DIZIN/$f" "$HEDEF_SHARE/$f"
        elif [ ! -f "$HEDEF_SHARE/$f" ]; then
            echo "[HATA] Gerekli kurulum dosyası bulunamadı: $ASIL_DIZIN/$f" >&2
            exit 1
        fi
    done
    [ -f "$ASIL_DIZIN/meleslogo.png" ] && cp "$ASIL_DIZIN/meleslogo.png" "$HEDEF_SHARE/meleslogo.png"
    chmod 0755 "$HEDEF_SHARE/meles_kurulum_ui.py" "$HEDEF_SHARE/meles_kurulum_backend.sh"

    cat << 'EOF' > "$HEDEF_BIN/meles-kurulum"
#!/bin/bash
export QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-xcb}"
export QT_XCB_GL_INTEGRATION="${QT_XCB_GL_INTEGRATION:-none}"
export QT_STYLE_OVERRIDE="${QT_STYLE_OVERRIDE:-Fusion}"
TARGET="/usr/local/share/meles_kurulum/meles_kurulum_ui.py"
if [ -x "$TARGET" ] && [ "$(head -c 4 "$TARGET" 2>/dev/null | od -An -tx1 2>/dev/null | tr -d ' \n')" = "7f454c46" ]; then
    exec "$TARGET" "$@"
fi
exec python3 "$TARGET" "$@"
EOF
    chmod 0755 "$HEDEF_BIN/meles-kurulum"

    EXEC_CMD="/usr/local/bin/meles-kurulum"
    ICON_PATH="$HEDEF_SHARE/meleslogo.png"
    APP_DIR="/usr/share/applications"
else
    EXEC_CMD="python3 $ASIL_DIZIN/meles_kurulum_ui.py"
    ICON_PATH="$ASIL_DIZIN/meleslogo.png"
    APP_DIR="$USER_HOME/.local/share/applications"
fi

DESKTOP_TARGETS=("$USER_HOME/Desktop")
[ -d "$USER_HOME/Masaüstü" ] && DESKTOP_TARGETS+=("$USER_HOME/Masaüstü")

for D_DIR in "${DESKTOP_TARGETS[@]}"; do
    mkdir -p "$D_DIR"
    cat << DESKTOPEOF > "$D_DIR/Meles_OS_Kurulum.desktop"
[Desktop Entry]
Name=Meles OS Kurulum
Comment=Meles OS Kurulum Sihirbazı
Exec=$EXEC_CMD
Icon=$ICON_PATH
Type=Application
Terminal=false
Categories=System;Settings;
StartupNotify=true
DESKTOPEOF
    chmod 0755 "$D_DIR/Meles_OS_Kurulum.desktop"
    if [ "$EUID" -eq 0 ] && [ "$TARGET_USER" != "root" ]; then
        chown "$TARGET_USER:$TARGET_USER" "$D_DIR/Meles_OS_Kurulum.desktop" 2>/dev/null || true
    fi
    gio set "$D_DIR/Meles_OS_Kurulum.desktop" metadata::trusted true 2>/dev/null || true
done

mkdir -p "$APP_DIR"
cat << DESKTOPEOF > "$APP_DIR/Meles_OS_Kurulum.desktop"
[Desktop Entry]
Name=Meles OS Kurulum
Comment=Meles OS Kurulum Sihirbazı
Exec=$EXEC_CMD
Icon=$ICON_PATH
Type=Application
Terminal=false
Categories=System;Settings;
StartupNotify=true
DESKTOPEOF
chmod 0755 "$APP_DIR/Meles_OS_Kurulum.desktop"

echo ">>> [MELES OS KURULUM] Kurulum kısayolları hazırlandı."
exit 0
