#!/usr/bin/env python3
# -*- coding: utf-8 -*-
# ==============================================================================
# MELES OS KURULUM - MASAÜSTÜ VE BOOT KURULUM SİHİRBAZI (PYQT5)
# ==============================================================================

import base64
import json
import os
import re
import shutil
import socket
import subprocess
import sys
import tempfile
from pathlib import Path

try:
    import meles_medya_cikar as medya_araci
except Exception:
    medya_araci = None

if os.environ.get("QT_QPA_PLATFORM") not in ("offscreen", "minimal"):
    if os.environ.get("DISPLAY"):
        os.environ["QT_QPA_PLATFORM"] = "xcb"
    else:
        os.environ.setdefault("QT_QPA_PLATFORM", "xcb")
os.environ.setdefault("QT_XCB_GL_INTEGRATION", "none")
os.environ.setdefault("QT_STYLE_OVERRIDE", "Fusion")

from PyQt5.QtCore import Qt, QThread, pyqtSignal, QTimer, QDateTime, QPointF, QRectF
from PyQt5.QtGui import (
    QBrush,
    QColor,
    QFont,
    QIcon,
    QPainter,
    QPalette,
    QPen,
    QPixmap,
    QPolygonF,
)
from PyQt5.QtWidgets import (
    QApplication,
    QCheckBox,
    QComboBox,
    QFrame,
    QGridLayout,
    QHBoxLayout,
    QLabel,
    QLineEdit,
    QMainWindow,
    QMessageBox,
    QProgressBar,
    QPushButton,
    QScrollArea,
    QSizePolicy,
    QStackedWidget,
    QTextEdit,
    QVBoxLayout,
    QWidget,
)

APP_NAME = "Meles OS Kurulum"
VERSION = "26S03"
SCRIPT_DIR = Path(globals().get("__file__", sys.argv[0] if sys.argv else "/usr/local/share/meles_kurulum/meles_kurulum_ui.py")).resolve().parent
BOOT_MODE = ("--boot" in sys.argv) or ("--kiosk" in sys.argv)
ACTION_FILE = Path("/run/meles-install-action")


def find_logo_path() -> str:
    for candidate in (
        Path("/usr/share/icons/meleslogo.png"),
        SCRIPT_DIR / "meleslogo.png",
        Path("/usr/local/share/meles_kurulum/meleslogo.png"),
        Path("/home/yagiz/meles_os_workspace/meleslogo.png"),
    ):
        if candidate.is_file():
            return str(candidate)
    return ""


def find_ince_ayar_cmd():
    for candidate in (
        SCRIPT_DIR / "Meles_Karsilama" / "meles_ince_ayar.sh",
        Path("/usr/local/share/meles_karsilama/meles_ince_ayar.sh"),
        Path("/usr/local/bin/meles-ince-ayar"),
        Path("/home/yagiz/meles_os_workspace/Meles_Karsilama/meles_ince_ayar.sh"),
    ):
        if candidate.exists():
            return ["bash", str(candidate)] if str(candidate).endswith(".sh") else [str(candidate)]
    return None


def find_tur_cmd():
    for candidate in (
        SCRIPT_DIR / "Meles_Karsilama" / "meles_tur.sh",
        Path("/usr/local/share/meles_karsilama/meles_tur.sh"),
        Path("/usr/local/bin/meles-tur"),
        Path("/home/yagiz/meles_os_workspace/Meles_Karsilama/meles_tur.sh"),
    ):
        if candidate.exists():
            return ["bash", str(candidate)] if str(candidate).endswith(".sh") else [str(candidate)]
    return None


def find_backend_script() -> str:
    for candidate in (
        SCRIPT_DIR / "meles_kurulum_backend.sh",
        Path("/usr/local/share/meles_kurulum/meles_kurulum_backend.sh"),
        Path("/home/yagiz/meles_os_workspace/meles_kurulum_backend.sh"),
    ):
        if candidate.is_file():
            return str(candidate)
    return ""


def detect_desktop_environment() -> str:
    xdg = os.environ.get("XDG_CURRENT_DESKTOP", "").lower()
    if "kde" in xdg or "plasma" in xdg or os.path.isdir("/usr/share/plasma"):
        return "KDE Plasma"
    if "xfce" in xdg or os.path.isfile("/usr/share/xsessions/xfce.desktop"):
        return "XFCE Modern"
    return "GNOME Titanium"


def detect_xrandr_modes():
    if os.environ.get("QT_QPA_PLATFORM") in ("offscreen", "minimal") or not os.environ.get("DISPLAY"):
        return None, []
    try:
        res = subprocess.run(["xrandr", "--query"], capture_output=True, text=True, timeout=2)
        if res.returncode != 0:
            return None, []
        output_name = None
        modes = []
        for line in res.stdout.splitlines():
            if " connected" in line:
                output_name = line.split()[0]
            elif output_name and line.startswith("   "):
                parts = line.strip().split()
                if parts and "x" in parts[0] and parts[0] not in modes:
                    modes.append(parts[0])
            elif output_name and not line.startswith(" "):
                break
        return output_name, modes[:10]
    except Exception:
        return None, []


def find_live_squashfs() -> str:
    """Find the live filesystem.squashfs using live-boot's current paths.

    Debian live-boot has used several mount layouts over time, and some
    remaster/USB tools mount the ISO at a different location.  A missing
    detection here used to silently fall back to the test simulation, so this
    function is deliberately broad and also supports an explicit override.
    """
    override = os.environ.get("MELES_SQUASHFS", "").strip()
    if override and os.path.isfile(override):
        return override

    for candidate in (
        "/run/live/medium/live/filesystem.squashfs",
        "/lib/live/mount/medium/live/filesystem.squashfs",
        "/usr/lib/live/mount/medium/live/filesystem.squashfs",
        "/run/live/rootfs/filesystem.squashfs",
        "/lib/live/mount/rootfs/filesystem.squashfs",
        "/usr/lib/live/mount/rootfs/filesystem.squashfs",
        "/live/medium/live/filesystem.squashfs",
        "/cdrom/live/filesystem.squashfs",
        "/media/cdrom/live/filesystem.squashfs",
    ):
        if os.path.isfile(candidate):
            return candidate

    # Check every mounted live/ISO medium and the common subdirectories.
    try:
        with open("/proc/mounts", "r", encoding="utf-8") as mounts:
            mount_points = []
            for line in mounts:
                fields = line.split()
                if len(fields) < 3:
                    continue
                mp = fields[1].replace("\\040", " ")
                if any(mp.startswith(prefix) for prefix in ("/run/live", "/lib/live", "/usr/lib/live", "/cdrom", "/media")):
                    mount_points.append(mp)
        for mp in dict.fromkeys(mount_points):
            for rel in (
                "live/filesystem.squashfs",
                "filesystem.squashfs",
                "casper/filesystem.squashfs",
                "LiveOS/filesystem.squashfs",
            ):
                candidate = os.path.join(mp, rel)
                if os.path.isfile(candidate):
                    return candidate
    except Exception:
        pass

    # Last resort: a shallow search.  This covers remastered ISO layouts whose
    # mount point name is not one of the known prefixes above.
    for root in ("/run/live", "/lib/live/mount", "/usr/lib/live/mount", "/cdrom", "/media"):
        if not os.path.isdir(root):
            continue
        try:
            found = subprocess.run(
                ["find", root, "-maxdepth", "5", "-type", "f", "-name", "filesystem.squashfs"],
                capture_output=True,
                text=True,
                timeout=5,
            )
            for line in found.stdout.splitlines():
                if os.path.isfile(line.strip()):
                    return line.strip()
        except Exception:
            pass
    return ""


def read_gsetting(schema: str, key: str, default: str = "-") -> str:
    try:
        res = subprocess.run(
            ["gsettings", "get", schema, key],
            capture_output=True,
            text=True,
            timeout=2,
        )
        if res.returncode == 0 and res.stdout.strip():
            return res.stdout.strip().strip("'")
    except Exception:
        pass
    return default


def format_bytes(size_bytes: int) -> str:
    if not size_bytes:
        return "0 GB"
    gb = size_bytes / (1024 ** 3)
    if gb >= 1000:
        return f"{gb / 1024:.2f} TB"
    return f"{gb:.1f} GB"


def _disk_for_device(device: str) -> str:
    """Return the physical parent disk (e.g. /dev/sdb) for a device node."""
    try:
        real = os.path.realpath(device)
        if real.startswith("/dev/loop"):
            res = subprocess.run(
                ["losetup", "-n", "-O", "BACK-FILE", real],
                capture_output=True,
                text=True,
                timeout=3,
            )
            backing = res.stdout.strip()
            if backing:
                res = subprocess.run(
                    ["df", "--output=source", backing],
                    capture_output=True,
                    text=True,
                    timeout=3,
                )
                lines = [line.strip() for line in res.stdout.splitlines() if line.strip()]
                if len(lines) > 1:
                    real = os.path.realpath(lines[-1])
        res = subprocess.run(
            ["lsblk", "-s", "-n", "-l", "-o", "NAME,TYPE", real],
            capture_output=True,
            text=True,
            timeout=3,
        )
        for line in res.stdout.splitlines():
            parts = line.split()
            if len(parts) == 2 and parts[1] == "disk":
                name = parts[0]
                if name.startswith(("loop", "ram", "zram", "sr")):
                    continue
                return f"/dev/{name}"
    except Exception:
        pass
    return ""


def detect_live_medium_disks() -> set:
    """Disks that host the running live ISO.

    Installing to the live USB itself destroys the running medium and leaves the
    internal disk untouched, which looks like a successful install with no GRUB.
    These disks must never be offered as an installation target.
    """
    disks = set()
    live_mounts = (
        "/run/live/medium",
        "/lib/live/mount/medium",
        "/usr/lib/live/mount/medium",
        "/cdrom",
        "/media/cdrom",
    )
    try:
        with open("/proc/mounts", "r", encoding="utf-8") as mounts:
            for line in mounts:
                fields = line.split()
                if len(fields) < 2:
                    continue
                src = fields[0]
                mp = fields[1].replace("\\040", " ")
                if mp not in live_mounts or not src.startswith("/dev/"):
                    continue
                disk = _disk_for_device(src)
                if disk:
                    disks.add(disk)
    except Exception:
        pass
    return disks


def detect_disks():
    """Read real block devices via lsblk without modifying anything."""
    disks = []
    try:
        res = subprocess.run(
            ["lsblk", "-J", "-b", "-d", "-o", "NAME,SIZE,MODEL,TRAN,TYPE,RM"],
            capture_output=True,
            text=True,
            timeout=4,
        )
        if res.returncode == 0:
            data = json.loads(res.stdout)
            for dev in data.get("blockdevices", []):
                if dev.get("type") != "disk":
                    continue
                name = dev.get("name", "")
                if not name or name.startswith(("loop", "ram", "zram")):
                    continue
                size_b = int(dev.get("size") or 0)
                if size_b <= 0:
                    continue
                model = (dev.get("model") or "Standart Disk").strip()
                tran = (dev.get("tran") or "Disk").upper()
                rm = bool(dev.get("rm"))
                disks.append(
                    {
                        "path": f"/dev/{name}",
                        "name": name,
                        "size_bytes": size_b,
                        "size_str": format_bytes(size_b),
                        "model": model,
                        "tran": tran,
                        "removable": rm,
                    }
                )
    except Exception:
        pass
    return disks


def check_system_environment():
    ram_gb = 0.0
    try:
        with open("/proc/meminfo", "r", encoding="utf-8") as f:
            for line in f:
                if line.startswith("MemTotal:"):
                    kb = int(line.split()[1])
                    ram_gb = kb / (1024 * 1024)
                    break
    except Exception:
        pass

    cpu_count = os.cpu_count() or 1
    is_uefi = os.path.isdir("/sys/firmware/efi")
    squashfs = find_live_squashfs()

    online = False
    try:
        sock = socket.create_connection(("8.8.8.8", 53), timeout=1.5)
        sock.close()
        online = True
    except OSError:
        online = False

    on_ac = True
    try:
        power_dir = Path("/sys/class/power_supply")
        if power_dir.exists():
            ac_files = list(power_dir.glob("AC*/online")) + list(power_dir.glob("ADP*/online"))
            if ac_files:
                on_ac = ac_files[0].read_text().strip() == "1"
    except Exception:
        pass

    return {
        "ram_gb": ram_gb,
        "cpu_count": cpu_count,
        "uefi": is_uefi,
        "live_squashfs": squashfs,
        "online": online,
        "on_ac": on_ac,
    }


STEPS = [
    ("welcome", "Hoş Geldiniz"),
    ("dil_konum", "Dil && Bölge"),
    ("masaustu", "Masaüstü Ortamı"),
    ("sistem_turu", "Sistem Türü"),
    ("disk", "Disk Seçimi"),
    ("kullanici", "Kullanıcı Hesabı"),
    ("yazilim", "Yazılım Seçimi"),
    ("ozellestirme", "Özelleştirme"),
    ("ozet", "Kurulum Özeti"),
    ("kurulum", "Kurulum"),
    ("bitis", "Tamamlandı"),
]


LANGUAGE_CHOICES = [
    {
        "id": "tr",
        "label": "Türkçe",
        "badge": "TR",
        "locale": "tr_TR.UTF-8",
        "greeting": "Merhaba",
        "summary": "Arayüz, sistem iletileri ve klavye Türkçe kurulur.",
    },
    {
        "id": "en",
        "label": "English",
        "badge": "EN",
        "locale": "en_US.UTF-8",
        "greeting": "Hello",
        "summary": "System language and messages are installed in English.",
    },
    {
        "id": "de",
        "label": "Deutsch",
        "badge": "DE",
        "locale": "de_DE.UTF-8",
        "greeting": "Hallo",
        "summary": "Systemsprache und Meldungen werden auf Deutsch installiert.",
    },
    {
        "id": "fr",
        "label": "Français",
        "badge": "FR",
        "locale": "fr_FR.UTF-8",
        "greeting": "Bonjour",
        "summary": "La langue du système et les messages seront en français.",
    },
    {
        "id": "es",
        "label": "Español",
        "badge": "ES",
        "locale": "es_ES.UTF-8",
        "greeting": "Hola",
        "summary": "El idioma del sistema y los mensajes se instalarán en español.",
    },
    {
        "id": "ar",
        "label": "العربية",
        "badge": "AR",
        "locale": "ar_SA.UTF-8",
        "greeting": "مرحبا",
        "summary": "سيتم تثبيت لغة النظام والرسائل بالعربية.",
    },
    {
        "id": "pt",
        "label": "Português",
        "badge": "PT",
        "locale": "pt_BR.UTF-8",
        "greeting": "Olá",
        "summary": "O idioma do sistema e as mensagens serão instalados em português.",
    },
    {
        "id": "it",
        "label": "Italiano",
        "badge": "IT",
        "locale": "it_IT.UTF-8",
        "greeting": "Ciao",
        "summary": "La lingua di sistema e i messaggi verranno installati in italiano.",
    },
    {
        "id": "ru",
        "label": "Русский",
        "badge": "RU",
        "locale": "ru_RU.UTF-8",
        "greeting": "Привет",
        "summary": "Язык системы и сообщения будут установлены на русском.",
    },
    {
        "id": "nl",
        "label": "Nederlands",
        "badge": "NL",
        "locale": "nl_NL.UTF-8",
        "greeting": "Hallo",
        "summary": "De systeemtaal en meldingen worden in het Nederlands geïnstalleerd.",
    },
    {
        "id": "pl",
        "label": "Polski",
        "badge": "PL",
        "locale": "pl_PL.UTF-8",
        "greeting": "Cześć",
        "summary": "Język systemu i komunikaty zostaną zainstalowane po polsku.",
    },
    {
        "id": "sv",
        "label": "Svenska",
        "badge": "SV",
        "locale": "sv_SE.UTF-8",
        "greeting": "Hej",
        "summary": "Systemets språk och meddelanden installeras på svenska.",
    },
    {
        "id": "el",
        "label": "Ελληνικά",
        "badge": "EL",
        "locale": "el_GR.UTF-8",
        "greeting": "Γεια σου",
        "summary": "Η γλώσσα του συστήματος και τα μηνύματα θα εγκατασταθούν στα ελληνικά.",
    },
    {
        "id": "ja",
        "label": "日本語",
        "badge": "JA",
        "locale": "ja_JP.UTF-8",
        "greeting": "こんにちは",
        "summary": "システムの言語とメッセージは日本語でインストールされます。",
    },
    {
        "id": "ko",
        "label": "한국어",
        "badge": "KO",
        "locale": "ko_KR.UTF-8",
        "greeting": "안녕하세요",
        "summary": "시스템 언어와 메시지가 한국어로 설치됩니다.",
    },
    {
        "id": "zh",
        "label": "中文",
        "badge": "ZH",
        "locale": "zh_CN.UTF-8",
        "greeting": "你好",
        "summary": "系统语言和提示信息将以简体中文安装。",
    },
    {
        "id": "hi",
        "label": "हिन्दी",
        "badge": "HI",
        "locale": "hi_IN.UTF-8",
        "greeting": "नमस्ते",
        "summary": "सिस्टम भाषा और संदेश हिन्दी में स्थापित किए जाएंगे।",
    },
    {
        "id": "uk",
        "label": "Українська",
        "badge": "UK",
        "locale": "uk_UA.UTF-8",
        "greeting": "Привіт",
        "summary": "Мову системи та повідомлення буде встановлено українською.",
    },
    {
        "id": "fa",
        "label": "فارسی",
        "badge": "FA",
        "locale": "fa_IR.UTF-8",
        "greeting": "سلام",
        "summary": "زبان سیستم و پیام‌ها به فارسی نصب خواهند شد.",
    },
    {
        "id": "id",
        "label": "Bahasa Indonesia",
        "badge": "ID",
        "locale": "id_ID.UTF-8",
        "greeting": "Halo",
        "summary": "Bahasa sistem dan pesan akan dipasang dalam bahasa Indonesia.",
    },
]

LOCATIONS = [
    {"id": "istanbul", "city": "İstanbul", "country": "Türkiye", "timezone": "Europe/Istanbul", "keymap": "tr", "x": 0.565, "y": 0.375},
    {"id": "london", "city": "London", "country": "Birleşik Krallık", "timezone": "Europe/London", "keymap": "gb", "x": 0.455, "y": 0.31},
    {"id": "paris", "city": "Paris", "country": "Fransa", "timezone": "Europe/Paris", "keymap": "fr", "x": 0.482, "y": 0.345},
    {"id": "berlin", "city": "Berlin", "country": "Almanya", "timezone": "Europe/Berlin", "keymap": "de", "x": 0.515, "y": 0.315},
    {"id": "madrid", "city": "Madrid", "country": "İspanya", "timezone": "Europe/Madrid", "keymap": "es", "x": 0.452, "y": 0.39},
    {"id": "moscow", "city": "Moskova", "country": "Rusya", "timezone": "Europe/Moscow", "keymap": "ru", "x": 0.59, "y": 0.27},
    {"id": "newyork", "city": "New York", "country": "ABD (Doğu)", "timezone": "America/New_York", "keymap": "us", "x": 0.25, "y": 0.37},
    {"id": "losangeles", "city": "Los Angeles", "country": "ABD (Batı)", "timezone": "America/Los_Angeles", "keymap": "us", "x": 0.125, "y": 0.405},
    {"id": "saopaulo", "city": "São Paulo", "country": "Brezilya", "timezone": "America/Sao_Paulo", "keymap": "br", "x": 0.315, "y": 0.69},
    {"id": "cairo", "city": "Kahire", "country": "Mısır", "timezone": "Africa/Cairo", "keymap": "us", "x": 0.56, "y": 0.45},
    {"id": "dubai", "city": "Dubai", "country": "BAE", "timezone": "Asia/Dubai", "keymap": "us", "x": 0.62, "y": 0.46},
    {"id": "delhi", "city": "Yeni Delhi", "country": "Hindistan", "timezone": "Asia/Kolkata", "keymap": "us", "x": 0.69, "y": 0.48},
    {"id": "tokyo", "city": "Tokyo", "country": "Japonya", "timezone": "Asia/Tokyo", "keymap": "jp", "x": 0.855, "y": 0.41},
    {"id": "sydney", "city": "Sydney", "country": "Avustralya", "timezone": "Australia/Sydney", "keymap": "us", "x": 0.865, "y": 0.73},
    {"id": "amsterdam", "city": "Amsterdam", "country": "Hollanda", "timezone": "Europe/Amsterdam", "keymap": "nl", "x": 0.487, "y": 0.29},
    {"id": "rome", "city": "Roma", "country": "İtalya", "timezone": "Europe/Rome", "keymap": "it", "x": 0.518, "y": 0.38},
    {"id": "lisbon", "city": "Lizbon", "country": "Portekiz", "timezone": "Europe/Lisbon", "keymap": "pt", "x": 0.428, "y": 0.415},
    {"id": "stockholm", "city": "Stockholm", "country": "İsveç", "timezone": "Europe/Stockholm", "keymap": "se", "x": 0.55, "y": 0.235},
    {"id": "kyiv", "city": "Kiev", "country": "Ukrayna", "timezone": "Europe/Kyiv", "keymap": "ua", "x": 0.572, "y": 0.315},
    {"id": "casablanca", "city": "Kazablanka", "country": "Fas", "timezone": "Africa/Casablanca", "keymap": "fr", "x": 0.438, "y": 0.435},
    {"id": "lagos", "city": "Lagos", "country": "Nijerya", "timezone": "Africa/Lagos", "keymap": "us", "x": 0.485, "y": 0.56},
    {"id": "nairobi", "city": "Nairobi", "country": "Kenya", "timezone": "Africa/Nairobi", "keymap": "us", "x": 0.59, "y": 0.62},
    {"id": "capetown", "city": "Cape Town", "country": "Güney Afrika", "timezone": "Africa/Johannesburg", "keymap": "us", "x": 0.545, "y": 0.8},
    {"id": "tehran", "city": "Tahran", "country": "İran", "timezone": "Asia/Tehran", "keymap": "ir", "x": 0.64, "y": 0.405},
    {"id": "baku", "city": "Bakü", "country": "Azerbaycan", "timezone": "Asia/Baku", "keymap": "az", "x": 0.612, "y": 0.395},
    {"id": "almaty", "city": "Almatı", "country": "Kazakistan", "timezone": "Asia/Almaty", "keymap": "kz", "x": 0.685, "y": 0.345},
    {"id": "beijing", "city": "Pekin", "country": "Çin", "timezone": "Asia/Shanghai", "keymap": "cn", "x": 0.795, "y": 0.39},
    {"id": "seoul", "city": "Seul", "country": "Güney Kore", "timezone": "Asia/Seoul", "keymap": "kr", "x": 0.84, "y": 0.4},
    {"id": "bangkok", "city": "Bangkok", "country": "Tayland", "timezone": "Asia/Bangkok", "keymap": "th", "x": 0.755, "y": 0.52},
    {"id": "singapore", "city": "Singapur", "country": "Singapur", "timezone": "Asia/Singapore", "keymap": "us", "x": 0.78, "y": 0.58},
    {"id": "jakarta", "city": "Cakarta", "country": "Endonezya", "timezone": "Asia/Jakarta", "keymap": "id", "x": 0.81, "y": 0.65},
    {"id": "auckland", "city": "Auckland", "country": "Yeni Zelanda", "timezone": "Pacific/Auckland", "keymap": "us", "x": 0.95, "y": 0.8},
    {"id": "vancouver", "city": "Vancouver", "country": "Kanada", "timezone": "America/Vancouver", "keymap": "us", "x": 0.13, "y": 0.28},
    {"id": "chicago", "city": "Chicago", "country": "ABD (Merkez)", "timezone": "America/Chicago", "keymap": "us", "x": 0.24, "y": 0.35},
    {"id": "mexicocity", "city": "Mexico City", "country": "Meksika", "timezone": "America/Mexico_City", "keymap": "latam", "x": 0.205, "y": 0.48},
    {"id": "lima", "city": "Lima", "country": "Peru", "timezone": "America/Lima", "keymap": "latam", "x": 0.27, "y": 0.64},
    {"id": "buenosaires", "city": "Buenos Aires", "country": "Arjantin", "timezone": "America/Argentina/Buenos_Aires", "keymap": "latam", "x": 0.32, "y": 0.79},
]

