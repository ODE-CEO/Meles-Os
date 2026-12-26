#!/usr/bin/env python3
# -*- coding: utf-8 -*-
# ==============================================================================
# MELES OS: MODERN KARŞILAMA VE BAŞLANGIÇ MERKEZİ (PyQt5 Titanium Edition)
# ==============================================================================

import os
import platform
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

from datetime import datetime

from PyQt5.QtCore import Qt, QSize
from PyQt5.QtGui import QColor, QFont, QIcon, QPalette, QPixmap
from PyQt5.QtWidgets import (
    QApplication,
    QCheckBox,
    QFrame,
    QGridLayout,
    QHBoxLayout,
    QLabel,
    QMainWindow,
    QMessageBox,
    QPushButton,
    QScrollArea,
    QSizePolicy,
    QStackedWidget,
    QVBoxLayout,
    QWidget,
)

SCRIPT_DIR = Path(globals().get("__file__", sys.argv[0] if sys.argv else "/usr/local/share/meles_karsilama/meles_karsilama_ui.py")).resolve().parent
BELGELER_DIR = SCRIPT_DIR / "belgeler"
AUTOSTART_FILE = Path.home() / ".config/autostart/meles-karsilama.desktop"
FIRST_RUN_FLAG = Path.home() / ".config/meles-karsilama-goruldu"
VERSION_FILE = Path("/etc/meles-version")


def get_os_version() -> str:
    try:
        if VERSION_FILE.is_file():
            txt = VERSION_FILE.read_text(encoding="utf-8").strip()
            if txt:
                return txt
    except Exception:
        pass
    return "26S03"


def get_desktop_name() -> str:
    xdg = os.environ.get("XDG_CURRENT_DESKTOP", "").strip()
    if xdg:
        return xdg
    sess = os.environ.get("DESKTOP_SESSION", "").strip()
    return sess if sess else "Masaüstü"


def get_memory_info() -> str:
    try:
        with open("/proc/meminfo", "r", encoding="utf-8") as f:
            for line in f:
                if line.startswith("MemTotal:"):
                    kb = int(line.split()[1])
                    return f"{kb / (1024 * 1024):.1f} GB"
    except Exception:
        pass
    return "Bilinmiyor"


def get_uptime() -> str:
    try:
        out = subprocess.run(
            ["uptime", "-p"], capture_output=True, text=True, timeout=2
        )
        if out.returncode == 0 and out.stdout.strip():
            return out.stdout.strip().replace("up ", "")
    except Exception:
        pass
    return "Yeni başladı"


def find_logo_path() -> str:
    for candidate in (
        Path("/usr/share/icons/meleslogo.png"),
        Path("/usr/local/share/meles_kurulum/meleslogo.png"),
        SCRIPT_DIR.parent / "meleslogo.png",
        Path("/home/yagiz/meles_os_workspace/meleslogo.png"),
    ):
        if candidate.is_file():
            return str(candidate)
    return ""


def open_document(filename: str, glob_pattern: str, parent=None):
    target = BELGELER_DIR / filename
    if target.is_file():
        subprocess.Popen(["xdg-open", str(target)], start_new_session=True)
        return
    if BELGELER_DIR.is_dir():
        matches = sorted(BELGELER_DIR.glob(glob_pattern))
        if matches and matches[0].is_file():
            subprocess.Popen(["xdg-open", str(matches[0])], start_new_session=True)
            return
    QMessageBox.warning(
        parent,
        "Belge Bulunamadı",
        f"Belge dosyası tespit edilemedi:\n{target}\n\n"
        "Lütfen 'belgeler' klasörünü kontrol edin.",
    )


def _is_elf_binary(path: str) -> bool:
    try:
        with open(path, "rb") as f:
            return f.read(4) == b"\x7fELF"
    except Exception:
        return False


def launch_first_available(commands, parent=None, error_title="Uygulama", error_msg=None):
    for cmd in commands:
        if not cmd:
            continue
        exe = cmd[0]
        if os.path.isabs(exe):
            if os.path.isfile(exe):
                if _is_elf_binary(exe):
                    subprocess.Popen(cmd, start_new_session=True)
                elif exe.endswith(".py"):
                    subprocess.Popen(["python3", *cmd], start_new_session=True)
                elif exe.endswith(".sh") and not os.access(exe, os.X_OK):
                    subprocess.Popen(["bash", *cmd], start_new_session=True)
                else:
                    subprocess.Popen(cmd, start_new_session=True)
                return
        elif shutil.which(exe):
            subprocess.Popen(cmd, start_new_session=True)
            return
    QMessageBox.information(
        parent,
        error_title,
        error_msg or f"{error_title} bu oturumda bulunamadı.",
    )


def _rgba(hex_color: str, alpha: int) -> str:
    c = QColor(hex_color)
    return f"rgba({c.red()}, {c.green()}, {c.blue()}, {alpha})"


def _greeting() -> str:
    hour = datetime.now().hour
    if hour < 6:
        return "İyi geceler"
    if hour < 12:
        return "Günaydın"
    if hour < 18:
        return "İyi günler"
    return "İyi akşamlar"


