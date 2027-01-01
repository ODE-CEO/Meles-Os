#!/bin/bash
# ==============================================================================
# MODÜL 3: TITANIUM DEVRİM SÜRÜMÜ (SAF ADWAITA, ARCMENU, DASH-TO-PANEL)
# ==============================================================================

set -e
echo "========================================================================"
echo ">>> [MODÜL 3] TITANIUM ARAYÜZ VE SİSTEM YAPILANDIRMASI BAŞLIYOR..."
echo "========================================================================"

# ÇALIŞMA ALANI DİNAMİK TESPİTİ (SUDO KORUMASI)
if [ -n "$ASIL_DIZIN" ]; then
    WORKSPACE_DIR="$ASIL_DIZIN"
elif [ -d "$HOME/meles_os_workspace" ]; then
    WORKSPACE_DIR="$HOME/meles_os_workspace"
elif [ -d "/home/yagiz/meles_os_workspace" ]; then
    WORKSPACE_DIR="/home/yagiz/meles_os_workspace"
else
    WORKSPACE_DIR="$(pwd)"
fi
export WORKSPACE_DIR

mkdir -p config/hooks/normal
mkdir -p config/includes.chroot/usr/local/bin
mkdir -p config/includes.chroot/usr/local/share/meles_gorunum
mkdir -p config/includes.chroot/etc/skel/Masaüstü
mkdir -p config/includes.chroot/etc/skel/Desktop
mkdir -p config/includes.chroot/etc/skel/.config/autostart
mkdir -p config/includes.chroot/etc/skel/.config/gtk-3.0
mkdir -p config/includes.chroot/etc/skel/.config/gtk-4.0
mkdir -p config/includes.chroot/etc/gtk-3.0
mkdir -p config/includes.chroot/etc/gtk-4.0
mkdir -p config/includes.chroot/etc/xdg/autostart
mkdir -p config/includes.chroot/usr/share/icons
mkdir -p config/includes.chroot/usr/share/glib-2.0/schemas
mkdir -p config/includes.chroot/etc/dconf/profile
mkdir -p config/includes.chroot/etc/dconf/db/local.d
mkdir -p config/includes.chroot/usr/share/backgrounds/meles
mkdir -p config/includes.chroot/usr/share/grub/themes/meles
mkdir -p config/includes.chroot/usr/share/gnome-background-properties
mkdir -p config/includes.chroot/usr/share/gnome-shell/extensions/meles-notifications@melesos
mkdir -p config/includes.chroot/usr/share/gnome-shell/theme

cat << 'GRUB_THEME_EOF' > config/includes.chroot/usr/share/grub/themes/meles/theme.txt
# Meles OS kurulu sistem GRUB temasi: sade, yuksek kontrastli, derleme kodu yok.
desktop-image: "background.png"
title-text: ""
title-color: "#f8fafc"

+ label {
    text = "Baslamak icin bir secenek secin"
    color = "#93c5fd"
    align = "center"
    left = 25%
    top = 36%
    width = 50%
    height = 32
}

+ boot_menu {
    left = 23%
    top = 41%
    width = 54%
    height = 50%
    item_color = "#dbe6f5"
    selected_item_color = "#ffffff"
    selected_item_pixmap_style = "selected_*.png"
    item_height = 46
    item_padding = 10
    item_spacing = 6
    scrollbar = false
}
GRUB_THEME_EOF

GRUB_THEME_DIR="config/includes.chroot/usr/share/grub/themes/meles"
convert -size 1040x50 xc:'#163a5c' -sparse-color Barycentric '0,0 #163a5c 0,49 #0b2238' \
    -stroke '#38bdf8' -strokewidth 2 -fill none \
    -draw 'roundrectangle 1,1 1038,48 12,12' \
    -type TrueColorMatte -depth 8 \
    PNG32:"$GRUB_THEME_DIR/selected.png"
# GRUB meşgul öğe vurgusu 9 dilimli pixmap stili ister
# (selected_item_pixmap_style = "selected_*.png"); tek parça PNG çalışmaz.
convert "$GRUB_THEME_DIR/selected.png" -crop 12x12+0+0 +repage PNG32:"$GRUB_THEME_DIR/selected_nw.png"
convert "$GRUB_THEME_DIR/selected.png" -crop 12x12+1028+0 +repage PNG32:"$GRUB_THEME_DIR/selected_ne.png"
convert "$GRUB_THEME_DIR/selected.png" -crop 12x12+0+38 +repage PNG32:"$GRUB_THEME_DIR/selected_sw.png"
convert "$GRUB_THEME_DIR/selected.png" -crop 12x12+1028+38 +repage PNG32:"$GRUB_THEME_DIR/selected_se.png"
convert "$GRUB_THEME_DIR/selected.png" -crop 32x12+12+0 +repage PNG32:"$GRUB_THEME_DIR/selected_n.png"
convert "$GRUB_THEME_DIR/selected.png" -crop 32x12+12+38 +repage PNG32:"$GRUB_THEME_DIR/selected_s.png"
convert "$GRUB_THEME_DIR/selected.png" -crop 12x26+0+12 +repage PNG32:"$GRUB_THEME_DIR/selected_w.png"
convert "$GRUB_THEME_DIR/selected.png" -crop 12x26+1028+12 +repage PNG32:"$GRUB_THEME_DIR/selected_e.png"
convert "$GRUB_THEME_DIR/selected.png" -crop 32x26+12+12 +repage PNG32:"$GRUB_THEME_DIR/selected_c.png"
unset GRUB_THEME_DIR

# ==============================================================================
# SAĞ ALTTAN ANİMASYONLU BİLDİRİM MOTORU (GNOME EXTENSION - GNOME GÖRÜNÜMÜ)
# ==============================================================================
cat << 'NOTIF_META' > config/includes.chroot/usr/share/gnome-shell/extensions/meles-notifications@melesos/metadata.json
{
  "name": "Meles Notification Position",
  "description": "Bildirimleri animasyonlu olarak sağ alta yerleştirir",
  "uuid": "meles-notifications@melesos",
  "shell-version": ["43", "43.9", "44"]
}
NOTIF_META

cat << 'NOTIF_JS' > config/includes.chroot/usr/share/gnome-shell/extensions/meles-notifications@melesos/extension.js
const Clutter = imports.gi.Clutter;
const Main = imports.ui.main;

class Extension {
    enable() {
        if (Main.messageTray && Main.messageTray._bannerBin) {
            Main.messageTray._bannerBin.y_align = Clutter.ActorAlign.END;
            Main.messageTray._bannerBin.x_align = Clutter.ActorAlign.END;
            Main.messageTray.bannerAlignment = Clutter.ActorAlign.END;
            Main.messageTray._bannerBin.margin_bottom = 44;
            Main.messageTray._bannerBin.margin_right = 16;
        }
    }
    disable() {
        if (Main.messageTray && Main.messageTray._bannerBin) {
            Main.messageTray._bannerBin.y_align = Clutter.ActorAlign.START;
            Main.messageTray._bannerBin.x_align = Clutter.ActorAlign.CENTER;
            Main.messageTray.bannerAlignment = Clutter.ActorAlign.CENTER;
            Main.messageTray._bannerBin.margin_bottom = 0;
            Main.messageTray._bannerBin.margin_right = 0;
        }
    }
}

function init() {
    return new Extension();
}
NOTIF_JS

# ==============================================================================
# SAĞ ÜST LİQUID GLASS SAAT VE CPU/RAM GÖSTERGESİ
# ==============================================================================
mkdir -p config/includes.chroot/usr/share/gnome-shell/extensions/meles-resource-glass@melesos
cat << 'RESOURCE_META' > config/includes.chroot/usr/share/gnome-shell/extensions/meles-resource-glass@melesos/metadata.json
{
  "name": "Meles Resource Glass",
  "description": "Sağ üstte Liquid Glass saat ve CPU/RAM göstergesi",
  "uuid": "meles-resource-glass@melesos",
  "shell-version": ["43", "44"]
}
RESOURCE_META

cat << 'RESOURCE_JS' > config/includes.chroot/usr/share/gnome-shell/extensions/meles-resource-glass@melesos/extension.js
const GLib = imports.gi.GLib;
const St = imports.gi.St;
const Main = imports.ui.main;
const ByteArray = imports.byteArray;

class MelesResourceGlass {
    enable() {
        this._lastCpu = null;
        this._refreshCount = 0;
        this._topMemoryProcess = "ölçülüyor";
        this._topCpuProcess = "ölçülüyor";
        this._root = new St.BoxLayout({
            vertical: true,
            style: "spacing: 3px; padding: 8px 12px; margin: 6px; " +
                "border-radius: 14px; border: 1px solid rgba(255,255,255,0.24); " +
                "background-color: rgba(18,22,29,0.76);",
            y_align: St.Align.MIDDLE
        });
        this._root.add_style_class_name("meles-resource-glass");
        this._clock = new St.Label({
            text: "--:--",
            y_align: St.Align.MIDDLE,
            style: "color: #ffffff; font-size: 22px; font-weight: 700;"
        });
        this._date = new St.Label({
            text: "--",
            y_align: St.Align.MIDDLE,
            style: "color: rgba(235,242,250,0.78); font-size: 11px;"
        });
        this._resources = new St.Label({
            text: "CPU --%  ·  RAM --",
            y_align: St.Align.MIDDLE,
            style: "color: #ffffff; font-size: 11px; font-weight: 600;"
        });
        this._root.add_child(this._clock);
        this._root.add_child(this._date);
        this._root.add_child(this._resources);
        Main.layoutManager.addTopChrome(this._root, { trackFullscreen: true });
        this._focusChangedId = global.display.connect(
            "notify::focus-window",
            () => this._updateVisibility()
        );
        this._monitorChangedId = Main.layoutManager.connect(
            "monitors-changed",
            () => this._position()
        );
        this._refresh();
        this._timer = GLib.timeout_add_seconds(
            GLib.PRIORITY_LOW,
            5,
            () => {
                this._refresh();
                return GLib.SOURCE_CONTINUE;
            }
        );
    }

    _position() {
        let monitor = Main.layoutManager.primaryMonitor;
        if (!monitor || !this._root) {
            return;
        }
        let [, width] = this._root.get_preferred_width(-1);
        this._root.set_position(
            Math.max(monitor.x + 8, monitor.x + monitor.width - width - 16),
            monitor.y + 10
        );
    }

    _updateVisibility() {
        if (this._root) {
            this._root.visible = !global.display.focus_window && !Main.overview.visible;
        }
    }

    _updateTopProcesses() {
        let [success, output, error, status] =
            GLib.spawn_command_line_sync("ps -eo comm=,rss=,%cpu= --sort=-rss");
        if (!success || status !== 0) {
            let detail = ByteArray.toString(error).trim();
            logError(new Error(detail || `ps exited with status ${status}`),
                "Unable to identify the largest resource consumers");
            this._topMemoryProcess = "ölçüm kullanılamıyor";
            this._topCpuProcess = "ölçüm kullanılamıyor";
            return;
        }

        for (let line of ByteArray.toString(output).split("\n")) {
            let match = line.trim().match(/^(.*?)\s+(\d+)\s+([\d.]+)$/);
            if (match) {
                this._topMemoryProcess =
                    `${match[1]} ${(Number(match[2]) / 1024).toFixed(0)} MB`;
                break;
            }
        }

        let [cpuSuccess, cpuOutput, cpuError, cpuStatus] =
            GLib.spawn_command_line_sync("ps -eo comm=,%cpu= --sort=-%cpu");
        if (!cpuSuccess || cpuStatus !== 0) {
            let detail = ByteArray.toString(cpuError).trim();
            logError(new Error(detail || `ps exited with status ${cpuStatus}`),
                "Unable to identify the highest CPU consumer");
            this._topCpuProcess = "ölçüm kullanılamıyor";
            return;
        }

        for (let line of ByteArray.toString(cpuOutput).split("\n")) {
            let match = line.trim().match(/^(.*?)\s+([\d.]+)$/);
            if (match) {
                this._topCpuProcess = `${match[1]} ${match[2]}%`;
                return;
            }
        }
        this._topCpuProcess = "süreç bulunamadı";
    }

    _read(path) {
        try {
            let [ok, bytes] = GLib.file_get_contents(path);
            return ok ? ByteArray.toString(bytes) : "";
        } catch (error) {
            if (!this._readErrorLogged) {
                logError(error, "Unable to read system resource information");
                this._readErrorLogged = true;
            }
            return "";
        }
    }

    _refresh() {
        this._refreshCount++;
        let now = GLib.DateTime.new_now_local();
        this._clock.text = now.format("%H:%M");
        this._date.text = now.format("%A, %d %B %Y");

        let stat = this._read("/proc/stat").split("\n")[0].trim().split(/\s+/);
        let cpu = "--";
        if (stat.length >= 5 && stat[0] === "cpu") {
            let values = stat.slice(1).map(Number);
            let idle = values[3] + (values[4] || 0);
            let total = values.slice(0, 8).reduce((sum, value) => sum + value, 0);
            if (this._lastCpu) {
                let totalDelta = total - this._lastCpu.total;
                let idleDelta = idle - this._lastCpu.idle;
                if (totalDelta > 0) {
                    cpu = Math.round(100 * (1 - idleDelta / totalDelta));
                }
            }
            this._lastCpu = { total, idle };
        }

        let memory = this._read("/proc/meminfo");
        let totalMatch = memory.match(/^MemTotal:\s+(\d+)/m);
        let availableMatch = memory.match(/^MemAvailable:\s+(\d+)/m);
        let ram = "--";
        if (totalMatch && availableMatch) {
            let total = Number(totalMatch[1]);
            let used = total - Number(availableMatch[1]);
            ram = `${(used / 1024).toFixed(0)} / ${(total / 1024).toFixed(0)} MB`;
        }
        if (this._refreshCount % 12 === 1) {
            this._updateTopProcesses();
        }
        this._resources.text = `CPU ${cpu}%  ·  RAM ${ram}`;
        this._root.set_tooltip_text(
            `En çok RAM: ${this._topMemoryProcess}\nEn çok CPU: ${this._topCpuProcess}`
        );
        this._position();
        this._updateVisibility();
    }

    disable() {
        if (this._timer) {
            GLib.Source.remove(this._timer);
            this._timer = null;
        }
        if (this._monitorChangedId) {
            Main.layoutManager.disconnect(this._monitorChangedId);
            this._monitorChangedId = null;
        }
        if (this._focusChangedId) {
            global.display.disconnect(this._focusChangedId);
            this._focusChangedId = null;
        }
        if (this._root) {
            Main.layoutManager.removeChrome(this._root);
            this._root = null;
        }
    }
}

function init() {
    return new MelesResourceGlass();
}
RESOURCE_JS

# The resource overlay is intentionally excluded from the generated system.
rm -rf config/includes.chroot/usr/share/gnome-shell/extensions/meles-resource-glass@melesos

# Do not launch the legacy XFCE panel alongside the selected desktop; it
# performs package installation during login and duplicates desktop services.
cat << 'UI_DISABLED_EOF' > config/includes.chroot/etc/xdg/autostart/meles-ui.desktop
[Desktop Entry]
Type=Application
Name=Meles UI Engine
Comment=Legacy XFCE panel launcher (disabled for GNOME sessions)
Hidden=true
NoDisplay=true
X-GNOME-Autostart-enabled=false
UI_DISABLED_EOF
cp config/includes.chroot/etc/xdg/autostart/meles-ui.desktop \
    config/includes.chroot/etc/skel/.config/autostart/meles-ui.desktop

# ==============================================================================
# TITANIUM ARAYÜZ MOTORLARI (PAKET KURULUM KANCASI - ÖNCELİK 08)
# ==============================================================================
cat << 'HOOKEOF' > config/hooks/normal/08-install-ui-deps.hook.chroot
#!/bin/sh
echo "[HOOK] Meles GNOME, XFCE ve KDE Plasma arayuzleri ve tema motorlari hazirlaniyor..."
# Tum arayuz bagimliliklari canli paket listesinde kuruludur; bu kanca yalnizca
# tema/renk semasi dosyalarini hazirlar ve ek paket indirmez.

# --- GNOME: Mutter Metacity Siyah Tema Uyumluluk Köprüsü ---
mkdir -p /usr/share/themes/Adwaita-dark
if [ -d /usr/share/themes/Adwaita/metacity-1 ]; then
    ln -sf /usr/share/themes/Adwaita/metacity-1 /usr/share/themes/Adwaita-dark/metacity-1
fi

# --- KDE Plasma: Meles Dark renk semasi (BreezeDark tabanli, Meles mavisi vurgulu) ---
mkdir -p /usr/share/color-schemes
if [ -f /usr/share/color-schemes/BreezeDark.colors ]; then
    sed -e 's/^Name=.*/Name=Meles Dark/' \
        -e 's/^ColorScheme=.*/ColorScheme=MelesDark/' \
        -e 's/61,174,233/56,189,248/g' \
        -e 's/29,153,243/14,116,144/g' \
        /usr/share/color-schemes/BreezeDark.colors \
        > /usr/share/color-schemes/MelesDark.colors