DESKTOP_CHOICES = [
    {
        "id": "gnome",
        "label": "GNOME",
        "title": "GNOME Titanium",
        "badge": "VARSAYILAN",
        "dm": "gdm3",
        "session": "gnome-xorg",
        "summary": "Güncel GNOME masaüstü; Meles ArcMenu başlat menüsü ve ortalanmış ikon görev çubuğu ile gelir.",
        "features": [
            "GDM3 oturum yöneticisi ve GNOME Xorg oturumu",
            "ArcMenu Windows düzeni ve Dash-to-Panel ortalanmış ikon çubuğu",
            "Blur, bildirim ve kaynak izleme Meles GNOME uzantıları",
        ],
    },
    {
        "id": "xfce",
        "label": "XFCE",
        "title": "XFCE Modern",
        "badge": "HAFİF",
        "dm": "lightdm",
        "session": "xfce",
        "summary": "Düşük bellek ve işlemci kullanımı için hafif XFCE masaüstü; ortalanmış ikon paneli ve Whisker menüsü.",
        "features": [
            "LightDM oturum yöneticisi ve XFCE oturumu",
            "Whisker başlat menüsü ve ortalanmış ikon-only görev listesi",
            "Arc-Dark tema, Papirus-Dark simgeler ve XFCE terminal",
        ],
    },
    {
        "id": "kde",
        "label": "KDE",
        "title": "KDE Plasma",
        "badge": "ZENGİN",
        "dm": "sddm",
        "session": "plasma.desktop",
        "summary": "Güçlü ve özelleştirilebilir KDE Plasma masaüstü; ortalanmış kompakt ikon görev çubuğu ve Kickoff menüsü.",
        "features": [
            "SDDM oturum yöneticisi ve Plasma X11 oturumu",
            "Kompakt ortalanmış ikon görev çubuğu (icontasks)",
            "MelesDark renk şeması, Meles SDDM teması ve Breeze-Dark",
        ],
    },
    {
        "id": "macos",
        "label": "Meles Aqua",
        "title": "Meles Aqua",
        "badge": "YENİ",
        "dm": "lightdm",
        "session": "meles-macos",
        "summary": "Meles Aqua masaüstü seçeneği; KDE Plasma tabanlı oturumda üstte Meles menü çubuğu, altta ortalanmış Plank dock ve solda pencere düğmeleri.",
        "features": [
            "LightDM oturum yöneticisi ve KDE Plasma X11 tabanlı Meles Aqua oturumu",
            "Üstte solda Meles logolu Kickoff, sağda sistem tepsisi ve saat içeren ince Plasma paneli",
            "Altta büyüteçli, ortalanmış yarı saydam Plank dock; KWin blur ve animasyon kompozitörü",
            "Arc-Dark/Breeze-Dark uyumlu koyu görünüm, Papirus-Dark ikonlar ve solda pencere düğmeleri",
        ],
    },
    {
        "id": "flutbox",
        "label": "Flutbox",
        "title": "Flutbox Ultra Hafif",
        "badge": "ULTRA HAFİF",
        "dm": "lightdm",
        "session": "flutbox",
        "summary": "Düşük donanımlı bilgisayarlar için Fluxbox tabanlı ultra hafif oturum; altta ince tint2 paneli, rofi başlatıcı ve xterm.",
        "features": [
            "LightDM oturum yöneticisi ve Flutbox (Fluxbox) X11 oturumu",
            "Fluxbox pencere yöneticisi: çok düşük RAM ve CPU kullanımı",
            "Altta ortalanmış ikon görev çubuğu ve saat içeren ince tint2 paneli",
            "Rofi uygulama başlatıcı, xterm terminal ve feh duvar kağıdı",
            "Koyu Meles Fluxbox stili, Arc-Dark ve Papirus-Dark uyumu",
        ],
    },
]

SYSTEM_PROFILES = [
    {
        "id": "Masaüstü",
        "icon": "🖥️",
        "badge": "ÖNERİLEN",
        "color": "#d4d4d4",
        "disk_req": "12 GB+",
        "ram_req": "2 GB+",
        "summary": "Seçtiğiniz masaüstü ortamı ile günlük kullanım için dengeli Meles OS profili.",
        "includes": [
            "Seçilen masaüstü ortamı (GNOME, XFCE, KDE Plasma, Meles Aqua veya Flutbox)",
            "Meles Merkez, Paket Merkezi ve sistem temel araçları",
            "Ofis, tarayıcı ve yedekleme uygulamalarını ek yazılım adımında seçebilirsiniz",
        ],
    },
    {
        "id": "Oyun İstasyonu",
        "icon": "🎮",
        "badge": "PERFORMANS",
        "color": "#bdbdbd",
        "disk_req": "18 GB+",
        "ram_req": "4 GB+",
        "summary": "Oyun odaklı çalışma profili; oyun uygulamalarını ek yazılım adımında seçin.",
        "includes": [
            "Oyun kataloğu: Steam, Lutris, Wine + Winetricks ve GameMode/MangoHud",
            "Seçilen oyun uygulamaları için i386 çoklu mimari desteği otomatik hazırlanır",
            "MESA_GL_THREAD & RADV_PERFTEST oyun çekirdek/çevre iyileştirmeleri",
            "Seçilmeyen oyun uygulamaları kurulmaz; seçim Ek Yazılım adımındadır",
        ],
    },
    {
        "id": "Geliştirici",
        "icon": "💻",
        "badge": "KODLAMA",
        "color": "#d4d4d4",
        "disk_req": "15 GB+",
        "ram_req": "4 GB+",
        "summary": "Yazılım geliştirme profili; geliştirme araçlarını ek yazılım adımında seçin.",
        "includes": [
            "Geliştirme kataloğu: Geany, Git, Build-Essential, Python venv/pip, Vim ve ShellCheck",
            "Meld, ShellCheck, Vim ve JetBrains Mono yazı tipi",
            "Meles Sistem Onarım ve hızlı terminal araçları",
            "Seçilmeyen geliştirme uygulamaları kurulmaz; seçim Ek Yazılım adımındadır",
        ],
    },
    {
        "id": "Siber Güvenlik",
        "icon": "🛡️",
        "badge": "GÜVENLİK",
        "color": "#7dd3fc",
        "disk_req": "12 GB+",
        "ram_req": "2 GB+",
        "summary": "Ağ analizi, sızma testi, parola denetimi ve kötü yazılım taraması için güvenlik profili.",
        "includes": [
            "Siber Güvenlik kataloğu: Nmap, Wireshark, Tshark, Tcpdump ve Netcat",
            "Sızma testi: Nikto, SQLmap, Gobuster, Dirb, Wfuzz ve Hydra",
            "Parola ve kablosuz: John, Hashcat, Aircrack-ng; savunma: ClamAV, Lynis, Rkhunter, Chkrootkit ve KeePassXC",
            "Güvenlik araçları varsayılan kurulmaz; Ek Yazılım adımında seçilenler internetten kurulur",
        ],
    },
    {
        "id": "Sunucu",
        "icon": "🗄️",
        "badge": "AĞ & SERVİS",
        "color": "#c4c4c4",
        "disk_req": "8 GB+",
        "ram_req": "1 GB+",
        "summary": "Temel sistem ve ağ altyapısı; sunucu araçlarını isteğe bağlı olarak sonradan kurun.",
        "includes": [
            "Temel Meles OS sistemi, ağ bağlantısı ve terminal araçları",
            "ZRAM bellek sıkıştırma ve EarlyOOM kararlılık koruması",
            "OpenSSH, UFW, Tmux gibi araçlar varsayılan kurulmaz; Paket Merkezi'nden seçilir",
        ],
    },
    {
        "id": "Minimal",
        "icon": "⚡",
        "badge": "HAFİF",
        "color": "#cccccc",
        "disk_req": "8 GB+",
        "ram_req": "1 GB+",
        "summary": "Yalnızca çekirdek Meles OS sistemi ve temel araçlar; gereksiz hiçbir ek paket kurulmaz.",
        "includes": [
            "Temel Debian Bookworm + Meles Titanium masaüstü çekirdeği",
            "Ek ofis, oyun veya grafik paketleri kurulmaz — sonradan kendiniz seçersiniz",
            "Eski veya düşük RAM'li donanımlar için en hızlı başlangıç",
        ],
    },
]

SOFTWARE_CATALOG = [
    (
        "Ofis",
        "Belgeler, tablolar ve sunumlar",
        [
            ("LibreOffice", "libreoffice", "Writer, Calc, Impress Türkçe ofis paketi", False),
            ("OnlyOffice (Flathub)", "flatpak:org.onlyoffice.desktopeditors", "Modern DOCX/XLSX uyumlu ofis", False),
            ("Evince PDF", "evince", "Hızlı PDF ve belge görüntüleyici", False),
        ],
    ),
    (
        "Oyun",
        "Oyun mağazaları ve uyumluluk katmanları",
        [
            ("Steam", "steam-installer", "PC oyun platformu", False),
            ("Lutris", "lutris", "Evrensel oyun başlatıcı", False),
            ("Wine + Winetricks", "wine winetricks", "Windows uygulamaları ve oyunları için uyumluluk", False),
            ("GameMode & MangoHud", "gamemode mangohud", "FPS ve performans katmanı", False),
        ],
    ),
    (
        "Kodlama",
        "Geliştirme ortamları ve derleyiciler",
        [
            ("Geany & Git", "geany git", "Hafif kod editörü ve sürüm kontrolü", False),
            ("Build-Essential (GCC)", "build-essential", "C/C++ derleme araç takımı", False),
            ("Python Pip & Venv", "python3-venv python3-pip", "Python sanal ortam ve paket aracı", False),
            ("Vim & ShellCheck", "vim shellcheck", "Terminal editörü ve kabuk betiği denetleyici", False),
        ],
    ),
    (
        "Grafik",
        "Görsel düzenleme ve vektör tasarım",
        [
            ("GIMP", "gimp", "Gelişmiş fotoğraf ve piksel düzenleme", False),
            ("Inkscape", "inkscape", "SVG vektör grafik tasarımı", False),
        ],
    ),
    (
        "İnternet",
        "Tarayıcı, e-posta ve dosya aktarımı",
        [
            ("Firefox ESR", "firefox-esr", "Güvenli ve hızlı web tarayıcısı", False),
            ("Thunderbird", "thunderbird", "Masaüstü e-posta istemcisi", False),
            ("FileZilla", "filezilla", "FTP/SFTP dosya aktarım aracı", False),
        ],
    ),
    (
        "Sistem",
        "Yedekleme, disk ve temizlik araçları",
        [
            ("Timeshift", "timeshift", "Sistem anlık görüntü ve geri yükleme", False),
            ("GParted", "gparted", "Disk bölümleme yöneticisi", False),
            ("BleachBit", "bleachbit", "Sistem önbellek ve gereksiz dosya temizleyici", False),
        ],
    ),
    (
        "Telefon & Bağlantı",
        "Telefon eşleştirme, bildirim ve kablosuz dosya paylaşımı",
        [
            ("KDE Connect", "kdeconnect", "Android/iOS bildirim, pano ve dosya paylaşımı (KDE/XFCE)", False),
            ("GSConnect (GNOME)", "gnome-shell-extension-gsconnect", "GNOME Shell için yerel KDE Connect eklentisi", False),
            ("Nautilus KDE Connect", "nautilus-kdeconnect", "GNOME Dosyalar sağ tık telefon gönderme eklentisi", False),
            ("LocalSend (Flathub)", "flatpak:org.localsend.localsend_app", "Yerel ağda telefon ve PC arası hızlı dosya aktarımı", False),
            ("Warpinator (Flathub)", "flatpak:org.x.Warpinator", "Yerel ağda şifreli ve kolay dosya paylaşımı", False),
            ("Syncthing", "syncthing", "Cihazlar arası otomatik ve gizli dosya eşitleme", False),
        ],
    ),
    (
        "Siber Güvenlik: Ağ Analizi",
        "Ağ trafiği izleme, tarama ve paket yakalama",
        [
            ("Nmap", "nmap", "Ağ keşfi, port taraması ve servis tespiti", False),
            ("Wireshark", "wireshark", "Derinlemesine ağ protokolü analiz programı", False),
            ("Tshark", "tshark", "Wireshark'ın terminal tabanlı paket analiz aracı", False),
            ("Tcpdump", "tcpdump", "Komut satırı paket yakalama aracı", False),
            ("Netcat", "netcat-openbsd", "Ağ bağlantıları için çok yönlü ağ aracı", False),
            ("Ettercap", "ettercap-graphical", "Ağ trafiği analizi ve güvenlik denetimi", False),
        ],
    ),
    (
        "Siber Güvenlik: Sızma Testi",
        "Web uygulaması, dizin ve zafiyet tarama araçları",
        [
            ("Nikto", "nikto", "Web sunucusu zafiyet tarayıcısı", False),
            ("SQLmap", "sqlmap", "SQL enjeksiyonu tespit ve test aracı", False),
            ("Gobuster", "gobuster", "Dizin, DNS ve sanal host keşif aracı", False),
            ("Dirb", "dirb", "Web içerik ve dizin tarayıcısı", False),
            ("Wfuzz", "wfuzz", "Web uygulaması bulanıklaştırma aracı", False),
        ],
    ),
    (
        "Siber Güvenlik: Parola Denetimi",
        "Parola gücü ve kablosuz ağ test araçları",
        [
            ("Hydra", "hydra", "Çok protokollü parola denetim aracı", False),
            ("John the Ripper", "john", "Parola gücü testi ve kırma aracı", False),
            ("Hashcat", "hashcat", "GPU destekli parola kurtarma ve denetim aracı", False),
            ("Aircrack-ng", "aircrack-ng", "Kablosuz ağ güvenliği denetim paketi", False),
        ],
    ),
    (
        "Siber Güvenlik: Savunma ve Denetim",
        "Kötü yazılım taraması, sistem denetimi ve parola kasası",
        [
            ("ClamAV", "clamav", "Açık kaynaklı antivirüs ve kötü yazılım tarayıcısı", False),
            ("Lynis", "lynis", "Linux sistem güvenlik denetim aracı", False),
            ("Rkhunter", "rkhunter", "Rootkit tespit ve sistem denetim aracı", False),
            ("Chkrootkit", "chkrootkit", "Yerel rootkit varlığı tarayıcısı", False),
            ("KeePassXC", "keepassxc", "Çevrimdışı parola kasası ve yöneticisi", False),
        ],
    ),
]



# "Önerilen Paketleri Seç" düğmesinin işaretleyeceği ek yazılımlar.
# Anahtarlar SOFTWARE_CATALOG içindeki "Kategori/Uygulama Adı" biçimindedir.
# Bu düğme yalnızca ek yazılım kataloğunu etkiler; Meles uygulamalarına dokunmaz.
SOFTWARE_RECOMMENDED = (
    "Ofis/LibreOffice",
    "Ofis/OnlyOffice (Flathub)",
    "Ofis/Evince PDF",
    "İnternet/Firefox ESR",
    "İnternet/Thunderbird",
    "Grafik/GIMP",
    "Sistem/Timeshift",
    "Sistem/GParted",
    "Kodlama/Geany & Git",
    "Kodlama/Python Pip & Venv",
)

# Zorunlu Meles uygulamaları: kurulumda işaretli gelir, kullanıcı işaretini
# kaldıramaz ve hedef sistemden kaldırılamaz. Meles Güncelleme Merkezi tüm
# Meles uygulamalarının güncellemelerini yöneten zorunlu bileşendir.
MELES_MANDATORY_APPS = frozenset({"meles-guncelleme"})

# Kendi geliştirdiğimiz Meles uygulamaları: kurulumda işaretli bırakılanlar kalır,
# işareti kaldırılanlar hedef sistemden (uygulama, kısayol ve otomatik başlatma
# girdileriyle birlikte) kaldırılır. Varsayılan olarak tümü kurulu gelir.
MELES_APP_CATALOG = [
    (
        "meles-merkez",
        "Meles Merkez",
        "Tüm Meles uygulamalarını tek yerden arayın ve başlatın",
        True,
        (
            "/usr/local/bin/meles_merkez.py",
            "/usr/share/applications/Meles_Merkez.desktop",
            "/etc/skel/Desktop/Meles_Merkez.desktop",
            "/etc/skel/Masaüstü/Meles_Merkez.desktop",
        ),
    ),
    (
        "meles-guncelleme",
        "Meles Güncelleme Merkezi",
        "Meles uygulamalarını GitHub sunucusundan güncelleyin",
        True,
        (
            "/usr/local/bin/meles_guncelleme_merkezi.py",
            "/usr/local/bin/meles-os-guncelleme",
            "/usr/share/applications/Meles_Guncelleme_Merkezi.desktop",
            "/etc/xdg/autostart/meles-guncelleme-bildirim.desktop",
        ),
    ),
    (
        "meles-karsilama",
        "Meles Karşılama",
        "Karşılama ekranı, sistem turu ve Meles İnce Ayar araçları",
        True,
        (
            "/usr/local/share/meles_karsilama",
            "/usr/local/bin/meles-karsilama",
            "/usr/local/bin/meles-araclar",
            "/usr/local/bin/meles-ince-ayar",
            "/usr/local/bin/meles-tur",
            "/usr/share/applications/Meles_Karsilama.desktop",
            "/etc/skel/.config/autostart/meles-karsilama.desktop",
        ),
    ),
    (
        "meles-surucu",
        "Sürücü Kurma Merkezi",
        "Ekran kartı, ağ ve ses sürücülerini algılayıp kurun",
        True,
        (
            "/usr/local/bin/meles_surucu_merkezi.py",
            "/usr/local/bin/meles-surucu-merkezi",
            "/usr/share/applications/Meles_Surucu_Merkezi.desktop",
        ),
    ),
    (
        "meles-kontrol",
        "Meles Kontrol Merkezi",
        "Donanım, kaynak izleme ve performans yönetimi",
        True,
        (
            "/usr/local/bin/meles_glass_center.py",
            "/usr/share/applications/Meles_Kontrol_Merkezi.desktop",
        ),
    ),
    (
        "meles-paket-guncelleme",
        "Paket Kurma ve Güncelleme Merkezi",
        "Paket kurun, kaldırın ve sistemi güncelleyin",
        True,
        (
            "/usr/local/bin/meles-guncelleme-merkezi",
            "/usr/share/applications/Meles_Paket_Guncelleme.desktop",
        ),
    ),
    (
        "meles-paket-merkezi",
        "Meles Paket Merkezi",
        "Depolardaki paketleri arayın, kurun veya kaldırın",
        True,
        (
            "/usr/local/bin/meles-hizli-yukleyici.sh",
            "/usr/share/applications/Meles_Paket_Yukleyici.desktop",
        ),
    ),
    (
        "meles-sistem-onarim",
        "Meles Sistem Onarımı",
        "Paket, önyükleme ve sürücü tanılaması çalıştırın",
        True,
        (
            "/usr/local/bin/meles-sistem-onarim.py",
            "/usr/local/bin/meles-sistem-onarim.sh",
            "/usr/share/applications/Meles_Sistem_Onarim.desktop",
        ),
    ),
    (
        "meles-tasking",
        "Meles Görev Yöneticisi",
        "Çalışan süreçleri, RAM ve CPU kullanımını izleyin",
        True,
        (
            "/usr/local/bin/meles-tasking",
            "/usr/share/applications/Meles_Tasking.desktop",
        ),
    ),
    (
        "meles-ekran-alintisi",
        "Hızlı Ekran Alıntısı",
        "Ekranın bir bölümünü veya tamamını kaydedin",
        True,
        (
            "/usr/local/bin/meles-ekran-alintisi",
            "/usr/share/applications/Meles_Ekran_Alintisi.desktop",
        ),
    ),
    (
        "meles-gelismis-ayarlar",
        "Gelişmiş Ayarlar",
        "Sistem ve görünüm kontrol merkezi",
        True,
        (
            "/usr/local/bin/meles-ayarlar-gui",
            "/usr/local/bin/meles-ayarlar",
            "/usr/share/applications/Meles_Gelismis_Ayarlar.desktop",
        ),
    ),
    (
        "meles-suite",
        "Meles Suite",
        "Meles sistem araçları paketi",
        True,
        (
            "/usr/local/bin/meles-suite",
            "/usr/share/applications/Meles_Suite.desktop",
        ),
    ),
    (
        "meles-app",
        "Meles App",
        "Meles uygulama yöneticisi",
        True,
        (
            "/usr/local/bin/meles-app",
            "/usr/share/applications/Meles_App.desktop",
        ),
    ),
    (
        "meles-baglanti",
        "Cihaz Bağlantı Merkezi",
        "Wi-Fi ve Bluetooth aygıt yöneticisi",
        True,
        (
            "/usr/local/bin/meles-baglanti",
            "/usr/share/applications/Meles_Cihaz_Baglanti_Merkezi.desktop",
        ),
    ),
    (
        "meles-telefon",
        "Telefon Bağlantısı",
        "Telefonunuzu bilgisayarınıza bağlayın",
        True,
        (
            "/usr/local/bin/meles-telefon",
            "/usr/share/applications/Meles_Telefon_Baglantisi.desktop",
        ),
    ),
    (
        "meles-yedekleme",
        "Meles Yedekleme",
        "Önemli dosyalarınızı yedekleyin",
        True,
        (
            "/usr/local/bin/meles-yedekleme",
            "/usr/share/applications/Meles_Yedekleme.desktop",
        ),
    ),
    (
        "meles-ilk-acilis",
        "Meles Başlangıç Yardımcısı",
        "Oyun, ofis ve geliştirici uygulamalarını keşfedin",
        True,
        (
            "/usr/local/bin/meles_first_run.py",
            "/usr/share/applications/Meles_Ilk_Acilis.desktop",
        ),
    ),
    (
        "meles-turbo",
        "Meles Turbo",
        "Performans modu ve tepsi araçları",
        True,
        (
            "/usr/local/bin/meles-turbo.sh",
            "/usr/local/bin/meles-turbo-launcher.sh",
            "/usr/local/bin/meles-turbo-tray.sh",
            "/etc/xdg/autostart/meles-turbo-tray.desktop",
            "/etc/skel/.config/autostart/meles-turbo-tray.desktop",
            "/usr/share/applications/Meles_Turbo.desktop",
        ),
    ),
    (
        "meles-exe-runner",
        "Meles Windows Köprüsü",
        "Windows uygulamalarını çalıştırıcı",
        True,
        (
            "/usr/local/bin/meles-exe-runner.sh",
            "/usr/share/applications/meles-exe-runner.desktop",
        ),
    ),
    (
        "meles-kurtarma-test",
        "Kurtarma Menüsü Testi",
        "Hata ekranı ve Meles Ayarlar ve Kurtarma Menüsü testi",
        True,
        (
            "/usr/local/bin/meles-kurtarma-test",
            "/usr/share/applications/Kurtarma_Menusu_Test.desktop",
            "/etc/skel/Desktop/Kurtarma_Menusu_Test.desktop",
            "/etc/skel/Masaüstü/Kurtarma_Menusu_Test.desktop",
        ),
    ),
]


