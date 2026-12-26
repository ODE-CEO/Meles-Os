#!/usr/bin/env python3
# -*- coding: utf-8 -*-
# ==============================================================================
# MELES OS - SÜRÜCÜ KURMA MERKEZİ
# Donanımı (GPU, Wi-Fi/LAN, Ses, Bluetooth, CPU Mikro Kodu) tarar,
# aktif çekirdek sürücülerini ve kurulum durumunu gösterir, tek tıkla kurar.
# ==============================================================================

import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

if os.environ.get("QT_QPA_PLATFORM") not in ("offscreen", "minimal"):
    if os.environ.get("DISPLAY"):
        os.environ["QT_QPA_PLATFORM"] = "xcb"
    else:
        os.environ.setdefault("QT_QPA_PLATFORM", "xcb")
os.environ.setdefault("QT_XCB_GL_INTEGRATION", "none")
os.environ.setdefault("QT_STYLE_OVERRIDE", "Fusion")

from PyQt5.QtCore import QProcess, Qt
from PyQt5.QtGui import QColor, QIcon, QPalette, QPixmap, QTextCursor
from PyQt5.QtWidgets import (
    QApplication,
    QFrame,
    QHBoxLayout,
    QLabel,
    QMainWindow,
    QMessageBox,
    QPlainTextEdit,
    QProgressBar,
    QPushButton,
    QScrollArea,
    QVBoxLayout,
    QWidget,
)


SCRIPT_DIR = Path(globals().get("__file__", sys.argv[0] if sys.argv else "/usr/local/bin/meles_surucu_merkezi.py")).resolve().parent



def apply_dark_palette(app=None):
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


def find_logo_path() -> str:
    for candidate in (
        Path("/usr/share/icons/meleslogo.png"),
        SCRIPT_DIR / "meleslogo.png",
        Path("/home/yagiz/meles_os_workspace/meleslogo.png"),
    ):
        if candidate.is_file():
            return str(candidate)
    return ""


def find_backend_tool() -> str:
    for candidate in (
        Path("/usr/local/bin/meles-sistem-araci.sh"),
        SCRIPT_DIR / "meles-sistem-araci.sh",
        Path("/home/yagiz/meles_os_workspace/meles-sistem-araci.sh"),
    ):
        if candidate.is_file():
            return str(candidate)
    return ""


def get_installed_packages() -> set:
    installed = set()
    try:
        res = subprocess.run(
            ["dpkg-query", "-W", "-f=${Package}\t${db:Status-Status}\n"],
            capture_output=True,
            text=True,
            timeout=5,
        )
        if res.returncode == 0:
            for line in res.stdout.splitlines():
                parts = line.split("\t")
                if len(parts) == 2 and parts[1].strip() == "installed":
                    installed.add(parts[0].strip())
    except Exception:
        pass
    return installed


def parse_lspci_devices():
    """Parse lspci -nnk blocks into dicts with class, description, driver."""
    devices = []
    try:
        res = subprocess.run(
            ["lspci", "-nnk"],
            capture_output=True,
            text=True,
            timeout=5,
        )
        if res.returncode != 0:
            return devices
        current = None
        for line in res.stdout.splitlines():
            if not line.startswith((" ", "\t")) and line.strip():
                if current:
                    devices.append(current)
                current = {"header": line.strip(), "driver": "Yok / Varsayılan", "modules": ""}
            elif current is not None:
                stripped = line.strip()
                if stripped.startswith("Kernel driver in use:"):
                    current["driver"] = stripped.split(":", 1)[1].strip()
                elif stripped.startswith("Kernel modules:"):
                    current["modules"] = stripped.split(":", 1)[1].strip()
        if current:
            devices.append(current)
    except Exception:
        pass
    return devices


def detect_lsusb_lines():
    try:
        res = subprocess.run(["lsusb"], capture_output=True, text=True, timeout=4)
        if res.returncode == 0:
            return [line.strip() for line in res.stdout.splitlines() if line.strip()]
    except Exception:
        pass
    return []


def detect_cpu_vendor():
    try:
        text = Path("/proc/cpuinfo").read_text(encoding="utf-8", errors="ignore")
        if "GenuineIntel" in text:
            return "intel"
        if "AuthenticAMD" in text:
            return "amd"
    except Exception:
        pass
    return "unknown"


