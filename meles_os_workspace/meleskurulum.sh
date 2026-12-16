#!/bin/bash
# ==============================================================================
# MELES OS KURULUM SİHİRBAZI (OOBE - FULLSCREEN & TITANIUM UI)
# Standart: Teknofest / Enterprise Linux Dağıtım Spesifikasyonu
# ==============================================================================

export QT_QPA_PLATFORM=xcb
export QT_XCB_GL_INTEGRATION=none
export QT_STYLE_OVERRIDE="Fusion"
if [ "$EUID" -ne 0 ] && command -v xhost &>/dev/null; then
    xhost +SI:localuser:root >/dev/null 2>&1 || true
fi

# Canlı desktop oturumundaki Meles İnce Ayar tercihlerini Calamares sonrasına aktar
if [ -n "${DISPLAY:-}" ] && command -v dconf >/dev/null 2>&1; then
    if [ "$EUID" -ne 0 ]; then
        dconf dump / > /tmp/meles-calamares-dconf.conf 2>/dev/null || true
    fi
fi
# ------------------------------------------------------------------------------
MELES_APP_KUR="${MELES_APP_KUR:-EVET}"
MELES_DRIVER_KUR="${MELES_DRIVER_KUR:-HAYIR}"

if [ "$MELES_APP_KUR" == "EVET" ]; then
    echo "[!] Meles uygulamaları kurulumda tutulacak."
else
    echo "[!] Meles uygulamaları hedef sistemden çıkarılacak."
fi

if [ "$MELES_DRIVER_KUR" == "EVET" ]; then
    echo "[!] Ekstra Donanım Sürücüleri (Driver) İndiriliyor..."
fi

# ------------------------------------------------------------------------------
# 1. ROOT YETKİ YÜKSELTİCİ
# ------------------------------------------------------------------------------
if [ "$EUID" -ne 0 ]; then
    MELES_DISP="${DISPLAY:-:0}"
    MELES_XAUTH="${XAUTHORITY:-}"
    MELES_APP_KUR="${MELES_APP_KUR:-EVET}"
    MELES_DRIVER_KUR="${MELES_DRIVER_KUR:-HAYIR}"
    export MELES_DISP MELES_XAUTH MELES_APP_KUR MELES_DRIVER_KUR

    # 1) pkexec ile grafiksel yetki istemi (canlı ortamda en güvenilir)
    if command -v pkexec &> /dev/null; then
        pkexec env \
            DISPLAY="$MELES_DISP" \
            XAUTHORITY="$MELES_XAUTH" \
            QT_QPA_PLATFORM=xcb \
            MELES_APP_KUR="$MELES_APP_KUR" \
            MELES_DRIVER_KUR="$MELES_DRIVER_KUR" \
            bash "$0" "$@"
        KURULUM_DURUMU=$?
        if [ "$KURULUM_DURUMU" -eq 0 ]; then
            exit 0
        fi
        # pkexec başarısız/iptal edildiysen sudo yolu denenecek
    fi

    # 2) sudo ile şifre istemeli yedek yöntem (zenity üzerinden)
    if command -v zenity &> /dev/null && command -v sudo &> /dev/null; then
        SUDO_PASS=$(zenity --password --title="Meles OS Kurulumu — Yönetici Şifresi" 2>/dev/null || true)
        if [ -n "$SUDO_PASS" ]; then
            printf '%s\n' "$SUDO_PASS" | sudo -S env \
                DISPLAY="$MELES_DISP" \
                XAUTHORITY="$MELES_XAUTH" \
                QT_QPA_PLATFORM=xcb \
                MELES_APP_KUR="$MELES_APP_KUR" \
                MELES_DRIVER_KUR="$MELES_DRIVER_KUR" \
                bash "$0" "$@"
            KURULUM_DURUMU=$?
            exit "$KURULUM_DURUMU"
        fi
    fi

    # 3) Hiçbiri olmadıysa açık bir hata göster
    if command -v zenity &> /dev/null; then
        zenity --error --title="Meles Kurulum Yetkisi" \
            --text="Kurulum yönetici yetkisi ile başlatılamadı.\n\nLütfen bir uç terminalde şu komutu çalıştırın:\n  sudo bash $0 $*\n\nYa da 'Meles OS Kur' simgesini yönetici yetkisiyle başlatın."
    else
        echo "Meles Kurulum: Yönetici yetkisi gerekli. 'sudo bash $0 $*' ile çalıştırın." >&2
    fi
    exit 1
fi

echo "[+] Meles OS Kurulum Altyapısı Hazırlanıyor..."

# A live install boot can reach the kiosk and desktop launchers at the same
# time. Keep Calamares single-instance so both paths cannot race on its config.
mkdir -p /run/lock
exec 9>/run/lock/meles-calamares.lock
if ! flock -n 9; then
    if command -v zenity &>/dev/null; then
        zenity --info --title="Meles OS Kurulumu" \
            --text="Kurulum aracı zaten açık."
    fi
    exit 0
fi

# Yazılım seçimi artık Calamares'ın kendi arayüzündeki "Yazılım Seçimi"
# (packagechooser) bölümünde yapılır. Kurulumdan önce ayrı bir zenity
# penceresi açılmaz; seçimler Calamares'ın packages adımına aktarılır.



# ------------------------------------------------------------------------------
# 2. BAĞIMLILIK VE PAKET KONTROLÜ
# ------------------------------------------------------------------------------
if ping -q -c 1 -W 2 8.8.8.8 >/dev/null 2>&1; then
    timedatectl set-ntp true 2>/dev/null || true
fi

if ! command -v calamares &> /dev/null; then
    apt-get update -qq && apt-get install -y calamares calamares-settings-debian -qq
fi
if ! command -v calamares &> /dev/null; then
    if command -v zenity &> /dev/null; then
        zenity --error --title="Meles Kurulum" \
            --text="Calamares kurulamadı. İnternet bağlantısını ve paket kaynaklarını kontrol edip yeniden deneyin."
    fi
    exit 1
fi

BRANDING_DIR="/etc/calamares/branding/melesos"
mkdir -p "$BRANDING_DIR"
mkdir -p /etc/calamares/modules