fi

# --- KDE Plasma: Meles SDDM temasi ---
if [ -d /usr/share/sddm/themes/breeze ] && [ ! -d /usr/share/sddm/themes/meles ]; then
    cp -a /usr/share/sddm/themes/breeze /usr/share/sddm/themes/meles
fi
if [ -d /usr/share/sddm/themes/meles ]; then
    cat > /usr/share/sddm/themes/meles/theme.conf << 'SDDMTHEME_EOF'
[General]
showlogo=shown
logo=/usr/share/icons/meleslogo.png
type=image
color=#050505
fontSize=10
background=/usr/share/backgrounds/meles/arkaplan5.png
needsFullUserModel=false
SDDMTHEME_EOF
    sed -i 's/^Name=.*/Name=Meles OS/' /usr/share/sddm/themes/meles/metadata.desktop 2>/dev/null || true
    ln -sf /usr/share/sddm/themes/meles /usr/share/sddm/themes/Meles 2>/dev/null || true
fi

# --- Meles M logosu baslat menusu ve uygulama simgeleri ---
LOGO_SVG="/usr/share/icons/meleslogo.svg"
LOGO_PNG="/usr/share/icons/meleslogo.png"
if [ -f "$LOGO_SVG" ] || [ -f "$LOGO_PNG" ]; then
    mkdir -p /usr/share/icons/hicolor/scalable/places /usr/share/icons/hicolor/128x128/places
    [ -f "$LOGO_SVG" ] && cp "$LOGO_SVG" /usr/share/icons/hicolor/scalable/places/meles-start-here.svg
    [ -f "$LOGO_PNG" ] && cp "$LOGO_PNG" /usr/share/icons/hicolor/128x128/places/meles-start-here.png
    for theme_dir in /usr/share/icons/Papirus-Dark /usr/share/icons/Papirus /usr/share/icons/breeze-dark /usr/share/icons/breeze /usr/share/icons/hicolor; do
        [ -d "$theme_dir" ] || continue
        find "$theme_dir" \( -name 'start-here-kde*' -o -name 'start-here-symbolic*' -o -name 'start-here.svg' -o -name 'start-here.png' \) 2>/dev/null | while read -r target_icon; do
            case "$target_icon" in
                *.svg) [ -f "$LOGO_SVG" ] && cp -f "$LOGO_SVG" "$target_icon" 2>/dev/null || true ;;
                *.png) [ -f "$LOGO_PNG" ] && cp -f "$LOGO_PNG" "$target_icon" 2>/dev/null || true ;;
            esac
        done
        gtk-update-icon-cache -f -t "$theme_dir" 2>/dev/null || true
    done
fi

# --- XFCE: LightDM koyu Meles temasi ---
mkdir -p /etc/lightdm/lightdm.conf.d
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
chmod +x config/hooks/normal/08-install-ui-deps.hook.chroot

# ==============================================================================
# RAM OPTİMİZASYONU
# ==============================================================================
cat << 'HOOKEOF' > config/hooks/normal/09-ram-optimization.hook.chroot
#!/bin/sh
echo "[HOOK] RAM optimizasyonlari devrede (Tracker, Evolution, Software ve Baloo devre disi)..."
# Agir arka plan indeksleyicileri ve magaza servislerini kullanici/system genelinde kapat.
systemctl --global mask \
    tracker-extract-3.service tracker-miner-fs-3.service tracker-writeback-3.service \
    tracker-miner-rss-3.service evolution-source-registry.service \
    evolution-calendar-factory.service evolution-addressbook-factory.service \
    evolution-alarm-notify.service gnome-software-service.service \
    gnome-software-service 2>/dev/null || true
systemctl mask packagekit.service >/dev/null 2>&1 || true

mkdir -p /etc/xdg/autostart
cat > /etc/xdg/autostart/gnome-software-service.desktop << 'GSAUTO_EOF'
[Desktop Entry]
Type=Application
Hidden=true
NoDisplay=true
X-GNOME-Autostart-enabled=false
GSAUTO_EOF

# KDE Baloo dosya indekslemeyi kapat (2 GB RAM icin onemli).
cat > /etc/xdg/baloofilerc << 'BALOO_EOF'
[Basic Settings]
Indexing-Enabled=false
Only Basic Indexing=true

[General]
exclude filters=*
BALOO_EOF

cat > /etc/default/zramswap << 'ZRAM_EOF'
ALGO=lz4
PERCENT=10
PRIORITY=100
ZRAM_EOF
cat > /etc/default/earlyoom << 'EARLYOOM_EOF'
EARLYOOM_ARGS="-r 3600 -m 8 -s 5"
EARLYOOM_EOF
# 2 GB RAM'li makinelerde zram swap'i agresif kullan
cat > /etc/sysctl.d/99-meles-ram.conf << 'SYSCTL_EOF'
vm.swappiness=180
vm.vfs_cache_pressure=50
vm.watermark_boost_factor=15000
vm.watermark_scale_factor=125
SYSCTL_EOF
systemctl enable zramswap.service earlyoom.service >/dev/null 2>&1 || true
HOOKEOF
chmod +x config/hooks/normal/09-ram-optimization.hook.chroot

# ==============================================================================
# GNOME ŞEMA MÜHÜRLERİ (ARCMENU, DASH-TO-DOCK, SİSTEM KÖKÜ) - GNOME GÖRÜNÜMÜ
# ==============================================================================
# MÜHÜR 1: ARCMENU (MELES 'M' LOGOSU, WINDOWS DÜZENİ, ORTADAN AÇILAN MENÜ)
cat << 'GSCHEMAEOF' > config/includes.chroot/usr/share/glib-2.0/schemas/97-meles-arcmenu.gschema.override
[org.gnome.shell.extensions.arcmenu]
menu-layout='Windows'
menu-button-icon='Custom_Icon'
menu-button-appearance='Icon'
custom-menu-button-icon='/usr/share/icons/meleslogo.png'
custom-menu-button-icon-size=24.0
position-in-panel='Left'
force-menu-location='Off'
menu-position-alignment=0
menu-hotkey='Super_L'
multi-monitor=true
distro-icon=0
show-activities-button=false
GSCHEMAEOF

# ==============================================================================
# MÜHÜR 2: DASH-TO-DOCK DÜZENİ (ALT ORTA, YÜZEN YUVARLAK DOCK)
# ==============================================================================
cat << 'GSCHEMAEOF' > config/includes.chroot/usr/share/glib-2.0/schemas/98-meles-dash-to-dock.gschema.override
[org.gnome.shell.extensions.dash-to-dock]
dock-position='BOTTOM'
extend-height=false
height-fraction=0.9
dash-max-icon-size=48
icon-size-fixed=false
transparency-mode='FIXED'
background-opacity=0.78
custom-background-color=true
background-color='#0d1117'
apply-custom-theme=true
custom-theme-shrink=true
force-straight-corner=false
autohide=false
intellihide=false
dock-fixed=true
show-favorites=true
show-running=true
show-mounts=false
show-trash=false
show-show-apps-button=true
show-apps-at-top=true
disable-overview-on-startup=true
multi-monitor=true
isolate-monitors=false
isolate-workspaces=false
running-indicator-style='DOTS'
click-action='minimize-or-previews'
scroll-action='switch-workspace'
GSCHEMAEOF
rm -f config/includes.chroot/usr/share/glib-2.0/schemas/98-meles-dash-to-panel.gschema.override

# ==============================================================================
# MÜHÜR 3: SİSTEM KÖKÜ (SAF KOYU TEMA, JETBRAINS MONO & MUTTER SİYAH BAŞLIK)
# ==============================================================================
cat << 'GSCHEMAEOF' > config/includes.chroot/usr/share/glib-2.0/schemas/99-meles-os.gschema.override
[org.gnome.shell]
disable-user-extensions=false
enabled-extensions=['dash-to-dock@micxgx.gmail.com', 'arcmenu@arcmenu.com', 'appindicatorsupport@rgcjonas.gmail.com', 'caffeine@patapon.info', 'meles-notifications@melesos', 'ding@rastersoft.com']
favorite-apps=['org.gnome.Terminal.desktop', 'org.gnome.Nautilus.desktop', 'Meles_Merkez.desktop']

[org.gnome.desktop.background]
picture-uri='file:///usr/share/backgrounds/meles/arkaplan5.png'
picture-uri-dark='file:///usr/share/backgrounds/meles/arkaplan5.png'
primary-color='#000000'
color-shading-type='solid'

[org.gnome.desktop.interface]
gtk-theme='Adwaita-dark'
color-scheme='prefer-dark'
icon-theme='Papirus-Dark'
cursor-theme='Adwaita'
enable-animations=false
clock-format='24h'
clock-show-seconds=false
clock-show-date=true
clock-show-weekday=true
font-name='Inter 11'
document-font-name='Inter 11'
monospace-font-name='JetBrains Mono 11'

[org.gnome.mutter]
edge-tiling=true
attach-modal-dialogs=true
center-new-windows=true
dynamic-workspaces=true
overlay-key=''

[org.gnome.desktop.wm.preferences]
theme='Adwaita'
button-layout='appmenu:minimize,maximize,close'
titlebar-font='Inter Bold 11'

[org.gnome.shell.extensions.ding]
show-home=true
show-trash=true
show-volumes=false
show-network-volumes=false
icon-size='standard'

[org.gnome.Terminal.ProfilesList]
default='b1dcc9dd-5262-4d8d-a863-c897e6d979b9'
list=['b1dcc9dd-5262-4d8d-a863-c897e6d979b9']

[org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:b1dcc9dd-5262-4d8d-a863-c897e6d979b9/]
visible-name='Meles Titanium'
use-theme-colors=false
background-color='#000000'
foreground-color='#38bdf8'
use-system-font=false
font='JetBrains Mono 11'
cell-width-scale=1.0
cell-height-scale=1.0

[org.gnome.settings-daemon.plugins.power]
sleep-inactive-ac-type='nothing'
sleep-inactive-battery-type='suspend'
GSCHEMAEOF

# ==============================================================================
# KLASİK GTK AYARLARI - GNOME GÖRÜNÜMÜ (KDE ve XFCE kendi ayarlarını kullanır)
# ==============================================================================
# ==============================================================================
# KDE PLASMA GÖRÜNÜMÜ (MELES TEMASI, SDDM, İLK AÇILIŞ) - KDE GÖRÜNÜMÜ
# ==============================================================================
mkdir -p config/includes.chroot/etc/skel/.config/gtk-3.0
    mkdir -p config/includes.chroot/etc/skel/.config/gtk-4.0

    cat << 'KDEGLOBALS_EOF' > config/includes.chroot/etc/skel/.config/kdeglobals
[General]
ColorScheme=MelesDark
Name=Meles
font=Inter,11,-1,5,50,0,0,0,0,0
fixed=JetBrains Mono,10,-1,5,50,0,0,0,0,0
menuFont=Inter,11,-1,5,50,0,0,0,0,0
toolBarFont=Inter,10,-1,5,50,0,0,0,0,0
smallestReadableFont=Inter,9,-1,5,50,0,0,0,0,0

[Icons]
Theme=Papirus-Dark

[KDE]
widgetStyle=Breeze
contrastEffect=1

[WM]
activeBackground=5,5,5
activeForeground=248,250,252
inactiveBackground=5,5,5
inactiveForeground=148,163,184
activeBlend=56,189,248
inactiveBlend=30,41,59
frame=5,5,5
inactiveFrame=5,5,5
KDEGLOBALS_EOF
    cp config/includes.chroot/etc/skel/.config/kdeglobals \
        config/includes.chroot/etc/xdg/kdeglobals 2>/dev/null || true

    cat << 'PLASMARC_EOF' > config/includes.chroot/etc/skel/.config/plasmarc
[Theme]
name=breeze-dark
PLASMARC_EOF

    cat << 'GTKKDE_EOF' > config/includes.chroot/etc/skel/.config/gtk-3.0/settings.ini
[Settings]
gtk-theme-name=Breeze-Dark
gtk-application-prefer-dark-theme=1
gtk-icon-theme-name=Papirus-Dark
gtk-font-name=Inter 11
GTKKDE_EOF
    cp config/includes.chroot/etc/skel/.config/gtk-3.0/settings.ini \
       config/includes.chroot/etc/skel/.config/gtk-4.0/settings.ini

    mkdir -p config/includes.chroot/usr/local/bin
    cat << 'KDEILK_EOF' > config/includes.chroot/usr/local/bin/meles-kde-ilk-ayar.sh
#!/bin/bash
# İlk KDE oturumunda Meles renk şemasını, Plasma temasını ve duvar kağıdını uygular.
# Meles Aqua kendi ayrı KDE Plasma oturum düzenine sahiptir; burada çalışmaz.
[ "${MELES_MACOS_SESSION:-0}" = "1" ] && exit 0
FLAG="$HOME/.config/meles-kde-ilk-ayar.done"
[ -e "$FLAG" ] && exit 0
mkdir -p "$HOME/.config"

if command -v plasma-apply-colorscheme >/dev/null 2>&1; then
    plasma-apply-colorscheme MelesDark >/dev/null 2>&1 || true
fi
if command -v plasma-apply-desktoptheme >/dev/null 2>&1; then
    plasma-apply-desktoptheme breeze-dark >/dev/null 2>&1 || true
fi
if command -v plasma-apply-wallpaperimage >/dev/null 2>&1 && [ -f /usr/share/backgrounds/meles/arkaplan5.png ]; then
    for _deneme in 1 2 3 4 5; do
        plasma-apply-wallpaperimage /usr/share/backgrounds/meles/arkaplan5.png >/dev/null 2>&1 && break
        sleep 1
    done
fi
if command -v kwriteconfig5 >/dev/null 2>&1; then
    kwriteconfig5 --file kdeglobals --group Icons --key Theme Papirus-Dark >/dev/null 2>&1 || true
    kwriteconfig5 --file kdeglobals --group General --key ColorScheme MelesDark >/dev/null 2>&1 || true
    kwriteconfig5 --file plasmarc --group Theme --key name breeze-dark >/dev/null 2>&1 || true
fi

# Başlat menüsü (Kickoff / Kicker) logosunu Meles M logosu yap
MELES_START_ICON="/usr/share/icons/meleslogo.svg"
[ -f "$MELES_START_ICON" ] || MELES_START_ICON="/usr/share/icons/meleslogo.png"
if [ -f "$MELES_START_ICON" ]; then
    PLASMA_JS=$(cat <<'PLASMAJS_EOF'
(function(){
  var startIcon = "__MELES_ICON__";
  var p = panelById(panelIds[0]);
  if (!p) { return; }
  var g = screenGeometry(p.screen);
  p.location = "bottom";
  p.alignment = "center";
  p.height = 40;
  p.hiding = "none";
  p.minimumLength = g.width;
  p.maximumLength = g.width;

  function writeGeneral(w, key, val) { w.currentConfigGroup = ["General"]; w.writeConfig(key, val); }
  function writeAppearance(w, key, val) { w.currentConfigGroup = ["Appearance"]; w.writeConfig(key, val); }

  var w = p.widgets();
  var hasSpacer = false, hasKickoff = false, hasTask = false, kickoff = null, task = null, clock = null;
  for (var i = 0; i < w.length; i++) {
    var t = w[i].type;
    if (t === "org.kde.plasma.panelspacer") { hasSpacer = true; }
    else if (t === "org.kde.plasma.kickoff" || t === "org.kde.plasma.kicker" || t === "org.kde.plasma.kickerdash") { hasKickoff = true; kickoff = w[i]; }
    else if (t === "org.kde.plasma.icontasks" || t === "org.kde.plasma.taskmanager") { hasTask = true; task = w[i]; }
    else if (t === "org.kde.plasma.digitalclock") { clock = w[i]; }
  }

  if (!hasSpacer || !hasKickoff || !hasTask) {
    for (var j = w.length - 1; j >= 0; j--) { w[j].remove(); }
    var k = p.addWidget("org.kde.plasma.kickoff");
    writeGeneral(k, "icon", startIcon);
    var s1 = p.addWidget("org.kde.plasma.panelspacer");
    writeGeneral(s1, "expanding", true);
    var it = p.addWidget("org.kde.plasma.icontasks");
    writeGeneral(it, "fill", "false");
    var s2 = p.addWidget("org.kde.plasma.panelspacer");
    writeGeneral(s2, "expanding", true);
    var tray = p.addWidget("org.kde.plasma.systemtray");
    var clk = p.addWidget("org.kde.plasma.digitalclock");
    writeAppearance(clk, "use24hFormat", 2);
    writeAppearance(clk, "showSeconds", true);
    writeAppearance(clk, "showDate", true);
  } else {
    writeGeneral(kickoff, "icon", startIcon);
    writeGeneral(task, "fill", "false");
    if (clock) {
      writeAppearance(clock, "use24hFormat", 2);
      writeAppearance(clock, "showSeconds", true);
      writeAppearance(clock, "showDate", true);
    }
  }
})()
PLASMAJS_EOF
)
    PLASMA_JS="${PLASMA_JS/__MELES_ICON__/$MELES_START_ICON}"
    for _deneme in 1 2 3 4 5 6 7 8; do
        if command -v qdbus >/dev/null 2>&1 && qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$PLASMA_JS" >/dev/null 2>&1; then
            break
        elif command -v qdbus-qt5 >/dev/null 2>&1 && qdbus-qt5 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$PLASMA_JS" >/dev/null 2>&1; then
            break
        elif command -v gdbus >/dev/null 2>&1 && gdbus call --session --dest org.kde.plasmashell --object-path /PlasmaShell --method org.kde.PlasmaShell.evaluateScript "$PLASMA_JS" >/dev/null 2>&1; then
            break
        fi
        sleep 1
    done
