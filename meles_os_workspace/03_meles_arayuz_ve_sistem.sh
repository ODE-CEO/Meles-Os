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

MELES_MASAUSTU="${MELES_MASAUSTU:-gnome}"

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
desktop-image: "background.png"
title-text: "MELES OS | KURULU SISTEM"
title-color: "#ffffff"

+ boot_menu {
    left = 10%
    top = 24%
    width = 80%
    height = 68%
    item_color = "#c8c8c8"
    selected_item_color = "#ffffff"
    selected_item_pixmap = "selected.png"
    item_height = 42
    item_padding = 8
    item_spacing = 4
    scrollbar = false
}
GRUB_THEME_EOF

convert -size 960x48 xc:'#262626' -stroke '#ffffff' -strokewidth 1 \
    -fill none -draw 'roundrectangle 0,0 959,47 10,10' \
    -type TrueColorMatte -depth 8 \
    PNG32:config/includes.chroot/usr/share/grub/themes/meles/selected.png

# ==============================================================================
# SAĞ ALTTAN ANİMASYONLU BİLDİRİM MOTORU (GNOME EXTENSION - GNOME GÖRÜNÜMÜ)
# ==============================================================================
if [ "$MELES_MASAUSTU" != "gnome" ]; then
    rm -rf config/includes.chroot/usr/share/gnome-shell/extensions/meles-notifications@melesos \
           config/includes.chroot/usr/share/gnome-shell/extensions/meles-resource-glass@melesos
else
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
fi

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
if [ "$MELES_MASAUSTU" = "kde" ]; then
cat << 'HOOKEOF' > config/hooks/normal/08-install-ui-deps.hook.chroot
#!/bin/sh
echo "[HOOK] Meles KDE Plasma arayuzu ve tema motoru hazirlaniyor..."
apt-get update -qq || true
apt-get install -y kde-config-gtk-style yad jq wmctrl xdotool plasma-nm dconf-cli unzip wget fonts-inter fonts-jetbrains-mono || true

# Meles Dark renk semasi (BreezeDark tabanli, Meles mavisi vurgulu)
mkdir -p /usr/share/color-schemes
if [ -f /usr/share/color-schemes/BreezeDark.colors ]; then
    sed -e 's/^Name=.*/Name=Meles Dark/' \
        -e 's/^ColorScheme=.*/ColorScheme=MelesDark/' \
        -e 's/61,174,233/56,189,248/g' \
        -e 's/29,153,243/14,116,144/g' \
        /usr/share/color-schemes/BreezeDark.colors \
        > /usr/share/color-schemes/MelesDark.colors
fi

# Meles SDDM temasi (Breeze temasi tabanli; Meles logosu ve arka plani)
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

# KDE Plasma baslat menusu (Kickoff) icin Meles M logosu simge temasi muhrü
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
HOOKEOF
chmod +x config/hooks/normal/08-install-ui-deps.hook.chroot
elif [ "$MELES_MASAUSTU" = "xfce" ]; then
cat << 'HOOKEOF' > config/hooks/normal/08-install-ui-deps.hook.chroot
#!/bin/sh
echo "[HOOK] Meles Modern XFCE arayuzu ve tema paketleri hazirlaniyor..."
apt-get update -qq || true
apt-get install -y arc-theme xfce4-whiskermenu-plugin xfce4-pulseaudio-plugin xfce4-notifyd papirus-icon-theme yad jq wmctrl xdotool network-manager-gnome dconf-cli unzip wget fonts-inter fonts-jetbrains-mono || true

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
else
cat << 'HOOKEOF' > config/hooks/normal/08-install-ui-deps.hook.chroot
#!/bin/sh
echo "[HOOK] Titanium Arayüz Motoru (Dash-to-Panel, ArcMenu & Temalar) Gömülüyor..."
apt-get update -qq || true
apt-get install -y gnome-shell-extension-dash-to-panel gnome-shell-extension-arc-menu gnome-shell-extension-appindicator gnome-shell-extension-caffeine gnome-themes-extra yad jq wmctrl xdotool network-manager-gnome dconf-cli unzip wget fonts-inter fonts-jetbrains-mono || true

