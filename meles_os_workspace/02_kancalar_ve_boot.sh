#!/bin/bash
# ------------------------------------------------------------------------------
# MODÜL 2: SİSTEM KANCALARI, BOOT ANİMASYONU VE GRUB/ISOLINUX HACKLERİ
# ------------------------------------------------------------------------------
echo ">>> [6/11] Sistem kancaları (Hooks) oluşturuluyor..."
mkdir -p config/hooks/normal

# Optional gaming packages are installed only when selected in Meles Kurulum.
# i386 multiarch is added on the target only if a selected package needs it.
rm -f config/hooks/normal/00-multiarch-wine-gaming.hook.chroot \
      config/hooks/normal/00-multiarch-wine.hook.chroot

# Kanca 2: Wayland'i Kapatıp X11 Zorlama (GNOME/GDM3)
cat << 'HOOKEOF' > config/hooks/normal/01-disable-wayland.hook.chroot
#!/bin/sh
mkdir -p /etc/gdm3
for CONF in /etc/gdm3/daemon.conf /etc/gdm3/custom.conf; do
    touch "$CONF"
    sed -i '/^WaylandEnable=/d; /^#WaylandEnable=/d' "$CONF"
    if grep -q '^\[daemon\]' "$CONF"; then
        sed -i '/^\[daemon\]/a WaylandEnable=false' "$CONF"
    else
        printf '\n[daemon]\nWaylandEnable=false\n' >> "$CONF"
    fi
done
HOOKEOF
chmod +x config/hooks/normal/01-disable-wayland.hook.chroot

# Kanca 2b: Masaüstü oturum yöneticileri (canlı ISO varsayılanı GNOME/gdm3;
# hedef sistemde seçilen masaüstüne göre Meles kurulum motoru etkinleştirir)
cat << 'HOOKEOF' > config/hooks/normal/01-enable-autologin.hook.chroot
#!/bin/sh
# GNOME / GDM3 (canlı varsayılan; Debian gdm3 birincil olarak daemon.conf okur)
mkdir -p /etc/gdm3
for CONF in /etc/gdm3/daemon.conf /etc/gdm3/custom.conf; do
    touch "$CONF"
    sed -i '/^AutomaticLoginEnable=/d; /^AutomaticLogin=/d; /^TimedLoginEnable=/d; /^TimedLogin=/d; /^TimedLoginDelay=/d' "$CONF"
    if grep -q '^\[daemon\]' "$CONF"; then
        sed -i '/^\[daemon\]/a AutomaticLoginEnable=true\nAutomaticLogin=meles' "$CONF"
    else
        cat >> "$CONF" << 'GDM_EOF'
[daemon]
AutomaticLoginEnable=true
AutomaticLogin=meles
GDM_EOF
    fi
done

# KDE Plasma / SDDM (kurulumda KDE seçilirse etkinleştirilir)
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

# XFCE / LightDM (kurulumda XFCE seçilirse etkinleştirilir)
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

# Canlı ISO varsayılanı: GNOME (gdm3). Diğer DM'ler hedef kurulumda seçilir.
systemctl disable sddm.service lightdm.service 2>/dev/null || true
systemctl enable gdm3.service 2>/dev/null || true
mkdir -p /etc/X11
echo "/usr/sbin/gdm3" > /etc/X11/default-display-manager
HOOKEOF
chmod +x config/hooks/normal/01-enable-autologin.hook.chroot

# Kanca 2c: gnome-keyring PAM ve oturum bileşenlerini etkinleştir
cat << 'HOOKEOF' > config/hooks/normal/01b-gnome-keyring.hook.chroot
#!/bin/sh
# gnome-keyring PAM, D-Bus ve systemd kullanıcı servisleri üzerinden çalışır.
# GDM otomatik oturumunda gnome-session'ın XDG autostart ile başlattığı
# app-gnome-gnome-keyring-*.scope işleri başarısız olduğu için bu girişleri
# devre dışı bırakıp servisi systemd/PAM üzerinden etkinleştiriyoruz.
if [ -f /usr/share/pam-configs/gnome-keyring ]; then
    DEBIAN_FRONTEND=noninteractive pam-auth-update --enable gnome-keyring >/dev/null 2>&1 || true
fi
for desktop_file in /etc/xdg/autostart/gnome-keyring-*.desktop; do
    [ -f "$desktop_file" ] || continue
    sed -i '/^Hidden=/d; /^X-GNOME-Autostart-enabled=/d' "$desktop_file"
    printf '\nHidden=true\nX-GNOME-Autostart-enabled=false\n' >> "$desktop_file"
