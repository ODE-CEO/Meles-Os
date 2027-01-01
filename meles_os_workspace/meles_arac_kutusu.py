#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
MELES OS - ARAÇ KUTUSU (SİSTEM YÖNETİM MERKEZİ)
Sistem Temizliği, Servis Yöneticisi, Kullanıcı Yöneticisi ve Sistem Bilgisi.
"""

import os
import pwd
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

from PyQt5.QtCore import Qt
from PyQt5.QtGui import QColor, QFont, QIcon, QPalette
from PyQt5.QtWidgets import (
    QApplication,
    QCheckBox,
    QFrame,
    QHBoxLayout,
    QHeaderView,
    QInputDialog,
    QLabel,
    QLineEdit,
    QMainWindow,
    QMessageBox,
    QPushButton,
    QTabWidget,
    QTableWidget,
    QTableWidgetItem,
    QTextEdit,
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
    pal.setColor(QPalette.Highlight, QColor("#38bdf8"))
    pal.setColor(QPalette.HighlightedText, QColor("#000000"))
    app.setPalette(pal)


def format_bytes(size_b: int) -> str:
    if size_b <= 0:
        return "0 B"
    for unit in ("B", "KB", "MB", "GB", "TB"):
        if size_b < 1024:
            return f"{size_b:.1f} {unit}" if unit != "B" else f"{size_b} B"
        size_b /= 1024.0
    return f"{size_b:.1f} PB"


def dir_size(path: Path) -> int:
    total = 0
    try:
        if not path.exists():
            return 0
        for root, _dirs, files in os.walk(path):
            for fn in files:
                try:
                    total += (Path(root) / fn).stat().st_size
                except OSError:
                    pass
    except OSError:
        pass
    return total


def run_privileged(cmd_list, input_text=None):
    """Run command with pkexec/sudo if not root."""
    if os.geteuid() == 0:
        full = cmd_list
    elif shutil.which("pkexec"):
        full = ["pkexec", *cmd_list]
    elif shutil.which("sudo"):
        full = ["sudo", *cmd_list]
    else:
        return 1, "", "Yönetici yetkisi aracı (pkexec/sudo) bulunamadı."
    try:
        res = subprocess.run(
            full,
            input=input_text,
            capture_output=True,
            text=True,
            timeout=60,
        )
        return res.returncode, res.stdout.strip(), res.stderr.strip()
    except Exception as exc:
        return 1, "", str(exc)


class MelesAracKutusu(QMainWindow):
    def __init__(self):
        super().__init__()
        apply_dark_palette()
        self.setWindowTitle("Meles Araç Kutusu — Sistem Yönetim Merkezi")
        self.resize(960, 660)
        self.setStyleSheet(
            """
            QMainWindow, QWidget { background: #000000; color: #f5f5f5; font-family: 'Segoe UI', 'DejaVu Sans', sans-serif; }
            QTabWidget::pane { border: 1px solid #222222; background: #070707; border-radius: 10px; }
            QTabBar::tab { background: #111111; color: #a3a3a3; padding: 10px 18px; margin-right: 4px; border-top-left-radius: 8px; border-top-right-radius: 8px; font-weight: 600; }
            QTabBar::tab:selected { background: #1e293b; color: #38bdf8; }
            QFrame#card { background: #0d0d0d; border: 1px solid #222222; border-radius: 10px; }
            QPushButton { background: #171717; color: #f5f5f5; border: 1px solid #333333; border-radius: 8px; padding: 8px 14px; font-weight: 600; }
            QPushButton:hover { background: #262626; border-color: #525252; }
            QPushButton#primary { background: #0284c7; color: #ffffff; border-color: #38bdf8; }
            QPushButton#primary:hover { background: #0369a1; }
            QPushButton#danger { background: #7f1d1d; color: #fecaca; border-color: #ef4444; }
            QLineEdit, QTextEdit, QTableWidget { background: #0a0a0a; border: 1px solid #262626; border-radius: 8px; padding: 6px; color: #f5f5f5; }
            QHeaderView::section { background: #141414; color: #d4d4d4; padding: 6px; border: none; border-bottom: 1px solid #262626; font-weight: 600; }
            """
        )

        root = QWidget()
        self.setCentralWidget(root)
        vl = QVBoxLayout(root)
        vl.setContentsMargins(18, 16, 18, 16)
        vl.setSpacing(12)

        hdr = QLabel("Meles Araç Kutusu")
        hdr.setFont(QFont("DejaVu Sans", 16, QFont.Bold))
        sub = QLabel("Günlük işler için hızlı araçlar; ayrıntılar Gelişmiş Araçlar altında")
        sub.setStyleSheet("color: #9ca3af; font-size: 12px;")
        vl.addWidget(hdr)
        vl.addWidget(sub)

        self.tabs = QTabWidget()
        # Üst düzey yalnızca iki sekme: basit kullanıcı için Hızlı İşlemler, ayrıntılar için Gelişmiş Araçlar.
        self.tabs.addTab(self._build_quick_tab(), "Hızlı İşlemler")
        self.advanced_tabs = QTabWidget()
        self.advanced_tabs.addTab(self._build_cleanup_tab(), "Sistem Temizliği")
        self.advanced_tabs.addTab(self._build_services_tab(), "Servis Yöneticisi")
        self.advanced_tabs.addTab(self._build_users_tab(), "Kullanıcı Yöneticisi")
        self.advanced_tabs.addTab(self._build_sysinfo_tab(), "Sistem Bilgisi")
        self.tabs.addTab(self.advanced_tabs, "Gelişmiş Araçlar")
        # Geriye dönük uyumluluk: eski kod self.tabs üzerinden gelişmiş sekmelere erişiyorsa
        self.tabs.currentChanged.connect(self._on_top_tab_changed)
        vl.addWidget(self.tabs, 1)

        self._scan_cleanup()
        self._load_services()
        self._load_users()
        self._load_sysinfo()
        self._refresh_quick_hw()

    # ------------------------------------------------------------------
    # 0. HIZLI İŞLEMLER (varsayılan sekmeler)
    # ------------------------------------------------------------------
    def _build_quick_tab(self):
        w = QWidget()
        vl = QVBoxLayout(w)
        vl.setContentsMargins(16, 16, 16, 16)
        vl.setSpacing(12)

        # --- USB'ye ISO Yaz ---
        usb_card = QFrame()
        usb_card.setObjectName("card")
        ul = QVBoxLayout(usb_card)
        ul.setSpacing(8)
        ut = QLabel("USB'ye ISO Yaz")
        ut.setStyleSheet("font-size: 14px; font-weight: 700; color: #38bdf8;")
        ud = QLabel(
            "Meles OS veya başka bir Linux ISO dosyasını seçtiğiniz USB belleğe güvenle yazın. "
            "İşlem yalnızca çıkarılabilir USB disklerde çalışır; dahili diskler ve canlı medya korunur."
        )
        ud.setStyleSheet("color: #9ca3af; font-size: 12px;")
        ud.setWordWrap(True)
        usb_btn = QPushButton("USB'ye ISO Yazmayı Başlat")
        usb_btn.setObjectName("primary")
        usb_btn.clicked.connect(self._launch_usb_writer)
        ul.addWidget(ut)
        ul.addWidget(ud)
        ul.addWidget(usb_btn, 0, Qt.AlignLeft)
        vl.addWidget(usb_card)

        # --- Hızlı Temizlik ---
        clean_card = QFrame()
        clean_card.setObjectName("card")
        cl = QVBoxLayout(clean_card)
        cl.setSpacing(8)
        ct = QLabel("Hızlı Temizlik")
        ct.setStyleSheet("font-size: 14px; font-weight: 700; color: #38bdf8;")
        cd = QLabel(
            "APT paket önbelleği, eski sistem günlükleri ve küçük resim önbelleğini tek tıkla temizler. "
            "Çöp kutusuna dokunmaz."
        )
        cd.setStyleSheet("color: #9ca3af; font-size: 12px;")
        cd.setWordWrap(True)
        self.quick_clean_status = QLabel("Taranıyor...")
        self.quick_clean_status.setStyleSheet("color: #f5f5f5; font-size: 12px;")
        qc_btn = QPushButton("Hızlı Temizlik Yap")
        qc_btn.setObjectName("primary")
        qc_btn.clicked.connect(self._quick_cleanup)
        cl.addWidget(ct)
        cl.addWidget(cd)
        cl.addWidget(self.quick_clean_status)
        cl.addWidget(qc_btn, 0, Qt.AlignLeft)
        vl.addWidget(clean_card)

        # --- Donanım Profili ---
        hw_card = QFrame()
        hw_card.setObjectName("card")
        hl = QVBoxLayout(hw_card)
        hl.setSpacing(8)
        ht = QLabel("Donanım Denetimi ve Profil")
        ht.setStyleSheet("font-size: 14px; font-weight: 700; color: #38bdf8;")
        self.quick_hw_lbl = QLabel("Donanım profili okunuyor...")
        self.quick_hw_lbl.setStyleSheet("color: #d4d4d4; font-size: 12px;")
        self.quick_hw_lbl.setWordWrap(True)
        hw_row = QHBoxLayout()
        hw_ref = QPushButton("↻  Yenile")
        hw_ref.clicked.connect(self._refresh_quick_hw)
        hw_rep = QPushButton("Ayrıntılı Sistem Raporu")
        hw_rep.clicked.connect(self._open_sysinfo)
        hw_row.addWidget(hw_ref)
        hw_row.addWidget(hw_rep)
        hw_row.addStretch(1)
        hl.addWidget(ht)
        hl.addWidget(self.quick_hw_lbl)
        hl.addLayout(hw_row)
        vl.addWidget(hw_card)

        vl.addStretch(1)
        return w

    def _on_top_tab_changed(self, idx: int):
        if idx == 0:
            self._refresh_quick_hw()

    def _refresh_quick_hw(self):
        if not hasattr(self, "quick_hw_lbl"):
            return
        data = {}
        hw_script = next(
            (c for c in (
                Path("/usr/local/bin/meles-donanim-denetimi.sh"),
                Path(__file__).resolve().parent / "meles_donanim_denetimi.sh",
                Path("/home/yagiz/meles_os_workspace/meles_donanim_denetimi.sh"),
            ) if c.is_file()),
            None,
        )
        if hw_script is not None:
            try:
                r = subprocess.run(
                    ["/bin/bash", str(hw_script), "--json"],
                    capture_output=True, text=True, timeout=5,
                )
                if r.returncode == 0 and r.stdout.strip():
                    import json as _json
                    data = _json.loads(r.stdout.strip().splitlines()[-1])
            except Exception:
                data = {}
        if not data:
            for pf in (Path("/run/meles-donanim-profili"), Path("/etc/meles-donanim-profili")):
                try:
                    for line in pf.read_text(encoding="utf-8", errors="ignore").splitlines():
                        if "=" in line:
                            k, v = line.split("=", 1)
                            data[k.strip()] = v.strip()
                    if data:
                        break
                except Exception:
                    continue
        if data:
            profil = data.get("profil_adi") or data.get("PROFIL_ADI") or data.get("profil") or "Bilinmiyor"
            ram = data.get("ram_mb") or data.get("RAM_MB") or "?"
            cpu = data.get("cpu") or data.get("CPU_CEKIRDEK") or "?"
            disk = data.get("disk_gb") or data.get("DISK_GB") or "?"
            onerilen = data.get("onerilen_masaustu_adi") or data.get("ONERILEN_MASAUSTU_ADI") or data.get("onerilen_masaustu") or "?"
            dkm = str(data.get("dusuk_kaynak_modu", data.get("DUSUK_KAYNAK_MODU", ""))).lower() in ("1", "true")
            self.quick_hw_lbl.setText(
                f"Profil: {profil}  •  RAM: {ram} MB  •  CPU: {cpu} çekirdek  •  Disk: {disk} GB\n"
                f"Önerilen masaüstü: {onerilen}  •  Düşük Kaynak Modu: {'Açık' if dkm else 'Kapalı'}"
            )
        else:
            self.quick_hw_lbl.setText("Donanım profili henüz hesaplanmamış. 'Yenile' düğmesine basabilirsiniz.")
        # Hızlı temizlik durum metnini güncelle
        try:
            apt_sz = dir_size(Path("/var/cache/apt/archives"))
            thumb_sz = dir_size(Path.home() / ".cache/thumbnails")
            self.quick_clean_status.setText(
                f"Temizlenebilir: APT {format_bytes(apt_sz)}  •  Küçük resim {format_bytes(thumb_sz)}"
            )
        except Exception:
            pass

    def _launch_usb_writer(self):
        candidates = [
            shutil.which("meles_usb_yazici.py") or "",
            "/usr/local/bin/meles_usb_yazici.py",
            str(Path(__file__).resolve().parent / "meles_usb_yazici.py"),
        ]
        script = next((c for c in candidates if c and Path(c).is_file()), "")
        if not script:
            QMessageBox.warning(self, "USB Yazıcı", "Meles USB Yazıcı uygulaması bulunamadı.")
            return
        try:
            if os.access(script, os.X_OK):
                subprocess.Popen([script])
            else:
                subprocess.Popen([sys.executable, script])
        except Exception as exc:
            QMessageBox.warning(self, "USB Yazıcı", f"Uygulama başlatılamadı:\n{exc}")

    def _quick_cleanup(self):
        self.chk_apt.setChecked(True)
        self.chk_journal.setChecked(True)
        self.chk_thumbs.setChecked(True)
        self.chk_trash.setChecked(False)
        self._run_cleanup()
        self._refresh_quick_hw()

    def _open_sysinfo(self):
        self.tabs.setCurrentIndex(1)
        self.advanced_tabs.setCurrentIndex(3)
        self._load_sysinfo()

    # ------------------------------------------------------------------
    # 1. SİSTEM TEMİZLİĞİ
    # ------------------------------------------------------------------
    def _build_cleanup_tab(self):
        w = QWidget()
        vl = QVBoxLayout(w)
        vl.setContentsMargins(16, 16, 16, 16)
        vl.setSpacing(12)

        card = QFrame()
        card.setObjectName("card")
        cl = QVBoxLayout(card)
        cl.setSpacing(10)

        self.chk_apt = QCheckBox("APT paket önbelleğini temizle (/var/cache/apt/archives)")
        self.chk_apt.setChecked(True)
        self.chk_journal = QCheckBox("Eski sistem günlüklerini temizle (journalctl --vacuum-time=3d)")
        self.chk_journal.setChecked(True)
        self.chk_thumbs = QCheckBox("Kullanıcı küçük resim önbelleğini temizle (~/.cache/thumbnails)")
        self.chk_thumbs.setChecked(True)
        self.chk_trash = QCheckBox("Çöp kutusunu boşalt (~/.local/share/Trash)")
        self.chk_trash.setChecked(False)

        for cb in (self.chk_apt, self.chk_journal, self.chk_thumbs, self.chk_trash):
            cl.addWidget(cb)

        self.cleanup_status_lbl = QLabel("Önbellek boyutları taranıyor...")
        self.cleanup_status_lbl.setStyleSheet("color: #38bdf8; font-weight: 600;")
        cl.addWidget(self.cleanup_status_lbl)

        btn_row = QHBoxLayout()
        scan_btn = QPushButton("↻  Yeniden Tara")
        scan_btn.clicked.connect(self._scan_cleanup)
        clean_btn = QPushButton("Seçilenleri Temizle")
        clean_btn.setObjectName("primary")
        clean_btn.clicked.connect(self._run_cleanup)
        btn_row.addWidget(scan_btn)
        btn_row.addWidget(clean_btn)
        btn_row.addStretch(1)
        cl.addLayout(btn_row)

        vl.addWidget(card)
        vl.addStretch(1)
        return w

    def _scan_cleanup(self):
        apt_sz = dir_size(Path("/var/cache/apt/archives"))
        thumb_sz = dir_size(Path.home() / ".cache/thumbnails")
        trash_sz = dir_size(Path.home() / ".local/share/Trash")
        self.chk_apt.setText(f"APT paket önbelleğini temizle ({format_bytes(apt_sz)})")
        self.chk_thumbs.setText(f"Kullanıcı küçük resim önbelleğini temizle ({format_bytes(thumb_sz)})")
        self.chk_trash.setText(f"Çöp kutusunu boşalt ({format_bytes(trash_sz)})")
        total = apt_sz + thumb_sz + trash_sz
        self.cleanup_status_lbl.setText(f"Tespit edilen temizlenebilir alan: {format_bytes(total)}")

    def _run_cleanup(self):
        if self.chk_thumbs.isChecked():
            tdir = Path.home() / ".cache/thumbnails"
            if tdir.exists():
                shutil.rmtree(tdir, ignore_errors=True)
                tdir.mkdir(parents=True, exist_ok=True)
        if self.chk_trash.isChecked():
            for sub in ("files", "info"):
                p = Path.home() / ".local/share/Trash" / sub
                if p.exists():
                    shutil.rmtree(p, ignore_errors=True)
                    p.mkdir(parents=True, exist_ok=True)

        root_cmds = []
        if self.chk_apt.isChecked():
            root_cmds.append("apt-get clean")
        if self.chk_journal.isChecked():
            root_cmds.append("journalctl --vacuum-time=3d")

        if root_cmds:
            rc, _out, err = run_privileged(["bash", "-c", " && ".join(root_cmds)])
            if rc != 0:
                QMessageBox.warning(self, "Temizlik Uyarısı", f"Bazı sistem temizliği adımları tamamlanamadı:\n{err}")
                self._scan_cleanup()
                return

        self._scan_cleanup()
        if hasattr(self, "_refresh_quick_hw"):
            self._refresh_quick_hw()
        QMessageBox.information(self, "Temizlik Tamamlandı", "Seçilen önbellek ve geçici dosyalar temizlendi.")

    # ------------------------------------------------------------------
    # 2. SERVİS YÖNETİCİSİ
    # ------------------------------------------------------------------
    def _build_services_tab(self):
        w = QWidget()
        vl = QVBoxLayout(w)
        vl.setContentsMargins(16, 16, 16, 16)
        vl.setSpacing(10)

        top = QHBoxLayout()
        self.srv_search = QLineEdit()
        self.srv_search.setPlaceholderText("Servis ara (ör. ssh, bluetooth, cups, docker)...")
        self.srv_search.textChanged.connect(self._filter_services)
        ref_btn = QPushButton("↻  Yenile")
        ref_btn.clicked.connect(self._load_services)
        top.addWidget(self.srv_search, 1)
        top.addWidget(ref_btn)
        vl.addLayout(top)

        self.srv_table = QTableWidget(0, 3)
        self.srv_table.setHorizontalHeaderLabels(["Servis Adı", "Başlangıç Durumu", "Çalışma Durumu"])
        self.srv_table.horizontalHeader().setSectionResizeMode(0, QHeaderView.Stretch)
        self.srv_table.setSelectionBehavior(QTableWidget.SelectRows)
        self.srv_table.setEditTriggers(QTableWidget.NoEditTriggers)
        vl.addWidget(self.srv_table, 1)

        btns = QHBoxLayout()
        for label, action in (
            ("Başlat", "start"),
            ("Durdur", "stop"),
            ("Yeniden Başlat", "restart"),
            ("Açılışta Etkinleştir", "enable"),
            ("Açılışta Devre Dışı Bırak", "disable"),
        ):
            b = QPushButton(label)
            b.clicked.connect(lambda _c=False, a=action: self._service_action(a))
            btns.addWidget(b)
        btns.addStretch(1)
        vl.addLayout(btns)
        return w

    def _load_services(self):
        self._services_data = []
        try:
            r = subprocess.run(
                ["systemctl", "list-unit-files", "--type=service", "--no-legend", "--no-pager"],
                capture_output=True, text=True, timeout=5,
            )
            active_set = set()
            r2 = subprocess.run(
                ["systemctl", "list-units", "--type=service", "--state=running", "--no-legend", "--no-pager"],
                capture_output=True, text=True, timeout=5,
            )
            if r2.returncode == 0:
                for line in r2.stdout.splitlines():
                    parts = line.split()
                    if parts:
                        active_set.add(parts[0])
            if r.returncode == 0:
                for line in r.stdout.splitlines():
                    parts = line.split()
                    if len(parts) >= 2:
                        unit, state = parts[0], parts[1]
                        running = "Çalışıyor" if unit in active_set else "Duruyor"
                        self._services_data.append((unit, state, running))
        except Exception:
            pass
        self._filter_services()

    def _filter_services(self):
        q = self.srv_search.text().strip().lower()
        rows = [s for s in getattr(self, "_services_data", []) if not q or q in s[0].lower()]
        self.srv_table.setRowCount(len(rows))
        for i, (unit, state, running) in enumerate(rows):
            self.srv_table.setItem(i, 0, QTableWidgetItem(unit))
            self.srv_table.setItem(i, 1, QTableWidgetItem(state))
            self.srv_table.setItem(i, 2, QTableWidgetItem(running))

    def _service_action(self, action: str):
        row = self.srv_table.currentRow()
        if row < 0:
            QMessageBox.information(self, "Servis Seçin", "Lütfen listeden bir servis seçin.")
            return
        unit = self.srv_table.item(row, 0).text()
        rc, _out, err = run_privileged(["systemctl", action, unit])
        if rc != 0:
            QMessageBox.warning(self, "Servis İşlemi Başarısız", err or f"systemctl {action} {unit} başarısız oldu.")
        self._load_services()

    # ------------------------------------------------------------------
    # 3. KULLANICI YÖNETİCİSİ
    # ------------------------------------------------------------------
    def _build_users_tab(self):
        w = QWidget()
        vl = QVBoxLayout(w)
        vl.setContentsMargins(16, 16, 16, 16)
        vl.setSpacing(10)

        self.user_table = QTableWidget(0, 4)
        self.user_table.setHorizontalHeaderLabels(["Kullanıcı Adı", "UID", "Ev Dizini", "Yönetici (sudo)"])
        self.user_table.horizontalHeader().setSectionResizeMode(2, QHeaderView.Stretch)
        self.user_table.setSelectionBehavior(QTableWidget.SelectRows)
        self.user_table.setEditTriggers(QTableWidget.NoEditTriggers)
        vl.addWidget(self.user_table, 1)

        btns = QHBoxLayout()
        add_btn = QPushButton("＋  Yeni Kullanıcı Ekle")
        add_btn.setObjectName("primary")
        add_btn.clicked.connect(self._add_user)
        pw_btn = QPushButton("Şifre Değiştir")
        pw_btn.clicked.connect(self._change_user_pw)
        sudo_btn = QPushButton("Yönetici (sudo) Yetkisi Aç/Kapat")
        sudo_btn.clicked.connect(self._toggle_user_sudo)
        del_btn = QPushButton("Kullanıcıyı Sil")
        del_btn.setObjectName("danger")
        del_btn.clicked.connect(self._delete_user)
        for b in (add_btn, pw_btn, sudo_btn, del_btn):
            btns.addWidget(b)
        btns.addStretch(1)
        vl.addLayout(btns)
        return w

    def _load_users(self):
        sudo_members = set()
        try:
            out = subprocess.run(["getent", "group", "sudo"], capture_output=True, text=True, timeout=3)
            if out.returncode == 0 and ":" in out.stdout:
                members = out.stdout.strip().split(":")[-1]
                sudo_members = {m.strip() for m in members.split(",") if m.strip()}
        except Exception:
            pass

        users = [u for u in pwd.getpwall() if 1000 <= u.pw_uid < 60000]
        self.user_table.setRowCount(len(users))
        for i, u in enumerate(users):
            self.user_table.setItem(i, 0, QTableWidgetItem(u.pw_name))
            self.user_table.setItem(i, 1, QTableWidgetItem(str(u.pw_uid)))
            self.user_table.setItem(i, 2, QTableWidgetItem(u.pw_dir))
            self.user_table.setItem(i, 3, QTableWidgetItem("Evet" if u.pw_name in sudo_members else "Hayır"))

    def _add_user(self):
        uname, ok = QInputDialog.getText(self, "Yeni Kullanıcı", "Kullanıcı adı (küçük harf, boşluksuz):")
        uname = uname.strip()
        if not ok or not uname:
            return
        if not re.match(r"^[a-z_][a-z0-9_-]{0,31}$", uname):
            QMessageBox.warning(
                self,
                "Geçersiz Kullanıcı Adı",
                "Kullanıcı adı küçük harf veya '_' ile başlamalı; yalnızca küçük harf, rakam, '-' ve '_' içermelidir.",
            )
            return
        pw, ok2 = QInputDialog.getText(self, "Kullanıcı Şifresi", f"{uname} için şifre:", QLineEdit.Password)
        if not ok2 or not pw:
            return
        rc, _o, err = run_privileged(["useradd", "-m", "-s", "/bin/bash", uname])
        if rc != 0:
            QMessageBox.warning(self, "Hata", err or "Kullanıcı oluşturulamadı.")
            self._load_users()
            return
        rc, _o, err = run_privileged(["chpasswd"], input_text=f"{uname}:{pw}\n")
        if rc != 0:
            QMessageBox.warning(self, "Hata", err or "Kullanıcı şifresi belirlenemedi.")
        self._load_users()

    def _selected_user(self):
        row = self.user_table.currentRow()
        if row < 0:
            QMessageBox.information(self, "Kullanıcı Seçin", "Lütfen listeden bir kullanıcı seçin.")
            return None, None
        return self.user_table.item(row, 0).text(), self.user_table.item(row, 3).text()

    def _change_user_pw(self):
        uname, _ = self._selected_user()
        if not uname:
            return
        pw, ok = QInputDialog.getText(self, "Şifre Değiştir", f"{uname} için yeni şifre:", QLineEdit.Password)
        if not ok or not pw:
            return
        rc, _o, err = run_privileged(["chpasswd"], input_text=f"{uname}:{pw}\n")
        if rc != 0:
            QMessageBox.warning(self, "Hata", err or "Şifre değiştirilemedi.")
        else:
            QMessageBox.information(self, "Başarılı", f"{uname} şifresi güncellendi.")

    def _toggle_user_sudo(self):
        uname, is_sudo = self._selected_user()
        if not uname:
            return
        if is_sudo == "Evet":
            rc, _o, err = run_privileged(["gpasswd", "-d", uname, "sudo"])
        else:
            rc, _o, err = run_privileged(["usermod", "-aG", "sudo", uname])
        if rc != 0:
            QMessageBox.warning(self, "Hata", err or "Grup güncellenemedi.")
        self._load_users()

    def _delete_user(self):
        uname, _ = self._selected_user()
        if not uname:
            return
        if uname == os.environ.get("USER"):
            QMessageBox.warning(self, "Engellendi", "Şu an oturum açmış kullanıcı silinemez.")
            return
        ans = QMessageBox.warning(
            self, "Kullanıcıyı Sil",
            f"'{uname}' kullanıcısı silinsin mi? (Ev dizini korunur)",
            QMessageBox.Yes | QMessageBox.No, QMessageBox.No,
        )
        if ans != QMessageBox.Yes:
            return
        rc, _o, err = run_privileged(["userdel", uname])
        if rc != 0:
            QMessageBox.warning(self, "Hata", err or "Kullanıcı silinemedi.")
        self._load_users()

    # ------------------------------------------------------------------
    # 4. SİSTEM BİLGİSİ
    # ------------------------------------------------------------------
    def _build_sysinfo_tab(self):
        w = QWidget()
        vl = QVBoxLayout(w)
        vl.setContentsMargins(16, 16, 16, 16)
        vl.setSpacing(10)

        self.sysinfo_text = QTextEdit()
        self.sysinfo_text.setReadOnly(True)
        self.sysinfo_text.setStyleSheet("font-family: monospace; font-size: 12px;")
        vl.addWidget(self.sysinfo_text, 1)

        btns = QHBoxLayout()
        ref = QPushButton("↻  Raporu Yenile")
        ref.clicked.connect(self._load_sysinfo)
        copy_btn = QPushButton("Panoya Kopyala")
        copy_btn.setObjectName("primary")
        copy_btn.clicked.connect(self._copy_sysinfo)
        btns.addWidget(ref)
        btns.addWidget(copy_btn)
        btns.addStretch(1)
        vl.addLayout(btns)
        return w

    def _load_sysinfo(self):
        lines = []
        def _cmd(c):
            try:
                r = subprocess.run(c, capture_output=True, text=True, timeout=3)
                return r.stdout.strip()
            except Exception:
                return ""

        lines.append("=== MELES OS SİSTEM RAPORU ===")
        lines.append(f"Çekirdek      : {_cmd(['uname', '-srm'])}")
        lines.append(f"Masaüstü      : {os.environ.get('XDG_CURRENT_DESKTOP', 'Bilinmiyor')}")
        lines.append(f"Kullanıcı     : {os.environ.get('USER', '')}")
        lscpu = _cmd(["lscpu"])
        for ln in lscpu.splitlines():
            if "Model name:" in ln or "CPU(s):" in ln:
                lines.append(ln.strip())
        lines.append("\n--- Bellek (free -h) ---")
        lines.append(_cmd(["free", "-h"]))
        lines.append("\n--- Diskler (lsblk) ---")
        lines.append(_cmd(["lsblk", "-o", "NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT"]))
        lines.append("\n--- Ekran Kartı (lspci) ---")
        lspci = _cmd(["lspci"])
        for ln in lspci.splitlines():
            if any(k in ln for k in ("VGA", "3D", "Display")):
                lines.append(ln)
        self.sysinfo_text.setPlainText("\n".join(lines))

    def _copy_sysinfo(self):
        QApplication.clipboard().setText(self.sysinfo_text.toPlainText())
        QMessageBox.information(self, "Kopyalandı", "Sistem raporu panoya kopyalandı.")


def main():
    app = QApplication(sys.argv)
    win = MelesAracKutusu()
    win.show()
    sys.exit(app.exec_())


if __name__ == "__main__":
    main()
