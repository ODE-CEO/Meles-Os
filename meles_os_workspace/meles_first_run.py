#!/usr/bin/env python3
import sys
from pathlib import Path

from PyQt5.QtCore import QProcess
from PyQt5.QtGui import QIcon
from PyQt5.QtWidgets import (
    QApplication,
    QGridLayout,
    QHBoxLayout,
    QLabel,
    QMainWindow,
    QMessageBox,
    QPushButton,
    QVBoxLayout,
    QWidget,
)


STATE_FILE = Path.home() / ".local/state/meles/first-run-done"
LIVE_MARKERS = (Path("/run/live/medium"), Path("/lib/live/mount/medium"))
APPLICATIONS = (
    (
        "Oyun",
        (
            ("Steam", "steam.desktop", "Steam", None),
            ("Heroic Games Launcher", None, "Heroic Games Launcher", None),
            ("Lutris", "net.lutris.Lutris.desktop", "Lutris", None),
        ),
    ),
    (
        "Ofis ve Öğrenci",
        (
            (
                "Sunum hazırla",
                None,
                "LibreOffice Impress",
                ("libreoffice", "--impress"),
            ),
            ("Metin belgesi yaz", None, "LibreOffice Writer", ("libreoffice", "--writer")),
            ("PDF oku", "org.gnome.Evince.desktop", "PDF görüntüleyici", None),
            ("Web'de araştır", "firefox-esr.desktop", None, None),
            ("Görsel düzenle", None, "GIMP", None),
        ),
    ),
    (
        "Yazılım Geliştirme",
        (
            ("Geany kod editörü", "geany.desktop", "Geany", None),
            ("Visual Studio Code", None, "Visual Studio Code", None),
            ("Terminal", "org.gnome.Terminal.desktop", None, None),
        ),
    ),
)


def is_live_session():
    if any(marker.exists() for marker in LIVE_MARKERS):
        return True
    try:
        return "boot=live" in Path("/proc/cmdline").read_text(encoding="utf-8").split()
    except OSError as error:
        print(f"Canlı oturum durumu okunamadı: {error}", file=sys.stderr)
        return True


class FirstRunAssistant(QMainWindow):
    def __init__(self, first_run=False):
        super().__init__()
        self.first_run = first_run
        self.setWindowTitle("Meles Başlangıç Yardımcısı")
        self.resize(820, 650)
        self.setMinimumSize(680, 520)

        root = QWidget()
        root.setObjectName("surface")
        self.setCentralWidget(root)
        layout = QVBoxLayout(root)
        layout.setContentsMargins(28, 24, 28, 24)
        layout.setSpacing(12)

        title = QLabel("Meles'e hoş geldiniz")
        title.setObjectName("title")
        subtitle = QLabel(
            "İhtiyacınız olan uygulamaları açın veya grafik mağazada bulun. "
            "Paket komutu yazmanız gerekmez."
        )
        subtitle.setObjectName("muted")
        subtitle.setWordWrap(True)
        layout.addWidget(title)
        layout.addWidget(subtitle)

        for category, apps in APPLICATIONS:
            heading = QLabel(category)
            heading.setObjectName("category")
            layout.addWidget(heading)
            grid_host = QWidget()
            grid = QGridLayout(grid_host)
            grid.setContentsMargins(0, 0, 0, 0)
            grid.setHorizontalSpacing(10)
            grid.setVerticalSpacing(8)
            for index, (name, desktop_id, search, command) in enumerate(apps):
                button = QPushButton(name)
                button.setMinimumHeight(44)
                button.setIcon(QIcon.fromTheme("applications-system"))

                def launch_application(
                    _checked=False, app=desktop_id, query=search, launch=command
                ):
                    self.open_app(app, query, launch)

                button.clicked.connect(launch_application)
                grid.addWidget(button, index // 3, index % 3)
            layout.addWidget(grid_host)

        footer = QHBoxLayout()
        footer.addStretch(1)
        package_manager = QPushButton("Tüm paketleri yönet")
        package_manager.clicked.connect(self.open_package_manager)
        footer.addWidget(package_manager)
        close = QPushButton("Tamam")
        close.clicked.connect(self.close)
        footer.addWidget(close)
        layout.addLayout(footer)

        self.setStyleSheet(
            """
            QWidget#surface { background:#11151b; color:#f3f6fa; }
            QLabel#title { color:#fff; font-size:25px; font-weight:700; }
            QLabel#muted { color:#aab5c2; font-size:13px; }
            QLabel#category { color:#69b9ff; font-size:16px; font-weight:700; }
            QPushButton {
                background:#202936; color:#fff; border:1px solid #3b4858;
                border-radius:10px; padding:9px 13px;
            }
            QPushButton:hover { background:#2b3848; border-color:#69b9ff; }
            """
        )

    def open_app(self, desktop_id, search, command=None):
        if command and QProcess.startDetached(command[0], list(command[1:])):
            return
        if desktop_id and self.desktop_entry_exists(desktop_id):
            if QProcess.startDetached("gtk-launch", [desktop_id.removesuffix(".desktop")]):
                return
            QMessageBox.warning(
                self, "Uygulama açılamadı", f"{desktop_id} başlatılamadı."
            )
            return

        if search and QProcess.startDetached("gnome-software", [f"--search={search}"]):
            return
        QMessageBox.warning(
            self,
            "Uygulama mağazası açılamadı",
            "Uygulama kurmak için Meles Paket Merkezi'ni açın veya GNOME Yazılım'ı kurun.",
        )

    @staticmethod
    def desktop_entry_exists(desktop_id):
        directories = (
            Path("/usr/share/applications"),
            Path("/usr/local/share/applications"),
            Path.home() / ".local/share/applications",
        )
        return any((directory / desktop_id).is_file() for directory in directories)

    def open_package_manager(self):
        if not QProcess.startDetached(
            "/usr/local/bin/meles-guncelleme-merkezi", []
        ):
            QMessageBox.warning(
                self,
                "Paket Merkezi açılamadı",
                "Meles Paket Kurma ve Güncelleme Merkezi açılamadı.",
            )

    def closeEvent(self, event):
        if self.first_run:
            try:
                STATE_FILE.parent.mkdir(parents=True, exist_ok=True)
                STATE_FILE.touch()
            except OSError as error:
                QMessageBox.warning(
                    self,
                    "Başlangıç durumu kaydedilemedi",
                    f"Yardımcı sonraki oturumda yeniden açılabilir.\n{error}",
                )
        event.accept()


if __name__ == "__main__":
    first_run = "--first-run" in sys.argv
    if first_run and (is_live_session() or STATE_FILE.exists()):
        sys.exit(0)
    app = QApplication(sys.argv)
    window = FirstRunAssistant(first_run)
    window.show()
    sys.exit(app.exec_())