done
# Eski/bozuk kullanıcı scope artıklarını temizle
rm -rf /run/user/*/systemd/transient/app-gnome-gnome*keyring*.scope 2>/dev/null || true
systemctl --global enable gnome-keyring-daemon.socket 2>/dev/null || true
systemctl --global enable gnome-keyring-daemon.service 2>/dev/null || true
HOOKEOF
chmod +x config/hooks/normal/01b-gnome-keyring.hook.chroot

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
# fonts-dejavu-core ve plymouth-label canli paket listesinde kuruludur.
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
Description=Meles Ayarlar ve Kurtarma Menüsü - acil durum hata ekranı
After=systemd-journald.service
Before=emergency.service
ConditionPathExists=/usr/local/sbin/meles-bsod.sh

[Service]
Type=oneshot
ExecStartPre=-/bin/plymouth quit
ExecStart=/usr/local/sbin/meles-bsod.sh
StandardInput=tty-force
StandardOutput=tty
StandardError=tty
TTYPath=/dev/tty1
TTYReset=yes
TTYVHangup=yes
KillMode=process
TimeoutSec=0
BSOD_SERVICE_EOF

cat << 'BSOD_TARGET_EOF' > config/includes.chroot/etc/systemd/system/emergency.target.d/meles-bsod.conf
[Unit]
Wants=meles-bsod.service
BSOD_TARGET_EOF

# ==============================================================================
# KURTARMA MENÜSÜ (GRUB ve ISOLINUX'taki "Kurtarma menüsüne git" seçeneği)
# ==============================================================================
mkdir -p config/includes.chroot/usr/local/sbin \
         config/includes.chroot/usr/local/share/meles-kurtarma \
         config/includes.chroot/usr/local/src/meles-kurtarma
for dosya in meles-kurtarma.sh meles-kurtarma-islem.sh meles-kurtarma-launcher.sh; do
    if [ ! -f "$ASIL_DIZIN/$dosya" ]; then
        echo "Kurtarma menüsü kaynağı bulunamadı: $dosya" >&2
        exit 1
    fi
    cp "$ASIL_DIZIN/$dosya" "config/includes.chroot/usr/local/sbin/$dosya"
    chmod 0755 "config/includes.chroot/usr/local/sbin/$dosya"
done
for dosya in meles-kurtarma-x.sh; do
    if [ ! -f "$ASIL_DIZIN/$dosya" ]; then
        echo "Kurtarma menüsü kaynağı bulunamadı: $dosya" >&2
        exit 1
    fi
    cp "$ASIL_DIZIN/$dosya" "config/includes.chroot/usr/local/share/meles-kurtarma/$dosya"
    chmod 0755 "config/includes.chroot/usr/local/share/meles-kurtarma/$dosya"
done
if [ ! -f "$ASIL_DIZIN/meles-kurtarma-ui.cpp" ]; then
    echo "Kurtarma menüsü C++/Qt5 kaynağı bulunamadı: meles-kurtarma-ui.cpp" >&2
    exit 1
fi
cp "$ASIL_DIZIN/meles-kurtarma-ui.cpp" \
    config/includes.chroot/usr/local/src/meles-kurtarma/meles-kurtarma-ui.cpp
chmod 0644 config/includes.chroot/usr/local/src/meles-kurtarma/meles-kurtarma-ui.cpp

# Görsel kurtarma menüsü (C++/Qt5) derleme kancası. Python kullanılmaz.
cat << 'KURTARMA_BUILD_HOOK_EOF' > config/hooks/normal/09-derle-kurtarma-ui.hook.chroot
#!/bin/sh
set -e
echo "[HOOK] Meles Ayarlar ve Kurtarma Menüsü (C++/Qt5) derleniyor..."
SRC=/usr/local/src/meles-kurtarma/meles-kurtarma-ui.cpp
OUT=/usr/local/share/meles-kurtarma/meles-kurtarma-ui
if [ ! -f "$SRC" ]; then
    echo "HATA: Kurtarma menüsü kaynağı bulunamadı: $SRC" >&2
    exit 1
fi
if command -v pkg-config >/dev/null 2>&1 && pkg-config --exists Qt5Widgets 2>/dev/null; then
    CFLAGS="$(pkg-config --cflags Qt5Widgets)"
    LIBS="$(pkg-config --libs Qt5Widgets)"
else
    QT=/usr/include/x86_64-linux-gnu/qt5
    CFLAGS="-I$QT -I$QT/QtCore -I$QT/QtGui -I$QT/QtWidgets"
    LIBS="-lQt5Widgets -lQt5Gui -lQt5Core"
fi
mkdir -p "$(dirname "$OUT")"
# shellcheck disable=SC2086
g++ -std=c++14 -O2 -fPIC -s -Wall -Wextra -Wno-unused-parameter \
    "$SRC" $CFLAGS $LIBS -o "$OUT"
chmod 0755 "$OUT"
test -x "$OUT"
rm -f "$SRC"
echo "[HOOK] Görsel kurtarma menüsü derlendi (makine kodu) ve kaynak temizlendi: $OUT"
KURTARMA_BUILD_HOOK_EOF
chmod 0755 config/hooks/normal/09-derle-kurtarma-ui.hook.chroot

# Meles .sh ve .py betiklerini yerel makine kodu (ELF) olarak derleyen kanca.
# Kaynak kodları imaj içinde düz metin olarak bırakmamak için derleme sonrası
# doğrulanmış ikili çıktıları yerlerine koyar.
cat << 'BIN_BUILD_HOOK_EOF' > config/hooks/normal/97-derle-meles-ikili.hook.chroot
#!/bin/sh
# ==============================================================================
# MELES OS - .sh VE .py BETİKLERİNİ MAKİNE KODU (ELF) OLARAK DERLEME KANCASI
# ==============================================================================
echo "[HOOK-97] Meles betikleri yerel makine koduna (ELF) derleniyor..."

HEDEF_DIZINLER="/usr/local/bin /usr/local/sbin /usr/local/share/meles_kurulum /usr/local/share/meles_karsilama /usr/local/share/meles-kurtarma /usr/local/share/meles_gorunum"
REF_LIST="/tmp/meles_elf_refs.$$"
: > "$REF_LIST"

# 1) .sh betiklerini shc ile ELF ikili dosyasına derle
if command -v shc >/dev/null 2>&1; then
    for dir in $HEDEF_DIZINLER; do
        [ -d "$dir" ] || continue
        find "$dir" -maxdepth 2 -type f -name '*.sh' | while IFS= read -r f; do
            case "$f" in
                *.x|*.x.c) continue ;;
                # Kritik boot/kiosk ve kurulum motoru betikleri shc ile sarıldığında
                # xinit/systemd altında veya büyük heredoc/pipefail akışlarında sessizce
                # çökebilir; bu dosyalar güvenli biçimde kabuk betiği olarak bırakılır.
                */meles-kiosk-session.sh|*/meles-kiosk.sh|*/meles-install-ui.sh|*/meles_kurulum_backend.sh|*/meles-first-boot-grub.sh|*/meles-post-install.sh)
                    echo "[HOOK-97] SH -> SH (kritik kurulum/kiosk; ELF derlemesi atlandi): $f"
                    continue
                    ;;
            esac
            if shc -r -f "$f" -o "${f}.bin" >/dev/null 2>&1 && [ -x "${f}.bin" ]; then
                rm -f "${f}.x.c" "${f}.bin.x.c"
                mv -f "${f}.bin" "$f"
                chmod 0755 "$f"
                printf '%s\n' "$f" >> "$REF_LIST"
                echo "[HOOK-97] SH -> ELF: $f"
            else
                rm -f "${f}.bin" "${f}.x.c" "${f}.bin.x.c"
                echo "[HOOK-97] UYARI: shc derlemesi atlandi: $f"
            fi
        done
    done
