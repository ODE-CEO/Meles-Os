#!/usr/bin/env python3
"""Meles Merkez - Meles OS uygulama başlatıcı ve arama merkezi."""
import configparser
import importlib.util
import os
import re
import shlex
import shutil
import subprocess
import sys
import unicodedata
from pathlib import Path

from PyQt5.QtCore import Qt, QSize, QRectF
from PyQt5.QtGui import (
    QBrush,
    QColor,
    QFont,
    QIcon,
    QPainter,
    QPalette,
    QPen,
    QPixmap,
)
from PyQt5.QtWidgets import (
    QApplication,
    QComboBox,
    QHBoxLayout,
    QLabel,
    QListWidget,
    QListWidgetItem,
    QMainWindow,
    QMessageBox,
    QLineEdit,
    QPushButton,
    QStyle,
    QVBoxLayout,
    QWidget,
)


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


APPLICATIONS_DIRS = (
    Path("/usr/share/applications"),
    Path("/usr/local/share/applications"),
    Path("/var/lib/flatpak/exports/share/applications"),
    Path.home() / ".local/share/applications",
    Path.home() / ".local/share/flatpak/exports/share/applications",
)

CATEGORY_FILTERS = (
    "Tümü",
    "Meles Uygulamaları",
    "Ayarlar ve Seçenekler",
    "Oyun",
    "Ofis ve Öğrenci",
    "Yazılım Geliştirme",
    "İnternet",
    "Medya ve Grafik",
    "Siber Güvenlik",
    "Başlangıç ve Rehber",
    "Sistem ve Güncellemeler",
    "Diğer Uygulamalar",
)

DESKTOP_CATEGORIES = {
    "Meles_Merkez.desktop": "Meles Uygulamaları",
    "Meles_Ayarlar.desktop": "Meles Uygulamaları",
    "Meles_Kisisel_Klasor.desktop": "Meles Uygulamaları",
    "Kurtarma_Menusu_Test.desktop": "Sistem ve Güncellemeler",
    "Meles_Surucu_Merkezi.desktop": "Meles Uygulamaları",
    "Meles_Kontrol_Merkezi.desktop": "Meles Uygulamaları",
    "steam.desktop": "Oyun",
    "net.lutris.Lutris.desktop": "Oyun",
    "Meles_Ilk_Acilis.desktop": "Başlangıç ve Rehber",
    "Meles_Guncelleme_Merkezi.desktop": "Sistem ve Güncellemeler",
    "Meles_Paket_Guncelleme.desktop": "Sistem ve Güncellemeler",
    "Meles_Paket_Yukleyici.desktop": "Sistem ve Güncellemeler",
    "Meles_Yedekleme.desktop": "Sistem ve Güncellemeler",
    "Meles_Telefon_Baglantisi.desktop": "Sistem ve Güncellemeler",
    "Meles_Sistem_Onarim.desktop": "Sistem ve Güncellemeler",
    "Meles_Tasking.desktop": "Sistem ve Güncellemeler",
    "Meles_Ekran_Alintisi.desktop": "Sistem ve Güncellemeler",
    "Meles_Arac_Kutusu.desktop": "Sistem ve Güncellemeler",
    "Meles_USB_Yazici.desktop": "Meles Uygulamaları",
    "Meles_Flutbox_Panel.desktop": "Sistem ve Güncellemeler",
    "Meles_Ince_Ayar.desktop": "Meles Uygulamaları",
    "Meles_Sistem_Turu.desktop": "Başlangıç ve Rehber",
    "Firefox.desktop": "Ofis ve Öğrenci",
    "firefox-esr.desktop": "Ofis ve Öğrenci",
    "libreoffice-startcenter.desktop": "Ofis ve Öğrenci",
    "libreoffice-writer.desktop": "Ofis ve Öğrenci",
    "libreoffice-calc.desktop": "Ofis ve Öğrenci",
    "libreoffice-impress.desktop": "Ofis ve Öğrenci",
    "org.gnome.Evince.desktop": "Ofis ve Öğrenci",
    "thunderbird.desktop": "Ofis ve Öğrenci",
    "org.mozilla.Thunderbird.desktop": "Ofis ve Öğrenci",
    "filezilla.desktop": "Ofis ve Öğrenci",
    "org.onlyoffice.desktopeditors.desktop": "Ofis ve Öğrenci",
    "geany.desktop": "Yazılım Geliştirme",
    "org.gnome.Terminal.desktop": "Yazılım Geliştirme",
    "org.wireshark.Wireshark.desktop": "Siber Güvenlik",
    "wireshark.desktop": "Siber Güvenlik",
    "org.keepassxc.KeePassXC.desktop": "Siber Güvenlik",
    "keepassxc.desktop": "Siber Güvenlik",
    "ettercap.desktop": "Siber Güvenlik",
    "timeshift.desktop": "Sistem ve Güncellemeler",
    "timeshift-gtk.desktop": "Sistem ve Güncellemeler",
    "gparted.desktop": "Sistem ve Güncellemeler",
    "bleachbit.desktop": "Sistem ve Güncellemeler",
}