# Mutter Metacity Siyah Tema Uyumluluk Köprüsü
mkdir -p /usr/share/themes/Adwaita-dark
if [ -d /usr/share/themes/Adwaita/metacity-1 ]; then
    ln -sf /usr/share/themes/Adwaita/metacity-1 /usr/share/themes/Adwaita-dark/metacity-1
fi
HOOKEOF
chmod +x config/hooks/normal/08-install-ui-deps.hook.chroot
fi

# ==============================================================================
# RAM OPTİMİZASYONU
# ==============================================================================
cat << 'HOOKEOF' > config/hooks/normal/09-ram-optimization.hook.chroot
#!/bin/sh
echo "[HOOK] RAM optimizasyonlari devrede (Tracker ve Software servisleri öldürülüyor)..."
systemctl --global mask tracker-extract-3.service tracker-miner-fs-3.service tracker-writeback-3.service evolution-source-registry.service evolution-calendar-factory.service || true
mkdir -p /etc/xdg/autostart
echo -e "[Desktop Entry]\nHidden=true" > /etc/xdg/autostart/gnome-software-service.desktop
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
systemctl enable zramswap.service earlyoom.service
HOOKEOF
chmod +x config/hooks/normal/09-ram-optimization.hook.chroot

# ==============================================================================
# GNOME ŞEMA MÜHÜRLERİ (ARCMENU, DASH-TO-PANEL, SİSTEM KÖKÜ) - GNOME GÖRÜNÜMÜ
# ==============================================================================
if [ "$MELES_MASAUSTU" != "gnome" ]; then
    rm -f config/includes.chroot/usr/share/glib-2.0/schemas/97-meles-arcmenu.gschema.override \
          config/includes.chroot/usr/share/glib-2.0/schemas/98-meles-dash-to-panel.gschema.override \
          config/includes.chroot/usr/share/glib-2.0/schemas/99-meles-os.gschema.override
else
# MÜHÜR 1: ARCMENU (PANELİN EN SOLUNDAKİ TEK 'M' LOGOSU)
cat << 'GSCHEMAEOF' > config/includes.chroot/usr/share/glib-2.0/schemas/97-meles-arcmenu.gschema.override
[org.gnome.shell.extensions.arcmenu]
menu-layout='Windows'
menu-button-icon='Custom_Icon'
custom-menu-button-icon='/usr/share/icons/meleslogo.png'
custom-menu-button-icon-size=24.0
arc-menu-placement='DTP'
hotkey-open-menu=true
menu-hotkey='Super_L'
enable-fallback-menu-hotkey=true
menu-theme='Dark'
enable-menu-theme=true
search-entry-position='Top'
show-search-button=true
show-frequent-apps=true
show-pinned-apps=true
multi-monitor=true
distro-icon=0
GSCHEMAEOF

# ==============================================================================
# MÜHÜR 2: DASH-TO-PANEL DÜZENİ (KARE BUTONLAR KAPALI - SADECE 'M' LOGOSU)
# ==============================================================================
cat << 'GSCHEMAEOF' > config/includes.chroot/usr/share/glib-2.0/schemas/98-meles-dash-to-panel.gschema.override
[org.gnome.shell.extensions.dash-to-panel]
panel-position='BOTTOM'
panel-size=30
multi-monitors=true
all-monitors=true
appicon-margin=2
appicon-padding=4
tray-padding=6
dot-position='BOTTOM'
trans-use-custom-bg=true
trans-bg-color='#000000'
trans-use-custom-opacity=true
trans-panel-opacity=1.0
show-apps-icon-visible=false
show-activities-button=false
animate-appicon-hover=true
show-showdesktop-hover=true
isolate-workspaces=false
hide-overview-on-startup=true
GSCHEMAEOF