fi
touch "$FLAG"
exit 0
KDEILK_EOF
    chmod 0755 config/includes.chroot/usr/local/bin/meles-kde-ilk-ayar.sh

    cat << 'KDEAUTO_EOF' > config/includes.chroot/etc/xdg/autostart/meles-kde-ilk-ayar.desktop
[Desktop Entry]
Type=Application
Name=Meles KDE Görünüm Ayarı
Comment=İlk açılışta Meles duvar kağıdı ve renk şemasını uygular
Exec=/usr/local/bin/meles-kde-ilk-ayar.sh
Hidden=false
NoDisplay=true
OnlyShowIn=KDE;
X-GNOME-Autostart-enabled=true
KDEAUTO_EOF
    mkdir -p config/includes.chroot/etc/skel/.config/gtk-3.0
    mkdir -p config/includes.chroot/etc/skel/.config/gtk-4.0
    mkdir -p config/includes.chroot/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml
    mkdir -p config/includes.chroot/etc/skel/.config/xfce4/panel
    mkdir -p config/includes.chroot/etc/skel/.config/xfce4/terminal

    cat << 'GTKEOF' > config/includes.chroot/etc/skel/.config/gtk-3.0/settings.ini
[Settings]
gtk-theme-name=Arc-Dark
gtk-application-prefer-dark-theme=1
gtk-icon-theme-name=Papirus-Dark
gtk-cursor-theme-name=Adwaita
gtk-font-name=Inter 10
GTKEOF
    cp config/includes.chroot/etc/skel/.config/gtk-3.0/settings.ini \
       config/includes.chroot/etc/skel/.config/gtk-4.0/settings.ini

    # Modern Koyu XFCE Panel & Whisker CSS
    cat << 'XFCECSSEOF' > config/includes.chroot/etc/skel/.config/gtk-3.0/gtk.css
/* Meles XFCE: tek tam genislikli alt panel, ortalanmis gorev listesi ikonlari */
#XfcePanelWindow,
window.xfce4-panel,
.xfce4-panel {
    background-color: rgba(11, 16, 27, 0.94);
    background-image: none;
    color: #e2e8f0;
    border-top: 1px solid #1e293b;
}

.xfce4-panel button,
.xfce4-panel label,
.xfce4-panel clock {
    background: transparent;
    background-image: none;
    border: none;
    border-radius: 8px;
    box-shadow: none;
    text-shadow: none;
    color: #e2e8f0;
    font-weight: 600;
}

.xfce4-panel button:hover {
    background-color: rgba(56, 189, 248, 0.16);
    color: #ffffff;
}

/* Tasklist: ikonun buton icinde tam ortalanmasi icin padding/margin sifirlanir.
   Xfce tasklist kendi image{min-height:16px} kuralini eklediginden ikon
   dolgu ve minimum boyutlari burada 2px'e sabitlenir. */
.xfce4-panel .tasklist,
.xfce4-panel #tasklist-3 {
    padding: 0;
    margin: 0;
}

.xfce4-panel .tasklist button,
.xfce4-panel .tasklist .toggle,
.xfce4-panel #tasklist-3 button,
.xfce4-panel #tasklist-3 .toggle {
    margin: 4px 3px;
    padding: 0;
    min-width: 36px;
    min-height: 36px;
    border-radius: 9px;
    background-image: none;
}

.xfce4-panel .tasklist button box,
.xfce4-panel .tasklist .toggle box,
.xfce4-panel #tasklist-3 button box,
.xfce4-panel #tasklist-3 .toggle box {
    padding: 0;
    margin: 0;
}

.xfce4-panel .tasklist button image,
.xfce4-panel .tasklist .toggle image,
.xfce4-panel #tasklist-3 button image,
.xfce4-panel #tasklist-3 .toggle image {
    padding: 0;
    margin: 0;
    min-width: 24px;
    min-height: 24px;
    -gtk-icon-transform: none;
}

.xfce4-panel .tasklist button:checked,
.xfce4-panel .tasklist button:active,
.xfce4-panel .tasklist .toggle:checked,
.xfce4-panel .tasklist .toggle:active,
.xfce4-panel #tasklist-3 button:checked,
.xfce4-panel #tasklist-3 button:active,
.xfce4-panel #tasklist-3 .toggle:checked,
.xfce4-panel #tasklist-3 .toggle:active {
    background-color: rgba(56, 189, 248, 0.22);
    border-bottom: 2px solid #38bdf8;
    color: #ffffff;
}

.xfce4-panel #whiskermenu-button {
    padding: 4px;
    margin: 4px;
    min-width: 36px;
    min-height: 36px;
    border-radius: 9px;
}

.xfce4-panel #whiskermenu-button:hover {
    background-color: rgba(56, 189, 248, 0.24);
}
XFCECSSEOF

    cat << 'XSET_EOF' > config/includes.chroot/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xsettings.xml
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xsettings" version="1.0">
  <property name="Net" type="empty">
    <property name="ThemeName" type="string" value="Arc-Dark"/>
    <property name="IconThemeName" type="string" value="Papirus-Dark"/>
    <property name="CursorThemeName" type="string" value="Adwaita"/>
  </property>
  <property name="Xft" type="empty">
    <property name="DPI" type="int" value="-1"/>
    <property name="Antialias" type="int" value="1"/>
    <property name="Hinting" type="int" value="1"/>
    <property name="HintStyle" type="string" value="hintslight"/>
    <property name="RGBA" type="string" value="rgb"/>
  </property>
  <property name="Gtk" type="empty">
    <property name="FontName" type="string" value="Inter 10"/>
    <property name="MonospaceFontName" type="string" value="JetBrains Mono 10"/>
    <property name="CursorThemeName" type="string" value="Adwaita"/>
  </property>
</channel>
XSET_EOF

    cat << 'XFWM_EOF' > config/includes.chroot/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfwm4" version="1.0">
  <property name="general" type="empty">
    <property name="theme" type="string" value="Arc-Dark"/>
    <property name="title_font" type="string" value="Inter Bold 10"/>
    <property name="button_layout" type="string" value="O|HMC"/>
    <property name="use_compositing" type="bool" value="false"/>
    <property name="frame_opacity" type="int" value="100"/>
    <property name="show_frame_shadow" type="bool" value="true"/>
    <property name="show_popup_shadow" type="bool" value="true"/>
    <property name="snap_to_border" type="bool" value="true"/>
    <property name="snap_to_windows" type="bool" value="true"/>
    <property name="tile_on_move" type="bool" value="true"/>
    <property name="placement_mode" type="string" value="center"/>
    <property name="workspace_count" type="int" value="2"/>
  </property>
</channel>
XFWM_EOF

    cat << 'XFDESKTOP_EOF' > config/includes.chroot/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfdesktop.xml
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfdesktop" version="1.0">
  <property name="desktop-icons" type="empty">
    <property name="icon-size" type="uint" value="32"/>
    <property name="single-click" type="bool" value="true"/>
    <property name="use-custom-font-size" type="bool" value="true"/>
    <property name="font-size" type="double" value="9"/>
    <property name="show-hidden" type="bool" value="false"/>
    <property name="show-thumbnails" type="bool" value="true"/>
  </property>
</channel>
XFDESKTOP_EOF

    cat << 'XFDESKTOPCFG_EOF' > config/includes.chroot/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-desktop.xml
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-desktop" version="1.0">
  <property name="backdrop" type="empty">
    <property name="single-workspace-mode" type="bool" value="true"/>
    <property name="screen0" type="empty">
      <property name="monitorscreen" type="empty">
        <property name="workspace0" type="empty">
          <property name="last-image" type="string" value="/usr/share/backgrounds/meles/arkaplan5.png"/>
          <property name="image-style" type="int" value="5"/>
          <property name="color-style" type="int" value="0"/>
        </property>
      </property>
    </property>
  </property>
</channel>
XFDESKTOPCFG_EOF

    cat << 'XPANEL_EOF' > config/includes.chroot/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-panel" version="1.0">
  <property name="configver" type="int" value="2"/>
  <property name="panels" type="array">
    <value type="int" value="1"/>
    <property name="panel-1" type="empty">
      <property name="position" type="string" value="p=10;x=0;y=0"/>
      <property name="length" type="uint" value="100"/>
      <property name="length-adjust" type="bool" value="false"/>
      <property name="position-locked" type="bool" value="true"/>
      <property name="autohide-behavior" type="uint" value="0"/>
      <property name="size" type="uint" value="44"/>
      <property name="mode" type="uint" value="0"/>
      <property name="background-style" type="uint" value="1"/>
      <property name="background-rgba" type="array">
        <value type="double" value="0.043"/>
        <value type="double" value="0.063"/>
        <value type="double" value="0.106"/>
        <value type="double" value="0.96"/>
      </property>
      <property name="plugin-ids" type="array">
        <value type="int" value="1"/>
        <value type="int" value="2"/>
        <value type="int" value="3"/>
        <value type="int" value="4"/>
        <value type="int" value="5"/>
        <value type="int" value="6"/>
        <value type="int" value="7"/>
      </property>
    </property>
  </property>
  <property name="plugins" type="empty">
    <property name="plugin-1" type="string" value="whiskermenu"/>
    <property name="plugin-2" type="string" value="separator">
      <property name="style" type="uint" value="0"/>
      <property name="expand" type="bool" value="true"/>
    </property>
    <property name="plugin-3" type="string" value="tasklist">
      <property name="grouping" type="uint" value="1"/>
      <property name="flat-buttons" type="bool" value="true"/>
      <property name="show-labels" type="bool" value="false"/>
      <property name="show-handle" type="bool" value="false"/>
      <property name="sort-order" type="uint" value="4"/>
    </property>
    <property name="plugin-4" type="string" value="separator">
      <property name="style" type="uint" value="0"/>
      <property name="expand" type="bool" value="true"/>
    </property>
    <property name="plugin-5" type="string" value="pulseaudio">
      <property name="enable-keyboard-shortcuts" type="bool" value="true"/>
    </property>
    <property name="plugin-6" type="string" value="systray">
      <property name="square-icons" type="bool" value="true"/>
      <property name="icon-size" type="uint" value="20"/>
    </property>
    <property name="plugin-7" type="string" value="clock">
      <property name="digital-format" type="string" value="%H:%M&#10;%d.%m.%Y"/>
      <property name="mode" type="uint" value="2"/>
    </property>
  </property>
</channel>
XPANEL_EOF

    cat << 'WHISKER_EOF' > config/includes.chroot/etc/skel/.config/xfce4/panel/whiskermenu-1.rc
button-icon=/usr/share/icons/meleslogo.png
button-single-row=true
show-button-title=false
show-button-icon=true
launcher-show-name=true
launcher-show-description=true
launcher-icon-size=2
category-icon-size=1
view-mode=1
position-search-alternate=true
position-commands-alternate=true
position-categories-alternate=true
menu-width=520
menu-height=560
menu-opacity=95
favorites=xfce4-terminal.desktop,thunar.desktop,Meles_Merkez.desktop,Meles_Surucu_Merkezi.desktop
WHISKER_EOF

    cat << 'XTERM_EOF' > config/includes.chroot/etc/skel/.config/xfce4/terminal/terminalrc
[Configuration]
BackgroundMode=TERMINAL_BACKGROUND_TRANSPARENT
BackgroundDarkness=0.92
ColorBackground=#05070c
ColorForeground=#e2e8f0
ColorCursor=#38bdf8
FontName=JetBrains Mono 11
MiscMenubarDefault=FALSE
MiscBordersDefault=TRUE
MiscCursorShape=TERMINAL_CURSOR_SHAPE_IBEAM
ScrollingLines=5000
XTERM_EOF

    cat << 'XNOTIFY_EOF' > config/includes.chroot/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-notifyd.xml
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-notifyd" version="1.0">
  <property name="notify-location" type="uint" value="3"/>
  <property name="theme" type="string" value="Smoke"/>
  <property name="expire-timeout" type="int" value="4"/>
  <property name="initial-opacity" type="double" value="0.92"/>
</channel>
XNOTIFY_EOF

    cat << 'XFCEILK_EOF' > config/includes.chroot/usr/local/bin/meles-xfce-ilk-ayar.sh
#!/bin/bash
# İlk XFCE oturumunda tüm bağlı ekranlara Meles duvar kağıdı ve modern tema ayarlarını uygular.
[ "${MELES_MACOS_SESSION:-0}" = "1" ] && exit 0
# Tek tam genişlikli alt panel: başlat menüsü solda, görev listesi iki
# şeffaf ayırıcı arasında ortada, sistem tepsisi ve saat sağda.
FLAG="$HOME/.config/meles-xfce-ilk-ayar-v4.done"
[ -e "$FLAG" ] && exit 0
mkdir -p "$HOME/.config"
# Masaustu ikon boyutu ve gorunurlugu icin eksik kanal dosyalarini tohumla.
for XF in xfdesktop.xml xfce4-desktop.xml; do
    if [ ! -f "$HOME/.config/xfce4/xfconf/xfce-perchannel-xml/$XF" ] && \
       [ -f "/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/$XF" ]; then
        mkdir -p "$HOME/.config/xfce4/xfconf/xfce-perchannel-xml"
        cp -f "/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/$XF" \
            "$HOME/.config/xfce4/xfconf/xfce-perchannel-xml/$XF" 2>/dev/null || true
    fi
done

sleep 1
# Eski üç ayrı panelli veya length=1 hatalı kullanıcı yapılandırmasını düzelt.
PANEL_XML="$HOME/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml"
SKEL_XML="/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml"
if [ -f "$PANEL_XML" ] && [ -f "$SKEL_XML" ] && \
   (grep -q 'name="panel-2"' "$PANEL_XML" 2>/dev/null || grep -q 'name="length"[^>]*value="1"' "$PANEL_XML" 2>/dev/null); then
    pkill -x xfconfd 2>/dev/null || true
    sleep 0.4
    cp -f "$SKEL_XML" "$PANEL_XML" 2>/dev/null || true
    rm -f "$HOME/.cache/sessions/xfce4-panel-"* 2>/dev/null || true
    pkill -x xfce4-panel 2>/dev/null || true
    (sleep 1; nohup xfce4-panel >/dev/null 2>&1 &) &
