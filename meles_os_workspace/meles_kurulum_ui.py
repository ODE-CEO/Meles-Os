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

if os.environ.get("QT_QPA_PLATFORM") not in ("offscreen", "minimal"):
    if os.environ.get("DISPLAY"):
        os.environ["QT_QPA_PLATFORM"] = "xcb"
    else:
        os.environ.setdefault("QT_QPA_PLATFORM", "xcb")
os.environ.setdefault("QT_XCB_GL_INTEGRATION", "none")
os.environ.setdefault("QT_STYLE_OVERRIDE", "Fusion")

from PyQt5.QtCore import Qt, QThread, pyqtSignal, QTimer, QDateTime
from PyQt5.QtGui import QIcon, QPixmap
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
    QStackedWidget,
    QTextEdit,
    QVBoxLayout,
    QWidget,
)

APP_NAME = "Meles OS Kurulum"
VERSION = "2026.12 Titanium"
SCRIPT_DIR = Path(__file__).resolve().parent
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
    for candidate in (
        "/run/live/medium/live/filesystem.squashfs",
        "/lib/live/mount/medium/live/filesystem.squashfs",
        "/run/live/rootfs/filesystem.squashfs",
    ):
        if os.path.isfile(candidate):
            return candidate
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
    ("sistem_turu", "Sistem Türü"),
    ("disk", "Disk Seçimi"),
    ("kullanici", "Kullanıcı & Bölge"),
    ("yazilim", "Yazılım Seçimi"),
    ("ozellestirme", "Özelleştirme"),
    ("ozet", "Kurulum Özeti"),
    ("kurulum", "Kurulum"),
    ("bitis", "Tamamlandı"),
]

SYSTEM_PROFILES = [
    {
        "id": "Masaüstü",
        "icon": "🖥️",
        "badge": "ÖNERİLEN",
        "color": "#38bdf8",
        "disk_req": "12 GB+",
        "ram_req": "2 GB+",
        "summary": "Günlük kullanım, ofis, internet ve multimedya için dengeli Meles OS GNOME masaüstü.",
        "includes": [
            "GNOME Titanium Masaüstü & ArcMenu / Dash-to-Panel",
            "Firefox ESR, VLC, Evince, Meles Merkez ve Paket Merkezi",
            "Timeshift Yedekleme, Telefon Bağlantısı (GSConnect) ve Windows Köprüsü",
        ],
        "recommended_sw": ["Ofis/LibreOffice", "İnternet/Firefox ESR", "Sistem/Timeshift"],
    },
    {
        "id": "Oyun İstasyonu",
        "icon": "🎮",
        "badge": "PERFORMANS",
        "color": "#f97316",
        "disk_req": "18 GB+",
        "ram_req": "4 GB+",
        "summary": "Steam, Lutris, Wine, MangoHud ve Vulkan performans optimizasyonlarıyla oyun odaklı sürüm.",
        "includes": [
            "Steam, Lutris, Wine + Winetricks ve i386 çoklu mimari desteği",
            "GameMode, MangoHud, GOverlay FPS/GPU göstergeleri",
            "MESA_GL_THREAD & RADV_PERFTEST oyun çekirdek/çevre iyileştirmeleri",
        ],
        "recommended_sw": [
            "Oyun/Steam",
            "Oyun/Lutris",
            "Oyun/Wine + Winetricks",
            "Oyun/GameMode & MangoHud",
            "İnternet/Firefox ESR",
        ],
    },
    {
        "id": "Geliştirici",
        "icon": "💻",
        "badge": "KODLAMA",
        "color": "#22c55e",
        "disk_req": "15 GB+",
        "ram_req": "4 GB+",
        "summary": "Yazılım geliştirme, derleme ve betik araçları hazır gelen profesyonel çalışma ortamı.",
        "includes": [
            "Geany IDE, Git, Build-Essential (GCC/G++), Python3 venv & pip",
            "Meld fark görüntüleyici, ShellCheck, Vim ve JetBrains Mono yazı tipi",
            "Meles Sistem Onarım ve hızlı terminal araçları",
        ],
        "recommended_sw": [
            "Kodlama/Geany & Git",
            "Kodlama/Build-Essential (GCC)",
            "Kodlama/Python Pip & Venv",
            "İnternet/Firefox ESR",
            "Sistem/Timeshift",
        ],
    },
    {
        "id": "Sunucu",
        "icon": "🗄️",
        "badge": "AĞ & SERVİS",
        "color": "#a855f7",
        "disk_req": "8 GB+",
        "ram_req": "1 GB+",
        "summary": "SSH, ağ yönetimi, terminal çoklayıcı ve güvenlik duvarı odaklı kararlı iş istasyonu.",
        "includes": [
            "OpenSSH Server, UFW Güvenlik Duvarı, Tmux, Curl ve Htop",
            "ZRAM bellek sıkıştırma ve EarlyOOM kararlılık koruması",
            "Hafif servis yapılandırması ve uzaktan yönetim hazır kurulumu",
        ],
        "recommended_sw": ["Kodlama/Geany & Git", "Sistem/GParted"],
    },
    {
        "id": "Minimal",
        "icon": "⚡",
        "badge": "HAFİF",
        "color": "#06b6d4",
        "disk_req": "8 GB+",
        "ram_req": "1 GB+",
        "summary": "Yalnızca çekirdek Meles OS sistemi ve temel araçlar; gereksiz hiçbir ek paket kurulmaz.",
        "includes": [
            "Temel Debian Bookworm + Meles Titanium masaüstü çekirdeği",
            "Ek ofis, oyun veya grafik paketleri kurulmaz — sonradan kendiniz seçersiniz",
            "Eski veya düşük RAM'li donanımlar için en hızlı başlangıç",
        ],
        "recommended_sw": [],
    },
]