# ==============================================================================
# MÜHÜR 3: SİSTEM KÖKÜ (SAF KOYU TEMA, JETBRAINS MONO & MUTTER SİYAH BAŞLIK)
# ==============================================================================
cat << 'GSCHEMAEOF' > config/includes.chroot/usr/share/glib-2.0/schemas/99-meles-os.gschema.override
[org.gnome.shell]
disable-user-extensions=false
enabled-extensions=['dash-to-panel@jderose9.github.com', 'arcmenu@arcmenu.com', 'appindicatorsupport@rgcjonas.gmail.com', 'caffeine@patapon.info', 'meles-notifications@melesos', 'ding@rastersoft.com', 'gsconnect@andyholmes.github.io']
favorite-apps=['org.gnome.Terminal.desktop', 'org.gnome.Nautilus.desktop', 'firefox-esr.desktop']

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
enable-animations=true
clock-format='24h'
clock-show-seconds=true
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
fi

# ==============================================================================
# KLASİK GTK AYARLARI - GNOME GÖRÜNÜMÜ (KDE ve XFCE kendi ayarlarını kullanır)
# ==============================================================================
if [ "$MELES_MASAUSTU" = "gnome" ]; then
cat << 'GTKEOF' > config/includes.chroot/etc/skel/.config/gtk-3.0/settings.ini
[Settings]
gtk-theme-name=Adwaita-dark
gtk-application-prefer-dark-theme=1
gtk-icon-theme-name=Papirus-Dark
gtk-cursor-theme-name=Adwaita
gtk-font-name=Inter 11
GTKEOF

cat << 'GTKEOF' > config/includes.chroot/etc/skel/.config/gtk-4.0/settings.ini
[Settings]
gtk-theme-name=Adwaita-dark
gtk-application-prefer-dark-theme=1
gtk-icon-theme-name=Papirus-Dark
gtk-cursor-theme-name=Adwaita
gtk-font-name=Inter 11
GTKEOF

cp config/includes.chroot/etc/skel/.config/gtk-3.0/settings.ini config/includes.chroot/etc/gtk-3.0/settings.ini
cp config/includes.chroot/etc/skel/.config/gtk-4.0/settings.ini config/includes.chroot/etc/gtk-4.0/settings.ini

# ==============================================================================
# TITANIUM ULTRA-KARE CSS MOTORU (0PX RADICAL ENFORCER)
# ==============================================================================
cat << 'CSSEOF' > config/includes.chroot/etc/skel/.config/gtk-3.0/gtk.css
/* 1. TÜM WIDGET'LARIN KÖŞELERİNİ TAM KARE YAP (0PX) */
* {
    border-radius: 0px !important;
    -gtk-outline-radius: 0px !important;
}

/* 2. PENCERELER, ÇERÇEVELER, DİYALOGLAR VE GÖLGELER */
window,
.window-frame,
decoration,
decoration-overlay,
window.csd,
window.ssd,
dialog,
messagedialog {
    border-radius: 0px !important;
    box-shadow: none !important;
    margin: 0px !important;
}

/* 3. TÜM BAŞLIK ÇUBUKLARI ZİFİRİ SİYAH (#000000) */
headerbar,
.titlebar,
window.csd headerbar,
window.ssd headerbar.titlebar,
window.ssd .titlebar,
.default-decoration,
headerbar.default-decoration,
window.ssd decoration {
    background: #000000 !important;
    background-color: #000000 !important;
    background-image: none !important;
    color: #ffffff !important;
    border-radius: 0px !important;
    border-bottom: 1px solid #1e293b !important;
    box-shadow: none !important;
}

headerbar:backdrop,
.titlebar:backdrop,
window.csd headerbar:backdrop,
window.ssd headerbar.titlebar:backdrop,
window.ssd .titlebar:backdrop {
    background: #000000 !important;
    background-color: #000000 !important;
    background-image: none !important;
    color: #94a3b8 !important;
    border-radius: 0px !important;
    border-bottom: 1px solid #1e293b !important;
}

headerbar .title,
.titlebar .title,
window.ssd headerbar.titlebar .title {
    color: #ffffff !important;
    font-weight: bold !important;
}

