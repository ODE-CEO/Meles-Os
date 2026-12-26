#!/bin/bash
set -o pipefail
# ==============================================================================
# MELES OS: GELİŞMİŞ İNCE AYAR VE ÖZELLEŞTİRME MERKEZİ (MELES TWEAK - PRO EDITION)
# Standart: Saf Bash + YAD/GTK3 | GNOME Shell + Dash-to-Panel + ArcMenu
# ==============================================================================

export LC_NUMERIC=C
export GTK_THEME="${GTK_THEME:-Adwaita:dark}"
# shc ile ELF'e derlenmiş betiklerde BASH_SOURCE güvenilir olmayabilir.
_meles_bul_dizin() {
    local hedef="$1" aday src="${BASH_SOURCE[0]:-}"
    if [ -n "$src" ] && [ -f "$src" ]; then
        aday="$(cd "$(dirname "$src")" && pwd)"
        [ -f "$aday/$hedef" ] && { printf '%s\n' "$aday"; return 0; }
    fi
    if [ -n "${0:-}" ] && [ -f "$0" ]; then
        aday="$(cd "$(dirname "$0")" && pwd)"
        [ -f "$aday/$hedef" ] && { printf '%s\n' "$aday"; return 0; }
    fi
    for aday in "/usr/local/share/meles_karsilama" "$HOME/.local/share/meles_karsilama"; do
        [ -f "$aday/$hedef" ] && { printf '%s\n' "$aday"; return 0; }
    done
    if [ -n "$src" ] && [ -f "$src" ]; then
        (cd "$(dirname "$src")" && pwd)
    elif [ -n "${0:-}" ] && [ -f "$0" ]; then
        (cd "$(dirname "$0")" && pwd)
    else
        printf '%s\n' "/usr/local/share/meles_karsilama"
    fi
}
SCRIPT_DIR="$(_meles_bul_dizin "meles_ince_ayar_ui.py")"
BACKUP_DIR="$HOME/.config/meles_panel_backups"
mkdir -p "$BACKUP_DIR"

LOGO_FILE="/usr/share/icons/meleslogo.png"
if [ ! -f "$LOGO_FILE" ] && [ -f "$SCRIPT_DIR/../meleslogo.png" ]; then
    LOGO_FILE="$SCRIPT_DIR/../meleslogo.png"
fi

# ------------------------------------------------------------------------------
# 0. SİSTEM MEVCUT DURUMUNU TESPİT ETME (SİSTEM OKUYUCU)
# ------------------------------------------------------------------------------
PRIMARY_DISPLAY=$(xrandr --query 2>/dev/null | grep ' connected' | head -n 1 | awk '{print $1}')
[ -z "$PRIMARY_DISPLAY" ] && PRIMARY_DISPLAY="eDP-1"
RESOLUTIONS=$(xrandr --query 2>/dev/null | awk '/ connected/{flag=1; next} /^[a-zA-Z]/{flag=0} flag {print $1}' | sort -u | tr '\n' '!')
[ -z "$RESOLUTIONS" ] && RESOLUTIONS="1920x1080!1366x768!1280x720"

GTK_THEMES=$(find /usr/share/themes "$HOME/.themes" -maxdepth 1 -type d 2>/dev/null | awk -F'/' '{print $NF}' | grep -v '^themes$' | sort -u | tr '\n' '!')
[ -z "$GTK_THEMES" ] && GTK_THEMES="Adwaita-dark!Adwaita"

ICON_THEMES=$(find /usr/share/icons "$HOME/.icons" -maxdepth 1 -type d 2>/dev/null | awk -F'/' '{print $NF}' | grep -v '^icons$' | sort -u | tr '\n' '!')
[ -z "$ICON_THEMES" ] && ICON_THEMES="Papirus-Dark!Papirus!Adwaita"

CURSOR_THEMES=$(find /usr/share/icons "$HOME/.icons" -maxdepth 2 -name "cursors" -type d 2>/dev/null | awk -F'/' '{print $(NF-1)}' | sort -u | tr '\n' '!')
[ -z "$CURSOR_THEMES" ] && CURSOR_THEMES="Adwaita"

WALLPAPER_DIRS=("/usr/share/backgrounds/meles" "$SCRIPT_DIR/../arkaplanlar" "/usr/share/backgrounds")
WALLPAPERS="Mevcut Duvar Kağıdını Koru"
for wdir in "${WALLPAPER_DIRS[@]}"; do
    if [ -d "$wdir" ]; then
        while IFS= read -r wfile; do
            [ -n "$wfile" ] && WALLPAPERS+="!$wfile"
        done < <(find "$wdir" -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' \) 2>/dev/null | sort)
    fi
done

CURRENT_HOSTNAME=$(hostname 2>/dev/null || echo "meles")
AYAR_HATALARI=()

gsettings() {
    local output
    if output=$(command gsettings "$@" 2>&1); then
        [ -n "$output" ] && printf '%s\n' "$output"
        return 0
    else
        AYAR_HATALARI+=("$*: ${output:-komut başarısız oldu}")
        return 1
    fi
}

gsettings_quiet() {
    command gsettings "$@" >/dev/null 2>&1 || true
}

ayar_sonuc() {
    local mesaj="$1"
    if [ "${#AYAR_HATALARI[@]}" -gt 0 ]; then
        [ "${MELES_TWEAK_BATCH:-0}" = "1" ] && return 1
        yad --warning --title="Meles İnce Ayar" --center --width=680 \
            --text="$mesaj\n\nUygulanamayan ayarlar:\n$(printf '%s\n' "${AYAR_HATALARI[@]}")"
        return 1
    else
        [ "${MELES_TWEAK_BATCH:-0}" = "1" ] && return 0
        yad --info --title="Meles İnce Ayar" --text="$mesaj" --center --timeout=2 --no-buttons
        return 0
    fi
}

# ------------------------------------------------------------------------------
# 0b. MASAÜSTÜ TESPİTİ VE ÇOKLU MASAÜSTÜ YARDIMCILARI (GNOME / XFCE / KDE)
# ------------------------------------------------------------------------------
meles_masaustu_tespit() {
    local xdg="${XDG_CURRENT_DESKTOP:-} ${DESKTOP_SESSION:-}"
    case "$xdg" in
        *KDE*|*Plasma*|*plasma*) echo kde; return ;;
        *XFCE*|*xfce*) echo xfce; return ;;
        *GNOME*|*gnome*|*ubuntu*|*Unity*) echo gnome; return ;;
    esac
    if [ -n "${KDE_FULL_SESSION:-}" ] || pgrep -x plasmashell >/dev/null 2>&1; then
        echo kde; return
    fi
    if pgrep -x xfce4-session >/dev/null 2>&1 || pgrep -x xfce4-panel >/dev/null 2>&1; then
        echo xfce; return
    fi
    echo gnome
}
[ -n "${MELES_AKTIF_MASAUSTU:-}" ] || MELES_AKTIF_MASAUSTU="$(meles_masaustu_tespit)"

xfconf_set() {
    local ch="$1" prop="$2" typ="$3" val="$4"
    if command -v xfconf-query >/dev/null 2>&1; then
        if xfconf-query -c "$ch" -p "$prop" -s "$val" >/dev/null 2>&1; then
            return 0
        fi
        if xfconf-query -c "$ch" -p "$prop" -n -t "$typ" -s "$val" >/dev/null 2>&1; then
            return 0
        fi
    fi
    AYAR_HATALARI+=("xfconf-query $ch $prop")
    return 1
}

xfconf_get() {
    command xfconf-query -c "$1" -p "$2" 2>/dev/null | head -n 1
}

xfconf_set_rgba() {
    local ch="$1" prop="$2" r="$3" g="$4" b="$5" a="$6"
    if command -v xfconf-query >/dev/null 2>&1; then
        if xfconf-query -c "$ch" -p "$prop" -t double -t double -t double -t double \
            -s "$r" -s "$g" -s "$b" -s "$a" >/dev/null 2>&1; then
            return 0
        fi
        if xfconf-query -c "$ch" -p "$prop" -n -t double -t double -t double -t double \
            -s "$r" -s "$g" -s "$b" -s "$a" >/dev/null 2>&1; then
            return 0
        fi
    fi
    AYAR_HATALARI+=("xfconf-query $ch $prop")
    return 1
}

kde_set() {
    local file="$1" group="$2" key="$3" val="$4"
    if command -v kwriteconfig5 >/dev/null 2>&1; then
        kwriteconfig5 --file "$file" --group "$group" --key "$key" "$val" >/dev/null 2>&1 || AYAR_HATALARI+=("kwriteconfig5 $file $group $key")
    elif command -v kwriteconfig6 >/dev/null 2>&1; then
        kwriteconfig6 --file "$file" --group "$group" --key "$key" "$val" >/dev/null 2>&1 || AYAR_HATALARI+=("kwriteconfig6 $file $group $key")
    else
        AYAR_HATALARI+=("kwriteconfig bulunamadı")
        return 1
    fi
}

kde_set_sub() {
    local file="$1" g1="$2" g2="$3" key="$4" val="$5"
    if command -v kwriteconfig5 >/dev/null 2>&1; then
        kwriteconfig5 --file "$file" --group "$g1" --group "$g2" --key "$key" "$val" >/dev/null 2>&1 || AYAR_HATALARI+=("kwriteconfig5 $file $g1/$g2 $key")
    elif command -v kwriteconfig6 >/dev/null 2>&1; then
        kwriteconfig6 --file "$file" --group "$g1" --group "$g2" --key "$key" "$val" >/dev/null 2>&1 || AYAR_HATALARI+=("kwriteconfig6 $file $g1/$g2 $key")
    else
        AYAR_HATALARI+=("kwriteconfig bulunamadı")
        return 1
    fi
}

bool_lc() {
    [ "$1" = "TRUE" ] && printf 'true' || printf 'false'
}

kde_get() {
    local file="$1" group="$2" key="$3" def="${4:-}"
    if command -v kreadconfig5 >/dev/null 2>&1; then
        kreadconfig5 --file "$file" --group "$group" --key "$key" --default "$def" 2>/dev/null
    elif command -v kreadconfig6 >/dev/null 2>&1; then
        kreadconfig6 --file "$file" --group "$group" --key "$key" --default "$def" 2>/dev/null
    else
        printf '%s' "$def"
    fi
}

plasma_js() {
    local js="$1"
    if command -v qdbus >/dev/null 2>&1 && qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$js" >/dev/null 2>&1; then
        return 0
    fi
    if command -v qdbus-qt5 >/dev/null 2>&1 && qdbus-qt5 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$js" >/dev/null 2>&1; then
        return 0
    fi
    if command -v gdbus >/dev/null 2>&1 && gdbus call --session --dest org.kde.plasmashell --object-path /PlasmaShell --method org.kde.PlasmaShell.evaluateScript "$js" >/dev/null 2>&1; then
        return 0
    fi
    AYAR_HATALARI+=("Plasma betiği uygulanamadı")
    return 1
}

kwin_reconfigure() {
    if command -v qdbus >/dev/null 2>&1; then
        qdbus org.kde.KWin /KWin reconfigure >/dev/null 2>&1 && return 0
        qdbus org.kde.kwin /KWin reconfigure >/dev/null 2>&1 && return 0
    fi
    if command -v qdbus-qt5 >/dev/null 2>&1; then
        qdbus-qt5 org.kde.KWin /KWin reconfigure >/dev/null 2>&1 && return 0
    fi
    return 0
}

kde_font_spec() {
    local input="$1" size family weight=50
    size="${input##* }"
    if [[ "$size" =~ ^[0-9]+$ ]]; then
        family="${input% *}"
    else
        size=11
        family="$input"
    fi
    case "$family" in
        *" Bold") family="${family% Bold}"; weight=75 ;;
    esac
    printf '%s,%s,-1,5,%s,0,0,0,0,0' "$family" "$size" "$weight"
}

# ------------------------------------------------------------------------------
# 1. GERÇEK SİSTEM AKSİYONLARI VE UYGULAYICILAR (CALLBACKS - ÇOKLU MASAÜSTÜ)
# ------------------------------------------------------------------------------