# Meles uygulamaları için garantili, tutarlı renkli rozet görünümü.
# Tema simgeleri eksik veya bozuk placeholder döndürdüğünde de arayüz düzgün kalır.
MELES_APP_BADGES = {
    "Meles_Merkez": ("M", "#38bdf8"),
    "Meles_Kisisel_Klasor": ("K", "#0ea5e9"),
    "Meles_Surucu_Merkezi": ("S", "#f59e0b"),
    "Meles_Surucu_Kurucu": ("S", "#f59e0b"),
    "Meles_Yedekleme": ("Y", "#10b981"),
    "Meles_Telefon_Baglantisi": ("T", "#22c55e"),
    "Meles_Ilk_Acilis": ("B", "#8b5cf6"),
    "Meles_Guncelleme_Merkezi": ("G", "#34d399"),
    "Meles_Paket_Guncelleme": ("P", "#818cf8"),
    "Meles_Paket_Yukleyici": ("P", "#60a5fa"),
    "Meles_Hizli_Yukleyici": ("H", "#60a5fa"),
    "Meles_Kontrol_Merkezi": ("K", "#06b6d4"),
    "Meles_Sistem_Onarim": ("O", "#fb923c"),
    "Meles_Tasking": ("!", "#ef4444"),
    "Meles_Ekran_Alintisi": ("E", "#ec4899"),
    "Meles_Karsilama": ("M", "#38bdf8"),
    "Meles_Gelismis_Ayarlar": ("A", "#94a3b8"),
    "Meles_Ayarlar": ("A", "#38bdf8"),
    "Meles_Cihaz_Baglanti_Merkezi": ("B", "#2dd4bf"),
    "Meles_Browser": ("B", "#fb7185"),
    "Kurtarma_Menusu_Test": ("R", "#c084fc"),
    "Meles_Ince_Ayar": ("I", "#38bdf8"),
    "Meles_Sistem_Turu": ("T", "#818cf8"),
    "Meles_Turbo": ("T", "#facc15"),
    "meles-exe-runner": ("E", "#f97316"),
    "Meles_Arac_Kutusu": ("A", "#10b981"),
    "Meles_Flutbox_Panel": ("F", "#38bdf8"),
    "Meles_USB_Yazici": ("U", "#f97316"),
}

CATEGORY_COLORS = {
    "Ayarlar ve Seçenekler": "#38bdf8",
    "Oyun": "#f97316",
    "Ofis ve Öğrenci": "#3b82f6",
    "Yazılım Geliştirme": "#8b5cf6",
    "İnternet": "#22d3ee",
    "Medya ve Grafik": "#f472b6",
    "Siber Güvenlik": "#ef4444",
    "Başlangıç ve Rehber": "#8b5cf6",
    "Sistem ve Güncellemeler": "#0ea5e9",
    "Diğer Uygulamalar": "#94a3b8",
}

# Diğer masaüstü uygulamalarını .desktop Categories alanından kategoriye eşle.
DESKTOP_CATEGORY_MAP = {
    "Game": "Oyun",
    "Office": "Ofis ve Öğrenci",
    "Education": "Ofis ve Öğrenci",
    "Science": "Ofis ve Öğrenci",
    "Math": "Ofis ve Öğrenci",
    "Development": "Yazılım Geliştirme",
    "IDE": "Yazılım Geliştirme",
    "Security": "Siber Güvenlik",
    "Network": "İnternet",
    "Internet": "İnternet",
    "AudioVideo": "Medya ve Grafik",
    "Audio": "Medya ve Grafik",
    "Video": "Medya ve Grafik",
    "Graphics": "Medya ve Grafik",
    "Photography": "Medya ve Grafik",
    "Settings": "Sistem ve Güncellemeler",
    "System": "Sistem ve Güncellemeler",
    "Utility": "Sistem ve Güncellemeler",
    "PackageManager": "Sistem ve Güncellemeler",
}
DESKTOP_CATEGORY_PRIORITY = (
    "Oyun",
    "Siber Güvenlik",
    "Yazılım Geliştirme",
    "Ofis ve Öğrenci",
    "İnternet",
    "Medya ve Grafik",
    "Sistem ve Güncellemeler",
)

# Meles araçları tercih sırası (en çok kullanılan önce, listedeki en üstte)
APP_ORDER = {
    "Meles_Ayarlar": -1,
    "Meles_Kisisel_Klasor": 0,
    "Meles_Surucu_Merkezi": 1,
    "Meles_Surucu_Kurucu": 1,
    "Meles_Yedekleme": 2,
    "Meles_Telefon_Baglantisi": 3,
    "Meles_Cihaz_Baglanti_Merkezi": 3,
    "Meles_Ilk_Acilis": 4,
    "Meles_Karsilama": 4,
    "Meles_Guncelleme_Merkezi": 5,
    "Meles_Paket_Guncelleme": 6,
    "Kurtarma_Menusu_Test": 7,
    "Meles_Arac_Kutusu": 8,
    "Meles_Flutbox_Panel": 9,
    "Meles_USB_Yazici": 10,
}