/* 4. BAŞLIK ÇUBUĞU BUTONLARI (KAPAT, KÜÇÜLT, BÜYÜT) */
headerbar button,
.titlebar button,
window.ssd headerbar.titlebar button,
windowcontrols button {
    background: transparent !important;
    background-color: transparent !important;
    background-image: none !important;
    color: #ffffff !important;
    border-radius: 0px !important;
    border: none !important;
    box-shadow: none !important;
    padding: 4px 8px !important;
    min-height: 24px !important;
    min-width: 24px !important;
}

headerbar button:hover,
.titlebar button:hover,
windowcontrols button:hover {
    background-color: #1e293b !important;
    color: #38bdf8 !important;
}

headerbar button.close:hover,
.titlebar button.close:hover,
windowcontrols button.close:hover {
    background-color: #e11d48 !important;
    color: #ffffff !important;
}

/* 5. TÜM BUTONLAR, GİRİŞ KUTULARI VE ARAYÜZ ELEMANLARI (0PX) */
button,
entry,
spinbutton,
combobox,
combobox button,
search-entry,
switch,
switch slider,
scale,
scale slider,
scale trough,
progressbar,
progressbar progress,
levelbar block,
scrollbar slider {
    border-radius: 0px !important;
    box-shadow: none !important;
}

/* 6. LİBADWAİTA KARTLARI, LİSTELER VE SEKMELER */
.card,
.boxed-list,
list,
row,
preferencesgroup,
preferencespage,
preferencesrow,
view,
notebook,
notebook > header,
notebook > header > tabs > tab {
    border-radius: 0px !important;
    box-shadow: none !important;
}

/* 7. MENÜLER, SAĞ TIK, POPOVER VE ARAÇ İPUÇLARI */
menu,
menuitem,
.popup,
tooltip,
popover,
popover.menu,
popover.background {
    background-color: #0b0f19 !important;
    border: 1px solid #1e293b !important;
    border-radius: 0px !important;
    box-shadow: none !important;
    color: #f8fafc !important;
}
CSSEOF

# CSS Zırhını tüm GTK3 ve GTK4 sistem dizinlerine yay
cp config/includes.chroot/etc/skel/.config/gtk-3.0/gtk.css config/includes.chroot/etc/skel/.config/gtk-4.0/gtk.css
cp config/includes.chroot/etc/skel/.config/gtk-3.0/gtk.css config/includes.chroot/etc/gtk-3.0/gtk.css
cp config/includes.chroot/etc/skel/.config/gtk-3.0/gtk.css config/includes.chroot/etc/gtk-4.0/gtk.css

# GTK themes stay under the user's control; system CSS and per-user settings
# were overriding theme choices made later in Meles İnce Ayar.
rm -f \
    config/includes.chroot/etc/skel/.config/gtk-3.0/settings.ini \
    config/includes.chroot/etc/skel/.config/gtk-4.0/settings.ini \
    config/includes.chroot/etc/skel/.config/gtk-3.0/gtk.css \
    config/includes.chroot/etc/skel/.config/gtk-4.0/gtk.css \
    config/includes.chroot/etc/gtk-3.0/settings.ini \
    config/includes.chroot/etc/gtk-4.0/settings.ini \
    config/includes.chroot/etc/gtk-3.0/gtk.css \
    config/includes.chroot/etc/gtk-4.0/gtk.css
fi

# ==============================================================================
# KDE PLASMA GÖRÜNÜMÜ (MELES TEMASI, SDDM, İLK AÇILIŞ) - KDE GÖRÜNÜMÜ
# ==============================================================================
if [ "$MELES_MASAUSTU" = "kde" ]; then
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
    PLASMA_JS="var p=panels();for(var i=0;i<p.length;i++){var w=p[i].widgets();for(var j=0;j<w.length;j++){if(w[j].type=='org.kde.plasma.kickoff'||w[j].type=='org.kde.plasma.kicker'||w[j].type=='org.kde.plasma.kickerdash'){w[j].currentConfigGroup=['General'];w[j].writeConfig('icon','$MELES_START_ICON');}}}"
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

    # KDE uyumluluk katmanı: Meles araçlarındaki GNOME uygulama çağrılarını
    # KDE'nin yerleşik karşılıklarına yönlendirir (yalnızca KDE derlemesinde).
    cat << 'KDEWRAP_EOF' > config/includes.chroot/usr/local/bin/gnome-terminal