# --- SEKME 1: PANEL VE SAAT UYGULA ---
if [ "$1" == "--apply-panel" ]; then
    if [ "${MELES_MACOS_SESSION:-0}" = "1" ]; then
        ayar_sonuc "Meles Aqua oturumunda üst menü çubuğu düzeni sabittir."
        exit 0
    fi
    POS_LABEL="$2"
    STIL="$3"
    BOYUT="$4"
    OPAKLIK="$5"
    OTO_GIZLE="$6"
    ARCMENU_STIL="$7"
    SAAT_24="$8"
    SANIYE="$9"
    TARIH="${10}"
    HAFTAGUN="${11}"
    ETIKET_MODU="${12:-}"
    BASLAT_KONUM="${13:-}"
    case "$POS_LABEL" in
        "Üst (Horizontal)") KONUM="TOP" ;;
        "Sol (Vertical)") KONUM="LEFT" ;;
        "Sağ (Vertical)") KONUM="RIGHT" ;;
        "Alt (Horizontal)"|"") KONUM="BOTTOM" ;;
        *) KONUM="" ;;
    esac
    [ -n "$KONUM" ] || KONUM="BOTTOM"
    WANT_LABELS=false
    case "$ETIKET_MODU" in
        *Etiket*|*etiket*) WANT_LABELS=true ;;
    esac
    case "$BASLAT_KONUM" in
        "Ortada"*|*Ortada*) MENU_CENTER=true ;;
        *) MENU_CENTER=false ;;
    esac

    if [ "$MELES_AKTIF_MASAUSTU" = "xfce" ]; then
        # Tek tam genişlikli panel: başlat menüsü solda, görev listesi iki
        # şeffaf ayırıcı arasında ortada, sistem tepsisi ve saat sağda.
        case "$KONUM" in
            TOP)    XF_POS="p=11;x=0;y=0"; XF_MODE=0 ;;
            LEFT)   XF_POS="p=5;x=0;y=0";  XF_MODE=1 ;;
            RIGHT)  XF_POS="p=1;x=0;y=0";  XF_MODE=1 ;;
            *)      XF_POS="p=12;x=0;y=0"; XF_MODE=0 ;;
        esac
        xfconf_set xfce4-panel /panels/panel-1/position string "$XF_POS"
        xfconf_set xfce4-panel /panels/panel-1/mode uint "$XF_MODE"
        xfconf_set xfce4-panel /panels/panel-1/length double 1
        xfconf_set xfce4-panel /panels/panel-1/length-adjust bool false
        xfconf_set xfce4-panel /panels/panel-1/position-locked bool true
        if [[ "$BOYUT" =~ ^[0-9]+$ ]] && [ "$BOYUT" -ge 20 ] && [ "$BOYUT" -le 72 ]; then
            xfconf_set xfce4-panel /panels/panel-1/size uint "$BOYUT"
        fi
        if [ "$OTO_GIZLE" = "TRUE" ]; then
            xfconf_set xfce4-panel /panels/panel-1/autohide-behavior uint 1
        else
            xfconf_set xfce4-panel /panels/panel-1/autohide-behavior uint 0
        fi
        if [[ "$OPAKLIK" =~ ^[0-9]+$ ]]; then
            XF_ALFA=$(awk "BEGIN {printf \"%.2f\", $OPAKLIK/100}")
            xfconf_set_rgba xfce4-panel /panels/panel-1/background-rgba 0.043 0.063 0.106 "$XF_ALFA"
        fi
        case "$STIL" in
            "Kompakt İş İstasyonu")
                xfconf_set xfce4-panel /plugins/plugin-3/grouping uint 1
                xfconf_set xfce4-panel /plugins/plugin-3/flat-buttons bool true
                xfconf_set xfce4-panel /plugins/plugin-3/show-handle bool false
                ;;
            *)
                xfconf_set xfce4-panel /plugins/plugin-3/grouping uint 1
                xfconf_set xfce4-panel /plugins/plugin-3/flat-buttons bool true
                ;;
        esac
        if [ "$WANT_LABELS" = "true" ]; then
            xfconf_set xfce4-panel /plugins/plugin-3/show-labels bool true
        else
            xfconf_set xfce4-panel /plugins/plugin-3/show-labels bool false
        fi
        # Saat biçimi ve tarih (plugin-7 clock)
        if [ "$SAAT_24" = "12 Saat (AM/PM)" ]; then
            XF_TIME="%I:%M %p"
        else
            XF_TIME="%H:%M"
        fi
        [ "$SANIYE" = "TRUE" ] && XF_TIME="${XF_TIME}:%S"
        XF_FMT="$XF_TIME"
        [ "$TARIH" = "TRUE" ] && XF_FMT="$XF_FMT\n%d.%m.%Y"
        [ "$HAFTAGUN" = "TRUE" ] && XF_FMT="$XF_FMT\n%A"
        xfconf_set xfce4-panel /plugins/plugin-7/digital-format string "$XF_FMT"
        xfconf_set xfce4-panel /plugins/plugin-7/mode uint 2
        ayar_sonuc "XFCE panel ve saat ayarları uygulandı."
        [ "${#AYAR_HATALARI[@]}" -eq 0 ]
        exit $?
    fi

    if [ "$MELES_AKTIF_MASAUSTU" = "kde" ]; then
        case "$KONUM" in
            TOP) KDE_LOC="top" ;;
            LEFT) KDE_LOC="left" ;;
            RIGHT) KDE_LOC="right" ;;
            *) KDE_LOC="bottom" ;;
        esac
        KDE_H=40
        if [[ "$BOYUT" =~ ^[0-9]+$ ]] && [ "$BOYUT" -ge 20 ] && [ "$BOYUT" -le 72 ]; then
            KDE_H="$BOYUT"
        fi
        if [ "$OTO_GIZLE" = "TRUE" ]; then KDE_HIDING="autohide"; else KDE_HIDING="none"; fi
        KDE_JS=$(cat <<'KDEJS_EOF'
(function(){
  var p = panelById(panelIds[0]);
  if (!p) { return; }
  p.location = "__LOC__";
  p.alignment = "center";
  p.height = __HEIGHT__;
  p.hiding = "__HIDING__";
  var g = screenGeometry(p.screen);
  var vertical = (p.location === "left" || p.location === "right");
  var full = vertical ? g.height : g.width;
  p.minimumLength = full;
  p.maximumLength = full;
  var wantLabels = __LABELS__;
  var startIcon = "/usr/share/icons/meleslogo.svg";

  function writeGeneral(w, key, val) { w.currentConfigGroup = ["General"]; w.writeConfig(key, val); }
  function writeAppearance(w, key, val) { w.currentConfigGroup = ["Appearance"]; w.writeConfig(key, val); }

  var w = p.widgets();
  var hasSpacer = false, hasKickoff = false, hasTray = false, hasClock = false;
  var kickoff = null, task = null, clock = null, taskType = "";
  for (var i = 0; i < w.length; i++) {
    var t = w[i].type;
    if (t === "org.kde.plasma.panelspacer") { hasSpacer = true; }
    else if (t === "org.kde.plasma.kickoff" || t === "org.kde.plasma.kicker" || t === "org.kde.plasma.kickerdash") { hasKickoff = true; kickoff = w[i]; }
    else if (t === "org.kde.plasma.icontasks" || t === "org.kde.plasma.taskmanager") { task = w[i]; taskType = t; }
    else if (t === "org.kde.plasma.systemtray") { hasTray = true; }
    else if (t === "org.kde.plasma.digitalclock") { hasClock = true; clock = w[i]; }
  }
  var wantTaskType = wantLabels ? "org.kde.plasma.taskmanager" : "org.kde.plasma.icontasks";
  var needRebuild = !hasSpacer || !hasKickoff || !task || !hasTray || !hasClock || taskType !== wantTaskType;
  if (needRebuild) {
    for (var j = w.length - 1; j >= 0; j--) { w[j].remove(); }
    var k = p.addWidget("org.kde.plasma.kickoff");
    writeGeneral(k, "icon", startIcon);
    var sp1 = p.addWidget("org.kde.plasma.panelspacer");
    writeGeneral(sp1, "expanding", true);
    var tk = p.addWidget(wantTaskType);
    writeGeneral(tk, "fill", "false");
    var sp2 = p.addWidget("org.kde.plasma.panelspacer");
    writeGeneral(sp2, "expanding", true);
    p.addWidget("org.kde.plasma.systemtray");
    var clk = p.addWidget("org.kde.plasma.digitalclock");
    writeAppearance(clk, "use24hFormat", __H24__);
    writeAppearance(clk, "showSeconds", __SEC__);
    writeAppearance(clk, "showDate", __DATE__);
  } else {
    writeGeneral(kickoff, "icon", startIcon);
    writeGeneral(task, "fill", "false");
    writeAppearance(clock, "use24hFormat", __H24__);
    writeAppearance(clock, "showSeconds", __SEC__);
    writeAppearance(clock, "showDate", __DATE__);
  }
})()
KDEJS_EOF
)
        KDE_JS="${KDE_JS/__LOC__/$KDE_LOC}"
        KDE_JS="${KDE_JS/__HEIGHT__/$KDE_H}"
        KDE_JS="${KDE_JS/__HIDING__/$KDE_HIDING}"
        if [ "$WANT_LABELS" = "true" ]; then KDE_JS="${KDE_JS/__LABELS__/true}"; else KDE_JS="${KDE_JS/__LABELS__/false}"; fi
        if [ "$SAAT_24" = "12 Saat (AM/PM)" ]; then KDE_JS="${KDE_JS/__H24__/1}"; else KDE_JS="${KDE_JS/__H24__/2}"; fi
        if [ "$SANIYE" = "TRUE" ]; then KDE_JS="${KDE_JS/__SEC__/true}"; else KDE_JS="${KDE_JS/__SEC__/false}"; fi
        if [ "$TARIH" = "TRUE" ]; then KDE_JS="${KDE_JS/__DATE__/true}"; else KDE_JS="${KDE_JS/__DATE__/false}"; fi
        plasma_js "$KDE_JS"
        ayar_sonuc "KDE Plasma panel ve saat ayarları uygulandı."
        [ "${#AYAR_HATALARI[@]}" -eq 0 ]
        exit $?
    fi

    # --- GNOME (Dash-to-Panel + ArcMenu) ---
    gsettings set org.gnome.shell.extensions.dash-to-panel panel-position "$KONUM"
    if [ "$STIL" == "Modern Docklike İkon Modu" ]; then
        gsettings set org.gnome.shell.extensions.dash-to-panel appicon-margin 4
        gsettings set org.gnome.shell.extensions.dash-to-panel appicon-padding 6
    elif [ "$STIL" == "Standart Görev Listesi" ]; then
        gsettings set org.gnome.shell.extensions.dash-to-panel appicon-margin 2
        gsettings set org.gnome.shell.extensions.dash-to-panel appicon-padding 4
    elif [ "$STIL" == "Kompakt İş İstasyonu" ]; then
        gsettings set org.gnome.shell.extensions.dash-to-panel appicon-margin 1
        gsettings set org.gnome.shell.extensions.dash-to-panel appicon-padding 2
    fi

    if [[ "$BOYUT" =~ ^[0-9]+$ ]] && [ "$BOYUT" -ge 20 ] && [ "$BOYUT" -le 72 ]; then
        gsettings set org.gnome.shell.extensions.dash-to-panel panel-size "$BOYUT"
    fi

    if [[ "$OPAKLIK" =~ ^[0-9]+$ ]]; then
        OP_VAL=$(awk "BEGIN {printf \"%.2f\", $OPAKLIK/100}")
        gsettings set org.gnome.shell.extensions.dash-to-panel trans-use-custom-opacity true
        gsettings set org.gnome.shell.extensions.dash-to-panel trans-panel-opacity "$OP_VAL"
    fi

    if [ "$OTO_GIZLE" == "TRUE" ]; then
        gsettings set org.gnome.shell.extensions.dash-to-panel intellihide true
    elif [ "$OTO_GIZLE" == "FALSE" ]; then
        gsettings set org.gnome.shell.extensions.dash-to-panel intellihide false
    fi

    if [ -n "$ARCMENU_STIL" ] && [ "$ARCMENU_STIL" != "Mevcut Düzeni Koru" ]; then
        gsettings set org.gnome.shell.extensions.arcmenu menu-layout "$ARCMENU_STIL"
    fi

    if [ "$WANT_LABELS" = "true" ]; then
        gsettings set org.gnome.shell.extensions.dash-to-panel group-apps false
    else
        gsettings set org.gnome.shell.extensions.dash-to-panel group-apps true
    fi
    if [ "$MENU_CENTER" = "true" ]; then
        gsettings set org.gnome.shell.extensions.arcmenu position-in-panel 'Center'
        gsettings set org.gnome.shell.extensions.arcmenu force-menu-location 'BottomCentered'
        gsettings set org.gnome.shell.extensions.arcmenu menu-position-alignment 50
    else
        gsettings set org.gnome.shell.extensions.arcmenu position-in-panel 'Left'
        gsettings set org.gnome.shell.extensions.arcmenu force-menu-location 'Off'
        gsettings set org.gnome.shell.extensions.arcmenu menu-position-alignment 0
    fi

    if [ "$SAAT_24" == "12 Saat (AM/PM)" ]; then
        gsettings set org.gnome.desktop.interface clock-format '12h'
    elif [ "$SAAT_24" == "24 Saat" ]; then
        gsettings set org.gnome.desktop.interface clock-format '24h'
    fi
    [ "$SANIYE" == "TRUE" ] && gsettings set org.gnome.desktop.interface clock-show-seconds true || { [ "$SANIYE" == "FALSE" ] && gsettings set org.gnome.desktop.interface clock-show-seconds false; }
    [ "$TARIH" == "TRUE" ] && gsettings set org.gnome.desktop.interface clock-show-date true || { [ "$TARIH" == "FALSE" ] && gsettings set org.gnome.desktop.interface clock-show-date false; }
    [ "$HAFTAGUN" == "TRUE" ] && gsettings set org.gnome.desktop.interface clock-show-weekday true || { [ "$HAFTAGUN" == "FALSE" ] && gsettings set org.gnome.desktop.interface clock-show-weekday false; }

    gnome-extensions enable dash-to-panel@jderose9.github.com 2>/dev/null || true

    ayar_sonuc "Panel ve saat ayarları uygulandı."
    [ "${#AYAR_HATALARI[@]}" -eq 0 ]
    exit $?

# --- PANEL YEDEKLE / GERİ YÜKLE ---
elif [ "$1" == "--backup-panel" ]; then
    STAMP="$(date +%d.%m.%Y_%H.%M.%S)"
    if [ "$MELES_AKTIF_MASAUSTU" = "xfce" ]; then
        BACKUP_FILE="$BACKUP_DIR/xfce_panel_${STAMP}.xml"
        SRC="$HOME/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml"
        if [ -f "$SRC" ]; then
            cp "$SRC" "$BACKUP_FILE" || AYAR_HATALARI+=("XFCE panel dosyası kopyalanamadı")
        elif command -v xfconf-query >/dev/null 2>&1; then
            xfconf-query -c xfce4-panel -l -v > "$BACKUP_FILE" 2>/dev/null || AYAR_HATALARI+=("XFCE panel ayarları yedeklenemedi")
        else
            AYAR_HATALARI+=("XFCE panel ayarları bulunamadı")
        fi
    elif [ "$MELES_AKTIF_MASAUSTU" = "kde" ]; then
        BACKUP_FILE="$BACKUP_DIR/kde_plasma_panel_${STAMP}.conf"
        SRC="$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc"
        if [ -f "$SRC" ]; then
            cp "$SRC" "$BACKUP_FILE" || AYAR_HATALARI+=("KDE panel yapılandırması kopyalanamadı")
        else
            AYAR_HATALARI+=("KDE panel yapılandırması bulunamadı")
        fi
    else
        BACKUP_FILE="$BACKUP_DIR/dtp_backup_${STAMP}.dconf"
        if ! dconf dump /org/gnome/shell/extensions/dash-to-panel/ > "$BACKUP_FILE"; then
            AYAR_HATALARI+=("Panel ayarları yedeklenemedi")
            rm -f "$BACKUP_FILE"
        fi
    fi
    if [ "${#AYAR_HATALARI[@]}" -eq 0 ]; then
        yad --info --text="Panel yedeği alındı:\n$BACKUP_FILE" --center --timeout=3
        exit 0
    fi
    ayar_sonuc "Panel yedeği alınamadı."
    exit 1

