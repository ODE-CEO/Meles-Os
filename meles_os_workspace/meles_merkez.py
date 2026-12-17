#!/usr/bin/env python3
import configparser
import sys
from pathlib import Path

from PyQt5.QtCore import Qt, QProcess, QSize
from PyQt5.QtGui import QIcon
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
    QVBoxLayout,
    QWidget,
)


APPLICATIONS_DIRS = (
    Path("/usr/share/applications"),
    Path.home() / ".local/share/applications",
)

CATEGORY_FILTERS = (
    "Tümü",
    "Oyun",
    "Ofis ve Öğrenci",
    "Yazılım Geliştirme",
    "Başlangıç ve Rehber",
    "Sistem ve Güncellemeler",
    "Meles Uygulamaları",
)

DESKTOP_CATEGORIES = {
    "steam.desktop": "Oyun",
    "net.lutris.Lutris.desktop": "Oyun",
    "Meles_Heroic.desktop": "Oyun",
    "Meles_Ilk_Acilis.desktop": "Başlangıç ve Rehber",
    "Meles_Paket_Guncelleme.desktop": "Sistem ve Güncellemeler",
    "Meles_Yedekleme.desktop": "Sistem ve Güncellemeler",
    "Meles_Telefon_Baglantisi.desktop": "Sistem ve Güncellemeler",
    "Firefox.desktop": "Ofis ve Öğrenci",
    "libreoffice-startcenter.desktop": "Ofis ve Öğrenci",
    "org.gnome.Evince.desktop": "Ofis ve Öğrenci",
    "geany.desktop": "Yazılım Geliştirme",
    "org.gnome.Terminal.desktop": "Yazılım Geliştirme",
}

# Meles araçları tercih sırası (en çok kullanılan önce, listedeki en üstte)
APP_ORDER = {
    "Meles_Surucu_Merkezi": 0,
    "Meles_Yedekleme": 1,
    "Meles_Telefon_Baglantisi": 2,
    "Meles_Ilk_Acilis": 3,
    "Meles_Paket_Guncelleme": 4,
}


class AppItem(QListWidgetItem):
    def __init__(self, app_id, name, comment, icon, category, order):
        super().__init__()
        self.app_id = app_id
        self.name = name
        self.comment = comment
        self.icon_name = icon
        self.category = category
        self.order = order
        self.setSizeHint(QSize(0, 64))
        self.setFlags(Qt.ItemIsEnabled | Qt.ItemIsSelectable)
        self.refresh_text()

    def refresh_text(self):
        badge = f"  [{self.category}]" if self.category != "Meles Uygulamaları" else ""
        self.setText(f"{self.name}\n  {self.comment}{badge}")
        self.setIcon(QIcon.fromTheme(self.icon_name))