SOFTWARE_CATEGORY_STYLE = {
    "Ofis": ("applications-office", "OF", "#38bdf8"),
    "Oyun": ("applications-games", "OY", "#a78bfa"),
    "Kodlama": ("applications-development", "KD", "#34d399"),
    "Grafik": ("applications-graphics", "GR", "#f472b6"),
    "İnternet": ("applications-internet", "IN", "#60a5fa"),
    "Sistem": ("applications-system", "SS", "#94a3b8"),
    "Telefon & Bağlantı": ("phone", "TB", "#38bdf8"),
    "Siber Güvenlik: Ağ Analizi": ("preferences-system-network", "AG", "#f59e0b"),
    "Siber Güvenlik: Sızma Testi": ("security-high", "SZ", "#ef4444"),
    "Siber Güvenlik: Parola Denetimi": ("security-medium", "PR", "#fb923c"),
    "Siber Güvenlik: Savunma ve Denetim": ("security-low", "SV", "#22c55e"),
}

SOFTWARE_APP_THEME_ICONS = {
    "libreoffice": ("libreoffice-startcenter", "libreoffice-writer", "x-office-document"),
    "onlyoffice": ("onlyoffice-desktopeditors", "x-office-document"),
    "evince": ("org.gnome.Evince", "evince", "x-office-document"),
    "steam": ("steam", "applications-games"),
    "lutris": ("net.lutris.Lutris", "lutris", "applications-games"),
    "wine": ("wine", "applications-games"),
    "gamemode": ("applications-games", "utilities-system-monitor"),
    "geany": ("geany", "applications-development"),
    "git": ("git", "applications-development"),
    "build-essential": ("applications-development", "text-x-csrc"),
    "python3-venv": ("python", "applications-development"),
    "vim": ("vim", "applications-development"),
    "gimp": ("gimp", "applications-graphics"),
    "inkscape": ("inkscape", "applications-graphics"),
    "firefox": ("firefox-esr", "firefox", "applications-internet"),
    "thunderbird": ("thunderbird", "applications-internet"),
    "filezilla": ("filezilla", "applications-internet"),
    "timeshift": ("timeshift", "applications-system"),
    "gparted": ("gparted", "applications-system"),
    "bleachbit": ("bleachbit", "applications-system"),
    "kdeconnect": ("kdeconnect", "phone", "preferences-system-network"),
    "gsconnect": ("org.gnome.Shell.Extensions.GSConnect", "kdeconnect", "phone"),
    "localsend": ("org.localsend.localsend_app", "folder-remote", "phone"),
    "warpinator": ("org.x.Warpinator", "folder-remote", "preferences-system-network"),
    "syncthing": ("syncthing", "folder-sync", "preferences-system-network"),
    "nmap": ("nmap", "preferences-system-network"),
    "wireshark": ("org.wireshark.Wireshark", "wireshark", "preferences-system-network"),
    "tshark": ("wireshark", "preferences-system-network"),
    "tcpdump": ("utilities-terminal", "network-wired"),
    "netcat": ("utilities-terminal", "network-wired"),
    "ettercap": ("ettercap", "preferences-system-network"),
    "nikto": ("security-high", "applications-internet"),
    "sqlmap": ("security-high", "applications-internet"),
    "gobuster": ("security-high", "applications-internet"),
    "dirb": ("security-high", "applications-internet"),
    "wfuzz": ("security-high", "applications-internet"),
    "hydra": ("security-medium", "applications-internet"),
    "john": ("security-medium", "applications-internet"),
    "hashcat": ("security-medium", "applications-internet"),
    "aircrack": ("network-wireless", "security-medium"),
    "clamav": ("clamav", "security-low"),
    "lynis": ("security-low", "applications-system"),
    "rkhunter": ("security-low", "applications-system"),
    "chkrootkit": ("security-low", "applications-system"),
    "keepassxc": ("org.keepassxc.KeePassXC", "keepassxc", "security-low"),
}