elif [ "$1" == "--reset-panel" ]; then
    if [ "${MELES_MACOS_SESSION:-0}" = "1" ]; then
        ayar_sonuc "Meles Aqua oturumunda üst menü çubuğu düzeni sabittir."
        exit 0
    elif [ "$MELES_AKTIF_MASAUSTU" = "xfce" ]; then
        # Tek tam genişlikli alt panele sıfırla; eski üç panelli düzeni kaldır.
        SKEL_PANEL="/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml"
        PANEL_XML="$HOME/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml"
        if [ -f "$SKEL_PANEL" ]; then
            mkdir -p "$(dirname "$PANEL_XML")"
            pkill -x xfconfd 2>/dev/null || true
            sleep 0.4
            if ! cp -f "$SKEL_PANEL" "$PANEL_XML" 2>/dev/null; then
                AYAR_HATALARI+=("XFCE panel dosyası sıfırlanamadı")
            fi
        else
            xfconf_set xfce4-panel /panels/panel-1/position string "p=12;x=0;y=0"
            xfconf_set xfce4-panel /panels/panel-1/mode uint 0
            xfconf_set xfce4-panel /panels/panel-1/size uint 44
            xfconf_set xfce4-panel /panels/panel-1/length double 1
            xfconf_set xfce4-panel /panels/panel-1/length-adjust bool false
            xfconf_set xfce4-panel /panels/panel-1/position-locked bool true
            xfconf_set xfce4-panel /panels/panel-1/autohide-behavior uint 0
            xfconf_set_rgba xfce4-panel /panels/panel-1/background-rgba 0.043 0.063 0.106 0.96
            xfconf_set xfce4-panel /plugins/plugin-3/grouping uint 1
            xfconf_set xfce4-panel /plugins/plugin-3/flat-buttons bool true
            xfconf_set xfce4-panel /plugins/plugin-3/show-labels bool false
            xfconf_set xfce4-panel /plugins/plugin-3/show-handle bool false
            xfconf_set xfce4-panel /plugins/plugin-7/digital-format string "%H:%M\n%d.%m.%Y"
            xfconf_set xfce4-panel /plugins/plugin-7/mode uint 2
        fi
        rm -f "$HOME/.cache/sessions/xfce4-panel-"* 2>/dev/null || true
        if command -v xfce4-panel >/dev/null 2>&1; then
            pkill -x xfce4-panel 2>/dev/null || true
            (sleep 1; nohup xfce4-panel >/dev/null 2>&1 &) &
        fi
    elif [ "$MELES_AKTIF_MASAUSTU" = "kde" ]; then
        KDE_JS_RESET=$(cat <<'KDEJS_RESET_EOF'
(function(){
  var p = panelById(panelIds[0]);
  if (!p) { return; }
  p.location = "bottom";
  p.alignment = "center";
  p.height = 40;
  p.hiding = "none";
  var g = screenGeometry(p.screen);
  p.minimumLength = g.width;
  p.maximumLength = g.width;
  var startIcon = "/usr/share/icons/meleslogo.svg";

  function writeGeneral(w, key, val) { w.currentConfigGroup = ["General"]; w.writeConfig(key, val); }
  function writeAppearance(w, key, val) { w.currentConfigGroup = ["Appearance"]; w.writeConfig(key, val); }

  var w = p.widgets();
  var hasSpacer = false, hasKickoff = false, kickoff = null, task = null, hasTray = false, hasClock = false;
  for (var i = 0; i < w.length; i++) {
    var t = w[i].type;
    if (t === "org.kde.plasma.panelspacer") { hasSpacer = true; }
    else if (t === "org.kde.plasma.kickoff" || t === "org.kde.plasma.kicker" || t === "org.kde.plasma.kickerdash") { hasKickoff = true; kickoff = w[i]; }
    else if (t === "org.kde.plasma.icontasks") { task = w[i]; }
    else if (t === "org.kde.plasma.systemtray") { hasTray = true; }
    else if (t === "org.kde.plasma.digitalclock") { hasClock = true; }
  }
  if (!hasSpacer || !hasKickoff || !task || !hasTray || !hasClock) {
    for (var j = w.length - 1; j >= 0; j--) { w[j].remove(); }
    var k = p.addWidget("org.kde.plasma.kickoff");
    writeGeneral(k, "icon", startIcon);
    var sp1 = p.addWidget("org.kde.plasma.panelspacer");
    writeGeneral(sp1, "expanding", true);
    var it = p.addWidget("org.kde.plasma.icontasks");
    writeGeneral(it, "fill", "false");
    var sp2 = p.addWidget("org.kde.plasma.panelspacer");
    writeGeneral(sp2, "expanding", true);
    p.addWidget("org.kde.plasma.systemtray");
    var clk = p.addWidget("org.kde.plasma.digitalclock");
    writeAppearance(clk, "use24hFormat", 2);
    writeAppearance(clk, "showSeconds", true);
    writeAppearance(clk, "showDate", true);
  } else {
    writeGeneral(kickoff, "icon", startIcon);
    writeGeneral(task, "fill", "false");
  }
})()
KDEJS_RESET_EOF
)
        plasma_js "$KDE_JS_RESET"
    else
        dconf reset -f /org/gnome/shell/extensions/dash-to-panel/ ||
            AYAR_HATALARI+=("Panel ayarları sıfırlanamadı")
        gsettings set org.gnome.shell.extensions.dash-to-panel panel-position 'BOTTOM'
        gsettings set org.gnome.shell.extensions.dash-to-panel panel-size 32
        gsettings set org.gnome.shell.extensions.dash-to-panel trans-use-custom-bg true
        gsettings set org.gnome.shell.extensions.dash-to-panel trans-bg-color '#000000'
        gsettings set org.gnome.shell.extensions.dash-to-panel trans-use-custom-opacity true
        gsettings set org.gnome.shell.extensions.dash-to-panel trans-panel-opacity 0.96
        gsettings set org.gnome.shell.extensions.dash-to-panel group-apps true
        gsettings set org.gnome.shell.extensions.arcmenu position-in-panel 'Center'
        gsettings set org.gnome.shell.extensions.arcmenu force-menu-location 'BottomCentered'
        gsettings set org.gnome.shell.extensions.arcmenu menu-position-alignment 50
    fi
    ayar_sonuc "Varsayılan Meles Titanium paneline dönüldü."
    [ "${#AYAR_HATALARI[@]}" -eq 0 ]
    exit $?

# --- TEMA ÖNİZLEME (GÖRSEL) ---
elif [ "$1" == "--onizle-tema" ]; then
    TEMA_ADI="$2"
    ONIZLEME="/tmp/meles-tema-onizleme.png"
    case "$TEMA_ADI" in
        Titanium*) ARKA="#0f141b"; ON="#f8fafc"; VURGU="#38bdf8"; PANEL="#11151b" ;;
        Obsidian*) ARKA="#000000"; ON="#ffffff"; VURGU="#94a3b8"; PANEL="#000000" ;;
        Midnight*) ARKA="#091224"; ON="#e2e8f0"; VURGU="#60a5fa"; PANEL="#0f1b33" ;;
        Nord*)     ARKA="#2e3440"; ON="#eceff4"; VURGU="#88c0d0"; PANEL="#242933" ;;
        Clean*)    ARKA="#f8fafc"; ON="#0f172a"; VURGU="#0284c7"; PANEL="#e2e8f0" ;;
        *)         ARKA="#101418"; ON="#ffffff"; VURGU="#38bdf8"; PANEL="#1e293b" ;;
    esac

    if command -v convert >/dev/null 2>&1; then
        convert -size 720x420 xc:"$ARKA" \
            -fill "$ON" -draw 'roundrectangle 48,56 420,268 18,18' \
            -fill "$VURGU" -draw 'rectangle 48,56 420,92' \
            -fill "$ARKA" -draw 'rectangle 76,124 300,140' \
            -fill "$ARKA" -draw 'rectangle 76,158 340,174' \
            -fill "$ARKA" -draw 'rectangle 76,192 260,208' \
            -fill "$VURGU" -draw 'roundrectangle 300,228 392,250 10,10' \
            -fill "$PANEL" -draw 'rectangle 0,344 720,420' \
            -fill "$VURGU" -draw 'rectangle 0,344 86,354' \
            -fill "$ON" -draw 'roundrectangle 64,362 96,392 8,8' \
            -fill "$ON" -draw 'roundrectangle 112,362 144,392 8,8' \
            -fill "$ON" -draw 'roundrectangle 160,362 192,392 8,8' \
            -fill "$VURGU" -font DejaVu-Sans-Bold -pointsize 28 \
            -gravity north -annotate +0+296 "$TEMA_ADI" \
            -type TrueColor "$ONIZLEME" 2>/dev/null
    fi

    if [ -f "$ONIZLEME" ] && command -v yad >/dev/null 2>&1; then
        yad --picture --filename="$ONIZLEME" --size=fit \
            --title="Tema Önizlemesi - $TEMA_ADI" \
            --width=760 --height=520 --center \
            --text="<b>$TEMA_ADI</b>\nBu önizleme temasının renk paletini gösterir." \
            --button="Tamam:0" >/dev/null 2>&1
    elif command -v yad >/dev/null 2>&1; then
        yad --info --title="Tema Önizlemesi" --center \
            --text="<b>$TEMA_ADI</b>\nGörsel önizleme için ImageMagick (convert) kurulu değil." \
            --timeout=3 --no-buttons >/dev/null 2>&1
    fi
    exit 0

# --- SEKME 2: TEMA & DUVAR KAĞIDI UYGULA ---
elif [ "$1" == "--apply-theme" ]; then
    GTK_SEC="$2"
    ICON_SEC="$3"
    CURSOR_SEC="$4"
    PRESET="$5"
    DARK_CHK="$6"
    WALLPAPER_SEC="$7"

    case "$PRESET" in
        "Ayarlarımı Koru (Mevcut tema)") PRESET="Ayarlarımı Koru" ;;
        "Titanium Dark (Varsayılan, Koyu)") PRESET="Titanium Dark (Varsayılan)" ;;
        "Obsidian Pure Black (Siyah, Tam Opaque)") PRESET="Obsidian Pure Black" ;;
        "Midnight Blue (Derin Mavi Gece)") PRESET="Midnight Blue" ;;
        "Nord Slate (Soğuk Kuzey Gri-Mavi)") PRESET="Nord Slate" ;;
        "Clean Light (Açık, Beyaz)") PRESET="Clean Light" ;;
    esac

    HAS_WALLPAPER=false
    if [ -n "$WALLPAPER_SEC" ] && [ "$WALLPAPER_SEC" != "Mevcut Duvar Kağıdını Koru" ] && [ -f "$WALLPAPER_SEC" ]; then
        HAS_WALLPAPER=true
    fi

    if [ "$MELES_AKTIF_MASAUSTU" = "xfce" ]; then
        XF_GTK="${GTK_SEC:-Arc-Dark}"
        XF_ICON="${ICON_SEC:-Papirus-Dark}"
        XF_CURSOR="${CURSOR_SEC:-Adwaita}"
        XF_WM_THEME="Arc-Dark"
        case "$PRESET" in
            "Titanium Dark (Varsayılan)")
                XF_GTK="Arc-Dark"; XF_ICON="Papirus-Dark"; XF_WM_THEME="Arc-Dark" ;;
            "Obsidian Pure Black")
                XF_GTK="Adwaita-dark"; XF_ICON="Papirus-Dark"; XF_WM_THEME="Arc-Dark" ;;
            "Midnight Blue"|"Nord Slate")
                XF_GTK="Adwaita-dark"; XF_ICON="Papirus-Dark"; XF_WM_THEME="Arc-Dark" ;;
            "Clean Light")
                XF_GTK="Adwaita"; XF_ICON="Papirus-Dark"; XF_WM_THEME="Default" ;;
        esac
        xfconf_set xsettings /Net/ThemeName string "$XF_GTK"
        xfconf_set xsettings /Net/IconThemeName string "$XF_ICON"
        xfconf_set xsettings /Net/CursorThemeName string "$XF_CURSOR"
        xfconf_set xfwm4 /general/theme string "$XF_WM_THEME"
        if [ "$HAS_WALLPAPER" = "true" ]; then
            XF_WP_SET=0
            while IFS= read -r prop; do
                [ -n "$prop" ] || continue
                if xfconf-query -c xfce4-desktop -p "$prop" -s "$WALLPAPER_SEC" >/dev/null 2>&1; then
                    XF_WP_SET=1
                fi
            done < <(xfconf-query -c xfce4-desktop -l 2>/dev/null | grep 'last-image$' || true)
            if [ "$XF_WP_SET" -eq 0 ]; then
                xfconf_set xfce4-desktop /backdrop/screen0/monitor0/workspace0/last-image string "$WALLPAPER_SEC"
                xfconf_set xfce4-desktop /backdrop/screen0/monitor0/workspace0/image-style int 5
            fi
        fi
        ayar_sonuc "XFCE görünüm teması ve duvar kağıdı uygulandı."
        [ "${#AYAR_HATALARI[@]}" -eq 0 ]
        exit $?
    fi

    if [ "$MELES_AKTIF_MASAUSTU" = "kde" ]; then
        KDE_COLOR=""
        KDE_DESKTOP_THEME=""
        KDE_GTK="${GTK_SEC:-Adwaita-dark}"
        KDE_ICON="${ICON_SEC:-Papirus-Dark}"
        KDE_CURSOR="${CURSOR_SEC:-Adwaita}"
        case "$PRESET" in
            "Titanium Dark (Varsayılan)")
                KDE_COLOR="MelesDark"; KDE_DESKTOP_THEME="breeze-dark"; KDE_GTK="Adwaita-dark"; KDE_ICON="Papirus-Dark" ;;
            "Obsidian Pure Black")
                KDE_COLOR="MelesDark"; KDE_DESKTOP_THEME="breeze-dark"; KDE_GTK="Adwaita-dark"; KDE_ICON="Papirus-Dark" ;;
            "Midnight Blue"|"Nord Slate")
                KDE_COLOR="MelesDark"; KDE_DESKTOP_THEME="breeze-dark"; KDE_GTK="Adwaita-dark"; KDE_ICON="Papirus-Dark" ;;
            "Clean Light")
                KDE_COLOR="BreezeLight"; KDE_DESKTOP_THEME="breeze"; KDE_GTK="Adwaita"; KDE_ICON="Papirus" ;;
        esac
        # Meles Aqua ikon paketi GNOME ile aynı kalır: Papirus-Dark.
        if [ "${MELES_MACOS_SESSION:-0}" = "1" ]; then
            KDE_ICON="Papirus-Dark"
        fi
        if [ -n "$KDE_COLOR" ] && command -v plasma-apply-colorscheme >/dev/null 2>&1; then
            plasma-apply-colorscheme "$KDE_COLOR" >/dev/null 2>&1 || plasma-apply-colorscheme BreezeDark >/dev/null 2>&1 || true
            kde_set kdeglobals General ColorScheme "$KDE_COLOR"
        fi
        if [ -n "$KDE_DESKTOP_THEME" ] && command -v plasma-apply-desktoptheme >/dev/null 2>&1; then
            plasma-apply-desktoptheme "$KDE_DESKTOP_THEME" >/dev/null 2>&1 || true
            kde_set plasmarc Theme name "$KDE_DESKTOP_THEME"
        fi
        kde_set kdeglobals Icons Theme "$KDE_ICON"
        kde_set kcminputrc Mouse cursorTheme "$KDE_CURSOR"
        mkdir -p "$HOME/.config/gtk-3.0" "$HOME/.config/gtk-4.0"
        if [ "$DARK_CHK" = "FALSE" ] || [ "$PRESET" = "Clean Light" ]; then
            GTK_DARK_VAL=0
        else
            GTK_DARK_VAL=1
        fi
        cat > "$HOME/.config/gtk-3.0/settings.ini" << GTKINI_EOF