# ------------------------------------------------------------------------------
# 3. MELES OS LOGOSU (ŞEFFAF PNG ÖNCELİKLİ, SVG YEDEK)
# ------------------------------------------------------------------------------
LOGO_IMG="meleslogo.svg"
for aday_logo in /usr/share/icons/meleslogo.png /usr/local/share/meles_test_kurulum/meleslogo.png; do
    if [ -f "$aday_logo" ]; then
        cp "$aday_logo" "$BRANDING_DIR/meleslogo.png"
        LOGO_IMG="meleslogo.png"
        break
    fi
done

cat << 'SVGEOF' > "$BRANDING_DIR/meleslogo.svg"
<svg xmlns="http://www.w3.org/2000/svg" width="240" height="240" viewBox="0 0 512 512">
  <path d="M132 388 L132 132 L256 272 L380 132 L380 388"
        fill="none" stroke="#38bdf8" stroke-width="72"
        stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M132 388 L132 132 L256 272 L380 132 L380 388"
        fill="none" stroke="#f8fafc" stroke-width="34"
        stroke-linecap="round" stroke-linejoin="round"/>
</svg>
SVGEOF

# ------------------------------------------------------------------------------
# 3.5. CALAMARES İÇİ SİSTEM TÜRÜ VE YAZILIM SEÇİMİ (packagechooser)
# ------------------------------------------------------------------------------
if command -v convert >/dev/null 2>&1; then
    meles_secim_karti() {
        local dosya="$1" baslik="$2" renk="$3" harf="$4" alt="${5:-Meles OS  •  Yazılım Seçimi}"
        convert -size 640x360 xc:'#0f1522' \
            -fill "$renk" -draw 'rectangle 0,0 14,360' \
            -fill "$renk" -font DejaVu-Sans-Bold -pointsize 140 \
            -gravity center -annotate +0-38 "$harf" \
            -fill '#f8fafc' -font DejaVu-Sans-Bold -pointsize 30 \
            -gravity south -annotate +0+74 "$baslik" \
            -fill '#94a3b8' -font DejaVu-Sans -pointsize 16 \
            -gravity south -annotate +0+38 "$alt" \
            -type TrueColor -depth 8 "$BRANDING_DIR/$dosya"
    }
    # Sistem Türü Kartları (melestestkurulum ile uyumlu)
    meles_secim_karti "type-masaustu.png"   "Masaüstü (Önerilen)"   "#38bdf8" "M"   "Meles OS  •  Sistem Türü"
    meles_secim_karti "type-oyun.png"       "Oyun İstasyonu"        "#f97316" "O"   "Meles OS  •  Sistem Türü"
    meles_secim_karti "type-gelistirici.png" "Geliştirici"          "#22c55e" "G"   "Meles OS  •  Sistem Türü"
    meles_secim_karti "type-sunucu.png"     "Sunucu / İş İstasyonu" "#a855f7" "S"   "Meles OS  •  Sistem Türü"
    meles_secim_karti "type-minimal.png"    "Minimal Sistem"        "#06b6d4" "Min" "Meles OS  •  Sistem Türü"

    # Yazılım Seçimi Kartları
    meles_secim_karti "sec-ofis.png"      "Ofis ve Üretkenlik"      "#38bdf8" "Of"
    meles_secim_karti "sec-onlyoffice.png" "OnlyOffice"             "#0ea5e9" "Oo"
    meles_secim_karti "sec-oyun.png"      "Oyun ve Eğlence"         "#f97316" "Oy"
    meles_secim_karti "sec-kodlama.png"   "Kodlama ve Geliştirme"   "#22c55e" "Kd"
    meles_secim_karti "sec-grafik.png"    "Grafik ve Tasarım"       "#a855f7" "Gr"
    meles_secim_karti "sec-meles.png"     "Meles Uygulamaları"      "#eab308" "M"
fi

cat << 'SYSTYPE_EOF' > /etc/calamares/modules/packagechooser_systemtype.conf
---
mode: required
method: legacy
labels:
    step: "Sistem Türü"

items:
    - id: masaustu
      name: "Masaüstü (Önerilen)"
      description: |
        Günlük kullanım, ofis, internet ve multimedya için dengeli Meles OS Titanium masaüstü.
        GNOME Titanium, ArcMenu, Meles Merkez, Timeshift ve Telefon Bağlantısı dahildir.
      screenshot: "type-masaustu.png"
      packages: []

    - id: oyun_profil
      name: "Oyun İstasyonu"
      description: |
        Steam, Lutris, Wine + Winetricks, GameMode, MangoHud ve Vulkan performans
        optimizasyonlarıyla oyun odaklı kurulum profili.
      screenshot: "type-oyun.png"
      packages: []

    - id: gelistirici_profil
      name: "Geliştirici & Mühendis"
      description: |
        Geany IDE, Git, Build-Essential (GCC/G++), Python3 venv & pip, Meld, ShellCheck
        ve Vim araçlarıyla hazır kodlama ortamı.
      screenshot: "type-gelistirici.png"
      packages: []

    - id: sunucu_profil
      name: "Sunucu / İş İstasyonu"
      description: |
        OpenSSH Server, UFW Güvenlik Duvarı, Tmux, Curl ve Htop ile kararlı servis ortamı.
      screenshot: "type-sunucu.png"
      packages: []

    - id: minimal_profil
      name: "Minimal Sistem"
      description: |
        Yalnızca çekirdek Meles OS sistemi kurulur; ekstra yazılım paketi eklenmez.
      screenshot: "type-minimal.png"
      packages: []
SYSTYPE_EOF

cat << 'PCHOOSER_EOF' > /etc/calamares/modules/packagechooser.conf
---
mode: optionalmultiple
method: legacy
labels:
    step: "Yazılım Seçimi"