SOFTWARE_CATALOG = [
    (
        "Ofis",
        "Belgeler, tablolar ve sunumlar",
        [
            ("LibreOffice", "libreoffice", "Writer, Calc, Impress Türkçe ofis paketi", True),
            ("OnlyOffice (Flathub)", "flatpak:org.onlyoffice.desktopeditors", "Modern DOCX/XLSX uyumlu ofis", False),
            ("Evince PDF", "evince", "Hızlı PDF ve belge görüntüleyici", True),
        ],
    ),
    (
        "Oyun",
        "Oyun mağazaları ve uyumluluk katmanları",
        [
            ("Steam", "steam-installer", "PC oyun platformu", False),
            ("Lutris", "lutris", "Evrensel oyun başlatıcı", False),
            ("Wine + Winetricks", "wine", "Windows uygulamaları ve oyunları için uyumluluk", False),
            ("GameMode & MangoHud", "gamemode", "FPS ve performans katmanı", False),
        ],
    ),
    (
        "Kodlama",
        "Geliştirme ortamları ve derleyiciler",
        [
            ("Geany & Git", "geany", "Hafif kod editörü ve sürüm kontrolü", False),
            ("Build-Essential (GCC)", "build-essential", "C/C++ derleme araç takımı", False),
            ("Python Pip & Venv", "python3-venv", "Python sanal ortam ve paket aracı", False),
            ("Vim & ShellCheck", "vim", "Terminal editörü ve kabuk betiği denetleyici", False),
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
            ("Firefox ESR", "firefox-esr", "Güvenli ve hızlı web tarayıcısı", True),
            ("Thunderbird", "thunderbird", "Masaüstü e-posta istemcisi", False),
            ("FileZilla", "filezilla", "FTP/SFTP dosya aktarım aracı", False),
        ],
    ),
    (
        "Sistem",
        "Yedekleme, disk ve temizlik araçları",
        [
            ("Timeshift", "timeshift", "Sistem anlık görüntü ve geri yükleme", True),
            ("GParted", "gparted", "Disk bölümleme yöneticisi", True),
            ("BleachBit", "bleachbit", "Sistem önbellek ve gereksiz dosya temizleyici", False),
        ],
    ),
]


