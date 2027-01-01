#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Meles USB Yazıcı — ISO dosyasını çıkarılabilir USB belleğe güvenle yazar.
Sadece USB hedeflerini listeler; yazma ve doğrulama root yardımcı betiğiyle yapılır.
"""
import json
import os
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

from PyQt5.QtCore import QProcess, Qt, QTimer
from PyQt5.QtGui import QColor, QIcon, QPalette
from PyQt5.QtWidgets import (
    QApplication,
    QCheckBox,
    QComboBox,
    QFileDialog,
    QFrame,
    QGridLayout,
    QHBoxLayout,
    QLabel,
    QLineEdit,
    QMainWindow,
    QMessageBox,
    QProgressBar,
    QPushButton,
    QVBoxLayout,
    QWidget,
)

APP_TITLE = "Meles USB Yazıcı"
HELPER_NAME = "meles-usb-yazici-yardimci.py"
SUDOERS_HELPER = "/usr/local/libexec/meles-usb-yazici-yardimci.py"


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
    pal.setColor(QPalette.Button, QColor("#141414"))
    pal.setColor(QPalette.ButtonText, QColor("#f5f5f5"))
    pal.setColor(QPalette.Highlight, QColor("#38bdf8"))
    pal.setColor(QPalette.HighlightedText, QColor("#001018"))
    pal.setColor(QPalette.Disabled, QPalette.WindowText, QColor("#687385"))
    pal.setColor(QPalette.Disabled, QPalette.Text, QColor("#687385"))
    pal.setColor(QPalette.Disabled, QPalette.ButtonText, QColor("#687385"))
    app.setPalette(pal)


def find_helper():
    env = os.environ.get("MELES_USB_YARDIMCI")
    candidates = []
    if env:
        candidates.append(Path(env))
    candidates.extend([
        Path("/usr/local/libexec") / HELPER_NAME,
        Path(__file__).resolve().parent / "meles_usb_yazici_yardimci.py",
        Path("/usr/local/bin") / HELPER_NAME,
        Path.cwd() / "meles_usb_yazici_yardimci.py",
    ])
    for c in candidates:
        if c.is_file():
            return str(c)
    return ""


def format_size(num):
    try:
        num = float(num)
    except Exception:
        return "-"
    if num <= 0:
        return "-"
    for unit in ("B", "KB", "MB", "GB", "TB"):
        if num < 1024.0 or unit == "TB":
            if unit in ("B", "KB"):
                return f"{num:.0f} {unit}"
            return f"{num:.2f} {unit}"
        num /= 1024.0
    return "-"


class MelesUsbWriter(QMainWindow):
    def __init__(self):
        super().__init__()
        apply_dark_palette()
        self.helper = find_helper()
        self.devices = []
        self.proc = None
        self.running = False
        self.phase = "idle"
        self.total = 0
        self.iso_path = ""
        self.buf = ""

        self.setWindowTitle(APP_TITLE)
        self.resize(900, 640)
        self.setMinimumSize(760, 540)
        self._build_ui()
        self._apply_style()
        self._load_devices()
        self._update_ready()

    # ------------------------------------------------------------------ UI
    def _build_ui(self):
        root = QWidget()
        root.setObjectName("surface")
        self.setCentralWidget(root)
        main = QVBoxLayout(root)
        main.setContentsMargins(26, 22, 26, 22)
        main.setSpacing(14)

        head = QHBoxLayout()
        title_col = QVBoxLayout()
        title_col.setSpacing(3)
        h = QLabel("MELES USB YAZICI")
        h.setObjectName("heading")
        sub = QLabel("ISO dosyanızı çıkarılabilir USB belleğe yazın ve doğrulayın")
        sub.setObjectName("muted")
        title_col.addWidget(h)
        title_col.addWidget(sub)
        head.addLayout(title_col, 1)
        if not self.helper:
            warn = QLabel("Yardımcı betik bulunamadı")
            warn.setObjectName("warnBadge")
            head.addWidget(warn)
        main.addLayout(head)

        # 1. ISO seçimi
        iso_card = QFrame()
        iso_card.setObjectName("card")
        il = QVBoxLayout(iso_card)
        il.setContentsMargins(18, 14, 18, 16)
        il.setSpacing(8)
        step1 = QLabel("1  ISO Dosyası Seçin")
        step1.setObjectName("cardTitle")
        il.addWidget(step1)
        row = QHBoxLayout()
        row.setSpacing(10)
        self.iso_edit = QLineEdit()
        self.iso_edit.setReadOnly(True)
        self.iso_edit.setPlaceholderText("Bir Meles OS veya Linux ISO dosyası seçin (.iso)")
        self.btn_iso = QPushButton("ISO Seç...")
        self.btn_iso.setObjectName("secondary")
        self.btn_iso.clicked.connect(self._choose_iso)
        row.addWidget(self.iso_edit, 1)
        row.addWidget(self.btn_iso, 0)
        il.addLayout(row)
        self.iso_info = QLabel("Henüz ISO seçilmedi.")
        self.iso_info.setObjectName("muted")
        self.iso_info.setWordWrap(True)
        il.addWidget(self.iso_info)
        main.addWidget(iso_card)

        # 2. USB hedefi
        usb_card = QFrame()
        usb_card.setObjectName("card")
        ul = QVBoxLayout(usb_card)
        ul.setContentsMargins(18, 14, 18, 16)
        ul.setSpacing(8)
        step2 = QLabel("2  USB Hedefini Seçin")
        step2.setObjectName("cardTitle")
        ul.addWidget(step2)
        urow = QHBoxLayout()
        urow.setSpacing(10)
        self.device_combo = QComboBox()
        self.device_combo.setMinimumHeight(38)
        self.device_combo.currentIndexChanged.connect(self._on_device_changed)
        self.btn_refresh = QPushButton("Yenile")
        self.btn_refresh.setObjectName("secondary")
        self.btn_refresh.clicked.connect(self._load_devices)
        urow.addWidget(self.device_combo, 1)
        urow.addWidget(self.btn_refresh, 0)
        ul.addLayout(urow)
        self.device_info = QLabel("Çıkarılabilir USB bellek aranıyor...")
        self.device_info.setObjectName("muted")
        self.device_info.setWordWrap(True)
        ul.addWidget(self.device_info)
        main.addWidget(usb_card)

        # 3. Yazma
        write_card = QFrame()
        write_card.setObjectName("card")
        wl = QVBoxLayout(write_card)
        wl.setContentsMargins(18, 14, 18, 16)
        wl.setSpacing(10)
        step3 = QLabel("3  USB'ye Yaz")
        step3.setObjectName("cardTitle")
        wl.addWidget(step3)

        self.warn_lbl = QLabel(
            "Seçilen USB bellek üzerindeki tüm veriler ve bölümler silinecek. "
            "Yazma sırasında USB belleği çıkarmayın."
        )
        self.warn_lbl.setObjectName("warningNote")
        self.warn_lbl.setWordWrap(True)
        wl.addWidget(self.warn_lbl)

        self.progress = QProgressBar()
        self.progress.setRange(0, 100)
        self.progress.setValue(0)
        self.progress.setMinimumHeight(26)
        self.progress.setFormat("%p%")
        wl.addWidget(self.progress)

        self.status_lbl = QLabel("Hazır. Bir ISO ve USB hedefi seçin.")
        self.status_lbl.setObjectName("statusText")
        self.status_lbl.setWordWrap(True)
        wl.addWidget(self.status_lbl)

        opts = QHBoxLayout()
        self.verify_cb = QCheckBox("Yazdıktan sonra doğrula (önerilir)")
        self.verify_cb.setChecked(True)
        opts.addWidget(self.verify_cb)
        opts.addStretch(1)
        self.btn_cancel = QPushButton("İptal")
        self.btn_cancel.setObjectName("secondary")
        self.btn_cancel.setEnabled(False)
        self.btn_cancel.clicked.connect(self._cancel_write)
        self.btn_start = QPushButton("USB'ye Yaz")
        self.btn_start.setObjectName("primary")
        self.btn_start.setMinimumHeight(42)
        self.btn_start.clicked.connect(self._start_write)
        opts.addWidget(self.btn_cancel)
        opts.addWidget(self.btn_start)
        wl.addLayout(opts)

        main.addWidget(write_card)
        main.addStretch(1)

    def _apply_style(self):
        self.setStyleSheet(
            """
            QWidget#surface { background:#0d1117; color:#f3f6fa; }
            QLabel#heading { color:#fff; font-size:22px; font-weight:800; letter-spacing:1px; }
            QLabel#muted { color:#9fb2c6; font-size:12px; }
            QLabel#cardTitle { color:#fff; font-size:14px; font-weight:700; }
            QLabel#statusText { color:#dbe7f3; font-size:13px; font-weight:600; }
            QLabel#warnBadge {
                background:#3b1212; color:#fecaca; border:1px solid #7f1d1d;
                border-radius:8px; padding:5px 10px; font-weight:700; font-size:11px;
            }
            QLabel#warningNote {
                background:#1f1a10; color:#fde68a; border:1px solid #6b5a23;
                border-radius:8px; padding:9px 12px; font-size:12px;
            }
            QFrame#card {
                background:#141b24; border:1px solid #263242; border-radius:12px;
            }
            QLineEdit, QComboBox {
                background:#10161e; color:#f3f6fa; border:1px solid #2c3a4b;
                border-radius:8px; padding:8px 10px; font-size:13px;
            }
            QComboBox QAbstractItemView {
                background:#10161e; color:#f3f6fa; border:1px solid #2c3a4b;
                selection-background-color:#38bdf8; selection-color:#001018;
            }
            QPushButton {
                background:#1f2a38; color:#f3f6fa; border:1px solid #384a5e;
                border-radius:8px; padding:9px 16px; font-weight:600;
            }
            QPushButton:hover { background:#2a394c; border-color:#38bdf8; }
            QPushButton:disabled { color:#64748b; background:#161e29; border-color:#233040; }
            QPushButton#primary {
                background:#38bdf8; color:#07131d; border-color:#38bdf8; font-weight:800;
            }
            QPushButton#primary:hover { background:#7dd3fc; }
            QPushButton#primary:disabled { background:#1b2834; color:#60758a; border-color:#2b3b4c; }
            QProgressBar {
                background:#10161e; border:1px solid #2c3a4b; border-radius:7px;
                text-align:center; color:#fff; font-weight:700;
            }
            QProgressBar::chunk { background:#38bdf8; border-radius:6px; }
            QCheckBox { color:#cfe0ef; font-size:12px; }
            """
        )

    # --------------------------------------------------------------- devices
    def _helper_cmd(self, args, privileged=False):
        helper = self.helper
        if not helper:
            return None
        if privileged:
            if os.geteuid() == 0:
                return [sys.executable, helper] + args
            # Canlı oturumdaki 'meles' kullanıcısı için şifresiz sudo tanımlıysa kullan.
            sudo_helper = [helper] if os.access(helper, os.X_OK) and helper == SUDOERS_HELPER else [sys.executable, helper]
            try:
                chk = subprocess.run(
                    ["sudo", "-n", "-l", helper], capture_output=True, text=True, timeout=3
                )
                if chk.returncode == 0:
                    return ["sudo", "-n"] + sudo_helper + args
            except Exception:
                pass
            if shutil.which("pkexec"):
                return ["pkexec"] + sudo_helper + args
            if shutil.which("sudo"):
                return ["sudo", "-n"] + sudo_helper + args
            return None
        return [sys.executable, helper] + args

    def _load_devices(self):
        if self.running:
            return
        self.device_combo.blockSignals(True)
        self.device_combo.clear()
        self.devices = []
        if not self.helper:
            self.device_combo.addItem("Yardımcı betik bulunamadı", "")
            self.device_combo.blockSignals(False)
            self.device_info.setText("Kurulum eksik: meles-usb-yazici-yardimci.py bulunamadı.")
            self._update_ready()
            return
        cmd = self._helper_cmd(["list"], privileged=False)
        try:
            res = subprocess.run(cmd, capture_output=True, text=True, timeout=8)
            data = json.loads((res.stdout or "{}").strip() or "{}")
            self.devices = data.get("devices") or []
        except Exception:
            self.devices = []
        for dev in self.devices:
            size = format_size(dev.get("size"))
            model = dev.get("model") or "USB Bellek"
            path = dev.get("path") or "?"
            label = f"{model} — {path} ({size})"
            self.device_combo.addItem(label, path)
        if not self.devices:
            self.device_combo.addItem("Takılı çıkarılabilir USB bellek bulunamadı", "")
            self.device_info.setText(
                "USB belleğinizi takıp 'Yenile' düğmesine basın. "
                "Sistem diski ve canlı kurulum medyası güvenlik için listelenmez."
            )
        self.device_combo.blockSignals(False)
        self._on_device_changed()
        self._update_ready()

    def _current_device(self):
        path = self.device_combo.currentData() or ""
        return next((d for d in self.devices if d.get("path") == path), None)

    def _on_device_changed(self, *_):
        dev = self._current_device()
        if not dev:
            if self.devices or self.helper:
                self.device_info.setText("Hedef USB belleği seçin.")
            self._update_ready()
            return
        mounts = dev.get("mounts") or []
        mount_txt = f"  •  Bağlı: {', '.join(mounts)} (yazmadan önce otomatik ayrılır)" if mounts else ""
        self.device_info.setText(
            f"{dev.get('path')}  •  {dev.get('model', 'USB Bellek')}  •  "
            f"{format_size(dev.get('size'))}{mount_txt}"
        )
        if self.iso_path:
            self._update_ready()

    def _choose_iso(self):
        start = str(Path(self.iso_path).parent) if self.iso_path else str(Path.home())
        path, _ = QFileDialog.getOpenFileName(
            self, "ISO Dosyası Seç", start, "ISO Disk Görüntüleri (*.iso);;Tüm Dosyalar (*)"
        )
        if not path:
            return
        self.iso_path = path
        self.iso_edit.setText(path)
        try:
            size = os.path.getsize(path)
        except OSError:
            size = 0
        if size <= 0:
            self.iso_info.setText("Seçilen dosya boş veya okunamıyor.")
            self.iso_path = ""
        else:
            self.iso_info.setText(f"{Path(path).name}  •  {format_size(size)}")
            self.iso_info.setToolTip(path)
        self._update_ready()

    def _update_ready(self):
        if not hasattr(self, "btn_start"):
            return
        dev = self._current_device()
        iso_size = 0
        try:
            if self.iso_path:
                iso_size = os.path.getsize(self.iso_path)
        except OSError:
            iso_size = 0
        ready = bool(self.helper and self.iso_path and iso_size > 0 and dev)
        if ready and dev and iso_size > int(dev.get("size") or 0):
            ready = False
            self.status_lbl.setText(
                f"ISO ({format_size(iso_size)}) seçilen USB belleğe ({format_size(dev.get('size'))}) sığmıyor."
            )
        elif ready:
            self.status_lbl.setText(
                f"Yazmaya hazır: {Path(self.iso_path).name} → {dev.get('path')}"
            )
        self.btn_start.setEnabled(ready and not self.running)
        self.btn_iso.setEnabled(not self.running)
        self.device_combo.setEnabled(not self.running)
        self.btn_refresh.setEnabled(not self.running)
        self.verify_cb.setEnabled(not self.running)

    # ------------------------------------------------------------------ write
    def _start_write(self):
        if self.running:
            return
        dev = self._current_device()
        if not self.helper or not self.iso_path or not dev:
            return
        iso_size = os.path.getsize(self.iso_path)
        dev_size = int(dev.get("size") or 0)
        if iso_size > dev_size:
            QMessageBox.warning(
                self, "Yetersiz Alan",
                "ISO dosyası seçilen USB belleğe sığmıyor.",
            )
            return
        ans = QMessageBox.warning(
            self,
            "USB Bellek Silinecek",
            f"Aşağıdaki USB belleğe ISO yazılacak:\n\n"
            f"Hedef: {dev.get('path')} — {dev.get('model', 'USB Bellek')}\n"
            f"Kapasite: {format_size(dev_size)}\n"
            f"ISO: {Path(self.iso_path).name} ({format_size(iso_size)})\n\n"
            "Bu USB bellek üzerindeki TÜM veriler, bölümler ve dosya sistemleri silinecek.\n"
            "Devam etmek istiyor musunuz?",
            QMessageBox.Yes | QMessageBox.No,
            QMessageBox.No,
        )
        if ans != QMessageBox.Yes:
            return

        args = ["write", self.iso_path, dev.get("path")]
        if not self.verify_cb.isChecked():
            args.append("--no-verify")
        cmd = self._helper_cmd(args, privileged=True)
        if not cmd:
            QMessageBox.critical(
                self, "Yetki Hatası",
                "Yönetici yetkisi alınamadı (pkexec/sudo bulunamadı).",
            )
            return

        self.running = True
        self.phase = "preparing"
        self.total = iso_size
        self.buf = ""
        self.progress.setValue(0)
        self.progress.setFormat("%p%")
        self.status_lbl.setText("Yönetici yetkisi isteniyor ve USB hazırlanıyor...")
        self.btn_start.setEnabled(False)
        self.btn_cancel.setEnabled(True)
        self.btn_iso.setEnabled(False)
        self.btn_refresh.setEnabled(False)
        self.device_combo.setEnabled(False)
        self.verify_cb.setEnabled(False)

        self.proc = QProcess(self)
        self.proc.setProcessChannelMode(QProcess.MergedChannels)
        self.proc.readyReadStandardOutput.connect(self._read_output)
        self.proc.finished.connect(self._on_finished)
        self.proc.errorOccurred.connect(self._on_proc_error)
        program = cmd[0]
        self.proc.start(program, cmd[1:])

    def _read_output(self):
        if not self.proc:
            return
        data = bytes(self.proc.readAllStandardOutput()).decode("utf-8", errors="replace")
        self.buf += data.replace("\r", "\n")
        while "\n" in self.buf:
            line, self.buf = self.buf.split("\n", 1)
            line = line.strip()
            if line:
                self._handle_line(line)

    def _handle_line(self, line):
        if line.startswith("PROGRESS"):
            parts = line.split()
            if len(parts) >= 3:
                try:
                    done = int(parts[1])
                    total = int(parts[2]) or self.total or 1
                    self.total = total
                    self.phase = "writing"
                    pct = int(min(100, max(0, done * 100 // total)))
                    self.progress.setValue(pct)
                    self.status_lbl.setText(
                        f"USB'ye yazılıyor... {format_size(done)} / {format_size(total)} (%{pct})"
                    )
                except Exception:
                    pass
        elif line.startswith("VERIFY"):
            parts = line.split()
            if len(parts) >= 3:
                try:
                    done = int(parts[1])
                    total = int(parts[2]) or self.total or 1
                    self.phase = "verifying"
                    pct = int(min(100, max(0, done * 100 // total)))
                    self.progress.setValue(pct)
                    self.status_lbl.setText(
                        f"Doğrulanıyor... {format_size(done)} / {format_size(total)} (%{pct})"
                    )
                except Exception:
                    pass
        elif line == "DONE":
            self.phase = "done"
            self.progress.setValue(100)
            self.status_lbl.setText("Tamamlandı! USB bellek kullanıma hazır.")
        elif line.startswith("ERROR"):
            self.phase = "error"
            msg = line[5:].strip() or "Bilinmeyen hata"
            self.status_lbl.setText("Hata: " + msg)
            self._last_error = msg
        elif line.startswith("Error") or line.startswith("error"):
            self._last_error = line
        elif "polkit" in line.lower() or "authentication" in line.lower() or "dismissed" in line.lower():
            self._stderr_hint = line

    def _on_proc_error(self, err):
        if err == QProcess.FailedToStart:
            self._last_error = "Yardımcı betik başlatılamadı."
            self._finish_ui(False)

    def _on_finished(self, exit_code, exit_status):
        self._read_output()
        if self.buf.strip():
            self._handle_line(self.buf.strip())
            self.buf = ""
        ok = (exit_status == QProcess.NormalExit) and exit_code == 0 and self.phase == "done"
        if not ok:
            if not getattr(self, "_last_error", ""):
                if exit_code == 126:
                    self._last_error = "Yönetici izni iptal edildi veya kimlik doğrulanamadı."
                elif exit_code == 127:
                    self._last_error = "Yardımcı betik veya yetki aracı bulunamadı."
                else:
                    self._last_error = getattr(self, "_stderr_hint", "") or f"İşlem başarısız oldu (kod {exit_code})."
        self._finish_ui(ok)

    def _finish_ui(self, ok):
        self.running = False
        self.proc = None
        self.btn_cancel.setEnabled(False)
        self.btn_start.setEnabled(True)
        self.btn_iso.setEnabled(True)
        self.btn_refresh.setEnabled(True)
        self.device_combo.setEnabled(True)
        self.verify_cb.setEnabled(True)
        if ok:
            self.progress.setValue(100)
            self.status_lbl.setText("Tamamlandı! USB belleği güvenle çıkarabilirsiniz.")
            QMessageBox.information(
                self,
                "USB Yazma Tamamlandı",
                "ISO dosyası USB belleğe başarıyla yazıldı"
                + (" ve doğrulandı." if self.verify_cb.isChecked() else ".")
                + "\n\nUSB belleği güvenle çıkarabilirsiniz.",
            )
        else:
            msg = getattr(self, "_last_error", "") or "USB yazma işlemi tamamlanamadı."
            self.status_lbl.setText("Hata: " + msg)
            QMessageBox.critical(
                self, "USB Yazma Hatası", msg + "\n\nUSB bellek yarım yazılmış olabilir; yeniden deneyin."
            )
        self._last_error = ""
        self._stderr_hint = ""
        self._update_ready()

    def _cancel_write(self):
        if not self.running or not self.proc:
            return
        ans = QMessageBox.warning(
            self, "İşlemi İptal Et",
            "Yazma işlemi iptal edilirse USB bellek yarım/yazılmamış kalabilir.\n"
            "Yine de iptal edilsin mi?",
            QMessageBox.Yes | QMessageBox.No,
            QMessageBox.No,
        )
        if ans != QMessageBox.Yes:
            return
        self.proc.terminate()
        QTimer.singleShot(2500, self._force_kill)

    def _force_kill(self):
        if self.proc and self.proc.state() != QProcess.NotRunning:
            self.proc.kill()

    def closeEvent(self, event):
        if self.running:
            ans = QMessageBox.warning(
                self, "İşlem Sürüyor",
                "USB yazma işlemi devam ediyor. Çıkarsanız USB bellek yarım kalabilir.\n"
                "Yine de çıkmak istiyor musunuz?",
                QMessageBox.Yes | QMessageBox.No,
                QMessageBox.No,
            )
            if ans != QMessageBox.Yes:
                event.ignore()
                return
        event.accept()


def main():
    app = QApplication(sys.argv)
    app.setApplicationName(APP_TITLE)
    app.setDesktopFileName("Meles_USB_Yazici")
    win = MelesUsbWriter()
    win.show()
    return app.exec_()


if __name__ == "__main__":
    sys.exit(main())