else
    echo "[HOOK-97] UYARI: shc bulunamadı; .sh derlemesi atlanıyor."
fi

# 2) .py dosyalarını Cython (--embed) + gcc ile ELF makine koduna derle
# import edilen yardımcı modüller .pyc olarak derlenir; diğerleri ELF yapılır.
if command -v cython3 >/dev/null 2>&1 && command -v gcc >/dev/null 2>&1 && command -v python3-config >/dev/null 2>&1; then
    PY_CFLAGS="$(python3-config --cflags --embed 2>/dev/null || python3-config --cflags 2>/dev/null || true)"
    PY_LDFLAGS="$(python3-config --ldflags --embed 2>/dev/null || python3-config --ldflags 2>/dev/null || true)"
    for dir in $HEDEF_DIZINLER; do
        [ -d "$dir" ] || continue
        find "$dir" -maxdepth 2 -type f -name '*.py' | while IFS= read -r f; do
            base="$(basename "$f")"
            if [ "$base" = "meles_medya_cikar.py" ] || [ "$base" = "ui_driver.py" ] || [ "$base" = "__init__.py" ]; then
                if python3 -m compileall -q -b "$f" >/dev/null 2>&1 && [ -f "${f%py}pyc" ]; then
                    rm -f "$f"
                    echo "[HOOK-97] PY (modül) -> PYC: ${f%py}pyc"
                fi
                continue
            fi
            # PyQt5 arayüzleri ve __file__ kullanan betikler Cython --embed ile
            # ELF'e çevrildiğinde __file__ tanımsız kalır (NameError) ve bazı
            # başlatıcılar bunları 'python3 dosya.py' ile çağırdığı için bozulur.
            # Bu dosyalar güvenli biçimde Python kaynağı olarak bırakılır.
            if grep -qE 'PyQt5|__file__' "$f" 2>/dev/null; then
                echo "[HOOK-97] PY -> PY (PyQt5/__file__; ELF derlemesi atlandi): $f"
                continue
            fi
            tmpc="${f%.py}.c"
            tmpbin="${f%.py}.elf"
            tmpsrc="$f"
            base_noext="${base%.py}"
            # Tire (-) iceren dosya adlari Cython modul adi olamayacagindan gecici kopya kullan
            if printf '%s' "$base_noext" | grep -q '-'; then
                safe_name="$(printf '%s' "$base_noext" | tr '-' '_')"
                tmpsrc="$(dirname "$f")/${safe_name}.py"
                tmpc="$(dirname "$f")/${safe_name}.c"
                tmpbin="$(dirname "$f")/${safe_name}.elf"
                cp -f "$f" "$tmpsrc"
            fi
            if cython3 -3 --embed -o "$tmpc" "$tmpsrc" >/dev/null 2>&1 && \
               # shellcheck disable=SC2086
               gcc -O2 -s "$tmpc" $PY_CFLAGS $PY_LDFLAGS -o "$tmpbin" >/dev/null 2>&1 && \
               [ -x "$tmpbin" ]; then
                rm -f "$tmpc"
                [ "$tmpsrc" != "$f" ] && rm -f "$tmpsrc"
                mv -f "$tmpbin" "$f"
                chmod 0755 "$f"
                printf '%s\n' "$f" >> "$REF_LIST"
                echo "[HOOK-97] PY -> ELF: $f"
            else
                rm -f "$tmpc" "$tmpbin"
                [ "$tmpsrc" != "$f" ] && rm -f "$tmpsrc"
                if python3 -m compileall -q -b "$f" >/dev/null 2>&1 && [ -f "${f%py}pyc" ]; then
                    echo "[HOOK-97] UYARI: PY ELF derlenemedi, PYC uretildi: ${f%py}pyc"
                else
                    echo "[HOOK-97] UYARI: PY derlemesi atlandi: $f"
                fi
            fi
        done
    done