items:
    - id: ofis
      name: "Ofis: LibreOffice"
      description: |
        LibreOffice (Writer, Calc, Impress), Türkçe arayüz ve yazım denetimi.
        OnlyOffice tercih ederseniz aşağıdaki ayrı seçeneği işaretleyin.
        Paketler: libreoffice, libreoffice-gtk3, libreoffice-l10n-tr, hunspell-tr
      screenshot: "sec-ofis.png"
      packages: [ libreoffice, libreoffice-gtk3, libreoffice-l10n-tr, hunspell-tr ]

    - id: onlyoffice
      name: "Ofis: OnlyOffice"
      description: |
        OnlyOffice Desktop Editors; DOCX, XLSX ve PPTX için yüksek uyumluluk.
        Flathub üzerinden kurulur (org.onlyoffice.desktopeditors).
      screenshot: "sec-onlyoffice.png"
      packages: []

    - id: oyun
      name: "Oyun ve Eğlence"
      description: |
        Steam, Lutris, Wine ve oyun performans araçları.
        Paketler: steam-installer, lutris, wine, winetricks, cabextract,
        gamemode, mangohud, goverlay
      screenshot: "sec-oyun.png"
      packages: [ steam-installer, lutris, wine, winetricks, cabextract, gamemode, mangohud, goverlay ]

    - id: kodlama
      name: "Kodlama ve Geliştirme"
      description: |
        Editörler, derleyiciler ve Python geliştirme araçları.
        Paketler: geany, git, build-essential, python3-venv, python3-pip,
        meld, shellcheck, vim
      screenshot: "sec-kodlama.png"
      packages: [ geany, git, build-essential, python3-venv, python3-pip, meld, shellcheck, vim ]

    - id: grafik
      name: "Grafik ve Tasarım"
      description: |
        GIMP ve Inkscape ile görsel düzenleme ve vektörel tasarım.
        Paketler: gimp, inkscape
      screenshot: "sec-grafik.png"
      packages: [ gimp, inkscape ]

    - id: meles
      name: "Meles Uygulamaları"
      description: |
        Meles Merkez, Karşılama, Araçlar, Güncelleme Merkezi ve Sistem Onarımı
        Meles OS ile birlikte gelir. Bu seçenek Meles deneyimini etkinleştirir.
      screenshot: "sec-meles.png"
      packages: []
PCHOOSER_EOF