class SelectableCard(QFrame):
    clicked = pyqtSignal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self.setCursor(Qt.PointingHandCursor)

    def mousePressEvent(self, event):
        if event.button() == Qt.LeftButton:
            self.clicked.emit()
        super().mousePressEvent(event)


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

        # Gerçek kurulum yalnızca Canlı ISO ortamında ve kullanıcı gerçek modu seçtiyse yapılır
        if live_squashfs and backend and not self.config.get("simulation_only", False):
            self._run_real_install(backend)
        else:
            self._run_simulation()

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

        self.log_line.emit(f"[MOTOR] Meles OS kurulumu başlatılıyor: {self.config['disk']}")
        try:
            proc = subprocess.Popen(
                cmd,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                bufsize=1,
            )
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
                    self.log_line.emit(line)
            rc = proc.wait()
            if rc == 0:
                self.progress.emit(100, "Kurulum başarıyla tamamlandı!")
                self.finished.emit(True, "Meles OS hedef diske başarıyla kuruldu.")
            else:
                self.finished.emit(False, f"Kurulum hata koduyla sonlandı (kod: {rc}). Günlüğü kontrol edin.")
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
            (20, f"Bölümleme planlanıyor: GPT + EFI (512 MB) + EXT4 (Sistem Türü: {self.config['sistem_turu']})"),
            (38, "Temel Meles OS sistem görüntüsü hazırlığı doğrulanıyor..."),
            (54, f"Kullanıcı hesabı yapılandırılıyor: {self.config['username']}@{self.config['hostname']}"),
            (68, f"Bölge & klavye ayarlanıyor: {self.config['timezone']} ({self.config['keymap']})"),
            (80, f"Seçilen paket listesi hazırlanıyor ({len(self.config['packages'])} paket)"),
            (92, "Meles İnce Ayar masaüstü tercihleri profil şablonuna aktarılıyor..."),
            (100, "Meles OS Kurulum önizleme simülasyonu başarıyla tamamlandı!"),
        ]
        self.log_line.emit("[BİLGİ] Canlı ISO SquashFS görüntüsü algılanmadığı için disk verilerinizi koruyan Önizleme Modu çalışıyor.")
        for pct, msg in phases:
            self.progress.emit(pct, msg)
            self.log_line.emit(f"[{pct:3d}%] {msg}")
            self.msleep(450)
        self.finished.emit(
            True,
            "Meles OS Kurulum doğrulaması tamamlandı! Gerçek disk kurulumu canlı Meles OS ISO oturumunda otomatik etkinleşir.",
        )