def apply_dark_palette(app):
    pal = QPalette()
    pal.setColor(QPalette.Window, QColor("#060a12"))
    pal.setColor(QPalette.WindowText, QColor("#f1f5f9"))
    pal.setColor(QPalette.Base, QColor("#0b1220"))
    pal.setColor(QPalette.AlternateBase, QColor("#111a2c"))
    pal.setColor(QPalette.Text, QColor("#f1f5f9"))
    pal.setColor(QPalette.Button, QColor("#111a2c"))
    pal.setColor(QPalette.ButtonText, QColor("#f1f5f9"))
    pal.setColor(QPalette.Highlight, QColor("#38bdf8"))
    pal.setColor(QPalette.HighlightedText, QColor("#04070d"))
    app.setPalette(pal)


class ActionCard(QPushButton):
    def __init__(self, title: str, desc: str, badge_text: str, accent: str, on_click, parent=None):
        super().__init__(parent)
        self.setObjectName("actionCard")
        self.setCursor(Qt.PointingHandCursor)
        self.setMinimumHeight(98)
        self.setSizePolicy(QSizePolicy.Expanding, QSizePolicy.Fixed)
        self.clicked.connect(on_click)

        lay = QHBoxLayout(self)
        lay.setContentsMargins(0, 0, 0, 0)
        lay.setSpacing(0)

        accent_bar = QFrame()
        accent_bar.setFixedWidth(4)
        accent_bar.setStyleSheet(
            f"background: {accent}; border: none; border-top-left-radius: 14px;"
            " border-bottom-left-radius: 14px;"
        )
        accent_bar.setAttribute(Qt.WA_TransparentForMouseEvents, True)
        lay.addWidget(accent_bar)

        inner = QHBoxLayout()
        inner.setContentsMargins(14, 12, 16, 12)
        inner.setSpacing(14)
        lay.addLayout(inner, 1)

        badge = QLabel(badge_text)
        badge.setFixedSize(46, 46)
        badge.setAlignment(Qt.AlignCenter)
        badge.setAttribute(Qt.WA_TransparentForMouseEvents, True)
        badge.setStyleSheet(
            f"background: {_rgba(accent, 38)}; color: {accent};"
            f" border: 1px solid {_rgba(accent, 95)}; border-radius: 13px;"
            " font-size: 17px; font-weight: 800;"
        )
        inner.addWidget(badge, 0, Qt.AlignVCenter)

        text_col = QVBoxLayout()
        text_col.setSpacing(3)
        t_lbl = QLabel(title)
        t_lbl.setObjectName("cardTitle")
        t_lbl.setAttribute(Qt.WA_TransparentForMouseEvents, True)
        d_lbl = QLabel(desc)
        d_lbl.setObjectName("cardDesc")
        d_lbl.setWordWrap(True)
        d_lbl.setAttribute(Qt.WA_TransparentForMouseEvents, True)
        text_col.addWidget(t_lbl)
        text_col.addWidget(d_lbl)
        inner.addLayout(text_col, 1)

        arrow = QLabel("→")
        arrow.setObjectName("cardArrow")
        arrow.setFixedSize(30, 30)
        arrow.setAlignment(Qt.AlignCenter)
        arrow.setAttribute(Qt.WA_TransparentForMouseEvents, True)
        inner.addWidget(arrow, 0, Qt.AlignVCenter)