else
    echo "[HOOK-97] UYARI: cython3/gcc/python3-config eksik; sadece compileall çalıştırılıyor."
    for dir in $HEDEF_DIZINLER; do
        [ -d "$dir" ] || continue
        python3 -m compileall -q -b "$dir" >/dev/null 2>&1 || true
    done
fi

# 3) ELF'e dönüştürülen dosyaları 'python3 <dosya>' / 'bash <dosya>' ile çağıran
# .desktop ve metin wrapper dosyalarını doğrudan ikiliyi çalıştıracak şekilde güncelle.
# 'file' komutu yüklü olmasa bile çalışması için ELF başlık baytını doğrudan kontrol et.
is_text_file() {
    [ -f "$1" ] || return 1
    case "$(head -c 4 "$1" 2>/dev/null | od -An -tx1 2>/dev/null | tr -d ' \n')" in
        7f454c46) return 1 ;;
    esac
    grep -Iq . "$1" 2>/dev/null
}

if [ -s "$REF_LIST" ]; then
    while IFS= read -r target; do
        [ -n "$target" ] || continue
        esc="$(printf '%s' "$target" | sed 's/[\/&]/\\&/g')"
        for ddir in /usr/share/applications /etc/skel/Desktop /etc/skel/Masaüstü /etc/xdg/autostart /usr/local/bin; do
            [ -d "$ddir" ] || continue
            find "$ddir" -maxdepth 2 -type f \( -name '*.desktop' -o -name 'meles-*' \) | while IFS= read -r ref; do
                is_text_file "$ref" || continue
                sed -i "s|python3[[:space:]]\+${esc}|${esc}|g; s|bash[[:space:]]\+${esc}|${esc}|g" "$ref" 2>/dev/null || true
            done
        done
    done < "$REF_LIST"
fi
rm -f "$REF_LIST"