# Menüde tek kanonik giriş kuralı: Meles Ayarlar bu araçların tümünü kartları
# üzerinden açar. Eski kurulumlardan kalan .desktop kopyaları da Meles Merkez'de
# gösterilmez; böylece aynı araç iki-üç kez listelenmez.
HIDDEN_DESKTOP_IDS = frozenset({
    "Meles_Ayarlar.desktop",  # sanal 'Meles Ayarlar' girişi kullanılır
    "Meles_Gelismis_Ayarlar.desktop",
    "Meles_Ince_Ayar.desktop",
    "Meles_Kontrol_Merkezi.desktop",
    "Meles_Arac_Kutusu.desktop",
    "Meles_Flutbox_Panel.desktop",
    "Kurtarma_Menusu_Test.desktop",
    "Meles_Paket_Guncelleme.desktop",
    "Meles_Paket_Yukleyici.desktop",
})

# Meles Ayarlar kartlarından, menüde zaten kendi .desktop girişi bulunan bir
# uygulamayla birebir örtüşenleri atla (her uygulama/araç tek kez görünür).
DUPLICATE_SETTING_IDS = frozenset({
    "uygulamalar_merkez",     # Meles Merkez'in kendisi
    "guncelleme_meles",       # Meles Güncelleme Merkezi
    "sistem_guncelleme",      # Meles Güncelleme Merkezi (Güncellemeler kartı)
    "guvenlik_guncelleme",    # Meles Güncelleme Merkezi (Güvenlik Güncellemeleri)
    "sistem_donanim",         # Meles Sürücü Kurma Merkezi / Kontrol Merkezi
    "gelismis_tur",           # Meles Sistem Turu
    "bluetooth_telefon",      # Telefon Bağlantısı
    "kisisel_ekran_alintisi", # Hızlı Ekran Alıntısı
    "sistem_yedek",           # Meles Yedekleme
    "depolama_yedek",         # Meles Yedekleme
    "sistem_onarim",          # Meles Sistem Onarımı
    "guncelleme_onarim",      # Meles Sistem Onarımı
    "oyun_turbo",             # Meles Turbo
    "guc_turbo",              # Meles Turbo
    "depolama_usb",           # Meles USB Yazıcı
})


def normalize_search(text):
    """Türkçe karakter ve büyük/küçük harf farkını aramada eşitle."""
    text = str(text or "")
    text = text.replace("İ", "i").replace("I", "i").replace("ı", "i")
    text = text.replace("Ğ", "g").replace("ğ", "g")
    text = text.replace("Ü", "u").replace("ü", "u")
    text = text.replace("Ş", "s").replace("ş", "s")
    text = text.replace("Ö", "o").replace("ö", "o")
    text = text.replace("Ç", "c").replace("ç", "c")
    text = unicodedata.normalize("NFKD", text)
    text = text.encode("ascii", "ignore").decode("ascii")
    return text.casefold()


def action_signature(groups):
    """Meles Ayarlar kartlarının aksiyon adaylarından tekilleştirme imzası."""
    signature = []
    for group in groups or []:
        if isinstance(group, str):
            group = [group]
        tokens = set()
        for key in group or []:
            low = str(key or "").strip().lower()
            if not low:
                continue
            tokens.add(low)
            tokens.add(os.path.basename(low))
        if tokens:
            signature.append(tuple(sorted(tokens)))
    return tuple(signature)


SCRIPT_DIR = Path(__file__).resolve().parent


def _load_setting_catalog():
    """Meles Ayarlar uygulamasındaki tüm ayar/seçenek kartlarını yükler."""
    candidates = [
        SCRIPT_DIR / "meles_ayarlar.py",
        SCRIPT_DIR.parent / "meles_ayarlar.py",
        Path("/usr/local/bin/meles_ayarlar.py"),
    ]
    import json

    existing = []
    seen = set()
    for candidate in candidates:
        try:
            key = str(candidate.resolve())
        except OSError:
            key = str(candidate)
        if key in seen:
            continue
        seen.add(key)
        if not candidate.is_file():
            continue
        existing.append(candidate)
        try:
            with candidate.open("rb") as handle:
                head = handle.read(4)
            if head == b"\x7fELF":
                continue
            spec = importlib.util.spec_from_file_location("meles_ayarlar", candidate)
            if spec is None or spec.loader is None:
                continue
            module = importlib.util.module_from_spec(spec)
            spec.loader.exec_module(module)
            catalog = getattr(module, "SETTING_CATALOG", None)
            if catalog:
                return list(catalog)
        except Exception:
            continue
    # Derlenmiş (ELF) kurulumlarda katalogu komut satırından JSON olarak al.
    for candidate in existing:
        try:
            with candidate.open("rb") as handle:
                is_elf = handle.read(4) == b"\x7fELF"
        except OSError:
            continue
        cmd = [str(candidate)] if is_elf else [sys.executable or "python3", str(candidate)]
        try:
            result = subprocess.run(
                [*cmd, "--katalog-json"],
                capture_output=True,
                text=True,
                timeout=8,
            )
        except Exception:
            continue
        if result.returncode != 0 or not result.stdout.strip():
            continue
        try:
            data = json.loads(result.stdout.strip().splitlines()[-1])
        except (ValueError, IndexError):
            continue
        if isinstance(data, list) and data:
            return data
    return []