[Settings]
gtk-theme-name=$KDE_GTK
gtk-application-prefer-dark-theme=$GTK_DARK_VAL
gtk-icon-theme-name=$KDE_ICON
gtk-cursor-theme-name=$KDE_CURSOR
gtk-font-name=Inter 10
GTKINI_EOF
        cp "$HOME/.config/gtk-3.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini" 2>/dev/null || true
        if [ "$HAS_WALLPAPER" = "true" ] && command -v plasma-apply-wallpaperimage >/dev/null 2>&1; then
            plasma-apply-wallpaperimage "$WALLPAPER_SEC" >/dev/null 2>&1 || true
        fi
        ayar_sonuc "KDE Plasma görünüm teması ve duvar kağıdı uygulandı."
        [ "${#AYAR_HATALARI[@]}" -eq 0 ]
        exit $?
    fi

    # --- GNOME ---
    if [ "$PRESET" == "Ayarlarımı Koru" ]; then
        [ -z "$GTK_SEC" ] || gsettings set org.gnome.desktop.interface gtk-theme "$GTK_SEC"
        [ -z "$ICON_SEC" ] || gsettings set org.gnome.desktop.interface icon-theme "$ICON_SEC"
        [ -z "$CURSOR_SEC" ] || gsettings set org.gnome.desktop.interface cursor-theme "$CURSOR_SEC"
        if [ "$DARK_CHK" == "TRUE" ]; then
            gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
        else
            gsettings set org.gnome.desktop.interface color-scheme 'prefer-light'
        fi
    elif [ "$PRESET" == "Titanium Dark (Varsayılan)" ]; then
        gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark'
        gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
        gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark'
        gsettings set org.gnome.shell.extensions.dash-to-panel trans-bg-color '#11151b'
    elif [ "$PRESET" == "Obsidian Pure Black" ]; then
        gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark'
        gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
        gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark'
        gsettings set org.gnome.shell.extensions.dash-to-panel trans-use-custom-bg true
        gsettings set org.gnome.shell.extensions.dash-to-panel trans-bg-color '#000000'
        gsettings set org.gnome.shell.extensions.dash-to-panel trans-use-custom-opacity true
        gsettings set org.gnome.shell.extensions.dash-to-panel trans-panel-opacity 1.0
    elif [ "$PRESET" == "Midnight Blue" ]; then
        gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark'
        gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
        gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark'
        gsettings set org.gnome.shell.extensions.dash-to-panel trans-use-custom-bg true
        gsettings set org.gnome.shell.extensions.dash-to-panel trans-bg-color '#0b162c'
        gsettings set org.gnome.shell.extensions.dash-to-panel trans-use-custom-opacity true
        gsettings set org.gnome.shell.extensions.dash-to-panel trans-panel-opacity 0.92
    elif [ "$PRESET" == "Nord Slate" ]; then
        gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark'
        gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
        gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark'
        gsettings set org.gnome.shell.extensions.dash-to-panel trans-use-custom-bg true
        gsettings set org.gnome.shell.extensions.dash-to-panel trans-bg-color '#242933'
        gsettings set org.gnome.shell.extensions.dash-to-panel trans-use-custom-opacity true
        gsettings set org.gnome.shell.extensions.dash-to-panel trans-panel-opacity 0.95
    elif [ "$PRESET" == "Clean Light" ]; then
        gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita'
        gsettings set org.gnome.desktop.interface color-scheme 'prefer-light'
        gsettings set org.gnome.desktop.interface icon-theme 'Papirus'
        gsettings set org.gnome.shell.extensions.dash-to-panel trans-bg-color '#e2e8f0'
    fi

    if [ "$HAS_WALLPAPER" = "true" ]; then
        gsettings set org.gnome.desktop.background picture-uri "file://$WALLPAPER_SEC"
        gsettings set org.gnome.desktop.background picture-uri-dark "file://$WALLPAPER_SEC"
    fi

    ayar_sonuc "Görünüm teması ve duvar kağıdı uygulandı."
    [ "${#AYAR_HATALARI[@]}" -eq 0 ]
    exit $?

# --- SEKME 3: KOMPOZİTÖR & PENCERE DAVRANIŞI ---
elif [ "$1" == "--apply-compositor" ]; then
    ANIM="$2"
    TILING="$3"
    CENTER="$4"
    BTN_LAYOUT="$5"
    DYN_WS="$6"
    FOCUS_MODE="$7"
    AUTO_RAISE="$8"

    if [ "$MELES_AKTIF_MASAUSTU" = "xfce" ]; then
        if [ "$ANIM" = "TRUE" ]; then
            xfconf_set xfwm4 /general/use_compositing bool true
        else
            xfconf_set xfwm4 /general/use_compositing bool false
        fi
        XF_TILE=$(bool_lc "$TILING")
        xfconf_set xfwm4 /general/tile_on_move bool "$XF_TILE"
        xfconf_set xfwm4 /general/snap_to_border bool "$XF_TILE"
        xfconf_set xfwm4 /general/snap_to_windows bool "$XF_TILE"
        if [ "$CENTER" = "TRUE" ]; then XF_PLACE="center"; else XF_PLACE="cursor"; fi
        xfconf_set xfwm4 /general/placement_mode string "$XF_PLACE"
        case "$BTN_LAYOUT" in
            "Solda (Meles Aqua Tarzı)") XF_BTN="CHM|O" ;;
            "Yalnızca Kapat Düğmesi") XF_BTN="O|C" ;;
            *) XF_BTN="O|HMC" ;;
        esac
        xfconf_set xfwm4 /general/button_layout string "$XF_BTN"
        case "$FOCUS_MODE" in
            "Tıklama ile Odakla (Varsayılan)") xfconf_set xfwm4 /general/click_to_focus bool true ;;
            *) xfconf_set xfwm4 /general/click_to_focus bool false ;;
        esac
        XF_RAISE=$(bool_lc "$AUTO_RAISE")
        xfconf_set xfwm4 /general/auto_raise bool "$XF_RAISE"
        if [ "$AUTO_RAISE" = "TRUE" ]; then
            xfconf_set xfwm4 /general/auto_raise_delay uint 300
        fi
        ayar_sonuc "XFCE pencere davranışı ayarlandı."
        [ "${#AYAR_HATALARI[@]}" -eq 0 ]
        exit $?
    fi

    if [ "$MELES_AKTIF_MASAUSTU" = "kde" ]; then
        if [ "$ANIM" = "TRUE" ]; then
            kde_set kwinrc KDE AnimationDurationFactor 1
        else
            kde_set kwinrc KDE AnimationDurationFactor 0
        fi
        if [ "$TILING" = "TRUE" ]; then
            kde_set kwinrc Windows ElectricBorderTiling true
            kde_set kwinrc Windows ElectricBorderMaximize true
        else
            kde_set kwinrc Windows ElectricBorderTiling false
            kde_set kwinrc Windows ElectricBorderMaximize false
        fi
        if [ "$CENTER" = "TRUE" ]; then KDE_PLACE="Centered"; else KDE_PLACE="Smart"; fi
        kde_set kwinrc Windows Placement "$KDE_PLACE"
        case "$BTN_LAYOUT" in
            "Solda (Meles Aqua Tarzı)") KDE_BTN_L="XIA"; KDE_BTN_R="" ;;
            "Yalnızca Kapat Düğmesi") KDE_BTN_L=""; KDE_BTN_R="X" ;;
            *) KDE_BTN_L=""; KDE_BTN_R="IAX" ;;
        esac
        kde_set kwinrc org.kde.kdecoration2 ButtonsOnLeft "$KDE_BTN_L"
        kde_set kwinrc org.kde.kdecoration2 ButtonsOnRight "$KDE_BTN_R"
        kde_set kwinrc Windows DynamicWorkspaces "$(bool_lc "$DYN_WS")"
        case "$FOCUS_MODE" in
            "Tıklama ile Odakla (Varsayılan)") KDE_FOCUS="ClickToFocus" ;;
            *) KDE_FOCUS="FocusFollowsMouse" ;;
        esac
        kde_set kwinrc Windows FocusPolicy "$KDE_FOCUS"
        if [ "$AUTO_RAISE" = "TRUE" ]; then
            kde_set kwinrc Windows AutoRaise true
            kde_set kwinrc Windows AutoRaiseInterval 300
        else
            kde_set kwinrc Windows AutoRaise false
        fi
        kwin_reconfigure
        ayar_sonuc "KDE pencere davranışı ayarlandı."
        [ "${#AYAR_HATALARI[@]}" -eq 0 ]
        exit $?
    fi

    # --- GNOME ---
    [ "$ANIM" == "TRUE" ] && gsettings set org.gnome.desktop.interface enable-animations true || gsettings set org.gnome.desktop.interface enable-animations false
    [ "$TILING" == "TRUE" ] && gsettings set org.gnome.mutter edge-tiling true || gsettings set org.gnome.mutter edge-tiling false
    [ "$CENTER" == "TRUE" ] && gsettings set org.gnome.mutter center-new-windows true || gsettings set org.gnome.mutter center-new-windows false
    [ "$DYN_WS" == "TRUE" ] && gsettings set org.gnome.mutter dynamic-workspaces true || gsettings set org.gnome.mutter dynamic-workspaces false
    [ "$AUTO_RAISE" == "TRUE" ] && gsettings set org.gnome.desktop.wm.preferences auto-raise true || gsettings set org.gnome.desktop.wm.preferences auto-raise false

    case "$BTN_LAYOUT" in
        "Sağda (Windows Tarzı)") gsettings set org.gnome.desktop.wm.preferences button-layout 'appmenu:minimize,maximize,close' ;;
        "Solda (Meles Aqua Tarzı)") gsettings set org.gnome.desktop.wm.preferences button-layout 'close,minimize,maximize:appmenu' ;;
        "Yalnızca Kapat Düğmesi") gsettings set org.gnome.desktop.wm.preferences button-layout 'appmenu:close' ;;
    esac

    case "$FOCUS_MODE" in
        "Tıklama ile Odakla (Varsayılan)") gsettings set org.gnome.desktop.wm.preferences focus-mode 'click' ;;
        "İmleç Üzerindeyken Odakla (Sloppy)") gsettings set org.gnome.desktop.wm.preferences focus-mode 'sloppy' ;;
        "Katı İmleç Takibi (Mouse)") gsettings set org.gnome.desktop.wm.preferences focus-mode 'mouse' ;;
    esac

    ayar_sonuc "Görsel efektler ve pencere davranışı ayarlandı."
    [ "${#AYAR_HATALARI[@]}" -eq 0 ]
    exit $?

# --- SEKME 4: EKRAN, ÖLÇEKLEME VE GECE IŞIĞI ---
elif [ "$1" == "--apply-display" ]; then
    EKRAN="$2"
    COZ="$3"
    PARLAKLIK="$4"
    SCALE_TXT="$5"
    NL_ON="$6"
    NL_TEMP="$7"

    if [ -n "$COZ" ] && [ -n "$EKRAN" ]; then
        xrandr --output "$EKRAN" --mode "$COZ" 2>/dev/null || AYAR_HATALARI+=("$EKRAN ekranında $COZ çözünürlüğü uygulanamadı")
    fi
    if [ -n "$PARLAKLIK" ] && [ -n "$EKRAN" ]; then
        VAL=$(awk "BEGIN {print $PARLAKLIK/100}")
        xrandr --output "$EKRAN" --brightness "$VAL" 2>/dev/null || AYAR_HATALARI+=("$EKRAN ekran parlaklığı ayarlanamadı")
    fi

    if [ "$MELES_AKTIF_MASAUSTU" = "xfce" ]; then
        if [ -n "$SCALE_TXT" ]; then
            XF_DPI=$(awk -v s="$SCALE_TXT" 'BEGIN { printf "%d", 96*s }')
            XF_WIN_SCALE=$(awk -v s="$SCALE_TXT" 'BEGIN { if (s >= 1.5) print 2; else print 1 }')
            xfconf_set xsettings /Xft/DPI int "$XF_DPI"
            xfconf_set xsettings /Gdk/WindowScalingFactor int "$XF_WIN_SCALE"
        fi
        if command -v redshift >/dev/null 2>&1; then
            if [ "$NL_ON" = "TRUE" ]; then
                mkdir -p "$HOME/.config"
                cat > "$HOME/.config/redshift.conf" << RS_EOF
[redshift]
temp-day=${NL_TEMP:-4000}
temp-night=${NL_TEMP:-4000}
location-provider=manual

[manual]
lat=41.0
lon=29.0
RS_EOF
                pkill -x redshift >/dev/null 2>&1 || true
                redshift -x >/dev/null 2>&1 || true
            else
                pkill -x redshift >/dev/null 2>&1 || true
                redshift -x >/dev/null 2>&1 || true
            fi
        fi
        ayar_sonuc "Görüntü ve gece ışığı ayarları uygulandı."
        [ "${#AYAR_HATALARI[@]}" -eq 0 ]
        exit $?
    fi

    if [ "$MELES_AKTIF_MASAUSTU" = "kde" ]; then
        if [ -n "$SCALE_TXT" ]; then
            if command -v kscreen-doctor >/dev/null 2>&1 && [ -n "$EKRAN" ]; then
                kscreen-doctor "output.$EKRAN.scale.$SCALE_TXT" >/dev/null 2>&1 || kde_set kdeglobals KScreen ScaleFactor "$SCALE_TXT"
            else
                kde_set kdeglobals KScreen ScaleFactor "$SCALE_TXT"
            fi
        fi
        if [ "$NL_ON" = "TRUE" ]; then
            kde_set kwinrc NightColor Active true
            kde_set kwinrc NightColor Mode Automatic
            kde_set kwinrc NightColor NightTemperature "${NL_TEMP:-4000}"
        else
            kde_set kwinrc NightColor Active false
        fi
        kwin_reconfigure
        ayar_sonuc "Görüntü ve gece ışığı ayarları uygulandı."
        [ "${#AYAR_HATALARI[@]}" -eq 0 ]
        exit $?
    fi

    # --- GNOME ---
    if [ -n "$SCALE_TXT" ]; then
        gsettings set org.gnome.desktop.interface text-scaling-factor "$SCALE_TXT"
    fi
    [ "$NL_ON" == "TRUE" ] && gsettings set org.gnome.settings-daemon.plugins.color night-light-enabled true || gsettings set org.gnome.settings-daemon.plugins.color night-light-enabled false
    if [[ "$NL_TEMP" =~ ^[0-9]+$ ]]; then
        gsettings set org.gnome.settings-daemon.plugins.color night-light-temperature "$NL_TEMP"
    fi

    ayar_sonuc "Görüntü ve gece ışığı ayarları uygulandı."
    [ "${#AYAR_HATALARI[@]}" -eq 0 ]
    exit $?