# meles-medya-cikar wrapper'ini .pyc dosyasina gore guncelle (kaynak .py silinmis olabilir)
if [ -f /usr/local/bin/meles-medya-cikar ] && [ ! -f /usr/local/share/meles_kurulum/meles_medya_cikar.py ] && [ -f /usr/local/share/meles_kurulum/meles_medya_cikar.pyc ]; then
    if is_text_file /usr/local/bin/meles-medya-cikar; then
        sed -i 's|meles_medya_cikar\.py|meles_medya_cikar.pyc|g' /usr/local/bin/meles-medya-cikar 2>/dev/null || true
    fi
fi

echo "[HOOK-97] Makine kodu derleme adımı tamamlandı."
exit 0
BIN_BUILD_HOOK_EOF
chmod 0755 config/hooks/normal/97-derle-meles-ikili.hook.chroot

cat << 'RECOVERY_SERVICE_EOF' > config/includes.chroot/etc/systemd/system/meles-recovery.service
[Unit]
Description=Meles Ayarlar ve Kurtarma Menüsü
ConditionKernelCommandLine=meles_mode=recovery
After=local-fs.target plymouth-quit.service
Before=getty@tty1.service

[Service]
Type=oneshot
ExecStartPre=-/bin/plymouth quit
ExecStart=/usr/local/sbin/meles-kurtarma-launcher.sh
StandardInput=tty-force
StandardOutput=tty
StandardError=tty
TTYPath=/dev/tty1
TTYReset=yes
TTYVHangup=yes
KillMode=process
TimeoutSec=0

[Install]
WantedBy=multi-user.target
RECOVERY_SERVICE_EOF

mkdir -p config/includes.chroot/etc/systemd/system/multi-user.target.wants
ln -sfn ../meles-recovery.service \
    config/includes.chroot/etc/systemd/system/multi-user.target.wants/meles-recovery.service

# ==============================================================================
# KERNEL PANIC / OOM / AŞIRI RAM-CPU YÜKÜ: MOR-MAVİ BSOD VE KURTARMA AKIŞI
# ==============================================================================
for _betik in meles-hata-denetle.sh meles-bsod-tetikle.sh meles-kapatma-temizle.sh; do
    if [ ! -f "$ASIL_DIZIN/$_betik" ]; then
        echo "Hata/BSOD betiği bulunamadı: $_betik" >&2
        exit 1
    fi
    cp "$ASIL_DIZIN/$_betik" "config/includes.chroot/usr/local/sbin/$_betik"
    chmod 0755 "config/includes.chroot/usr/local/sbin/$_betik"
done
unset _betik
if [ ! -f "$ASIL_DIZIN/meles_bekci.sh" ]; then
    echo "Sistem bekçisi kaynağı bulunamadı: meles_bekci.sh" >&2
    exit 1
fi
cp "$ASIL_DIZIN/meles_bekci.sh" config/includes.chroot/usr/local/sbin/meles-bekci
chmod 0755 config/includes.chroot/usr/local/sbin/meles-bekci

mkdir -p config/includes.chroot/etc/systemd/system/multi-user.target.wants

# Açılışta önceki oturumun hata kaydını denetler; hata varsa BSOD ekranını
# gösterip Meles Ayarlar ve Kurtarma Menüsü'ne yönlendirir. Hata yoksa hızla çıkar.
cat << 'BOOT_BSOD_EOF' > config/includes.chroot/etc/systemd/system/meles-bsod-boot.service
[Unit]
Description=Meles Ayarlar ve Kurtarma Menüsü - açılış hata denetimi ve BSOD
After=local-fs.target systemd-journald.service systemd-remount-fs.service
Before=display-manager.service getty@tty1.service
ConditionKernelCommandLine=!meles_mode=recovery
ConditionKernelCommandLine=!meles_mode=live
ConditionKernelCommandLine=!meles_mode=install

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/meles-hata-denetle.sh
ExecStart=/usr/local/sbin/meles-bsod-tetikle.sh --baslangic
StandardInput=tty-force
StandardOutput=tty
StandardError=tty
TTYPath=/dev/tty1
TTYReset=yes
TTYVHangup=yes
KillMode=process
TimeoutSec=0

[Install]
WantedBy=multi-user.target
BOOT_BSOD_EOF

ln -sfn ../meles-bsod-boot.service \
    config/includes.chroot/etc/systemd/system/multi-user.target.wants/meles-bsod-boot.service

# Oturum boyunca RAM/CPU/PSI, OOM ve kernel panic izler; normal kapanmada
# açık oturum işaretini siler, beklenmeyen kapanmada silinmediği için sonraki
# açılışta BSOD tetiklenir.
cat << 'BEKCI_SERVICE_EOF' > config/includes.chroot/etc/systemd/system/meles-bekci.service
[Unit]
Description=Meles sistem bekçisi (RAM/CPU/OOM/panik izleme ve BSOD)
After=meles-bsod-boot.service network.target