class MelesCenter(QMainWindow):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("Meles Merkez")
        self.resize(900, 700)
        self.setMinimumSize(680, 500)
        self.entries = []

        root = QWidget()
        root.setObjectName("surface")
        self.setCentralWidget(root)
        layout = QVBoxLayout(root)
        layout.setContentsMargins(26, 22, 26, 24)
        layout.setSpacing(14)

        heading = QLabel("MELES MERKEZ")
        heading.setObjectName("heading")
        subtitle = QLabel("Meles uygulamalarına tek yerden erişin")
        subtitle.setObjectName("muted")
        layout.addWidget(heading)
        layout.addWidget(subtitle)

        guide_button = QPushButton("Oyun, Ofis ve Kodlama Rehberi")
        guide_button.setObjectName("guideButton")
        guide_button.setMinimumHeight(46)
        guide_button.clicked.connect(self.open_first_run_guide)
        layout.addWidget(guide_button)

        # Arama çubuğu
        self.search = QLineEdit()
        self.search.setPlaceholderText("Uygulama ara…")
        self.search.textChanged.connect(self.render_apps)
        layout.addWidget(self.search)

        # Kategori filtresi
        self.category = QComboBox()
        self.category.addItems(CATEGORY_FILTERS)
        self.category.currentTextChanged.connect(self.render_apps)
        layout.addWidget(self.category)

        # Liste alanı
        self.list = QListWidget()
        self.list.setObjectName("appList")
        self.list.itemActivated.connect(self.launch_selected)
        layout.addWidget(self.list, 1)

        # Alt bar
        footer = QHBoxLayout()
        self.status = QLabel("Uygulamalar yükleniyor…")
        self.status.setObjectName("muted")
        refresh = QPushButton("Yenile")
        refresh.clicked.connect(self.load_apps)
        footer.addWidget(self.status, 1)
        footer.addWidget(refresh)
        layout.addLayout(footer)

        self.setStyleSheet(
            """
            QWidget#surface { background:#11151b; color:#f3f6fa; }
            QLabel#heading { color:#fff; font-size:24px; font-weight:700; letter-spacing:2px; }
            QLabel#muted { color:#aab5c2; font-size:12px; }
            QLineEdit {
                background:#1b222c; color:#fff; border:1px solid #394655;
                border-radius:12px; padding:11px 14px; font-size:14px;
            }
            QComboBox {
                background:#1b222c; color:#fff; border:1px solid #394655;
                border-radius:10px; padding:6px 12px; font-size:13px;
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
            QPushButton#guideButton {
                background:#f3f6fa; color:#11151b; border-color:#f3f6fa;
                font-weight:700;
            }
            QPushButton#guideButton:hover { background:#dce4ed; }
            QListWidget#appList {
                background:#11151b; border:none; outline:none;
            }
            QListWidget::item {
                background:#161d26; color:#f3f6fa; border:1px solid #24303d;
                border-radius:10px; margin:4px 0; padding:10px 14px;
            }
            QListWidget::item:selected {
                background:#38bdf8; color:#000; border-color:#38bdf8;
            }
            QListWidget::item:hover { background:#1f2a37; border-color:#3b4858; }
            """
        )
        self.load_apps()

    def open_first_run_guide(self):
        if not QProcess.startDetached("gtk-launch", ["Meles_Ilk_Acilis"]):
            QMessageBox.warning(
                self,
                "Rehber açılamadı",
                "Meles Başlangıç Yardımcısı uygulama girdisi bulunamadı.",
            )

    def load_apps(self):
        self.entries = []
        paths = {
            path.name: path
            for directory in APPLICATIONS_DIRS
            for path in sorted(directory.glob("*.desktop"))
        }
        for desktop_id, path in sorted(paths.items()):
            if not (
                desktop_id.startswith("Meles_")
                or desktop_id in DESKTOP_CATEGORIES
            ):
                continue
            data = configparser.ConfigParser(interpolation=None, strict=False)
            try:
                data.read(path, encoding="utf-8")
                entry = data["Desktop Entry"]
                if entry.getboolean("Hidden", fallback=False) or entry.getboolean(
                    "NoDisplay", fallback=False
                ):
                    continue
                name = entry.get("Name", path.stem)
                comment = entry.get("Comment", "Meles uygulamasını aç")
                icon = entry.get("Icon", "applications-system")
            except (OSError, KeyError, configparser.Error, ValueError):
                continue
            category = DESKTOP_CATEGORIES.get(desktop_id, "Meles Uygulamaları")
            order = APP_ORDER.get(desktop_id.removesuffix(".desktop"), 99)
            app_id = desktop_id.removesuffix(".desktop")
            self.entries.append(
                AppItem(app_id, name, comment, icon, category, order)
            )
        # Önce Meles uygulamaları (sıralı), sonra diğerleri harf sırası
        self.entries.sort(
            key=lambda e: (e.category != "Meles Uygulamaları", e.order, e.name.casefold())
        )
        self.render_apps()

    def render_apps(self):
        self.list.clear()
        query = self.search.text().casefold()
        category = self.category.currentText()
        count = 0
        for item in self.entries:
            matches_category = category == "Tümü" or item.category == category
            matches_query = query in " ".join(
                [item.name, item.comment]
            ).casefold()
            if matches_category and matches_query:
                self.list.addItem(item)
                count += 1
        self.status.setText(f"{count} uygulama")

    def launch_selected(self):
        item = self.list.currentItem()
        if not item:
            return
        self.launch_app(item.app_id)

    def launch_app(self, desktop_id):
        if not QProcess.startDetached("gtk-launch", [desktop_id + ".desktop"]):
            QMessageBox.warning(
                self,
                "Uygulama açılamadı",
                f"{desktop_id} başlatılamadı. Masaüstü uygulama girdisini kontrol edin.",
            )


if __name__ == "__main__":
    app = QApplication(sys.argv)
    window = MelesCenter()
    window.show()
    sys.exit(app.exec_())