# --- SEKME 5: MASAÜSTÜ & DOSYA YÖNETİCİSİ ---
elif [ "$1" == "--apply-desktop" ]; then
    HOME_ICON="$2"
    TRASH_ICON="$3"
    VOL_ICON="$4"
    NET_ICON="$5"
    ICON_BOYUT="$6"
    CORNER="$7"
    SHOW_HIDDEN="$8"

    if [ "$MELES_AKTIF_MASAUSTU" = "xfce" ]; then
        xfconf_set xfdesktop /desktop-icons/style uint 2
        xfconf_set xfdesktop /desktop-icons/file-icons/show-home bool "$(bool_lc "$HOME_ICON")"
        xfconf_set xfdesktop /desktop-icons/file-icons/show-trash bool "$(bool_lc "$TRASH_ICON")"
        xfconf_set xfdesktop /desktop-icons/file-icons/show-removable bool "$(bool_lc "$VOL_ICON")"
        xfconf_set xfdesktop /desktop-icons/file-icons/show-filesystem bool "$(bool_lc "$VOL_ICON")"
        xfconf_set xfdesktop /desktop-icons/file-icons/show-network bool "$(bool_lc "$NET_ICON")"
        case "$ICON_BOYUT" in
            "Küçük (Önerilen)") XF_ISIZE=32 ;;
            "Büyük") XF_ISIZE=64 ;;
            *) XF_ISIZE=48 ;;
        esac
        xfconf_set xfdesktop /desktop-icons/icon-size uint "$XF_ISIZE"
        xfconf_set thunar /misc-show-hidden bool "$(bool_lc "$SHOW_HIDDEN")"
        ayar_sonuc "Masaüstü ve dosya yöneticisi tercihleri güncellendi."
        [ "${#AYAR_HATALARI[@]}" -eq 0 ]
        exit $?
    fi

    if [ "$MELES_AKTIF_MASAUSTU" = "kde" ]; then
        kde_set dolphinrc General ShowHiddenFiles "$(bool_lc "$SHOW_HIDDEN")"
        ayar_sonuc "Masaüstü ve dosya yöneticisi tercihleri güncellendi."
        [ "${#AYAR_HATALARI[@]}" -eq 0 ]
        exit $?
    fi

    # --- GNOME ---
    gnome-extensions enable ding@rastersoft.com 2>/dev/null || true
    [ "$HOME_ICON" == "TRUE" ] && gsettings set org.gnome.shell.extensions.ding show-home true || gsettings set org.gnome.shell.extensions.ding show-home false
    [ "$TRASH_ICON" == "TRUE" ] && gsettings set org.gnome.shell.extensions.ding show-trash true || gsettings set org.gnome.shell.extensions.ding show-trash false
    [ "$VOL_ICON" == "TRUE" ] && gsettings set org.gnome.shell.extensions.ding show-volumes true || gsettings set org.gnome.shell.extensions.ding show-volumes false
    [ "$NET_ICON" == "TRUE" ] && gsettings set org.gnome.shell.extensions.ding show-network-volumes true || gsettings set org.gnome.shell.extensions.ding show-network-volumes false

    case "$ICON_BOYUT" in
        "Küçük (Önerilen)") gsettings set org.gnome.shell.extensions.ding icon-size 'small' ;;
        "Standart") gsettings set org.gnome.shell.extensions.ding icon-size 'standard' ;;
        "Büyük") gsettings set org.gnome.shell.extensions.ding icon-size 'large' ;;
    esac

    case "$CORNER" in
        "Sol Üst") gsettings set org.gnome.shell.extensions.ding start-corner 'top-left' ;;
        "Sağ Üst") gsettings set org.gnome.shell.extensions.ding start-corner 'top-right' ;;
        "Sol Alt") gsettings set org.gnome.shell.extensions.ding start-corner 'bottom-left' ;;
        "Sağ Alt") gsettings set org.gnome.shell.extensions.ding start-corner 'bottom-right' ;;
    esac

    if [ "$SHOW_HIDDEN" == "TRUE" ]; then
        gsettings_quiet set org.gtk.Settings.FileChooser show-hidden true
        gsettings_quiet set org.gnome.nautilus.preferences show-hidden-files true
    else
        gsettings_quiet set org.gtk.Settings.FileChooser show-hidden false
        gsettings_quiet set org.gnome.nautilus.preferences show-hidden-files false
    fi

    ayar_sonuc "Masaüstü ve dosya yöneticisi tercihleri güncellendi."
    [ "${#AYAR_HATALARI[@]}" -eq 0 ]
    exit $?

# --- SEKME 6: YAZI TİPLERİ ---
elif [ "$1" == "--apply-fonts" ]; then
    SYS_FONT="$2"
    DOC_FONT="$3"
    MONO_FONT="$4"
    TITLE_FONT="$5"
    ANTIALIAS="$6"
    HINTING="$7"

    if [ "$MELES_AKTIF_MASAUSTU" = "xfce" ]; then
        [ -n "$SYS_FONT" ] && xfconf_set xsettings /Gtk/FontName string "$SYS_FONT"
        [ -n "$MONO_FONT" ] && xfconf_set xsettings /Gtk/MonospaceFontName string "$MONO_FONT"
        [ -n "$TITLE_FONT" ] && xfconf_set xfwm4 /general/title_font string "$TITLE_FONT"
        case "$ANTIALIAS" in
            none)
                xfconf_set xsettings /Xft/Antialias int 0
                xfconf_set xsettings /Xft/RGBA string none
                ;;
            rgba)
                xfconf_set xsettings /Xft/Antialias int 1
                xfconf_set xsettings /Xft/RGBA string rgb
                ;;
            *)
                xfconf_set xsettings /Xft/Antialias int 1
                xfconf_set xsettings /Xft/RGBA string none
                ;;
        esac
        case "$HINTING" in
            none)
                xfconf_set xsettings /Xft/Hinting int 0
                xfconf_set xsettings /Xft/HintStyle string hintnone
                ;;
            medium)
                xfconf_set xsettings /Xft/Hinting int 1
                xfconf_set xsettings /Xft/HintStyle string hintmedium
                ;;
            full)
                xfconf_set xsettings /Xft/Hinting int 1
                xfconf_set xsettings /Xft/HintStyle string hintfull
                ;;
            *)
                xfconf_set xsettings /Xft/Hinting int 1
                xfconf_set xsettings /Xft/HintStyle string hintslight
                ;;
        esac
        ayar_sonuc "Yazı tipi ayarları uygulandı."
        [ "${#AYAR_HATALARI[@]}" -eq 0 ]
        exit $?
    fi

    if [ "$MELES_AKTIF_MASAUSTU" = "kde" ]; then
        if [ -n "$SYS_FONT" ]; then
            KDE_SYS_SPEC=$(kde_font_spec "$SYS_FONT")
            kde_set kdeglobals General font "$KDE_SYS_SPEC"
            kde_set kdeglobals General menuFont "$KDE_SYS_SPEC"
            kde_set kdeglobals General toolBarFont "$KDE_SYS_SPEC"
            kde_set kdeglobals General smallestReadableFont "$KDE_SYS_SPEC"
        fi
        if [ -n "$MONO_FONT" ]; then
            kde_set kdeglobals General fixed "$(kde_font_spec "$MONO_FONT")"
        fi
        if [ -n "$TITLE_FONT" ]; then
            KDE_TITLE_SPEC=$(kde_font_spec "$TITLE_FONT")
            kde_set kdeglobals WM activeFont "$KDE_TITLE_SPEC"
            kde_set kdeglobals WM inactiveFont "$KDE_TITLE_SPEC"
        fi
        case "$ANTIALIAS" in
            none) KDE_AA=false ;;
            *) KDE_AA=true ;;
        esac
        kde_set kcmfonts General antiAliasing "$KDE_AA"
        case "$HINTING" in
            none) KDE_HINT="hintnone" ;;
            medium) KDE_HINT="hintmedium" ;;
            full) KDE_HINT="hintfull" ;;
            *) KDE_HINT="hintslight" ;;
        esac
        kde_set kcmfonts General hintingStyle "$KDE_HINT"
        if [ "$ANTIALIAS" = "rgba" ]; then
            kde_set kcmfonts General subPixelRender rgb
        else
            kde_set kcmfonts General subPixelRender grayscale
        fi
        ayar_sonuc "Yazı tipi ayarları uygulandı."
        [ "${#AYAR_HATALARI[@]}" -eq 0 ]
        exit $?
    fi

    # --- GNOME ---
    [ -n "$SYS_FONT" ] && gsettings set org.gnome.desktop.interface font-name "$SYS_FONT"
    [ -n "$DOC_FONT" ] && gsettings set org.gnome.desktop.interface document-font-name "$DOC_FONT"
    [ -n "$MONO_FONT" ] && gsettings set org.gnome.desktop.interface monospace-font-name "$MONO_FONT"
    [ -n "$TITLE_FONT" ] && gsettings set org.gnome.desktop.wm.preferences titlebar-font "$TITLE_FONT"
    [ -n "$ANTIALIAS" ] && gsettings set org.gnome.desktop.interface font-antialiasing "$ANTIALIAS"
    [ -n "$HINTING" ] && gsettings set org.gnome.desktop.interface font-hinting "$HINTING"

    ayar_sonuc "Yazı tipi ayarları uygulandı."
    [ "${#AYAR_HATALARI[@]}" -eq 0 ]
    exit $?

# --- SEKME 7: SÜPER TUŞU & FARE / TOUCHPAD ---
elif [ "$1" == "--apply-superkey" ]; then
    HEDEF="$2"
    if [ "$MELES_AKTIF_MASAUSTU" = "xfce" ]; then
        if [ "$HEDEF" = "gnome" ]; then
            XF_SC="xfce4-popup-applicationsmenu"
        else
            XF_SC="xfce4-popup-whiskermenu"
        fi
        xfconf_set xfce4-keyboard-shortcuts /commands/custom/Super_L string "$XF_SC"
        ayar_sonuc "Süper (Win) tuşu XFCE başlat menüsüne bağlandı."
        [ "${#AYAR_HATALARI[@]}" -eq 0 ]
        exit $?
    fi
    if [ "$MELES_AKTIF_MASAUSTU" = "kde" ]; then
        if [ "$HEDEF" = "gnome" ]; then
            KDE_SC="Alt+F1, Alt+F1, Activate Application Launcher"
        else
            KDE_SC="Meta, Meta, Activate Application Launcher"
        fi
        kde_set kglobalshortcutsrc plasmashell "activate application launcher" "$KDE_SC"
        if command -v qdbus >/dev/null 2>&1; then
            qdbus org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel.reloadConfig >/dev/null 2>&1 || true
        elif command -v qdbus-qt5 >/dev/null 2>&1; then
            qdbus-qt5 org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel.reloadConfig >/dev/null 2>&1 || true
        fi
        ayar_sonuc "Süper (Win) tuşu KDE başlat menüsüne bağlandı."
        [ "${#AYAR_HATALARI[@]}" -eq 0 ]
        exit $?
    fi

    # --- GNOME ---
    if [ "$HEDEF" == "arcmenu" ]; then
        gsettings set org.gnome.mutter overlay-key ''
        gsettings set org.gnome.shell.extensions.arcmenu menu-hotkey 'Super_L'
        ayar_sonuc "Süper (Win) tuşu ArcMenu'ye bağlandı."
    elif [ "$HEDEF" == "gnome" ]; then
        gsettings set org.gnome.mutter overlay-key 'Super_L'
        gsettings set org.gnome.shell.extensions.arcmenu menu-hotkey 'Undefined'
        ayar_sonuc "Süper (Win) tuşu GNOME Genel Bakış'a döndürüldü."
    fi
    [ "${#AYAR_HATALARI[@]}" -eq 0 ]
    exit $?

elif [ "$1" == "--apply-input" ]; then
    M_SUPER="$2"
    MOUSE_NAT="$3"
    TP_TAP="$4"
    TP_NAT="$5"
    MOUSE_SPD="$6"

    if [ "$MELES_AKTIF_MASAUSTU" != "gnome" ]; then
        case "$M_SUPER" in
            "ArcMenu (Meles)"|*Meles*) TARGET_SUPER="menu" ;;
            "GNOME Genel Bakış") TARGET_SUPER="overview" ;;
            *) TARGET_SUPER="" ;;
        esac
        if [ -n "$TARGET_SUPER" ]; then
            if [ "$MELES_AKTIF_MASAUSTU" = "xfce" ]; then
                if [ "$TARGET_SUPER" = "menu" ]; then XFSC="xfce4-popup-whiskermenu"; else XFSC="xfce4-popup-applicationsmenu"; fi
                xfconf_set xfce4-keyboard-shortcuts /commands/custom/Super_L string "$XFSC"
            else
                if [ "$TARGET_SUPER" = "menu" ]; then KSC="Meta, Meta, Activate Application Launcher"; else KSC="Alt+F1, Alt+F1, Activate Application Launcher"; fi
                kde_set kglobalshortcutsrc plasmashell "activate application launcher" "$KSC"
            fi
        fi
        if [ "$MELES_AKTIF_MASAUSTU" = "kde" ]; then
            kde_set kcminputrc Mouse XLbInptNaturalScroll "$(bool_lc "$MOUSE_NAT")"
            kde_set kcminputrc Touchpad XLbInptNaturalScroll "$(bool_lc "$TP_NAT")"
            kde_set kcminputrc Touchpad NaturalScroll "$(bool_lc "$TP_NAT")"
            kde_set kcminputrc Touchpad TapToClick "$(bool_lc "$TP_TAP")"
            [ -n "$MOUSE_SPD" ] && kde_set kcminputrc Mouse XLbInptPointerAcceleration "$MOUSE_SPD"
            if command -v qdbus >/dev/null 2>&1; then
                qdbus org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel.reloadConfig >/dev/null 2>&1 || true
            elif command -v qdbus-qt5 >/dev/null 2>&1; then
                qdbus-qt5 org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel.reloadConfig >/dev/null 2>&1 || true
            fi
        fi
        if command -v xinput >/dev/null 2>&1; then
            XF_TAP_VAL=0; [ "$TP_TAP" = "TRUE" ] && XF_TAP_VAL=1
            XF_NAT_VAL=0; [ "$TP_NAT" = "TRUE" ] && XF_NAT_VAL=1
            while IFS= read -r dev; do
                [ -n "$dev" ] || continue
                xinput set-prop "$dev" "libinput Tapping Enabled" "$XF_TAP_VAL" >/dev/null 2>&1 || true
                xinput set-prop "$dev" "libinput Natural Scrolling Enabled" "$XF_NAT_VAL" >/dev/null 2>&1 || true
                [ -n "$MOUSE_SPD" ] && xinput set-prop "$dev" "libinput Accel Speed" "$MOUSE_SPD" >/dev/null 2>&1 || true
            done < <(xinput list --name-only 2>/dev/null || true)
        fi
        ayar_sonuc "Süper tuşu ve giriş aygıtı ayarları uygulandı."
        [ "${#AYAR_HATALARI[@]}" -eq 0 ]
        exit $?
    fi

    # --- GNOME ---
    case "$M_SUPER" in
        "ArcMenu (Meles)")
            gsettings set org.gnome.mutter overlay-key ''
            gsettings set org.gnome.shell.extensions.arcmenu menu-hotkey 'Super_L'
            ;;
        "GNOME Genel Bakış")
            gsettings set org.gnome.mutter overlay-key 'Super_L'
            gsettings set org.gnome.shell.extensions.arcmenu menu-hotkey 'Undefined'
            ;;
    esac

    [ "$MOUSE_NAT" == "TRUE" ] && gsettings set org.gnome.desktop.peripherals.mouse natural-scroll true || gsettings set org.gnome.desktop.peripherals.mouse natural-scroll false
    [ "$TP_TAP" == "TRUE" ] && gsettings set org.gnome.desktop.peripherals.touchpad tap-to-click true || gsettings set org.gnome.desktop.peripherals.touchpad tap-to-click false
    [ "$TP_NAT" == "TRUE" ] && gsettings set org.gnome.desktop.peripherals.touchpad natural-scroll true || gsettings set org.gnome.desktop.peripherals.touchpad natural-scroll false
    if [ -n "$MOUSE_SPD" ]; then
        gsettings set org.gnome.desktop.peripherals.mouse speed "$MOUSE_SPD"
    fi

    ayar_sonuc "Süper tuşu ve giriş aygıtı ayarları uygulandı."
    [ "${#AYAR_HATALARI[@]}" -eq 0 ]
    exit $?