[Service]
Type=simple
ExecStart=/usr/local/sbin/meles-bekci
ExecStop=/usr/local/sbin/meles-kapatma-temizle.sh
Restart=on-failure
RestartSec=5
KillMode=process

[Install]
WantedBy=graphical.target
BEKCI_SERVICE_EOF

mkdir -p config/includes.chroot/etc/systemd/system/graphical.target.wants
ln -sfn ../meles-bekci.service \
    config/includes.chroot/etc/systemd/system/graphical.target.wants/meles-bekci.service

# Önceki açılışın kernel panic/OOM günlüklerinin okunabilmesi için kalıcı
# journal ve çekirdek panic davranışı.
cat << 'JOURNAL_HOOK_EOF' > config/hooks/normal/16-meles-journal-panic.hook.chroot
#!/bin/sh
mkdir -p /var/log/journal /etc/sysctl.d
if command -v systemd-tmpfiles >/dev/null 2>&1; then
    systemd-tmpfiles --create --prefix /var/log/journal >/dev/null 2>&1 || true
fi
cat > /etc/sysctl.d/90-meles-panic.conf << 'SYSCTL_EOF'
kernel.panic = 10
kernel.panic_on_oops = 1
SYSCTL_EOF
exit 0
JOURNAL_HOOK_EOF
chmod 0755 config/hooks/normal/16-meles-journal-panic.hook.chroot

# ==============================================================================
# KIOSK KURULUM MODU (BİRLEŞMİŞ KURULUM KÖPRÜSÜ AKTİF)
# ==============================================================================
mkdir -p config/includes.chroot/etc/systemd/system
mkdir -p config/includes.chroot/usr/local/bin

cat << 'SYSEOF' > config/includes.chroot/etc/systemd/system/meles-kiosk.service
[Unit]
Description=Meles OS doğrudan kurulum arayüzü
Wants=plymouth-quit.service
After=systemd-user-sessions.service plymouth-quit.service plymouth-quit-wait.service
Conflicts=getty@tty1.service
ConditionKernelCommandLine=meles_mode=install

[Service]
User=root
Environment=DISPLAY=:0
Environment=HOME=/root
ExecStartPre=-/bin/plymouth quit --retain-splash
ExecStartPre=-/bin/plymouth quit
ExecStart=/usr/local/bin/meles-kiosk-session.sh
Type=simple
StandardInput=tty-force
StandardOutput=journal
StandardError=journal
TTYPath=/dev/tty1
TTYReset=yes
TTYVHangup=yes
TTYVTDisallocate=yes

[Install]
WantedBy=multi-user.target
SYSEOF

cat << 'SESSION_EOF' > config/includes.chroot/usr/local/bin/meles-kiosk-session.sh
#!/bin/bash
ACTION_FILE=/run/meles-install-action
KIOSK_LOG=/var/log/meles-kiosk.log
rm -f "$ACTION_FILE"
mkdir -p /var/log 2>/dev/null || true
: >> "$KIOSK_LOG" 2>/dev/null || true

echo "==== Meles Kiosk Oturumu Basladi: $(date '+%Y-%m-%d %H:%M:%S') ====" >> "$KIOSK_LOG" 2>&1
if command -v plymouth >/dev/null 2>&1; then
    plymouth quit >> "$KIOSK_LOG" 2>&1 || true
fi
chvt 1 >/dev/null 2>&1 || true

if [ -x /usr/local/bin/meles-donanim-denetimi.sh ]; then
    echo ">>> Donanim denetimi calistiriliyor..." >> "$KIOSK_LOG" 2>&1
    /usr/local/bin/meles-donanim-denetimi.sh --apply --live >> "$KIOSK_LOG" 2>&1 || true
fi

XINIT_RC=1
for vt_arg in vt1 vt7; do
    echo ">>> xinit deneniyor: :0 $vt_arg" >> "$KIOSK_LOG" 2>&1
    /usr/bin/xinit /usr/local/bin/meles-kiosk.sh -- :0 "$vt_arg" -nolisten tcp -keeptty >> "$KIOSK_LOG" 2>&1
    XINIT_RC=$?
    echo ">>> xinit cikis kodu ($vt_arg): $XINIT_RC" >> "$KIOSK_LOG" 2>&1
    if [ "$XINIT_RC" -eq 0 ] || [ -f "$ACTION_FILE" ]; then
        break
    fi
done

ACTION=$(cat "$ACTION_FILE" 2>/dev/null || true)
rm -f "$ACTION_FILE"