class MelesWelcomeWindow(QMainWindow):
    def __init__(self):
        super().__init__()
        self.version = get_os_version()
        self.setWindowTitle("Meles OS Karşılama Merkezi")
        self.resize(1060, 720)
        self.setMinimumSize(880, 600)

        logo = find_logo_path()
        self.logo_path = logo
        if logo:
            self.setWindowIcon(QIcon(logo))

        self._apply_styles()
        self._build_ui(logo)

    def _apply_styles(self):
        self.setStyleSheet(
            """
            QMainWindow, QWidget#root {
                background: qlineargradient(x1:0, y1:0, x2:1, y2:1,
                    stop:0 #050912, stop:0.48 #0a1120, stop:1 #101a2f);
                color: #f1f5f9;
                font-family: "Inter", "DejaVu Sans", "Noto Sans", sans-serif;
            }
            QFrame#sidebar {
                background: qlineargradient(x1:0, y1:0, x2:0, y2:1,
                    stop:0 rgba(9, 15, 28, 0.96), stop:1 rgba(6, 11, 20, 0.96));
                border-right: 1px solid rgba(148, 163, 184, 0.14);
            }
            QFrame#brandBox {
                background: rgba(15, 23, 42, 0.70);
                border: 1px solid rgba(148, 163, 184, 0.16);
                border-radius: 16px;
            }
            QFrame#logoGlow {
                background: qlineargradient(x1:0, y1:0, x2:1, y2:1,
                    stop:0 rgba(56, 189, 248, 0.26), stop:1 rgba(129, 140, 248, 0.20));
                border: 1px solid rgba(56, 189, 248, 0.42);
                border-radius: 13px;
            }
            QLabel#brandTitle { font-size: 17px; font-weight: 800; letter-spacing: 1.6px; color: #f8fafc; }
            QLabel#brandSub { font-size: 11px; color: #7dd3fc; font-weight: 600; letter-spacing: 0.4px; }
            QLabel#sideCaption {
                font-size: 10px; font-weight: 800; letter-spacing: 1.8px;
                color: #64748b; padding: 2px 4px;
            }
            QPushButton#navBtn {
                text-align: left;
                padding: 11px 14px;
                border-radius: 10px;
                border: 1px solid transparent;
                border-left: 3px solid transparent;
                background: transparent;
                color: #cbd5e1;
                font-size: 13px;
                font-weight: 600;
            }
            QPushButton#navBtn:hover {
                background: rgba(56, 189, 248, 0.08);
                color: #f8fafc;
            }
            QPushButton#navBtn:checked {
                background: qlineargradient(x1:0, y1:0, x2:1, y2:0,
                    stop:0 rgba(56, 189, 248, 0.22), stop:1 rgba(56, 189, 248, 0.05));
                border-left: 3px solid #38bdf8;
                color: #ffffff;
            }
            QFrame#sideCard {
                background: rgba(15, 23, 42, 0.60);
                border: 1px solid rgba(148, 163, 184, 0.14);
                border-radius: 14px;
            }
            QLabel#sideHint { font-size: 11px; color: #7c8ea6; }
            QFrame#heroCard {
                background: qlineargradient(x1:0, y1:0, x2:1, y2:0.9,
                    stop:0 rgba(14, 165, 233, 0.22), stop:0.55 rgba(79, 70, 229, 0.16), stop:1 rgba(15, 23, 42, 0.55));
                border: 1px solid rgba(56, 189, 248, 0.34);
                border-radius: 20px;
            }
            QFrame#statTile {
                background: rgba(5, 10, 20, 0.42);
                border: 1px solid rgba(148, 163, 184, 0.16);
                border-radius: 11px;
            }
            QLabel#statKey {
                font-size: 9px; font-weight: 800; letter-spacing: 1.2px; color: #7c93ad;
            }
            QLabel#statVal { font-size: 12px; font-weight: 700; color: #e2e8f0; }
            QFrame#infoBox {
                background: rgba(13, 21, 36, 0.80);
                border: 1px solid rgba(148, 163, 184, 0.16);
                border-radius: 16px;
            }
            QFrame#infoRowLine {
                background: rgba(148, 163, 184, 0.10);
                border: none;
                max-height: 1px;
            }
            QPushButton#actionCard {
                text-align: left;
                background: qlineargradient(x1:0, y1:0, x2:1, y2:1,
                    stop:0 rgba(17, 26, 44, 0.88), stop:1 rgba(12, 19, 33, 0.88));
                border: 1px solid rgba(148, 163, 184, 0.16);
                border-radius: 14px;
                padding: 0;
            }
            QPushButton#actionCard:hover {
                background: qlineargradient(x1:0, y1:0, x2:1, y2:1,
                    stop:0 rgba(26, 39, 63, 0.96), stop:1 rgba(16, 26, 45, 0.96));
                border: 1px solid rgba(56, 189, 248, 0.62);
            }
            QPushButton#actionCard:pressed {
                background: rgba(14, 165, 233, 0.24);
            }
            QPushButton#primaryBtn {
                background: qlineargradient(x1:0, y1:0, x2:1, y2:0,
                    stop:0 #38bdf8, stop:1 #60a5fa);
                color: #04070d;
                border: none;
                border-radius: 11px;
                padding: 11px 18px;
                font-size: 13px;
                font-weight: 800;
            }
            QPushButton#primaryBtn:hover { background: #7dd3fc; }
            QPushButton#primaryBtn:pressed { background: #0ea5e9; }
            QPushButton#secondaryBtn {
                background: rgba(255, 255, 255, 0.05);
                color: #e2e8f0;
                border: 1px solid rgba(148, 163, 184, 0.24);
                border-radius: 11px;
                padding: 9px 18px;
                font-size: 13px;
                font-weight: 600;
            }
            QPushButton#secondaryBtn:hover {
                background: rgba(255, 255, 255, 0.11);
                border-color: rgba(148, 163, 184, 0.48);
                color: #ffffff;
            }
            QLabel#eyebrow {
                font-size: 10px; font-weight: 800; letter-spacing: 2.0px; color: #38bdf8;
            }
            QLabel#pageTitle { font-size: 22px; font-weight: 800; color: #f8fafc; }
            QLabel#pageSub { font-size: 13px; color: #94a3b8; }
            QLabel#heroOverline {
                font-size: 11px; font-weight: 800; letter-spacing: 2.2px; color: #7dd3fc;
            }
            QLabel#heroTitle { font-size: 27px; font-weight: 800; color: #ffffff; }
            QLabel#heroSub { font-size: 13px; color: #cbd5e1; }
            QLabel#heroLogo { background: transparent; border: none; }
            QLabel#sectionTitle { font-size: 15px; font-weight: 800; color: #e2e8f0; }
            QLabel#sectionSub { font-size: 12px; color: #7f93ab; }
            QLabel#cardTitle { font-size: 14px; font-weight: 700; color: #f8fafc; }
            QLabel#cardDesc { font-size: 12px; color: #8fa3ba; }
            QLabel#cardArrow {
                background: rgba(148, 163, 184, 0.10); color: #7dd3fc;
                border: 1px solid rgba(148, 163, 184, 0.16); border-radius: 15px;
                font-size: 13px; font-weight: 700;
            }
            QCheckBox { color: #9fb2c8; font-size: 12px; spacing: 8px; }
            QCheckBox::indicator {
                width: 16px; height: 16px; border-radius: 4px;
                border: 1px solid #475569; background: #0b1220;
            }
            QCheckBox::indicator:checked {
                background: #38bdf8; border-color: #38bdf8;
            }
            QScrollArea { border: none; background: transparent; }
            QScrollArea > QWidget > QWidget { background: transparent; }
            QScrollBar:vertical { background: transparent; width: 8px; margin: 2px; }
            QScrollBar::handle:vertical {
                background: rgba(148, 163, 184, 0.30); border-radius: 4px; min-height: 30px;
            }
            QScrollBar::handle:vertical:hover { background: rgba(56, 189, 248, 0.55); }
            QScrollBar::add-line:vertical, QScrollBar::sub-line:vertical { height: 0px; }
            QScrollBar::add-page:vertical, QScrollBar::sub-page:vertical { background: transparent; }
            """
        )

    def _build_ui(self, logo_path: str):
        root = QWidget()
        root.setObjectName("root")
        self.setCentralWidget(root)

        main_row = QHBoxLayout(root)
        main_row.setContentsMargins(0, 0, 0, 0)
        main_row.setSpacing(0)

        # --- SOL MENÜ ---
        sidebar = QFrame()
        sidebar.setObjectName("sidebar")
        sidebar.setFixedWidth(244)
        sl = QVBoxLayout(sidebar)
        sl.setContentsMargins(16, 20, 16, 16)
        sl.setSpacing(8)

        brand = QFrame()
        brand.setObjectName("brandBox")
        bl = QHBoxLayout(brand)
        bl.setContentsMargins(10, 10, 10, 10)
        bl.setSpacing(10)

        logo_lbl = QLabel()
        logo_lbl.setObjectName("logoGlow")
        logo_lbl.setFixedSize(46, 46)
        logo_lbl.setAlignment(Qt.AlignCenter)
        if logo_path:
            pm = QPixmap(logo_path).scaled(34, 34, Qt.KeepAspectRatio, Qt.SmoothTransformation)
            logo_lbl.setPixmap(pm)
        else:
            logo_lbl.setText("M")
            logo_lbl.setStyleSheet(
                "background: #38bdf8; color: #05080f; border-radius: 12px;"
                "font-size: 21px; font-weight: 900;"
            )
        bl.addWidget(logo_lbl)
        b_col = QVBoxLayout()
        b_col.setSpacing(1)
        bt = QLabel("MELES OS")
        bt.setObjectName("brandTitle")
        bs = QLabel(self.version)
        bs.setObjectName("brandSub")
        b_col.addWidget(bt)
        b_col.addWidget(bs)
        bl.addLayout(b_col, 1)
        sl.addWidget(brand)
        sl.addSpacing(12)

        cap = QLabel("GEZİNME")
        cap.setObjectName("sideCaption")
        sl.addWidget(cap)

        self.nav_buttons = []
        nav_items = [
            ("Başlangıç", 0),
            ("Sistem ve Araçlar", 1),
            ("Belgeler ve Topluluk", 2),
            ("Sistem Bilgisi", 3),
        ]
        for label, idx in nav_items:
            btn = QPushButton(label)
            btn.setObjectName("navBtn")
            btn.setCheckable(True)
            btn.setCursor(Qt.PointingHandCursor)
            btn.clicked.connect(lambda _c, i=idx: self._switch_page(i))
            sl.addWidget(btn)
            self.nav_buttons.append(btn)

        sl.addStretch(1)

        side_card = QFrame()
        side_card.setObjectName("sideCard")
        scl = QVBoxLayout(side_card)
        scl.setContentsMargins(12, 12, 12, 12)
        scl.setSpacing(8)
        sc_title = QLabel("Tüm Meles uygulamaları")
        sc_title.setObjectName("cardTitle")
        sc_hint = QLabel("Arama, kategori filtresi ve tek tıkla başlatma.")
        sc_hint.setObjectName("sideHint")
        sc_hint.setWordWrap(True)
        quick_center = QPushButton("Meles Merkez'i Aç  ↗")
        quick_center.setObjectName("primaryBtn")
        quick_center.setCursor(Qt.PointingHandCursor)
        quick_center.clicked.connect(self._open_merkez)
        scl.addWidget(sc_title)
        scl.addWidget(sc_hint)
        scl.addWidget(quick_center)
        sl.addWidget(side_card)

        foot = QLabel("Debian tabanlı  •  Hafif  •  Güvenli")
        foot.setObjectName("sideHint")
        foot.setAlignment(Qt.AlignCenter)
        sl.addWidget(foot)

        main_row.addWidget(sidebar)

        # --- SAĞ İÇERİK ---
        right = QVBoxLayout()
        right.setContentsMargins(26, 22, 26, 16)
        right.setSpacing(14)

        self.stack = QStackedWidget()
        self.stack.addWidget(self._build_home_page())
        self.stack.addWidget(self._build_tools_page())
        self.stack.addWidget(self._build_docs_page())
        self.stack.addWidget(self._build_about_page())
        right.addWidget(self.stack, 1)

        # --- ALT ÇUBUK ---
        footer = QHBoxLayout()
        footer.setSpacing(12)
        self.autostart_cb = QCheckBox("Sonraki oturumda karşılama ekranını tekrar göster")
        self.autostart_cb.setChecked(AUTOSTART_FILE.is_file())
        self.autostart_cb.toggled.connect(self._toggle_autostart)
        footer.addWidget(self.autostart_cb)
        footer.addStretch(1)

        about_btn = QPushButton("Hakkında")
        about_btn.setObjectName("secondaryBtn")
        about_btn.setCursor(Qt.PointingHandCursor)
        about_btn.clicked.connect(self._show_about_dialog)
        footer.addWidget(about_btn)

        close_btn = QPushButton("Kapat")
        close_btn.setObjectName("secondaryBtn")
        close_btn.setCursor(Qt.PointingHandCursor)
        close_btn.clicked.connect(self.close)
        footer.addWidget(close_btn)
        right.addLayout(footer)

        main_row.addLayout(right, 1)
        self._switch_page(0)

    def _page_header(self, eyebrow: str, title: str, subtitle: str) -> QWidget:
        box = QWidget()
        lay = QVBoxLayout(box)
        lay.setContentsMargins(0, 0, 0, 0)
        lay.setSpacing(3)
        eb = QLabel(eyebrow.upper())
        eb.setObjectName("eyebrow")
        t = QLabel(title)
        t.setObjectName("pageTitle")
        s = QLabel(subtitle)
        s.setObjectName("pageSub")
        s.setWordWrap(True)
        lay.addWidget(eb)
        lay.addWidget(t)
        lay.addWidget(s)
        return box

    def _section_label(self, title: str, subtitle: str = "") -> QWidget:
        box = QWidget()
        lay = QVBoxLayout(box)
        lay.setContentsMargins(0, 2, 0, 0)
        lay.setSpacing(2)
        t = QLabel(title)
        t.setObjectName("sectionTitle")
        lay.addWidget(t)
        if subtitle:
            s = QLabel(subtitle)
            s.setObjectName("sectionSub")
            s.setWordWrap(True)
            lay.addWidget(s)
        return box

    def _card_grid(self, cards, columns: int = 2) -> QGridLayout:
        grid = QGridLayout()
        grid.setSpacing(12)
        grid.setHorizontalSpacing(12)
        for i, (t, d, b, c, fn) in enumerate(cards):
            grid.addWidget(ActionCard(t, d, b, c, fn), i // columns, i % columns)
        return grid

    def _switch_page(self, index: int):
        self.stack.setCurrentIndex(index)
        for i, btn in enumerate(self.nav_buttons):
            btn.setChecked(i == index)

    def _wrap_scroll(self, widget: QWidget) -> QScrollArea:
        sc = QScrollArea()
        sc.setWidgetResizable(True)
        sc.setWidget(widget)
        return sc

    def _build_home_page(self) -> QWidget:
        page = QWidget()
        lay = QVBoxLayout(page)
        lay.setContentsMargins(0, 0, 4, 0)
        lay.setSpacing(16)

        lay.addWidget(self._page_header(
            "Başlangıç",
            "Başlangıç Merkezi",
            "Hızlı, güvenli ve modern çalışma ortamınız hazır. Meles araçlarına buradan ulaşabilirsiniz.",
        ))

        # --- HERO ---
        hero = QFrame()
        hero.setObjectName("heroCard")
        hl = QVBoxLayout(hero)
        hl.setContentsMargins(24, 22, 24, 20)
        hl.setSpacing(16)

        hero_top = QHBoxLayout()
        hero_top.setSpacing(16)
        text_col = QVBoxLayout()
        text_col.setSpacing(7)
        overline = QLabel(f"{_greeting().upper()}  •  MELES OS  •  SÜRÜM {self.version}")
        overline.setObjectName("heroOverline")
        ht = QLabel("Meles OS'e Hoş Geldiniz")
        ht.setObjectName("heroTitle")
        hs = QLabel(
            "Meles Merkez'e gidebilir, uygulamalarınızı güncelleyebilir, sisteminizi "
            "özelleştirebilir veya adım adım sistem turuna çıkabilirsiniz."
        )
        hs.setObjectName("heroSub")
        hs.setWordWrap(True)
        text_col.addWidget(overline)
        text_col.addWidget(ht)
        text_col.addWidget(hs)
        hero_top.addLayout(text_col, 1)

        if self.logo_path:
            hero_logo = QLabel()
            hero_logo.setObjectName("heroLogo")
            hero_logo.setFixedSize(104, 104)
            hero_logo.setAlignment(Qt.AlignCenter)
            hero_logo.setPixmap(
                QPixmap(self.logo_path).scaled(96, 96, Qt.KeepAspectRatio, Qt.SmoothTransformation)
            )
            hero_top.addWidget(hero_logo, 0, Qt.AlignVCenter)
        hl.addLayout(hero_top)

        stats_row = QHBoxLayout()
        stats_row.setSpacing(10)
        stats = [
            ("SÜRÜM", self.version),
            ("ÇEKİRDEK", platform.release()),
            ("MASAÜSTÜ", get_desktop_name()),
            ("BELLEK", get_memory_info()),
        ]
        for key, value in stats:
            tile = QFrame()
            tile.setObjectName("statTile")
            tl = QVBoxLayout(tile)
            tl.setContentsMargins(12, 8, 12, 9)
            tl.setSpacing(2)
            kl = QLabel(key)
            kl.setObjectName("statKey")
            vl = QLabel(value)
            vl.setObjectName("statVal")
            vl.setToolTip(value)
            tl.addWidget(kl)
            tl.addWidget(vl)
            stats_row.addWidget(tile, 1)
        hl.addLayout(stats_row)
        lay.addWidget(hero)

        lay.addWidget(self._section_label(
            "Hızlı Başlangıç",
            "En çok kullanılan Meles araçlarına tek tıkla ulaşın.",
        ))

        cards = [
            (
                "Meles Merkez",
                "Tüm Meles uygulamalarını tek yerden arayın ve başlatın.",
                "M",
                "#38bdf8",
                self._open_merkez,
            ),
            (
                "Uygulamalar ve Paketler",
                "Meles Paket Merkezi ile uygulama arayın ve kurun.",
                "P",
                "#818cf8",
                self._open_packages,
            ),
            (
                "Meles Güncelleme Merkezi",
                "Meles uygulamalarını GitHub'dan güncelleyin; çekirdek değişiklikleri için yeniden kurulum gerekir.",
                "G",
                "#fbbf24",
                self._open_updates,
            ),
            (
                "Tema ve İnce Ayar",
                "Görünümü, simgeleri ve masaüstü davranışını özelleştirin.",
                "T",
                "#34d399",
                self._open_tweaks,
            ),
            (
                "Sistem Turu",
                "Meles OS'teki tüm özellikleri adım adım keşfedin.",
                "?",
                "#f472b6",
                self._open_tour,
            ),
            (
                "Sürücü Kurma Merkezi",
                "Ekran kartı, Wi-Fi ve ses sürücülerini algılayıp kurun.",
                "S",
                "#fb923c",
                self._open_drivers,
            ),
            (
                "Telefon Bağlantısı",
                "KDE Connect / GSConnect ile telefonunuzu bilgisayara bağlayın.",
                "C",
                "#22d3ee",
                self._open_phone,
            ),
            (
                "Kurtarma Menüsü Testi",
                "Hata ekranını ve Meles Ayarlar ve Kurtarma Menüsü'nü test edin.",
                "R",
                "#c084fc",
                self._open_recovery_test,
            ),
        ]
        lay.addLayout(self._card_grid(cards, 2))
        lay.addStretch(1)
        return self._wrap_scroll(page)

    def _build_tools_page(self) -> QWidget:
        page = QWidget()
        lay = QVBoxLayout(page)
        lay.setContentsMargins(0, 0, 4, 0)
        lay.setSpacing(16)

        lay.addWidget(self._page_header(
            "Sistem & Araçlar",
            "Sistem Yönetimi ve Meles Araçları",
            "Bakım, güncelleme, güvenlik ve kurtarma araçlarını tek ekrandan yönetin.",
        ))

        cards = [
            (
                "Meles Kontrol Merkezi",
                "Donanım, kaynak izleme ve performans yönetimi.",
                "K",
                "#38bdf8",
                self._open_control_center,
            ),
            (
                "Meles Araçları",
                "Günlük sistem yardımcıları ve bakım kısayolları.",
                "A",
                "#a78bfa",
                self._open_tools,
            ),
            (
                "Meles Güncelleme Merkezi",
                "Yalnızca Meles uygulamalarını GitHub sunucusundan güncelleyin.",
                "G",
                "#34d399",
                self._open_updates,
            ),
            (
                "Meles Sistem Onarımı",
                "Paket, önyükleme ve sürücü tanılaması çalıştırın.",
                "O",
                "#fb923c",
                self._open_repair,
            ),
            (
                "Cihaz Bağlantı Merkezi",
                "Wi-Fi ve Bluetooth aygıtlarınızı yönetin.",
                "B",
                "#60a5fa",
                self._open_devices,
            ),
            (
                "Meles Görev Yöneticisi",
                "Çalışan süreçleri, RAM ve CPU kullanımını izleyin.",
                "!",
                "#f87171",
                self._open_tasking,
            ),
            (
                "Kurtarma Menüsü Testi",
                "Acil durum ekranını ve kurtarma menüsünü test edin.",
                "R",
                "#c084fc",
                self._open_recovery_test,
            ),
            (
                "Gelişmiş Ayarlar",
                "Derinlemesine sistem ve görünüm yapılandırması.",
                "*",
                "#94a3b8",
                self._open_advanced_settings,
            ),
        ]
        lay.addLayout(self._card_grid(cards, 2))
        lay.addStretch(1)
        return self._wrap_scroll(page)

    def _build_docs_page(self) -> QWidget:
        page = QWidget()
        lay = QVBoxLayout(page)
        lay.setContentsMargins(0, 0, 4, 0)
        lay.setSpacing(16)

        lay.addWidget(self._page_header(
            "Belgeler & Topluluk",
            "Belgeler, Rehberler ve Topluluk",
            "Meles OS'u tanıyın, kaynak koda göz atın ve topluluğa katılın.",
        ))

        cards = [
            (
                "Meles OS Nedir?",
                "Dağıtımın vizyonu ve temel özellikleri hakkında bilgi.",
                "i",
                "#38bdf8",
                lambda: open_document("Melesnedir?.odt", "*Melesnedir*", self),
            ),
            (
                "Linux ve Meles",
                "Linux'un tarihi, çalışma mantığı ve Meles OS'un mimarisine dair uzun rehber.",
                "L",
                "#60a5fa",
                lambda: open_document("Linux_ve_Meles.md", "*Linux*Meles*", self),
            ),
            (
                "Kullanım Kılavuzu",
                "İlk adımlar, kısayollar ve sistem rehberi.",
                "R",
                "#34d399",
                lambda: open_document("Kılavuz.odt", "*K*lavuz*", self),
            ),
            (
                "Katkıda Bulunun",
                "Destek ve geliştirme rehberini inceleyin.",
                "+",
                "#fbbf24",
                lambda: open_document("destek.odt", "*destek*", self),
            ),
            (
                "GitHub Deposu",
                "Kaynak kodu inceleyin, hata bildirin veya öneri paylaşın.",
                "H",
                "#cbd5e1",
                lambda: subprocess.Popen(
                    ["xdg-open", "https://github.com/ODE-CEO/Meles-Os"],
                    start_new_session=True,
                ),
            ),
            (
                "Discord Topluluğu",
                "Kullanıcılarla sohbet edin ve hızlı yardım alın.",
                "D",
                "#818cf8",
                lambda: subprocess.Popen(["xdg-open", "https://discord.gg"], start_new_session=True),
            ),
            (
                "Tanıtım Videoları",
                "Meles OS rehberlerini ve özellik tanıtımlarını izleyin.",
                "V",
                "#f87171",
                lambda: subprocess.Popen(["xdg-open", "https://youtube.com"], start_new_session=True),
            ),
        ]
        lay.addLayout(self._card_grid(cards, 2))
        lay.addStretch(1)
        return self._wrap_scroll(page)

    def _build_about_page(self) -> QWidget:
        page = QWidget()
        lay = QVBoxLayout(page)
        lay.setContentsMargins(0, 0, 4, 0)
        lay.setSpacing(16)

        lay.addWidget(self._page_header(
            "Sistem Bilgisi",
            "Sistem ve Mimari Bilgisi",
            "Meles OS sürümü, donanım ve oturum bilgileri.",
        ))

        box = QFrame()
        box.setObjectName("infoBox")
        bl = QGridLayout(box)
        bl.setContentsMargins(22, 16, 22, 16)
        bl.setHorizontalSpacing(24)
        bl.setVerticalSpacing(0)

        rows = [
            ("İşletim Sistemi", "Meles OS"),
            ("Sürüm / Kod Adı", self.version),
            ("Taban Altyapı", "Debian GNU/Linux"),
            ("Masaüstü Ortamı", get_desktop_name()),
            ("Sistem Mimarisi", platform.machine()),
            ("Linux Çekirdeği", platform.release()),
            ("Toplam Bellek (RAM)", get_memory_info()),
            ("Çalışma Süresi", get_uptime()),
            ("Bilgisayar Adı", platform.node()),
        ]
        for r, (k, v) in enumerate(rows):
            kl = QLabel(k)
            kl.setStyleSheet("color: #8fa3ba; font-size: 13px; font-weight: 600; border: none; padding: 10px 0;")
            vl = QLabel(v)
            vl.setStyleSheet("color: #f8fafc; font-size: 13px; font-weight: 700; border: none; padding: 10px 0;")
            vl.setTextInteractionFlags(Qt.TextSelectableByMouse)
            bl.addWidget(kl, r * 2, 0)
            bl.addWidget(vl, r * 2, 1)
            if r < len(rows) - 1:
                line = QFrame()
                line.setObjectName("infoRowLine")
                line.setFixedHeight(1)
                bl.addWidget(line, r * 2 + 1, 0, 1, 2)

        lay.addWidget(box)

        btn_row = QHBoxLayout()
        merkez_btn = QPushButton("Meles Merkez'e Git  →")
        merkez_btn.setObjectName("primaryBtn")
        merkez_btn.setCursor(Qt.PointingHandCursor)
        merkez_btn.clicked.connect(self._open_merkez)
        btn_row.addWidget(merkez_btn)
        btn_row.addStretch(1)
        lay.addLayout(btn_row)
        lay.addStretch(1)
        return self._wrap_scroll(page)

    def _toggle_autostart(self, enabled: bool):
        try:
            if enabled:
                AUTOSTART_FILE.parent.mkdir(parents=True, exist_ok=True)
                if FIRST_RUN_FLAG.exists():
                    FIRST_RUN_FLAG.unlink()
                AUTOSTART_FILE.write_text(
                    "[Desktop Entry]\n"
                    "Type=Application\n"
                    "Exec=/usr/local/bin/meles-karsilama --first-run\n"
                    "Hidden=false\n"
                    "NoDisplay=false\n"
                    "X-GNOME-Autostart-enabled=true\n"
                    "Name=Meles Karşılama\n"
                    "Comment=Meles OS Başlangıç ve Karşılama Ekranı\n"
                    "Icon=preferences-system\n",
                    encoding="utf-8",
                )
            else:
                if AUTOSTART_FILE.exists():
                    AUTOSTART_FILE.unlink()
        except Exception:
            pass

    def _show_about_dialog(self):
        QMessageBox.about(
            self,
            "Meles OS Hakkında",
            f"<b>Meles OS</b> ({self.version})<br><br>"
            "Debian tabanlı modern, hafif ve güçlü işletim sistemi.<br>"
            "© 2026 Meles OS Ekibi<br><br>"
            "<a href='https://github.com/ODE-CEO/Meles-Os' style='color:#38bdf8;'>"
            "github.com/ODE-CEO/Meles-Os</a>",
        )

    # --- UYGULAMA BAŞLATICILARI ---
    def _open_merkez(self):
        launch_first_available(
            [
                ["/usr/local/bin/meles_merkez.py"],
                [str(SCRIPT_DIR.parent / "meles_merkez.py")],
            ],
            self,
            "Meles Merkez",
            "Meles Merkez uygulaması bulunamadı.",
        )

    def _open_packages(self):
        launch_first_available(
            [
                ["/usr/local/bin/meles-hizli-yukleyici.sh"],
                ["synaptic-pkexec"],
                ["/usr/local/bin/meles-guncelleme-merkezi"],
            ],
            self,
            "Meles Paket Merkezi",
            "Grafik paket yöneticisi bulunamadı.",
        )

    def _open_tweaks(self):
        launch_first_available(
            [
                ["meles-ince-ayar"],
                [str(SCRIPT_DIR / "meles_ince_ayar.sh")],
            ],
            self,
            "Meles İnce Ayar",
            "İnce Ayar uygulaması bulunamadı.",
        )

    def _open_tour(self):
        launch_first_available(
            [
                [str(SCRIPT_DIR / "meles_tur_ui.py")],
                ["meles-tur"],
                [str(SCRIPT_DIR / "meles_tur.sh")],
            ],
            self,
            "Meles OS Turu",
            "Sistem turu uygulaması bulunamadı.",
        )

    def _open_drivers(self):
        launch_first_available(
            [
                ["meles-surucu-merkezi"],
                ["/usr/local/bin/meles_surucu_merkezi.py"],
                [str(SCRIPT_DIR.parent / "meles_surucu_merkezi.py")],
            ],
            self,
            "Meles Sürücü Kurma Merkezi",
            "Sürücü Kurma Merkezi bulunamadı.",
        )

    def _open_phone(self):
        launch_first_available(
            [
                ["/usr/local/bin/meles-telefon"],
                ["kdeconnect-app"],
            ],
            self,
            "Telefon Bağlantısı",
            "KDE Connect / GSConnect kurulu değil.\n"
            "Meles Paket Merkezi'nden 'kdeconnect' veya "
            "'gnome-shell-extension-gsconnect' paketini kurabilirsiniz.",
        )

    def _open_control_center(self):
        launch_first_available(
            [
                ["/usr/local/bin/meles_glass_center.py"],
                [str(SCRIPT_DIR.parent / "meles_glass_center.py")],
            ],
            self,
            "Meles Kontrol Merkezi",
            "Meles Kontrol Merkezi bulunamadı.",
        )

    def _open_tools(self):
        launch_first_available(
            [
                ["meles-araclar"],
                [str(SCRIPT_DIR / "meles_araclar.sh")],
            ],
            self,
            "Meles Araçlar",
            "Meles Araçlar Merkezi bulunamadı.",
        )

    def _open_updates(self):
        launch_first_available(
            [
                ["/usr/local/bin/meles-os-guncelleme"],
                ["/usr/local/bin/meles_guncelleme_merkezi.py"],
                [str(SCRIPT_DIR.parent / "meles_guncelleme_merkezi.py")],
                ["/usr/local/bin/meles-guncelleme-merkezi"],
                [str(SCRIPT_DIR.parent / "guncelleme_merkezi.sh")],
            ],
            self,
            "Meles Güncelleme Merkezi",
            "Güncelleme Merkezi bulunamadı.",
        )

    def _open_repair(self):
        launch_first_available(
            [
                ["/usr/local/bin/meles-sistem-onarim.py"],
                [str(SCRIPT_DIR.parent / "meles-sistem-onarim.py")],
            ],
            self,
            "Meles Sistem Onarımı",
            "Sistem Onarımı uygulaması bulunamadı.",
        )

    def _open_devices(self):
        launch_first_available(
            [
                ["meles-baglanti"],
                [str(SCRIPT_DIR.parent / "cihaz_baglama.sh")],
            ],
            self,
            "Cihaz Bağlantı Merkezi",
            "Cihaz Bağlantı Merkezi bulunamadı.",
        )

    def _open_tasking(self):
        launch_first_available(
            [
                ["/usr/local/bin/meles-tasking"],
                ["gnome-system-monitor"],
                ["plasma-systemmonitor"],
                ["xfce4-taskmanager"],
            ],
            self,
            "Meles Görev Yöneticisi",
            "Görev yöneticisi bulunamadı.",
        )

    def _open_recovery_test(self):
        launch_first_available(
            [
                ["/usr/local/bin/meles-kurtarma-test"],
                [str(SCRIPT_DIR.parent / "meles-kurtarma-test.sh")],
            ],
            self,
            "Kurtarma Menüsü Testi",
            "Kurtarma Menüsü Testi bulunamadı.",
        )

    def _open_advanced_settings(self):
        launch_first_available(
            [
                ["meles-ayarlar-gui"],
                ["meles-ayarlar"],
                [str(SCRIPT_DIR.parent / "meles_ayarlar_menu.py")],
            ],
            self,
            "Gelişmiş Ayarlar",
            "Gelişmiş Ayarlar uygulaması bulunamadı.",
        )


def main():
    app = QApplication(sys.argv)
    app.setApplicationName("Meles OS Karşılama Merkezi")
    apply_dark_palette(app)
    win = MelesWelcomeWindow()
    win.show()
    sys.exit(app.exec_())


if __name__ == "__main__":
    main()