def scan_driver_items():
    installed = get_installed_packages()
    pci_devices = parse_lspci_devices()
    usb_lines = detect_lsusb_lines()
    cpu_vendor = detect_cpu_vendor()

    items = []

    # 1. Ekran Kartı (GPU)
    gpu_devs = [
        d for d in pci_devices
        if any(k in d["header"].lower() for k in ("vga", "3d controller", "display controller"))
    ]
    if gpu_devs:
        gpu_names = "\n".join(f"• {d['header']}  (Aktif sürücü: {d['driver']})" for d in gpu_devs)
        gpu_text = " ".join(d["header"] for d in gpu_devs).lower()
        gpu_pkgs = []
        gpu_desc = "Ekran kartı ve Vulkan/OpenGL hızlandırma sürücüleri."
        if "nvidia" in gpu_text or "10de:" in gpu_text:
            gpu_pkgs = ["nvidia-driver", "nvidia-settings", "firmware-misc-nonfree", "mesa-vulkan-drivers", "vulkan-tools"]
            gpu_desc = "NVIDIA sahipli ekran kartı sürücüsü, ayar paneli ve Vulkan desteği."
        elif "amd" in gpu_text or "ati" in gpu_text or "1002:" in gpu_text:
            gpu_pkgs = ["firmware-amd-graphics", "xserver-xorg-video-amdgpu", "mesa-vulkan-drivers", "vulkan-tools"]
            gpu_desc = "AMD Radeon açık kaynak AMDGPU sürücüsü, firmware ve Vulkan desteği."
        elif "intel" in gpu_text or "8086:" in gpu_text:
            gpu_pkgs = ["xserver-xorg-video-intel", "intel-media-va-driver", "mesa-vulkan-drivers", "vulkan-tools"]
            gpu_desc = "Intel HD/Iris/Arc grafik hızlandırma, VA-API video ve Vulkan sürücüsü."
        elif any(v in gpu_text for v in ("vmware", "virtualbox", "qxl", "virtio", "bochs", "15ad:", "80ee:", "1b36:")):
            gpu_pkgs = ["mesa-vulkan-drivers", "mesa-utils"]
            gpu_desc = "Sanal makine ekran bağdaştırıcısı için Mesa grafik araçları."
        else:
            gpu_pkgs = ["firmware-misc-nonfree", "mesa-vulkan-drivers"]
        items.append({
            "id": "gpu",
            "icon": "🎮",
            "title": "Ekran Kartı Sürücüsü (GPU)",
            "devices": gpu_names,
            "description": gpu_desc,
            "packages": gpu_pkgs,
            "recommended": True,
        })

    # 2. Ağ ve Wi-Fi Kartları
    net_devs = [
        d for d in pci_devices
        if any(k in d["header"].lower() for k in ("network controller", "ethernet controller", "wireless"))
    ]
    net_usb = [
        u for u in usb_lines
        if any(k in u.lower() for k in ("wireless", "wi-fi", "wifi", "wlan", "802.11", "realtek", "atheros", "ralink", "mediatek"))
    ]
    net_text = (" ".join(d["header"] for d in net_devs) + " " + " ".join(net_usb)).lower()
    net_pkgs = []
    if "intel" in net_text or "8086:" in net_text:
        net_pkgs.append("firmware-iwlwifi")
    if "realtek" in net_text or "10ec:" in net_text or "0bda:" in net_text:
        net_pkgs.append("firmware-realtek")
    if "atheros" in net_text or "qualcomm" in net_text or "168c:" in net_text or "0cf3:" in net_text:
        net_pkgs.append("firmware-atheros")
    if "broadcom" in net_text or "14e4:" in net_text:
        net_pkgs.extend(["firmware-brcm80211", "broadcom-sta-dkms", "linux-headers-amd64"])
    if not net_pkgs:
        net_pkgs = ["firmware-iwlwifi", "firmware-realtek", "firmware-misc-nonfree"]
    net_lines = [f"• {d['header']}  (Aktif sürücü: {d['driver']})" for d in net_devs]
    net_lines.extend(f"• USB: {u}" for u in net_usb)
    items.append({
        "id": "network",
        "icon": "📶",
        "title": "Wi-Fi ve Ağ Kartı Sürücüleri",
        "devices": "\n".join(net_lines) if net_lines else "• Genel Ethernet / Kablosuz ağ aygıtı profili",
        "description": "Kablosuz ağ (Wi-Fi) ve kablolu Ethernet yongaları için gerekli çekirdek firmware paketleri.",
        "packages": list(dict.fromkeys(net_pkgs)),
        "recommended": True,
    })

    # 3. Ses ve Bluetooth
    audio_devs = [
        d for d in pci_devices
        if any(k in d["header"].lower() for k in ("audio", "multimedia"))
    ]
    bt_usb = [u for u in usb_lines if "bluetooth" in u.lower()]
    audio_lines = [f"• {d['header']}  (Aktif sürücü: {d['driver']})" for d in audio_devs]
    audio_lines.extend(f"• USB: {u}" for u in bt_usb)
    items.append({
        "id": "audio_bt",
        "icon": "🔊",
        "title": "Ses ve Bluetooth Donanımı",
        "devices": "\n".join(audio_lines) if audio_lines else "• Standart ses ve Bluetooth alt sistemi",
        "description": "Modern Intel/AMD SOF ses yongaları ve Bluetooth adaptörleri için firmware ve araçlar.",
        "packages": ["firmware-sof-signed", "bluez", "bluez-firmware", "pavucontrol"],
        "recommended": True,
    })

    # 4. İşlemci Mikro Kodu & Platform Firmware
    if cpu_vendor == "intel":
        cpu_desc = "Intel işlemci güvenlik ve kararlılık mikro kod güncellemeleri ile Linux firmware."
        cpu_label = "• Intel (GenuineIntel) işlemci algılandı"
        cpu_pkgs = ["intel-microcode", "firmware-linux", "firmware-misc-nonfree"]
    elif cpu_vendor == "amd":
        cpu_desc = "AMD işlemci güvenlik ve kararlılık mikro kod güncellemeleri ile Linux firmware."
        cpu_label = "• AMD (AuthenticAMD) işlemci algılandı"
        cpu_pkgs = ["amd64-microcode", "firmware-linux", "firmware-misc-nonfree"]
    else:
        cpu_desc = "Genel platform ve Linux çekirdek firmware paketleri."
        cpu_label = "• x86_64 İşlemci"
        cpu_pkgs = ["firmware-linux", "firmware-misc-nonfree"]
    items.append({
        "id": "cpu_fw",
        "icon": "🧠",
        "title": "İşlemci Mikro Kodu & Sistem Firmware",
        "devices": cpu_label,
        "description": cpu_desc,
        "packages": cpu_pkgs,
        "recommended": True,
    })

    # 5. Yazıcı & Tarayıcı (İsteğe Bağlı)
    items.append({
        "id": "printers",
        "icon": "🖨️",
        "title": "Yazıcı ve Tarayıcı Sürücüleri (İsteğe Bağlı)",
        "devices": "• CUPS Yazdırma Servisi ve Evrensel Sürücü Paketi",
        "description": "HP, Canon, Epson, Brother ve ağ yazıcıları için otomatik tanıma ve yazdırma sürücüleri.",
        "packages": ["cups", "printer-driver-all", "system-config-printer"],
        "recommended": False,
    })

    for item in items:
        missing = [p for p in item["packages"] if p not in installed]
        item["missing"] = missing
        item["all_installed"] = len(missing) == 0

    return items