fi
if command -v xfconf-query >/dev/null 2>&1; then
    xfconf-query -c xsettings -p /Net/ThemeName -s "Arc-Dark" 2>/dev/null || true
    xfconf-query -c xsettings -p /Net/IconThemeName -s "Papirus-Dark" 2>/dev/null || true
    xfconf-query -c xfwm4 -p /general/theme -s "Arc-Dark" 2>/dev/null || true
    xfconf-query -c xfwm4 -p /general/use_compositing -s false 2>/dev/null || true
    xfconf-query -c xfce4-panel -p /panels/panel-1/position -s "p=10;x=0;y=0" 2>/dev/null || true
    # length yanlis tipte (double) kalmis olabilir; silip uint 100 olarak yeniden olustur.
    xfconf-query -c xfce4-panel -p /panels/panel-1/length -r 2>/dev/null || true
    xfconf-query -c xfce4-panel -p /panels/panel-1/length -n -t uint -s 100 2>/dev/null || true
    xfconf-query -c xfce4-panel -p /panels/panel-1/length-adjust -t bool -s false 2>/dev/null || true
    xfconf-query -c xfce4-panel -p /panels/panel-1/size -t uint -s 44 2>/dev/null || true
    xfconf-query -c xfce4-panel -p /panels/panel-1/mode -t uint -s 0 2>/dev/null || true
    xfconf-query -c xfce4-panel -p /panels/panel-1/position-locked -t bool -s true 2>/dev/null || true
    xfconf-query -c xfce4-panel -p /panels/panel-1/autohide-behavior -t uint -s 0 2>/dev/null || true
    if ! pgrep -u "$USER" -x xfce4-panel >/dev/null 2>&1; then
        (nohup xfce4-panel >/dev/null 2>&1 &) &
    fi
    xfconf-query -c xfce4-panel -p /plugins/plugin-3/show-labels -t bool -s false 2>/dev/null || true
    xfconf-query -c xfce4-panel -p /plugins/plugin-3/grouping -t uint -s 1 2>/dev/null || true
    xfconf-query -c xfce4-panel -p /plugins/plugin-3/flat-buttons -t bool -s true 2>/dev/null || true
    xfconf-query -c xfce4-panel -p /plugins/plugin-3/show-handle -t bool -s false 2>/dev/null || true
    xfconf-query -c xfce4-panel -p /plugins/plugin-3/sort-order -t uint -s 4 2>/dev/null || true

    # Masaustu simgeleri: 32px ikon, tek tiklama, tasma yapmayan etiketler.
    xfconf-query -c xfdesktop -p /desktop-icons/icon-size -n -t uint -s 32 2>/dev/null || \
        xfconf-query -c xfdesktop -p /desktop-icons/icon-size -s 32 2>/dev/null || true
    xfconf-query -c xfdesktop -p /desktop-icons/use-custom-font-size -n -t bool -s true 2>/dev/null || true
    xfconf-query -c xfdesktop -p /desktop-icons/font-size -n -t double -s 9 2>/dev/null || true
    xfconf-query -c xfdesktop -p /desktop-icons/single-click -n -t bool -s true 2>/dev/null || true
    xfconf-query -c xfdesktop -p /desktop-icons/show-hidden -n -t bool -s false 2>/dev/null || true
    xfconf-query -c xfdesktop -p /desktop-icons/show-thumbnails -n -t bool -s true 2>/dev/null || true

    WP="/usr/share/backgrounds/meles/arkaplan5.png"
    if [ -f "$WP" ]; then
        for prop in $(xfconf-query -c xfce4-desktop -l 2>/dev/null | grep 'last-image$' || true); do
            xfconf-query -c xfce4-desktop -p "$prop" -s "$WP" 2>/dev/null || true
        done
        for prop in $(xfconf-query -c xfce4-desktop -l 2>/dev/null | grep 'image-style$' || true); do
            xfconf-query -c xfce4-desktop -p "$prop" -s 5 2>/dev/null || true
        done
        # Bağlı ekran çıktıları için doğrudan varsayılan yolları da ayarla
        if command -v xrandr >/dev/null 2>&1; then
            for out in $(xrandr --query 2>/dev/null | awk '/ connected/{print $1}'); do
                xfconf-query -c xfce4-desktop -p "/backdrop/screen0/monitor${out}/workspace0/last-image" -n -t string -s "$WP" 2>/dev/null || true
                xfconf-query -c xfce4-desktop -p "/backdrop/screen0/monitor${out}/workspace0/image-style" -n -t int -s 5 2>/dev/null || true
            done
        fi
    fi
fi
touch "$FLAG"
exit 0
XFCEILK_EOF
    chmod 0755 config/includes.chroot/usr/local/bin/meles-xfce-ilk-ayar.sh

    cat << 'XFCEAUTO_EOF' > config/includes.chroot/etc/xdg/autostart/meles-xfce-ilk-ayar.desktop
[Desktop Entry]
Type=Application
Name=Meles XFCE Görünüm Ayarı
Comment=İlk açılışta Meles modern XFCE duvar kağıdını ve temasını uygular
Exec=/usr/local/bin/meles-xfce-ilk-ayar.sh
Hidden=false
NoDisplay=true
OnlyShowIn=XFCE;
X-GNOME-Autostart-enabled=true
XFCEAUTO_EOF

# ==============================================================================
# MELES AQUA MASAÜSTÜ - KDE PLASMA TABANLI AYRI OTURUM
# Üstte Plasma paneli (solda Kickoff, sağda sistem tepsisi ve saat)
# Altta ortalanmış Plank dock, KWin kompozitör/blur ve solda pencere düğmeleri
# ==============================================================================
rm -f config/includes.chroot/etc/meles-gorunum \
      config/includes.chroot/etc/xdg/autostart/zz-meles-gorunum.desktop \
      config/includes.chroot/etc/xdg/autostart/meles-macos-ilk-ayar.desktop \
      config/includes.chroot/usr/local/bin/meles-gorunum-uygula.sh \
      config/includes.chroot/usr/share/meles-macos/xfce4-panel.xml \
      config/includes.chroot/usr/share/meles-macos/xfwm4.xml \
      config/includes.chroot/usr/share/meles-macos/gtk.css
rm -rf config/includes.chroot/usr/share/meles-macos/plank
mkdir -p config/includes.chroot/usr/share/xsessions \
         config/includes.chroot/usr/share/plank/themes/MelesAqua \
         config/includes.chroot/etc/xdg/xfce4

# Masaüstü sağ tık "Terminali Aç" ve exo-open için sistem genelinde terminal
# yardımcısını tanımla; yoksa XFCE varsayılanı bulunamayınca terminal açılmaz.
cat << 'XFCEHELPERS_EOF' > config/includes.chroot/etc/xdg/xfce4/helpers.rc
TerminalEmulator=xfce4-terminal
XFCEHELPERS_EOF
chmod 0644 config/includes.chroot/etc/xdg/xfce4/helpers.rc

cat << 'MACDESKTOP_EOF' > config/includes.chroot/usr/share/xsessions/meles-macos.desktop
[Desktop Entry]
Name=Meles Aqua
Comment=KDE Plasma tabanlı; üstte Meles menü çubuğu, altta ortalanmış Plank dock
Exec=/usr/local/bin/meles-macos-oturum.sh
TryExec=/usr/local/bin/meles-macos-oturum.sh
Icon=meleslogo
Type=Application
DesktopNames=KDE;MelesAqua;
MACDESKTOP_EOF
chmod 0644 config/includes.chroot/usr/share/xsessions/meles-macos.desktop

cat << 'PLANKTHEME_EOF' > config/includes.chroot/usr/share/plank/themes/MelesAqua/dock.theme
[PlankTheme]
TopRoundness=23
BottomRoundness=23
LineWidth=1
OuterStrokeColor=255;;255;;255;;38
FillStartColor=24;;32;;48;;168
FillEndColor=9;;13;;23;;204
InnerStrokeColor=255;;255;;255;;20

[PlankDockTheme]
HorizPadding=4
TopPadding=1.5
BottomPadding=1
ItemPadding=3
IndicatorSize=6
IconShadowSize=2
FadeOpacity=1
ActiveTime=170
SlideTime=190
FadeTime=170
HideTime=150
CascadeHide=false
PLANKTHEME_EOF

cat << 'MACOTURUM_EOF' > config/includes.chroot/usr/local/bin/meles-macos-oturum.sh
#!/bin/bash
# Meles Aqua X11 oturum başlatıcısı (KDE Plasma tabanı).
# Üst menü çubuğu Plasma paneli, alt dock Plank ile sağlanır; KWin kompozitör
# blur ve animasyon efektleriyle çalışır.
export MELES_MACOS_SESSION=1
export XDG_CURRENT_DESKTOP=KDE
export XDG_SESSION_DESKTOP=plasma
export DESKTOP_SESSION=plasma
export KDE_FULL_SESSION=true
export KDE_SESSION_VERSION=5
export XDG_SESSION_TYPE=x11

mkdir -p "$HOME/.config"
CFG_READY="$HOME/.config/meles-macos-oturum-hazir"
if [ ! -e "$CFG_READY" ]; then
    python3 - << 'PYCFG'
import os
from pathlib import Path

cfg_dir = Path(os.path.expanduser("~/.config"))
cfg_dir.mkdir(parents=True, exist_ok=True)


def set_key(fname, group, key, value):
    path = cfg_dir / fname
    try:
        lines = path.read_text(encoding="utf-8", errors="ignore").splitlines()
    except OSError:
        lines = []
    header = f"[{group}]"
    start = None
    for i, line in enumerate(lines):
        if line.strip() == header:
            start = i
            break
    if start is None:
        if lines and lines[-1].strip():
            lines.append("")
        lines.append(header)
        lines.append(f"{key}={value}")
    else:
        end = len(lines)
        for j in range(start + 1, len(lines)):
            stripped = lines[j].strip()
            if stripped.startswith("[") and stripped.endswith("]"):
                end = j
                break
        replaced = False
        for j in range(start + 1, end):
            if lines[j].split("=", 1)[0].strip() == key:
                lines[j] = f"{key}={value}"
                replaced = True
                break
        if not replaced:
            insert_at = end
            while insert_at > start + 1 and not lines[insert_at - 1].strip():
                insert_at -= 1
            lines.insert(insert_at, f"{key}={value}")
    try:
        path.write_text("\n".join(lines).rstrip("\n") + "\n", encoding="utf-8")
    except OSError:
        pass


# Meles Aqua: Meles renk şeması, Papirus-Dark ikonlar, KWin kompozitör ve blur
set_key("kdeglobals", "Icons", "Theme", "Papirus-Dark")
set_key("kdeglobals", "General", "ColorScheme", "MelesDark")
set_key("plasmarc", "Theme", "name", "breeze-dark")
set_key("kwinrc", "Compositing", "Enabled", "true")
set_key("kwinrc", "Compositing", "Backend", "OpenGL")
set_key("kwinrc", "Plugins", "blurEnabled", "true")
set_key("kwinrc", "Plugins", "contrastEnabled", "true")
set_key("kwinrc", "Plugins", "kwin4_effect_fadeEnabled", "true")
set_key("kwinrc", "Plugins", "kwin4_effect_scaleEnabled", "true")
set_key("kwinrc", "org.kde.kdecoration2", "ButtonsOnLeft", "IAX")
set_key("kwinrc", "org.kde.kdecoration2", "ButtonsOnRight", "")
PYCFG
    touch "$CFG_READY" 2>/dev/null || true
fi

if command -v startplasma-x11 >/dev/null 2>&1; then
    exec startplasma-x11
elif command -v startkde >/dev/null 2>&1; then
    exec startkde
fi

if command -v yad >/dev/null 2>&1; then
    yad --error --title="Meles Aqua" --center \
        --text="KDE Plasma oturum başlatıcısı (startplasma-x11) bulunamadı.\n\nLütfen plasma-workspace paketinin kurulu olduğunu doğrulayın."
fi
exit 1
MACOTURUM_EOF
chmod 0755 config/includes.chroot/usr/local/bin/meles-macos-oturum.sh

cat << 'MACILK_EOF' > config/includes.chroot/usr/local/bin/meles-macos-ilk-ayar.sh
#!/bin/bash
# Yalnızca Meles Aqua oturumunda ilk açılış ayarlarını uygular:
# üst Plasma paneli (solda Kickoff, sağda tepsi ve saat) + altta Plank dock.
[ "${MELES_MACOS_SESSION:-0}" = "1" ] || exit 0
FLAG="$HOME/.config/meles-macos-ilk-ayar.done"
[ -e "$FLAG" ] && exit 0
mkdir -p "$HOME/.config"

MELES_START_ICON="/usr/share/icons/meleslogo.svg"
[ -f "$MELES_START_ICON" ] || MELES_START_ICON="/usr/share/icons/meleslogo.png"
[ -f "$MELES_START_ICON" ] || MELES_START_ICON="/usr/share/icons/hicolor/256x256/apps/meleslogo.png"
[ -f "$MELES_START_ICON" ] || MELES_START_ICON="start-here-kde"

# KDE tema/renk/ikon uygulamaları (plasmashell hizmete hazır olana kadar dene)
for _deneme in 1 2 3 4 5; do
    if command -v plasma-apply-colorscheme >/dev/null 2>&1; then
        plasma-apply-colorscheme MelesDark >/dev/null 2>&1 || true
    fi
    if command -v plasma-apply-desktoptheme >/dev/null 2>&1; then
        plasma-apply-desktoptheme breeze-dark >/dev/null 2>&1 || true
    fi
    if command -v plasma-apply-wallpaperimage >/dev/null 2>&1 && \
       [ -f /usr/share/backgrounds/meles/arkaplan5.png ]; then
        plasma-apply-wallpaperimage /usr/share/backgrounds/meles/arkaplan5.png >/dev/null 2>&1 && break
    else
        break
    fi
    sleep 1
done

_plasma_eval() {
    local js="$1" out=""
    for _tool in qdbus qdbus-qt5 gdbus; do
        command -v "$_tool" >/dev/null 2>&1 || continue
        case "$_tool" in
            qdbus|qdbus-qt5)
                out=$("$_tool" org.kde.plasmashell /PlasmaShell \
                    org.kde.PlasmaShell.evaluateScript "$js" 2>/dev/null) || out=""
                ;;
            gdbus)
                out=$(gdbus call --session --dest org.kde.plasmashell \
                    --object-path /PlasmaShell \
                    --method org.kde.PlasmaShell.evaluateScript "$js" 2>/dev/null) || out=""
                ;;
        esac
        if [ -n "$out" ]; then
            printf '%s' "$out"
            return 0
        fi
    done
    return 1
}

_plasma_trim() {
    printf '%s' "$1" | tr -d "()'\", \n\r"
}

# Üst panel: solda Meles logolu Kickoff, sağda sistem tepsisi ve saat.
PLASMA_JS=$(cat << 'PLASMAJS_EOF'
(function(){
  if (panelIds.length === 0) { return "retry"; }
  var startIcon = "__MELES_ICON__";
  var p = panelById(panelIds[0]);
  if (!p) { return "retry"; }
  var g = screenGeometry(p.screen);
  // Varsa fazladan panelleri kaldır; tek üst panel kalsın.
  for (var i = panelIds.length - 1; i >= 1; i--) {
    var extra = panelById(panelIds[i]);
    if (extra) { extra.remove(); }
  }
  p.location = "top";
  p.alignment = "center";
  p.height = 34;
  p.hiding = "none";
  p.minimumLength = g.width;
  p.maximumLength = g.width;

  var w = p.widgets();
  for (var j = w.length - 1; j >= 0; j--) { w[j].remove(); }

  var kick = p.addWidget("org.kde.plasma.kickoff");
  kick.currentConfigGroup = ["General"];
  kick.writeConfig("icon", startIcon);
  kick.writeConfig("useCustomButtonImage", false);
  var sp1 = p.addWidget("org.kde.plasma.panelspacer");
  sp1.currentConfigGroup = ["General"];
  sp1.writeConfig("expanding", true);
  var tray = p.addWidget("org.kde.plasma.systemtray");
  var clk = p.addWidget("org.kde.plasma.digitalclock");
  clk.currentConfigGroup = ["Appearance"];
  clk.writeConfig("use24hFormat", 2);
  clk.writeConfig("showDate", true);
  clk.writeConfig("showSeconds", false);
  if (p.widgets().length < 4) { return "retry"; }
  return "ok";
})()
PLASMAJS_EOF
)
PLASMA_JS="${PLASMA_JS/__MELES_ICON__/$MELES_START_ICON}"

PANEL_OK=0
for _deneme in $(seq 1 30); do
    _JS_OUT="$(_plasma_eval "$PLASMA_JS" 2>/dev/null || true)"
    if [ "$(_plasma_trim "$_JS_OUT")" = "ok" ]; then
        PANEL_OK=1
        break
    fi
    sleep 1
done

# Alt dock (Plank): ortalanmış, her zaman görünür, MelesAqua teması
mkdir -p "$HOME/.config/plank/dock1/launchers"
DOCK_ITEMS=""
_add_dock_item() {
    for _app in "$@"; do
        if [ -f "/usr/share/applications/${_app}.desktop" ]; then
            cat > "$HOME/.config/plank/dock1/launchers/${_app}.dockitem" << DOCKITEM_EOF
[PlankDockItemPreferences]
Launcher=file:///usr/share/applications/${_app}.desktop
DOCKITEM_EOF
            DOCK_ITEMS="${DOCK_ITEMS:+$DOCK_ITEMS, }'${_app}.dockitem'"
            return
        fi
    done
}
_add_dock_item Meles_Merkez
_add_dock_item Meles_Kisisel_Klasor
_add_dock_item org.kde.dolphin dolphin
_add_dock_item org.kde.konsole konsole

DOCK_OK=0
if command -v dconf >/dev/null 2>&1; then
    DOCK_OK=1
    _dc() { dconf write "$1" "$2" 2>/dev/null || DOCK_OK=0; }
    _dc /net/launchpad/plank/enabled-docks "['dock1']"
    _dc /net/launchpad/plank/docks/dock1/icon-size 48
    _dc /net/launchpad/plank/docks/dock1/zoom-enabled true
    _dc /net/launchpad/plank/docks/dock1/zoom-percent 150
    _dc /net/launchpad/plank/docks/dock1/position "'bottom'"
    _dc /net/launchpad/plank/docks/dock1/alignment "'center'"
    _dc /net/launchpad/plank/docks/dock1/items-alignment "'center'"
    _dc /net/launchpad/plank/docks/dock1/theme "'MelesAqua'"
    # Dock hiçbir zaman gizlenmesin; büyütülmüş/tam ekran pencerelerde de görünür kalır.
    _dc /net/launchpad/plank/docks/dock1/hide-mode "'none'"
    _dc /net/launchpad/plank/docks/dock1/lock-items false
    _dc /net/launchpad/plank/docks/dock1/tooltips-enabled true
    if [ -n "$DOCK_ITEMS" ]; then
        _dc /net/launchpad/plank/docks/dock1/dock-items "[$DOCK_ITEMS]"
    fi
fi

if [ "$PANEL_OK" = "1" ] && [ "$DOCK_OK" = "1" ]; then
    touch "$FLAG"
    exit 0