# X kapandıktan sonra kullanıcıya siyah ekran yerine görünür konsol ver.
_prep_console() {
    local msg="$1"
    chvt 1 >/dev/null 2>&1 || true
    stty sane >/dev/tty1 2>/dev/null || true
    printf '\033[?25h\033[2J\033[H\n  %s\n\n' "$msg" >/dev/tty1 2>/dev/null || true
    sync >/dev/null 2>&1 || true
}

# Hedef kurulum ağacı hâlâ bağlıysa reboot/poweroff takılmasın diye ayır.
_unmount_target_if_any() {
    if [ -d /mnt/meles_target ]; then
        umount -R /mnt/meles_target >/dev/null 2>&1 || umount -l -R /mnt/meles_target >/dev/null 2>&1 || true
    fi
}

# Canlı SquashFS RAM'e kopyalanmadıysa (toram yoksa) reboot öncesi optik
# medyayı çıkarmak I/O hatasıyla systemctl reboot'u siyah ekranda kilitler.
_maybe_safe_eject() {
    if grep -qw 'toram' /proc/cmdline 2>/dev/null; then
        if [ -x /usr/local/bin/meles-medya-cikar ]; then
            /usr/local/bin/meles-medya-cikar --eject >/dev/null 2>&1 || true
        elif [ -f /usr/local/share/meles_kurulum/meles_medya_cikar.py ]; then
            python3 /usr/local/share/meles_kurulum/meles_medya_cikar.py --eject >/dev/null 2>&1 || true
        fi
    fi
}

case "$ACTION" in
   reboot)
       _prep_console "Meles OS yeniden baslatiliyor... (Kurulum medyasini cikarabilirsiniz.)"
       _unmount_target_if_any
       _maybe_safe_eject
       systemctl reboot --ignore-inhibitors >/dev/null 2>&1 || \
           systemctl reboot >/dev/null 2>&1 || \
           reboot >/dev/null 2>&1 || true
       sleep 8
       systemctl reboot --force >/dev/null 2>&1 || reboot -f >/dev/null 2>&1 || true
       ;;
   shutdown)
       _prep_console "Meles OS kapatiliyor..."
       _unmount_target_if_any
       _maybe_safe_eject
       systemctl poweroff --ignore-inhibitors >/dev/null 2>&1 || \
           systemctl poweroff >/dev/null 2>&1 || \
           poweroff >/dev/null 2>&1 || true
       sleep 8
       systemctl poweroff --force >/dev/null 2>&1 || poweroff -f >/dev/null 2>&1 || true
       ;;
   desktop|cancel|"")
       if [ -z "$ACTION" ] && [ "$XINIT_RC" -ne 0 ]; then
           _prep_console "Kurulum arayuzu baslatilamadi (kod: $XINIT_RC). Gunluk: /var/log/meles-kiosk.log — Canli masaustu aciliyor..."
           sleep 3
       else
           _prep_console "Canli masaustu baslatiliyor..."
       fi
       if systemctl list-unit-files --type=service 2>/dev/null | awk '{print $1}' | grep -qx 'gdm3.service'; then
           systemctl start gdm3.service
       elif systemctl list-unit-files --type=service 2>/dev/null | awk '{print $1}' | grep -qx 'lightdm.service'; then
           systemctl start lightdm.service
       else
           systemctl start sddm.service
       fi
       ;;
esac
SESSION_EOF
chmod +x config/includes.chroot/usr/local/bin/meles-kiosk-session.sh

cat << 'SH_EOF' > config/includes.chroot/usr/local/bin/meles-kiosk.sh
#!/bin/bash
KIOSK_LOG=/var/log/meles-kiosk.log
mkdir -p /var/log 2>/dev/null || true
export DISPLAY="${DISPLAY:-:0}"
export HOME="${HOME:-/root}"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/tmp/meles-kiosk-runtime}"
mkdir -p "$XDG_RUNTIME_DIR" 2>/dev/null || true
chmod 0700 "$XDG_RUNTIME_DIR" 2>/dev/null || true
export QT_QPA_PLATFORM=xcb
export QT_XCB_GL_INTEGRATION=none
if [ -d /usr/share/themes/Adwaita-dark ]; then
    export GTK_THEME="Adwaita-dark"
elif [ -d /usr/share/themes/Breeze-Dark ]; then
    export GTK_THEME="Breeze-Dark"
fi
export QT_STYLE_OVERRIDE="Fusion"

echo ">>> meles-kiosk.sh basladi: DISPLAY=$DISPLAY $(date '+%Y-%m-%d %H:%M:%S')" >> "$KIOSK_LOG" 2>&1
xsetroot -solid "#030508" -cursor_name left_ptr >> "$KIOSK_LOG" 2>&1 || true