def software_icon_pixmap(theme_names, letter, accent="#38bdf8", size=26):
    """Tema ikonunu döndürür; bulunamazsa güvenli çizilmiş yedek ikon üretir."""
    for name in theme_names or ():
        try:
            icon = QIcon.fromTheme(name)
            if not icon.isNull():
                pm = icon.pixmap(size, size)
                if not pm.isNull():
                    return pm
        except Exception:
            continue
    pm = QPixmap(size, size)
    pm.fill(Qt.transparent)
    painter = QPainter(pm)
    painter.setRenderHint(QPainter.Antialiasing, True)
    painter.setPen(Qt.NoPen)
    painter.setBrush(QColor(accent))
    painter.drawRoundedRect(1, 1, size - 2, size - 2, max(5, size // 4), max(5, size // 4))
    painter.setPen(QColor("#05070c"))
    font = QFont("Inter", max(8, int(size * 0.40)))
    font.setBold(True)
    painter.setFont(font)
    painter.drawText(pm.rect(), Qt.AlignCenter, str(letter or "M")[:2])
    painter.end()
    return pm


def software_app_pixmap(app_name, pkg_name, cat_name, size=24):
    accent = SOFTWARE_CATEGORY_STYLE.get(cat_name, ("", "M", "#38bdf8"))[2]
    names = ()
    pkg_low = str(pkg_name or "").lower()
    for token, icon_names in SOFTWARE_APP_THEME_ICONS.items():
        if token in pkg_low:
            names = icon_names
            break
    if not names:
        names = SOFTWARE_CATEGORY_STYLE.get(cat_name, ("", "M", accent))[0:1]
    return software_icon_pixmap(names, str(app_name or "M")[:1].upper(), accent, size)


def apply_dark_palette(app=None):
    """Qt varsayılan açık paletinin siyah yazıları görünmez kılmasını engeller."""
    app = app or QApplication.instance()
    if app is None:
        return
    pal = QPalette()
    pal.setColor(QPalette.Window, QColor("#000000"))
    pal.setColor(QPalette.WindowText, QColor("#f5f5f5"))
    pal.setColor(QPalette.Base, QColor("#0a0a0a"))
    pal.setColor(QPalette.AlternateBase, QColor("#141414"))
    pal.setColor(QPalette.ToolTipBase, QColor("#0a0a0a"))
    pal.setColor(QPalette.ToolTipText, QColor("#f5f5f5"))
    pal.setColor(QPalette.Text, QColor("#f5f5f5"))
    pal.setColor(QPalette.Button, QColor("#0f0f0f"))
    pal.setColor(QPalette.ButtonText, QColor("#f5f5f5"))
    pal.setColor(QPalette.BrightText, QColor("#ffffff"))
    pal.setColor(QPalette.Highlight, QColor("#e5e5e5"))
    pal.setColor(QPalette.HighlightedText, QColor("#000000"))
    pal.setColor(QPalette.Disabled, QPalette.WindowText, QColor("#666666"))
    pal.setColor(QPalette.Disabled, QPalette.Text, QColor("#666666"))
    pal.setColor(QPalette.Disabled, QPalette.ButtonText, QColor("#666666"))
    app.setPalette(pal)


class LocationMapWidget(QWidget):
    locationChosen = pyqtSignal(str)

    def __init__(self, parent=None):
        super().__init__(parent)
        self.setMinimumHeight(250)
        self.setMouseTracking(True)
        self.setCursor(Qt.PointingHandCursor)
        self.selected_id = "istanbul"
        self.hover_id = ""

    def set_selected(self, loc_id: str):
        self.selected_id = loc_id
        self.update()

    def _map_rect(self) -> QRectF:
        return QRectF(14, 10, max(120.0, self.width() - 28.0), max(120.0, self.height() - 20.0))

    def _pin_pos(self, loc: dict) -> QPointF:
        r = self._map_rect()
        return QPointF(r.left() + loc["x"] * r.width(), r.top() + loc["y"] * r.height())

    def _nearest_location(self, pos: QPointF):
        best = None
        best_d = 9999.0
        for loc in LOCATIONS:
            p = self._pin_pos(loc)
            d = ((p.x() - pos.x()) ** 2 + (p.y() - pos.y()) ** 2) ** 0.5
            if d < best_d:
                best_d = d
                best = loc
        return best if best_d <= 28 else None

    def mouseMoveEvent(self, event):
        loc = self._nearest_location(QPointF(event.pos()))
        hover = loc["id"] if loc else ""
        if hover != self.hover_id:
            self.hover_id = hover
            self.update()
        super().mouseMoveEvent(event)

    def leaveEvent(self, event):
        if self.hover_id:
            self.hover_id = ""
            self.update()
        super().leaveEvent(event)

    def mousePressEvent(self, event):
        if event.button() == Qt.LeftButton:
            loc = self._nearest_location(QPointF(event.pos()))
            if loc:
                self.selected_id = loc["id"]
                self.locationChosen.emit(loc["id"])
                self.update()
        super().mousePressEvent(event)

    def paintEvent(self, event):
        p = QPainter(self)
        p.setRenderHint(QPainter.Antialiasing, True)
        r = self._map_rect()
        p.setPen(QPen(QColor("#2b2b2b"), 1))
        p.setBrush(QColor("#070b12"))
        p.drawRoundedRect(r, 14, 14)

        # Okyanus ızgarası
        p.setPen(QPen(QColor("#121a26"), 1))
        for i in range(1, 8):
            x = r.left() + r.width() * i / 8.0
            p.drawLine(QPointF(x, r.top() + 4), QPointF(x, r.bottom() - 4))
        for j in range(1, 5):
            y = r.top() + r.height() * j / 5.0
            p.drawLine(QPointF(r.left() + 4, y), QPointF(r.right() - 4, y))

        # Kıtalar (sade stilize harita)
        def poly(points, color):
            q = QPolygonF([QPointF(r.left() + x * r.width(), r.top() + y * r.height()) for x, y in points])
            p.setPen(Qt.NoPen)
            p.setBrush(QColor(color))
            p.drawPolygon(q)

        poly([(0.12, 0.26), (0.24, 0.18), (0.36, 0.24), (0.37, 0.38), (0.31, 0.48), (0.24, 0.56), (0.19, 0.46), (0.12, 0.38)], "#1c2d42")
        poly([(0.25, 0.52), (0.34, 0.55), (0.37, 0.68), (0.33, 0.83), (0.29, 0.88), (0.28, 0.74), (0.24, 0.62)], "#18283b")
        poly([(0.44, 0.26), (0.53, 0.23), (0.59, 0.28), (0.56, 0.37), (0.49, 0.38), (0.43, 0.35)], "#20344b")
        poly([(0.48, 0.42), (0.57, 0.42), (0.61, 0.54), (0.58, 0.72), (0.52, 0.77), (0.48, 0.64), (0.45, 0.52)], "#1a2b3f")
        poly([(0.59, 0.24), (0.78, 0.20), (0.89, 0.30), (0.87, 0.44), (0.76, 0.50), (0.68, 0.46), (0.61, 0.37)], "#20344b")
        poly([(0.79, 0.68), (0.88, 0.66), (0.91, 0.77), (0.84, 0.83), (0.78, 0.77)], "#1c2d42")
        poly([(0.70, 0.57), (0.74, 0.59), (0.73, 0.64), (0.69, 0.62)], "#1c2d42")

        # Konum iğneleri
        for loc in LOCATIONS:
            pt = self._pin_pos(loc)
            selected = loc["id"] == self.selected_id
            hover = loc["id"] == self.hover_id
            radius = 7.0 if selected else (6.0 if hover else 4.2)
            if selected:
                p.setPen(QPen(QColor("#38bdf8"), 2))
                p.setBrush(Qt.NoBrush)
                p.drawEllipse(pt, 12, 12)
            p.setPen(QPen(QColor("#000000"), 1))
            p.setBrush(QColor("#f5f5f5" if selected else ("#38bdf8" if hover else "#9ca3af")))
            p.drawEllipse(pt, radius, radius)
            if selected:
                p.setPen(QColor("#ffffff"))
                p.setFont(QFont("Inter", 8, QFont.Bold))
                label = f"{loc['city']}"
                fm = p.fontMetrics()
                tw = fm.horizontalAdvance(label)
                tx = min(max(pt.x() - tw / 2, r.left() + 6), r.right() - tw - 6)
                ty = pt.y() - 16 if pt.y() > r.top() + 28 else pt.y() + 24
                p.setPen(Qt.NoPen)
                p.setBrush(QColor(0, 0, 0, 190))
                p.drawRoundedRect(QRectF(tx - 5, ty - fm.ascent() - 2, tw + 10, fm.height() + 4), 5, 5)
                p.setPen(QColor("#ffffff"))
                p.drawText(QPointF(tx, ty), label)
        p.end()


class SelectableCard(QFrame):
    clicked = pyqtSignal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self.setCursor(Qt.PointingHandCursor)

    def mousePressEvent(self, event):
        if event.button() == Qt.LeftButton:
            self.clicked.emit()
        super().mousePressEvent(event)


class ToggleLabel(QLabel):
    """Word-wrappable checkbox label that toggles its associated QCheckBox."""

    def __init__(self, text="", parent=None):
        super().__init__(text, parent)
        self.setCursor(Qt.PointingHandCursor)
        self._toggle_target = None

    def setToggleTarget(self, checkbox):
        self._toggle_target = checkbox

    def mouseReleaseEvent(self, event):
        if (self._toggle_target is not None and self._toggle_target.isEnabled()
                and event.button() == Qt.LeftButton):
            self._toggle_target.toggle()
        super().mouseReleaseEvent(event)


class InstallWorker(QThread):
    progress = pyqtSignal(int, str)
    log_line = pyqtSignal(str)
    finished = pyqtSignal(bool, str)

    def __init__(self, config: dict):
        super().__init__()
        self.config = config

    def run(self):
        live_squashfs = self.config.get("live_squashfs", "")
        backend = find_backend_script()
        simulation_only = bool(self.config.get("simulation_only", False))

        # Sahte başarı gösterme: gerçek mod seçildiyse ve canlı görüntü varsa
        # motor yoksa bile simülasyona düşme, açık hata ver.
        if simulation_only:
            self._run_simulation()
        elif not live_squashfs:
            self.finished.emit(
                False,
                "Canlı ISO sistem görüntüsü (filesystem.squashfs) bulunamadı. "
                "Gerçek kurulum başlatılamadı; diske hiçbir şey yazılmadı.",
            )
        elif not backend:
            self.finished.emit(
                False,
                "Kurulum motoru (meles_kurulum_backend.sh) bulunamadı. "
                "Gerçek kurulum başlatılamadı; diske hiçbir şey yazılmadı.",
            )
        else:
            self._run_real_install(backend)

    def _run_real_install(self, backend: str):
        dconf_tmp = ""
        try:
            fd, dconf_tmp = tempfile.mkstemp(prefix="meles_dconf_", suffix=".conf")
            os.close(fd)
            dump = subprocess.run(["dconf", "dump", "/"], capture_output=True, text=True, timeout=5)
            if dump.returncode == 0:
                Path(dconf_tmp).write_text(dump.stdout, encoding="utf-8")
        except Exception:
            dconf_tmp = ""

        pass_b64 = base64.b64encode(self.config["password"].encode("utf-8")).decode("ascii")
        pkgs_csv = ",".join(self.config["packages"])

        cmd = [
            backend,
            "--install",
            self.config["disk"],
            self.config["username"],
            pass_b64,
            self.config["hostname"],
            "1" if self.config["autologin"] else "0",
            self.config["sistem_turu"],
            pkgs_csv,
            "1" if self.config["install_drivers"] else "0",
            self.config["timezone"],
            self.config["keymap"],
            dconf_tmp,
            self.config.get("masaustu", "gnome"),
            self.config.get("dil", "tr"),
            ",".join(self.config.get("meles_kaldir", [])),
        ]
        if os.geteuid() != 0:
            if shutil.which("sudo") and subprocess.run(
                ["sudo", "-n", "-l", backend], capture_output=True
            ).returncode == 0:
                cmd = ["sudo", "-n", *cmd]
            elif shutil.which("pkexec"):
                cmd = ["pkexec", *cmd]
            elif shutil.which("sudo"):
                cmd = ["sudo", *cmd]
            else:
                if dconf_tmp and os.path.exists(dconf_tmp):
                    try:
                        os.remove(dconf_tmp)
                    except OSError:
                        pass
                msg = (
                    "Yönetici (root) yetkisi yükseltme aracı (sudo veya pkexec) bulunamadı. "
                    "Kurulumu yönetici olarak başlatın."
                )
                self.log_line.emit(f"ERROR: {msg}")
                self.finished.emit(False, msg)
                return

        self.log_line.emit(f"[MOTOR] Meles OS kurulumu başlatılıyor: {self.config['disk']}")
        self.log_line.emit(f"[MOTOR] Canlı sistem görüntüsü: {self.config.get('live_squashfs') or 'bulunamadı'}")
        self.log_line.emit(f"[MOTOR] Kurulum motoru: {backend}")
        env = os.environ.copy()
        if self.config.get("live_squashfs"):
            env["MELES_SQUASHFS"] = self.config["live_squashfs"]
        try:
            proc = subprocess.Popen(
                cmd,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                bufsize=1,
                env=env,
            )
            warnings = []
            errors = []
            install_ok = False
            for raw in proc.stdout:
                line = raw.rstrip("\n")
                if line.startswith("PROGRESS:"):
                    parts = line.split(":", 2)
                    if len(parts) == 3:
                        try:
                            pct = int(parts[1])
                            self.progress.emit(pct, parts[2])
                        except ValueError:
                            pass
                elif line:
                    if line.startswith("UYARI:"):
                        warnings.append(line)
                    elif line.startswith("ERROR:") or line.startswith("HATA:"):
                        errors.append(line)
                    elif line.strip() == "INSTALL_OK":
                        install_ok = True
                    self.log_line.emit(line)
            rc = proc.wait()
            if rc == 0 and install_ok:
                self.progress.emit(100, "Kurulum başarıyla tamamlandı!")
                if warnings:
                    warn_text = "\n".join(warnings)
                    self.finished.emit(
                        True,
                        "Meles OS hedef diske kuruldu, ancak şu uyarılar oluştu:\n\n" + warn_text,
                    )
                else:
                    self.finished.emit(True, "Meles OS hedef diske başarıyla kuruldu.")
            else:
                if rc == 0 and not install_ok:
                    detail = (
                        "Kurulum motoru başarı onayı (INSTALL_OK) vermeden kapandı. "
                        "Kurulum tamamlanmamış olabilir."
                    )
                else:
                    detail = f"Kurulum hata koduyla sonlandı (kod: {rc})."
                if errors:
                    detail += "\n\nSon hatalar:\n" + "\n".join(errors[-6:])
                detail += (
                    "\n\nTam günlük: /var/log/meles-kurulum.log "
                    "(kurulum başarılıysa hedef sistemde de aynı yoldadır)."
                )
                self.finished.emit(False, detail)
        except Exception as exc:
            self.finished.emit(False, f"Kurulum başlatılamadı: {exc}")
        finally:
            if dconf_tmp and os.path.exists(dconf_tmp):
                try:
                    os.remove(dconf_tmp)
                except OSError:
                    pass

    def _run_simulation(self):
        phases = [
            (8, f"Kurulum ortamı doğrulandı (Önizleme Modu) — hedef: {self.config['disk'] or 'Test Hedefi'}"),
            (20, f"Bölümleme planlanıyor: GPT + EFI (512 MB) + EXT4 (Masaüstü: {self.config.get('masaustu', 'gnome')}, Sistem Türü: {self.config['sistem_turu']})"),
            (38, "Temel Meles OS sistem görüntüsü hazırlığı doğrulanıyor..."),
            (54, f"Kullanıcı hesabı yapılandırılıyor: {self.config['username']}@{self.config['hostname']}"),
            (68, f"Dil, bölge & klavye ayarlanıyor: {self.config.get('dil', 'tr')} — {self.config['timezone']} ({self.config['keymap']})"),
            (80, f"Seçilen paket listesi hazırlanıyor ({len(self.config['packages'])} paket)"),
            (92, "Meles İnce Ayar masaüstü tercihleri profil şablonuna aktarılıyor..."),
            (100, "Meles OS Kurulum önizleme simülasyonu başarıyla tamamlandı!"),
        ]
        self.log_line.emit("[TEST MODU] Canlı ISO SquashFS görüntüsü algılanmadı veya test modu seçildi.")
        self.log_line.emit("[TEST MODU] Bu işlem hiçbir diski biçimlendirmez, dosya yazmaz ve GRUB kurmaz.")
        for pct, msg in phases:
            self.progress.emit(pct, msg)
            self.log_line.emit(f"[{pct:3d}%] {msg}")
            self.msleep(450)
        self.finished.emit(
            True,
            "TEST MODU tamamlandı. Hiçbir disk bölümü oluşturulmadı, hiçbir dosya yazılmadı ve GRUB kurulmadı. "
            "Gerçek kurulum için Meles OS Canlı ISO'sunu başlatıp 'Meles OS Kurulum' seçeneğini kullanın.",
        )


class MelesInstaller(QMainWindow):
    def __init__(self, boot_mode: bool = BOOT_MODE):
        super().__init__()
        apply_dark_palette()
        self.boot_mode = boot_mode
        self.setWindowTitle(f"{APP_NAME} — {VERSION}")
        self.setMinimumSize(700, 480)
        if self.boot_mode:
            self.setWindowFlags(Qt.Window | Qt.FramelessWindowHint)
        else:
            self.resize(1040, 680)

        self.logo_path = find_logo_path()
        if self.logo_path:
            self.setWindowIcon(QIcon(self.logo_path))

        self.env = check_system_environment()
        self.desktop_env = detect_desktop_environment()
        self.live_medium_disks = set()
        self.disks = self._usable_disks()
        self.current_step = 0
        self.max_visited_step = 0
        self.install_running = False
        self.install_done = False
        self.simulation_mode = False
        self.media_status = None
        self._media_ejected_devices = set()

        self.selected_desktop = "gnome"
        self.selected_language = "tr"
        self.selected_location = "istanbul"
        self.selected_system_type = "Masaüstü"
        self.selected_disk = self.disks[0]["path"] if self.disks else "/dev/sda"
        self.desktop_cards = {}
        self.language_cards = {}
        self.profile_cards = {}
        self.disk_cards = {}
        self.sw_checks = {}
        self.meles_checks = {}
        self.sidebar_buttons = []
        self.tweak_labels = {}
        self._xrandr_output = None

        self._init_ui()
        if self.boot_mode:
            self._apply_boot_stylesheet()
        else:
            self._apply_stylesheet()
        self._select_desktop("gnome")
        self._select_system_type("Masaüstü")
        self.show_step(0)

    def _init_ui(self):
        central = QWidget()
        central.setObjectName("rootWidget")
        self.setCentralWidget(central)

        outer_layout = QVBoxLayout(central)
        outer_layout.setContentsMargins(0, 0, 0, 0)
        outer_layout.setSpacing(0)

        if self.boot_mode:
            outer_layout.addWidget(self._build_boot_topbar())

        root_layout = QHBoxLayout()
        root_layout.setContentsMargins(0, 0, 0, 0)
        root_layout.setSpacing(0)
        outer_layout.addLayout(root_layout, 1)

        # --- SOL KENAR ÇUBUĞU ---
        sidebar = QFrame()
        sidebar.setObjectName("sidebar")
        sidebar.setFixedWidth(284 if self.boot_mode else 258)
        sb_layout = QVBoxLayout(sidebar)
        sb_layout.setContentsMargins(18, 16, 18, 14)
        sb_layout.setSpacing(4)

        brand_row = QHBoxLayout()
        brand_row.setSpacing(12)
        sb_logo = QLabel()
        if self.logo_path:
            sb_logo.setPixmap(
                QPixmap(self.logo_path).scaled(40, 40, Qt.KeepAspectRatio, Qt.SmoothTransformation)
            )
        else:
            sb_logo.setText("M")
            sb_logo.setObjectName("fallbackLogo")
        brand_row.addWidget(sb_logo)

        brand_txt = QVBoxLayout()
        brand_txt.setSpacing(1)
        b_title = QLabel("MELES OS")
        b_title.setObjectName("sbBrand")
        b_sub = QLabel("Başlangıç Kurulumu" if self.boot_mode else "Sistem Kurulumu")
        b_sub.setObjectName("sbSub")
        brand_txt.addWidget(b_title)
        brand_txt.addWidget(b_sub)
        brand_row.addLayout(brand_txt)
        brand_row.addStretch(1)
        sb_layout.addLayout(brand_row)
        sb_layout.addSpacing(14)

        for idx, (_, label) in enumerate(STEPS):
            btn = QPushButton(f"  {idx + 1}.  {label}")
            btn.setObjectName("stepNavBtn")
            btn.setCursor(Qt.PointingHandCursor)
            btn.setMinimumHeight(38 if self.boot_mode else 34)
            btn.clicked.connect(lambda _=False, i=idx: self.on_sidebar_click(i))
            self.sidebar_buttons.append(btn)
            sb_layout.addWidget(btn)

        sb_layout.addStretch(1)

        env_box = QFrame()
        env_box.setObjectName("envPillBox")
        el = QVBoxLayout(env_box)
        el.setContentsMargins(12, 10, 12, 10)
        el.setSpacing(4)
        if self.boot_mode:
            mode_str = "Doğrudan Boot Kurulumu"
            mode_color = "#d4d4d4"
        elif self.env["live_squashfs"]:
            mode_str = "Canlı ISO Kurulum Modu"
            mode_color = "#d4d4d4"
        else:
            mode_str = "Test Modu — Diske Yazmaz"
            mode_color = "#d97706"
        m_lbl = QLabel(f"●  {mode_str}")
        m_lbl.setStyleSheet(f"color: {mode_color}; font-size: 12px; font-weight: 700;")
        fw_lbl = QLabel(
            f"{'UEFI' if self.env['uefi'] else 'Legacy BIOS'}  •  {self.env['ram_gb']:.1f} GB RAM  •  {self.env['cpu_count']} Çekirdek"
        )
        fw_lbl.setObjectName("envSub")
        cal_lbl = QLabel(f"Masaüstü: {self.desktop_env}")
        cal_lbl.setObjectName("envSub")
        el.addWidget(m_lbl)
        el.addWidget(fw_lbl)
        el.addWidget(cal_lbl)
        sb_layout.addWidget(env_box)
        root_layout.addWidget(sidebar)

        # --- SAĞ ANA PANEL ---
        right_panel = QWidget()
        right_layout = QVBoxLayout(right_panel)
        right_layout.setContentsMargins(0, 0, 0, 0)
        right_layout.setSpacing(0)

        # Üst Başlık Çubuğu
        header = QFrame()
        header.setObjectName("topHeader")
        header.setFixedHeight(86)
        hl = QHBoxLayout(header)
        hl.setContentsMargins(34, 14, 34, 14)

        title_col = QVBoxLayout()
        title_col.setSpacing(4)
        self.header_badge = QLabel(f"ADIM 1 / {len(STEPS)}")
        self.header_badge.setObjectName("stepBadge")
        self.header_title = QLabel()
        self.header_title.setObjectName("stepTitle")
        self.header_subtitle = QLabel()
        self.header_subtitle.setObjectName("stepSubtitle")
        title_col.addWidget(self.header_badge)
        title_col.addWidget(self.header_title)
        title_col.addWidget(self.header_subtitle)
        hl.addLayout(title_col, 1)

        tour_btn = QPushButton("🧭  Sistem Turu")
        tour_btn.setObjectName("btnGhost")
        tour_btn.setCursor(Qt.PointingHandCursor)
        tour_btn.clicked.connect(self.ac_sistem_turu)
        hl.addWidget(tour_btn)
        right_layout.addWidget(header)

        # İçerik Yığını
        self.stack = QStackedWidget()
        right_layout.addWidget(self.stack, 1)

        self.step_meta = {}
        builders = {
            "welcome": self.build_welcome,
            "dil_konum": self.build_dil_konum,
            "masaustu": self.build_masaustu,
            "sistem_turu": self.build_sistem_turu,
            "disk": self.build_disk,
            "kullanici": self.build_kullanici,
            "yazilim": self.build_yazilim,
            "ozellestirme": self.build_ozellestirme,
            "ozet": self.build_ozet,
            "kurulum": self.build_kurulum,
            "bitis": self.build_bitis,
        }
        for key, _ in STEPS:
            scroll = QScrollArea()
            scroll.setWidgetResizable(True)
            scroll.setFrameShape(QFrame.NoFrame)
            container = QWidget()
            container_layout = QVBoxLayout(container)
            container_layout.setContentsMargins(34, 24, 34, 24)
            container_layout.setSpacing(16)
            builders[key](container_layout)
            scroll.setWidget(container)
            self.stack.addWidget(scroll)

        # Alt Gezinme Çubuğu
        footer = QFrame()
        footer.setObjectName("btnBar")
        footer.setFixedHeight(72)
        fl = QHBoxLayout(footer)
        fl.setContentsMargins(34, 14, 34, 14)

        self.btn_cancel = QPushButton("İptal")
        self.btn_cancel.setObjectName("btnGhost")
        self.btn_cancel.setCursor(Qt.PointingHandCursor)
        self.btn_cancel.clicked.connect(self.cancel_install)

        self.btn_back = QPushButton("← Geri")
        self.btn_back.setObjectName("btnGhost")
        self.btn_back.setCursor(Qt.PointingHandCursor)
        self.btn_back.clicked.connect(self.prev_step)

        self.btn_next = QPushButton("İleri →")
        self.btn_next.setObjectName("btnPrimary")
        self.btn_next.setCursor(Qt.PointingHandCursor)
        self.btn_next.clicked.connect(self.next_step)

        fl.addWidget(self.btn_cancel)
        fl.addStretch(1)
        fl.addWidget(self.btn_back)
        fl.addSpacing(10)
        fl.addWidget(self.btn_next)
        right_layout.addWidget(footer)

        root_layout.addWidget(right_panel, 1)

    def _build_boot_topbar(self):
        bar = QFrame()
        bar.setObjectName("bootTopBar")
        bar.setFixedHeight(54)
        bl = QHBoxLayout(bar)
        bl.setContentsMargins(12, 6, 12, 6)
        bl.setSpacing(6)

        badge = QLabel("⚡ MELES OS")
        badge.setObjectName("bootBrandLabel")
        bl.addWidget(badge)

        net_lbl = QLabel("● Çevrimiçi" if self.env["online"] else "○ Çevrimdışı")
        net_lbl.setStyleSheet(
            f"color: {'#e5e5e5' if self.env['online'] else '#8a8a8a'}; font-size: 12px; font-weight: 700;"
        )
        bl.addWidget(net_lbl)
        bl.addStretch(1)

        kb_lbl = QLabel("Klavye:")
        kb_lbl.setObjectName("mutedText")
        self.boot_kb_cb = QComboBox()
        self.boot_kb_cb.setObjectName("bootMiniCombo")
        self.boot_kb_cb.addItems(["tr", "us", "de"])
        self.boot_kb_cb.currentTextChanged.connect(self._on_boot_keymap_changed)
        bl.addWidget(kb_lbl)
        bl.addWidget(self.boot_kb_cb)

        xrandr_out, modes = detect_xrandr_modes()
        self._xrandr_output = xrandr_out
        if xrandr_out and modes:
            res_lbl = QLabel("Ekran:")
            res_lbl.setObjectName("mutedText")
            self.boot_res_cb = QComboBox()
            self.boot_res_cb.setObjectName("bootMiniCombo")
            self.boot_res_cb.addItems(modes)
            self.boot_res_cb.currentTextChanged.connect(self._on_boot_resolution_changed)
            bl.addWidget(res_lbl)
            bl.addWidget(self.boot_res_cb)

        for label, tool in (
            ("🌐 Ağ", "wifi"),
            ("🔧 Sürücü", "driver"),
            ("💾 Disk", "gparted"),
            (">_ Terminal", "terminal"),
        ):
            tbtn = QPushButton(label)
            tbtn.setObjectName("bootToolBtn")
            tbtn.setCursor(Qt.PointingHandCursor)
            tbtn.clicked.connect(lambda _=False, t=tool: self._launch_boot_tool(t))
            bl.addWidget(tbtn)

        desk_btn = QPushButton("🖥 Masaüstü")
        desk_btn.setObjectName("bootToolBtn")
        desk_btn.setCursor(Qt.PointingHandCursor)
        desk_btn.clicked.connect(lambda: self._request_boot_exit("desktop"))
        bl.addWidget(desk_btn)

        reb_btn = QPushButton("↻ Yeniden Başlat")
        reb_btn.setObjectName("bootToolBtn")
        reb_btn.setCursor(Qt.PointingHandCursor)
        reb_btn.clicked.connect(lambda: self._request_boot_exit("reboot"))
        bl.addWidget(reb_btn)

        off_btn = QPushButton("⏻ Kapat")
        off_btn.setObjectName("bootDangerBtn")
        off_btn.setCursor(Qt.PointingHandCursor)
        off_btn.clicked.connect(lambda: self._request_boot_exit("shutdown"))
        bl.addWidget(off_btn)

        self.boot_clock_lbl = QLabel(QDateTime.currentDateTime().toString("HH:mm"))
        self.boot_clock_lbl.setObjectName("bootClock")
        bl.addWidget(self.boot_clock_lbl)

        self._clock_timer = QTimer(self)
        self._clock_timer.timeout.connect(
            lambda: self.boot_clock_lbl.setText(QDateTime.currentDateTime().toString("HH:mm"))
        )
        self._clock_timer.start(15000)
        return bar

    def _on_boot_keymap_changed(self, layout_code: str):
        if shutil.which("setxkbmap"):
            try:
                subprocess.Popen(["setxkbmap", layout_code])
            except OSError:
                pass
        if hasattr(self, "keymap_cb"):
            idx = self.keymap_cb.findText(layout_code)
            if idx >= 0:
                self.keymap_cb.setCurrentIndex(idx)

    def _on_boot_resolution_changed(self, mode_str: str):
        if self._xrandr_output and shutil.which("xrandr"):
            try:
                subprocess.run(
                    ["xrandr", "--output", self._xrandr_output, "--mode", mode_str],
                    timeout=3,
                )
                screen = QApplication.primaryScreen()
                if screen is not None:
                    self.setGeometry(screen.geometry())
            except Exception:
                pass

    def _launch_boot_tool(self, tool: str):
        commands = {
            "wifi": [
                ["nm-connection-editor"],
                ["xfce4-terminal", "-e", "nmtui"],
                ["konsole", "-e", "nmtui"],
                ["gnome-terminal", "--", "nmtui"],
            ],
            "driver": [
                ["/usr/local/bin/meles-surucu-merkezi"],
                ["/usr/local/bin/meles_surucu_merkezi.py"],
                ["python3", "/usr/local/bin/meles_surucu_merkezi.py"],
            ],
            "gparted": [
                ["gparted"],
                ["pkexec", "gparted"],
                ["xfce4-terminal", "-e", "cfdisk"],
                ["konsole", "-e", "cfdisk"],
                ["gnome-terminal", "--", "cfdisk"],
            ],
            "terminal": [["xfce4-terminal"], ["konsole"], ["gnome-terminal"], ["xterm"]],
        }
        for cmd in commands.get(tool, []):
            if shutil.which(cmd[0]) or os.path.exists(cmd[0]):
                try:
                    subprocess.Popen(cmd, start_new_session=True)
                    return
                except OSError:
                    continue
        QMessageBox.information(self, "Bilgi", f"'{tool}' aracı bu ortamda bulunamadı.")

    def _format_media_guidance(self, status: dict):
        """Fill a clear Turkish media-removal guidance and risk flag."""
        media = status.get("media", [])
        vm = status.get("vm", "")
        ejected = status.get("ejected", [])
        failed = status.get("failed", [])
        usb_present = status.get("usb_present", False)
        optical_present = status.get("optical_present", False)
        other_media = [m for m in media if m.get("kind") == "disk"]
        lines = []

        if ejected:
            devs = ", ".join(x.get("device", "") for x in ejected if x.get("device"))
            lines.append(f"✔ Optik kurulum medyası çıkarıldı ({devs}).")
        if failed:
            devs = ", ".join(x.get("device", "") for x in failed if x.get("device"))
            lines.append(f"⚠ Optik kurulum medyası otomatik çıkarılamadı ({devs}).")
        if usb_present:
            lines.append(
                "⚠ Canlı USB bellek hâlâ takılı. Yeniden başlatmadan önce USB belleği "
                "fiziksel olarak çıkarın."
            )
        if other_media:
            devs = ", ".join(m.get("device", "") for m in other_media if m.get("device"))
            lines.append(
                f"⚠ Canlı kurulum medyası ({devs}) otomatik çıkarılamıyor. Yeniden başlatmadan "
                "önce medyayı çıkarın veya önyükleme sırasını kurulu diske verin."
            )

        if vm:
            if failed:
                if vm == "VirtualBox":
                    lines.append(
                        "VirtualBox: VM penceresinde Aygıtlar → Optik Sürücüler → "
                        "'Sanal sürücüden diski çıkar' seçin. Alternatif olarak VM'i kapatın, "
                        "Ayarlar → Depolama'dan ISO'yu kaldırın ve Sistem → Anakart → "
                        "Önyükleme Sırası'nda Sabit Disk'i ilk sıraya alın."
                    )
                else:
                    lines.append(
                        f"{vm}: sanal makine ayarlarından kurulum ISO'sunu CD/DVD "
                        "sürücüsünden çıkarın ve önyükleme sırasını sabit diske verin."
                    )
            elif optical_present and ejected:
                if vm == "VirtualBox":
                    lines.append(
                        "VirtualBox: optik medya çıkarıldı. VM penceresinde Aygıtlar → "
                        "Optik Sürücüler bölümünde sürücünün boş (Empty) göründüğünü doğrulayın; "
                        "boş görünmüyorsa VM'i kapatıp Ayarlar → Depolama'dan ISO'yu kaldırın. "
                        "Doğruysa yeniden başlatmada kurulu diskteki GRUB menüsü açılır."
                    )
                else:
                    lines.append(
                        f"{vm}: optik medya çıkarıldı; yeniden başlatmada sanal makine kurulu "
                        "diski (GRUB menüsü) açmalıdır. Açılmazsa VM'i kapatıp sanal CD/DVD "
                        "sürücüsündeki ISO'yu ayarlardan kaldırın."
                    )
            elif not optical_present and not usb_present:
                lines.append(
                    f"{vm}: kurulum ISO'sunu sanal CD/DVD sürücüsünden çıkarın; aksi halde "
                    "yeniden başlatma yine canlı ISO'dan açılabilir."
                )
        elif not media:
            lines.append(
                "Kurulum medyası (USB/DVD) takılıysa yeniden başlatmadan önce çıkarın; "
                "aksi halde GRUB menüsü yerine canlı ortam açılabilir."
            )

        risk = bool(usb_present or failed or other_media or (not media and not optical_present))
        status["guidance"] = "\n".join(lines)
        status["risk"] = risk
        return status

    def _prepare_media_for_reboot(self, auto_eject: bool = True) -> dict:
        """Try to eject the live optical medium and describe remaining steps."""
        media = []
        vm = ""
        if medya_araci is not None:
            try:
                media = medya_araci.detect_live_media()
                vm = medya_araci.detect_virtual_machine()
            except Exception:
                media, vm = [], ""
        ejected = []
        failed = []
        for item in media:
            if item.get("kind") != "optical":
                continue
            dev = item.get("device", "")
            if not dev:
                continue
            if dev in self._media_ejected_devices:
                ejected.append({"device": dev, "ok": True, "detail": "önceden çıkarıldı"})
                continue
            if not auto_eject or medya_araci is None:
                failed.append({"device": dev, "ok": False, "detail": "otomatik çıkarma yok"})
                continue
            try:
                res = medya_araci.eject_optical_device(dev)
            except Exception as exc:
                res = {"ok": False, "detail": str(exc)}
            if res.get("ok"):
                self._media_ejected_devices.add(dev)
                ejected.append({"device": dev, "ok": True, "detail": res.get("detail", "")})
            else:
                failed.append({"device": dev, "ok": False, "detail": res.get("detail", "")})

        status = {
            "media": media,
            "vm": vm,
            "ejected": ejected,
            "failed": failed,
            "usb_present": any(m.get("kind") == "usb" for m in media),
            "optical_present": any(m.get("kind") == "optical" for m in media),
        }
        self._format_media_guidance(status)
        self.media_status = status
        return status

    def _confirm_restart_or_shutdown(self, action: str, title: str, prompt: str) -> bool:
        media_status = None
        if self.install_done and not getattr(self, "simulation_mode", False):
            media_status = self._prepare_media_for_reboot(auto_eject=True)
            if media_status.get("guidance"):
                prompt = prompt.rstrip() + "\n\n" + media_status["guidance"]
            if action == "shutdown" and media_status.get("vm"):
                prompt += (
                    "\n\nSistem kapandıktan sonra sanal makinede ISO'yu CD/DVD "
                    "sürücüsünden çıkarıp makineyi yeniden başlatabilirsiniz."
                )
        default_btn = QMessageBox.No
        if media_status is not None and not media_status.get("risk", True):
            default_btn = QMessageBox.Yes
        return (
            QMessageBox.question(
                self,
                title,
                prompt,
                QMessageBox.Yes | QMessageBox.No,
                default_btn,
            )
            == QMessageBox.Yes
        )

    def _request_boot_exit(self, action: str):
        if self.install_running:
            QMessageBox.warning(
                self,
                "Kurulum Devam Ediyor",
                "Disk yazma işlemi sürerken oturumdan çıkılamaz. Lütfen kurulumun tamamlanmasını bekleyin.",
            )
            return
        prompts = {
            "desktop": "Kurulumdan çıkıp canlı masaüstüne geçmek istiyor musunuz?",
            "reboot": "Kurulumdan çıkıp bilgisayarı yeniden başlatmak istiyor musunuz?",
            "shutdown": "Kurulumdan çıkıp bilgisayarı kapatmak istiyor musunuz?",
        }
        prompt = prompts.get(action, "Devam etmek istiyor musunuz?")
        if action in ("reboot", "shutdown"):
            allowed = self._confirm_restart_or_shutdown(action, "Meles OS Kurulum", prompt)
        else:
            allowed = (
                QMessageBox.question(
                    self,
                    "Meles OS Kurulum",
                    prompt,
                    QMessageBox.Yes | QMessageBox.No,
                    QMessageBox.No,
                )
                == QMessageBox.Yes
            )
        if not allowed:
            return
        self._perform_boot_exit(action)

    def _perform_boot_exit(self, action: str, media_status=None):
        if self.boot_mode:
            if (
                action in ("reboot", "shutdown")
                and self.install_done
                and not getattr(self, "simulation_mode", False)
            ):
                # Best effort: the kiosk session script also retries ejection
                # before a reboot, but doing it here makes sure the ISO/DVD is
                # already detached before the UI exits.
                try:
                    self._prepare_media_for_reboot(auto_eject=True)
                except Exception:
                    pass
            try:
                ACTION_FILE.write_text(f"{action}\n", encoding="ascii")
                self.close()
                return
            except OSError:
                pass
        if action == "reboot":
            for cmd in (["systemctl", "reboot"], ["reboot"]):
                if shutil.which(cmd[0]):
                    try:
                        subprocess.Popen(cmd)
                        return
                    except OSError:
                        pass
        elif action == "shutdown":
            for cmd in (["systemctl", "poweroff"], ["poweroff"]):
                if shutil.which(cmd[0]):
                    try:
                        subprocess.Popen(cmd)
                        return
                    except OSError:
                        pass
        self.close()

    # --------------------------------------------------------------------------
    # ADIM SAYFALARI
    # --------------------------------------------------------------------------
    def build_welcome(self, layout):
        self.step_meta["welcome"] = (
            "Meles OS Başlangıç Kurulumu" if self.boot_mode else "Meles OS'e Hoş Geldiniz",
            (
                "Doğrudan önyükleme kurulumu — kurabilir veya canlı masaüstünü deneyebilirsiniz"
                if self.boot_mode
                else "Masaüstü ortamından çalışan yeni nesil Meles OS kurulum sihirbazı"
            ),
        )

        hero = QFrame()
        hero.setObjectName("heroCard")
        hl = QHBoxLayout(hero)
        hl.setContentsMargins(26, 24, 26, 24)
        hl.setSpacing(24)

        logo_lbl = QLabel()
        if self.logo_path:
            logo_lbl.setPixmap(
                QPixmap(self.logo_path).scaled(116, 116, Qt.KeepAspectRatio, Qt.SmoothTransformation)
            )
        logo_lbl.setAlignment(Qt.AlignCenter)
        hl.addWidget(logo_lbl)

        htxt = QVBoxLayout()
        htxt.setSpacing(8)
        ht = QLabel(f"Meles OS {VERSION}")
        ht.setObjectName("heroTitle")
        hd = QLabel(
            "Meles OS'i bilgisayarınıza kalıcı olarak kurmak için adımları takip edin. "
            "Önce GNOME, XFCE, KDE Plasma, Meles Aqua veya Flutbox masaüstünü seçin; ardından sistem "
            "türünü, diskinizi, yazılımlarınızı ve masaüstü tercihlerinizi belirleyin."
        )
        hd.setObjectName("mutedText")
        hd.setWordWrap(True)
        htxt.addWidget(ht)
        htxt.addWidget(hd)
        if self.boot_mode:
            boot_btns = QHBoxLayout()
            try_btn = QPushButton("🖥  Kurmadan Canlı Masaüstünü Dene")
            try_btn.setObjectName("btnGhost")
            try_btn.setCursor(Qt.PointingHandCursor)
            try_btn.clicked.connect(lambda: self._request_boot_exit("desktop"))
            boot_btns.addWidget(try_btn)
            boot_btns.addStretch(1)
            htxt.addLayout(boot_btns)
        hl.addLayout(htxt, 1)
        layout.addWidget(hero)

        # Otomatik Sistem Kontrolleri
        checks_card = QFrame()
        checks_card.setObjectName("cardBox")
        cl = QVBoxLayout(checks_card)
        cl.setContentsMargins(20, 18, 20, 18)
        cl.setSpacing(12)

        ct = QLabel("Sistem Ön Kontrolleri")
        ct.setObjectName("sectionTitle")
        cl.addWidget(ct)

        grid = QGridLayout()
        grid.setSpacing(10)
        checks = [
            ("Bellek (RAM)", f"{self.env['ram_gb']:.1f} GB algılandı", self.env["ram_gb"] >= 1.5),
            ("Önyükleme Modu", "UEFI" if self.env["uefi"] else "Legacy BIOS", True),
            ("Güç Kaynağı", "Prize takılı" if self.env["on_ac"] else "Pil modunda", self.env["on_ac"]),
            ("Ağ Bağlantısı", "Çevrimiçi" if self.env["online"] else "Çevrimdışı (çevrimdışı kurulum aktif)", self.env["online"]),
            ("Disk Algılama", f"{len(self.disks)} disk bulundu" if self.disks else "Disk listesi boş (Test Modu)", len(self.disks) > 0),
            ("Kurulum Türü", "Canlı ISO SquashFS hazır" if self.env["live_squashfs"] else "Masaüstü Önizleme / Test Modu", True),
        ]
        for idx, (lbl, val, ok) in enumerate(checks):
            pill = QFrame()
            pill.setObjectName("miniCard")
            pl = QHBoxLayout(pill)
            pl.setContentsMargins(12, 8, 12, 8)
            dot = QLabel("✓" if ok else "!")
            dot.setStyleSheet(f"color: {'#d4d4d4' if ok else '#8a8a8a'}; font-weight: 800;")
            k = QLabel(lbl)
            k.setObjectName("boldText")
            v = QLabel(val)
            v.setObjectName("mutedText")
            pl.addWidget(dot)
            pl.addWidget(k)
            pl.addStretch(1)
            pl.addWidget(v)
            grid.addWidget(pill, idx // 2, idx % 2)
        cl.addLayout(grid)
        layout.addWidget(checks_card)

        self.terms_cb = QCheckBox(
            "Kurulum adımlarında seçilen disk üzerinde değişiklik yapılabileceğini anladım ve devam etmek istiyorum."
        )
        self.terms_cb.setChecked(True)
        layout.addWidget(self.terms_cb)
        layout.addStretch(1)

    def build_dil_konum(self, layout):
        self.step_meta["dil_konum"] = (
            "Dil ve Görsel Konum Seçimi",
            "Kurulacak sistemin dilini seçin, ardından haritadan bulunduğunuz bölgeyi işaretleyin",
        )

        lang_title = QLabel("Sistem Dili")
        lang_title.setObjectName("sectionTitle")
        layout.addWidget(lang_title)
        lang_sub = QLabel("Seçilen dil kurulan sisteme uygulanır; saat dilimi ve klavye düzeni konum seçiminden gelir.")
        lang_sub.setObjectName("mutedText")
        lang_sub.setWordWrap(True)
        layout.addWidget(lang_sub)

        lang_grid = QGridLayout()
        lang_grid.setSpacing(10)
        for idx, lang in enumerate(LANGUAGE_CHOICES):
            card = SelectableCard()
            card.setObjectName("selectCard")
            cl = QVBoxLayout(card)
            cl.setContentsMargins(14, 10, 14, 10)
            cl.setSpacing(4)
            top = QHBoxLayout()
            code_lbl = QLabel(lang["badge"])
            code_lbl.setStyleSheet(
                "background-color: #161616; color: #f5f5f5; border: 1px solid #3a3a3a; "
                "border-radius: 6px; padding: 2px 8px; font-size: 11px; font-weight: 800;"
            )
            name_lbl = QLabel(lang["label"])
            name_lbl.setObjectName("cardTitle")
            top.addWidget(code_lbl)
            top.addWidget(name_lbl)
            top.addStretch(1)
            cl.addLayout(top)
            greet = QLabel(f"{lang['greeting']}  •  {lang['locale']}")
            greet.setObjectName("mutedText")
            cl.addWidget(greet)
            card.clicked.connect(lambda lid=lang["id"]: self._select_language(lid))
            self.language_cards[lang["id"]] = card
            lang_grid.addWidget(card, idx // 3, idx % 3)
        layout.addLayout(lang_grid)

        loc_title = QLabel("Görsel Konum Seçimi")
        loc_title.setObjectName("sectionTitle")
        layout.addWidget(loc_title)

        loc_wrap = QFrame()
        loc_wrap.setObjectName("cardBox")
        ll = QHBoxLayout(loc_wrap)
        ll.setContentsMargins(16, 14, 16, 14)
        ll.setSpacing(16)

        self.location_map = LocationMapWidget()
        self.location_map.locationChosen.connect(self._select_location)
        ll.addWidget(self.location_map, 3)

        info_col = QVBoxLayout()
        info_col.setSpacing(8)
        info_title = QLabel("Seçilen Bölge")
        info_title.setObjectName("cardTitle")
        info_col.addWidget(info_title)
        self.loc_summary_lbl = QLabel()
        self.loc_summary_lbl.setObjectName("boldText")
        self.loc_summary_lbl.setWordWrap(True)
        info_col.addWidget(self.loc_summary_lbl)
        self.loc_detail_lbl = QLabel()
        self.loc_detail_lbl.setObjectName("mutedText")
        self.loc_detail_lbl.setWordWrap(True)
        info_col.addWidget(self.loc_detail_lbl)

        tz_lbl = QLabel("Saat Dilimi")
        tz_lbl.setObjectName("mutedText")
        info_col.addWidget(tz_lbl)
        self.timezone_cb = QComboBox()
        seen_tz = []
        for loc in LOCATIONS:
            if loc["timezone"] not in seen_tz:
                seen_tz.append(loc["timezone"])
                self.timezone_cb.addItem(loc["timezone"])
        info_col.addWidget(self.timezone_cb)

        km_lbl = QLabel("Klavye Düzeni")
        km_lbl.setObjectName("mutedText")
        info_col.addWidget(km_lbl)
        self.keymap_cb = QComboBox()
        self.keymap_cb.addItems([
            "tr", "us", "gb", "de", "fr", "es", "ara", "ru", "br", "it",
            "pt", "nl", "pl", "se", "gr", "ua", "ir", "jp", "cn", "kr", "in",
            "id", "th", "az", "kz", "latam",
        ])
        info_col.addWidget(self.keymap_cb)

        hint = QLabel("Haritadaki beyaz noktalardan bir şehre tıklayarak saat dilimini ve klavye düzenini otomatik seçebilirsiniz.")
        hint.setObjectName("mutedText")
        hint.setWordWrap(True)
        info_col.addWidget(hint)
        info_col.addStretch(1)
        ll.addLayout(info_col, 2)
        layout.addWidget(loc_wrap)

        self.timezone_cb.currentTextChanged.connect(self._on_timezone_changed)
        self.keymap_cb.currentTextChanged.connect(self._update_location_labels)
        layout.addStretch(1)

        self._select_language("tr")
        self._select_location("istanbul")

    def _select_language(self, lang_id: str):
        lang = next((l for l in LANGUAGE_CHOICES if l["id"] == lang_id), LANGUAGE_CHOICES[0])
        self.selected_language = lang["id"]
        for cid, card in self.language_cards.items():
            card.setProperty("selected", cid == lang["id"])
            card.style().unpolish(card)
            card.style().polish(card)

    def _select_location(self, loc_id: str):
        loc = next((l for l in LOCATIONS if l["id"] == loc_id), LOCATIONS[0])
        self.selected_location = loc["id"]
        if hasattr(self, "location_map"):
            self.location_map.set_selected(loc["id"])
        if hasattr(self, "timezone_cb"):
            self.timezone_cb.blockSignals(True)
            idx = self.timezone_cb.findText(loc["timezone"])
            if idx >= 0:
                self.timezone_cb.setCurrentIndex(idx)
            else:
                self.timezone_cb.addItem(loc["timezone"])
                self.timezone_cb.setCurrentIndex(self.timezone_cb.findText(loc["timezone"]))
            self.timezone_cb.blockSignals(False)
        if hasattr(self, "keymap_cb"):
            self.keymap_cb.blockSignals(True)
            idx = self.keymap_cb.findText(loc["keymap"])
            if idx < 0:
                self.keymap_cb.addItem(loc["keymap"])
                idx = self.keymap_cb.findText(loc["keymap"])
            self.keymap_cb.setCurrentIndex(idx)
            self.keymap_cb.blockSignals(False)
        self._update_location_labels()

    def _on_timezone_changed(self, tz: str):
        for loc in LOCATIONS:
            if loc["timezone"] == tz:
                self._select_location(loc["id"])
                return
        self._update_location_labels()

    def _update_location_labels(self):
        if not hasattr(self, "loc_summary_lbl"):
            return
        loc = next((l for l in LOCATIONS if l["id"] == self.selected_location), LOCATIONS[0])
        tz = self.timezone_cb.currentText() if hasattr(self, "timezone_cb") else loc["timezone"]
        km = self.keymap_cb.currentText() if hasattr(self, "keymap_cb") else loc["keymap"]
        self.loc_summary_lbl.setText(f"{loc['city']}, {loc['country']}")
        self.loc_detail_lbl.setText(f"Saat dilimi: {tz}\nKlavye düzeni: {km}")

    def build_masaustu(self, layout):
        self.step_meta["masaustu"] = (
            "Masaüstü Ortamını Seçin",
            "Kurulacak masaüstü ortamını seçin (varsayılan: GNOME)",
        )

        grid = QGridLayout()
        grid.setSpacing(12)
        for idx, desk in enumerate(DESKTOP_CHOICES):
            card = SelectableCard()
            card.setObjectName("selectCard")
            cl = QVBoxLayout(card)
            cl.setContentsMargins(16, 14, 16, 14)
            cl.setSpacing(8)

            top = QHBoxLayout()
            name_lbl = QLabel(desk["label"])
            name_lbl.setObjectName("cardTitle")
            badge_lbl = QLabel(desk["badge"])
            badge_lbl.setStyleSheet(
                "background-color: #0a0a0a; color: #d4d4d4; "
                "border: 1px solid #333333; border-radius: 6px; padding: 2px 8px; "
                "font-size: 10px; font-weight: 800;"
            )
            top.addWidget(name_lbl)
            top.addStretch(1)
            top.addWidget(badge_lbl)
            cl.addLayout(top)

            sub_lbl = QLabel(desk["title"])
            sub_lbl.setObjectName("reqText")
            cl.addWidget(sub_lbl)

            desc = QLabel(desk["summary"])
            desc.setObjectName("mutedText")
            desc.setWordWrap(True)
            cl.addWidget(desc)

            req = QLabel(f"Oturum Yöneticisi: {desk['dm']}   •   Oturum: {desk['session']}")
            req.setObjectName("reqText")
            req.setWordWrap(True)
            cl.addWidget(req)

            card.setSizePolicy(QSizePolicy.Expanding, QSizePolicy.Preferred)
            card.setMinimumWidth(0)
            card.clicked.connect(lambda did=desk["id"]: self._select_desktop(did))
            self.desktop_cards[desk["id"]] = card
            grid.addWidget(card, idx // 2, idx % 2)
        layout.addLayout(grid)

        self.desktop_detail_card = QFrame()
        self.desktop_detail_card.setObjectName("cardBox")
        ddl = QVBoxLayout(self.desktop_detail_card)
        ddl.setContentsMargins(20, 16, 20, 16)
        ddl.setSpacing(6)
        self.desktop_detail_title = QLabel()
        self.desktop_detail_title.setObjectName("sectionTitle")
        self.desktop_detail_body = QLabel()
        self.desktop_detail_body.setObjectName("mutedText")
        self.desktop_detail_body.setWordWrap(True)
        ddl.addWidget(self.desktop_detail_title)
        ddl.addWidget(self.desktop_detail_body)
        layout.addWidget(self.desktop_detail_card)
        layout.addStretch(1)

    def _select_desktop(self, did: str):
        desk = next((d for d in DESKTOP_CHOICES if d["id"] == did), DESKTOP_CHOICES[0])
        self.selected_desktop = desk["id"]
        for card_id, card in self.desktop_cards.items():
            card.setProperty("selected", card_id == desk["id"])
            card.style().unpolish(card)
            card.style().polish(card)
        if hasattr(self, "desktop_detail_title"):
            self.desktop_detail_title.setText(f"{desk['title']} — Dahil Edilen Bileşenler")
            self.desktop_detail_body.setText("\n".join(f"•  {item}" for item in desk["features"]))

    def _selected_desktop_label(self) -> str:
        desk = next((d for d in DESKTOP_CHOICES if d["id"] == self.selected_desktop), DESKTOP_CHOICES[0])
        return f"{desk['title']} ({desk['dm']})"

    def build_sistem_turu(self, layout):
        self.step_meta["sistem_turu"] = (
            "Sistem Türünü Seçin",
            "Kullanım amacınıza göre önceden yapılandırılmış Meles OS profilini seçin",
        )

        grid = QGridLayout()
        grid.setSpacing(12)
        for idx, prof in enumerate(SYSTEM_PROFILES):
            card = SelectableCard()
            card.setObjectName("selectCard")
            cl = QVBoxLayout(card)
            cl.setContentsMargins(16, 14, 16, 14)
            cl.setSpacing(8)

            top = QHBoxLayout()
            icon_lbl = QLabel(prof["icon"])
            icon_lbl.setStyleSheet("font-size: 22px;")
            name_lbl = QLabel(prof["id"])
            name_lbl.setObjectName("cardTitle")
            badge_lbl = QLabel(prof["badge"])
            badge_lbl.setStyleSheet(
                f"background-color: {prof['color']}22; color: {prof['color']}; "
                f"border: 1px solid {prof['color']}66; border-radius: 6px; padding: 2px 8px; "
                "font-size: 10px; font-weight: 800;"
            )
            top.addWidget(icon_lbl)
            top.addWidget(name_lbl)
            top.addStretch(1)
            top.addWidget(badge_lbl)
            cl.addLayout(top)

            desc = QLabel(prof["summary"])
            desc.setObjectName("mutedText")
            desc.setWordWrap(True)
            cl.addWidget(desc)

            req = QLabel(f"💾 Disk: {prof['disk_req']}   •   🧠 RAM: {prof['ram_req']}")
            req.setObjectName("reqText")
            cl.addWidget(req)

            card.clicked.connect(lambda pid=prof["id"]: self._select_system_type(pid))
            self.profile_cards[prof["id"]] = card
            grid.addWidget(card, idx // 2, idx % 2)
        layout.addLayout(grid)

        self.profile_detail_card = QFrame()
        self.profile_detail_card.setObjectName("cardBox")
        pdl = QVBoxLayout(self.profile_detail_card)
        pdl.setContentsMargins(20, 16, 20, 16)
        pdl.setSpacing(6)
        self.profile_detail_title = QLabel()
        self.profile_detail_title.setObjectName("sectionTitle")
        self.profile_detail_body = QLabel()
        self.profile_detail_body.setObjectName("mutedText")
        self.profile_detail_body.setWordWrap(True)
        pdl.addWidget(self.profile_detail_title)
        pdl.addWidget(self.profile_detail_body)
        layout.addWidget(self.profile_detail_card)
        layout.addStretch(1)

    def _select_system_type(self, pid: str):
        self.selected_system_type = pid
        prof = next((p for p in SYSTEM_PROFILES if p["id"] == pid), SYSTEM_PROFILES[0])
        for card_id, card in self.profile_cards.items():
            card.setProperty("selected", card_id == pid)
            card.style().unpolish(card)
            card.style().polish(card)

        if hasattr(self, "profile_detail_title"):
            self.profile_detail_title.setText(f"{prof['icon']}  {prof['id']} Profili — Dahil Edilen Bileşenler")
            self.profile_detail_body.setText("\n".join(f"•  {item}" for item in prof["includes"]))

        # Profil seçimi opsiyonel uygulamaları otomatik işaretlemez.
        # Kullanıcı yalnızca Ek Yazılım adımında açıkça seçtiği paketleri kurar.

    def build_disk(self, layout):
        self.step_meta["disk"] = (
            "Hedef Disk ve Bölümleme",
            "Meles OS'un kurulacağı fiziksel diski ve bölümleme yöntemini seçin",
        )

        top_row = QHBoxLayout()
        info_lbl = QLabel("Sistemdeki fiziksel diskler (lsblk):")
        info_lbl.setObjectName("sectionTitle")
        refresh_btn = QPushButton("↻  Diskleri Yenile")
        refresh_btn.setObjectName("btnGhost")
        refresh_btn.setCursor(Qt.PointingHandCursor)
        refresh_btn.clicked.connect(self._refresh_disk_cards)
        top_row.addWidget(info_lbl)
        top_row.addStretch(1)
        top_row.addWidget(refresh_btn)
        layout.addLayout(top_row)

        self.disk_cards_container = QVBoxLayout()
        self.disk_cards_container.setSpacing(10)
        layout.addLayout(self.disk_cards_container)
        self.live_disk_note = QLabel("")
        self.live_disk_note.setObjectName("mutedText")
        self.live_disk_note.setWordWrap(True)
        layout.addWidget(self.live_disk_note)
        self._refresh_disk_cards()

        mode_card = QFrame()
        mode_card.setObjectName("cardBox")
        ml = QVBoxLayout(mode_card)
        ml.setContentsMargins(18, 14, 18, 14)
        ml.setSpacing(8)
        ml.addWidget(QLabel("Bölümleme Stratejisi:"))
        self.partition_mode_cb = QComboBox()
        self.partition_mode_cb.addItems([
            "Tüm Diski Sil ve Meles OS Kur (GPT + UEFI/BIOS Hibrit — Önerilen)",
            "Sadece Masaüstü Test / Simülasyon Modunda Doğrula (Diske Dokunma)",
        ])
        if self.boot_mode:
            # Boot menüsünden açılan kurulum her zaman gerçek kurulumdur;
            # test/simülasyon seçeneği burada sunulmaz.
            self.partition_mode_cb.removeItem(1)
        elif not self.env["live_squashfs"]:
            self.partition_mode_cb.setCurrentIndex(1)
            self.partition_mode_cb.setItemText(
                1,
                "Sadece Masaüstü Test / Simülasyon Modunda Doğrula (Canlı ISO bulunamadı — Diske Dokunma)",
            )
        ml.addWidget(self.partition_mode_cb)
        layout.addWidget(mode_card)

        warn = QFrame()
        warn.setObjectName("warnBox")
        wl = QHBoxLayout(warn)
        wl.setContentsMargins(16, 12, 16, 12)
        wtxt = QLabel(
            "⚠️  Gerçek Canlı ISO kurulumunda seçilen hedef disk üzerindeki tüm bölümler ve veriler silinir. "
            "Masaüstü test modunda diskinize hiçbir yazma işlemi yapılmaz."
        )
        wtxt.setWordWrap(True)
        wtxt.setStyleSheet("color: #d4d4d4; font-size: 12px;")
        wl.addWidget(wtxt)
        layout.addWidget(warn)
        layout.addStretch(1)

    def _usable_disks(self):
        all_disks = detect_disks()
        self.live_medium_disks = detect_live_medium_disks()
        usable = [d for d in all_disks if d["path"] not in self.live_medium_disks]
        # Dahili diskler önce gelsin; canlı USB zaten listeden çıkarıldı.
        usable.sort(key=lambda d: (bool(d.get("removable")), d["path"]))
        return usable

    def _refresh_disk_cards(self):
        while self.disk_cards_container.count():
            item = self.disk_cards_container.takeAt(0)
            if item.widget():
                item.widget().deleteLater()
        self.disk_cards.clear()
        self.disks = self._usable_disks()

        if self.live_medium_disks:
            self.live_disk_note.setText(
                "Canlı ISO'nun bulunduğu disk hedef olarak gösterilmez: "
                + ", ".join(sorted(self.live_medium_disks))
            )
        else:
            self.live_disk_note.setText("")

        if not self.disks:
            uyari = QLabel(
                "Hedef disk bulunamadı. Kurulum yapabilmek için en az bir dahili disk "
                "(canlı USB dışında) gereklidir. Diski bağlayıp 'Diskleri Yenile' seçeneğini kullanın."
            )
            uyari.setWordWrap(True)
            uyari.setStyleSheet("color: #f59e0b; font-weight: 600;")
            self.disk_cards_container.addWidget(uyari)
            self.selected_disk = ""
            return

        items = self.disks
        if self.selected_disk not in [d["path"] for d in items]:
            self.selected_disk = items[0]["path"]

        for d in items:
            card = SelectableCard()
            card.setObjectName("selectCard")
            cl = QHBoxLayout(card)
            cl.setContentsMargins(18, 14, 18, 14)
            cl.setSpacing(14)

            icon = QLabel("💽" if d["tran"] != "NVME" else "⚡")
            icon.setStyleSheet("font-size: 24px;")
            cl.addWidget(icon)

            info = QVBoxLayout()
            info.setSpacing(2)
            t = QLabel(f"{d['path']}  —  {d['model']}")
            t.setObjectName("cardTitle")
            s = QLabel(
                f"Kapasite: {d['size_str']}  •  Veriyolu: {d['tran']}"
                + ("  •  Çıkarılabilir USB" if d.get("removable") else "")
            )
            s.setObjectName("mutedText")
            info.addWidget(t)
            info.addWidget(s)
            cl.addLayout(info, 1)

            size_badge = QLabel(d["size_str"])
            size_badge.setStyleSheet(
                "background: #0a0a0a; color: #e5e5e5; border: 1px solid #333333; "
                "border-radius: 8px; padding: 4px 10px; font-weight: 700;"
            )
            cl.addWidget(size_badge)

            card.clicked.connect(lambda p=d["path"]: self._select_disk(p))
            self.disk_cards[d["path"]] = card
            self.disk_cards_container.addWidget(card)

        self._select_disk(self.selected_disk)

    def _select_disk(self, path: str):
        self.selected_disk = path
        for p, card in self.disk_cards.items():
            card.setProperty("selected", p == path)
            card.style().unpolish(card)
            card.style().polish(card)

    def build_kullanici(self, layout):
        self.step_meta["kullanici"] = (
            "Kullanıcı Hesabı",
            "Oturum açma bilgilerinizi ve bilgisayar adını belirleyin",
        )

        card = QFrame()
        card.setObjectName("cardBox")
        grid = QGridLayout(card)
        grid.setContentsMargins(22, 20, 22, 20)
        grid.setSpacing(14)

        self.fullname_input = QLineEdit("Meles Kullanıcısı")
        self.kullanici_input = QLineEdit("meles")
        self.hostname_input = QLineEdit("meles-pc")
        self.sifre_input = QLineEdit()
        self.sifre_input.setEchoMode(QLineEdit.Password)
        self.sifre_input.setPlaceholderText("En az 4 karakter önerilir")
        self.sifre2_input = QLineEdit()
        self.sifre2_input.setEchoMode(QLineEdit.Password)
        self.sifre2_input.setPlaceholderText("Şifreyi tekrar yazın")

        grid.addWidget(QLabel("Ad Soyad:"), 0, 0)
        grid.addWidget(self.fullname_input, 0, 1)
        grid.addWidget(QLabel("Kullanıcı Adı:"), 1, 0)
        grid.addWidget(self.kullanici_input, 1, 1)
        grid.addWidget(QLabel("Bilgisayar Adı (Hostname):"), 2, 0)
        grid.addWidget(self.hostname_input, 2, 1)
        grid.addWidget(QLabel("Şifre:"), 3, 0)
        grid.addWidget(self.sifre_input, 3, 1)
        grid.addWidget(QLabel("Şifre (Tekrar):"), 4, 0)
        grid.addWidget(self.sifre2_input, 4, 1)
        layout.addWidget(card)

        self.pw_status_lbl = QLabel("")
        self.pw_status_lbl.setObjectName("mutedText")
        self.sifre_input.textChanged.connect(self._update_pw_hint)
        self.sifre2_input.textChanged.connect(self._update_pw_hint)
        layout.addWidget(self.pw_status_lbl)

        opts = QFrame()
        opts.setObjectName("cardBox")
        ol = QVBoxLayout(opts)
        ol.setContentsMargins(20, 14, 20, 14)
        ol.setSpacing(10)
        self.autologin_cb = QCheckBox("Otomatik oturum açmayı etkinleştir (açılışta şifre sorma)")
        self.autologin_cb.setChecked(True)
        self.driver_cb = QCheckBox("Ekran kartıma uygun ek sürücüleri otomatik algıla ve kur (NVIDIA / AMD / Intel)")
        self.driver_cb.setChecked(False)
        ol.addWidget(self.autologin_cb)
        ol.addWidget(self.driver_cb)
        layout.addWidget(opts)
        layout.addStretch(1)

    def _update_pw_hint(self):
        p1 = self.sifre_input.text()
        p2 = self.sifre2_input.text()
        if not p1 and not p2:
            self.pw_status_lbl.setText("")
        elif p1 != p2:
            self.pw_status_lbl.setStyleSheet("color: #bfbfbf; font-size: 12px;")
            self.pw_status_lbl.setText("✗  Girilen şifreler birbiriyle eşleşmiyor.")
        elif len(p1) < 4:
            self.pw_status_lbl.setStyleSheet("color: #d4d4d4; font-size: 12px;")
            self.pw_status_lbl.setText("!  Şifre eşleşiyor ancak en az 4 karakter önerilir.")
        else:
            self.pw_status_lbl.setStyleSheet("color: #ffffff; font-size: 12px;")
            self.pw_status_lbl.setText("✓  Şifre geçerli ve eşleşiyor.")

    def build_yazilim(self, layout):
        self.step_meta["yazilim"] = (
            "Ek Yazılım Seçimi",
            "Seçtiğiniz sistem türüne ek olarak kurulmasını istediğiniz uygulamaları işaretleyin",
        )

        info = QLabel(
            "Meles Uygulamaları bölümünde işaretli bıraktığınız kendi uygulamalarımız hedef sisteme kurulur; "
            "işaretini kaldırdığınız uygulamalar kısayollarıyla birlikte hedef sistemden kaldırılır. "
            "Ek Yazılımlar bölümünde seçilmeyen uygulamalar kurulmaz; seçtiğiniz ek uygulamalar kurulum "
            "sırasında internetten indirilir, bu nedenle kurulumda internet bağlantısı gerekir."
        )
        info.setObjectName("mutedText")
        info.setWordWrap(True)
        layout.addWidget(info)

        # --- MELES UYGULAMALARI: KENDİ UYGULAMALARIMIZI SEÇ / KALDIR ---
        meles_card = QFrame()
        meles_card.setObjectName("cardBox")
        mcl = QVBoxLayout(meles_card)
        mcl.setContentsMargins(18, 14, 18, 14)
        mcl.setSpacing(10)

        mhead = QHBoxLayout()
        mhead.setSpacing(10)
        mtitle_box = QVBoxLayout()
        mtitle_box.setSpacing(2)
        mtitle = QLabel("Meles Uygulamaları (Kendi Geliştirdiğimiz Uygulamalar)")
        mtitle.setObjectName("sectionTitle")
        mtitle.setWordWrap(True)
        msub = QLabel(
            "Kurulmasını istemediğiniz Meles uygulamasının işaretini kaldırın; "
            "uygulama dosyaları, masaüstü/menü kısayolları ve otomatik başlatma girdileri hedef sisteme kurulmaz."
        )
        msub.setObjectName("mutedText")
        msub.setWordWrap(True)
        mtitle_box.addWidget(mtitle)
        mtitle_box.addWidget(msub)
        mhead.addLayout(mtitle_box, 1)

        self.meles_count_lbl = QLabel("0 / 0 uygulama kurulacak")
        self.meles_count_lbl.setObjectName("mutedText")
        mhead.addWidget(self.meles_count_lbl, 0, Qt.AlignTop)
        mcl.addLayout(mhead)

        mbut_row = QHBoxLayout()
        mbut_row.setSpacing(8)
        mbut_row.addStretch(1)
        meles_all_btn = QPushButton("Tümünü Seç")
        meles_all_btn.setCursor(Qt.PointingHandCursor)
        meles_all_btn.clicked.connect(lambda: self._set_all_meles_checks(True))
        mbut_row.addWidget(meles_all_btn)

        meles_none_btn = QPushButton("Tümünü Kaldır")
        meles_none_btn.setCursor(Qt.PointingHandCursor)
        meles_none_btn.clicked.connect(lambda: self._set_all_meles_checks(False))
        mbut_row.addWidget(meles_none_btn)
        mcl.addLayout(mbut_row)

        meles_grid = QGridLayout()
        meles_grid.setHorizontalSpacing(12)
        meles_grid.setVerticalSpacing(8)
        meles_grid.setColumnStretch(0, 1)
        meles_grid.setColumnStretch(1, 1)
        for idx, (app_id, app_name, app_desc, default_on, _paths) in enumerate(MELES_APP_CATALOG):
            mandatory = app_id in MELES_MANDATORY_APPS
            row = QFrame()
            row.setObjectName("softwareRow")
            row.setSizePolicy(QSizePolicy.Expanding, QSizePolicy.Fixed)
            rl = QVBoxLayout(row)
            rl.setContentsMargins(10, 7, 10, 7)
            rl.setSpacing(2)
            top_row = QHBoxLayout()
            top_row.setContentsMargins(0, 0, 0, 0)
            top_row.setSpacing(8)
            cb = QCheckBox()
            if mandatory:
                cb.setToolTip(app_desc + "\nZorunlu uygulama: Meles Güncelleme Merkezi kaldırılamaz.")
                cb.setChecked(True)
                cb.setEnabled(False)
            else:
                cb.setToolTip(app_desc)
                cb.setChecked(bool(default_on))
            cb.setProperty("meles_app_id", app_id)
            self.meles_checks[app_id] = cb
            top_row.addWidget(cb, 0, Qt.AlignTop)
            name_lbl = ToggleLabel(app_name)
            name_lbl.setStyleSheet("font-weight: 600;")
            name_lbl.setWordWrap(True)
            name_lbl.setToolTip(cb.toolTip())
            if not mandatory:
                name_lbl.setToggleTarget(cb)
            top_row.addWidget(name_lbl, 1)
            if mandatory:
                mandatory_lbl = QLabel("ZORUNLU")
                mandatory_lbl.setToolTip("Bu uygulama her kurulumda yüklenir ve kaldırılamaz.")
                mandatory_lbl.setStyleSheet(
                    "background-color: #0b2a3a; color: #38bdf8; border: 1px solid #1e4e6b; "
                    "border-radius: 6px; padding: 2px 7px; font-size: 9px; font-weight: 800;"
                )
                top_row.addWidget(mandatory_lbl, 0, Qt.AlignTop)
            rl.addLayout(top_row)
            desc_lbl = QLabel(app_desc + (" — Zorunlu bileşen, kaldırılamaz." if mandatory else ""))
            desc_lbl.setObjectName("softwareDesc")
            desc_lbl.setWordWrap(True)
            desc_lbl.setToolTip(app_desc)
            rl.addWidget(desc_lbl)
            meles_grid.addWidget(row, idx // 2, idx % 2)
        mcl.addLayout(meles_grid)

        self.meles_summary_lbl = QLabel("")
        self.meles_summary_lbl.setObjectName("mutedText")
        self.meles_summary_lbl.setWordWrap(True)
        mcl.addWidget(self.meles_summary_lbl)
        for _mcb in self.meles_checks.values():
            _mcb.stateChanged.connect(self._update_meles_selection_count)
        layout.addWidget(meles_card)
        self._update_meles_selection_count()

        # Toplu seçim çubuğu: Ek yazılım kataloğunu tek tıkla seç/temizle
        action_bar = QFrame()
        action_bar.setObjectName("cardBox")
        abl = QHBoxLayout(action_bar)
        abl.setContentsMargins(14, 10, 14, 10)
        abl.setSpacing(10)

        self.sw_select_all_cb = QCheckBox("TÜM EK YAZILIMLARI SEÇ")
        self.sw_select_all_cb.setStyleSheet("font-weight: 700; font-size: 13px; color: #38bdf8;")
        self.sw_select_all_cb.setToolTip(
            "Listede yer alan tüm Meles ve ek uygulamaları tek seferde işaretler veya kaldırır."
        )
        abl.addWidget(self.sw_select_all_cb)

        abl.addStretch(1)

        self.sw_count_lbl = QLabel("0 uygulama seçili")
        self.sw_count_lbl.setObjectName("mutedText")
        abl.addWidget(self.sw_count_lbl)

        recommend_btn = QPushButton("Önerilen Paketleri Seç")
        recommend_btn.setCursor(Qt.PointingHandCursor)
        recommend_btn.setToolTip(
            "Günlük kullanım için önerilen ofis, tarayıcı, grafik, yedekleme ve "
            "geliştirme uygulamalarını işaretler. Meles uygulamalarına dokunmaz."
        )
        recommend_btn.clicked.connect(self._select_recommended_software)
        abl.addWidget(recommend_btn)

        clear_btn = QPushButton("Seçimleri Temizle")
        clear_btn.setCursor(Qt.PointingHandCursor)
        clear_btn.clicked.connect(lambda: self._set_all_software_checks(False))
        abl.addWidget(clear_btn)

        layout.addWidget(action_bar)

        grid = QGridLayout()
        grid.setSpacing(12)
        for idx, (cat_name, cat_sub, items) in enumerate(SOFTWARE_CATALOG):
            card = QFrame()
            card.setObjectName("cardBox")
            cl = QVBoxLayout(card)
            cl.setContentsMargins(16, 14, 16, 14)
            cl.setSpacing(8)

            cat_theme, cat_letter, cat_color = SOFTWARE_CATEGORY_STYLE.get(
                cat_name, ("applications-system", "M", "#38bdf8")
            )
            head_row = QHBoxLayout()
            head_row.setSpacing(10)
            cat_icon = QLabel()
            cat_icon.setFixedSize(30, 30)
            cat_icon.setAlignment(Qt.AlignCenter)
            cat_icon.setPixmap(software_icon_pixmap((cat_theme,), cat_letter, cat_color, 26))
            head_row.addWidget(cat_icon, 0, Qt.AlignTop)
            head_col = QVBoxLayout()
            head_col.setSpacing(2)
            ct = QLabel(cat_name)
            ct.setObjectName("sectionTitle")
            ct.setWordWrap(True)
            cs = QLabel(cat_sub)
            cs.setObjectName("mutedText")
            cs.setWordWrap(True)
            head_col.addWidget(ct)
            head_col.addWidget(cs)
            head_row.addLayout(head_col, 1)
            cl.addLayout(head_row)

            for app_name, pkg_name, app_desc, default_on in items:
                app_row = QFrame()
                app_row.setObjectName("softwareRow")
                arl = QHBoxLayout(app_row)
                arl.setContentsMargins(10, 7, 10, 7)
                arl.setSpacing(10)

                app_icon = QLabel()
                app_icon.setFixedSize(26, 26)
                app_icon.setAlignment(Qt.AlignTop | Qt.AlignHCenter)
                app_icon.setPixmap(software_app_pixmap(app_name, pkg_name, cat_name, 22))
                arl.addWidget(app_icon, 0, Qt.AlignTop)

                text_col = QVBoxLayout()
                text_col.setSpacing(2)
                cb = QCheckBox(app_name)
                key = f"{cat_name}/{app_name}"
                tip = f"{pkg_name}\n{app_desc}"
                if key in SOFTWARE_RECOMMENDED:
                    tip += "\nÖnerilen paket"
                cb.setToolTip(tip)
                cb.setChecked(False)
                cb.setStyleSheet("font-weight: 600;")
                self.sw_checks[key] = cb
                cb.setProperty("pkg_name", pkg_name)
                desc_lbl = QLabel(app_desc)
                desc_lbl.setObjectName("softwareDesc")
                desc_lbl.setWordWrap(True)
                desc_lbl.setToolTip(f"{pkg_name}\n{app_desc}")
                text_col.addWidget(cb)
                text_col.addWidget(desc_lbl)
                arl.addLayout(text_col, 1)
                cl.addWidget(app_row)

            cl.addStretch(1)
            grid.addWidget(card, idx // 2, idx % 2)
        layout.addLayout(grid)
        layout.addStretch(1)

        self.sw_select_all_cb.stateChanged.connect(
            lambda state: self._set_all_software_checks(state == Qt.Checked)
        )
        for _cb in self.sw_checks.values():
            _cb.stateChanged.connect(self._update_software_selection_count)
        self._update_software_selection_count()

    def _set_all_meles_checks(self, checked: bool):
        for app_id, cb in self.meles_checks.items():
            cb.blockSignals(True)
            if app_id in MELES_MANDATORY_APPS:
                cb.setChecked(True)
            else:
                cb.setChecked(checked)
            cb.blockSignals(False)
        self._update_meles_selection_count()

    def _update_meles_selection_count(self):
        total = len(self.meles_checks)
        keep = sum(1 for cb in self.meles_checks.values() if cb.isChecked())
        removed = total - keep
        if hasattr(self, "meles_count_lbl"):
            self.meles_count_lbl.setText(f"{keep} / {total} uygulama kurulacak")
        if hasattr(self, "meles_summary_lbl"):
            if removed:
                names = [
                    name for app_id, name, _d, _df, _p in MELES_APP_CATALOG
                    if app_id in self.meles_checks
                    and app_id not in MELES_MANDATORY_APPS
                    and not self.meles_checks[app_id].isChecked()
                ]
                self.meles_summary_lbl.setText(
                    f"Kaldırılacak Meles uygulamaları ({removed}): " + ", ".join(names)
                )
            else:
                self.meles_summary_lbl.setText(
                    "Tüm Meles uygulamaları hedef sisteme kurulacak "
                    "(Meles Güncelleme Merkezi zorunludur)."
                )

    def _set_all_software_checks(self, checked: bool):
        for cb in self.sw_checks.values():
            cb.blockSignals(True)
            cb.setChecked(checked)
            cb.blockSignals(False)
        self._update_software_selection_count()

    def _select_recommended_software(self):
        """Önerilen ek paketleri işaretler; kullanıcının diğer seçimlerini korur."""
        for key, cb in self.sw_checks.items():
            if key in SOFTWARE_RECOMMENDED:
                cb.blockSignals(True)
                cb.setChecked(True)
                cb.blockSignals(False)
        if hasattr(self, "sw_select_all_cb"):
            self.sw_select_all_cb.blockSignals(True)
            self.sw_select_all_cb.setChecked(False)
            self.sw_select_all_cb.blockSignals(False)
        self._update_software_selection_count()

    def _update_software_selection_count(self):
        total = len(self.sw_checks)
        selected = sum(1 for cb in self.sw_checks.values() if cb.isChecked())
        if hasattr(self, "sw_count_lbl"):
            self.sw_count_lbl.setText(f"{selected} / {total} uygulama seçili")
        if hasattr(self, "sw_select_all_cb"):
            self.sw_select_all_cb.blockSignals(True)
            self.sw_select_all_cb.setChecked(total > 0 and selected == total)
            self.sw_select_all_cb.blockSignals(False)

    def build_ozellestirme(self, layout):
        self.step_meta["ozellestirme"] = (
            "Sistem Özelleştirmesi",
            "Meles Karşılama'daki hazır Meles İnce Ayar aracı ile masaüstünüzü dilediğiniz gibi ayarlayın",
        )

        hero = QFrame()
        hero.setObjectName("heroCard")
        hl = QVBoxLayout(hero)
        hl.setContentsMargins(24, 20, 24, 20)
        hl.setSpacing(12)

        ht = QLabel("🎨  Meles İnce Ayar ve Özelleştirme Merkezi")
        ht.setObjectName("sectionTitle")
        hd = QLabel(
            "Kurulum öncesi masaüstü deneyiminizi kendi hazırladığınız sınırlı kutular yerine doğrudan "
            "Meles Karşılama'nın kapsamlı Meles İnce Ayar aracıyla yapılandırabilirsiniz. "
            "Panel, tema, duvar kağıdı, yazı tipi, HiDPI ölçekleme, gece ışığı, güç profili ve giriş ayarlarınız "
            "canlı uygulanır ve kurulan sisteme aktarılır."
        )
        hd.setObjectName("mutedText")
        hd.setWordWrap(True)
        hl.addWidget(ht)
        hl.addWidget(hd)

        btn_row = QHBoxLayout()
        btn_row.setSpacing(12)
        open_tweak_btn = QPushButton("🔧  Meles İnce Ayar Merkezini Aç")
        open_tweak_btn.setObjectName("btnPrimary")
        open_tweak_btn.setMinimumHeight(44)
        open_tweak_btn.setCursor(Qt.PointingHandCursor)
        open_tweak_btn.clicked.connect(self.ac_meles_ince_ayar)

        refresh_btn = QPushButton("↻  Mevcut Ayarları Yenile")
        refresh_btn.setObjectName("btnGhost")
        refresh_btn.setMinimumHeight(44)
        refresh_btn.setCursor(Qt.PointingHandCursor)
        refresh_btn.clicked.connect(self._refresh_tweak_summary)

        btn_row.addWidget(open_tweak_btn)
        btn_row.addWidget(refresh_btn)
        btn_row.addStretch(1)
        hl.addLayout(btn_row)
        layout.addWidget(hero)

        # Canlı Sistem Özeti
        summary_card = QFrame()
        summary_card.setObjectName("cardBox")
        sl = QVBoxLayout(summary_card)
        sl.setContentsMargins(20, 18, 20, 18)
        sl.setSpacing(12)

        st = QLabel("Aktif Masaüstü & İnce Ayar Durumu")
        st.setObjectName("sectionTitle")
        sl.addWidget(st)

        grid = QGridLayout()
        grid.setSpacing(10)
        fields = [
            ("gtk_theme", "Uygulama Teması (GTK)"),
            ("icon_theme", "Simge Paketi"),
            ("panel_pos", "Panel Konumu & Boyut"),
            ("clock_fmt", "Saat Biçimi"),
            ("font_name", "Sistem Yazı Tipi"),
            ("power_prof", "Güç Profili"),
            ("night_light", "Gece Işığı"),
            ("text_scale", "Yazı Ölçekleme"),
        ]
        for idx, (fid, label) in enumerate(fields):
            box = QFrame()
            box.setObjectName("miniCard")
            bl = QVBoxLayout(box)
            bl.setContentsMargins(12, 8, 12, 8)
            bl.setSpacing(2)
            kl = QLabel(label)
            kl.setObjectName("mutedText")
            vl = QLabel("-")
            vl.setObjectName("boldText")
            bl.addWidget(kl)
            bl.addWidget(vl)
            self.tweak_labels[fid] = vl
            grid.addWidget(box, idx // 2, idx % 2)
        sl.addLayout(grid)
        layout.addWidget(summary_card)

        self._refresh_tweak_summary()
        layout.addStretch(1)

    def _refresh_tweak_summary(self):
        if not self.tweak_labels:
            return
        gtk_t = read_gsetting("org.gnome.desktop.interface", "gtk-theme")
        ico_t = read_gsetting("org.gnome.desktop.interface", "icon-theme")
        p_pos = read_gsetting("org.gnome.shell.extensions.dash-to-panel", "panel-position", "BOTTOM")
        p_size = read_gsetting("org.gnome.shell.extensions.dash-to-panel", "panel-size", "30")
        clk = read_gsetting("org.gnome.desktop.interface", "clock-format", "24h")
        fnt = read_gsetting("org.gnome.desktop.interface", "font-name", "Inter 11")
        nl = read_gsetting("org.gnome.settings-daemon.plugins.color", "night-light-enabled", "false")
        scl = read_gsetting("org.gnome.desktop.interface", "text-scaling-factor", "1.0")

        pwr = "Dengeli"
        try:
            r = subprocess.run(["powerprofilesctl", "get"], capture_output=True, text=True, timeout=2)
            if r.returncode == 0 and r.stdout.strip():
                pwr = r.stdout.strip()
        except Exception:
            pass

        self.tweak_labels["gtk_theme"].setText(gtk_t)
        self.tweak_labels["icon_theme"].setText(ico_t)
        self.tweak_labels["panel_pos"].setText(f"{p_pos} ({p_size}px)")
        self.tweak_labels["clock_fmt"].setText(clk)
        self.tweak_labels["font_name"].setText(fnt)
        self.tweak_labels["power_prof"].setText(pwr)
        self.tweak_labels["night_light"].setText("Açık" if nl == "true" else "Kapalı")
        self.tweak_labels["text_scale"].setText(f"{scl}x")

    def build_ozet(self, layout):
        self.step_meta["ozet"] = (
            "Kurulum Özeti",
            "Kurulumu başlatmadan önce tüm tercihlerinizi son kez gözden geçirin",
        )

        self.ozet_grid = QGridLayout()
        self.ozet_grid.setSpacing(12)
        layout.addLayout(self.ozet_grid)

        self.confirm_install_cb = QCheckBox(
            "Seçimlerimi doğruladım. Kurulum işlemini başlatmaya hazırım."
        )
        self.confirm_install_cb.setChecked(True)
        layout.addWidget(self.confirm_install_cb)
        layout.addStretch(1)

    def _clear_layout(self, l):
        while l.count():
            it = l.takeAt(0)
            if it.widget():
                it.widget().deleteLater()

    def refresh_ozet(self):
        self._clear_layout(self.ozet_grid)
        self._refresh_tweak_summary()

        sim_only = (self.partition_mode_cb.currentIndex() == 1) or (not self.env["live_squashfs"])
        selected_pkgs = [
            f"• {k.split('/', 1)[1]} ({cb.property('pkg_name')})"
            for k, cb in self.sw_checks.items()
            if cb.isChecked()
        ]

        cards_data = [
            (
                "Sistem ve Profil",
                [
                    f"Masaüstü Ortamı: {self._selected_desktop_label()}",
                    f"Sistem Türü: {self.selected_system_type}",
                    f"Kurulum Motoru: Meles OS Kurulum Motoru ({self.desktop_env})",
                    f"Çalışma Modu: {'Test Modu — Diske Yazmaz' if sim_only else 'Gerçek Canlı ISO Kurulumu'}",
                ],
            ),
            (
                "Hedef Disk",
                [
                    f"Disk: {self.selected_disk}",
                    f"Bölümleme: {self.partition_mode_cb.currentText()}",
                    f"Önyükleme: {'UEFI + BIOS Hibrit' if self.env['uefi'] else 'BIOS/GPT'}",
                ],
            ),
            (
                "Kullanıcı ve Bölge",
                [
                    f"Kullanıcı: {self.kullanici_input.text().strip() or 'meles'}@{self.hostname_input.text().strip() or 'meles-pc'}",
                    f"Otomatik Giriş: {'Evet' if self.autologin_cb.isChecked() else 'Hayır'}",
                    f"Ekran Kartı Sürücüleri: {'Otomatik Kur' if self.driver_cb.isChecked() else 'Varsayılan'}",
                    f"Sistem Dili: {next((l['label'] for l in LANGUAGE_CHOICES if l['id'] == self.selected_language), 'Türkçe')} ({next((l['locale'] for l in LANGUAGE_CHOICES if l['id'] == self.selected_language), 'tr_TR.UTF-8')})",
                    f"Saat Dilimi / Klavye: {self.timezone_cb.currentText()} / {self.keymap_cb.currentText()}",
                ],
            ),
            (
                "Aktif Masaüstü Özelleştirmesi",
                [
                    f"Tema: {self.tweak_labels['gtk_theme'].text()} ({self.tweak_labels['icon_theme'].text()})",
                    f"Panel: {self.tweak_labels['panel_pos'].text()}",
                    f"Güç Profili: {self.tweak_labels['power_prof'].text()}",
                ],
            ),
        ]

        for idx, (title, lines) in enumerate(cards_data):
            card = QFrame()
            card.setObjectName("cardBox")
            cl = QVBoxLayout(card)
            cl.setContentsMargins(18, 14, 18, 14)
            cl.setSpacing(6)
            t = QLabel(title)
            t.setObjectName("sectionTitle")
            b = QLabel("\n".join(lines))
            b.setObjectName("mutedText")
            b.setWordWrap(True)
            cl.addWidget(t)
            cl.addWidget(b)
            self.ozet_grid.addWidget(card, idx // 2, idx % 2)

        sw_card = QFrame()
        sw_card.setObjectName("cardBox")
        swl = QVBoxLayout(sw_card)
        swl.setContentsMargins(18, 14, 18, 14)
        swl.setSpacing(6)
        swt = QLabel(f"Seçilen Ek Yazılımlar ({len(selected_pkgs)})")
        swt.setObjectName("sectionTitle")
        swb = QLabel("\n".join(selected_pkgs) if selected_pkgs else "• Ekstra yazılım seçilmedi (yalnızca temel sistem).")
        swb.setObjectName("mutedText")
        swb.setWordWrap(True)
        swl.addWidget(swt)
        swl.addWidget(swb)
        self.ozet_grid.addWidget(sw_card, 2, 0, 1, 2)

        kept_meles = [
            name for app_id, name, _d, _df, _p in MELES_APP_CATALOG
            if app_id in MELES_MANDATORY_APPS
            or app_id not in self.meles_checks
            or self.meles_checks[app_id].isChecked()
        ]
        removed_meles = [
            name for app_id, name, _d, _df, _p in MELES_APP_CATALOG
            if app_id not in MELES_MANDATORY_APPS
            and app_id in self.meles_checks
            and not self.meles_checks[app_id].isChecked()
        ]
        mels_card = QFrame()
        mels_card.setObjectName("cardBox")
        melsl = QVBoxLayout(mels_card)
        melsl.setContentsMargins(18, 14, 18, 14)
        melsl.setSpacing(6)
        melst = QLabel(f"Meles Uygulamaları ({len(kept_meles)} kurulacak, {len(removed_meles)} kaldırılacak)")
        melst.setObjectName("sectionTitle")
        mels_lines = ["Kurulacak: " + (", ".join(kept_meles) if kept_meles else "—")]
        if removed_meles:
            mels_lines.append("Hedef sistemden kaldırılacak: " + ", ".join(removed_meles))
        melsb = QLabel("\n".join(mels_lines))
        melsb.setObjectName("mutedText")
        melsb.setWordWrap(True)
        melsl.addWidget(melst)
        melsl.addWidget(melsb)
        self.ozet_grid.addWidget(mels_card, 3, 0, 1, 2)

    def build_kurulum(self, layout):
        self.step_meta["kurulum"] = (
            "Meles OS Kuruluyor",
            "Lütfen işlem tamamlanana kadar pencereyi kapatmayın",
        )

        prog_card = QFrame()
        prog_card.setObjectName("cardBox")
        pl = QVBoxLayout(prog_card)
        pl.setContentsMargins(22, 20, 22, 20)
        pl.setSpacing(12)

        self.status_label = QLabel("Hazırlanıyor...")
        self.status_label.setObjectName("sectionTitle")
        self.progress_bar = QProgressBar()
        self.progress_bar.setRange(0, 100)
        self.progress_bar.setValue(0)
        self.progress_bar.setMinimumHeight(24)

        pl.addWidget(self.status_label)
        pl.addWidget(self.progress_bar)
        layout.addWidget(prog_card)

        self.log_text = QTextEdit()
        self.log_text.setObjectName("logConsole")
        self.log_text.setReadOnly(True)
        self.log_text.setMinimumHeight(260)
        layout.addWidget(self.log_text, 1)

    def build_bitis(self, layout):
        self.step_meta["bitis"] = (
            "Kurulum Tamamlandı",
            "Meles OS kullanıma hazır",
        )

        card = QFrame()
        card.setObjectName("heroCard")
        cl = QVBoxLayout(card)
        cl.setContentsMargins(32, 32, 32, 32)
        cl.setSpacing(14)

        logo = QLabel()
        if self.logo_path:
            logo.setPixmap(
                QPixmap(self.logo_path).scaled(110, 110, Qt.KeepAspectRatio, Qt.SmoothTransformation)
            )
        logo.setAlignment(Qt.AlignCenter)
        cl.addWidget(logo)

        self.finish_title = QLabel("Meles OS Başarıyla Hazırlandı!")
        self.finish_title.setObjectName("heroTitle")
        self.finish_title.setAlignment(Qt.AlignCenter)
        self.finish_desc = QLabel(
            "Bilgisayarınızı yeniden başlatarak yeni Meles OS sisteminize giriş yapabilirsiniz. "
            "Kurulum USB/DVD/ISO medyasını yeniden başlatmadan önce çıkarın."
        )
        self.finish_desc.setObjectName("mutedText")
        self.finish_desc.setAlignment(Qt.AlignCenter)
        self.finish_desc.setWordWrap(True)
        cl.addWidget(self.finish_title)
        cl.addWidget(self.finish_desc)

        btn_row = QHBoxLayout()
        btn_row.setSpacing(14)
        btn_row.addStretch(1)
        self.btn_reboot = QPushButton("↻  Şimdi Yeniden Başlat")
        self.btn_reboot.setObjectName("btnSuccess")
        self.btn_reboot.setMinimumHeight(44)
        self.btn_reboot.setCursor(Qt.PointingHandCursor)
        self.btn_reboot.clicked.connect(self.do_reboot)

        self.btn_shutdown = QPushButton("⏻  Sistemi Kapat")
        self.btn_shutdown.setObjectName("btnGhost")
        self.btn_shutdown.setMinimumHeight(44)
        self.btn_shutdown.setCursor(Qt.PointingHandCursor)
        self.btn_shutdown.clicked.connect(self.do_shutdown)

        btn_exit = QPushButton("Canlı Masaüstüne Geç" if self.boot_mode else "Masaüstüne Dön")
        btn_exit.setObjectName("btnGhost")
        btn_exit.setMinimumHeight(44)
        btn_exit.setCursor(Qt.PointingHandCursor)
        btn_exit.clicked.connect(lambda: self._perform_boot_exit("desktop") if self.boot_mode else self.close())
        btn_row.addWidget(self.btn_reboot)
        btn_row.addWidget(self.btn_shutdown)
        btn_row.addWidget(btn_exit)
        btn_row.addStretch(1)
        cl.addLayout(btn_row)

        layout.addWidget(card)
        layout.addStretch(1)

    # --------------------------------------------------------------------------
    # GEZİNTİ, DOĞRULAMA VE AKSİYONLAR
    # --------------------------------------------------------------------------
    def show_step(self, index: int):
        if not (0 <= index < len(STEPS)):
            return
        self.current_step = index
        self.max_visited_step = max(self.max_visited_step, index)
        key, _ = STEPS[index]
        self.stack.setCurrentIndex(index)

        title, sub = self.step_meta.get(key, ("", ""))
        self.header_badge.setText(f"ADIM {index + 1} / {len(STEPS)}")
        self.header_title.setText(title)
        self.header_subtitle.setText(sub)

        for i, btn in enumerate(self.sidebar_buttons):
            prefix = "✓" if i < index else f"{i + 1}."
            btn.setText(f"  {prefix}  {STEPS[i][1]}")
            btn.setProperty("active", i == index)
            btn.setProperty("done", i < index)
            btn.style().unpolish(btn)
            btn.style().polish(btn)

        if key == "ozet":
            self.refresh_ozet()
        elif key == "ozellestirme":
            self._refresh_tweak_summary()

        self.btn_back.setEnabled(index > 0 and not self.install_running and key != "bitis")
        self.btn_cancel.setEnabled(not self.install_running)

        if key == "ozet":
            self.btn_next.setEnabled(True)
            self.btn_next.setText("Kurulumu Başlat 🚀")
        elif key == "kurulum":
            self.btn_next.setEnabled(self.install_done)
            self.btn_next.setText("İleri →" if self.install_done else "Kuruluyor...")
            if not self.install_running and not self.install_done:
                self.start_kurulum()
        elif key == "bitis":
            self.btn_next.setEnabled(False)
            self.btn_next.setText("Tamamlandı ✓")
        else:
            self.btn_next.setEnabled(True)
            self.btn_next.setText("İleri →")

    def on_sidebar_click(self, row: int):
        if self.install_running:
            return
        if row <= self.max_visited_step:
            self.show_step(row)

    def prev_step(self):
        if self.current_step > 0 and not self.install_running:
            self.show_step(self.current_step - 1)

    def _validate_current_step(self) -> bool:
        key, _ = STEPS[self.current_step]
        if key == "welcome" and not self.terms_cb.isChecked():
            QMessageBox.warning(self, "Onay Gerekli", "Devam etmek için kurulum bilgilendirme kutucuğunu işaretleyin.")
            return False
        if key == "kullanici":
            uname = self.kullanici_input.text().strip()
            hname = self.hostname_input.text().strip()
            p1 = self.sifre_input.text()
            p2 = self.sifre2_input.text()
            if not re.match(r"^[a-z_][a-z0-9_-]{0,30}$", uname):
                QMessageBox.warning(
                    self,
                    "Geçersiz Kullanıcı Adı",
                    "Kullanıcı adı küçük harf veya '_' ile başlamalı, yalnızca küçük harf, rakam, '-' ve '_' içermelidir.",
                )
                return False
            if not re.match(r"^[a-zA-Z0-9][a-zA-Z0-9-]{0,62}$", hname):
                QMessageBox.warning(self, "Geçersiz Bilgisayar Adı", "Bilgisayar adı yalnızca harf, rakam ve '-' içermelidir.")
                return False
            if p1 != p2:
                QMessageBox.warning(self, "Şifre Uyuşmazlığı", "Girdiğiniz şifreler eşleşmiyor.")
                return False
            if not p1 and self.env["live_squashfs"] and self.partition_mode_cb.currentIndex() == 0:
                QMessageBox.warning(self, "Şifre Gerekli", "Gerçek kurulum için bir kullanıcı şifresi belirleyin.")
                return False
        if key == "disk" and not self.disks:
            QMessageBox.warning(
                self,
                "Hedef Disk Bulunamadı",
                "Canlı USB dışında kurulum yapılabilecek bir disk bulunamadı. "
                "Gerçek kurulum için dahili bir disk gereklidir.",
            )
            return False
        if key == "ozet":
            if not self.confirm_install_cb.isChecked():
                QMessageBox.warning(self, "Onay", "Kurulumu başlatmak için onay kutusunu işaretleyin.")
                return False
            sim_only = (self.partition_mode_cb.currentIndex() == 1) or (not self.env["live_squashfs"])
            if not sim_only:
                ans = QMessageBox.warning(
                    self,
                    "Son Disk Onayı",
                    f"{self.selected_disk} diski tamamen biçimlendirilip Meles OS kurulacak. Devam edilsin mi?",
                    QMessageBox.Yes | QMessageBox.No,
                    QMessageBox.No,
                )
                if ans != QMessageBox.Yes:
                    return False
        return True

    def next_step(self):
        if self.install_running:
            return
        key, _ = STEPS[self.current_step]
        if key == "kurulum" and not self.install_done:
            self.start_kurulum()
            return
        if not self._validate_current_step():
            return
        if self.current_step < len(STEPS) - 1:
            self.show_step(self.current_step + 1)

    def start_kurulum(self):
        # Re-check the live image right before installing.  This catches media
        # that is mounted slightly after the UI starts and avoids a silent
        # fallback to the simulation on a real boot-menu installation.
        live_now = find_live_squashfs()
        if live_now:
            self.env["live_squashfs"] = live_now
        backend = find_backend_script()

        sim_only = (self.partition_mode_cb.currentIndex() == 1) or (not self.env["live_squashfs"])
        if self.boot_mode and (sim_only or not backend):
            self.install_running = False
            self.install_done = False
            if not self.env["live_squashfs"]:
                reason = "Canlı ISO sistem görüntüsü (filesystem.squashfs) bulunamadı."
            elif not backend:
                reason = "Kurulum motoru (meles_kurulum_backend.sh) bulunamadı."
            else:
                reason = "Boot menüsünden yapılan kurulum test modunda çalıştırılamaz."
            QMessageBox.critical(
                self,
                "Gerçek Kurulum Başlatılamıyor",
                f"{reason}\n\nBoot menüsünden yapılan kurulum yalnızca gerçek disk "
                "kurulumu olarak çalışır; sahte/test kurulum başlatılmadı. "
                "Lütfen Meles OS Canlı ISO'sunu doğru şekilde başlatın.",
            )
            self.btn_back.setEnabled(True)
            self.btn_next.setEnabled(True)
            self.status_label.setText("Kurulum başlatılamadı")
            return

        if not self.boot_mode and not self.env["live_squashfs"]:
            reply = QMessageBox.warning(
                self,
                "Canlı ISO Görüntüsü Bulunamadı",
                "Gerçek kurulum için gerekli canlı sistem görüntüsü "
                "(filesystem.squashfs) bulunamadı.\n\n"
                "Bu durumda yalnızca TEST/SİMÜLASYON çalışır: hiçbir disk bölümlenmez, "
                "hiçbir dosya yazılmaz ve GRUB kurulmaz.\n\n"
                "Yine de test modunu başlatmak istiyor musunuz?",
                QMessageBox.Yes | QMessageBox.No,
                QMessageBox.No,
            )
            if reply != QMessageBox.Yes:
                self.status_label.setText("Kurulum başlatılmadı")
                return

        if not sim_only and not self.selected_disk:
            self.install_running = False
            self.install_done = False
            QMessageBox.critical(
                self,
                "Hedef Disk Bulunamadı",
                "Gerçek kurulum için canlı USB dışında bir dahili disk bulunamadı.\n\n"
                "Kurulum hiçbir diske yazılmadı. Lütfen dahili diskin bağlı olduğundan "
                "emin olun ve 'Diskleri Yenile' seçeneğini kullanın.",
            )
            self.status_label.setText("Kurulum başlatılamadı")
            return

        self.install_running = True
        self.install_done = False
        self.simulation_mode = sim_only
        self.media_status = None
        self._media_ejected_devices = set()
        self.log_text.clear()
        self.progress_bar.setValue(0)
        self.btn_back.setEnabled(False)
        self.btn_cancel.setEnabled(False)
        self.btn_next.setEnabled(False)

        raw_pkgs = [
            cb.property("pkg_name")
            for cb in self.sw_checks.values()
            if cb.isChecked() and cb.property("pkg_name")
        ]
        # Bazı katalog öğeleri birden fazla paket içerir (ör. "wine winetricks").
        # Arka plan doğrulaması her tekil paket adını ayrı kontrol ettiği için
        # boşluklardan ayırıp tekrarları kaldırıyoruz.
        pkgs = list(dict.fromkeys(p for item in raw_pkgs for p in str(item).split() if p))

        cfg = {
            "live_squashfs": self.env["live_squashfs"],
            "simulation_only": sim_only,
            "disk": self.selected_disk,
            "username": self.kullanici_input.text().strip() or "meles",
            "password": self.sifre_input.text() or "meles",
            "hostname": self.hostname_input.text().strip() or "meles-pc",
            "autologin": self.autologin_cb.isChecked(),
            "masaustu": self.selected_desktop,
            "sistem_turu": self.selected_system_type,
            "packages": pkgs,
            "meles_kaldir": [
                app_id for app_id, cb in self.meles_checks.items()
                if app_id not in MELES_MANDATORY_APPS and not cb.isChecked()
            ],
            "install_drivers": self.driver_cb.isChecked(),
            "timezone": self.timezone_cb.currentText(),
            "keymap": self.keymap_cb.currentText(),
            "dil": self.selected_language,
        }

        self.worker = InstallWorker(cfg)
        self.worker.progress.connect(self.on_progress)
        self.worker.log_line.connect(self.on_log_line)
        self.worker.finished.connect(self.on_finished)
        self.worker.start()

    def on_progress(self, pct: int, msg: str):
        self.progress_bar.setValue(pct)
        self.status_label.setText(msg)

    def on_log_line(self, text: str):
        self.log_text.append(text)
        sb = self.log_text.verticalScrollBar()
        sb.setValue(sb.maximum())

    def on_finished(self, ok: bool, msg: str):
        self.install_running = False
        self.btn_cancel.setEnabled(True)
        if ok:
            self.install_done = True
            self.progress_bar.setValue(100)
            if getattr(self, "simulation_mode", False):
                self.status_label.setText("Test modu tamamlandı — diske yazma yapılmadı")
                self.finish_title.setText("Test Modu Tamamlandı — Diske Yazma Yapılmadı")
                self.log_text.append(f"[TEST MODU] {msg}")
            else:
                media_status = self._prepare_media_for_reboot(auto_eject=True)
                if media_status.get("ejected") and not media_status.get("risk", True):
                    self.status_label.setText("Tamamlandı! Optik kurulum medyası çıkarıldı.")
                else:
                    self.status_label.setText("Tamamlandı!")
                self.finish_title.setText("Meles OS Başarıyla Kuruldu!")
                self.log_text.append(f"[BAŞARILI] {msg}")
                msg = f"{msg}\n\nKurulum günlüğü: /var/log/meles-kurulum.log"
                guidance = media_status.get("guidance", "")
                if guidance:
                    msg += "\n\n" + guidance
                    for gline in guidance.splitlines():
                        if gline.strip():
                            self.log_text.append(gline)
                msg += (
                    "\n\nKurulum medyası çıkarıldıktan sonra yeniden başlatıldığında "
                    "Meles OS GRUB önyükleme menüsü görünecektir."
                )
            self.finish_desc.setText(msg)
            self.show_step(len(STEPS) - 1)
            if "UYARI:" in msg:
                QMessageBox.warning(self, "Kurulum Uyarıları", msg)
        else:
            self.btn_back.setEnabled(True)
            self.btn_next.setEnabled(True)
            self.btn_next.setText("Yeniden Dene")
            self.status_label.setText("Kurulum başarısız oldu")
            self.log_text.append(f"[HATA] {msg}")
            QMessageBox.critical(self, "Kurulum Hatası", msg)

    def ac_meles_ince_ayar(self):
        cmd = find_ince_ayar_cmd()
        if not cmd:
            QMessageBox.information(
                self,
                "Bulunamadı",
                "Meles Karşılama İnce Ayar aracı (meles_ince_ayar.sh) bulunamadı.",
            )
            return
        try:
            proc = subprocess.Popen(cmd, start_new_session=True)
            # İnce Ayar kapandığında özeti otomatik yenile
            self._tweak_timer = QTimer(self)
            self._tweak_timer.setInterval(800)

            def _poll():
                if proc.poll() is not None:
                    self._tweak_timer.stop()
                    self._refresh_tweak_summary()

            self._tweak_timer.timeout.connect(_poll)
            self._tweak_timer.start()
        except Exception as exc:
            QMessageBox.warning(self, "Hata", f"Meles İnce Ayar açılamadı: {exc}")

    def ac_sistem_turu(self):
        cmd = find_tur_cmd()
        if not cmd:
            QMessageBox.information(self, "Bulunamadı", "Meles Sistem Turu bulunamadı.")
            return
        try:
            subprocess.Popen(cmd, start_new_session=True)
        except Exception as exc:
            QMessageBox.warning(self, "Hata", f"Sistem turu açılamadı: {exc}")

    def cancel_install(self):
        if self.install_running:
            return
        if self.boot_mode:
            self._request_boot_exit("desktop")
            return
        reply = QMessageBox.question(
            self,
            "Kurulumdan Çık",
            "Kurulum sihirbazından çıkmak istediğinize emin misiniz?",
            QMessageBox.Yes | QMessageBox.No,
            QMessageBox.No,
        )
        if reply == QMessageBox.Yes:
            self.close()

    def do_reboot(self):
        if self.boot_mode:
            self._request_boot_exit("reboot")
            return
        if not self._confirm_restart_or_shutdown(
            "reboot",
            "Yeniden Başlat",
            "Bilgisayarı şimdi yeniden başlatmak istediğinize emin misiniz?",
        ):
            return
        for cmd in (["systemctl", "reboot"], ["reboot"]):
            if shutil.which(cmd[0]):
                try:
                    subprocess.Popen(cmd)
                    return
                except OSError:
                    pass
        QMessageBox.warning(self, "Uyarı", "Sistem yeniden başlatma komutu yetki gerektirebilir.")

    def do_shutdown(self):
        if self.boot_mode:
            self._request_boot_exit("shutdown")
            return
        if not self._confirm_restart_or_shutdown(
            "shutdown",
            "Sistemi Kapat",
            "Bilgisayarı şimdi kapatmak istediğinize emin misiniz?",
        ):
            return
        for cmd in (["systemctl", "poweroff"], ["poweroff"]):
            if shutil.which(cmd[0]):
                try:
                    subprocess.Popen(cmd)
                    return
                except OSError:
                    pass
        QMessageBox.warning(self, "Uyarı", "Sistem kapatma komutu yetki gerektirebilir.")

    def _apply_boot_stylesheet(self):
        self.setStyleSheet(
            """
            QWidget#rootWidget {
                background-color: #000000;
                color: #f5f5f5;
                font-family: 'Inter', 'Segoe UI', sans-serif;
                font-size: 14px;
            }
            QFrame#bootTopBar {
                background-color: #000000;
                border-bottom: 1px solid #262626;
            }
            QLabel#bootBrandLabel {
                color: #f5f5f5;
                font-size: 13px;
                font-weight: 800;
                letter-spacing: 1.5px;
            }
            QLabel#bootClock {
                color: #e5e5e5;
                font-size: 14px;
                font-weight: 700;
                padding-left: 8px;
            }
            QPushButton#bootToolBtn {
                background-color: #0a0a0a;
                color: #e5e5e5;
                border: 1px solid #2e2e2e;
                border-radius: 8px;
                padding: 5px 9px;
                font-size: 12px;
                font-weight: 600;
            }
            QPushButton#bootToolBtn:hover {
                background-color: #171717;
                border-color: #a3a3a3;
                color: #ffffff;
            }
            QPushButton#bootDangerBtn {
                background-color: #120909;
                color: #e5c4c4;
                border: 1px solid #4a1f1f;
                border-radius: 8px;
                padding: 5px 9px;
                font-size: 12px;
                font-weight: 700;
            }
            QPushButton#bootDangerBtn:hover {
                background-color: #2a1010;
                border-color: #a3a3a3;
                color: #ffffff;
            }
            QComboBox#bootMiniCombo {
                background-color: #0a0a0a;
                border: 1px solid #2e2e2e;
                border-radius: 7px;
                padding: 4px 10px;
                font-size: 12px;
                color: #f5f5f5;
            }
            QFrame#sidebar {
                background-color: #030303;
                border-right: 1px solid #1f1f1f;
            }
            QLabel#sbBrand { color: #ffffff; font-size: 19px; font-weight: 900; letter-spacing: 1.5px; }
            QLabel#sbSub { color: #a3a3a3; font-size: 11px; font-weight: 700; }
            QLabel#fallbackLogo { color: #ffffff; font-size: 30px; font-weight: 900; }
            QPushButton#stepNavBtn {
                background-color: transparent;
                color: #8a8a8a;
                border: 1px solid transparent;
                border-left: 3px solid transparent;
                border-radius: 10px;
                text-align: left;
                padding: 9px 14px;
                font-weight: 600;
                font-size: 13.5px;
            }
            QPushButton#stepNavBtn:hover {
                background-color: #101010;
                color: #f5f5f5;
            }
            QPushButton#stepNavBtn[done="true"] {
                color: #c4c4c4;
            }
            QPushButton#stepNavBtn[active="true"] {
                background-color: #141414;
                color: #ffffff;
                border: 1px solid #3a3a3a;
                border-left: 4px solid #f5f5f5;
                font-weight: 800;
            }
            QFrame#envPillBox {
                background-color: #070707;
                border: 1px solid #1f1f1f;
                border-radius: 12px;
            }
            QLabel#envSub { color: #8a8a8a; font-size: 11px; }
            QFrame#topHeader {
                background-color: #030303;
                border-bottom: 1px solid #1f1f1f;
            }
            QLabel#stepBadge { color: #a3a3a3; font-size: 11px; font-weight: 800; letter-spacing: 2px; }
            QLabel#stepTitle { color: #ffffff; font-size: 25px; font-weight: 800; }
            QLabel#stepSubtitle { color: #a3a3a3; font-size: 13.5px; }
            QFrame#heroCard {
                background-color: #060606;
                border: 1px solid #2a2a2a;
                border-radius: 16px;
            }
            QLabel#heroTitle { color: #ffffff; font-size: 23px; font-weight: 800; }
            QFrame#cardBox {
                background-color: #060606;
                border: 1px solid #222222;
                border-radius: 14px;
            }
            QFrame#softwareRow {
                background-color: #0b0b0b;
                border: 1px solid #1f1f1f;
                border-radius: 9px;
            }
            QFrame#softwareRow:hover {
                background-color: #101010;
                border-color: #3a3a3a;
            }
            QLabel#softwareDesc { color: #a3a3a3; font-size: 11.5px; }
            QFrame#miniCard {
                background-color: #0b0b0b;
                border: 1px solid #262626;
                border-radius: 10px;
            }
            QFrame#selectCard {
                background-color: #060606;
                border: 1px solid #222222;
                border-radius: 14px;
            }
            QFrame#selectCard:hover {
                background-color: #101010;
                border-color: #3f3f3f;
            }
            QFrame#selectCard[selected="true"] {
                background-color: #121212;
                border: 2px solid #f5f5f5;
            }
            QFrame#warnBox {
                background-color: #100d08;
                border: 1px solid #5c4a1e;
                border-radius: 12px;
            }
            QLabel#sectionTitle { color: #ffffff; font-size: 15px; font-weight: 700; }
            QLabel#cardTitle { color: #ffffff; font-size: 16px; font-weight: 700; }
            QLabel#boldText { color: #f5f5f5; font-weight: 600; font-size: 12.5px; }
            QLabel#mutedText { color: #a3a3a3; font-size: 13px; }
            QLabel#reqText { color: #d4d4d4; font-size: 12px; font-weight: 600; }
            QFrame#btnBar {
                background-color: #030303;
                border-top: 1px solid #1f1f1f;
            }
            QPushButton#btnPrimary {
                background-color: #f5f5f5;
                color: #000000;
                border: 1px solid #f5f5f5;
                border-radius: 10px;
                padding: 11px 26px;
                font-weight: 800;
                font-size: 14px;
            }
            QPushButton#btnPrimary:hover { background-color: #ffffff; }
            QPushButton#btnPrimary:disabled { background-color: #171717; border-color: #2b2b2b; color: #666666; }
            QPushButton#btnSuccess {
                background-color: #d4d4d4;
                color: #000000;
                border: none;
                border-radius: 10px;
                padding: 11px 26px;
                font-weight: 800;
            }
            QPushButton#btnSuccess:hover { background-color: #f5f5f5; }
            QPushButton#btnGhost {
                background-color: #0a0a0a;
                color: #d4d4d4;
                border: 1px solid #2e2e2e;
                border-radius: 10px;
                padding: 10px 20px;
                font-weight: 600;
            }
            QPushButton#btnGhost:hover { background-color: #171717; color: #ffffff; border-color: #a3a3a3; }
            QPushButton#btnGhost:disabled { color: #555555; border-color: #1f1f1f; }
            QLineEdit, QComboBox {
                background-color: #0a0a0a;
                border: 1px solid #2e2e2e;
                border-radius: 9px;
                padding: 10px 14px;
                color: #f5f5f5;
            }
            QLineEdit:focus, QComboBox:focus { border: 1px solid #d4d4d4; }
            QComboBox QAbstractItemView {
                background-color: #0a0a0a;
                color: #f5f5f5;
                border: 1px solid #2e2e2e;
                selection-background-color: #e5e5e5;
                selection-color: #000000;
            }
            QTextEdit#logConsole {
                background-color: #000000;
                border: 1px solid #222222;
                border-radius: 12px;
                padding: 14px;
                color: #d4d4d4;
                font-family: 'JetBrains Mono', monospace;
                font-size: 12.5px;
            }
            QCheckBox { color: #d4d4d4; spacing: 10px; }
            QCheckBox::indicator {
                width: 19px; height: 19px;
                border: 1px solid #4a4a4a;
                border-radius: 5px;
                background-color: #0a0a0a;
            }
            QCheckBox::indicator:checked {
                background-color: #e5e5e5;
                border-color: #e5e5e5;
            }
            QProgressBar {
                background-color: #0a0a0a;
                border: 1px solid #2e2e2e;
                border-radius: 10px;
                text-align: center;
                color: #ffffff;
                font-weight: 800;
            }
            QProgressBar::chunk {
                background-color: #e5e5e5;
                border-radius: 9px;
            }
            QScrollArea { background-color: #000000; border: none; }
            QScrollArea > QWidget > QWidget { background-color: transparent; color: #f5f5f5; }
            QLabel { color: #d4d4d4; background-color: transparent; }
            QDialog, QMessageBox { background-color: #000000; color: #f5f5f5; }
            QMessageBox QLabel { color: #f5f5f5; }
            QComboBox QAbstractItemView {
                background-color: #0a0a0a;
                color: #f5f5f5;
                border: 1px solid #2e2e2e;
                selection-background-color: #e5e5e5;
                selection-color: #000000;
            }
            QScrollBar:vertical { background: #050505; width: 12px; margin: 0; border: none; }
            QScrollBar::handle:vertical { background: #3a3a3a; border-radius: 6px; min-height: 26px; }
            QScrollBar::handle:vertical:hover { background: #5a5a5a; }
            QScrollBar::add-line:vertical, QScrollBar::sub-line:vertical { height: 0; }
            QScrollBar:horizontal { background: #050505; height: 12px; margin: 0; border: none; }
            QScrollBar::handle:horizontal { background: #3a3a3a; border-radius: 6px; min-width: 26px; }
            QScrollBar::add-line:horizontal, QScrollBar::sub-line:horizontal { width: 0; }
            """
        )

    def _apply_stylesheet(self):
        self.setStyleSheet(
            """
            QWidget#rootWidget {
                background-color: #000000;
                color: #e5e5e5;
                font-family: 'Inter', 'Segoe UI', sans-serif;
                font-size: 13px;
            }
            QFrame#sidebar {
                background-color: #040404;
                border-right: 1px solid #1f1f1f;
            }
            QLabel#sbBrand { color: #ffffff; font-size: 17px; font-weight: 800; letter-spacing: 1px; }
            QLabel#sbSub { color: #a3a3a3; font-size: 11px; font-weight: 600; }
            QLabel#fallbackLogo { color: #ffffff; font-size: 28px; font-weight: 900; }
            QPushButton#stepNavBtn {
                background-color: transparent;
                color: #8a8a8a;
                border: 1px solid transparent;
                border-radius: 10px;
                text-align: left;
                padding: 8px 12px;
                font-weight: 600;
                font-size: 13px;
            }
            QPushButton#stepNavBtn:hover {
                background-color: #101010;
                color: #f5f5f5;
            }
            QPushButton#stepNavBtn[done="true"] {
                color: #c4c4c4;
            }
            QPushButton#stepNavBtn[active="true"] {
                background-color: #141414;
                color: #ffffff;
                border: 1px solid #3a3a3a;
                font-weight: 700;
            }
            QFrame#envPillBox {
                background-color: #080808;
                border: 1px solid #222222;
                border-radius: 10px;
            }
            QLabel#envSub { color: #737373; font-size: 11px; }
            QFrame#topHeader {
                background-color: #040404;
                border-bottom: 1px solid #1f1f1f;
            }
            QLabel#stepBadge { color: #a3a3a3; font-size: 11px; font-weight: 800; letter-spacing: 1.5px; }
            QLabel#stepTitle { color: #ffffff; font-size: 22px; font-weight: 800; }
            QLabel#stepSubtitle { color: #a3a3a3; font-size: 13px; }
            QFrame#heroCard {
                background-color: #060606;
                border: 1px solid #2a2a2a;
                border-radius: 14px;
            }
            QLabel#heroTitle { color: #ffffff; font-size: 21px; font-weight: 800; }
            QFrame#cardBox {
                background-color: #060606;
                border: 1px solid #222222;
                border-radius: 12px;
            }
            QFrame#miniCard {
                background-color: #0b0b0b;
                border: 1px solid #262626;
                border-radius: 9px;
            }
            QFrame#selectCard {
                background-color: #060606;
                border: 1px solid #222222;
                border-radius: 12px;
            }
            QFrame#selectCard:hover {
                background-color: #101010;
                border-color: #3f3f3f;
            }
            QFrame#selectCard[selected="true"] {
                background-color: #121212;
                border: 2px solid #f5f5f5;
            }
            QFrame#warnBox {
                background-color: #100d08;
                border: 1px solid #5c4a1e;
                border-radius: 10px;
            }
            QLabel#sectionTitle { color: #ffffff; font-size: 14px; font-weight: 700; }
            QLabel#cardTitle { color: #ffffff; font-size: 15px; font-weight: 700; }
            QLabel#boldText { color: #f5f5f5; font-weight: 600; font-size: 12px; }
            QLabel#mutedText { color: #a3a3a3; font-size: 12.5px; }
            QLabel#reqText { color: #d4d4d4; font-size: 11.5px; font-weight: 600; }
            QFrame#btnBar {
                background-color: #040404;
                border-top: 1px solid #1f1f1f;
            }
            QPushButton#btnPrimary {
                background-color: #f5f5f5;
                color: #000000;
                border: 1px solid #f5f5f5;
                border-radius: 9px;
                padding: 10px 22px;
                font-weight: 800;
                font-size: 13px;
            }
            QPushButton#btnPrimary:hover { background-color: #ffffff; }
            QPushButton#btnPrimary:disabled { background-color: #171717; border-color: #2b2b2b; color: #666666; }
            QPushButton#btnSuccess {
                background-color: #d4d4d4;
                color: #000000;
                border: none;
                border-radius: 9px;
                padding: 10px 22px;
                font-weight: 800;
            }
            QPushButton#btnSuccess:hover { background-color: #f5f5f5; }
            QPushButton#btnGhost {
                background-color: #0a0a0a;
                color: #d4d4d4;
                border: 1px solid #2e2e2e;
                border-radius: 9px;
                padding: 9px 18px;
                font-weight: 600;
            }
            QPushButton#btnGhost:hover { background-color: #171717; color: #ffffff; border-color: #a3a3a3; }
            QPushButton#btnGhost:disabled { color: #555555; border-color: #1f1f1f; }
            QLineEdit, QComboBox {
                background-color: #0a0a0a;
                border: 1px solid #2e2e2e;
                border-radius: 8px;
                padding: 9px 12px;
                color: #f5f5f5;
            }
            QLineEdit:focus, QComboBox:focus { border: 1px solid #d4d4d4; }
            QComboBox QAbstractItemView {
                background-color: #0a0a0a;
                color: #f5f5f5;
                border: 1px solid #2e2e2e;
                selection-background-color: #e5e5e5;
                selection-color: #000000;
            }
            QTextEdit#logConsole {
                background-color: #000000;
                border: 1px solid #222222;
                border-radius: 10px;
                padding: 12px;
                color: #d4d4d4;
                font-family: 'JetBrains Mono', monospace;
                font-size: 12px;
            }
            QCheckBox { color: #d4d4d4; spacing: 8px; }
            QCheckBox::indicator {
                width: 18px; height: 18px;
                border: 1px solid #4a4a4a;
                border-radius: 5px;
                background-color: #0a0a0a;
            }
            QCheckBox::indicator:checked {
                background-color: #e5e5e5;
                border-color: #e5e5e5;
            }
            QProgressBar {
                background-color: #0a0a0a;
                border: 1px solid #2e2e2e;
                border-radius: 10px;
                text-align: center;
                color: #ffffff;
                font-weight: 800;
            }
            QProgressBar::chunk {
                background-color: #e5e5e5;
                border-radius: 9px;
            }
            QScrollArea { background-color: #000000; border: none; }
            QScrollArea > QWidget > QWidget { background-color: transparent; color: #f5f5f5; }
            QLabel { color: #d4d4d4; background-color: transparent; }
            QDialog, QMessageBox { background-color: #000000; color: #f5f5f5; }
            QMessageBox QLabel { color: #f5f5f5; }
            QComboBox QAbstractItemView {
                background-color: #0a0a0a;
                color: #f5f5f5;
                border: 1px solid #2e2e2e;
                selection-background-color: #e5e5e5;
                selection-color: #000000;
            }
            QScrollBar:vertical { background: #050505; width: 12px; margin: 0; border: none; }
            QScrollBar::handle:vertical { background: #3a3a3a; border-radius: 6px; min-height: 26px; }
            QScrollBar::handle:vertical:hover { background: #5a5a5a; }
            QScrollBar::add-line:vertical, QScrollBar::sub-line:vertical { height: 0; }
            QScrollBar:horizontal { background: #050505; height: 12px; margin: 0; border: none; }
            QScrollBar::handle:horizontal { background: #3a3a3a; border-radius: 6px; min-width: 26px; }
            QScrollBar::add-line:horizontal, QScrollBar::sub-line:horizontal { width: 0; }
            """
        )


def main():
    app = QApplication(sys.argv)
    apply_dark_palette(app)
    app.setApplicationName(APP_NAME)
    win = MelesInstaller(boot_mode=BOOT_MODE)
    screen = app.primaryScreen()
    if BOOT_MODE:
        if screen is not None:
            win.setGeometry(screen.geometry())
        win.showFullScreen()
    else:
        if screen is not None:
            geo = screen.availableGeometry()
            w = min(1040, max(700, geo.width() - 60))
            h = min(680, max(480, geo.height() - 60))
            win.resize(w, h)
            win.move(geo.x() + (geo.width() - w) // 2, geo.y() + (geo.height() - h) // 2)
        win.show()
    win.raise_()
    win.activateWindow()
    sys.exit(app.exec_())


if __name__ == "__main__":
    main()