# ------------------------------------------------------------------------------
# 3.6. SEÇİLEN PAKETLERİ KURAN KÜÇÜK CALAMARES MODÜLÜ
# packagechooser "legacy" modunda seçimi GlobalStorage'a yazar; bu modül
# seçilen grupları isteğe bağlı (kritik olmayan) paket kurulumuna çevirir.
# Böylece internet yoksa veya tek bir paket bulunamazsa kurulum durmaz.
# ------------------------------------------------------------------------------
CALAMARES_MODULE_DIR=""
for aday in /usr/lib/*/calamares/modules /usr/lib/calamares/modules; do
    if [ -d "$aday" ]; then
        CALAMARES_MODULE_DIR="$aday"
        break
    fi
done
[ -n "$CALAMARES_MODULE_DIR" ] || CALAMARES_MODULE_DIR="/usr/lib/calamares/modules"
mkdir -p "$CALAMARES_MODULE_DIR/meles-packages"
cat << 'MODDESC_EOF' > "$CALAMARES_MODULE_DIR/meles-packages/module.desc"
---
type: job
name: meles-packages
interface: python
script: main.py
MODDESC_EOF
cat << 'MODPY_EOF' > "$CALAMARES_MODULE_DIR/meles-packages/main.py"
#!/usr/bin/env python3
# Meles OS isteğe bağlı paket kurucu.
# packagechooser (method: legacy) seçimini okur ve paketleri tek tek kurar.
import libcalamares
from libcalamares.utils import target_env_call

GROUPS = {
    "masaustu": [],
    "oyun_profil": [
        "steam-installer", "lutris", "wine", "winetricks",
        "cabextract", "gamemode", "mangohud", "goverlay",
    ],
    "gelistirici_profil": [
        "geany", "git", "build-essential", "python3-venv",
        "python3-pip", "meld", "shellcheck", "vim",
    ],
    "sunucu_profil": ["openssh-server", "htop", "tmux", "ufw", "curl"],
    "minimal_profil": [],
    "ofis": [
        "libreoffice", "libreoffice-gtk3",
        "libreoffice-l10n-tr", "hunspell-tr",
    ],
    "onlyoffice": ["flatpak:org.onlyoffice.desktopeditors"],
    "oyun": [
        "steam-installer", "lutris", "wine", "winetricks",
        "cabextract", "gamemode", "mangohud", "goverlay",
    ],
    "kodlama": [
        "geany", "git", "build-essential", "python3-venv",
        "python3-pip", "meld", "shellcheck", "vim",
    ],
    "grafik": ["gimp", "inkscape"],
    "meles": [],
}


def run():
    import os
    import shutil
    root_mp = libcalamares.globalstorage.value("rootMountPoint")
    dconf_src = "/tmp/meles-calamares-dconf.conf"
    if root_mp and os.path.isfile(dconf_src):
        try:
            dconf_dir = os.path.join(root_mp, "etc/dconf/db/local.d")
            os.makedirs(dconf_dir, exist_ok=True)
            shutil.copy2(dconf_src, os.path.join(dconf_dir, "90-meles-installer-tweaks"))
            target_env_call(["dconf", "update"])
        except Exception as exc:
            libcalamares.utils.warning(f"Dconf tercihleri aktarılamadı: {exc}")

    secim_sw = libcalamares.globalstorage.value("packagechooser_packagechooser") or ""
    secim_st = libcalamares.globalstorage.value("packagechooser_systemtype") or ""
    birlesik = ",".join(x for x in (secim_st, secim_sw) if x)
    gruplar = [g.strip() for g in birlesik.split(",") if g.strip()]
    paketler = []
    for grup in gruplar:
        for paket in GROUPS.get(grup, []):
            if paket not in paketler:
                paketler.append(paket)

    if not paketler:
        return None

    libcalamares.utils.debug("Meles isteğe bağlı paketler: " + " ".join(paketler))

    if target_env_call(["env", "DEBIAN_FRONTEND=noninteractive", "apt-get", "update"]) != 0:
        libcalamares.utils.warning(
            "apt-get update başarısız; isteğe bağlı paketler atlanıyor."
        )
        return None

    for paket in paketler:
        if paket.startswith("flatpak:"):
            app_id = paket.split(":", 1)[1]
            if target_env_call(
                ["flatpak", "install", "-y", "--noninteractive",
                 "flathub", app_id]
            ) != 0:
                libcalamares.utils.warning(
                    "Flatpak uygulaması kurulamadı (atlandı): " + app_id
                )
            continue
        if target_env_call(
            ["env", "DEBIAN_FRONTEND=noninteractive",
             "apt-get", "install", "-y", paket]
        ) != 0:
            libcalamares.utils.warning(
                "İsteğe bağlı paket kurulamadı (atlandı): " + paket
            )
    return None
MODPY_EOF
chmod 0755 "$CALAMARES_MODULE_DIR/meles-packages/main.py"

# ------------------------------------------------------------------------------
# 4. TEKNOFEST STANDARTLARINDA QML SLAYT (KURUMSAL TANITIM)
# ------------------------------------------------------------------------------
cat << 'QMLEOF' > "$BRANDING_DIR/show.qml"
import QtQuick 2.15

Item {
    width: 900; height: 580
    clip: true

    Rectangle {
        anchors.fill: parent
        color: "#090d14"

        Repeater {
            model: 8
            Rectangle {
                x: index * 120; y: 0; width: 1; height: parent.height
                color: "#1e293b"; opacity: 0.45
            }
        }
    }

    property int currentSlide: 0
    property variant badges: [
        "MELES OS  •  KURULUM",
        "PROFİL  •  SİSTEM TÜRÜ",
        "EKOSİSTEM  •  MERKEZ",
        "ÖZELLEŞTİRME  •  İNCE AYAR",
        "SON AŞAMA  •  HAZIRLANIYOR"
    ]
    property variant titles: [
        "Meles OS 2026.12 Titanium",
        "Kullanımınıza Özel Sistem Profili",
        "Meles Merkez ve Uygulamalar",
        "İnce Ayar ve Kişisel Deneyim",
        "Kurulum Devam Ediyor"
    ]
    property variant descs: [
        "Masaüstü veya doğrudan kurulumda hızlı, sade ve Debian Bookworm tabanlı kararlı deneyim.",
        "Masaüstü, Oyun İstasyonu, Geliştirici, Sunucu veya Minimal profilleriyle sisteminizi şekillendirin.",
        "Steam, Lutris, LibreOffice, Geany ve Meles Paket Merkezi tek tıkla elinizin altında.",
        "Meles İnce Ayar ile yaptığınız tema, panel ve güç tercihleri yeni sisteminize aktarılır.",
        "Seçtiğiniz disk bölümleri hazırlanıyor ve sistem kopyalanıyor. Lütfen bilgisayarı kapatmayın."
    ]

    Rectangle {
        anchors.centerIn: parent
        width: 720; height: 340
        radius: 16
        color: "#0f1726"
        border.color: "#1e3a5f"
        border.width: 1

        Text {
            id: badgeText
            text: badges[currentSlide]
            color: "#38bdf8"
            font.pixelSize: 12
            font.bold: true
            font.letterSpacing: 1.5
            font.family: "Inter, Ubuntu, Cantarell, sans-serif"
            anchors.horizontalCenter: parent.horizontalCenter
            y: 44
            Behavior on opacity { NumberAnimation { duration: 400 } }
        }

        Text {
            id: titleText
            text: titles[currentSlide]
            color: "#ffffff"
            font.pixelSize: 28
            font.bold: true
            font.family: "Inter, Ubuntu, Cantarell, sans-serif"
            anchors.horizontalCenter: parent.horizontalCenter
            y: 82
            Behavior on opacity { NumberAnimation { duration: 400 } }
            Behavior on y { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
        }

        Text {
            id: descText
            text: descs[currentSlide]
            color: "#94a3b8"
            font.pixelSize: 15
            font.family: "Inter, Ubuntu, Cantarell, sans-serif"
            horizontalAlignment: Text.AlignHCenter
            width: 600
            lineHeight: 1.35
            wrapMode: Text.WordWrap
            anchors.horizontalCenter: parent.horizontalCenter
            y: 145
            Behavior on opacity { NumberAnimation { duration: 400 } }
            Behavior on y { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
        }

        Rectangle {
            y: 256
            width: 480; height: 6
            color: "#131b29"
            border.color: "#283548"
            border.width: 1
            radius: 3
            anchors.horizontalCenter: parent.horizontalCenter
            clip: true

            Rectangle {
                height: parent.height
                width: 140
                radius: 3
                color: "#38bdf8"
                SequentialAnimation on x {
                    loops: Animation.Infinite
                    NumberAnimation { from: -140; to: 480; duration: 1900; easing.type: Easing.InOutQuad }
                }
            }
        }
    }

    Timer {
        interval: 6500; running: true; repeat: true
        onTriggered: {
            titleText.opacity = 0; titleText.y = 70
            badgeText.opacity = 0
            descText.opacity = 0; descText.y = 132
            fadeTimer.start()
        }
    }

    Timer {
        id: fadeTimer; interval: 400; running: false; repeat: false
        onTriggered: {
            currentSlide = (currentSlide + 1) % 5
            titleText.text = titles[currentSlide]
            badgeText.text = badges[currentSlide]
            descText.text = descs[currentSlide]
            titleText.opacity = 1; titleText.y = 82
            badgeText.opacity = 1
            descText.opacity = 1; descText.y = 145
        }
    }
}
QMLEOF

# ------------------------------------------------------------------------------
# 5. TITANIUM DARK MOD QSS TASARIMI (MELES TEST KURULUMU İLE AYNI PALET)
# ------------------------------------------------------------------------------
cat << 'QSSEOF' > "$BRANDING_DIR/stylesheet.qss"
QWidget {
    background-color: #090d14;
    color: #e2e8f0;
    font-family: "Inter", "Segoe UI", "Ubuntu", sans-serif;
    font-size: 13px;
}

QLabel { color: #e2e8f0; }
QLabel#heading, QLabel#title { color: #ffffff; font-size: 21px; font-weight: 800; }
QLabel#subtitle { color: #94a3b8; font-size: 13px; }

QGroupBox {
    background-color: #0f1522;
    border: 1px solid #1e293b;
    border-radius: 12px;
    margin-top: 18px;
    padding-top: 12px;
}
QGroupBox::title {
    color: #38bdf8;
    font-weight: 700;
    subcontrol-origin: margin;
    left: 14px;
    padding: 0 8px;
}

QTreeView#sidebarMenuApp {
    background-color: #0b101b;
    border: none;
    border-right: 1px solid #1e293b;
    padding-top: 18px;
    font-size: 13px;
    font-weight: 600;
    outline: none;
    color: #94a3b8;
}
QTreeView#sidebarMenuApp::item {
    padding: 13px 16px;
    margin: 4px 10px;
    border-radius: 10px;
    color: #94a3b8;
    background-color: transparent;
}
QTreeView#sidebarMenuApp::item:hover {
    background-color: #131c2e;
    color: #f1f5f9;
}
QTreeView#sidebarMenuApp::item:selected {
    background-color: #132238;
    color: #ffffff;
    border: 1px solid #38bdf8;
    font-weight: 700;
}

QLineEdit, QTextEdit {
    background-color: #131b29;
    border: 1px solid #2a374b;
    border-radius: 8px;
    padding: 9px 12px;
    color: #f8fafc;
    font-size: 13px;
    selection-background-color: #38bdf8;
    selection-color: #06101c;
}
QLineEdit:focus, QTextEdit:focus { border: 1px solid #38bdf8; }

QComboBox {
    background-color: #131b29;
    border: 1px solid #2a374b;
    border-radius: 8px;
    padding: 8px 12px;
    color: #f8fafc;
    min-height: 20px;
}
QComboBox:focus, QComboBox:hover { border: 1px solid #38bdf8; }
QComboBox::drop-down { border: none; width: 28px; }
QComboBox QAbstractItemView {
    background-color: #131b29;
    border: 1px solid #2a374b;
    color: #f8fafc;
    selection-background-color: #38bdf8;
    selection-color: #06101c;
    outline: none;
}

QPushButton {
    background-color: #38bdf8;
    color: #06101c;
    border: none;
    border-radius: 9px;
    padding: 10px 22px;
    font-weight: 800;
    font-size: 13px;
}
QPushButton:hover { background-color: #7dd3fc; }
QPushButton:pressed { background-color: #0ea5e9; }
QPushButton:disabled { background-color: #1e293b; color: #64748b; }
QPushButton#cancelButton, QPushButton#quitButton {
    background-color: #131b29;
    color: #cbd5e1;
    border: 1px solid #283548;
}
QPushButton#cancelButton:hover, QPushButton#quitButton:hover {
    background-color: #1e293b;
    color: #ffffff;
    border-color: #38bdf8;
}

QCheckBox { spacing: 8px; color: #cbd5e1; }
QCheckBox::indicator {
    width: 18px; height: 18px;
    border: 1px solid #475569;
    border-radius: 5px;
    background-color: #131b29;
}
QCheckBox::indicator:checked {
    background-color: #38bdf8;
    border-color: #38bdf8;
    image: url(:/images/checkbox-checked.svg);
}

QProgressBar {
    background-color: #131b29;
    border: 1px solid #283548;
    border-radius: 10px;
    height: 20px;
    text-align: center;
    color: #ffffff;
    font-weight: 800;
}
QProgressBar::chunk { background-color: #38bdf8; border-radius: 9px; }

QScrollBar:vertical { border: none; background: #090d14; width: 8px; margin: 0; }
QScrollBar::handle:vertical { background: #283548; border-radius: 4px; min-height: 40px; }
QScrollBar::handle:vertical:hover { background: #38bdf8; }
QScrollBar:horizontal { border: none; background: #090d14; height: 8px; margin: 0; }
QScrollBar::handle:horizontal { background: #283548; border-radius: 4px; min-width: 40px; }
QScrollBar::handle:horizontal:hover { background: #38bdf8; }

QRadioButton { color: #cbd5e1; spacing: 8px; }
QRadioButton::indicator {
    width: 18px; height: 18px;
    border: 1px solid #475569;
    border-radius: 9px;
    background-color: #131b29;
}
QRadioButton::indicator:checked { background-color: #38bdf8; border-color: #38bdf8; }
QSSEOF

# ------------------------------------------------------------------------------
# 6. SİSTEM GEREKSİNİMLERİ VE KULLANICI / HOSTNAME YAPILANDIRMASI
# ------------------------------------------------------------------------------
cat << 'CONFEOF' > /etc/calamares/modules/welcome.conf
---
showSupportUrl:         false
showKnownIssuesUrl:     false
showReleaseNotesUrl:    false
requirements:
    requiredStorage:    10.0
    requiredRam:        1.0
    internetCheckUrl:   http://network-test.debian.org/nm
    check:
        - storage
        - ram
        - power
        - internet
        - root
    required:
        - storage
        - root
geoip:
    style:    "json"
    url:      "https://geoip.kde.org/v1/ubiquity"
    selector: ""
languageIcon: "locale"
defaultLanguage: "tr"
CONFEOF

# Kullanıcı Adını 'meles' Olarak Öner, Hostname'i Dinamik Olarak İste
cat << 'USERCONF' > /etc/calamares/modules/users.conf
---
defaultGroups:
    - sudo
    - audio
    - video
    - dialout
    - plugdev
    - netdev
    - users
autologinGroup: autologin
doAutologin: true
sudoersGroup: sudo
setRootPassword: false
doReusePassword: true
defaultUsername: "meles"
USERCONF

# ------------------------------------------------------------------------------
# 7. POST-INSTALL DISK KANCASI (meles@KULLANICI_ADI VE SİSTEM EŞİTLEME)
# ------------------------------------------------------------------------------
cat << 'SHELLCONF' > /etc/calamares/modules/shellprocess.conf
---
dontChroot: false
timeout: 1800
script:
    - "-sed -i 's/demo/'\"$(cat /etc/hostname)\"'/g' /etc/hosts"
    - "-glib-compile-schemas /usr/share/glib-2.0/schemas/"
    - "-dconf update"
    - "-for u in /home/*; do cp -r /etc/skel/.config \"$u/\"; chown -R $(basename \"$u\"):$(basename \"$u\") \"$u\"; done"
    - "-/usr/local/bin/meles-post-install.sh"
SHELLCONF

# İsteğe bağlı yazılımlar Calamares'ın packagechooser modülü tarafından
# packages adımına aktarılır; burada ayrıca apt komutu eklenmez.

if [ "${MELES_DRIVER_KUR:-HAYIR}" = "EVET" ]; then
    if ! command -v lspci &>/dev/null; then
        if command -v zenity &>/dev/null; then
            zenity --warning --title="Sürücü Seçeneği" \
                --text="Ekran kartı algılama aracı bulunamadı. Ek sürücüler atlanacak; kurulum devam edecek."
        fi
    else
        if lspci | grep -qi nvidia; then
            SURUCU_PAKETLERI="nvidia-driver firmware-misc-nonfree"
        elif lspci | grep -Eqi 'amd|radeon'; then
            SURUCU_PAKETLERI="xserver-xorg-video-amdgpu firmware-amd-graphics mesa-vulkan-drivers"
        elif lspci | grep -qi intel; then
            SURUCU_PAKETLERI="xserver-xorg-video-intel mesa-vulkan-drivers"
        else
            SURUCU_PAKETLERI=""
        fi

        if [ -n "$SURUCU_PAKETLERI" ]; then
            cat >> /etc/calamares/modules/shellprocess.conf << DRIVER_EOF
    - "-apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y $SURUCU_PAKETLERI"
DRIVER_EOF
        elif command -v zenity &>/dev/null; then
            zenity --warning --title="Sürücü Seçeneği" \
                --text="Desteklenen ekran kartı algılanmadı. Ek sürücüler atlanacak; kurulum devam edecek."
        fi
    fi
fi

if [ "${MELES_APP_KUR:-HAYIR}" != "EVET" ]; then
    cat >> /etc/calamares/modules/shellprocess.conf << 'APP_REMOVE_EOF'
    - "-rm -f /usr/share/applications/Meles_Browser.desktop /usr/share/applications/Meles_Hizli_Yukleyici.desktop /usr/share/applications/Meles_Surucu_Kurucu.desktop /usr/share/applications/Meles_Gelismis_Ayarlar.desktop /usr/share/applications/Meles_Guncelleme_Merkezi.desktop /usr/share/applications/Meles_Suite.desktop /usr/share/applications/Meles_App.desktop /usr/share/applications/Meles_Cihaz_Baglanti_Merkezi.desktop /usr/share/applications/Meles_Karsilama.desktop /usr/share/applications/Meles_OS_Kur.desktop /etc/skel/Desktop/Meles_Browser.desktop /etc/skel/Desktop/Meles_Hizli_Yukleyici.desktop /etc/skel/Desktop/Meles_Surucu_Kurucu.desktop /etc/skel/Desktop/Meles_OS_Kur.desktop /etc/skel/Masaüstü/Meles_Browser.desktop /etc/skel/Masaüstü/Meles_Hizli_Yukleyici.desktop /etc/skel/Masaüstü/Meles_Surucu_Kurucu.desktop /etc/skel/Masaüstü/Meles_OS_Kur.desktop"
    - "-rm -f /home/*/Desktop/Meles_Browser.desktop /home/*/Desktop/Meles_Hizli_Yukleyici.desktop /home/*/Desktop/Meles_Surucu_Kurucu.desktop /home/*/Desktop/Meles_OS_Kur.desktop /home/*/Masaüstü/Meles_Browser.desktop /home/*/Masaüstü/Meles_Hizli_Yukleyici.desktop /home/*/Masaüstü/Meles_Surucu_Kurucu.desktop /home/*/Masaüstü/Meles_OS_Kur.desktop"
    - "-rm -f /usr/local/bin/melesbrowser.py /usr/local/bin/meles-surucu-kur.sh /usr/local/bin/meles-ayarlar /usr/local/bin/meles-ayarlar-gui /usr/local/bin/meles-guncelle /usr/local/bin/meles-suite /usr/local/bin/meles-app /usr/local/bin/meles-baglanti /usr/local/bin/meles-bekci"
    - "-rm -f /etc/sudoers.d/meles-nopasswd"
    - "-rm -f /etc/xdg/autostart/meles-bekci.desktop /etc/skel/.config/autostart/meles-bekci.desktop"
    - "-rm -f /etc/xdg/autostart/meles-first-run.desktop /etc/skel/.config/autostart/meles-first-run.desktop"
APP_REMOVE_EOF
fi

# ------------------------------------------------------------------------------
# 8. BRANDING DESCRIPTOR (PENCERELİ KURULUM)
# ------------------------------------------------------------------------------
cat << 'DESCEOF' > "$BRANDING_DIR/branding.desc"
---
componentName:           melesos
welcomeStyleCalamares:   false
welcomeExpandingLogo:    true
windowExpanding:         normal
windowPlacement:         center

strings:
    productName:         Meles OS
    shortProductName:    Meles
    version:             2026.12 Titanium
    shortVersion:        2026.12
    versionedName:       Meles OS 2026.12 Titanium
    productUrl:          https://github.com/ODE-CEO/Meles-Os
    supportUrl:          https://github.com/ODE-CEO/Meles-Os
    knownIssuesUrl:      https://github.com/ODE-CEO/Meles-Os
    releaseNotesUrl:     https://github.com/ODE-CEO/Meles-Os

images:
    productLogo:         "$LOGO_IMG"
    productIcon:         "$LOGO_IMG"

slideshow:               "show.qml"
slideshowAPI:            1

style:
   SidebarBackground:    "#0b101b"
   SidebarText:          "#94a3b8"
   SidebarTextSelect:    "#ffffff"
   SidebarTextHighlight: "#132238"
   stylesheet:           "stylesheet.qss"
DESCEOF

# ------------------------------------------------------------------------------
# 9. CALAMARES AYARLARINI BAĞLAMA VE ÇALIŞTIRMA
# ------------------------------------------------------------------------------
# Wine için i386 mimarisi, paket kurulum adımından önce hedef sistemde eklenir.
cat << 'SHELLPRE_EOF' > /etc/calamares/modules/shellprocess-pre.conf
---
dontChroot: false
timeout: 600
script:
  - "dpkg --add-architecture i386"
  - "apt-get update || true"
SHELLPRE_EOF

# Canlı sisteme ait paketleri hedef sistemden kaldır; seçilenleri kur.
cat << 'PACKAGESCONF_EOF' > /etc/calamares/modules/packages.conf
---
backend: apt
update_db: true
operations:
  - try_remove:
    - live-boot
    - live-config
    - live-config-systemd
    - live-tools
PACKAGESCONF_EOF

CALAMARES_CONFIG="/etc/calamares/settings.conf"
cfg_awk() {
    # $1 = awk programı; settings.conf üzerinde güvenli düzenleme yapar.
    local program="$1" tmp_file
    tmp_file=$(mktemp) || return 1
    if awk "$program" "$CALAMARES_CONFIG" >"$tmp_file"; then
        mv "$tmp_file" "$CALAMARES_CONFIG"
    else
        rm -f "$tmp_file"
        return 1
    fi
}

if [ -f "$CALAMARES_CONFIG" ]; then
    sed -i 's/branding: debian/branding: melesos/g' "$CALAMARES_CONFIG"
    sed -i 's/branding: default/branding: melesos/g' "$CALAMARES_CONFIG"
    if grep -q "shellprocess-meles" "$CALAMARES_CONFIG"; then
        sed -i 's/shellprocess-meles/shellprocess/g' "$CALAMARES_CONFIG"
    fi

    # 1) shellprocess-pre örneğini tanımla (i386 + apt update, paketlerden önce).
    if ! grep -q 'id:[[:space:]]*shellprocess-pre' "$CALAMARES_CONFIG"; then
        if grep -qE '^[[:space:]]*instances:[[:space:]]*$' "$CALAMARES_CONFIG"; then
            cfg_awk '
                /^[[:space:]]*instances:[[:space:]]*$/ {
                    print
                    print "  - id: shellprocess-pre"
                    print "    module: shellprocess"
                    print "    config: shellprocess-pre.conf"
                    next
                }
                { print }
            '
        else
            sed -i '/^modules-search:/a\instances:\n  - id: shellprocess-pre\n    module: shellprocess\n    config: shellprocess-pre.conf' "$CALAMARES_CONFIG"
        fi
    fi

    # 2) packages adımı yoksa exec listesinde umount'tan önce ekle.
    if ! grep -qE '^[[:space:]]*-[[:space:]]*packages[[:space:]]*$' "$CALAMARES_CONFIG"; then
        cfg_awk '
            BEGIN { inserted = 0 }
            !inserted && /^[[:space:]]*-[[:space:]]*umount[[:space:]]*$/ {
                print "  - packages"
                inserted = 1
            }
            { print }
        '
    fi

    # 3) shellprocess-pre adımını packages adımından hemen önce çalıştır.
    if ! grep -qE '^[[:space:]]*-[[:space:]]*shellprocess-pre[[:space:]]*$' "$CALAMARES_CONFIG"; then
        cfg_awk '
            BEGIN { inserted = 0 }
            !inserted && /^[[:space:]]*-[[:space:]]*packages[[:space:]]*$/ {
                print "  - shellprocess-pre"
                inserted = 1
            }
            { print }
        '
    fi

    # 4) shellprocess (kurulum sonrası kanca) packages'tan sonra çalışsın.
    if ! grep -qE '^[[:space:]]*-[[:space:]]*shellprocess[[:space:]]*$' "$CALAMARES_CONFIG"; then
        cfg_awk '
            BEGIN { inserted = 0 }
            !inserted && /^[[:space:]]*-[[:space:]]*packages[[:space:]]*$/ {
                print
                print "  - shellprocess"
                inserted = 1
                next
            }
            { print }
        '
    fi

    # 4.5) Seçilen isteğe bağlı paketleri kuran Meles modülü (shellprocess öncesi).
    if ! grep -qE '^[[:space:]]*-[[:space:]]*meles-packages[[:space:]]*$' "$CALAMARES_CONFIG"; then
        cfg_awk '
            BEGIN { inserted = 0 }
            !inserted && /^[[:space:]]*-[[:space:]]*shellprocess[[:space:]]*$/ {
                print "  - meles-packages"
                inserted = 1
            }
            { print }
        '
    fi

    # 1.5) Sistem Türü packagechooser@systemtype örneğini tanımla.
    if ! grep -q 'id:[[:space:]]*systemtype' "$CALAMARES_CONFIG"; then
        if grep -qE '^[[:space:]]*instances:[[:space:]]*$' "$CALAMARES_CONFIG"; then
            cfg_awk '
                /^[[:space:]]*instances:[[:space:]]*$/ {
                    print
                    print "  - id: systemtype"
                    print "    module: packagechooser"
                    print "    config: packagechooser_systemtype.conf"
                    next
                }
                { print }
            '
        fi
    fi

    # 5) Sistem Türü ve Paket seçimi bölümlerini Calamares'ın kendi show (adım) listesine ekle.
    if ! grep -qE '^[[:space:]]*-[[:space:]]*packagechooser@systemtype[[:space:]]*$' "$CALAMARES_CONFIG"; then
        cfg_awk '
            BEGIN { in_show = 0; inserted = 0 }
            /^[[:space:]]*-[[:space:]]*show:[[:space:]]*$/ { in_show = 1; print; next }
            /^[[:space:]]*-[[:space:]]*exec:[[:space:]]*$/ { in_show = 0; print; next }
            in_show && !inserted && /^[[:space:]]*-[[:space:]]*welcome[[:space:]]*$/ {
                print
                print "  - packagechooser@systemtype"
                inserted = 1
                next
            }
            { print }
        '
    fi
    if ! grep -qE '^[[:space:]]*-[[:space:]]*packagechooser[[:space:]]*$' "$CALAMARES_CONFIG"; then
        cfg_awk '
            BEGIN { in_show = 0; inserted = 0 }
            /^[[:space:]]*-[[:space:]]*show:[[:space:]]*$/ { in_show = 1; print; next }
            /^[[:space:]]*-[[:space:]]*exec:[[:space:]]*$/ { in_show = 0; print; next }
            in_show && !inserted && /^[[:space:]]*-[[:space:]]*users[[:space:]]*$/ {
                print
                print "  - packagechooser"
                inserted = 1
                next
            }
            { print }
        '
        # users adımı bulunamazsa summary'den önce ekle.
        if ! grep -qE '^[[:space:]]*-[[:space:]]*packagechooser[[:space:]]*$' "$CALAMARES_CONFIG"; then
            sed -i '/^[[:space:]]*-[[:space:]]*summary[[:space:]]*$/i\  - packagechooser' "$CALAMARES_CONFIG"
        fi
    fi
fi

if [ "$EUID" -ne 0 ]; then
    if command -v zenity &> /dev/null; then
        zenity --error --title="Meles Kurulum Yetkisi" \
            --text="Calamares yönetici yetkisi olmadan başlatılamaz."
    fi
    exit 1
fi

echo "[+] Meles OS Kurulum Arayüzü başlatılıyor..."
CALAMARES_LOG="/var/log/calamares/meles-launch.log"
if ! mkdir -p "$(dirname "$CALAMARES_LOG")"; then
    zenity --error --title="Meles Kurulum" \
        --text="Kurulum günlük dosyası için /var/log/calamares dizini oluşturulamadı."
    exit 1
fi

if [ -d /usr/share/themes/Adwaita-dark ] || command -v gnome-shell >/dev/null 2>&1; then
    export GTK_THEME="Adwaita-dark"
    export QT_QPA_PLATFORMTHEME="gtk3"
elif [ -d /usr/share/themes/Breeze-Dark ]; then
    export GTK_THEME="Breeze-Dark"
    export QT_QPA_PLATFORMTHEME="kde"
fi
export QT_STYLE_OVERRIDE="Fusion"
(
    for _ in $(seq 1 30); do
        if command -v xdotool >/dev/null 2>&1 && command -v xrandr >/dev/null 2>&1; then
            for WINDOW_ID in $(xdotool search --name "Calamares|Meles OS" 2>/dev/null); do
                xdotool windowactivate --sync "$WINDOW_ID" 2>/dev/null || true
                xdotool windowstate --remove FULLSCREEN "$WINDOW_ID" 2>/dev/null || true
                xdotool windowstate --remove MAXIMIZED_VERT "$WINDOW_ID" 2>/dev/null || true
                xdotool windowstate --remove MAXIMIZED_HORZ "$WINDOW_ID" 2>/dev/null || true
                SCREEN_W=$(xrandr --current 2>/dev/null | awk '/ connected primary/ {print $4}' | cut -d'x' -f1)
                SCREEN_H=$(xrandr --current 2>/dev/null | awk '/ connected primary/ {print $4}' | cut -d'x' -f2 | cut -d'+' -f1)
                if [[ "$SCREEN_W" =~ ^[0-9]+$ ]] && [[ "$SCREEN_H" =~ ^[0-9]+$ ]]; then
                    WINDOW_W=1040
                    WINDOW_H=680
                    [ "$SCREEN_W" -ge 1080 ] || WINDOW_W=$((SCREEN_W - 40))
                    [ "$SCREEN_H" -ge 720 ] || WINDOW_H=$((SCREEN_H - 40))
                    xdotool windowsize "$WINDOW_ID" "$WINDOW_W" "$WINDOW_H" 2>/dev/null || true
                    POS_X=$(((SCREEN_W - WINDOW_W) / 2))
                    POS_Y=$(((SCREEN_H - WINDOW_H) / 2))
                    xdotool windowmove "$WINDOW_ID" "$POS_X" "$POS_Y" 2>/dev/null || true
                else
                    xdotool windowsize "$WINDOW_ID" 1040 680 2>/dev/null || true
                fi
                exit 0
            done
        fi
        sleep 0.25
    done
) &
WINDOW_RESIZER_PID=$!

# Calamares'ı başlatmadan önce branding ve ayar dosyasının hazır olduğundan emin ol.
if [ ! -f /etc/calamares/settings.conf ]; then
    if command -v zenity &> /dev/null; then
        zenity --error --title="Calamares Yapılandırması Eksik" \
            --text="/etc/calamares/settings.conf bulunamadı. Kurulum başlatılamıyor."
    fi
    exit 1
fi
if ! grep -q "branding: melesos" /etc/calamares/settings.conf 2>/dev/null; then
    sed -i 's/branding: .*/branding: melesos/' /etc/calamares/settings.conf 2>/dev/null || true