COMPOSITOR_PID=""
if command -v xfwm4 >/dev/null 2>&1; then
    setsid dbus-run-session xfwm4 --compositor=off >> "$KIOSK_LOG" 2>&1 &
    COMPOSITOR_PID=$!
elif command -v mutter >/dev/null 2>&1; then
    setsid dbus-run-session mutter --sm-disable --x11 >> "$KIOSK_LOG" 2>&1 &
    COMPOSITOR_PID=$!
elif command -v kwin_x11 >/dev/null 2>&1; then
    setsid dbus-run-session kwin_x11 --replace >> "$KIOSK_LOG" 2>&1 &
    COMPOSITOR_PID=$!
fi
sleep 1

UI_RC=1
if [ -x /usr/local/bin/meles-kurulum ]; then
    /usr/local/bin/meles-kurulum --boot >> "$KIOSK_LOG" 2>&1
    UI_RC=$?
elif [ -f /usr/local/share/meles_kurulum/meles_kurulum_ui.py ]; then
    python3 /usr/local/share/meles_kurulum/meles_kurulum_ui.py --boot >> "$KIOSK_LOG" 2>&1
    UI_RC=$?
else
    echo "HATA: Meles OS Kurulum baslaticisi bulunamadi." >> "$KIOSK_LOG" 2>&1
fi
echo ">>> meles-kurulum cikis kodu: $UI_RC" >> "$KIOSK_LOG" 2>&1

if [ -n "$COMPOSITOR_PID" ]; then
    kill -TERM -"$COMPOSITOR_PID" 2>/dev/null || kill -TERM "$COMPOSITOR_PID" 2>/dev/null || true
    sleep 0.3
    kill -KILL -"$COMPOSITOR_PID" 2>/dev/null || kill -KILL "$COMPOSITOR_PID" 2>/dev/null || true
fi

echo "Kurulum arayuzu kapandi (kod: $UI_RC)." >> "$KIOSK_LOG" 2>&1
exit "$UI_RC"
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
mkdir -p config/includes.chroot/usr/share/glib-2.0/schemas
cat << 'GSCHEMAEOF' > config/includes.chroot/usr/share/glib-2.0/schemas/98-meles-animations.gschema.override
[org.gnome.desktop.interface]
enable-animations=false
color-scheme='prefer-dark'
gtk-theme='Adwaita-dark'

[org.gnome.mutter]
edge-tiling=true
attach-modal-dialogs=true
center-new-windows=true

GSCHEMAEOF

cat << 'HOOKEOF' > config/hooks/normal/06-compile-animations.hook.chroot
#!/bin/sh
glib-compile-schemas /usr/share/glib-2.0/schemas/
HOOKEOF
chmod +x config/hooks/normal/06-compile-animations.hook.chroot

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
set -e
# lb binary_hooks binary/ dizini icinden calistirilir; bu nedenle hedefler
# dogrudan boot/grub ve isolinux altindadir, config ise ../config altindadir.
if [ -d boot/grub ] && [ -f ../config/bootloaders/grub-pc/grub.cfg ]; then
    cp ../config/bootloaders/grub-pc/grub.cfg boot/grub/grub.cfg
    cp ../config/bootloaders/grub-pc/loopback.cfg boot/grub/loopback.cfg 2>/dev/null || true
    mkdir -p boot/grub/meles
    for asset in theme.txt splash.png selected.png meles-title.pf2 meles-brand.pf2 meles-menu.pf2; do
        if [ -f "../config/bootloaders/grub-pc/meles/$asset" ]; then
            cp "../config/bootloaders/grub-pc/meles/$asset" "boot/grub/meles/$asset"
        elif [ -f "../config/bootloaders/grub-pc/$asset" ]; then
            cp "../config/bootloaders/grub-pc/$asset" "boot/grub/meles/$asset"
        fi
    done
    if [ -f boot/grub/meles/splash.png ]; then
        cp boot/grub/meles/splash.png boot/grub/splash.png
    fi
fi

if [ -d live ]; then
    touch live/.meles-os-live
fi

if [ -d isolinux ] && [ -f ../config/bootloaders/isolinux/menu.cfg ]; then
    cp ../config/bootloaders/isolinux/menu.cfg isolinux/menu.cfg
    if [ -f ../config/bootloaders/isolinux/splash.png ]; then
        cp ../config/bootloaders/isolinux/splash.png isolinux/splash.png
    fi
fi
HOOKEOF
chmod +x config/hooks/live/99-meles-bootmenu.hook.binary