fi
exit 1
MACILK_EOF
chmod 0755 config/includes.chroot/usr/local/bin/meles-macos-ilk-ayar.sh

cat << 'MACDOCK_EOF' > config/includes.chroot/usr/local/bin/meles-macos-dock.sh
#!/bin/bash
# Yalnızca Meles Aqua oturumunda Plasma üst panelini ayarlar ve Plank dock'u başlatır.
[ "${MELES_MACOS_SESSION:-0}" = "1" ] || exit 0
/usr/local/bin/meles-macos-ilk-ayar.sh >/dev/null 2>&1 || true
if command -v plank >/dev/null 2>&1 && ! pgrep -u "$USER" -x plank >/dev/null 2>&1; then
    exec plank
fi
exit 0
MACDOCK_EOF
chmod 0755 config/includes.chroot/usr/local/bin/meles-macos-dock.sh

cat << 'MACAUTO_EOF' > config/includes.chroot/etc/xdg/autostart/meles-macos-dock.desktop
[Desktop Entry]
Type=Application
Name=Meles Aqua Dock
Comment=Meles Aqua oturumunda KDE Plasma üst panelini ayarlar ve Plank dock'u başlatır
Exec=/usr/local/bin/meles-macos-dock.sh
Hidden=false
NoDisplay=true
OnlyShowIn=KDE;
X-GNOME-Autostart-enabled=true
MACAUTO_EOF

# ==============================================================================
# FLUTBOX MASAÜSTÜ - FLUXBOX TABANLI ULTRA HAFİF AYRI OTURUM
# Düşük donanımlı bilgisayarlar için: Fluxbox + tint2 + rofi + xterm + feh.
# Alt kenarda ortalanmış ikon görev çubuğu, koyu Meles stili.
# ==============================================================================
mkdir -p config/includes.chroot/usr/share/xsessions \
         config/includes.chroot/usr/share/meles-flutbox/pixmaps \
         config/includes.chroot/usr/share/applications

# Modern, yuvarlak XPM pencere başlık düğmeleri (18x18 px, 0 MB ekstra RAM).
python3 - << 'XPMGEN_EOF'
from pathlib import Path

out = Path("config/includes.chroot/usr/share/meles-flutbox/pixmaps")
out.mkdir(parents=True, exist_ok=True)

BG = "#111827"
BG_U = "#0b1120"

def write_xpm(name, bg, circle, glyph=None, glyph_color="#0f172a"):
    size = 18
    cx = cy = 8.5
    r_outer = 5.6
    r_inner = 4.6
    chars = {bg: ".", circle: "o"}
    if glyph:
        chars[glyph_color] = "x"
    rows = []
    for y in range(size):
        row = []
        for x in range(size):
            d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
            ch = "."
            if d <= r_outer:
                ch = "o"
            if glyph == "close" and d <= 3.0 and abs(abs(x - cx) - abs(y - cy)) <= 0.7:
                ch = "x"
            elif glyph == "min" and abs(y - (cy + 0.3)) <= 0.65 and abs(x - cx) <= 2.6:
                ch = "x"
            elif glyph == "max" and d <= 3.0 and (abs(abs(x - cx) - 1.9) <= 0.6 or abs(abs(y - cy) - 1.9) <= 0.6) and abs(x - cx) <= 2.4 and abs(y - cy) <= 2.4:
                ch = "x"
            elif glyph == "stick" and d <= 1.8:
                ch = "x"
            row.append(ch)
        rows.append("".join(row))
    palette = [f'"{sym} c {col}",' for col, sym in chars.items()]
    lines = [
        "/* XPM */",
        f'static char * {name}_xpm[] = {{',
        f'"{size} {size} {len(chars)} 1",',
        *palette,
        *[f'"{r}"{"," if i < size - 1 else ""}' for i, r in enumerate(rows)],
        "};",
    ]
    (out / f"{name}.xpm").write_text("\n".join(lines) + "\n", encoding="ascii")

write_xpm("close", BG, "#f87171", "close", "#450a0a")
write_xpm("close_unfocus", BG_U, "#334155")
write_xpm("close_pressed", BG, "#dc2626", "close", "#fef2f2")

write_xpm("iconify", BG, "#fbbf24", "min", "#451a03")
write_xpm("iconify_unfocus", BG_U, "#334155")
write_xpm("iconify_pressed", BG, "#d97706", "min", "#fffbeb")

write_xpm("max", BG, "#4ade80", "max", "#052e16")
write_xpm("max_unfocus", BG_U, "#334155")
write_xpm("max_pressed", BG, "#16a34a", "max", "#f0fdf4")

write_xpm("stick", BG, "#1e293b", "stick", "#64748b")
write_xpm("stick_unfocus", BG_U, "#1e293b")
write_xpm("stick_pressed", BG, "#38bdf8", "stick", "#082f49")