#!/bin/bash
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
KDEWRAP_EOF
    cat << 'KDEWRAP_EOF' > config/includes.chroot/usr/local/bin/gnome-system-monitor
#!/bin/bash
exec plasma-systemmonitor "$@"
KDEWRAP_EOF
    cat << 'KDEWRAP_EOF' > config/includes.chroot/usr/local/bin/gnome-software
#!/bin/bash
case "${1:-}" in
    --search=*) exec plasma-discover --search "${1#*=}" ;;
    *) exec plasma-discover "$@" ;;
esac
KDEWRAP_EOF
    cat << 'KDEWRAP_EOF' > config/includes.chroot/usr/local/bin/gnome-screenshot
#!/bin/bash
exec spectacle -r "$@"
KDEWRAP_EOF
    cat << 'KDEWRAP_EOF' > config/includes.chroot/usr/local/bin/gedit
#!/bin/bash
exec kate "$@"
KDEWRAP_EOF
    cat << 'KDEWRAP_EOF' > config/includes.chroot/usr/local/bin/eog
#!/bin/bash
exec gwenview "$@"
KDEWRAP_EOF
    cat << 'KDEWRAP_EOF' > config/includes.chroot/usr/local/bin/nautilus
#!/bin/bash
exec dolphin "$@"
KDEWRAP_EOF
    chmod 0755 \
        config/includes.chroot/usr/local/bin/gnome-terminal \
        config/includes.chroot/usr/local/bin/gnome-system-monitor \
        config/includes.chroot/usr/local/bin/gnome-software \
        config/includes.chroot/usr/local/bin/gnome-screenshot \
        config/includes.chroot/usr/local/bin/gedit \
        config/includes.chroot/usr/local/bin/eog \
        config/includes.chroot/usr/local/bin/nautilus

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
elif [ "$MELES_MASAUSTU" = "xfce" ]; then
    # KDE artıklarını temizle
    rm -f \
        config/includes.chroot/etc/skel/.config/kdeglobals \
        config/includes.chroot/etc/xdg/kdeglobals \
        config/includes.chroot/etc/skel/.config/plasmarc \
        config/includes.chroot/usr/local/bin/meles-kde-ilk-ayar.sh \
        config/includes.chroot/etc/xdg/autostart/meles-kde-ilk-ayar.desktop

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
.xfce4-panel {
    background-color: rgba(11, 16, 27, 0.94);
    color: #e2e8f0;
    border-top: 1px solid #1e293b;
}

.xfce4-panel button,
.xfce4-panel label,
.xfce4-panel clock {
    background: transparent;
    border: none;
    border-radius: 8px;
    color: #e2e8f0;
    font-weight: 600;
}

.xfce4-panel button:hover {
    background-color: rgba(56, 189, 248, 0.16);
    color: #ffffff;
}

.xfce4-panel tasklist button {
    margin: 3px 2px;
    padding: 0 10px;
    border-radius: 8px;
}

.xfce4-panel tasklist button:checked,
.xfce4-panel tasklist button:active {
    background-color: rgba(56, 189, 248, 0.22);
    border-bottom: 2px solid #38bdf8;
    color: #ffffff;
}

