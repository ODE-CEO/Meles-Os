#!/usr/bin/env python3
import os
import signal
import sys
from pathlib import Path

from PyQt5.QtCore import Qt
from PyQt5.QtWidgets import QApplication, QMessageBox, QPushButton, QHBoxLayout, QWidget


ACTION_FILE = Path("/run/meles-install-action")
PID_FILE = Path("/run/meles-calamares.pid")


class InstallControls(QWidget):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("Meles Kurulum Denetimleri")
        self.setWindowFlags(
            Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
        )

        layout = QHBoxLayout(self)
        layout.setContentsMargins(8, 8, 8, 8)
        layout.setSpacing(6)

        actions = (
            ("Masaüstü", "desktop"),
            ("Kurulumu iptal et", "cancel"),
            ("Boot'a dön", "reboot"),
            ("Kapat", "shutdown"),
        )
        for label, action in actions:
            button = QPushButton(label)
            button.clicked.connect(
                lambda _checked=False, selected=action: self.request_action(selected)
            )
            layout.addWidget(button)

        self.setStyleSheet(
            """
            QWidget {
                background: #0b0b0b;
                color: #f4f4f4;
                border: 1px solid #444444;
                border-radius: 12px;
            }
            QPushButton {
                background: #1b1b1b;
                border: 1px solid #555555;
                border-radius: 9px;
                padding: 9px 13px;
                color: #f4f4f4;
            }
            QPushButton:hover {
                background: #eeeeee;
                border-color: #ffffff;
                color: #111111;
            }
            QPushButton:focus {
                border: 2px solid #ffffff;
            }
            """
        )
        self.adjustSize()
        screen = QApplication.primaryScreen()
        if screen:
            bounds = screen.availableGeometry()
            self.move(bounds.right() - self.width() - 12, bounds.top() + 12)

    def request_action(self, action):
        if action in ("desktop", "cancel", "reboot", "shutdown"):
            labels = {
                "desktop": (
                    "Kurulumu durdurup canlı masaüstüne dönmek istiyor musunuz? "
                    "Devam eden disk işlemi tamamlanmamış olabilir."
                ),
                "cancel": (
                    "Kurulumu iptal edip canlı masaüstüne dönmek istiyor musunuz? "
                    "Devam eden disk işlemi tamamlanmamış olabilir."
                ),
                "reboot": "Kurulumu kapatıp bilgisayarı boot menüsüne yeniden başlatmak istiyor musunuz?",
                "shutdown": "Kurulum ekranını kapatıp bilgisayarı kapatmak istiyor musunuz?",
            }
            answer = QMessageBox.question(
                self,
                "Meles OS Kurulumu",
                labels[action],
                QMessageBox.Yes | QMessageBox.No,
                QMessageBox.No,
            )
            if answer != QMessageBox.Yes:
                return

        try:
            pid = int(PID_FILE.read_text(encoding="ascii").strip())
            command = Path(f"/proc/{pid}/cmdline").read_bytes().split(b"\0", 1)[0]
            if Path(os.fsdecode(command)).name != "calamares":
                raise ValueError("Calamares işlemi doğrulanamadı")
        except (OSError, ValueError) as error:
            QMessageBox.warning(
                self,
                "Kurulum denetimi",
                f"Calamares işlemi bulunamadı; işlem yapılmadı.\n{error}",
            )
            return

        try:
            ACTION_FILE.write_text(f"{action}\n", encoding="ascii")
            os.kill(pid, signal.SIGTERM)
        except OSError as error:
            ACTION_FILE.unlink(missing_ok=True)
            QMessageBox.critical(
                self,
                "Kurulum denetimi",
                f"Kurulum işlemi durdurulamadı.\n{error}",
            )
            return

        self.close()


if __name__ == "__main__":
    app = QApplication(sys.argv)
    window = InstallControls()
    window.show()
    sys.exit(app.exec_())