# --- SEKME 8: GÜÇ & PERFORMANS ---
elif [ "$1" == "--apply-power" ]; then
    P_PROF="$2"
    IDLE_SEC="$3"
    AC_SLEEP="$4"
    BAT_SLEEP="$5"
    BAT_PCT="$6"
    CAFFEINE="$7"

    if command -v powerprofilesctl >/dev/null 2>&1; then
        case "$P_PROF" in
            "Yüksek Performans") powerprofilesctl set performance 2>/dev/null || true ;;
            "Dengeli") powerprofilesctl set balanced 2>/dev/null || true ;;
            "Güç Tasarrufu") powerprofilesctl set power-saver 2>/dev/null || true ;;
        esac
    fi

    XF_IDLE_MIN=0
    case "$IDLE_SEC" in
        "Hiçbir Zaman") XF_IDLE_MIN=0 ;;
        "5 Dakika") XF_IDLE_MIN=5 ;;
        "10 Dakika") XF_IDLE_MIN=10 ;;
        "15 Dakika") XF_IDLE_MIN=15 ;;
        "30 Dakika") XF_IDLE_MIN=30 ;;
    esac

    if [ "$MELES_AKTIF_MASAUSTU" = "xfce" ]; then
        xfconf_set xfce4-power-manager /xfce4-power-manager/inactivity-on-ac uint "$XF_IDLE_MIN"
        xfconf_set xfce4-power-manager /xfce4-power-manager/inactivity-on-battery uint "$XF_IDLE_MIN"
        if [ "$AC_SLEEP" = "TRUE" ] && [ "$XF_IDLE_MIN" -gt 0 ]; then XF_ACS=1; else XF_ACS=0; fi
        if [ "$BAT_SLEEP" = "TRUE" ] && [ "$XF_IDLE_MIN" -gt 0 ]; then XF_BATS=1; else XF_BATS=0; fi
        xfconf_set xfce4-power-manager /xfce4-power-manager/inactivity-sleep-mode-on-ac uint "$XF_ACS"
        xfconf_set xfce4-power-manager /xfce4-power-manager/inactivity-sleep-mode-on-battery uint "$XF_BATS"
        if [ "$BAT_PCT" = "TRUE" ]; then XF_PCT=1; else XF_PCT=0; fi
        xfconf_set xfce4-power-manager /xfce4-power-manager/show-panel-label uint "$XF_PCT"
        ayar_sonuc "Güç ve performans ayarları uygulandı."
        [ "${#AYAR_HATALARI[@]}" -eq 0 ]
        exit $?
    fi

    if [ "$MELES_AKTIF_MASAUSTU" = "kde" ]; then
        IDLE_MS=$((XF_IDLE_MIN * 60000))
        kde_set_sub powerdevilrc AC DimDisplay idleTimeout "$IDLE_MS"
        kde_set_sub powerdevilrc AC SuspendSession idleTimeout "$IDLE_MS"
        if [ "$AC_SLEEP" = "TRUE" ] && [ "$XF_IDLE_MIN" -gt 0 ]; then KDE_ACS=1; else KDE_ACS=0; fi
        kde_set_sub powerdevilrc AC SuspendSession suspendType "$KDE_ACS"
        kde_set_sub powerdevilrc Battery DimDisplay idleTimeout "$IDLE_MS"
        kde_set_sub powerdevilrc Battery SuspendSession idleTimeout "$IDLE_MS"
        if [ "$BAT_SLEEP" = "TRUE" ] && [ "$XF_IDLE_MIN" -gt 0 ]; then KDE_BATS=1; else KDE_BATS=0; fi
        kde_set_sub powerdevilrc Battery SuspendSession suspendType "$KDE_BATS"
        KDE_PCT=$(bool_lc "$BAT_PCT")
        KDE_PW_JS=$(cat <<PWJS_EOF
(function(){
  var p = panelById(panelIds[0]);
  if (!p) { return; }
  var ws = p.widgets();
  for (var i = 0; i < ws.length; i++) {
    if (ws[i].type === "org.kde.plasma.battery") {
      ws[i].currentConfigGroup = ["General"];
      ws[i].writeConfig("showPercentage", ${KDE_PCT});
    }
  }
})()
PWJS_EOF
)
        plasma_js "$KDE_PW_JS"
        ayar_sonuc "Güç ve performans ayarları uygulandı."
        [ "${#AYAR_HATALARI[@]}" -eq 0 ]
        exit $?
    fi

    # --- GNOME ---
    case "$IDLE_SEC" in
        "Hiçbir Zaman") gsettings set org.gnome.desktop.session idle-delay 0 ;;
        "5 Dakika") gsettings set org.gnome.desktop.session idle-delay 300 ;;
        "10 Dakika") gsettings set org.gnome.desktop.session idle-delay 600 ;;
        "15 Dakika") gsettings set org.gnome.desktop.session idle-delay 900 ;;
        "30 Dakika") gsettings set org.gnome.desktop.session idle-delay 1800 ;;
    esac

    [ "$AC_SLEEP" == "TRUE" ] && gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-ac-type 'suspend' || gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-ac-type 'nothing'
    [ "$BAT_SLEEP" == "TRUE" ] && gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-battery-type 'suspend' || gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-battery-type 'nothing'
    [ "$BAT_PCT" == "TRUE" ] && gsettings set org.gnome.desktop.interface show-battery-percentage true || gsettings set org.gnome.desktop.interface show-battery-percentage false

    if [ "$CAFFEINE" == "TRUE" ]; then
        gnome-extensions enable caffeine@patapon.info 2>/dev/null || true
    else
        gnome-extensions disable caffeine@patapon.info 2>/dev/null || true
    fi

    ayar_sonuc "Güç ve performans ayarları uygulandı."
    [ "${#AYAR_HATALARI[@]}" -eq 0 ]
    exit $?

# --- SEKME 9: ÇEŞİTLİ & SES & HOSTNAME ---
elif [ "$1" == "--apply-misc" ]; then
    BT_BOOT="$2"
    YENI_NAME="$3"
    OVERAMP="$4"
    EVENT_SND="$5"

    if [ -n "$YENI_NAME" ] && [ "$YENI_NAME" != "$CURRENT_HOSTNAME" ]; then
        pkexec hostnamectl set-hostname "$YENI_NAME" 2>/dev/null || AYAR_HATALARI+=("Bilgisayar adı yönetici yetkisiyle değiştirilemedi")
    fi
    BLUETOOTH_ENABLED=FALSE
    systemctl is-enabled --quiet bluetooth 2>/dev/null && BLUETOOTH_ENABLED=TRUE
    if [ "$BT_BOOT" != "$BLUETOOTH_ENABLED" ]; then
        if [ "$BT_BOOT" == "TRUE" ]; then
            pkexec systemctl enable --now bluetooth 2>/dev/null || AYAR_HATALARI+=("Bluetooth başlatılamadı")
        else
            pkexec systemctl disable --now bluetooth 2>/dev/null || AYAR_HATALARI+=("Bluetooth kapatılamadı")
        fi
    fi

    if [ "$MELES_AKTIF_MASAUSTU" = "xfce" ]; then
        xfconf_set xsettings /Net/EnableEventSounds bool "$(bool_lc "$EVENT_SND")"
        xfconf_set xsettings /Net/EnableInputFeedbackSounds bool "$(bool_lc "$EVENT_SND")"
    elif [ "$MELES_AKTIF_MASAUSTU" = "kde" ]; then
        kde_set kdeglobals General "EventSounds" "$(bool_lc "$EVENT_SND")"
    else
        [ "$OVERAMP" == "TRUE" ] && gsettings_quiet set org.gnome.desktop.sound allow-volume-above-100-percent true || gsettings_quiet set org.gnome.desktop.sound allow-volume-above-100-percent false
        [ "$EVENT_SND" == "TRUE" ] && gsettings_quiet set org.gnome.desktop.sound event-sounds true || gsettings_quiet set org.gnome.desktop.sound event-sounds false
    fi

    ayar_sonuc "Sistem ince ayarları uygulandı."
    [ "${#AYAR_HATALARI[@]}" -eq 0 ]
    exit $?
fi

# GUI Açılışı: PyQt5 mevcutsa kararlı PyQt5 arayüzünü başlat (YAD 0.40 GtkPlug çökmesini önler)
if [ -z "${1:-}" ] && [ "${MELES_FORCE_YAD:-0}" != "1" ] &&
    python3 -c "import PyQt5" >/dev/null 2>&1 && [ -f "$SCRIPT_DIR/meles_ince_ayar_ui.py" ]; then
    export QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-xcb}"
    export QT_XCB_GL_INTEGRATION="${QT_XCB_GL_INTEGRATION:-none}"
    export QT_STYLE_OVERRIDE="${QT_STYLE_OVERRIDE:-Fusion}"
    exec python3 "$SCRIPT_DIR/meles_ince_ayar_ui.py"
fi

# ------------------------------------------------------------------------------
# 2. MEVCUT DEĞERLERİ OKUMA YARDIMCILARI
# ------------------------------------------------------------------------------
KEY=$RANDOM

read_setting() {
    command gsettings get "$@" 2>/dev/null | tr -d "'"
}

checkbox_value() {
    [ "$1" = "true" ] && printf 'TRUE' || printf 'FALSE'
}

first_option() {
    local current="$1"
    local option
    shift
    local result="$current"
    for option in "$@"; do
        [ "$option" = "$current" ] || result+="!$option"
    done
    printf '%s' "$result"
}

first_option_list() {
    local current="$1"
    local options="$2"
    local option
    local result="$current"
    while IFS= read -r option; do
        [ -n "$option" ] && [ "$option" != "$current" ] && result+="!$option"
    done < <(printf '%s\n' "$options" | tr '!' '\n')
    printf '%s' "$result"
}

# --- Sekme 1 Değerleri ---
PANEL_POSITION=$(read_setting org.gnome.shell.extensions.dash-to-panel panel-position)
case "$PANEL_POSITION" in
    TOP) PANEL_POSITION_LABEL="Üst (Horizontal)" ;;
    LEFT) PANEL_POSITION_LABEL="Sol (Vertical)" ;;
    RIGHT) PANEL_POSITION_LABEL="Sağ (Vertical)" ;;
    *) PANEL_POSITION_LABEL="Alt (Horizontal)" ;;
esac
PANEL_OPTIONS=$(first_option "$PANEL_POSITION_LABEL" \
    "Alt (Horizontal)" "Üst (Horizontal)" "Sol (Vertical)" "Sağ (Vertical)")
PANEL_STYLE_OPTIONS="Mevcut Stili Koru!Standart Görev Listesi!Modern Docklike İkon Modu!Kompakt İş İstasyonu"

PANEL_SIZE_VAL=$(read_setting org.gnome.shell.extensions.dash-to-panel panel-size)
[[ "$PANEL_SIZE_VAL" =~ ^[0-9]+$ ]] || PANEL_SIZE_VAL=30

PANEL_OP_RAW=$(read_setting org.gnome.shell.extensions.dash-to-panel trans-panel-opacity)
PANEL_OP_PCT=$(awk -v v="$PANEL_OP_RAW" 'BEGIN { if (v+0 > 0) printf "%d", v*100; else print 100 }')
[[ "$PANEL_OP_PCT" =~ ^[0-9]+$ ]] || PANEL_OP_PCT=100

INTELLIHIDE_CHECK=$(checkbox_value "$(read_setting org.gnome.shell.extensions.dash-to-panel intellihide)")
ARCMENU_CUR=$(read_setting org.gnome.shell.extensions.arcmenu menu-layout)
[ -n "$ARCMENU_CUR" ] || ARCMENU_CUR="Windows"
ARCMENU_OPTIONS=$(first_option "$ARCMENU_CUR" "Windows" "Whisker" "Eleven" "Runner" "Simple" "Modern" "Mevcut Düzeni Koru")

CLOCK_FMT=$(read_setting org.gnome.desktop.interface clock-format)
[ "$CLOCK_FMT" = "12h" ] && CLOCK_FMT_LBL="12 Saat (AM/PM)" || CLOCK_FMT_LBL="24 Saat"
CLOCK_FMT_OPTIONS=$(first_option "$CLOCK_FMT_LBL" "24 Saat" "12 Saat (AM/PM)")
CLOCK_SEC_CHK=$(checkbox_value "$(read_setting org.gnome.desktop.interface clock-show-seconds)")
CLOCK_DATE_CHK=$(checkbox_value "$(read_setting org.gnome.desktop.interface clock-show-date)")
CLOCK_DAY_CHK=$(checkbox_value "$(read_setting org.gnome.desktop.interface clock-show-weekday)")

# --- Sekme 2 Değerleri ---
CURRENT_GTK_THEME=$(read_setting org.gnome.desktop.interface gtk-theme)
[ -n "$CURRENT_GTK_THEME" ] || CURRENT_GTK_THEME="Adwaita-dark"
CURRENT_ICON_THEME=$(read_setting org.gnome.desktop.interface icon-theme)
[ -n "$CURRENT_ICON_THEME" ] || CURRENT_ICON_THEME="Papirus-Dark"
CURRENT_CURSOR_THEME=$(read_setting org.gnome.desktop.interface cursor-theme)
[ -n "$CURRENT_CURSOR_THEME" ] || CURRENT_CURSOR_THEME="Adwaita"
GTK_THEMES=$(first_option_list "$CURRENT_GTK_THEME" "$GTK_THEMES")
ICON_THEMES=$(first_option_list "$CURRENT_ICON_THEME" "$ICON_THEMES")
CURSOR_THEMES=$(first_option_list "$CURRENT_CURSOR_THEME" "$CURSOR_THEMES")
CURRENT_DARK=$(read_setting org.gnome.desktop.interface color-scheme)
DARK_CHECK=$(checkbox_value "$([ "$CURRENT_DARK" = "prefer-dark" ] && echo true || echo false)")
THEME_PRESETS="Ayarlarımı Koru (Mevcut tema)!Titanium Dark (Varsayılan, Koyu)!Obsidian Pure Black (Siyah, Tam Opaque)!Midnight Blue (Derin Mavi Gece)!Nord Slate (Soğuk Kuzey Gri-Mavi)!Clean Light (Açık, Beyaz)"