.xfce4-panel #whiskermenu-button {
    padding: 2px 10px;
    margin: 3px 4px;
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
    <property name="use_compositing" type="bool" value="true"/>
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

    cat << 'XPANEL_EOF' > config/includes.chroot/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-panel" version="1.0">
  <property name="configver" type="int" value="2"/>
  <property name="panels" type="array">
    <value type="int" value="1"/>
    <property name="panel-1" type="empty">
      <property name="position" type="string" value="p=10;x=0;y=0"/>
      <property name="length" type="uint" value="100"/>
      <property name="position-locked" type="bool" value="true"/>
      <property name="size" type="uint" value="42"/>
      <property name="background-style" type="uint" value="1"/>
      <property name="background-rgba" type="array">
        <value type="double" value="0.043"/>
        <value type="double" value="0.063"/>
        <value type="double" value="0.106"/>
        <value type="double" value="0.94"/>
      </property>
      <property name="plugin-ids" type="array">
        <value type="int" value="1"/>
        <value type="int" value="2"/>
        <value type="int" value="3"/>
        <value type="int" value="4"/>
        <value type="int" value="5"/>
        <value type="int" value="6"/>
        <value type="int" value="7"/>
        <value type="int" value="8"/>
      </property>
    </property>
  </property>
  <property name="plugins" type="empty">
    <property name="plugin-1" type="string" value="whiskermenu"/>
    <property name="plugin-2" type="string" value="tasklist">
      <property name="grouping" type="uint" value="1"/>
      <property name="flat-buttons" type="bool" value="true"/>
      <property name="show-labels" type="bool" value="true"/>
      <property name="show-handle" type="bool" value="false"/>
      <property name="sort-order" type="uint" value="4"/>
    </property>
    <property name="plugin-3" type="string" value="separator">
      <property name="expand" type="bool" value="true"/>
      <property name="style" type="uint" value="0"/>
    </property>
    <property name="plugin-4" type="string" value="pulseaudio">
      <property name="enable-keyboard-shortcuts" type="bool" value="true"/>
    </property>
    <property name="plugin-5" type="string" value="power-manager-plugin"/>
    <property name="plugin-6" type="string" value="systray">
      <property name="square-icons" type="bool" value="true"/>
      <property name="icon-size" type="uint" value="20"/>
    </property>
    <property name="plugin-7" type="string" value="notification-plugin"/>
    <property name="plugin-8" type="string" value="clock">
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
favorites=xfce4-terminal.desktop,thunar.desktop,firefox-esr.desktop,Meles_Merkez.desktop,Meles_Surucu_Merkezi.desktop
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
FLAG="$HOME/.config/meles-xfce-ilk-ayar.done"
[ -e "$FLAG" ] && exit 0
mkdir -p "$HOME/.config"

sleep 1
if command -v xfconf-query >/dev/null 2>&1; then
    xfconf-query -c xsettings -p /Net/ThemeName -s "Arc-Dark" 2>/dev/null || true
    xfconf-query -c xsettings -p /Net/IconThemeName -s "Papirus-Dark" 2>/dev/null || true
    xfconf-query -c xfwm4 -p /general/theme -s "Arc-Dark" 2>/dev/null || true
    xfconf-query -c xfwm4 -p /general/use_compositing -s true 2>/dev/null || true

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

    # XFCE uyumluluk katmanı: Meles araçlarındaki GNOME uygulama çağrılarını XFCE'ye yönlendirir.
    cat << 'XFCEWRAP_EOF' > config/includes.chroot/usr/local/bin/gnome-terminal
#!/bin/bash
args=()
for arg in "$@"; do
    case "$arg" in
        --) args+=("-e") ;;
        --working-directory=*) args+=("--working-directory=${arg#*=}") ;;
        *) args+=("$arg") ;;
    esac
done
exec xfce4-terminal "${args[@]}"
XFCEWRAP_EOF
    cat << 'XFCEWRAP_EOF' > config/includes.chroot/usr/local/bin/gnome-system-monitor
#!/bin/bash
exec xfce4-taskmanager "$@"
XFCEWRAP_EOF
    cat << 'XFCEWRAP_EOF' > config/includes.chroot/usr/local/bin/gnome-software
#!/bin/bash
exec /usr/local/bin/meles-guncelleme-merkezi "$@"
XFCEWRAP_EOF
    cat << 'XFCEWRAP_EOF' > config/includes.chroot/usr/local/bin/gnome-screenshot
