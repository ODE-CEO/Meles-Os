#!/bin/bash
# ==============================================================================
# MELES AYARLAR VE KURTARMA MENÜSÜ - X11 İSTEMCİ BAŞLATICI
# xinit tarafından çağrılır; mor arka planı, fare imlecini, klavye düzenini ve
# hafif pencere yöneticisini hazırlayıp C++/Qt5 kurtarma arayüzünü çalıştırır.
# ==============================================================================
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export LC_ALL=C.UTF-8
export QT_QPA_PLATFORM=xcb
export QT_XCB_GL_INTEGRATION=none
export QT_STYLE_OVERRIDE=Fusion
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/meles-kurtarma}"
export XCURSOR_THEME=Adwaita
export XCURSOR_SIZE=24
export XDG_CURRENT_DESKTOP=MelesKurtarma
export QT_AUTO_SCREEN_SCALE_FACTOR=0

UI="${MELES_KURTARMA_UI:-/usr/local/share/meles-kurtarma/meles-kurtarma-ui}"

mkdir -p "$XDG_RUNTIME_DIR" 2>/dev/null || true
chmod 700 "$XDG_RUNTIME_DIR" 2>/dev/null || true

xsetroot -solid "#140a26" -cursor_name left_ptr 2>/dev/null || true
if command -v setxkbmap >/dev/null 2>&1; then
    setxkbmap tr 2>/dev/null || true
fi

if [ ! -x "$UI" ]; then
    echo "Görsel kurtarma menüsü (C++/Qt5) bulunamadı veya çalıştırılabilir değil: $UI" >&2
    exit 127
fi

# Pencere odağı ve iletişim kutuları için hafif bir pencere yöneticisi dene.
# Kurulu değilse veya başlamazsa arayüz tam ekran yine çalışır.
WM_PID=""
if command -v xfwm4 >/dev/null 2>&1 && command -v dbus-run-session >/dev/null 2>&1; then
    dbus-run-session -- xfwm4 --compositor=off >/dev/null 2>&1 &
    WM_PID=$!
    sleep 1
fi

RC=0
if command -v dbus-run-session >/dev/null 2>&1; then
    dbus-run-session -- "$UI" "$@" || RC=$?
else
    "$UI" "$@" || RC=$?
fi

if [ -n "$WM_PID" ]; then
    kill "$WM_PID" 2>/dev/null || true
fi
exit "$RC"