SETTING_CATALOG = _load_setting_catalog()


def _localized(entry, key, default=""):
    lang = (os.environ.get("LC_ALL") or os.environ.get("LANG") or "tr_TR.UTF-8")
    lang = lang.split(".")[0]
    candidates = [f"{key.lower()}[{lang.lower()}]", f"{key.lower()}[{lang.split('_')[0].lower()}]", key.lower()]
    for candidate in candidates:
        value = entry.get(candidate)
        if value and value.strip():
            return value.strip()
    return default


def _bool_entry(entry, key):
    try:
        return entry.getboolean(key, fallback=False)
    except ValueError:
        return False


class AppEntry:
    __slots__ = (
        "app_id",
        "desktop_id",
        "path",
        "name",
        "comment",
        "icon",
        "category",
        "order",
        "exec_line",
        "try_exec",
        "terminal",
        "setting_id",
        "setting_page",
        "search_keywords",
    )

    def __init__(
        self,
        app_id,
        desktop_id,
        path,
        name,
        comment,
        icon,
        category,
        order,
        exec_line,
        try_exec,
        terminal,
        setting_id=None,
        setting_page=None,
        search_keywords="",
    ):
        self.app_id = app_id
        self.desktop_id = desktop_id
        self.path = path
        self.name = name
        self.comment = comment
        self.icon = icon
        self.category = category
        self.order = order
        self.exec_line = exec_line
        self.try_exec = try_exec
        self.terminal = terminal
        self.setting_id = setting_id
        self.setting_page = setting_page
        self.search_keywords = search_keywords

    @property
    def search_text(self):
        return normalize_search(
            " ".join(
                (
                    self.name,
                    self.comment,
                    self.category,
                    self.app_id,
                    self.search_keywords,
                )
            )
        )


class AppItem(QListWidgetItem):
    def __init__(self, entry):
        super().__init__()
        self.entry = entry
        self.app_id = entry.app_id
        self.name = entry.name
        self.comment = entry.comment
        self.icon_name = entry.icon
        self.category = entry.category
        self.order = entry.order
        self.setSizeHint(QSize(0, 78))
        self.setFlags(Qt.ItemIsEnabled | Qt.ItemIsSelectable)
        self.setToolTip(f"{entry.name}\n{entry.comment}")


class AppRow(QWidget):
    """İkon + ad + açıklama + kategori rozetinden oluşan görsel satır."""

    def __init__(self, entry, icon, parent=None):
        super().__init__(parent)
        self.setAttribute(Qt.WA_TransparentForMouseEvents, True)
        self.setStyleSheet("background: transparent;")
        row = QHBoxLayout(self)
        row.setContentsMargins(14, 9, 14, 9)
        row.setSpacing(14)

        icon_label = QLabel()
        icon_label.setObjectName("rowIcon")
        icon_label.setFixedSize(48, 48)
        icon_label.setAlignment(Qt.AlignCenter)
        pixmap = icon.pixmap(44, 44)
        if not pixmap.isNull():
            icon_label.setPixmap(pixmap)
        row.addWidget(icon_label, 0, Qt.AlignVCenter)

        text_col = QVBoxLayout()
        text_col.setContentsMargins(0, 0, 0, 0)
        text_col.setSpacing(3)

        name_label = QLabel(entry.name)
        name_label.setObjectName("rowName")
        comment_label = QLabel(entry.comment)
        comment_label.setObjectName("rowComment")
        comment_label.setToolTip(entry.comment)

        text_col.addWidget(name_label)
        text_col.addWidget(comment_label)
        row.addLayout(text_col, 1)

        badge = QLabel(entry.category)
        badge.setObjectName("rowBadge")
        badge.setAlignment(Qt.AlignCenter)
        row.addWidget(badge, 0, Qt.AlignVCenter)