#!/bin/bash
exec xfce4-screenshooter -r "$@"
XFCEWRAP_EOF
    cat << 'XFCEWRAP_EOF' > config/includes.chroot/usr/local/bin/gedit
#!/bin/bash
exec mousepad "$@"
XFCEWRAP_EOF
    cat << 'XFCEWRAP_EOF' > config/includes.chroot/usr/local/bin/eog
#!/bin/bash
exec ristretto "$@"
XFCEWRAP_EOF
    cat << 'XFCEWRAP_EOF' > config/includes.chroot/usr/local/bin/nautilus
#!/bin/bash
exec thunar "$@"
XFCEWRAP_EOF
    chmod 0755 \
        config/includes.chroot/usr/local/bin/gnome-terminal \
        config/includes.chroot/usr/local/bin/gnome-system-monitor \
        config/includes.chroot/usr/local/bin/gnome-software \
        config/includes.chroot/usr/local/bin/gnome-screenshot \
        config/includes.chroot/usr/local/bin/gedit \
        config/includes.chroot/usr/local/bin/eog \
        config/includes.chroot/usr/local/bin/nautilus
else
    # Önceki bir KDE veya XFCE derlemesinden kalan dosyalar GNOME derlemesine sızmasın.
    rm -f \
        config/includes.chroot/etc/skel/.config/kdeglobals \
        config/includes.chroot/etc/xdg/kdeglobals \
        config/includes.chroot/etc/skel/.config/plasmarc \
        config/includes.chroot/usr/local/bin/meles-kde-ilk-ayar.sh \
        config/includes.chroot/etc/xdg/autostart/meles-kde-ilk-ayar.desktop \
        config/includes.chroot/usr/local/bin/meles-xfce-ilk-ayar.sh \
        config/includes.chroot/etc/xdg/autostart/meles-xfce-ilk-ayar.desktop \
        config/includes.chroot/usr/local/bin/gnome-terminal \
        config/includes.chroot/usr/local/bin/gnome-system-monitor \
        config/includes.chroot/usr/local/bin/gnome-software \
        config/includes.chroot/usr/local/bin/gnome-screenshot \
        config/includes.chroot/usr/local/bin/gedit \
        config/includes.chroot/usr/local/bin/eog \
        config/includes.chroot/usr/local/bin/nautilus
    rm -rf config/includes.chroot/etc/skel/.config/xfce4
fi

# ==============================================================================
# GNOME SHELL VE MASAÜSTÜ ARAYÜZÜ TAM KARELEŞTİRME - GNOME GÖRÜNÜMÜ
# ==============================================================================
if [ "$MELES_MASAUSTU" != "gnome" ]; then
    rm -f config/includes.chroot/usr/share/gnome-shell/theme/gnome-shell.css
else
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
fi

if [ -f config/includes.chroot/etc/environment ]; then
    sed -i '/^GTK_THEME=/d' config/includes.chroot/etc/environment
    if [ ! -s config/includes.chroot/etc/environment ]; then
        rm -f config/includes.chroot/etc/environment
    fi
fi

# ==============================================================================
# TERMİNAL ZİFİRİ SİYAH DCONF SİSTEM PROFİLİ - GNOME GÖRÜNÜMÜ
# ==============================================================================
if [ "$MELES_MASAUSTU" != "gnome" ]; then
    rm -f config/includes.chroot/etc/dconf/profile/user \
          config/includes.chroot/etc/dconf/db/local.d/01-terminal
else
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
fi

# ==============================================================================
# CANLI OTURUMDA SIYAH TERMİNAL, PANEL MÜHRÜ VE BİLDİRİM KİLİDİ
# ==============================================================================
rm -f config/includes.chroot/usr/local/bin/meles-init-theme.sh
rm -f config/includes.chroot/etc/xdg/autostart/meles-theme-lock.desktop

# ==============================================================================
# TÜM PAKETLERDEN SONRA ÇALIŞAN FİNAL DERLEME KANCASI (99) - GNOME GÖRÜNÜMÜ
# ==============================================================================
if [ "$MELES_MASAUSTU" != "gnome" ]; then
    rm -f config/hooks/normal/99-finalize-meles-schemas.hook.chroot