fi

calamares "$@" >"$CALAMARES_LOG" 2>&1 &
CALAMARES_PID=$!
printf '%s\n' "$CALAMARES_PID" > /run/meles-calamares.pid
wait "$CALAMARES_PID"
CALAMARES_STATUS=$?
rm -f /run/meles-calamares.pid
kill "$WINDOW_RESIZER_PID" 2>/dev/null || true
ACTION=$(cat /run/meles-install-action 2>/dev/null || true)
if [ "$CALAMARES_STATUS" -ne 0 ] &&
    [[ ! "$ACTION" =~ ^(desktop|cancel|reboot|shutdown)$ ]]; then
    CALAMARES_LOG_TAIL=""
    if [ -f "$CALAMARES_LOG" ]; then
        CALAMARES_LOG_TAIL=$(tail -n 20 "$CALAMARES_LOG" 2>/dev/null || true)
    fi
    zenity --error --title="Calamares Kurulum Hatası" \
        --text="Kurulum aracı hata kodu $CALAMARES_STATUS ile kapandı.\n\nAyrıntılar:\n${CALAMARES_LOG_TAIL}\n\nTam günlük: $CALAMARES_LOG"
elif [[ "$ACTION" =~ ^(desktop|cancel|reboot|shutdown)$ ]]; then
    CALAMARES_STATUS=0
fi
exit "$CALAMARES_STATUS"