class MelesCenter(QMainWindow):
    def __init__(self, start_category=None, start_search=None):
        super().__init__()
        apply_dark_palette()
        self._configure_icon_theme()
        self.setWindowTitle("Meles Merkez")
        self.resize(960, 760)
        self.setMinimumSize(680, 520)
        self.entries = []
        self._entries_by_id = {}
        self._fallback_icon = QApplication.style().standardIcon(QStyle.SP_DesktopIcon)

        root = QWidget()
        root.setObjectName("surface")
        self.setCentralWidget(root)
        layout = QVBoxLayout(root)
        layout.setContentsMargins(26, 22, 26, 24)
        layout.setSpacing(14)

        heading = QLabel("MELES MERKEZ")
        heading.setObjectName("heading")
        subtitle = QLabel("Tüm uygulamalar, ayarlar ve seçenekler tek yerde; arayın, seçin ve açın")
        subtitle.setObjectName("muted")
        layout.addWidget(heading)
        layout.addWidget(subtitle)

        guide_button = QPushButton("Oyun, Ofis ve Kodlama Rehberi")
        guide_button.setObjectName("guideButton")
        guide_button.setMinimumHeight(44)
        guide_button.clicked.connect(self.open_first_run_guide)
        layout.addWidget(guide_button)

        # Arama ve kategori satırı
        filter_row = QHBoxLayout()
        filter_row.setSpacing(10)
        self.search = QLineEdit()
        self.search.setPlaceholderText("Uygulama veya ayar ara (güvenlik, wi-fi, tema…)")
        self.search.setClearButtonEnabled(True)
        self.search.textChanged.connect(self.render_apps)
        self.search.returnPressed.connect(self.launch_first_or_selected)
        filter_row.addWidget(self.search, 1)

        self.category = QComboBox()
        self.category.addItems(CATEGORY_FILTERS)
        self.category.setMinimumWidth(210)
        self.category.currentTextChanged.connect(self.render_apps)
        filter_row.addWidget(self.category, 0)
        layout.addLayout(filter_row)

        # Liste alanı
        self.list = QListWidget()
        self.list.setObjectName("appList")
        self.list.setSelectionMode(QListWidget.SingleSelection)
        self.list.setVerticalScrollMode(QListWidget.ScrollPerPixel)
        self.list.setSpacing(4)
        self.list.setUniformItemSizes(True)
        self.list.itemActivated.connect(self.launch_selected)
        self.list.currentItemChanged.connect(lambda *_: self._update_open_button())
        layout.addWidget(self.list, 1)

        # Alt bar
        footer = QHBoxLayout()
        footer.setSpacing(10)
        self.status = QLabel("Uygulamalar yükleniyor…")
        self.status.setObjectName("muted")
        self.open_btn = QPushButton("Seçileni Aç")
        self.open_btn.setObjectName("primaryButton")
        self.open_btn.setEnabled(False)
        self.open_btn.clicked.connect(self.launch_selected)
        refresh = QPushButton("Yenile")
        refresh.clicked.connect(self.load_apps)
        footer.addWidget(self.status, 1)
        footer.addWidget(self.open_btn)
        footer.addWidget(refresh)
        layout.addLayout(footer)

        self.setStyleSheet(
            """
            QWidget#surface { background:#11151b; color:#f3f6fa; }
            QLabel#heading { color:#fff; font-size:22px; font-weight:700; }
            QLabel#muted { color:#aab5c2; font-size:12px; }
            QLabel#rowName { color:#f3f6fa; font-size:14px; font-weight:700; }
            QLabel#rowComment { color:#9fb2c6; font-size:12px; }
            QLabel#rowBadge {
                color:#cfe8ff; background:#1b2a3a; border:1px solid #35506b;
                border-radius:8px; padding:3px 9px; font-size:10px; font-weight:700;
            }
            QLabel#rowIcon { background: transparent; }
            QLineEdit {
                background:#1b222c; color:#fff; border:1px solid #394655;
                border-radius:12px; padding:11px 14px; font-size:14px;
            }
            QLineEdit:focus { border-color:#38bdf8; }
            QComboBox {
                background:#1b222c; color:#fff; border:1px solid #394655;
                border-radius:10px; padding:9px 12px; font-size:13px;
            }
            QComboBox QAbstractItemView {
                background:#1b222c; color:#fff; border:1px solid #394655;
                selection-background-color:#38bdf8; selection-color:#000;
            }
            QPushButton {
                background:#202936; color:#fff; border:1px solid #3b4858;
                border-radius:10px; padding:10px 14px;
            }
            QPushButton:hover { background:#2b3848; border-color:#69b9ff; }
            QPushButton:disabled { color:#6b7a8c; background:#18202a; border-color:#293441; }
            QPushButton#primaryButton {
                background:#38bdf8; color:#07131d; border-color:#38bdf8; font-weight:700;
            }
            QPushButton#primaryButton:hover { background:#7dd3fc; }
            QPushButton#primaryButton:disabled {
                background:#1b2834; color:#60758a; border-color:#2b3b4c;
            }
            QPushButton#guideButton {
                background:#1b2836; color:#f3f6fa; border:1px solid #394655;
                font-weight:600; padding:10px 14px; border-radius:8px;
            }
            QPushButton#guideButton:hover { background:#243447; border-color:#38bdf8; }
            QPushButton#guideButton:pressed { background:#1d3245; }
            QListWidget#appList {
                background:#11151b; border:none; outline:none;
            }
            QListWidget#appList::item {
                background:#161d26; color:#f3f6fa; border:1px solid #24303d;
                border-radius:11px; margin:0; padding:0;
            }
            QListWidget#appList::item:selected {
                background:#1f6f99; color:#fff; border-color:#38bdf8;
            }
            QListWidget#appList::item:hover { background:#1f2a37; border-color:#3b4858; }
            QListWidget#appList::item:selected:hover { background:#247fa9; border-color:#7dd3fc; }
            QLabel { color: #f3f6fa; background: transparent; }
            QDialog, QMessageBox { background-color: #11151b; color: #f3f6fa; }
            QMessageBox QLabel { color: #f3f6fa; }
            """
        )
        self.load_apps()
        if start_category and start_category in CATEGORY_FILTERS:
            self.category.setCurrentText(start_category)
        if start_search:
            self.search.setText(start_search)

    @staticmethod
    def _make_badge_icon(letter, color_hex, size=96):
        """Temadan bağımsız, kenarları yuvarlatılmış renkli harf rozeti çizer."""
        pixmap = QPixmap(size, size)
        pixmap.fill(Qt.transparent)
        painter = QPainter(pixmap)
        painter.setRenderHint(QPainter.Antialiasing, True)
        painter.setRenderHint(QPainter.TextAntialiasing, True)
        color = QColor(color_hex if QColor(color_hex).isValid() else "#38bdf8")
        rect = QRectF(4, 4, size - 8, size - 8)
        painter.setBrush(QBrush(color))
        painter.setPen(QPen(color.darker(135), 1.5))
        painter.drawRoundedRect(rect, size * 0.22, size * 0.22)
        font = QFont("Inter")
        font.setPixelSize(int(size * 0.50))
        font.setWeight(QFont.DemiBold)
        painter.setFont(font)
        painter.setPen(QColor("#ffffff"))
        painter.drawText(rect, Qt.AlignCenter, str(letter or "?"))
        painter.end()
        return QIcon(pixmap)

    @staticmethod
    def _configure_icon_theme():
        search_paths = [
            "/usr/share/icons",
            "/usr/local/share/icons",
            str(Path.home() / ".local/share/icons"),
            str(Path.home() / ".icons"),
            ":/icons",
        ]
        try:
            QIcon.setThemeSearchPaths(search_paths)
            QIcon.setThemeName("Papirus-Dark")
        except Exception:
            pass

    def _icon_for(self, entry):
        app_id = getattr(entry, "app_id", "")
        if app_id in MELES_APP_BADGES:
            letter, color = MELES_APP_BADGES[app_id]
            return self._make_badge_icon(letter, color)
        icon_name = (getattr(entry, "icon", "") or "").strip()
        if icon_name:
            path = Path(icon_name)
            if path.is_absolute() and path.exists():
                icon = QIcon(str(path))
                if not icon.isNull() and not icon.pixmap(44, 44).isNull():
                    return icon
            try:
                if QIcon.hasThemeIcon(icon_name):
                    icon = QIcon.fromTheme(icon_name)
                    if not icon.isNull() and not icon.pixmap(44, 44).isNull():
                        return icon
            except Exception:
                pass
        name = (getattr(entry, "name", "") or "?").strip()
        letter = name[0].upper() if name else "?"
        color = CATEGORY_COLORS.get(getattr(entry, "category", ""), "#38bdf8")
        return self._make_badge_icon(letter, color)

    def _application_paths(self):
        env_dirs = os.environ.get("MELES_MERKEZ_APPS_DIRS")
        if env_dirs:
            directories = [Path(p) for p in env_dirs.split(os.pathsep) if p]
        else:
            directories = list(APPLICATIONS_DIRS)
        paths = {}
        for directory in directories:
            try:
                if not directory.is_dir():
                    continue
                for path in sorted(directory.glob("*.desktop")):
                    # Sonraki dizinler (kullanıcıya ait olanlar) öncekileri geçersiz kılar.
                    paths[path.name] = path
            except OSError:
                continue
        return paths

    @staticmethod
    def _category_for_desktop(desktop_id, entry):
        if desktop_id in DESKTOP_CATEGORIES:
            return DESKTOP_CATEGORIES[desktop_id]
        if desktop_id.startswith("Meles_"):
            return "Meles Uygulamaları"
        raw = entry.get("Categories", "") or ""
        categories = [part.strip() for part in raw.split(";") if part.strip()]
        mapped = set()
        for cat in categories:
            target = DESKTOP_CATEGORY_MAP.get(cat)
            if target:
                mapped.add(target)
        for preferred in DESKTOP_CATEGORY_PRIORITY:
            if preferred in mapped:
                return preferred
        return "Diğer Uygulamalar"

    def load_apps(self):
        self.entries = []
        self._entries_by_id = {}
        for desktop_id, path in sorted(self._application_paths().items()):
            if desktop_id == "Meles_Merkez.desktop" or desktop_id in HIDDEN_DESKTOP_IDS:
                continue
            data = configparser.ConfigParser(interpolation=None, strict=False)
            try:
                data.read(path, encoding="utf-8")
                entry = data["Desktop Entry"]
                if entry.get("Type", "Application").strip() != "Application":
                    continue
                if _bool_entry(entry, "Hidden") or _bool_entry(entry, "NoDisplay"):
                    continue
                name = _localized(entry, "Name", path.stem)
                comment = _localized(entry, "Comment", "Uygulamayı aç")
                icon = entry.get("Icon", "applications-system").strip() or "applications-system"
                exec_line = entry.get("Exec", "").strip()
            except (OSError, KeyError, configparser.Error, ValueError):
                continue
            if not exec_line:
                continue
            category = self._category_for_desktop(desktop_id, entry)
            app_id = desktop_id.removesuffix(".desktop")
            order = APP_ORDER.get(app_id, 99)
            item = AppEntry(
                app_id=app_id,
                desktop_id=desktop_id,
                path=path,
                name=name,
                comment=comment,
                icon=icon,
                category=category,
                order=order,
                exec_line=exec_line,
                try_exec=entry.get("TryExec", "").strip(),
                terminal=_bool_entry(entry, "Terminal"),
            )
            self.entries.append(item)
            self._entries_by_id[app_id] = item

        # Tüm ayar ve seçenek kartlarını sanal girişler olarak ekle.
        self.entries.append(
            AppEntry(
                app_id="meles_ayar_merkez",
                desktop_id="meles_ayar_merkez",
                path="",
                name="Meles Ayarlar",
                comment="Sistem, güvenlik, ağ, donanım ve kişiselleştirme ayarlarını açın",
                icon="preferences-system",
                category="Ayarlar ve Seçenekler",
                order=-1,
                exec_line="",
                try_exec="",
                terminal=False,
                setting_id="",
                setting_page="",
                search_keywords="ayarlar ayar seçenek seçenekleri sistem güvenlik ağ gizlilik",
            )
        )
        visible_desktop_names = {
            normalize_search(entry.name) for entry in self.entries if entry.desktop_id
        }
        seen_action_signatures = {}
        for index, card in enumerate(SETTING_CATALOG):
            setting_id = card.get("id", "")
            page = card.get("page", "")
            page_title = card.get("page_title", "")
            title = card.get("title", setting_id)
            desc = card.get("desc", "")
            if setting_id in DUPLICATE_SETTING_IDS:
                continue
            # Aynı adlı bir masaüstü uygulaması zaten listedeyse kartı tekrar etme.
            if normalize_search(title) in visible_desktop_names:
                continue
            # Birebir aynı eylemleri sunan ikinci kartı da tekrar gösterme.
            signature = action_signature(card.get("action_keys"))
            if signature:
                if signature in seen_action_signatures:
                    continue
                seen_action_signatures[signature] = setting_id
            virtual_id = f"meles_ayar_{setting_id}"
            item = AppEntry(
                app_id=virtual_id,
                desktop_id=virtual_id,
                path="",
                name=title,
                comment=f"{page_title} • {desc}" if page_title else desc,
                icon="preferences-system",
                category="Ayarlar ve Seçenekler",
                order=index,
                exec_line="",
                try_exec="",
                terminal=False,
                setting_id=setting_id,
                setting_page=page,
                search_keywords=card.get("keywords", ""),
            )
            self.entries.append(item)
            self._entries_by_id[virtual_id] = item

        def _sort_key(entry):
            if entry.category == "Meles Uygulamaları":
                rank = 0
            elif entry.category == "Ayarlar ve Seçenekler":
                rank = 1
            else:
                rank = 2
            return (
                rank,
                entry.order,
                normalize_search(entry.name),
                entry.app_id.casefold(),
            )

        self.entries.sort(key=_sort_key)
        self.render_apps()

    def render_apps(self):
        self.list.clear()
        tokens = normalize_search(self.search.text()).split()
        category = self.category.currentText()
        count = 0
        for entry in self.entries:
            if category != "Tümü" and entry.category != category:
                continue
            haystack = entry.search_text
            if tokens and not all(token in haystack for token in tokens):
                continue
            item = AppItem(entry)
            self.list.addItem(item)
            row = AppRow(entry, self._icon_for(entry))
            self.list.setItemWidget(item, row)
            count += 1
        if self.list.count() and self.list.currentRow() < 0:
            self.list.setCurrentRow(0)
        status = f"{count} uygulama ve ayar"
        if tokens or category != "Tümü":
            status += f" • {len(self.entries)} kayıt içinde filtrelendi"
        self.status.setText(status)
        self._update_open_button()

    def _update_open_button(self):
        if hasattr(self, "open_btn"):
            self.open_btn.setEnabled(self.list.currentItem() is not None)

    def open_first_run_guide(self):
        if "Meles_Ilk_Acilis" in self._entries_by_id:
            self.launch_app("Meles_Ilk_Acilis")
            return
        self._show_launch_error("Rehber açılamadı", "Meles Başlangıç Yardımcısı uygulama girdisi bulunamadı.")

    def launch_first_or_selected(self):
        item = self.list.currentItem()
        if item is None and self.list.count():
            item = self.list.item(0)
        if item is not None:
            self.launch_app(item.app_id)

    def launch_selected(self, item=None):
        if item is None or not isinstance(item, AppItem):
            item = self.list.currentItem()
        if not item:
            return
        self.launch_app(item.app_id)

    def _build_command(self, entry):
        try:
            raw_tokens = shlex.split(entry.exec_line, posix=True)
        except ValueError:
            return []
        tokens = []
        for token in raw_tokens:
            token = token.replace("%%", "\x00")
            token = re.sub(r"%[fFuUdDnNvVm]", "", token)
            token = token.replace("%c", entry.name).replace("%k", str(entry.path))
            token = token.replace("%i", "")
            token = token.replace("\x00", "%").strip()
            if token:
                tokens.append(token)
        if not tokens:
            return []
        program = tokens[0]
        if "/" not in program:
            resolved = shutil.which(program)
            if resolved:
                program = resolved
        else:
            candidate = Path(os.path.expanduser(program))
            if not candidate.exists():
                return []
            program = str(candidate)
        cmd = [program, *tokens[1:]]
        if entry.terminal:
            term = None
            for candidate in ("x-terminal-emulator", "xfce4-terminal", "gnome-terminal", "konsole"):
                term = shutil.which(candidate)
                if term:
                    break
            if term is None:
                return []
            cmd = [term, "-e", *cmd]
        return cmd

    def _meles_ayarlar_command(self, page=None, focus=None):
        script = None
        for candidate in (
            SCRIPT_DIR / "meles_ayarlar.py",
            Path("/usr/local/bin/meles_ayarlar.py"),
        ):
            if candidate.is_file():
                script = candidate
                break
        if script is not None:
            cmd = [sys.executable or "python3", str(script)]
        else:
            resolved = shutil.which("meles-ayarlar-merkez")
            if not resolved:
                return None
            cmd = [resolved]
        if page:
            cmd += ["--sayfa", page]
        if focus:
            cmd += ["--odak", focus]
        return cmd

    def _open_setting(self, entry):
        cmd = self._meles_ayarlar_command(
            entry.setting_page or None,
            entry.setting_id or None,
        )
        if cmd:
            try:
                subprocess.Popen(
                    cmd,
                    cwd=str(Path.home()),
                    stdin=subprocess.DEVNULL,
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                    start_new_session=True,
                    close_fds=True,
                )
                return True, ""
            except OSError as exc:
                return False, str(exc)
        fallback = self._entries_by_id.get("Meles_Ayarlar")
        if fallback is not None:
            return self._launch_entry(fallback)
        return False, "Meles Ayarlar uygulaması bulunamadı."

    def _launch_entry(self, entry):
        if entry.setting_id is not None:
            return self._open_setting(entry)
        try_exec = entry.try_exec
        if try_exec:
            if "/" in try_exec:
                if not Path(os.path.expanduser(try_exec)).exists():
                    return False, f"Gerekli program bulunamadı: {try_exec}"
            elif not shutil.which(try_exec):
                return False, f"Gerekli program bulunamadı: {try_exec}"

        cmd = self._build_command(entry)
        if cmd:
            try:
                subprocess.Popen(
                    cmd,
                    cwd=str(Path.home()),
                    stdin=subprocess.DEVNULL,
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                    start_new_session=True,
                    close_fds=True,
                )
                return True, ""
            except OSError as exc:
                last_error = str(exc)
        else:
            last_error = "Exec satırı geçersiz veya boş"

        gio = shutil.which("gio")
        if gio:
            try:
                result = subprocess.run(
                    [gio, "launch", str(entry.path)],
                    cwd=str(Path.home()),
                    stdin=subprocess.DEVNULL,
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.PIPE,
                    text=True,
                    timeout=5,
                )
                if result.returncode == 0:
                    return True, ""
                detail = (result.stderr or "").strip()
                last_error = detail or f"gio launch çıkış kodu {result.returncode}"
            except (OSError, subprocess.TimeoutExpired) as exc:
                last_error = str(exc)
        return False, last_error

    def _show_launch_error(self, title, message):
        QMessageBox.warning(self, title, message)

    def launch_app(self, desktop_id):
        entry = self._entries_by_id.get(desktop_id)
        if entry is None:
            self._show_launch_error(
                "Uygulama bulunamadı",
                f"{desktop_id} uygulama girdisi bulunamadı. Listeyi yenileyip tekrar deneyin.",
            )
            return False
        ok, error = self._launch_entry(entry)
        if not ok:
            self._show_launch_error(
                "Uygulama açılamadı",
                f"{entry.name} başlatılamadı.\n\n{error}\n\n"
                f"Masaüstü dosyası: {entry.path}",
            )
        return ok


def _parse_args(argv):
    parsed = {"category": None, "search": None}
    args = list(argv)
    index = 0
    while index < len(args):
        arg = args[index]
        if arg in ("--kategori", "--category") and index + 1 < len(args):
            parsed["category"] = args[index + 1]
            index += 2
        elif arg in ("--arama", "--search") and index + 1 < len(args):
            parsed["search"] = args[index + 1]
            index += 2
        elif arg in ("-h", "--help"):
            print("Kullanım: meles_merkez.py [--kategori <kategori>] [--arama <metin>]")
            raise SystemExit(0)
        else:
            index += 1
    return parsed


if __name__ == "__main__":
    app = QApplication(sys.argv)
    apply_dark_palette(app)
    _args = _parse_args(sys.argv[1:])
    window = MelesCenter(
        start_category=_args["category"],
        start_search=_args["search"],
    )
    window.show()
    sys.exit(app.exec_())