else
cat << 'HOOKEOF' > config/hooks/normal/99-finalize-meles-schemas.hook.chroot
#!/bin/sh
echo "[HOOK-99] Eklentiler kuruldu, GSettings ve DConf veritabanları son kez mühürleniyor..."
glib-compile-schemas /usr/share/glib-2.0/schemas/ || true
dconf update || true
HOOKEOF
chmod +x config/hooks/normal/99-finalize-meles-schemas.hook.chroot
fi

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

if [ "$MELES_MASAUSTU" != "gnome" ]; then
    rm -f config/includes.chroot/usr/share/gnome-background-properties/meles-wallpapers.xml
else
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
fi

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
GRUB_CMDLINE_LINUX_DEFAULT="quiet splash loglevel=3 systemd.show_status=false rd.systemd.show_status=false vt.global_cursor_default=0"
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
# update-grub çalıştığında "Meles OS Kurtarma Menüsü" girdisini üretir.
cat > /etc/grub.d/40_meles_recovery << 'GRUBREC_EOF'
#!/bin/sh
set -e
[ -d /boot ] || exit 0
kernel=$(ls -1 /boot/vmlinuz-* 2>/dev/null | sort -V | tail -n 1)
[ -n "$kernel" ] || exit 0
kver=${kernel#/boot/vmlinuz-}
root_uuid=""
if command -v findmnt >/dev/null 2>&1; then
    root_dev=$(findmnt -n -o SOURCE / 2>/dev/null || true)
    if [ -n "$root_dev" ]; then
        root_uuid=$(blkid -s UUID -o value "$root_dev" 2>/dev/null || true)
    fi
fi
if [ -z "$root_uuid" ] && [ -f /etc/fstab ]; then
    root_uuid=$(awk '$2 == "/" { print $1 }' /etc/fstab |
        sed -n 's/^UUID=//p' | head -n 1)
fi
[ -n "$root_uuid" ] || exit 0
cat << EOF
menuentry 'Meles OS Kurtarma Menüsü' --class meles --class gnu-linux {
    load_video
    insmod gzio
    insmod part_gpt
    insmod ext2
    search --no-floppy --fs-uuid --set=root $root_uuid
    linux /boot/vmlinuz-$kver root=UUID=$root_uuid ro quiet splash loglevel=3 meles_mode=recovery systemd.unit=multi-user.target systemd.mask=getty@tty1.service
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

if [ -f "$WORKSPACE_DIR/meleslogo.png" ]; then
    cp "$WORKSPACE_DIR/meleslogo.png" "config/includes.chroot/usr/share/icons/meleslogo.png"
    cp "$WORKSPACE_DIR/meleslogo.png" "config/includes.chroot/etc/skel/.face"
    cp "$WORKSPACE_DIR/meleslogo.png" "config/includes.chroot/etc/skel/.face.icon"
    convert -size 1920x1080 xc:'#050505' \
        \( "$WORKSPACE_DIR/meleslogo.png" -trim +repage -resize 240x240 \) \
        -gravity North -geometry +0+145 -composite \
        "config/includes.chroot/usr/share/grub/themes/meles/background.png"
else
    convert -size 1920x1080 xc:'#050505' \
        "config/includes.chroot/usr/share/grub/themes/meles/background.png"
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

apt-get update || true
if [ -d /usr/share/plasma ]; then
    apt-get install -y neofetch gwenview || true
else
    apt-get install -y neofetch eog || true
fi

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
alias masaustu-kapat="sudo systemctl isolate multi-user.target"
alias masaustu-ac="sudo systemctl isolate graphical.target"
alias neofetch="neofetch --source /usr/share/meles-eggs/meles_ascii.txt --ascii_colors 4 6"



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
sed -i 's/^GRUB_TIMEOUT=.*/GRUB_TIMEOUT=5/' /etc/default/grub 2>/dev/null || true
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