write_xpm("stuck", BG, "#38bdf8", "stick", "#082f49")
write_xpm("stuck_unfocus", BG_U, "#334155", "stick", "#94a3b8")
write_xpm("stuck_pressed", BG, "#0284c7", "stick", "#e0f2fe")
XPMGEN_EOF
chmod 0644 config/includes.chroot/usr/share/meles-flutbox/pixmaps/*.xpm

cat << 'FLUTDESKTOP_EOF' > config/includes.chroot/usr/share/xsessions/flutbox.desktop
[Desktop Entry]
Name=Flutbox
Comment=Ultra hafif Fluxbox oturumu; alt panel tint2, başlatıcı rofi, terminal xterm
Exec=/usr/local/bin/meles-flutbox-oturum.sh
TryExec=/usr/local/bin/meles-flutbox-oturum.sh
Icon=meleslogo
Type=Application
DesktopNames=Flutbox;Fluxbox;
FLUTDESKTOP_EOF
chmod 0644 config/includes.chroot/usr/share/xsessions/flutbox.desktop

cat << 'ROFIDESKTOP_EOF' > config/includes.chroot/usr/share/applications/meles-rofi-launcher.desktop
[Desktop Entry]
Name=Uygulama Başlatıcı
Comment=Rofi ile uygulama arayın ve başlatın
Exec=rofi -show drun
Icon=start-here
Type=Application
Terminal=false
Categories=Utility;
NoDisplay=true
StartupNotify=false
ROFIDESKTOP_EOF
chmod 0644 config/includes.chroot/usr/share/applications/meles-rofi-launcher.desktop

cat << 'FLUTTERMDESK_EOF' > config/includes.chroot/usr/share/applications/meles-flutbox-terminal.desktop
[Desktop Entry]
Name=Meles Terminal
Comment=Hafif XTerm uçbirimi
Exec=xterm -fa "DejaVu Sans Mono" -fs 10 -bg "#0f172a" -fg "#f1f5f9"
Icon=utilities-terminal
Type=Application
Terminal=false
Categories=System;TerminalEmulator;
NoDisplay=true
StartupNotify=false
FLUTTERMDESK_EOF
chmod 0644 config/includes.chroot/usr/share/applications/meles-flutbox-terminal.desktop

cat << 'FLUTSTYLE_EOF' > config/includes.chroot/usr/share/meles-flutbox/style
# Meles OS - Flutbox (Ultra Hafif) modern Fluxbox stili
# Koyu obsidian zemin, yuvarlak XPM pencere dugmeleri, ince vurgu cerceveleri.

############################ BACKGROUND ########
# Meles duvar kâğıdı: xfdesktop/feh tarafından yönetilir; fbsetbg üzerini boyamasın.
background: unset
background.color: #0b1120

############################ FONTS #############
menu.frame.font: Inter-9.5
menu.title.font: Inter-10:bold
toolbar.clock.font: Inter-9.5:bold
toolbar.workspace.font: Inter-9
toolbar.iconbar.focused.font: Inter-9:bold
toolbar.iconbar.unfocused.font: Inter-9
window.font: Inter-9.5:bold

############################ MENU ##############
menu.bevelWidth: 0
menu.borderColor: #334155
menu.borderWidth: 1
menu.itemHeight: 26
menu.titleHeight: 28
menu.bullet.position: Right
menu.bullet: triangle
menu.roundCorners: TopLeft TopRight BottomLeft BottomRight
menu.frame.underlineColor: #38bdf8

menu.title: flat
menu.title.justify: center
menu.title.color: #0b1120
menu.title.colorTo: #0b1120
menu.title.textColor: #38bdf8

menu.frame: flat
menu.frame.justify: left
menu.frame.color: #0f172a
menu.frame.colorTo: #0f172a
menu.frame.textColor: #e2e8f0
menu.frame.disableColor: #64748b

menu.hilite: flat
menu.hilite.color: #1e3a5f
menu.hilite.textColor: #ffffff

############################ TOOLBAR ###########
toolbar.bevelWidth: 0
toolbar.borderWidth: 1
toolbar.borderColor: #334155
toolbar.height: 28
toolbar.justify: center

toolbar: flat
toolbar.color: #0f172a
toolbar.colorTo: #0f172a

toolbar.clock: flat
toolbar.clock.justify: center
toolbar.clock.color: #0f172a
toolbar.clock.colorTo: #0f172a
toolbar.clock.textColor: #f1f5f9

toolbar.workspace: flat
toolbar.workspace.justify: Center
toolbar.workspace.color: #0f172a
toolbar.workspace.colorTo: #0f172a
toolbar.workspace.textColor: #94a3b8

toolbar.button: flat
toolbar.button.color: #0f172a
toolbar.button.colorTo: #0f172a
toolbar.button.picColor: #94a3b8
toolbar.button.pressed: flat
toolbar.button.pressed.color: #1e293b
toolbar.button.pressed.colorTo: #1e293b
toolbar.button.pressed.picColor: #38bdf8

toolbar.iconbar.borderWidth: 1
toolbar.iconbar.borderColor: #1e293b
toolbar.iconbar.empty: flat
toolbar.iconbar.empty.color: #0f172a
toolbar.iconbar.empty.colorTo: #0f172a

toolbar.iconbar.focused.borderWidth: 1
toolbar.iconbar.focused.borderColor: #38bdf8
toolbar.iconbar.focused: flat
toolbar.iconbar.focused.color: #1e3a5f
toolbar.iconbar.focused.colorTo: #1e3a5f
toolbar.iconbar.focused.textColor: #ffffff
toolbar.iconbar.focused.justify: center

toolbar.iconbar.unfocused.borderWidth: 1
toolbar.iconbar.unfocused.borderColor: #1e293b
toolbar.iconbar.unfocused: flat
toolbar.iconbar.unfocused.color: #0f172a
toolbar.iconbar.unfocused.colorTo: #0f172a
toolbar.iconbar.unfocused.textColor: #94a3b8
toolbar.iconbar.unfocused.justify: center

############################ WINDOW ###########
window.bevelWidth: 0
window.shade: false
window.borderWidth: 1
window.borderColor: #334155
window.roundCorners: TopLeft TopRight
window.justify: Center
window.title.height: 28

window.title.focus: flat
window.title.focus.color: #111827
window.title.focus.colorTo: #111827
window.title.unfocus: flat
window.title.unfocus.color: #0b1120
window.title.unfocus.colorTo: #0b1120

window.label.focus: flat
window.label.focus.color: #111827
window.label.focus.colorTo: #111827
window.label.focus.textColor: #f8fafc
window.label.unfocus: flat
window.label.unfocus.color: #0b1120
window.label.unfocus.colorTo: #0b1120
window.label.unfocus.textColor: #64748b

window.button.focus: flat
window.button.focus.color: #111827
window.button.focus.colorTo: #111827
window.button.focus.picColor: #e2e8f0
window.button.unfocus: flat
window.button.unfocus.color: #0b1120
window.button.unfocus.colorTo: #0b1120
window.button.unfocus.picColor: #64748b
window.button.pressed: flat
window.button.pressed.color: #1e293b
window.button.pressed.colorTo: #1e293b
window.button.pressed.picColor: #38bdf8

window.close.pixmap: /usr/share/meles-flutbox/pixmaps/close.xpm
window.close.unfocus.pixmap: /usr/share/meles-flutbox/pixmaps/close_unfocus.xpm
window.close.pressed.pixmap: /usr/share/meles-flutbox/pixmaps/close_pressed.xpm
window.iconify.pixmap: /usr/share/meles-flutbox/pixmaps/iconify.xpm
window.iconify.unfocus.pixmap: /usr/share/meles-flutbox/pixmaps/iconify_unfocus.xpm
window.iconify.pressed.pixmap: /usr/share/meles-flutbox/pixmaps/iconify_pressed.xpm
window.maximize.pixmap: /usr/share/meles-flutbox/pixmaps/max.xpm
window.maximize.unfocus.pixmap: /usr/share/meles-flutbox/pixmaps/max_unfocus.xpm
window.maximize.pressed.pixmap: /usr/share/meles-flutbox/pixmaps/max_pressed.xpm
window.stick.pixmap: /usr/share/meles-flutbox/pixmaps/stick.xpm
window.stick.unfocus.pixmap: /usr/share/meles-flutbox/pixmaps/stick_unfocus.xpm
window.stick.pressed.pixmap: /usr/share/meles-flutbox/pixmaps/stick_pressed.xpm
window.stuck.pixmap: /usr/share/meles-flutbox/pixmaps/stuck.xpm
window.stuck.unfocus.pixmap: /usr/share/meles-flutbox/pixmaps/stuck_unfocus.xpm
window.stuck.pressed.pixmap: /usr/share/meles-flutbox/pixmaps/stuck_pressed.xpm

window.handle.focus: flat
window.handle.focus.color: #111827
window.handle.focus.colorTo: #111827
window.handle.unfocus: flat
window.handle.unfocus.color: #0b1120
window.handle.unfocus.colorTo: #0b1120
window.handleWidth: 4
window.grip.focus: flat
window.grip.focus.color: #38bdf8
window.grip.focus.colorTo: #38bdf8
window.grip.unfocus: flat
window.grip.unfocus.color: #1e293b
window.grip.unfocus.colorTo: #1e293b
FLUTSTYLE_EOF
chmod 0644 config/includes.chroot/usr/share/meles-flutbox/style

cat << 'FLUTMENU_EOF' > config/includes.chroot/usr/share/meles-flutbox/menu
# Meles OS Flutbox baslat menusu (Fluxbox + tint2 sag tik menusu)
[begin] (Meles Flutbox)
[exec] (Uygulama Ara - Rofi) {rofi -show drun}
[exec] (Dosya Yoneticisi) {thunar}
[exec] (Terminal) {xterm -fa "DejaVu Sans Mono" -fs 10 -bg "#0f172a" -fg "#f1f5f9"}
[sep]
[submenu] (Gorev Cubugu)
    [exec] (Gorev Cubuguna Kisayol Ekle...) {/usr/local/bin/meles_flutbox_panel_menu.py --add-shortcut}
    [exec] (Gorev Cubugu Ayarlari...) {/usr/local/bin/meles_flutbox_panel_menu.py --settings}
    [exec] (Tint2 Gelismis Ayarlari) {tint2conf}
[end]
[submenu] (Meles Uygulamalari)
    [exec] (Meles Karsilama) {/usr/local/bin/meles-karsilama}
    [exec] (Meles Merkez) {/usr/local/bin/meles-karsilama --act-merkez}
    [exec] (Meles Arac Kutusu) {/usr/local/bin/meles_arac_kutusu.py}
    [exec] (Meles Guncelleme Merkezi) {/usr/local/bin/meles-os-guncelleme}
    [exec] (Meles Paket Merkezi) {/usr/local/bin/meles-hizli-yukleyici.sh}
[end]
[submenu] (Ayarlar)
    [exec] (Meles Ince Ayar) {/usr/local/bin/meles-ayarlar-gui}
    [exec] (Gorunum ve Tema (LXAppearance)) {lxappearance}
    [exec] (Ekran ve Cozunurluk (ARandR)) {arandr}
    [exec] (Masaustu ve Duvar Kagidi) {xfdesktop-settings}
    [exec] (Ses Ayarlari) {pavucontrol}
[end]
[sep]
[submenu] (Sistem)
    [exec] (Duvar Kagidini Yenile) {xfdesktop --reload}
    [exec] (Yeniden Baslat) {systemctl reboot}
    [exec] (Kapat) {systemctl poweroff}
    [exit] (Oturumu Kapat)
[end]
[reconfig] (Yapilandirmayi Yeniden Yukle)
[restart] (Fluxbox'i Yeniden Baslat)
[end]
FLUTMENU_EOF
chmod 0644 config/includes.chroot/usr/share/meles-flutbox/menu

cat << 'FLUTKEYS_EOF' > config/includes.chroot/usr/share/meles-flutbox/keys
# Meles OS Flutbox kisayollari (Super = Windows tusu)
Mod4 d : Exec rofi -show drun
Mod4 r : Exec rofi -show run
Mod4 Tab : Exec rofi -show window
Mod4 Return : Exec xterm -fa "DejaVu Sans Mono" -fs 10 -bg "#0f172a" -fg "#f1f5f9"
Mod4 e : Exec thunar
Mod4 m : Exec /usr/local/bin/meles-karsilama
Mod4 u : Exec /usr/local/bin/meles-os-guncelleme
Mod4 q : Exec fluxbox-remote "CommandDialog"

# Pencere tasima, boyutlandirma ve masaustu fare baglantilari
OnTitlebar Mouse1 :MacroCmd {Raise} {Focus} {ActivateTab}
OnTitlebar Move1 :StartMoving
OnTitlebar Mouse2 :Lower
OnTitlebar Mouse3 :WindowMenu
OnTitlebar Double Mouse1 :Maximize
OnTitlebar Control Mouse1 :StartTabbing
OnWindow Mod1 Mouse1 :MacroCmd {Raise} {Focus} {StartMoving}
OnWindowBorder Move1 :StartMoving
OnWindow Mod1 Mouse2 :Lower
OnWindow Mod1 Mouse3 :MacroCmd {Raise} {Focus} {StartResizing NearestCorner}
OnLeftGrip Move1 :StartResizing bottomleft
OnRightGrip Move1 :StartResizing bottomright
OnDesktop Mouse1 :HideMenus
OnDesktop Mouse2 :WorkspaceMenu
OnDesktop Mouse3 :RootMenu
OnDesktop Mouse4 :PrevWorkspace
OnDesktop Mouse5 :NextWorkspace

# Pencere yonetimi ve hizli yaslama kisayollari
Mod1 Tab :NextWindow {groups} (workspace=[current])
Mod1 Shift Tab :PrevWindow {groups} (workspace=[current])
Mod1 F4 :Close
Mod1 F9 :Minimize
Mod1 F10 :Maximize
Mod1 F11 :Fullscreen
Mod4 Up :Maximize
Mod4 Down :Minimize
Mod4 Left :MacroCmd {ResizeTo 50% 100%} {MoveTo 00 00 Left}
Mod4 Right :MacroCmd {ResizeTo 50% 100%} {MoveTo 00 00 Right}
FLUTKEYS_EOF
chmod 0644 config/includes.chroot/usr/share/meles-flutbox/keys

cat << 'FLUTTINT_EOF' > config/includes.chroot/usr/share/meles-flutbox/tint2rc
# Meles OS - Flutbox ultra hafif, yuvarlatilmis ve yari saydam tint2 alt paneli
# Sag tik: wm_menu=1 + mouse_right=none -> Fluxbox menusu (kisayol ekleme/ayarlar).

#-------------------------------------
# Backgrounds
#-------------------------------------
# Arka plan 1: Yari saydam koyu cam panel (yumusak koseler)
rounded = 18
border_width = 1
border_sides = TBLR
background_color = #0f172a 86
border_color = #334155 85
background_color_hover = #0f172a 90
border_color_hover = #475569 90
background_color_pressed = #0f172a 90
border_color_pressed = #38bdf8 85

# Arka plan 2: Varsayilan gorev (temiz, hover'da yumusak cam)
rounded = 12
border_width = 0
border_sides = TBLR
background_color = #0f172a 0
border_color = #0f172a 0
background_color_hover = #1e293b 80
border_color_hover = #475569 60
background_color_pressed = #1e293b 95
border_color_pressed = #38bdf8 70

# Arka plan 3: Etkin gorev (alt cizgili mavi cam vurgu)
rounded = 12
border_width = 2
border_sides = B
background_color = #1e3a5f 88
border_color = #38bdf8 100
background_color_hover = #234b73 95
border_color_hover = #7dd3fc 100
background_color_pressed = #1e3a5f 100
border_color_pressed = #38bdf8 100

# Arka plan 4: Acil gorev
rounded = 12
border_width = 1
border_sides = TBLR
background_color = #b45309 90
border_color = #fbbf24 100
background_color_hover = #d97706 95
border_color_hover = #fde68a 100
background_color_pressed = #b45309 100
border_color_pressed = #fbbf24 100

# Arka plan 5: Ipucu kutusu
rounded = 10
border_width = 1
border_sides = TBLR
background_color = #0f172a 94
border_color = #38bdf8 75
background_color_hover = #0f172a 94
border_color_hover = #38bdf8 75
background_color_pressed = #0f172a 94
border_color_pressed = #38bdf8 75

#-------------------------------------
# Panel
#-------------------------------------
panel_items = LTSC
panel_size = 92% 46
panel_margin = 0 8
panel_padding = 14 4 14
panel_background_id = 1
wm_menu = 1
panel_dock = 0
panel_position = bottom center horizontal
panel_layer = top
panel_monitor = all
panel_shrink = 0
autohide = 0
autohide_show_timeout = 0
autohide_hide_timeout = 0.5
autohide_height = 2
strut_policy = follow_size
panel_window_name = meles-flutbox-panel
disable_transparency = 0
mouse_effects = 1
font_shadow = 0
mouse_hover_icon_asb = 100 0 12
mouse_pressed_icon_asb = 100 0 0

#-------------------------------------
# Taskbar
#-------------------------------------
taskbar_mode = single_desktop
taskbar_hide_if_empty = 0
taskbar_padding = 6 0 6
taskbar_background_id = 0
taskbar_active_background_id = 0
taskbar_name = 0
taskbar_hide_inactive_tasks = 0
taskbar_hide_different_monitor = 0
taskbar_hide_different_desktop = 0
taskbar_always_show_all_desktop_tasks = 0
taskbar_name_padding = 4 2
taskbar_name_background_id = 0
taskbar_name_active_background_id = 0
taskbar_name_font = Inter 9
taskbar_name_font_color = #e2e8f0 100
taskbar_name_active_font_color = #ffffff 100
taskbar_distribute_size = 0
taskbar_sort_order = title
task_align = center

#-------------------------------------
# Task
#-------------------------------------
task_text = 0
task_icon = 1
task_centered = 1
urgent_nb_of_blink = 100000
task_maximum_size = 44 36
task_padding = 4 4
task_tooltip = 1
task_thumbnail = 0
task_thumbnail_size = 210
task_font = Inter 9
task_font_color = #e2e8f0 100
task_icon_asb = 100 0 0
task_active_icon_asb = 100 0 0
task_urgent_icon_asb = 100 0 0
task_iconified_icon_asb = 100 -35 0
task_background_id = 2
task_active_background_id = 3
task_urgent_background_id = 4
task_iconified_background_id = 2
mouse_left = toggle_iconify
mouse_middle = close
mouse_right = none
mouse_scroll_up = toggle
mouse_scroll_down = iconify

#-------------------------------------
# System tray (notification area)
#-------------------------------------
systray_padding = 6 0 6
systray_background_id = 0
systray_sort = ascending
systray_icon_size = 20
systray_icon_asb = 100 0 0
systray_monitor = 1
systray_name_filter =

#-------------------------------------
# Launcher
#-------------------------------------
launcher_padding = 4 0 4
launcher_background_id = 0
launcher_icon_background_id = 0
launcher_icon_size = 24
launcher_icon_asb = 100 0 0
launcher_icon_theme = Papirus-Dark
launcher_icon_theme_override = 1
startup_notifications = 1
launcher_tooltip = 1
launcher_item_app = /usr/share/applications/meles-rofi-launcher.desktop
launcher_item_app = /usr/share/applications/thunar.desktop
launcher_item_app = /usr/share/applications/meles-flutbox-terminal.desktop
launcher_item_app = /usr/share/applications/Meles_Merkez.desktop
launcher_item_app = /usr/share/applications/Meles_Ayarlar.desktop

#-------------------------------------
# Clock
#-------------------------------------
time1_format = %H:%M
time2_format = %d %b
time1_timezone =
time2_timezone =
time1_font = Inter Bold 10
time2_font = Inter 8
clock_font_color = #f8fafc 100
clock_padding = 10 0
clock_background_id = 0
clock_tooltip = %A, %d %B %Y — Sağ tık: Görev çubuğu ayarları
clock_tooltip_timezone =
clock_lclick_command =
clock_rclick_command = python3 /usr/local/bin/meles_flutbox_panel_menu.py --settings
clock_mclick_command =
clock_uwheel_command =
clock_dwheel_command =

#-------------------------------------
# Tooltip
#-------------------------------------
tooltip_show_timeout = 0.4
tooltip_hide_timeout = 0.1
tooltip_padding = 8 5
tooltip_background_id = 5
tooltip_font_color = #f1f5f9 100
FLUTTINT_EOF
chmod 0644 config/includes.chroot/usr/share/meles-flutbox/tint2rc

cat << 'ROFITHEME_EOF' > config/includes.chroot/usr/share/meles-flutbox/rofi.rasi
* {
    bg-panel: #0f172ae8;
    bg-entry: #1e293bcc;
    bg-selected: #1e3a5fe6;
    fg-main: #f8fafcff;
    fg-dim: #94a3b8ff;
    accent: #38bdf8ff;
    border-subtle: #334155cc;
    background-color: transparent;
    text-color: @fg-main;
    font: "Inter 11";
    margin: 0;
    padding: 0;
}
window {
    width: 580px;
    border: 1px;
    border-color: #38bdf899;
    border-radius: 18px;
    background-color: @bg-panel;
    padding: 18px;
}
mainbox { children: [inputbar, message, listview]; spacing: 12px; }
inputbar {
    children: [prompt, entry];
    background-color: @bg-entry;
    border: 1px;
    border-color: @border-subtle;
    border-radius: 12px;
    padding: 10px 14px;
    spacing: 10px;
}
prompt { text-color: @accent; font: "Inter Bold 11"; }
entry { placeholder: "Uygulama veya komut ara..."; placeholder-color: @fg-dim; }
listview { lines: 8; columns: 1; spacing: 5px; scrollbar: false; fixed-height: false; }
element {
    children: [element-icon, element-text];
    background-color: transparent;
    padding: 8px 12px;
    border-radius: 11px;
    spacing: 12px;
}
element selected {
    background-color: @bg-selected;
    border: 1px;
    border-color: #38bdf880;
    text-color: @fg-main;
}
element-icon { size: 28px; }
element-text { text-color: inherit; vertical-align: 0.5; }
ROFITHEME_EOF
chmod 0644 config/includes.chroot/usr/share/meles-flutbox/rofi.rasi

cat << 'ROFICONF_EOF' > config/includes.chroot/usr/share/meles-flutbox/rofi-config.rasi
configuration {
    modi: "drun,run,window";
    show-icons: true;
    icon-theme: "Papirus-Dark";
    terminal: "xterm";
    drun-display-format: "{name}";
    display-drun: "Uygulamalar";
    display-run: "Komut";
    display-window: "Pencereler";
}
@theme "/usr/share/meles-flutbox/rofi.rasi"
ROFICONF_EOF
chmod 0644 config/includes.chroot/usr/share/meles-flutbox/rofi-config.rasi

cat << 'FLUTILK_EOF' > config/includes.chroot/usr/local/bin/meles-flutbox-ilk-ayar.sh
#!/bin/bash
# Flutbox oturumu için kullanıcı yapılandırmasını (Fluxbox stili, menü,
# kısayollar, tint2 paneli ve rofi teması) ilk açılışta hazırlar.
[ "${MELES_FLUTBOX_SESSION:-0}" = "1" ] || exit 0

FLAG="$HOME/.config/meles-flutbox-ilk-ayar.done"
DEPLOY_DIR="$HOME/.config/meles-flutbox/deployed"
SRC_DIR="/usr/share/meles-flutbox"
[ -d "$SRC_DIR" ] || exit 0
# Uygulama güncellemelerinden sonra yapılandırmayı tazelemek için kaynak özeti.
SRC_VER="$(cat "$SRC_DIR/style" "$SRC_DIR/menu" "$SRC_DIR/keys" "$SRC_DIR/tint2rc" "$SRC_DIR/rofi.rasi" "$SRC_DIR/rofi-config.rasi" "$SRC_DIR"/pixmaps/*.xpm 2>/dev/null | md5sum | awk '{print $1}')"
if [ -f "$FLAG" ] && [ "$(cat "$FLAG" 2>/dev/null)" = "$SRC_VER" ]; then
    exit 0
fi

mkdir -p "$HOME/.fluxbox" "$HOME/.config/tint2" "$HOME/.config/rofi" "$DEPLOY_DIR"

# Kaynak dosyayı hedefe yerleştirir. Kullanıcı dosyayı İnce Ayar ile
# değiştirdiyse (son yerleştirilen özetten farklıysa) dokunmaz; ilk
# yerleştirmede veya kullanıcı değiştirmediyse güncel varsayılanı yazar.
_flut_deploy() {
    local src="$1" dst="$2" key="$3" rec="$DEPLOY_DIR/${3}.md5" cur
    [ -f "$src" ] || return 0
    if [ -f "$dst" ] && [ -f "$rec" ]; then
        cur="$(md5sum "$dst" 2>/dev/null | awk '{print $1}')"
        if [ "$cur" != "$(cat "$rec" 2>/dev/null)" ]; then
            return 0
        fi
    fi
    cp -f "$src" "$dst" 2>/dev/null || return 0
    md5sum "$src" 2>/dev/null | awk '{print $1}' > "$rec" 2>/dev/null || true
}
_flut_deploy "$SRC_DIR/style" "$HOME/.fluxbox/style" fluxbox_style
_flut_deploy "$SRC_DIR/menu" "$HOME/.fluxbox/menu" fluxbox_menu
_flut_deploy "$SRC_DIR/keys" "$HOME/.fluxbox/keys" fluxbox_keys
_flut_deploy "$SRC_DIR/tint2rc" "$HOME/.config/tint2/meles-flutbox.tint2rc" tint2rc
_flut_deploy "$SRC_DIR/rofi.rasi" "$HOME/.config/rofi/meles-flutbox.rasi" rofi_theme
_flut_deploy "$SRC_DIR/rofi-config.rasi" "$HOME/.config/rofi/config.rasi" rofi_config

INIT="$HOME/.fluxbox/init"
if [ ! -f "$INIT" ]; then
    cat > "$INIT" << INITEOF
session.styleFile: $HOME/.fluxbox/style
session.menuFile: $HOME/.fluxbox/menu
session.keyFile: $HOME/.fluxbox/keys
session.screen0.toolbar.visible: false
session.screen0.workspaces: 1
session.screen0.defaultDeco: NORMAL
session.screen0.fullMaximization: false
session.screen0.maxDisableMove: false
session.screen0.maxDisableResize: false
session.screen0.opaqueMove: true
session.opaqueMove: true
session.screen0.edgeSnapThreshold: 10
session.screen0.focusModel: ClickToFocus
session.screen0.clickRaises: true
session.screen0.focusNewWindows: true
session.screen0.autoRaise: false
session.autoRaiseDelay: 250
session.doubleClickInterval: 250
session.ignoreBorder: false
session.screen0.allowRemoteActions: true
session.screen0.titlebar.left: Stick
session.screen0.titlebar.right: Minimize Maximize Close
session.screen0.tabs.usePixmap: false
session.screen0.tabs.intitlebar: true
session.screen0.windowPlacement: RowSmartPlacement
session.screen0.slit.autoHide: true
session.configVersion: 13
INITEOF
else
    # Eski sürümde yazılan geçersiz ClickFocus değerini düzelt; pencere
    # taşımayı garanti eden anahtarları yoksa ekle; diğer tercihleri koru.
    if grep -q '^session\.screen0\.focusModel: ClickFocus$' "$INIT" 2>/dev/null; then
        sed -i 's/^session\.screen0\.focusModel: ClickFocus$/session.screen0.focusModel: ClickToFocus/' "$INIT" 2>/dev/null || true
    fi
    _ensure_init() {
        local k="$1" v="$2"
        grep -q "^${k}:" "$INIT" 2>/dev/null || printf '%s: %s\n' "$k" "$v" >> "$INIT" 2>/dev/null || true
    }
    _ensure_init session.autoRaiseDelay 250
    _ensure_init session.screen0.allowRemoteActions true
    _ensure_init session.opaqueMove true
    _ensure_init session.screen0.maxDisableMove false
    _ensure_init session.screen0.maxDisableResize false
    _ensure_init session.screen0.clickRaises true
    _ensure_init session.screen0.edgeSnapThreshold 10
    _ensure_init session.ignoreBorder false
    _ensure_init session.screen0.titlebar.left Stick
    _ensure_init session.screen0.titlebar.right "Minimize Maximize Close"
    # Büyütülen pencerelerin tint2 görev çubuğunu örtmemesi için varsayılan düzeltme.
    sed -i 's/^session\.screen0\.fullMaximization: true$/session.screen0.fullMaximization: false/' "$INIT" 2>/dev/null || true
fi
chmod 0644 "$HOME/.fluxbox/style" "$HOME/.fluxbox/menu" "$HOME/.fluxbox/keys" "$HOME/.fluxbox/init" 2>/dev/null || true

# Masaüstü simgeleri ve duvar kâğıdı (xfdesktop) ilk kurulum ayarları.
# -n yalnızca özellik yoksa oluşturur; kullanıcının sonradan yaptığı
# Meles İnce Ayar tercihleri sonraki açılışlarda korunur.
if [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ] && command -v xfconf-query >/dev/null 2>&1; then
    xfconf-query -c xfdesktop -p /desktop-icons/icon-size -n -t uint -s 32 >/dev/null 2>&1 || true
    xfconf-query -c xfdesktop -p /desktop-icons/use-custom-font-size -n -t bool -s true >/dev/null 2>&1 || true
    xfconf-query -c xfdesktop -p /desktop-icons/font-size -n -t double -s 9 >/dev/null 2>&1 || true

    WP="/usr/share/backgrounds/meles/arkaplan5.png"
    if [ -f "$WP" ]; then
        _xf_wp() {
            xfconf-query -c xfce4-desktop -p "$1" -n -t string -s "$WP" >/dev/null 2>&1 || \
                xfconf-query -c xfce4-desktop -p "$1" -s "$WP" >/dev/null 2>&1 || true
        }
        _xf_stil() {
            xfconf-query -c xfce4-desktop -p "$1" -n -t int -s 5 >/dev/null 2>&1 || \
                xfconf-query -c xfce4-desktop -p "$1" -s 5 >/dev/null 2>&1 || true
        }
        xfconf-query -c xfce4-desktop -p /backdrop/single-workspace-mode -n -t bool -s true >/dev/null 2>&1 || true
        _xf_wp /backdrop/screen0/monitorscreen/workspace0/last-image
        _xf_stil /backdrop/screen0/monitorscreen/workspace0/image-style
        if command -v xrandr >/dev/null 2>&1 && [ -n "${DISPLAY:-}" ]; then
            for _out in $(xrandr --query 2>/dev/null | awk '/ connected/{print $1}'); do
                _xf_wp "/backdrop/screen0/monitor${_out}/workspace0/last-image"
                _xf_stil "/backdrop/screen0/monitor${_out}/workspace0/image-style"
            done
        fi
        for _prop in $(xfconf-query -c xfce4-desktop -l 2>/dev/null | grep 'last-image$' || true); do
            _xf_wp "$_prop"
        done
        for _prop in $(xfconf-query -c xfce4-desktop -l 2>/dev/null | grep 'image-style$' || true); do
            _xf_stil "$_prop"
        done
    fi
fi

mkdir -p "$(dirname "$FLAG")"
printf '%s\n' "$SRC_VER" > "$FLAG"
exit 0
FLUTILK_EOF
chmod 0755 config/includes.chroot/usr/local/bin/meles-flutbox-ilk-ayar.sh

cat << 'FLUTOTURUM_EOF' > config/includes.chroot/usr/local/bin/meles-flutbox-oturum.sh
#!/bin/bash
# Flutbox (Ultra Hafif) X11 oturum başlatıcısı.
# Fluxbox pencere yöneticisi + xcompmgr kompozitör + yumuşak köşeli tint2 + rofi + xterm.
export MELES_FLUTBOX_SESSION=1
export XDG_CURRENT_DESKTOP=Flutbox
export XDG_SESSION_DESKTOP=flutbox
export DESKTOP_SESSION=flutbox
export XDG_SESSION_TYPE=x11
export GTK_THEME="${GTK_THEME:-Arc-Dark}"
export QT_STYLE_OVERRIDE="${QT_STYLE_OVERRIDE:-Fusion}"

# D-Bus oturum veriyolu yoksa xfconf/xfdesktop için başlat.
if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ] && command -v dbus-launch >/dev/null 2>&1; then
    eval "$(dbus-launch --sh-syntax --exit-with-session 2>/dev/null)" || true
fi
export DBUS_SESSION_BUS_ADDRESS

if [ -x /usr/local/bin/meles-flutbox-ilk-ayar.sh ]; then
    /usr/local/bin/meles-flutbox-ilk-ayar.sh >/dev/null 2>&1 || true
fi

# Hafif pencere kompozitörü (~10 MB RAM): yuvarlatılmış yarı saydam tint2
# köşeleri ve yumuşak pencere gölgeleri. tint2'den önce başlatılır ki ARGB
# görselini algılayıp köşeleri siyah yerine gerçekten şeffaf çizsin.
COMP_PID=""
if command -v xcompmgr >/dev/null 2>&1 && ! pgrep -u "$USER" -x xcompmgr >/dev/null 2>&1; then
    xcompmgr -c -C -t-5 -l-5 -r5 -o.40 >/dev/null 2>&1 &
    COMP_PID=$!
    sleep 0.35
fi

# Hızlı ilk duvar kâğıdı (xfdesktop hazır olana kadar siyah ekranı önler).
if command -v feh >/dev/null 2>&1 && [ -f /usr/share/backgrounds/meles/arkaplan5.png ]; then
    feh --no-fehbg --bg-fill /usr/share/backgrounds/meles/arkaplan5.png >/dev/null 2>&1 &
fi

# Yetki istemleri için hafif polkit ajanı (varsa).
for _polkit in /usr/lib/policykit-1-gnome/polkit-gnome-authentication-agent-1 \
               /usr/libexec/polkit-gnome-authentication-agent-1; do
    if [ -x "$_polkit" ] && ! pgrep -f "$(basename "$_polkit")" >/dev/null 2>&1; then
        "$_polkit" >/dev/null 2>&1 &
        break
    fi
done

# Ultra hafif alt panel: tint2. Fluxbox'dan önce başlar; böylece pencere
# yöneticisi çalışma alanını panel payıyla birlikte hesaplar.
TINT_PID=""
TINT_RC="$HOME/.config/tint2/meles-flutbox.tint2rc"
if command -v tint2 >/dev/null 2>&1 && [ -f "$TINT_RC" ] && ! pgrep -u "$USER" -x tint2 >/dev/null 2>&1; then
    tint2 -c "$TINT_RC" >/dev/null 2>&1 &
    TINT_PID=$!
    sleep 0.25
fi

if command -v fluxbox >/dev/null 2>&1; then
    fluxbox >/dev/null 2>&1 &
    FB_PID=$!
    XD_PID=""
    # Meles İnce Ayar ile kaydedilen fare/touchpad, güç ve özel oturum
    # ayarlarını her oturum açılışında yeniden uygula.
    for _hook in "$HOME/.config/meles-flutbox/oturum-baslat.sh" \
                 "$HOME/.config/meles-flutbox/giris-ayarlari.sh" \
                 "$HOME/.config/meles-flutbox/guc-ayarlari.sh"; do
        if [ -f "$_hook" ]; then
            ( sleep 0.4; bash "$_hook" >/dev/null 2>&1 ) &
        fi
    done
    # Fluxbox ve tint2 çalışma alanı (panel payı) hazır olduktan sonra
    # xfdesktop masaüstü simgelerini ve duvar kâğıdını çizer.
    if command -v xfdesktop >/dev/null 2>&1; then
        sleep 0.8
        xfdesktop --disable-wm-check >/dev/null 2>&1 &
        XD_PID=$!
    fi
    wait "$FB_PID"
    [ -n "$XD_PID" ] && kill "$XD_PID" 2>/dev/null || true
    [ -n "$TINT_PID" ] && kill "$TINT_PID" 2>/dev/null || true
    [ -n "$COMP_PID" ] && kill "$COMP_PID" 2>/dev/null || true
    exit 0
fi

if command -v yad >/dev/null 2>&1; then
    yad --error --title="Flutbox" --center \
        --text="Fluxbox pencere yöneticisi bulunamadı.\n\nLütfen fluxbox paketinin kurulu olduğunu doğrulayın."
fi
exit 1
FLUTOTURUM_EOF
chmod 0755 config/includes.chroot/usr/local/bin/meles-flutbox-oturum.sh

# ==============================================================================
# MASAÜSTÜNE GÖRE ÇALIŞAN ORTAK UYUMLULUK KATMANI (GNOME + XFCE + KDE)
# ==============================================================================
UNIFIED_WRAPPERS="gnome-terminal gnome-system-monitor gnome-software gnome-screenshot gedit eog nautilus"
mkdir -p config/includes.chroot/usr/local/bin

cat << 'WRAPEOF' > config/includes.chroot/usr/local/bin/gnome-terminal
#!/bin/bash
case "${XDG_CURRENT_DESKTOP:-}" in
    *KDE*)
        args=()
        for arg in "$@"; do
            case "$arg" in
                --) args+=("-e") ;;
                --working-directory=*) args+=("--workdir" "${arg#*=}") ;;
                --working-directory) args+=("--workdir") ;;
                *) args+=("$arg") ;;
            esac
        done
        if [ ${#args[@]} -eq 2 ] && [ "${args[0]}" = "--workdir" ]; then
            exec konsole --workdir "${args[1]}"
        fi
        exec konsole "${args[@]}"
        ;;
    *XFCE*)
        args=()
        for arg in "$@"; do
            case "$arg" in
                --) args+=("-e") ;;
                --working-directory=*) args+=("--working-directory=${arg#*=}") ;;
                *) args+=("$arg") ;;
            esac
        done
        exec xfce4-terminal "${args[@]}"
        ;;
    *Flutbox*|*FLUTBOX*)
        args=()
        for arg in "$@"; do
            case "$arg" in
                --) args+=("-e") ;;
                --working-directory=*)
                    args+=("-e" "bash" "-lc" "cd '${arg#*=}' && exec bash") ;;
                --working-directory|--title|--geometry) ;;
                --title=*|--geometry=*) ;;
                *) args+=("$arg") ;;
            esac
        done
        if [ ${#args[@]} -gt 0 ]; then
            exec xterm -fa 'DejaVu Sans Mono' -fs 10 -bg '#0b1020' -fg '#e2e8f0' \
                -T 'Meles Terminal' "${args[@]}"
        fi
        exec xterm -fa 'DejaVu Sans Mono' -fs 10 -bg '#0b1020' -fg '#e2e8f0' \
            -T 'Meles Terminal'
        ;;
    *)
        if [ -x /usr/bin/gnome-terminal ]; then
            exec /usr/bin/gnome-terminal "$@"
        fi
        exec /usr/bin/gnome-terminal.wrapper "$@"
        ;;
esac
WRAPEOF

cat << 'WRAPEOF' > config/includes.chroot/usr/local/bin/gnome-system-monitor
#!/bin/bash
# Tek görev yöneticisi: tüm masaüstlerinde Meles Görev Yöneticisi'ne yönlendir.
if [ -x /usr/local/bin/meles-tasking ]; then
    exec /usr/local/bin/meles-tasking "$@"
fi
case "${XDG_CURRENT_DESKTOP:-}" in
    *KDE*) exec plasma-systemmonitor "$@" ;;
    *XFCE*) exec xfce4-taskmanager "$@" ;;
    *) exec /usr/bin/gnome-system-monitor "$@" ;;
esac
WRAPEOF

cat << 'WRAPEOF' > config/includes.chroot/usr/local/bin/gnome-software
#!/bin/bash
# GNOME Software canli sistemde kurulu gelmez; KDE'de Discover, diger masaustlerinde
# hafif Meles Paket Kurma ve Guncelleme Merkezi kullanilir.
case "${XDG_CURRENT_DESKTOP:-}" in
    *KDE*)
        if command -v plasma-discover >/dev/null 2>&1; then
            for arg in "$@"; do
                case "$arg" in
                    --search=*) exec plasma-discover --search "${arg#*=}" ;;
                esac
            done
            exec plasma-discover "$@"
        fi
        ;;
esac
exec /usr/local/bin/meles-guncelleme-merkezi "$@"
WRAPEOF

cat << 'WRAPEOF' > config/includes.chroot/usr/local/bin/gnome-screenshot
#!/bin/bash
case "${XDG_CURRENT_DESKTOP:-}" in
    *KDE*) exec spectacle -r "$@" ;;
    *XFCE*) exec xfce4-screenshooter -r "$@" ;;
    *) exec /usr/bin/gnome-screenshot "$@" ;;
esac
WRAPEOF

cat << 'WRAPEOF' > config/includes.chroot/usr/local/bin/gedit
#!/bin/bash
# gedit is not installed in the minimal live image; use the desktop's editor.
case "${XDG_CURRENT_DESKTOP:-}" in
    *KDE*) exec kate "$@" ;;
    *XFCE*) exec mousepad "$@" ;;
    *)
        if [ -x /usr/bin/gedit ]; then
            exec /usr/bin/gedit "$@"
        fi
        exec mousepad "$@"
        ;;
esac
WRAPEOF

cat << 'WRAPEOF' > config/includes.chroot/usr/local/bin/eog
#!/bin/bash
# eog is not installed in the minimal live image; use the desktop's viewer.
case "${XDG_CURRENT_DESKTOP:-}" in
    *KDE*)
        if command -v gwenview >/dev/null 2>&1; then
            exec gwenview "$@"
        fi
        exec ristretto "$@"
        ;;
    *XFCE*) exec ristretto "$@" ;;
    *)
        if [ -x /usr/bin/eog ]; then
            exec /usr/bin/eog "$@"
        fi
        exec ristretto "$@"
        ;;
esac
WRAPEOF

cat << 'WRAPEOF' > config/includes.chroot/usr/local/bin/nautilus
#!/bin/bash
case "${XDG_CURRENT_DESKTOP:-}" in
    *KDE*) exec dolphin "$@" ;;
    *XFCE*) exec thunar "$@" ;;
    *) exec /usr/bin/nautilus "$@" ;;
esac
WRAPEOF

chmod 0755 \
    config/includes.chroot/usr/local/bin/gnome-terminal \
    config/includes.chroot/usr/local/bin/gnome-system-monitor \
    config/includes.chroot/usr/local/bin/gnome-software \
    config/includes.chroot/usr/local/bin/gnome-screenshot \
    config/includes.chroot/usr/local/bin/gedit \
    config/includes.chroot/usr/local/bin/eog \
    config/includes.chroot/usr/local/bin/nautilus

# ==============================================================================
# GNOME SHELL VE MASAÜSTÜ ARAYÜZÜ TAM KARELEŞTİRME - GNOME GÖRÜNÜMÜ
# ==============================================================================
cat << 'SHELLCSSEOF' >> config/includes.chroot/usr/share/gnome-shell/theme/gnome-shell.css
* {
    border-radius: 0px !important;
}

#panel,
.panel-button,
.popup-menu-content,
.popup-menu-item,
.modal-dialog,
.message-dialog,
.notification-banner,
#notification-banner,
.message-tray,
.osd-window,
.switcher-list,
.search-entry,
.candidate-popup-box,
.app-folder-dialog,
#ArcMenu_MenuBox,
.arc-menu,
.arc-menu-container {
    border-radius: 0px !important;
    box-shadow: none !important;
}

#notification-banner, .notification-banner, .modal-dialog {
    background-color: #0b0f19 !important;
    border: 1px solid #38bdf8 !important;
}
SHELLCSSEOF

if [ -f config/includes.chroot/etc/environment ]; then
    sed -i '/^GTK_THEME=/d' config/includes.chroot/etc/environment
    if [ ! -s config/includes.chroot/etc/environment ]; then
        rm -f config/includes.chroot/etc/environment
    fi
fi

# ==============================================================================
# TERMİNAL ZİFİRİ SİYAH DCONF SİSTEM PROFİLİ - GNOME GÖRÜNÜMÜ
# ==============================================================================
cat << 'DCONFEOF' > config/includes.chroot/etc/dconf/profile/user
user-db:user
system-db:local
DCONFEOF

cat << 'DCONFEOF' > config/includes.chroot/etc/dconf/db/local.d/01-terminal
[org/gnome/terminal/legacy/profiles:]
default='b1dcc9dd-5262-4d8d-a863-c897e6d979b9'
list=['b1dcc9dd-5262-4d8d-a863-c897e6d979b9']

[org/gnome/terminal/legacy/profiles:/:b1dcc9dd-5262-4d8d-a863-c897e6d979b9]
visible-name='Meles Titanium'
use-theme-colors=false
background-color='#000000'
foreground-color='#38bdf8'
bold-color-same-as-fg=true
use-system-font=false
font='JetBrains Mono 11'
cell-width-scale=1.0
cell-height-scale=1.0
DCONFEOF

# ==============================================================================
# CANLI OTURUMDA SIYAH TERMİNAL, PANEL MÜHRÜ VE BİLDİRİM KİLİDİ
# ==============================================================================
rm -f config/includes.chroot/usr/local/bin/meles-init-theme.sh
rm -f config/includes.chroot/etc/xdg/autostart/meles-theme-lock.desktop

# ==============================================================================
# TÜM PAKETLERDEN SONRA ÇALIŞAN FİNAL DERLEME KANCASI (99) - GNOME GÖRÜNÜMÜ
# ==============================================================================
cat << 'HOOKEOF' > config/hooks/normal/99-finalize-meles-schemas.hook.chroot
#!/bin/sh
echo "[HOOK-99] Eklentiler kuruldu, GSettings ve DConf veritabanları son kez mühürleniyor..."
glib-compile-schemas /usr/share/glib-2.0/schemas/ || true
dconf update || true
HOOKEOF
chmod +x config/hooks/normal/99-finalize-meles-schemas.hook.chroot

# ==============================================================================
# DEBIAN DUVAR KAĞITLARINI SİLME VE XML KAYDEDİCİSİ
# ==============================================================================
cat << 'HOOKEOF' > config/hooks/normal/12-remove-debian-wallpapers.hook.chroot
#!/bin/sh
echo "[HOOK] Orijinal Debian arka planlari siliniyor..."
rm -rf /usr/share/backgrounds/gnome/* 2>/dev/null || true
rm -rf /usr/share/backgrounds/debian/* 2>/dev/null || true
rm -f /usr/share/gnome-background-properties/debian*.xml 2>/dev/null || true
rm -f /usr/share/gnome-background-properties/adwaita*.xml 2>/dev/null || true
HOOKEOF
chmod +x config/hooks/normal/12-remove-debian-wallpapers.hook.chroot

cat << 'XMLEOF' > config/includes.chroot/usr/share/gnome-background-properties/meles-wallpapers.xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE wallpapers SYSTEM "gnome-wp-list.dtd">
<wallpapers>
  <wallpaper deleted="false">
    <name>Meles Arkaplan 4</name>
    <filename>/usr/share/backgrounds/meles/arkaplan4.png</filename>
    <options>zoom</options>
  </wallpaper>
  <wallpaper deleted="false">
    <name>Meles Arkaplan 1</name>
    <filename>/usr/share/backgrounds/meles/converted_arkaplan1.png</filename>
    <options>zoom</options>
  </wallpaper>
  <wallpaper deleted="false">
    <name>Meles Arkaplan 2</name>
    <filename>/usr/share/backgrounds/meles/converted_arkaplan2.png</filename>
    <options>zoom</options>
  </wallpaper>
  <wallpaper deleted="false">
    <name>Meles Arkaplan 3</name>
    <filename>/usr/share/backgrounds/meles/converted_arkaplan3.png</filename>
    <options>zoom</options>
  </wallpaper>
  <wallpaper deleted="false">
    <name>Meles Arkaplan 5</name>
    <filename>/usr/share/backgrounds/meles/arkaplan5.png</filename>
    <options>zoom</options>
  </wallpaper>
</wallpapers>
XMLEOF

# ==============================================================================
# ÖZEL YAMA 1: DEBIAN İSİMLERİNİ SİLME & HOSTNAME demo YAPMA (meles@demo)
# ==============================================================================
cat << 'HOOKEOF' > config/hooks/normal/10-remove-debian.hook.chroot
#!/bin/sh
echo "[HOOK] Matrix'teki tum Debian isimleri Meles OS, hostname ise demo yapiliyor..."

# Hostname ayarı -> meles@demo
echo "demo" > /etc/hostname
sed -i 's/debian/demo/g' /etc/hosts 2>/dev/null || true
if ! grep -q "demo" /etc/hosts; then
    echo "127.0.1.1 demo" >> /etc/hosts
fi

if [ -f /etc/os-release ]; then
    sed -i 's/Debian GNU\/Linux/Meles OS/g' /etc/os-release
    sed -i 's/Debian/Meles/g' /etc/os-release
    sed -i 's/debian/meles/g' /etc/os-release
    cp /etc/os-release /usr/lib/os-release 2>/dev/null || true
fi

mkdir -p /etc/default
touch /etc/default/grub
sed -i \
    -e '/^GRUB_DEFAULT=/d' \
    -e '/^GRUB_DISTRIBUTOR=/d' \
    -e '/^GRUB_BACKGROUND=/d' \
    -e '/^GRUB_THEME=/d' \
    -e '/^GRUB_TIMEOUT_STYLE=/d' \
    -e '/^GRUB_TIMEOUT=/d' \
    -e '/^GRUB_GFXMODE=/d' \
    -e '/^GRUB_GFXPAYLOAD_LINUX=/d' \
    -e '/^GRUB_CMDLINE_LINUX_DEFAULT=/d' \
    -e '/^GRUB_CMDLINE_LINUX=/d' \
    /etc/default/grub
cat >> /etc/default/grub << 'GRUB_INSTALL_EOF'
GRUB_DEFAULT=0
GRUB_DISTRIBUTOR="Meles OS"
GRUB_THEME="/usr/share/grub/themes/meles/theme.txt"
GRUB_TIMEOUT_STYLE=menu
GRUB_TIMEOUT=10
GRUB_GFXMODE=auto
GRUB_GFXPAYLOAD_LINUX=keep
GRUB_CMDLINE_LINUX_DEFAULT="quiet splash loglevel=3 systemd.show_status=false rd.systemd.show_status=false vt.global_cursor_default=0 panic=10"
GRUB_CMDLINE_LINUX=""
GRUB_INSTALL_EOF

rm -f /usr/share/images/desktop-base/desktop-grub.png 2>/dev/null || true
rm -f /usr/share/desktop-base/active-theme/login/background 2>/dev/null || true
rm -f /usr/share/desktop-base/active-theme/grub/grub-4x3.png 2>/dev/null || true
rm -f /usr/share/desktop-base/active-theme/grub/grub-16x9.png 2>/dev/null || true
find /usr/share/desktop-base -name "*debian*" -delete 2>/dev/null || true
find /usr/share/icons -name "*debian-swirl*" -delete 2>/dev/null || true

mkdir -p /usr/share/images/desktop-base/
cp /usr/share/icons/meleslogo.png /usr/share/images/desktop-base/desktop-grub.png 2>/dev/null || true
if [ -f /usr/share/icons/meleslogo.png ]; then
    install -D -m 0644 /usr/share/icons/meleslogo.png \
        /usr/share/pixmaps/faces/meles.png
    find /usr/share/gnome-shell/theme /usr/share/pixmaps \
        -type f \( -iname 'debian-logo.png' -o -iname 'debian-swirl.png' \) \
        -exec cp /usr/share/icons/meleslogo.png '{}' \; 2>/dev/null || true
fi

# Debian / Calamares "Install Debian" masaüstü simgelerini her yerden kaldır.
for masaustu in /usr/share/applications /etc/skel/Desktop /etc/skel/Masaüstü \
    /home/*/Desktop /home/*/Masaüstü; do
    [ -d "$masaustu" ] || continue
    rm -f "$masaustu/debian-installer-launcher.desktop" \
          "$masaustu/install-debian.desktop" \
          "$masaustu/calamares-install-debian.desktop" \
          "$masaustu/calamares.desktop" 2>/dev/null || true
    find "$masaustu" -maxdepth 1 -type f \
        \( -iname '*debian*install*' -o -iname 'install-debian*' \) \
        -delete 2>/dev/null || true
done
find /usr/share/applications -maxdepth 1 -type f \
    \( -iname '*debian*install*' -o -iname 'install-debian*' \) \
    -delete 2>/dev/null || true
HOOKEOF
chmod +x config/hooks/normal/10-remove-debian.hook.chroot

# ==============================================================================
# KURULU SİSTEM İÇİN GRUB KURTARMA MENÜSÜ
# ==============================================================================
cat << 'HOOKEOF' > config/hooks/normal/15-meles-recovery-grub.hook.chroot
#!/bin/sh
# update-grub çalıştığında "Meles Ayarlar ve Kurtarma Menüsü" girdisini üretir.
cat > /etc/grub.d/40_meles_recovery << 'GRUBREC_EOF'
#!/bin/sh
set -e
[ -d /boot ] || exit 0
kernel=$(ls -1 /boot/vmlinuz-* 2>/dev/null | sort -V | tail -n 1)
[ -n "$kernel" ] || exit 0
kver=${kernel#/boot/vmlinuz-}
root_uuid=""
# Önce hedef sistemin /etc/fstab dosyasındaki kök UUID'si kullanılır; chroot
# içinde findmnt canlı ortamın kökünü döndürebilir.
if [ -f /etc/fstab ]; then
    root_uuid=$(awk '$2 == "/" { print $1 }' /etc/fstab |
        sed -n 's/^UUID=//p' | head -n 1)
fi
if [ -z "$root_uuid" ] && command -v findmnt >/dev/null 2>&1; then
    root_dev=$(findmnt -n -o SOURCE / 2>/dev/null || true)
    if [ -n "$root_dev" ]; then
        root_uuid=$(blkid -s UUID -o value "$root_dev" 2>/dev/null || true)
    fi
fi
[ -n "$root_uuid" ] || exit 0
cat << EOF
menuentry 'Meles Ayarlar ve Kurtarma Menüsü' --class meles --class gnu-linux {
    load_video
    insmod gzio
    insmod part_gpt
    insmod ext2
    search --no-floppy --fs-uuid --set=root $root_uuid
    linux /boot/vmlinuz-$kver root=UUID=$root_uuid ro quiet splash loglevel=3 panic=10 panic_print=0x3f meles_mode=recovery systemd.unit=multi-user.target systemd.mask=getty@tty1.service
    initrd /boot/initrd.img-$kver
}
EOF
GRUBREC_EOF
chmod +x /etc/grub.d/40_meles_recovery
HOOKEOF
chmod +x config/hooks/normal/15-meles-recovery-grub.hook.chroot

# ==============================================================================
# DİNAMİK DOSYA AKTARIMI: DUVAR KAĞITLARI, LOGOLAR VE SCRIPT'LER
# ==============================================================================
for WP in arkaplan4.png converted_arkaplan1.png converted_arkaplan2.png converted_arkaplan3.png arkaplan5.png; do
    if [ -f "$WORKSPACE_DIR/arkaplanlar/$WP" ]; then
        cp "$WORKSPACE_DIR/arkaplanlar/$WP" "config/includes.chroot/usr/share/backgrounds/meles/$WP"
    fi
done
rm -f config/includes.chroot/usr/local/bin/melesbrowser.py

if [ -f "$WORKSPACE_DIR/meleslogo.svg" ]; then
    cp "$WORKSPACE_DIR/meleslogo.svg" "config/includes.chroot/usr/share/icons/meleslogo.svg"
fi

GRUB_BG="config/includes.chroot/usr/share/grub/themes/meles/background.png"
if [ -f "$WORKSPACE_DIR/meleslogo.png" ]; then
    cp "$WORKSPACE_DIR/meleslogo.png" "config/includes.chroot/usr/share/icons/meleslogo.png"
    cp "$WORKSPACE_DIR/meleslogo.png" "config/includes.chroot/etc/skel/.face"
    cp "$WORKSPACE_DIR/meleslogo.png" "config/includes.chroot/etc/skel/.face.icon"
    convert -size 1920x1080 xc:'#050a14' -sparse-color Barycentric '0,0 #050a14 0,1079 #0d2036' \
        -fill 'rgba(56,189,248,0.09)' -draw 'circle 960,360 960,780' \
        -fill 'rgba(5,10,20,0.50)' -stroke 'rgba(56,189,248,0.45)' -strokewidth 2 \
        -draw 'roundrectangle 430,330 1490,990 28,28' \
        \( "$WORKSPACE_DIR/meleslogo.png" -trim +repage -resize 190x190 \) \
        -gravity North -geometry +0+78 -composite \
        -font DejaVu-Sans-Bold -pointsize 62 -fill '#f8fafc' \
        -gravity North -annotate +0+285 "MELES OS" \
        -font DejaVu-Sans -pointsize 24 -fill '#93c5fd' \
        -gravity North -annotate +0+355 "SISTEM BASLATMA" \
        -type TrueColor -depth 8 "PNG24:$GRUB_BG"
else
    convert -size 1920x1080 xc:'#050a14' -sparse-color Barycentric '0,0 #050a14 0,1079 #0d2036' \
        -fill 'rgba(5,10,20,0.50)' -stroke 'rgba(56,189,248,0.45)' -strokewidth 2 \
        -draw 'roundrectangle 430,330 1490,990 28,28' \
        -type TrueColor -depth 8 "PNG24:$GRUB_BG"
fi

# SCP-173 Easter Egg Görselini sisteme gömme
if [ -f "$WORKSPACE_DIR/eastreggphoto.png" ]; then
    mkdir -p config/includes.chroot/usr/share/meles-eggs
    cp "$WORKSPACE_DIR/eastreggphoto.png" "config/includes.chroot/usr/share/meles-eggs/eastreggphoto.png"
fi

# GÖREV ÇUBUĞU VE MELES_GORUNUM KLASÖRÜNÜ ISO İÇİNE GÖMME
if [ -d "$WORKSPACE_DIR/meles_gorunum" ]; then
    mkdir -p config/includes.chroot/usr/local/share/meles_gorunum
    cp -r "$WORKSPACE_DIR/meles_gorunum/"* config/includes.chroot/usr/local/share/meles_gorunum/
    chmod +x config/includes.chroot/usr/local/share/meles_gorunum/*.sh 2>/dev/null || true
    echo ">>> [ZIRH BAŞARILI] Arayüz motoru ISO sistemine kalıcı olarak mühürlendi!"
fi

# Çalışma alanındaki en taze sistem dosyalarını kopyalama
FILES=("meles-hizli-yukleyici.sh" "meles_gorunum_insaa.sh")
rm -f config/includes.chroot/usr/local/bin/meles-oyun-modu.sh \
      config/includes.chroot/usr/local/bin/meleskurulum.sh \
      config/includes.chroot/usr/local/bin/meles_kurulum.py \
      config/includes.chroot/usr/local/bin/birlesmis_kurulum.sh \
      config/includes.chroot/usr/local/bin/birlesik_kurulum.sh
for FILE in "${FILES[@]}"; do
    if [ -f "$WORKSPACE_DIR/$FILE" ]; then
        cp "$WORKSPACE_DIR/$FILE" "config/includes.chroot/usr/local/bin/$FILE"
        chmod +x "config/includes.chroot/usr/local/bin/$FILE"
        echo ">>> $FILE workspace'ten başarıyla çekildi ve sisteme işlendi!"
    fi
done

# ==============================================================================
# GİZLİ TERMİNAL KOMUTLARI VE EASTER EGGS (-j scp173 dahil)
# ==============================================================================
cat << 'HOOKEOF' > config/hooks/normal/11-meles-terminal-mods.hook.chroot
#!/bin/sh
echo "[HOOK] Meles Terminal ve Easter Egg modülleri yükleniyor..."
# Ek paket kurulmaz; opsiyonel uygulamalar kurulumda kullanici secimine birakilir.

mkdir -p /usr/share/meles-eggs

cat << 'ASCIIEOF' > /usr/share/meles-eggs/meles_ascii.txt
███╗   ███╗███████╗██╗     ███████╗███████╗
████╗ ████║██╔════╝██║     ██╔════╝██╔════╝
██╔████╔██║█████╗  ██║     █████╗  ███████╗
██║╚██╔╝██║██╔══╝  ██║     ██╔══╝  ╚════██║
██║ ╚═╝ ██║███████╗███████╗███████╗███████║
╚═╝     ╚═╝╚══════╝╚══════╝╚══════╝╚══════╝
ASCIIEOF

cat << 'BASHRC_EOF' >> /etc/bash.bashrc
# Meles terminal ve easter egg modülleri; masaüstünü kapatan eski komutlar
# kaldırıldı.
BASHRC_EOF
HOOKEOF
chmod +x config/hooks/normal/11-meles-terminal-mods.hook.chroot

# ==============================================================================
# İLK BOOT: GRUB MENÜ GECİKMESİ (İLK AÇILIŞTA 10 SN, SONRA OTOMATİK 5 SN)
# ==============================================================================
cat << 'HOOKEOF' > config/hooks/normal/14-meles-first-boot-grub.hook.chroot
#!/bin/sh
cat > /etc/systemd/system/meles-first-boot-grub.service << 'SVC_EOF'
[Unit]
Description=Meles OS ilk acilis GRUB gecikmesini sifirla
ConditionPathExists=/etc/default/grub

[Service]
Type=oneshot
ExecStart=/usr/local/bin/meles-first-boot-grub.sh

[Install]
WantedBy=multi-user.target
SVC_EOF

cat > /usr/local/bin/meles-first-boot-grub.sh << 'SCRIPT_EOF'
#!/bin/bash
# İlk açılıştan sonra GRUB menü süresini 5 saniyeye düşür ve bu servisi kapat.
if grep -q '^GRUB_DISABLE_OS_PROBER=false' /etc/default/grub 2>/dev/null; then
    sed -i 's/^GRUB_TIMEOUT=.*/GRUB_TIMEOUT=10/' /etc/default/grub 2>/dev/null || true
else
    sed -i 's/^GRUB_TIMEOUT=.*/GRUB_TIMEOUT=5/' /etc/default/grub 2>/dev/null || true
fi
if command -v update-grub >/dev/null 2>&1; then
    update-grub >/dev/null 2>&1 || true
fi
systemctl disable meles-first-boot-grub.service >/dev/null 2>&1 || true
rm -f /etc/systemd/system/meles-first-boot-grub.service
rm -f /usr/local/bin/meles-first-boot-grub.sh
systemctl daemon-reload >/dev/null 2>&1 || true
SCRIPT_EOF
chmod +x /usr/local/bin/meles-first-boot-grub.sh
systemctl enable meles-first-boot-grub.service || true
HOOKEOF
chmod +x config/hooks/normal/14-meles-first-boot-grub.hook.chroot

echo ">>> [MODÜL 3] Titanium Arayüz Motoru Başarıyla Mühürlendi!"