# --- Sekme 3 Değerleri ---
ANIMATION_CHECK=$(checkbox_value "$(read_setting org.gnome.desktop.interface enable-animations)")
TILING_CHECK=$(checkbox_value "$(read_setting org.gnome.mutter edge-tiling)")
CENTER_CHECK=$(checkbox_value "$(read_setting org.gnome.mutter center-new-windows)")
DYN_WS_CHECK=$(checkbox_value "$(read_setting org.gnome.mutter dynamic-workspaces)")
AUTO_RAISE_CHECK=$(checkbox_value "$(read_setting org.gnome.desktop.wm.preferences auto-raise)")

CUR_BTN_LAYOUT=$(read_setting org.gnome.desktop.wm.preferences button-layout)
case "$CUR_BTN_LAYOUT" in
    close*) BTN_LAYOUT_LBL="Solda (Meles Aqua Tarzı)" ;;
    *minimize*) BTN_LAYOUT_LBL="Sağda (Windows Tarzı)" ;;
    *close) BTN_LAYOUT_LBL="Yalnızca Kapat Düğmesi" ;;
    *) BTN_LAYOUT_LBL="Sağda (Windows Tarzı)" ;;
esac
BTN_LAYOUT_OPTIONS=$(first_option "$BTN_LAYOUT_LBL" "Sağda (Windows Tarzı)" "Solda (Meles Aqua Tarzı)" "Yalnızca Kapat Düğmesi")

CUR_FOCUS=$(read_setting org.gnome.desktop.wm.preferences focus-mode)
case "$CUR_FOCUS" in
    sloppy) FOCUS_LBL="İmleç Üzerindeyken Odakla (Sloppy)" ;;
    mouse) FOCUS_LBL="Katı İmleç Takibi (Mouse)" ;;
    *) FOCUS_LBL="Tıklama ile Odakla (Varsayılan)" ;;
esac
FOCUS_OPTIONS=$(first_option "$FOCUS_LBL" "Tıklama ile Odakla (Varsayılan)" "İmleç Üzerindeyken Odakla (Sloppy)" "Katı İmleç Takibi (Mouse)")

# --- Sekme 4 Değerleri ---
CURRENT_RESOLUTION=$(xrandr --query 2>/dev/null | awk -v output="$PRIMARY_DISPLAY" '
    $1 == output && $2 == "connected" { in_output=1; next }
    in_output && /^[^[:space:]]/ { in_output=0 }
    in_output && /\*/ { print $1; exit }
')
[ -n "$CURRENT_RESOLUTION" ] || CURRENT_RESOLUTION="${RESOLUTIONS%%!*}"
RESOLUTIONS=$(first_option "$CURRENT_RESOLUTION" $(tr '!' ' ' <<< "$RESOLUTIONS"))
CURRENT_BRIGHTNESS=$(xrandr --verbose 2>/dev/null | awk -v output="$PRIMARY_DISPLAY" '
    $1 == output && $2 == "connected" { in_output=1 }
    in_output && /Brightness:/ { printf "%d", $2 * 100; exit }
')
[[ "$CURRENT_BRIGHTNESS" =~ ^[0-9]+$ ]] || CURRENT_BRIGHTNESS=100

CUR_SCALE=$(read_setting org.gnome.desktop.interface text-scaling-factor)
[ -n "$CUR_SCALE" ] || CUR_SCALE="1.0"
SCALE_OPTIONS=$(first_option "$CUR_SCALE" "0.90" "1.0" "1.10" "1.25" "1.50" "1.75")
NL_CHECK=$(checkbox_value "$(read_setting org.gnome.settings-daemon.plugins.color night-light-enabled)")
NL_TEMP=$(read_setting org.gnome.settings-daemon.plugins.color night-light-temperature | awk '{print $NF}' | tr -cd '0-9')
[[ "$NL_TEMP" =~ ^[0-9]+$ ]] || NL_TEMP=4000
[ "$NL_TEMP" -ge 1700 ] && [ "$NL_TEMP" -le 6500 ] || NL_TEMP=4000

# --- Sekme 5 Değerleri ---
HOME_CHECK=$(checkbox_value "$(read_setting org.gnome.shell.extensions.ding show-home)")
TRASH_CHECK=$(checkbox_value "$(read_setting org.gnome.shell.extensions.ding show-trash)")
VOL_CHECK=$(checkbox_value "$(read_setting org.gnome.shell.extensions.ding show-volumes)")
NET_CHECK=$(checkbox_value "$(read_setting org.gnome.shell.extensions.ding show-network-volumes)")
CURRENT_ICON_SIZE=$(read_setting org.gnome.shell.extensions.ding icon-size)
case "$CURRENT_ICON_SIZE" in
    small) ICON_SIZE_LABEL="Küçük (Önerilen)" ;;
    large) ICON_SIZE_LABEL="Büyük" ;;
    *) ICON_SIZE_LABEL="Standart" ;;
esac
ICON_SIZE_OPTIONS=$(first_option "$ICON_SIZE_LABEL" "Küçük (Önerilen)" "Standart" "Büyük")

CUR_CORNER=$(read_setting org.gnome.shell.extensions.ding start-corner)
case "$CUR_CORNER" in
    top-right) CORNER_LBL="Sağ Üst" ;;
    bottom-left) CORNER_LBL="Sol Alt" ;;
    bottom-right) CORNER_LBL="Sağ Alt" ;;
    *) CORNER_LBL="Sol Üst" ;;
esac
CORNER_OPTIONS=$(first_option "$CORNER_LBL" "Sol Üst" "Sağ Üst" "Sol Alt" "Sağ Alt")
HIDDEN_CHECK=$(checkbox_value "$(read_setting org.gnome.nautilus.preferences show-hidden-files)")

# --- Sekme 6 Değerleri (Yazı Tipleri) ---
CUR_FONT=$(read_setting org.gnome.desktop.interface font-name)
[ -n "$CUR_FONT" ] || CUR_FONT="Inter 11"
CUR_DOC_FONT=$(read_setting org.gnome.desktop.interface document-font-name)
[ -n "$CUR_DOC_FONT" ] || CUR_DOC_FONT="Inter 11"
CUR_MONO_FONT=$(read_setting org.gnome.desktop.interface monospace-font-name)
[ -n "$CUR_MONO_FONT" ] || CUR_MONO_FONT="JetBrains Mono 11"
CUR_TITLE_FONT=$(read_setting org.gnome.desktop.wm.preferences titlebar-font)
[ -n "$CUR_TITLE_FONT" ] || CUR_TITLE_FONT="Inter Bold 11"

FONT_SYS_LIST=$(first_option "$CUR_FONT" "Inter 10" "Inter 11" "Inter 12" "Cantarell 11" "Noto Sans 11" "DejaVu Sans 10" "Ubuntu 11")
FONT_DOC_LIST=$(first_option "$CUR_DOC_FONT" "Inter 11" "Cantarell 11" "Noto Serif 11" "DejaVu Sans 10")
FONT_MONO_LIST=$(first_option "$CUR_MONO_FONT" "JetBrains Mono 10" "JetBrains Mono 11" "JetBrains Mono 12" "Fira Code 11" "DejaVu Sans Mono 10")
FONT_TITLE_LIST=$(first_option "$CUR_TITLE_FONT" "Inter Bold 11" "Inter Bold 10" "Cantarell Bold 11" "DejaVu Sans Bold 10")
AA_CUR=$(read_setting org.gnome.desktop.interface font-antialiasing)
[ -n "$AA_CUR" ] || AA_CUR="grayscale"
AA_LIST=$(first_option "$AA_CUR" "grayscale" "rgba" "none")
HINT_CUR=$(read_setting org.gnome.desktop.interface font-hinting)
[ -n "$HINT_CUR" ] || HINT_CUR="slight"
HINT_LIST=$(first_option "$HINT_CUR" "slight" "medium" "full" "none")

# --- Sekme 7 Değerleri (Giriş & Süper) ---
SUPER_KEY_OPTIONS="Mevcut Davranışı Koru!ArcMenu (Meles)!GNOME Genel Bakış"
MOUSE_NAT_CHK=$(checkbox_value "$(read_setting org.gnome.desktop.peripherals.mouse natural-scroll)")
TP_TAP_CHK=$(checkbox_value "$(read_setting org.gnome.desktop.peripherals.touchpad tap-to-click)")
TP_NAT_CHK=$(checkbox_value "$(read_setting org.gnome.desktop.peripherals.touchpad natural-scroll)")
MOUSE_SPD=$(read_setting org.gnome.desktop.peripherals.mouse speed)
[ -n "$MOUSE_SPD" ] || MOUSE_SPD="0.0"
MOUSE_SPD_LIST=$(first_option "$MOUSE_SPD" "-0.5" "-0.25" "0.0" "0.25" "0.5" "0.75")

# --- Sekme 8 Değerleri (Güç & Performans) ---
PWR_CUR=$(powerprofilesctl get 2>/dev/null || echo "balanced")
case "$PWR_CUR" in
    performance) PWR_LBL="Yüksek Performans" ;;
    power-saver) PWR_LBL="Güç Tasarrufu" ;;
    *) PWR_LBL="Dengeli" ;;
esac
PWR_OPTIONS=$(first_option "$PWR_LBL" "Dengeli" "Yüksek Performans" "Güç Tasarrufu")

IDLE_VAL=$(read_setting org.gnome.desktop.session idle-delay | tr -cd '0-9')
case "$IDLE_VAL" in
    0) IDLE_LBL="Hiçbir Zaman" ;;
    300) IDLE_LBL="5 Dakika" ;;
    600) IDLE_LBL="10 Dakika" ;;
    900) IDLE_LBL="15 Dakika" ;;
    1800) IDLE_LBL="30 Dakika" ;;
    *) IDLE_LBL="10 Dakika" ;;
esac
IDLE_OPTIONS=$(first_option "$IDLE_LBL" "Hiçbir Zaman" "5 Dakika" "10 Dakika" "15 Dakika" "30 Dakika")

AC_SLEEP_CUR=$(read_setting org.gnome.settings-daemon.plugins.power sleep-inactive-ac-type)
AC_SLEEP_CHK=$(checkbox_value "$([ "$AC_SLEEP_CUR" = "suspend" ] && echo true || echo false)")
BAT_SLEEP_CUR=$(read_setting org.gnome.settings-daemon.plugins.power sleep-inactive-battery-type)
BAT_SLEEP_CHK=$(checkbox_value "$([ "$BAT_SLEEP_CUR" = "suspend" ] && echo true || echo false)")
BAT_PCT_CHK=$(checkbox_value "$(read_setting org.gnome.desktop.interface show-battery-percentage)")

CAFFEINE_CHK=FALSE
if gnome-extensions list --enabled 2>/dev/null | grep -q 'caffeine@patapon.info'; then
    CAFFEINE_CHK=TRUE
fi

# --- Panel etiket modu ve başlat menüsü konumu (çoklu masaüstü) ---
ETIKET_MODU_CUR="Yalnızca İkonlar (Varsayılan)"
BASLAT_KONUM_CUR="Ortada (Windows Tarzı)"
if [ "$MELES_AKTIF_MASAUSTU" = "xfce" ]; then
    case "$(xfconf_get xfce4-panel /plugins/plugin-3/show-labels)" in true|TRUE) ETIKET_MODU_CUR="Etiketleri Göster" ;; esac
    BASLAT_KONUM_CUR="Solda"
elif [ "$MELES_AKTIF_MASAUSTU" = "kde" ]; then
    if grep -q 'plugin=org.kde.plasma.taskmanager' "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" 2>/dev/null; then
        ETIKET_MODU_CUR="Etiketleri Göster"
    fi
    if grep -Eq '^alignment=(left|1|2)$' "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" 2>/dev/null; then
        BASLAT_KONUM_CUR="Solda"
    fi
else
    case "$(read_setting org.gnome.shell.extensions.dash-to-panel group-apps)" in false) ETIKET_MODU_CUR="Etiketleri Göster" ;; esac
    case "$(read_setting org.gnome.shell.extensions.arcmenu position-in-panel)" in Left) BASLAT_KONUM_CUR="Solda" ;; esac
fi
ETIKET_OPTIONS=$(first_option "$ETIKET_MODU_CUR" "Yalnızca İkonlar (Varsayılan)" "Etiketleri Göster")
BASLAT_OPTIONS=$(first_option "$BASLAT_KONUM_CUR" "Ortada (Windows Tarzı)" "Solda")

# --- Sekme 9 Değerleri ---
BLUETOOTH_CHECK=FALSE
systemctl is-enabled --quiet bluetooth 2>/dev/null && BLUETOOTH_CHECK=TRUE
OVERAMP_CHK=$(checkbox_value "$(read_setting org.gnome.desktop.sound allow-volume-above-100-percent)")
EVENT_SND_CHK=$(checkbox_value "$(read_setting org.gnome.desktop.sound event-sounds)")

MASAUSTU_ADI="GNOME"
[ "$MELES_AKTIF_MASAUSTU" = "xfce" ] && MASAUSTU_ADI="XFCE"
[ "$MELES_AKTIF_MASAUSTU" = "kde" ] && MASAUSTU_ADI="KDE Plasma"
HEADER_TEXT="<span font='15' weight='bold' color='#ffffff'><b>MELES İNCE AYAR VE ÖZELLEŞTİRME</b></span>\n<span font='9' color='#a3a3a3'>Masaüstü: $MASAUSTU_ADI • Panel, tema, duvar kağıdı, yazı tipi, ekran, giriş ve güç yönetimi</span>\n"
ICON_ARG=()
[ -f "$LOGO_FILE" ] && ICON_ARG=(--window-icon="$LOGO_FILE")

# SEKME 1: PANEL & GÖREV ÇUBUĞU
yad --plug=$KEY --tabnum=1 --form \
    --text="$HEADER_TEXT" \
    --field="Panel Yerleşimi:CB" "$PANEL_OPTIONS" \
    --field="Görev Listesi Stili:CB" "$PANEL_STYLE_OPTIONS" \
    --field="Panel Yüksekliği (px):NUM" "$PANEL_SIZE_VAL!22..64!2" \
    --field="Panel Opaklığı (%):NUM" "$PANEL_OP_PCT!30..100!5" \
    --field="Paneli Akıllıca Otomatik Gizle:CHK" "$INTELLIHIDE_CHECK" \
    --field="Başlat Menüsü (ArcMenu) Düzeni:CB" "$ARCMENU_OPTIONS" \
    --field="Saat Biçimi:CB" "$CLOCK_FMT_OPTIONS" \
    --field="Saatte Saniyeyi Göster:CHK" "$CLOCK_SEC_CHK" \
    --field="Saatte Tarihi Göster:CHK" "$CLOCK_DATE_CHK" \
    --field="Saatte Hafta Gününü Göster:CHK" "$CLOCK_DAY_CHK" \
    --field="Görev Çubuğu Etiketleri:CB" "$ETIKET_OPTIONS" \
    --field="Başlat Menüsü Konumu:CB" "$BASLAT_OPTIONS" \
    --field="Panel Yapılandırmasını Yedekle:FBTN" "bash \"$0\" --backup-panel" \
    --field="Varsayılan Panele Geri Dön:FBTN" "bash \"$0\" --reset-panel" \
    &> /tmp/meles_tweak_tab1.tmp &