class MelesInstaller(QMainWindow):
    def __init__(self, boot_mode: bool = BOOT_MODE):
        super().__init__()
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
        self.disks = detect_disks()
        self.current_step = 0
        self.max_visited_step = 0
        self.install_running = False
        self.install_done = False

        self.selected_system_type = "Masaüstü"
        self.selected_disk = self.disks[0]["path"] if self.disks else "/dev/sda"
        self.profile_cards = {}
        self.disk_cards = {}
        self.sw_checks = {}
        self.sidebar_buttons = []
        self.tweak_labels = {}
        self._xrandr_output = None

        self._init_ui()
        if self.boot_mode:
            self._apply_boot_stylesheet()
        else:
            self._apply_stylesheet()
        self._select_system_type("Masaüstü", apply_defaults=True)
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
        sb_layout.setContentsMargins(18, 22, 18, 18)
        sb_layout.setSpacing(8)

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
            btn.setMinimumHeight(42 if self.boot_mode else 40)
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
            mode_color = "#38bdf8"
        elif self.env["live_squashfs"]:
            mode_str = "Canlı ISO Kurulum Modu"
            mode_color = "#22c55e"
        else:
            mode_str = "Önizleme Modu"
            mode_color = "#f59e0b"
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
        self.header_badge = QLabel("ADIM 1 / 9")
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
        bl.setContentsMargins(18, 6, 18, 6)
        bl.setSpacing(10)

        badge = QLabel("⚡  MELES OS BAŞLANGIÇ KURULUMU")
        badge.setObjectName("bootBrandLabel")
        bl.addWidget(badge)

        net_lbl = QLabel("● Çevrimiçi" if self.env["online"] else "○ Çevrimdışı")
        net_lbl.setStyleSheet(
            f"color: {'#4ade80' if self.env['online'] else '#94a3b8'}; font-size: 12px; font-weight: 700;"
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
            ("🌐 Ağ / Wi-Fi", "wifi"),
            ("🔧 Sürücüler", "driver"),
            ("💾 GParted", "gparted"),
            (">_ Terminal", "terminal"),
        ):
            tbtn = QPushButton(label)
            tbtn.setObjectName("bootToolBtn")
            tbtn.setCursor(Qt.PointingHandCursor)
            tbtn.clicked.connect(lambda _=False, t=tool: self._launch_boot_tool(t))
            bl.addWidget(tbtn)

        desk_btn = QPushButton("🖥 Masaüstüne Geç")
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
                ["python3", "/usr/local/bin/meles_surucu_merkezi.py"],
                ["/usr/local/bin/meles-surucu-merkezi"],
            ],
            "gparted": [["gparted"], ["pkexec", "gparted"]],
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
        if QMessageBox.question(
            self,
            "Meles OS Kurulum",
            prompts.get(action, "Devam etmek istiyor musunuz?"),
            QMessageBox.Yes | QMessageBox.No,
            QMessageBox.No,
        ) != QMessageBox.Yes:
            return
        self._perform_boot_exit(action)

    def _perform_boot_exit(self, action: str):
        if self.boot_mode:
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
        ht = QLabel("Meles OS 2026.12 Titanium")
        ht.setObjectName("heroTitle")
        hd = QLabel(
            "Meles OS'i bilgisayarınıza kalıcı olarak kurmak için adımları takip edin. "
            "Sistem türünü seçebilir, diskinizi hazırlayabilir, yazılımlarınızı belirleyebilir ve "
            "masaüstü tercihlerinizi yeni sisteme aktarabilirsiniz."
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
            dot.setStyleSheet(f"color: {'#22c55e' if ok else '#f59e0b'}; font-weight: 800;")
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

            card.clicked.connect(lambda pid=prof["id"]: self._select_system_type(pid, apply_defaults=True))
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

    def _select_system_type(self, pid: str, apply_defaults: bool = False):
        self.selected_system_type = pid
        prof = next((p for p in SYSTEM_PROFILES if p["id"] == pid), SYSTEM_PROFILES[0])
        for card_id, card in self.profile_cards.items():
            card.setProperty("selected", card_id == pid)
            card.style().unpolish(card)
            card.style().polish(card)

        if hasattr(self, "profile_detail_title"):
            self.profile_detail_title.setText(f"{prof['icon']}  {prof['id']} Profili — Dahil Edilen Bileşenler")
            self.profile_detail_body.setText("\n".join(f"•  {item}" for item in prof["includes"]))

        if apply_defaults and self.sw_checks:
            recommended = set(prof["recommended_sw"])
            for sw_key, cb in self.sw_checks.items():
                cb.setChecked(sw_key in recommended)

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
        if not self.env["live_squashfs"]:
            self.partition_mode_cb.setCurrentIndex(1)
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
        wtxt.setStyleSheet("color: #fcd34d; font-size: 12px;")
        wl.addWidget(wtxt)
        layout.addWidget(warn)
        layout.addStretch(1)

    def _refresh_disk_cards(self):
        while self.disk_cards_container.count():
            item = self.disk_cards_container.takeAt(0)
            if item.widget():
                item.widget().deleteLater()
        self.disk_cards.clear()
        self.disks = detect_disks()

        items = self.disks or [
            {
                "path": "/dev/sda",
                "name": "sda",
                "size_str": "Test Disk",
                "model": "Fiziksel disk bulunamadı (Test Önizleme)",
                "tran": "SANAL",
                "removable": False,
            }
        ]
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
                "background: #132238; color: #38bdf8; border: 1px solid #1e3a5f; "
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
            "Kullanıcı Hesabı ve Bölge",
            "Oturum açma bilgilerinizi, bilgisayar adını, saat dilimini ve klavyeyi belirleyin",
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

        self.timezone_cb = QComboBox()
        self.timezone_cb.addItems(["Europe/Istanbul", "UTC", "Europe/Berlin", "Europe/London", "America/New_York"])
        self.keymap_cb = QComboBox()
        self.keymap_cb.addItems(["tr", "us", "de"])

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
        grid.addWidget(QLabel("Saat Dilimi:"), 5, 0)
        grid.addWidget(self.timezone_cb, 5, 1)
        grid.addWidget(QLabel("Klavye Düzeni:"), 6, 0)
        grid.addWidget(self.keymap_cb, 6, 1)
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
            self.pw_status_lbl.setStyleSheet("color: #f87171; font-size: 12px;")
            self.pw_status_lbl.setText("✗  Girilen şifreler birbiriyle eşleşmiyor.")
        elif len(p1) < 4:
            self.pw_status_lbl.setStyleSheet("color: #fbbf24; font-size: 12px;")
            self.pw_status_lbl.setText("!  Şifre eşleşiyor ancak en az 4 karakter önerilir.")
        else:
            self.pw_status_lbl.setStyleSheet("color: #4ade80; font-size: 12px;")
            self.pw_status_lbl.setText("✓  Şifre geçerli ve eşleşiyor.")

    def build_yazilim(self, layout):
        self.step_meta["yazilim"] = (
            "Ek Yazılım Seçimi",
            "Seçtiğiniz sistem türüne ek olarak kurulmasını istediğiniz uygulamaları işaretleyin",
        )

        grid = QGridLayout()
        grid.setSpacing(12)
        for idx, (cat_name, cat_sub, items) in enumerate(SOFTWARE_CATALOG):
            card = QFrame()
            card.setObjectName("cardBox")
            cl = QVBoxLayout(card)
            cl.setContentsMargins(18, 14, 18, 14)
            cl.setSpacing(8)

            ct = QLabel(cat_name)
            ct.setObjectName("sectionTitle")
            cs = QLabel(cat_sub)
            cs.setObjectName("mutedText")
            cl.addWidget(ct)
            cl.addWidget(cs)

            for app_name, pkg_name, app_desc, default_on in items:
                cb = QCheckBox(f"{app_name}  ({pkg_name})")
                cb.setToolTip(app_desc)
                cb.setChecked(default_on)
                self.sw_checks[f"{cat_name}/{app_name}"] = cb
                cb.setProperty("pkg_name", pkg_name)
                cl.addWidget(cb)

            cl.addStretch(1)
            grid.addWidget(card, idx // 2, idx % 2)
        layout.addLayout(grid)
        layout.addStretch(1)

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
                    f"Sistem Türü: {self.selected_system_type}",
                    f"Kurulum Motoru: Meles OS Kurulum Motoru ({self.desktop_env})",
                    f"Çalışma Modu: {'Önizleme Modu' if sim_only else 'Gerçek Canlı ISO Kurulumu'}",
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
            "Bilgisayarınızı yeniden başlatarak yeni Meles OS sisteminize giriş yapabilirsiniz."
        )
        self.finish_desc.setObjectName("mutedText")
        self.finish_desc.setAlignment(Qt.AlignCenter)
        self.finish_desc.setWordWrap(True)
        cl.addWidget(self.finish_title)
        cl.addWidget(self.finish_desc)

        btn_row = QHBoxLayout()
        btn_row.setSpacing(14)
        btn_row.addStretch(1)
        btn_reboot = QPushButton("↻  Şimdi Yeniden Başlat")
        btn_reboot.setObjectName("btnSuccess")
        btn_reboot.setMinimumHeight(44)
        btn_reboot.setCursor(Qt.PointingHandCursor)
        btn_reboot.clicked.connect(self.do_reboot)

        btn_exit = QPushButton("Canlı Masaüstüne Geç" if self.boot_mode else "Masaüstüne Dön")
        btn_exit.setObjectName("btnGhost")
        btn_exit.setMinimumHeight(44)
        btn_exit.setCursor(Qt.PointingHandCursor)
        btn_exit.clicked.connect(lambda: self._perform_boot_exit("desktop") if self.boot_mode else self.close())
        btn_row.addWidget(btn_reboot)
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
        if not self._validate_current_step():
            return
        if self.current_step < len(STEPS) - 1:
            self.show_step(self.current_step + 1)

    def start_kurulum(self):
        self.install_running = True
        self.install_done = False
        self.log_text.clear()
        self.progress_bar.setValue(0)
        self.btn_back.setEnabled(False)
        self.btn_cancel.setEnabled(False)
        self.btn_next.setEnabled(False)

        pkgs = [
            cb.property("pkg_name")
            for cb in self.sw_checks.values()
            if cb.isChecked() and cb.property("pkg_name")
        ]
        sim_only = (self.partition_mode_cb.currentIndex() == 1) or (not self.env["live_squashfs"])

        cfg = {
            "live_squashfs": self.env["live_squashfs"],
            "simulation_only": sim_only,
            "disk": self.selected_disk,
            "username": self.kullanici_input.text().strip() or "meles",
            "password": self.sifre_input.text() or "meles",
            "hostname": self.hostname_input.text().strip() or "meles-pc",
            "autologin": self.autologin_cb.isChecked(),
            "sistem_turu": self.selected_system_type,
            "packages": pkgs,
            "install_drivers": self.driver_cb.isChecked(),
            "timezone": self.timezone_cb.currentText(),
            "keymap": self.keymap_cb.currentText(),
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

    def on_finished(self, ok: bool, msg: str):
        self.install_running = False
        self.btn_cancel.setEnabled(True)
        if ok:
            self.install_done = True
            self.progress_bar.setValue(100)
            self.status_label.setText("Tamamlandı!")
            self.log_text.append(f"[BAŞARILI] {msg}")
            self.finish_desc.setText(msg)
            self.show_step(len(STEPS) - 1)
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
        reply = QMessageBox.question(
            self,
            "Yeniden Başlat",
            "Bilgisayarı şimdi yeniden başlatmak istediğinize emin misiniz?",
            QMessageBox.Yes | QMessageBox.No,
            QMessageBox.No,
        )
        if reply == QMessageBox.Yes:
            for cmd in (["systemctl", "reboot"], ["reboot"]):
                if shutil.which(cmd[0]):
                    try:
                        subprocess.Popen(cmd)
                        return
                    except OSError:
                        pass
            QMessageBox.warning(self, "Uyarı", "Sistem yeniden başlatma komutu yetki gerektirebilir.")

    def _apply_boot_stylesheet(self):
        self.setStyleSheet(
            """
            QWidget#rootWidget {
                background-color: #030508;
                color: #f1f5f9;
                font-family: 'Inter', 'Segoe UI', sans-serif;
                font-size: 14px;
            }
            QFrame#bootTopBar {
                background-color: #050811;
                border-bottom: 1px solid #1e3a5f;
            }
            QLabel#bootBrandLabel {
                color: #38bdf8;
                font-size: 13px;
                font-weight: 800;
                letter-spacing: 1.5px;
            }
            QLabel#bootClock {
                color: #e2e8f0;
                font-size: 14px;
                font-weight: 700;
                padding-left: 8px;
            }
            QPushButton#bootToolBtn {
                background-color: #0c1424;
                color: #e2e8f0;
                border: 1px solid #1e3252;
                border-radius: 8px;
                padding: 6px 12px;
                font-size: 12px;
                font-weight: 600;
            }
            QPushButton#bootToolBtn:hover {
                background-color: #13223b;
                border-color: #38bdf8;
                color: #ffffff;
            }
            QPushButton#bootDangerBtn {
                background-color: #280f18;
                color: #fecdd3;
                border: 1px solid #881337;
                border-radius: 8px;
                padding: 6px 12px;
                font-size: 12px;
                font-weight: 700;
            }
            QPushButton#bootDangerBtn:hover {
                background-color: #9f1239;
                color: #ffffff;
            }
            QComboBox#bootMiniCombo {
                background-color: #0c1424;
                border: 1px solid #1e3252;
                border-radius: 7px;
                padding: 4px 10px;
                font-size: 12px;
                color: #f8fafc;
            }
            QFrame#sidebar {
                background-color: #060a13;
                border-right: 1px solid #16233b;
            }
            QLabel#sbBrand { color: #ffffff; font-size: 19px; font-weight: 900; letter-spacing: 1.5px; }
            QLabel#sbSub { color: #38bdf8; font-size: 11px; font-weight: 700; }
            QLabel#fallbackLogo { color: #38bdf8; font-size: 30px; font-weight: 900; }
            QPushButton#stepNavBtn {
                background-color: transparent;
                color: #7e8da3;
                border: 1px solid transparent;
                border-left: 3px solid transparent;
                border-radius: 10px;
                text-align: left;
                padding: 9px 14px;
                font-weight: 600;
                font-size: 13.5px;
            }
            QPushButton#stepNavBtn:hover {
                background-color: #0d1628;
                color: #f1f5f9;
            }
            QPushButton#stepNavBtn[done="true"] {
                color: #7dd3fc;
            }
            QPushButton#stepNavBtn[active="true"] {
                background-color: #0d1e38;
                color: #ffffff;
                border: 1px solid #1e3a5f;
                border-left: 4px solid #38bdf8;
                font-weight: 800;
            }
            QFrame#envPillBox {
                background-color: #080e1c;
                border: 1px solid #16233b;
                border-radius: 12px;
            }
            QLabel#envSub { color: #7c8da6; font-size: 11px; }
            QFrame#topHeader {
                background-color: #060a13;
                border-bottom: 1px solid #16233b;
            }
            QLabel#stepBadge { color: #38bdf8; font-size: 11px; font-weight: 800; letter-spacing: 2px; }
            QLabel#stepTitle { color: #ffffff; font-size: 25px; font-weight: 800; }
            QLabel#stepSubtitle { color: #94a3b8; font-size: 13.5px; }
            QFrame#heroCard {
                background-color: #080f1e;
                border: 1px solid #1d4ed8;
                border-radius: 16px;
            }
            QLabel#heroTitle { color: #ffffff; font-size: 23px; font-weight: 800; }
            QFrame#cardBox {
                background-color: #080d18;
                border: 1px solid #18253d;
                border-radius: 14px;
            }
            QFrame#miniCard {
                background-color: #0c1424;
                border: 1px solid #1e2d48;
                border-radius: 10px;
            }
            QFrame#selectCard {
                background-color: #080d18;
                border: 1px solid #18253d;
                border-radius: 14px;
            }
            QFrame#selectCard:hover {
                background-color: #0d1628;
                border-color: #2b4470;
            }
            QFrame#selectCard[selected="true"] {
                background-color: #0c1d36;
                border: 2px solid #38bdf8;
            }
            QFrame#warnBox {
                background-color: #241908;
                border: 1px solid #b45309;
                border-radius: 12px;
            }
            QLabel#sectionTitle { color: #f8fafc; font-size: 15px; font-weight: 700; }
            QLabel#cardTitle { color: #ffffff; font-size: 16px; font-weight: 700; }
            QLabel#boldText { color: #f1f5f9; font-weight: 600; font-size: 12.5px; }
            QLabel#mutedText { color: #94a3b8; font-size: 13px; }
            QLabel#reqText { color: #7dd3fc; font-size: 12px; font-weight: 600; }
            QFrame#btnBar {
                background-color: #060a13;
                border-top: 1px solid #16233b;
            }
            QPushButton#btnPrimary {
                background-color: #38bdf8;
                color: #030712;
                border: none;
                border-radius: 10px;
                padding: 11px 26px;
                font-weight: 800;
                font-size: 14px;
            }
            QPushButton#btnPrimary:hover { background-color: #7dd3fc; }
            QPushButton#btnPrimary:disabled { background-color: #162032; color: #64748b; }
            QPushButton#btnSuccess {
                background-color: #22c55e;
                color: #041209;
                border: none;
                border-radius: 10px;
                padding: 11px 26px;
                font-weight: 800;
            }
            QPushButton#btnSuccess:hover { background-color: #4ade80; }
            QPushButton#btnGhost {
                background-color: #0c1424;
                color: #cbd5e1;
                border: 1px solid #1f304d;
                border-radius: 10px;
                padding: 10px 20px;
                font-weight: 600;
            }
            QPushButton#btnGhost:hover { background-color: #13223b; color: #ffffff; border-color: #38bdf8; }
            QPushButton#btnGhost:disabled { color: #475569; border-color: #162032; }
            QLineEdit, QComboBox {
                background-color: #0c1424;
                border: 1px solid #1f304d;
                border-radius: 9px;
                padding: 10px 14px;
                color: #f8fafc;
            }
            QLineEdit:focus, QComboBox:focus { border: 1px solid #38bdf8; }
            QComboBox QAbstractItemView {
                background-color: #0c1424;
                color: #f8fafc;
                border: 1px solid #1f304d;
                selection-background-color: #38bdf8;
                selection-color: #030712;
            }
            QTextEdit#logConsole {
                background-color: #020408;
                border: 1px solid #16233b;
                border-radius: 12px;
                padding: 14px;
                color: #7dd3fc;
                font-family: 'JetBrains Mono', monospace;
                font-size: 12.5px;
            }
            QCheckBox { color: #cbd5e1; spacing: 10px; }
            QCheckBox::indicator {
                width: 19px; height: 19px;
                border: 1px solid #475569;
                border-radius: 5px;
                background-color: #0c1424;
            }
            QCheckBox::indicator:checked {
                background-color: #38bdf8;
                border-color: #38bdf8;
            }
            QProgressBar {
                background-color: #0c1424;
                border: 1px solid #1f304d;
                border-radius: 10px;
                text-align: center;
                color: #ffffff;
                font-weight: 800;
            }
            QProgressBar::chunk {
                background-color: #38bdf8;
                border-radius: 9px;
            }
            QScrollArea { background-color: transparent; }
            """
        )

    def _apply_stylesheet(self):
        self.setStyleSheet(
            """
            QWidget#rootWidget {
                background-color: #090d14;
                color: #e2e8f0;
                font-family: 'Inter', 'Segoe UI', sans-serif;
                font-size: 13px;
            }
            QFrame#sidebar {
                background-color: #0b101b;
                border-right: 1px solid #1e293b;
            }
            QLabel#sbBrand { color: #ffffff; font-size: 17px; font-weight: 800; letter-spacing: 1px; }
            QLabel#sbSub { color: #38bdf8; font-size: 11px; font-weight: 600; }
            QLabel#fallbackLogo { color: #38bdf8; font-size: 28px; font-weight: 900; }
            QPushButton#stepNavBtn {
                background-color: transparent;
                color: #94a3b8;
                border: 1px solid transparent;
                border-radius: 10px;
                text-align: left;
                padding: 8px 12px;
                font-weight: 600;
                font-size: 13px;
            }
            QPushButton#stepNavBtn:hover {
                background-color: #131c2e;
                color: #f1f5f9;
            }
            QPushButton#stepNavBtn[done="true"] {
                color: #7dd3fc;
            }
            QPushButton#stepNavBtn[active="true"] {
                background-color: #132238;
                color: #ffffff;
                border: 1px solid #38bdf8;
                font-weight: 700;
            }
            QFrame#envPillBox {
                background-color: #101726;
                border: 1px solid #1e293b;
                border-radius: 10px;
            }
            QLabel#envSub { color: #64748b; font-size: 11px; }
            QFrame#topHeader {
                background-color: #0c121e;
                border-bottom: 1px solid #1e293b;
            }
            QLabel#stepBadge { color: #38bdf8; font-size: 11px; font-weight: 800; letter-spacing: 1.5px; }
            QLabel#stepTitle { color: #ffffff; font-size: 22px; font-weight: 800; }
            QLabel#stepSubtitle { color: #94a3b8; font-size: 13px; }
            QFrame#heroCard {
                background-color: #0f1726;
                border: 1px solid #1e3a5f;
                border-radius: 14px;
            }
            QLabel#heroTitle { color: #ffffff; font-size: 21px; font-weight: 800; }
            QFrame#cardBox {
                background-color: #0f1522;
                border: 1px solid #1e293b;
                border-radius: 12px;
            }
            QFrame#miniCard {
                background-color: #141c2c;
                border: 1px solid #243044;
                border-radius: 9px;
            }
            QFrame#selectCard {
                background-color: #0f1522;
                border: 1px solid #1e293b;
                border-radius: 12px;
            }
            QFrame#selectCard:hover {
                background-color: #141d2e;
                border-color: #334155;
            }
            QFrame#selectCard[selected="true"] {
                background-color: #122036;
                border: 2px solid #38bdf8;
            }
            QFrame#warnBox {
                background-color: #261e0c;
                border: 1px solid #92400e;
                border-radius: 10px;
            }
            QLabel#sectionTitle { color: #f8fafc; font-size: 14px; font-weight: 700; }
            QLabel#cardTitle { color: #ffffff; font-size: 15px; font-weight: 700; }
            QLabel#boldText { color: #f1f5f9; font-weight: 600; font-size: 12px; }
            QLabel#mutedText { color: #94a3b8; font-size: 12.5px; }
            QLabel#reqText { color: #7dd3fc; font-size: 11.5px; font-weight: 600; }
            QFrame#btnBar {
                background-color: #0c121e;
                border-top: 1px solid #1e293b;
            }
            QPushButton#btnPrimary {
                background-color: #38bdf8;
                color: #06101c;
                border: none;
                border-radius: 9px;
                padding: 10px 22px;
                font-weight: 800;
                font-size: 13px;
            }
            QPushButton#btnPrimary:hover { background-color: #7dd3fc; }
            QPushButton#btnPrimary:disabled { background-color: #1e293b; color: #64748b; }
            QPushButton#btnSuccess {
                background-color: #22c55e;
                color: #041209;
                border: none;
                border-radius: 9px;
                padding: 10px 22px;
                font-weight: 800;
            }
            QPushButton#btnSuccess:hover { background-color: #4ade80; }
            QPushButton#btnGhost {
                background-color: #131b29;
                color: #cbd5e1;
                border: 1px solid #283548;
                border-radius: 9px;
                padding: 9px 18px;
                font-weight: 600;
            }
            QPushButton#btnGhost:hover { background-color: #1e293b; color: #ffffff; border-color: #38bdf8; }
            QPushButton#btnGhost:disabled { color: #475569; border-color: #1e293b; }
            QLineEdit, QComboBox {
                background-color: #131b29;
                border: 1px solid #2a374b;
                border-radius: 8px;
                padding: 9px 12px;
                color: #f8fafc;
            }
            QLineEdit:focus, QComboBox:focus { border: 1px solid #38bdf8; }
            QComboBox QAbstractItemView {
                background-color: #131b29;
                color: #f8fafc;
                border: 1px solid #2a374b;
                selection-background-color: #38bdf8;
                selection-color: #06101c;
            }
            QTextEdit#logConsole {
                background-color: #06090f;
                border: 1px solid #1e293b;
                border-radius: 10px;
                padding: 12px;
                color: #7dd3fc;
                font-family: 'JetBrains Mono', monospace;
                font-size: 12px;
            }
            QCheckBox { color: #cbd5e1; spacing: 8px; }
            QCheckBox::indicator {
                width: 18px; height: 18px;
                border: 1px solid #475569;
                border-radius: 5px;
                background-color: #131b29;
            }
            QCheckBox::indicator:checked {
                background-color: #38bdf8;
                border-color: #38bdf8;
            }
            QProgressBar {
                background-color: #131b29;
                border: 1px solid #283548;
                border-radius: 10px;
                text-align: center;
                color: #ffffff;
                font-weight: 800;
            }
            QProgressBar::chunk {
                background-color: #38bdf8;
                border-radius: 9px;
            }
            QScrollArea { background-color: transparent; }
            """
        )


def main():
    app = QApplication(sys.argv)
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