class MelesDriverCenter(QMainWindow):
    def __init__(self):
        super().__init__()
        apply_dark_palette()
        self.setWindowTitle("Meles Sürücü Kurma Merkezi")
        self.setMinimumSize(860, 620)
        self.resize(1000, 720)
        self.logo_path = find_logo_path()
        if self.logo_path:
            self.setWindowIcon(QIcon(self.logo_path))

        self.process = None
        self.driver_items = []
        self.install_buttons = []

        self._init_ui()
        self._apply_stylesheet()
        self.refresh_hardware()

    def _init_ui(self):
        root = QWidget()
        root.setObjectName("surface")
        self.setCentralWidget(root)
        layout = QVBoxLayout(root)
        layout.setContentsMargins(26, 22, 26, 22)
        layout.setSpacing(14)

        # Üst Başlık
        header = QFrame()
        header.setObjectName("headerCard")
        hl = QHBoxLayout(header)
        hl.setContentsMargins(20, 16, 20, 16)
        hl.setSpacing(16)

        logo_lbl = QLabel()
        if self.logo_path:
            logo_lbl.setPixmap(
                QPixmap(self.logo_path).scaled(54, 54, Qt.KeepAspectRatio, Qt.SmoothTransformation)
            )
        else:
            logo_lbl.setText("M")
            logo_lbl.setObjectName("fallbackLogo")
        hl.addWidget(logo_lbl)

        title_col = QVBoxLayout()
        title_col.setSpacing(3)
        title = QLabel("MELES SÜRÜCÜ KURMA MERKEZİ")
        title.setObjectName("heading")
        subtitle = QLabel(
            "Donanımınızı otomatik tarar; ekran kartı, Wi-Fi/ağ, ses, Bluetooth ve işlemci sürücülerini tek tıkla kurar."
        )
        subtitle.setObjectName("muted")
        subtitle.setWordWrap(True)
        title_col.addWidget(title)
        title_col.addWidget(subtitle)
        hl.addLayout(title_col, 1)

        self.scan_btn = QPushButton("↻  Donanımı Tara")
        self.scan_btn.setCursor(Qt.PointingHandCursor)
        self.scan_btn.clicked.connect(self.refresh_hardware)

        self.install_all_btn = QPushButton("⚡  Önerilen Tüm Sürücüleri Kur")
        self.install_all_btn.setObjectName("primaryButton")
        self.install_all_btn.setCursor(Qt.PointingHandCursor)
        self.install_all_btn.clicked.connect(self.install_all_recommended)

        hl.addWidget(self.scan_btn)
        hl.addWidget(self.install_all_btn)
        layout.addWidget(header)

        # Donanım Kartları Kaydırma Alanı
        scroll = QScrollArea()
        scroll.setWidgetResizable(True)
        scroll.setFrameShape(QFrame.NoFrame)
        self.cards_host = QWidget()
        self.cards_layout = QVBoxLayout(self.cards_host)
        self.cards_layout.setContentsMargins(0, 0, 6, 0)
        self.cards_layout.setSpacing(12)
        scroll.setWidget(self.cards_host)
        layout.addWidget(scroll, 1)

        # Alt İlerleme ve Çıktı Paneli
        self.progress = QProgressBar()
        self.progress.setRange(0, 0)
        self.progress.hide()
        layout.addWidget(self.progress)

        self.log = QPlainTextEdit()
        self.log.setReadOnly(True)
        self.log.setMaximumHeight(145)
        self.log.setPlaceholderText("Sürücü kurulum çıktıları ve sistem durumu burada görünür...")
        layout.addWidget(self.log)

        footer = QHBoxLayout()
        self.status = QLabel("Hazır.")
        self.status.setObjectName("muted")
        self.reboot_btn = QPushButton("↻  Sistemi Yeniden Başlat")
        self.reboot_btn.setCursor(Qt.PointingHandCursor)
        self.reboot_btn.clicked.connect(self.reboot_system)
        footer.addWidget(self.status, 1)
        footer.addWidget(self.reboot_btn)
        layout.addLayout(footer)

    def _clear_cards(self):
        self.install_buttons.clear()
        while self.cards_layout.count():
            item = self.cards_layout.takeAt(0)
            if item.widget():
                item.widget().deleteLater()

    def refresh_hardware(self):
        if self.process is not None:
            return
        self._clear_cards()
        self.driver_items = scan_driver_items()

        missing_recommended = 0
        for item in self.driver_items:
            if item["recommended"] and item["missing"]:
                missing_recommended += len(item["missing"])

            card = QFrame()
            card.setObjectName("driverCard")
            cl = QVBoxLayout(card)
            cl.setContentsMargins(18, 14, 18, 14)
            cl.setSpacing(8)

            top = QHBoxLayout()
            title_lbl = QLabel(f"{item['icon']}  {item['title']}")
            title_lbl.setObjectName("cardHeading")

            if item["all_installed"]:
                badge = QLabel("✓  Kurulu ve Hazır")
                badge.setObjectName("badgeOk")
            else:
                badge = QLabel(f"⬇  {len(item['missing'])} paket kurulabilir")
                badge.setObjectName("badgePending")

            top.addWidget(title_lbl)
            top.addStretch(1)
            top.addWidget(badge)
            cl.addLayout(top)

            dev_lbl = QLabel(item["devices"])
            dev_lbl.setObjectName("deviceInfo")
            dev_lbl.setWordWrap(True)
            cl.addWidget(dev_lbl)

            desc_lbl = QLabel(item["description"])
            desc_lbl.setObjectName("muted")
            desc_lbl.setWordWrap(True)
            cl.addWidget(desc_lbl)

            bottom = QHBoxLayout()
            pkg_lbl = QLabel("Paketler: " + ", ".join(item["packages"]))
            pkg_lbl.setObjectName("pkgText")
            pkg_lbl.setWordWrap(True)

            btn = QPushButton("Yeniden Kur / Doğrula" if item["all_installed"] else "Sürücüyü Kur")
            if not item["all_installed"]:
                btn.setObjectName("accentButton")
            btn.setCursor(Qt.PointingHandCursor)
            pkgs_to_install = item["missing"] if item["missing"] else item["packages"]
            btn.clicked.connect(
                lambda _=False, p=pkgs_to_install, t=item["title"]: self.install_packages(p, t)
            )
            self.install_buttons.append(btn)

            bottom.addWidget(pkg_lbl, 1)
            bottom.addWidget(btn)
            cl.addLayout(bottom)

            self.cards_layout.addWidget(card)

        self.cards_layout.addStretch(1)
        if missing_recommended > 0:
            self.status.setText(f"Donanım tarandı. Önerilen {missing_recommended} eksik sürücü paketi bulundu.")
        else:
            self.status.setText("Donanım tarandı. Önerilen tüm temel sürücüler kurulu görünüyor.")

    def install_all_recommended(self):
        pkgs = []
        for item in self.driver_items:
            if item["recommended"]:
                for p in item["missing"] or item["packages"]:
                    if p not in pkgs:
                        pkgs.append(p)
        if not pkgs:
            QMessageBox.information(self, "Bilgi", "Kurulacak önerilen sürücü paketi bulunamadı.")
            return
        self.install_packages(pkgs, "Önerilen Tüm Donanım Sürücüleri")

    def install_packages(self, packages, label):
        if self.process is not None:
            return
        valid_pkgs = [p for p in packages if re.match(r"^[a-z0-9][a-z0-9+.-]+$", p)]
        if not valid_pkgs:
            return
        backend = find_backend_tool()
        if not backend:
            QMessageBox.warning(self, "Hata", "Yönetici sürücü kurulum betiği (meles-sistem-araci.sh) bulunamadı.")
            return

        if QMessageBox.question(
            self,
            "Sürücü Kurulumu Onayı",
            f"<b>{label}</b> için şu paketler Debian depolarından kurulacak:\n\n"
            + ", ".join(valid_pkgs)
            + "\n\nDevam edilsin mi?",
            QMessageBox.Yes | QMessageBox.No,
            QMessageBox.No,
        ) != QMessageBox.Yes:
            return

        self.log.clear()
        self.log.appendPlainText(f"[BAŞLATILDI] {label}: {' '.join(valid_pkgs)}")
        self.status.setText("Yönetici onayı ve paket kurulumu yürütülüyor...")
        self._set_busy(True)

        self.process = QProcess(self)
        self.process.readyReadStandardOutput.connect(self._read_output)
        self.process.readyReadStandardError.connect(self._read_output)
        self.process.finished.connect(self._finish_install)
        self.process.errorOccurred.connect(self._error_install)

        cmd_args = [backend, "install-driver-packages", *valid_pkgs]
        if os.geteuid() == 0:
            self.process.start(cmd_args[0], cmd_args[1:])
        elif shutil.which("pkexec"):
            self.process.start("pkexec", cmd_args)
        else:
            self.process.start("sudo", cmd_args)

    def _read_output(self):
        if self.process is None:
            return
        out = bytes(self.process.readAllStandardOutput()).decode(errors="replace")
        err = bytes(self.process.readAllStandardError()).decode(errors="replace")
        text = out + err
        if text:
            self.log.moveCursor(QTextCursor.End)
            self.log.insertPlainText(text)

    def _finish_install(self, exit_code, _status):
        self._read_output()
        self.process = None
        self._set_busy(False)
        if exit_code == 0:
            self.status.setText("Sürücü kurulumu başarıyla tamamlandı. Değişiklikler için yeniden başlatmanız önerilir.")
            self.refresh_hardware()
            if QMessageBox.question(
                self,
                "Kurulum Tamamlandı",
                "Sürücüler kuruldu. Değişikliklerin etkinleşmesi için bilgisayarı şimdi yeniden başlatmak ister misiniz?",
                QMessageBox.Yes | QMessageBox.No,
                QMessageBox.No,
            ) == QMessageBox.Yes:
                self.reboot_system()
        else:
            self.status.setText(f"Sürücü kurulumu başarısız oldu (kod {exit_code}). İnternet bağlantısını ve çıktıyı kontrol edin.")

    def _error_install(self, _err):
        if self.process is None:
            return
        msg = self.process.errorString()
        self.process = None
        self._set_busy(False)
        self.status.setText(f"İşlem başlatılamadı: {msg}")

    def _set_busy(self, busy: bool):
        self.progress.setVisible(busy)
        self.scan_btn.setEnabled(not busy)
        self.install_all_btn.setEnabled(not busy)
        for btn in self.install_buttons:
            btn.setEnabled(not busy)

    def reboot_system(self):
        if QMessageBox.question(
            self,
            "Yeniden Başlat",
            "Sistemi şimdi yeniden başlatmak istiyor musunuz?",
            QMessageBox.Yes | QMessageBox.No,
            QMessageBox.No,
        ) == QMessageBox.Yes:
            subprocess.Popen(["systemctl", "reboot"])

    def _apply_stylesheet(self):
        self.setStyleSheet(
            """
            QWidget#surface {
                background-color: #090d14;
                color: #e2e8f0;
                font-family: 'Inter', 'Noto Sans', sans-serif;
                font-size: 13px;
            }
            QFrame#headerCard {
                background-color: #0d1422;
                border: 1px solid #1e3a5f;
                border-radius: 14px;
            }
            QFrame#driverCard {
                background-color: #0f1624;
                border: 1px solid #1e293b;
                border-radius: 13px;
            }
            QLabel#heading { color: #ffffff; font-size: 20px; font-weight: 800; letter-spacing: 1.5px; }
            QLabel#cardHeading { color: #ffffff; font-size: 15px; font-weight: 700; }
            QLabel#fallbackLogo { color: #38bdf8; font-size: 28px; font-weight: 900; }
            QLabel#muted { color: #94a3b8; font-size: 12px; }
            QLabel#deviceInfo { color: #cbd5e1; font-size: 12.5px; font-weight: 600; }
            QLabel#pkgText { color: #7dd3fc; font-size: 11.5px; }
            QLabel#badgeOk {
                background-color: #052e16;
                color: #4ade80;
                border: 1px solid #166534;
                border-radius: 8px;
                padding: 4px 10px;
                font-size: 11px;
                font-weight: 700;
            }
            QLabel#badgePending {
                background-color: #0c2340;
                color: #38bdf8;
                border: 1px solid #0284c7;
                border-radius: 8px;
                padding: 4px 10px;
                font-size: 11px;
                font-weight: 700;
            }
            QPushButton {
                background-color: #162032;
                color: #f1f5f9;
                border: 1px solid #2a3a54;
                border-radius: 9px;
                padding: 9px 15px;
                font-weight: 600;
            }
            QPushButton:hover { background-color: #1f2d45; border-color: #38bdf8; }
            QPushButton:disabled { color: #64748b; border-color: #1e293b; }
            QPushButton#primaryButton, QPushButton#accentButton {
                background-color: #38bdf8;
                color: #04101d;
                border: none;
                font-weight: 800;
            }
            QPushButton#primaryButton:hover, QPushButton#accentButton:hover { background-color: #7dd3fc; }
            QPlainTextEdit {
                background-color: #05080f;
                color: #7dd3fc;
                border: 1px solid #1e293b;
                border-radius: 10px;
                padding: 10px;
                font-family: 'JetBrains Mono', monospace;
                font-size: 11.5px;
            }
            QProgressBar {
                max-height: 6px;
                border: none;
                border-radius: 3px;
                background-color: #131b29;
            }
            QProgressBar::chunk { background-color: #38bdf8; border-radius: 3px; }
            QScrollArea { background-color: #090d14; border: none; }
            QScrollArea > QWidget > QWidget { background-color: #090d14; color: #e2e8f0; }
            QLabel { color: #e2e8f0; background-color: transparent; }
            QDialog, QMessageBox { background-color: #080c12; color: #f5f5f5; }
            QMessageBox QLabel { color: #f5f5f5; }
            """
        )


if __name__ == "__main__":
    app = QApplication(sys.argv)
    apply_dark_palette(app)
    win = MelesDriverCenter()
    win.show()
    sys.exit(app.exec_())