# SEKME 2: TEMALAR VE DUVAR KAĞIDI
yad --plug=$KEY --tabnum=2 --form \
    --text="$HEADER_TEXT" \
    --field="Uygulama Teması (GTK):CB" "$GTK_THEMES" \
    --field="Simge Paketi (Icons):CB" "$ICON_THEMES" \
    --field="İmleç Teması (Cursor):CB" "$CURSOR_THEMES" \
    --field="Ön Tanımlı Meles Modu:CB" "$THEME_PRESETS" \
    --field="Karanlık Modu (Dark Theme):CHK" "$DARK_CHECK" \
    --field="Masaüstü Duvar Kağıdı:CB" "$WALLPAPERS" \
    --field="Önizleme: Titanium Dark:FBTN" "bash \"$0\" --onizle-tema 'Titanium Dark'" \
    --field="Önizleme: Midnight Blue:FBTN" "bash \"$0\" --onizle-tema 'Midnight Blue'" \
    --field="Önizleme: Clean Light:FBTN" "bash \"$0\" --onizle-tema 'Clean Light'" \
    --field="Hızlı Uygula: Titanium Koyu:FBTN" "bash \"$0\" --apply-theme Adwaita-dark Papirus-Dark Adwaita \"Titanium Dark (Varsayılan)\" TRUE \"\"" \
    --field="Hızlı Uygula: Obsidian Saf Siyah:FBTN" "bash \"$0\" --apply-theme Adwaita-dark Papirus-Dark Adwaita \"Obsidian Pure Black\" TRUE \"\"" \
    --field="Hızlı Uygula: Clean Açık:FBTN" "bash \"$0\" --apply-theme Adwaita Papirus Adwaita \"Clean Light\" FALSE \"\"" \
    &> /tmp/meles_tweak_tab2.tmp &

# SEKME 3: KOMPOZİTÖR VE PENCERE DAVRANIŞI
yad --plug=$KEY --tabnum=3 --form \
    --text="$HEADER_TEXT" \
    --field="Pencere Açılış/Kapanış Animasyonları:CHK" "$ANIMATION_CHECK" \
    --field="Pencereleri Kenara Yaslama (Edge Tiling):CHK" "$TILING_CHECK" \
    --field="Yeni Pencereleri Ortala:CHK" "$CENTER_CHECK" \
    --field="Pencere Düğme Konumu:CB" "$BTN_LAYOUT_OPTIONS" \
    --field="Dinamik Çalışma Alanları:CHK" "$DYN_WS_CHECK" \
    --field="Pencere Odak Modu:CB" "$FOCUS_OPTIONS" \
    --field="Odaklanan Pencereyi Otomatik Yükselt:CHK" "$AUTO_RAISE_CHECK" \
    &> /tmp/meles_tweak_tab3.tmp &

# SEKME 4: GÖRÜNTÜ, ÖLÇEKLEME VE GECE IŞIĞI
yad --plug=$KEY --tabnum=4 --form \
    --text="$HEADER_TEXT" \
    --field="Etkin Ekran Çıkışı:CB" "$PRIMARY_DISPLAY" \
    --field="Çözünürlük:CB" "$RESOLUTIONS" \
    --field="Yazılımsal Ekran Parlaklığı (%):NUM" "$CURRENT_BRIGHTNESS!10..100!5" \
    --field="Arayüz Yazı Ölçekleme (HiDPI):CB" "$SCALE_OPTIONS" \
    --field="Gece Işığı (Mavi Işık Filtresi):CHK" "$NL_CHECK" \
    --field="Gece Işığı Sıcaklığı (Kelvin):NUM" "$NL_TEMP!1700..6500!100" \
    &> /tmp/meles_tweak_tab4.tmp &

# SEKME 5: MASAÜSTÜ VE DOSYA DAVRANIŞLARI
yad --plug=$KEY --tabnum=5 --form \
    --text="$HEADER_TEXT" \
    --field="Masaüstünde Ev Klasörünü Göster:CHK" "$HOME_CHECK" \
    --field="Masaüstünde Çöp Kutusunu Göster:CHK" "$TRASH_CHECK" \
    --field="Masaüstünde Bağlı Diskleri Göster:CHK" "$VOL_CHECK" \
    --field="Masaüstünde Ağ Paylaşımlarını Göster:CHK" "$NET_CHECK" \
    --field="Masaüstü Simge Boyutu:CB" "$ICON_SIZE_OPTIONS" \
    --field="Simge Dizilim Köşesi:CB" "$CORNER_OPTIONS" \
    --field="Dosya Yöneticisinde Gizli Dosyaları Göster:CHK" "$HIDDEN_CHECK" \
    &> /tmp/meles_tweak_tab5.tmp &

# SEKME 6: YAZI TİPLERİ
yad --plug=$KEY --tabnum=6 --form \
    --text="$HEADER_TEXT" \
    --field="Sistem Arayüz Yazı Tipi:CB" "$FONT_SYS_LIST" \
    --field="Belge Yazı Tipi:CB" "$FONT_DOC_LIST" \
    --field="Terminal / Kod Yazı Tipi:CB" "$FONT_MONO_LIST" \
    --field="Pencere Başlığı Yazı Tipi:CB" "$FONT_TITLE_LIST" \
    --field="Kenar Yumuşatma (Antialiasing):CB" "$AA_LIST" \
    --field="Yazı Tipi İpucu (Hinting):CB" "$HINT_LIST" \
    &> /tmp/meles_tweak_tab6.tmp &

# SEKME 7: SÜPER TUŞU & FARE / TOUCHPAD
yad --plug=$KEY --tabnum=7 --form \
    --text="$HEADER_TEXT" \
    --field="Süper (Win) Tuşu Davranışı:CB" "$SUPER_KEY_OPTIONS" \
    --field="Fare Doğal Kaydırma (Natural Scroll):CHK" "$MOUSE_NAT_CHK" \
    --field="Touchpad Dokunarak Tıkla (Tap-to-Click):CHK" "$TP_TAP_CHK" \
    --field="Touchpad Doğal Kaydırma:CHK" "$TP_NAT_CHK" \
    --field="Fare İmleç Hızı:CB" "$MOUSE_SPD_LIST" \
    --field="Hızlı Bağla: Meles Başlat Menüsü (ArcMenu):FBTN" "bash \"$0\" --apply-superkey \"arcmenu\"" \
    --field="Hızlı Bağla: GNOME Genel Bakış:FBTN" "bash \"$0\" --apply-superkey \"gnome\"" \
    &> /tmp/meles_tweak_tab7.tmp &

# SEKME 8: GÜÇ & PERFORMANS
yad --plug=$KEY --tabnum=8 --form \
    --text="$HEADER_TEXT" \
    --field="Sistem Güç Profili:CB" "$PWR_OPTIONS" \
    --field="Ekran Karartma / Boşta Süresi:CB" "$IDLE_OPTIONS" \
    --field="Şarjda Otomatik Askıya Al:CHK" "$AC_SLEEP_CHK" \
    --field="Pilde Otomatik Askıya Al:CHK" "$BAT_SLEEP_CHK" \
    --field="Üst/Alt Çubukta Pil Yüzdesini Göster:CHK" "$BAT_PCT_CHK" \
    --field="Uyanık Tut (Caffeine Uzantısı):CHK" "$CAFFEINE_CHK" \
    &> /tmp/meles_tweak_tab8.tmp &

# SEKME 9: ÇEŞİTLİ SİSTEM AYARLARI
yad --plug=$KEY --tabnum=9 --form \
    --text="$HEADER_TEXT" \
    --field="Açılışta Bluetooth Adaptörünü Otomatik Başlat:CHK" "$BLUETOOTH_CHECK" \
    --field="Bilgisayar Adı (Hostname):TEXT" "$CURRENT_HOSTNAME" \
    --field="Ses Düzeyini %100 Üzerine Çıkarmaya İzin Ver:CHK" "$OVERAMP_CHK" \
    --field="Sistem Olay Seslerini Etkinleştir:CHK" "$EVENT_SND_CHK" \
    --field="GNOME Uzantı Yöneticisini Aç:FBTN" "gnome-extensions-app 2>/dev/null || yad --info --text='gnome-extensions-app kurulu değil.' --center &" \
    --field="Sistem Ayarlarını Aç (Control Center):FBTN" "gnome-control-center 2>/dev/null &" \
    --field="Meles Sistem Turunu Başlat:FBTN" "\"$SCRIPT_DIR/meles_tur.sh\" &" \
    &> /tmp/meles_tweak_tab9.tmp &

# ------------------------------------------------------------------------------
# 3. ANA PENCERE VE UYGULA DÖNGÜSÜ
# ------------------------------------------------------------------------------
yad --notebook --key=$KEY --tab-pos=top \
    "${ICON_ARG[@]}" \
    --title="Meles OS İnce Ayar ve Özelleştirme Merkezi" \
    --width=920 --height=640 --center \
    --tab="Panel & Saat" \
    --tab="Tema & Duvar" \
    --tab="Kompozitör" \
    --tab="Görüntü & Gece" \
    --tab="Masaüstü" \
    --tab="Yazı Tipleri" \
    --tab="Giriş & Süper" \
    --tab="Güç & Hız" \
    --tab="Çeşitli" \
    --button="Seçimleri Uygula:2" \
    --button="Kapat:0"

RET_CODE=$?

if [ $RET_CODE -eq 2 ]; then
    wait
    APPLY_FAILURE=0

    if [ -f /tmp/meles_tweak_tab1.tmp ]; then
        IFS='|' read -r P_POS P_DOCK P_SIZE P_OP P_HIDE P_ARC P_CLK P_SEC P_DATE P_DAY P_ETIKET P_MENU _ _ < /tmp/meles_tweak_tab1.tmp
        MELES_TWEAK_BATCH=1 bash "$0" --apply-panel "$P_POS" "$P_DOCK" "$P_SIZE" "$P_OP" "$P_HIDE" "$P_ARC" "$P_CLK" "$P_SEC" "$P_DATE" "$P_DAY" "$P_ETIKET" "$P_MENU" || APPLY_FAILURE=1
    fi

    if [ -f /tmp/meles_tweak_tab2.tmp ]; then
        IFS='|' read -r T_GTK T_ICON T_CUR T_PRESET T_DARK T_WALL _ _ _ _ _ _ < /tmp/meles_tweak_tab2.tmp
        MELES_TWEAK_BATCH=1 bash "$0" --apply-theme "$T_GTK" "$T_ICON" "$T_CUR" "$T_PRESET" "$T_DARK" "$T_WALL" || APPLY_FAILURE=1
    fi

    if [ -f /tmp/meles_tweak_tab3.tmp ]; then
        IFS='|' read -r K_ANIM K_TILE K_CENT K_BTN K_DYN K_FOC K_RAISE < /tmp/meles_tweak_tab3.tmp
        MELES_TWEAK_BATCH=1 bash "$0" --apply-compositor "$K_ANIM" "$K_TILE" "$K_CENT" "$K_BTN" "$K_DYN" "$K_FOC" "$K_RAISE" || APPLY_FAILURE=1
    fi

    if [ -f /tmp/meles_tweak_tab4.tmp ]; then
        IFS='|' read -r D_DISP D_RES D_BRI D_SCALE D_NL D_NLT < /tmp/meles_tweak_tab4.tmp
        MELES_TWEAK_BATCH=1 bash "$0" --apply-display "$D_DISP" "$D_RES" "$D_BRI" "$D_SCALE" "$D_NL" "$D_NLT" || APPLY_FAILURE=1
    fi

    if [ -f /tmp/meles_tweak_tab5.tmp ]; then
        IFS='|' read -r M_HOME M_TRASH M_VOL M_NET M_SIZE M_CORN M_HID < /tmp/meles_tweak_tab5.tmp
        MELES_TWEAK_BATCH=1 bash "$0" --apply-desktop "$M_HOME" "$M_TRASH" "$M_VOL" "$M_NET" "$M_SIZE" "$M_CORN" "$M_HID" || APPLY_FAILURE=1
    fi

    if [ -f /tmp/meles_tweak_tab6.tmp ]; then
        IFS='|' read -r F_SYS F_DOC F_MONO F_TTL F_AA F_HINT < /tmp/meles_tweak_tab6.tmp
        MELES_TWEAK_BATCH=1 bash "$0" --apply-fonts "$F_SYS" "$F_DOC" "$F_MONO" "$F_TTL" "$F_AA" "$F_HINT" || APPLY_FAILURE=1
    fi

    if [ -f /tmp/meles_tweak_tab7.tmp ]; then
        IFS='|' read -r I_SUP I_MNAT I_TTAP I_TNAT I_MSPD _ _ < /tmp/meles_tweak_tab7.tmp
        MELES_TWEAK_BATCH=1 bash "$0" --apply-input "$I_SUP" "$I_MNAT" "$I_TTAP" "$I_TNAT" "$I_MSPD" || APPLY_FAILURE=1
    fi

    if [ -f /tmp/meles_tweak_tab8.tmp ]; then
        IFS='|' read -r PW_PROF PW_IDLE PW_AC PW_BAT PW_PCT PW_CAF < /tmp/meles_tweak_tab8.tmp
        MELES_TWEAK_BATCH=1 bash "$0" --apply-power "$PW_PROF" "$PW_IDLE" "$PW_AC" "$PW_BAT" "$PW_PCT" "$PW_CAF" || APPLY_FAILURE=1
    fi

    if [ -f /tmp/meles_tweak_tab9.tmp ]; then
        IFS='|' read -r MISC_BT MISC_HOST MISC_OVER MISC_SND _ _ _ < /tmp/meles_tweak_tab9.tmp
        MELES_TWEAK_BATCH=1 bash "$0" --apply-misc "$MISC_BT" "$MISC_HOST" "$MISC_OVER" "$MISC_SND" || APPLY_FAILURE=1
    fi

    if [ "$APPLY_FAILURE" -eq 0 ]; then
        yad --info --title="Meles İnce Ayar" --text="Tüm seçilen ayarlar başarıyla uygulandı." \
            --center --timeout=2 --no-buttons
    else
        yad --warning --title="Meles İnce Ayar" \
            --text="Bazı ayarlar uygulanamadı (bazı şemalar sisteminizde kurulu olmayabilir)." \
            --center --width=620
    fi
fi

rm -f /tmp/meles_tweak_tab*.tmp 2>/dev/null || true
exit 0
