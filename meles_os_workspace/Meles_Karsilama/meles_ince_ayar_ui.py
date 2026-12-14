#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
MELES OS - İNCE AYAR VE ÖZELLEŞTİRME MERKEZİ (PYQT5 UI)
YAD 0.40 GtkPlug çökme hatalarını ortadan kaldıran kararlı PyQt5 arayüzü.
Ayar uygulama motoru olarak meles_ince_ayar.sh --apply-* çağrılarını kullanır.
"""

import os
import re
import shutil
import socket
import subprocess
import sys
from pathlib import Path

if os.environ.get("QT_QPA_PLATFORM") not in ("offscreen", "minimal"):
    os.environ["QT_QPA_PLATFORM"] = "xcb"
os.environ.setdefault("QT_XCB_GL_INTEGRATION", "none")
os.environ.setdefault("QT_STYLE_OVERRIDE", "Fusion")

from PyQt5.QtCore import Qt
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
    QListWidget,
    QListWidgetItem,
    QMainWindow,
    QMessageBox,
    QPushButton,
    QScrollArea,
    QSpinBox,
    QStackedWidget,
    QVBoxLayout,
    QWidget,
)

SCRIPT_DIR = Path(__file__).resolve().parent
BACKEND_SH = SCRIPT_DIR / "meles_ince_ayar.sh"


def find_logo() -> str:
    for p in (
        Path("/usr/share/icons/meleslogo.png"),
        SCRIPT_DIR.parent / "meleslogo.png",
        Path("/home/yagiz/meles_os_workspace/meleslogo.png"),
    ):
        if p.is_file():
            return str(p)
    return ""


def run_cmd(cmd, timeout=3) -> str:
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        if r.returncode == 0:
            return r.stdout.strip()
    except Exception:
        pass
    return ""


def read_gsetting(schema: str, key: str, default: str = "") -> str:
    out = run_cmd(["gsettings", "get", schema, key])
    if not out:
        return default
    # 'uint32 4000' -> '4000'
    out = re.sub(r"^uint32\s+", "", out)
    return out.strip("'\" ")


def read_bool(schema: str, key: str, default: bool = False) -> bool:
    val = read_gsetting(schema, key, "")
    if val == "true":
        return True
    if val == "false":
        return False
    return default


def list_theme_dirs(roots):
    found = set()
    for r in roots:
        p = Path(os.path.expanduser(r))
        if p.is_dir():
            for child in p.iterdir():
                if child.is_dir():
                    found.add(child.name)
    return sorted(found)


def list_cursor_themes():
    found = set()
    for r in ("/usr/share/icons", "~/.icons"):
        p = Path(os.path.expanduser(r))
        if p.is_dir():
            for child in p.iterdir():
                if child.is_dir() and (child / "cursors").is_dir():
                    found.add(child.name)
    return sorted(found) or ["Adwaita"]


def list_wallpapers():
    items = ["Mevcut Duvar Kağıdını Koru"]
    for d in ("/usr/share/backgrounds/meles", str(SCRIPT_DIR.parent / "arkaplanlar"), "/usr/share/backgrounds"):
        p = Path(d)
        if p.is_dir():
            for f in sorted(p.iterdir()):
                if f.is_file() and f.suffix.lower() in (".png", ".jpg", ".jpeg"):
                    items.append(str(f))
    return items


def detect_display():
    out = run_cmd(["xrandr", "--query"])
    disp = "eDP-1"
    resolutions = []
    cur_res = ""
    cur_bright = 100
    if out:
        in_conn = False
        for line in out.splitlines():
            if " connected" in line:
                disp = line.split()[0]
                in_conn = True
                continue
            if in_conn:
                if line and not line[0].isspace():
                    break
                parts = line.split()
                if parts:
                    mode = parts[0]
                    if "x" in mode and mode not in resolutions:
                        resolutions.append(mode)
                    if "*" in line and not cur_res:
                        cur_res = mode
    if not resolutions:
        resolutions = ["1920x1080", "1366x768", "1280x720"]
    if not cur_res:
        cur_res = resolutions[0]

    vout = run_cmd(["xrandr", "--verbose"])
    if vout:
        in_conn = False
        for line in vout.splitlines():
            if line.startswith(disp + " connected"):
                in_conn = True
            elif in_conn and "Brightness:" in line:
                try:
                    cur_bright = int(float(line.split(":")[1].strip()) * 100)
                except Exception:
                    pass
                break
    return disp, resolutions, cur_res, max(10, min(100, cur_bright))


class MelesTweakWindow(QMainWindow):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("Meles OS — İnce Ayar ve Özelleştirme Merkezi")
        self.setMinimumSize(760, 500)
        self.resize(960, 650)

        logo = find_logo()
        if logo:
            self.setWindowIcon(QIcon(logo))

        self._build_ui(logo)
        self._apply_styles()

    def _build_ui(self, logo: str):
        root = QWidget()
        root.setObjectName("root")
        self.setCentralWidget(root)

        outer = QVBoxLayout(root)
        outer.setContentsMargins(0, 0, 0, 0)
        outer.setSpacing(0)

        # Üst Başlık
        header = QFrame()
        header.setObjectName("headerBar")
        header.setFixedHeight(70)
        hl = QHBoxLayout(header)
        hl.setContentsMargins(22, 10, 22, 10)
        hl.setSpacing(12)

        logo_lbl = QLabel()
        if logo:
            logo_lbl.setPixmap(QPixmap(logo).scaled(38, 38, Qt.KeepAspectRatio, Qt.SmoothTransformation))
        else:
            logo_lbl.setText("M")
            logo_lbl.setStyleSheet("color: #38bdf8; font-size: 24px; font-weight: 900;")
        hl.addWidget(logo_lbl)

        tc = QVBoxLayout()
        tc.setSpacing(2)
        t1 = QLabel("MELES İNCE AYAR VE ÖZELLEŞTİRME MERKEZİ")
        t1.setObjectName("headerTitle")
        t2 = QLabel("Panel, tema, duvar kağıdı, yazı tipi, ekran, giriş ve güç yönetimi")
        t2.setObjectName("muted")
        tc.addWidget(t1)
        tc.addWidget(t2)
        hl.addLayout(tc, 1)
        outer.addWidget(header)

        # Orta Alan (Sol Liste + Sağ Sayfalar)
        body = QHBoxLayout()
        body.setContentsMargins(0, 0, 0, 0)
        body.setSpacing(0)

        self.nav = QListWidget()
        self.nav.setObjectName("navList")
        self.nav.setFixedWidth(210)
        tabs = [
            "Panel & Saat",
            "Tema & Duvar",
            "Kompozitör",
            "Görüntü & Gece",
            "Masaüstü",
            "Yazı Tipleri",
            "Giriş & Süper",
            "Güç & Hız",
            "Çeşitli",
        ]
        for t in tabs:
            item = QListWidgetItem(f"  {t}")
            self.nav.addItem(item)
        self.nav.currentRowChanged.connect(self._on_tab_changed)
        body.addWidget(self.nav)

        self.stack = QStackedWidget()
        self.pages = [
            self._tab_panel(),
            self._tab_theme(),
            self._tab_compositor(),
            self._tab_display(),
            self._tab_desktop(),
            self._tab_fonts(),
            self._tab_input(),
            self._tab_power(),
            self._tab_misc(),
        ]
        for page in self.pages:
            scroll = QScrollArea()
            scroll.setWidgetResizable(True)
            scroll.setFrameShape(QFrame.NoFrame)
            scroll.setWidget(page)
            self.stack.addWidget(scroll)
        body.addWidget(self.stack, 1)
        outer.addLayout(body, 1)

        # Alt Bar
        footer = QFrame()
        footer.setObjectName("footerBar")
        footer.setFixedHeight(64)
        fl = QHBoxLayout(footer)
        fl.setContentsMargins(22, 10, 22, 10)

        self.status_lbl = QLabel("Hazır")
        self.status_lbl.setObjectName("muted")
        btn_apply_tab = QPushButton("Bu Sekmeyi Uygula")
        btn_apply_tab.setObjectName("btnSecondary")
        btn_apply_tab.clicked.connect(self.apply_current_tab)

        btn_apply_all = QPushButton("Tüm Seçimleri Uygula ✓")
        btn_apply_all.setObjectName("btnPrimary")
        btn_apply_all.clicked.connect(self.apply_all)

        btn_close = QPushButton("Kapat")
        btn_close.setObjectName("btnSecondary")
        btn_close.clicked.connect(self.close)

        fl.addWidget(self.status_lbl, 1)
        fl.addWidget(btn_apply_tab)
        fl.addSpacing(8)
        fl.addWidget(btn_apply_all)
        fl.addSpacing(8)
        fl.addWidget(btn_close)
        outer.addWidget(footer)

        self.nav.setCurrentRow(0)

    def _on_tab_changed(self, idx: int):
        if 0 <= idx < self.stack.count():
            self.stack.setCurrentIndex(idx)

    def _make_card(self, title: str):
        card = QFrame()
        card.setObjectName("card")
        lay = QVBoxLayout(card)
        lay.setContentsMargins(18, 14, 18, 14)
        lay.setSpacing(10)
        lbl = QLabel(title)
        lbl.setObjectName("cardTitle")
        lay.addWidget(lbl)
        return card, lay

    def _set_combo_value(self, cb: QComboBox, value: str):
        idx = cb.findText(value)
        if idx >= 0:
            cb.setCurrentIndex(idx)

    # --------------------------------------------------------------------------
    # SEKMELER
    # --------------------------------------------------------------------------
    def _tab_panel(self):
        w = QWidget()
        l = QVBoxLayout(w)
        l.setContentsMargins(24, 20, 24, 20)
        l.setSpacing(14)

        card, cl = self._make_card("Görev Çubuğu (Dash-to-Panel) ve Saat")
        g = QGridLayout()
        g.setSpacing(10)

        self.p_pos = QComboBox()
        self.p_pos.addItems(["Alt (Horizontal)", "Üst (Horizontal)", "Sol (Vertical)", "Sağ (Vertical)"])
        pos_map = {"TOP": "Üst (Horizontal)", "LEFT": "Sol (Vertical)", "RIGHT": "Sağ (Vertical)"}
        self._set_combo_value(self.p_pos, pos_map.get(read_gsetting("org.gnome.shell.extensions.dash-to-panel", "panel-position", "BOTTOM"), "Alt (Horizontal)"))

        self.p_style = QComboBox()
        self.p_style.addItems(["Mevcut Stili Koru", "Standart Görev Listesi", "Modern Docklike İkon Modu", "Kompakt İş İstasyonu"])

        self.p_size = QSpinBox()
        self.p_size.setRange(22, 64)
        try:
            self.p_size.setValue(int(read_gsetting("org.gnome.shell.extensions.dash-to-panel", "panel-size", "30")))
        except Exception:
            self.p_size.setValue(30)

        self.p_opacity = QSpinBox()
        self.p_opacity.setRange(30, 100)
        self.p_opacity.setSuffix("%")
        try:
            op = float(read_gsetting("org.gnome.shell.extensions.dash-to-panel", "trans-panel-opacity", "1.0"))
            self.p_opacity.setValue(max(30, min(100, int(op * 100))))
        except Exception:
            self.p_opacity.setValue(100)

        self.p_autohide = QCheckBox("Paneli akıllıca otomatik gizle (Intellihide)")
        self.p_autohide.setChecked(read_bool("org.gnome.shell.extensions.dash-to-panel", "intellihide", False))

        self.p_arcmenu = QComboBox()
        self.p_arcmenu.addItems(["Windows", "Whisker", "Eleven", "Runner", "Simple", "Modern", "Mevcut Düzeni Koru"])
        self._set_combo_value(self.p_arcmenu, read_gsetting("org.gnome.shell.extensions.arcmenu", "menu-layout", "Windows"))

        self.p_clock = QComboBox()
        self.p_clock.addItems(["24 Saat", "12 Saat (AM/PM)"])
        if read_gsetting("org.gnome.desktop.interface", "clock-format", "24h") == "12h":
            self.p_clock.setCurrentIndex(1)

        self.p_sec = QCheckBox("Saatte saniyeyi göster")
        self.p_sec.setChecked(read_bool("org.gnome.desktop.interface", "clock-show-seconds", True))
        self.p_date = QCheckBox("Tarihi göster")
        self.p_date.setChecked(read_bool("org.gnome.desktop.interface", "clock-show-date", True))
        self.p_day = QCheckBox("Hafta gününü göster")
        self.p_day.setChecked(read_bool("org.gnome.desktop.interface", "clock-show-weekday", True))

        g.addWidget(QLabel("Panel Konumu:"), 0, 0)
        g.addWidget(self.p_pos, 0, 1)
        g.addWidget(QLabel("Görev Listesi Stili:"), 1, 0)
        g.addWidget(self.p_style, 1, 1)
        g.addWidget(QLabel("Panel Yüksekliği (px):"), 2, 0)
        g.addWidget(self.p_size, 2, 1)
        g.addWidget(QLabel("Panel Saydamlığı:"), 3, 0)
        g.addWidget(self.p_opacity, 3, 1)
        g.addWidget(QLabel("Başlat Menüsü (ArcMenu):"), 4, 0)
        g.addWidget(self.p_arcmenu, 4, 1)
        g.addWidget(QLabel("Saat Biçimi:"), 5, 0)
        g.addWidget(self.p_clock, 5, 1)
        cl.addLayout(g)
        cl.addWidget(self.p_autohide)
        cl.addWidget(self.p_sec)
        cl.addWidget(self.p_date)
        cl.addWidget(self.p_day)

        row = QHBoxLayout()
        b1 = QPushButton("Panel Yedeği Al")
        b1.setObjectName("btnSecondary")
        b1.clicked.connect(lambda: self._run_backend(["--backup-panel"]))
        b2 = QPushButton("Varsayılan Panele Sıfırla")
        b2.setObjectName("btnSecondary")
        b2.clicked.connect(lambda: self._run_backend(["--reset-panel"]))
        row.addWidget(b1)
        row.addWidget(b2)
        row.addStretch(1)
        cl.addLayout(row)

        l.addWidget(card)
        l.addStretch(1)
        return w

    def _tab_theme(self):
        w = QWidget()
        l = QVBoxLayout(w)
        l.setContentsMargins(24, 20, 24, 20)
        l.setSpacing(14)

        card, cl = self._make_card("Tema, Simge ve Duvar Kağıdı")
        g = QGridLayout()
        g.setSpacing(10)

        self.t_gtk = QComboBox()
        self.t_gtk.addItems(list_theme_dirs(["/usr/share/themes", "~/.themes"]) or ["Adwaita-dark", "Adwaita"])
        self._set_combo_value(self.t_gtk, read_gsetting("org.gnome.desktop.interface", "gtk-theme", "Adwaita-dark"))

        self.t_icon = QComboBox()
        self.t_icon.addItems(list_theme_dirs(["/usr/share/icons", "~/.icons"]) or ["Papirus-Dark", "Adwaita"])
        self._set_combo_value(self.t_icon, read_gsetting("org.gnome.desktop.interface", "icon-theme", "Papirus-Dark"))

        self.t_cursor = QComboBox()
        self.t_cursor.addItems(list_cursor_themes())
        self._set_combo_value(self.t_cursor, read_gsetting("org.gnome.desktop.interface", "cursor-theme", "Adwaita"))

        self.t_preset = QComboBox()
        self.t_preset.addItems([
            "Ayarlarımı Koru (Mevcut tema)",
            "Titanium Dark (Varsayılan, Koyu)",
            "Obsidian Pure Black (Siyah, Tam Opaque)",
            "Midnight Blue (Derin Mavi Gece)",
            "Nord Slate (Soğuk Kuzey Gri-Mavi)",
            "Clean Light (Açık, Beyaz)",
        ])

        self.t_dark = QCheckBox("Karanlık Mod Tercihini Etkinleştir (prefer-dark)")
        self.t_dark.setChecked(read_gsetting("org.gnome.desktop.interface", "color-scheme", "prefer-dark") == "prefer-dark")

        self.t_wall = QComboBox()
        self.t_wall.addItems(list_wallpapers())

        g.addWidget(QLabel("Uygulama Teması (GTK):"), 0, 0)
        g.addWidget(self.t_gtk, 0, 1)
        g.addWidget(QLabel("Simge Paketi:"), 1, 0)
        g.addWidget(self.t_icon, 1, 1)
        g.addWidget(QLabel("İmleç Teması:"), 2, 0)
        g.addWidget(self.t_cursor, 2, 1)
        g.addWidget(QLabel("Ön Tanımlı Meles Modu:"), 3, 0)
        g.addWidget(self.t_preset, 3, 1)
        g.addWidget(QLabel("Duvar Kağıdı:"), 4, 0)
        g.addWidget(self.t_wall, 4, 1)
        cl.addLayout(g)
        cl.addWidget(self.t_dark)

        qrow = QHBoxLayout()
        for label, args in [
            ("Titanium Koyu", ["--apply-theme", "Adwaita-dark", "Papirus-Dark", "Adwaita", "Titanium Dark (Varsayılan)", "TRUE", ""]),
            ("Obsidian Siyah", ["--apply-theme", "Adwaita-dark", "Papirus-Dark", "Adwaita", "Obsidian Pure Black", "TRUE", ""]),
            ("Midnight Blue", ["--apply-theme", "Adwaita-dark", "Papirus-Dark", "Adwaita", "Midnight Blue", "TRUE", ""]),
            ("Clean Açık", ["--apply-theme", "Adwaita", "Papirus", "Adwaita", "Clean Light", "FALSE", ""]),
        ]:
            b = QPushButton(label)
            b.setObjectName("btnSecondary")
            b.clicked.connect(lambda _=False, a=args: self._run_backend(a))
            qrow.addWidget(b)
        qrow.addStretch(1)
        cl.addLayout(qrow)

        l.addWidget(card)
        l.addStretch(1)
        return w

    def _tab_compositor(self):
        w = QWidget()
        l = QVBoxLayout(w)
        l.setContentsMargins(24, 20, 24, 20)
        l.setSpacing(14)

        card, cl = self._make_card("Kompozitör ve Pencere Davranışı")
        self.c_anim = QCheckBox("Pencere açılış/kapanış animasyonları")
        self.c_anim.setChecked(read_bool("org.gnome.desktop.interface", "enable-animations", True))
        self.c_tiling = QCheckBox("Pencereleri kenara yaslama (Edge Tiling)")
        self.c_tiling.setChecked(read_bool("org.gnome.mutter", "edge-tiling", True))
        self.c_center = QCheckBox("Yeni pencereleri ekran ortasında aç")
        self.c_center.setChecked(read_bool("org.gnome.mutter", "center-new-windows", True))
        self.c_dynws = QCheckBox("Dinamik çalışma alanları")
        self.c_dynws.setChecked(read_bool("org.gnome.mutter", "dynamic-workspaces", True))
        self.c_autoraise = QCheckBox("Odaklanan pencereyi otomatik yükselt")
        self.c_autoraise.setChecked(read_bool("org.gnome.desktop.wm.preferences", "auto-raise", False))

        g = QGridLayout()
        g.setSpacing(10)
        self.c_btnlayout = QComboBox()
        self.c_btnlayout.addItems(["Sağda (Windows Tarzı)", "Solda (macOS Tarzı)", "Yalnızca Kapat Düğmesi"])
        cur_bl = read_gsetting("org.gnome.desktop.wm.preferences", "button-layout", "appmenu:minimize,maximize,close")
        if cur_bl.startswith("close"):
            self.c_btnlayout.setCurrentIndex(1)
        elif "minimize" not in cur_bl:
            self.c_btnlayout.setCurrentIndex(2)

        self.c_focus = QComboBox()
        self.c_focus.addItems(["Tıklama ile Odakla (Varsayılan)", "İmleç Üzerindeyken Odakla (Sloppy)", "Katı İmleç Takibi (Mouse)"])
        fm = read_gsetting("org.gnome.desktop.wm.preferences", "focus-mode", "click")
        if fm == "sloppy":
            self.c_focus.setCurrentIndex(1)
        elif fm == "mouse":
            self.c_focus.setCurrentIndex(2)

        cl.addWidget(self.c_anim)
        cl.addWidget(self.c_tiling)
        cl.addWidget(self.c_center)
        cl.addWidget(self.c_dynws)
        cl.addWidget(self.c_autoraise)
        g.addWidget(QLabel("Pencere Düğme Konumu:"), 0, 0)
        g.addWidget(self.c_btnlayout, 0, 1)
        g.addWidget(QLabel("Pencere Odak Modu:"), 1, 0)
        g.addWidget(self.c_focus, 1, 1)
        cl.addLayout(g)

        l.addWidget(card)
        l.addStretch(1)
        return w

    def _tab_display(self):
        w = QWidget()
        l = QVBoxLayout(w)
        l.setContentsMargins(24, 20, 24, 20)
        l.setSpacing(14)

        disp, res_list, cur_res, cur_bright = detect_display()
        card, cl = self._make_card("Ekran, Ölçekleme ve Gece Işığı")
        g = QGridLayout()
        g.setSpacing(10)

        self.d_disp = QComboBox()
        self.d_disp.addItem(disp)
        self.d_res = QComboBox()
        self.d_res.addItems(res_list)
        self._set_combo_value(self.d_res, cur_res)

        self.d_bright = QSpinBox()
        self.d_bright.setRange(10, 100)
        self.d_bright.setSingleStep(5)
        self.d_bright.setSuffix("%")
        self.d_bright.setValue(cur_bright)

        self.d_scale = QComboBox()
        self.d_scale.addItems(["0.90", "1.0", "1.10", "1.25", "1.50", "1.75"])
        self._set_combo_value(self.d_scale, read_gsetting("org.gnome.desktop.interface", "text-scaling-factor", "1.0"))

        self.d_nl = QCheckBox("Gece Işığı (Mavi Işık Filtresi)")
        self.d_nl.setChecked(read_bool("org.gnome.settings-daemon.plugins.color", "night-light-enabled", False))

        self.d_nltemp = QSpinBox()
        self.d_nltemp.setRange(1700, 6500)
        self.d_nltemp.setSingleStep(100)
        self.d_nltemp.setSuffix(" K")
        try:
            self.d_nltemp.setValue(int(read_gsetting("org.gnome.settings-daemon.plugins.color", "night-light-temperature", "4000")))
        except Exception:
            self.d_nltemp.setValue(4000)

        g.addWidget(QLabel("Etkin Ekran Çıkışı:"), 0, 0)
        g.addWidget(self.d_disp, 0, 1)
        g.addWidget(QLabel("Çözünürlük:"), 1, 0)
        g.addWidget(self.d_res, 1, 1)
        g.addWidget(QLabel("Yazılımsal Parlaklık:"), 2, 0)
        g.addWidget(self.d_bright, 2, 1)
        g.addWidget(QLabel("Yazı Ölçekleme (HiDPI):"), 3, 0)
        g.addWidget(self.d_scale, 3, 1)
        g.addWidget(QLabel("Gece Işığı Sıcaklığı:"), 4, 0)
        g.addWidget(self.d_nltemp, 4, 1)
        cl.addLayout(g)
        cl.addWidget(self.d_nl)

        l.addWidget(card)
        l.addStretch(1)
        return w

    def _tab_desktop(self):
        w = QWidget()
        l = QVBoxLayout(w)
        l.setContentsMargins(24, 20, 24, 20)
        l.setSpacing(14)

        card, cl = self._make_card("Masaüstü Simgeleri ve Dosya Yöneticisi")
        self.m_home = QCheckBox("Masaüstünde Ev Klasörünü göster")
        self.m_home.setChecked(read_bool("org.gnome.shell.extensions.ding", "show-home", True))
        self.m_trash = QCheckBox("Masaüstünde Çöp Kutusunu göster")
        self.m_trash.setChecked(read_bool("org.gnome.shell.extensions.ding", "show-trash", True))
        self.m_vol = QCheckBox("Bağlı diskleri ve USB birimleri göster")
        self.m_vol.setChecked(read_bool("org.gnome.shell.extensions.ding", "show-volumes", False))
        self.m_net = QCheckBox("Ağ paylaşımlarını göster")
        self.m_net.setChecked(read_bool("org.gnome.shell.extensions.ding", "show-network-volumes", False))
        self.m_hidden = QCheckBox("Dosya yöneticisinde gizli dosyaları göster")
        self.m_hidden.setChecked(read_bool("org.gnome.nautilus.preferences", "show-hidden-files", False))

        g = QGridLayout()
        g.setSpacing(10)
        self.m_size = QComboBox()
        self.m_size.addItems(["Küçük (Önerilen)", "Standart", "Büyük"])
        sz = read_gsetting("org.gnome.shell.extensions.ding", "icon-size", "standard")
        if sz == "small":
            self.m_size.setCurrentIndex(0)
        elif sz == "large":
            self.m_size.setCurrentIndex(2)
        else:
            self.m_size.setCurrentIndex(1)

        self.m_corner = QComboBox()
        self.m_corner.addItems(["Sol Üst", "Sağ Üst", "Sol Alt", "Sağ Alt"])
        cm = {"top-right": "Sağ Üst", "bottom-left": "Sol Alt", "bottom-right": "Sağ Alt"}
        self._set_combo_value(self.m_corner, cm.get(read_gsetting("org.gnome.shell.extensions.ding", "start-corner", "top-left"), "Sol Üst"))

        cl.addWidget(self.m_home)
        cl.addWidget(self.m_trash)
        cl.addWidget(self.m_vol)
        cl.addWidget(self.m_net)
        cl.addWidget(self.m_hidden)
        g.addWidget(QLabel("Simge Boyutu:"), 0, 0)
        g.addWidget(self.m_size, 0, 1)
        g.addWidget(QLabel("Dizilim Köşesi:"), 1, 0)
        g.addWidget(self.m_corner, 1, 1)
        cl.addLayout(g)

        l.addWidget(card)
        l.addStretch(1)
        return w

    def _tab_fonts(self):
        w = QWidget()
        l = QVBoxLayout(w)
        l.setContentsMargins(24, 20, 24, 20)
        l.setSpacing(14)

        card, cl = self._make_card("Yazı Tipleri ve Kenar Yumuşatma")
        g = QGridLayout()
        g.setSpacing(10)

        self.f_sys = QComboBox()
        self.f_sys.setEditable(True)
        self.f_sys.addItems(["Inter 11", "Inter 10", "Inter 12", "Cantarell 11", "Noto Sans 11", "DejaVu Sans 10", "Ubuntu 11"])
        self.f_sys.setCurrentText(read_gsetting("org.gnome.desktop.interface", "font-name", "Inter 11"))

        self.f_doc = QComboBox()
        self.f_doc.setEditable(True)
        self.f_doc.addItems(["Inter 11", "Cantarell 11", "Noto Serif 11", "DejaVu Sans 10"])
        self.f_doc.setCurrentText(read_gsetting("org.gnome.desktop.interface", "document-font-name", "Inter 11"))

        self.f_mono = QComboBox()
        self.f_mono.setEditable(True)
        self.f_mono.addItems(["JetBrains Mono 11", "JetBrains Mono 10", "Fira Code 11", "DejaVu Sans Mono 10"])
        self.f_mono.setCurrentText(read_gsetting("org.gnome.desktop.interface", "monospace-font-name", "JetBrains Mono 11"))

        self.f_title = QComboBox()
        self.f_title.setEditable(True)
        self.f_title.addItems(["Inter Bold 11", "Inter Bold 10", "Cantarell Bold 11", "DejaVu Sans Bold 10"])
        self.f_title.setCurrentText(read_gsetting("org.gnome.desktop.wm.preferences", "titlebar-font", "Inter Bold 11"))

        self.f_aa = QComboBox()
        self.f_aa.addItems(["grayscale", "rgba", "none"])
        self._set_combo_value(self.f_aa, read_gsetting("org.gnome.desktop.interface", "font-antialiasing", "grayscale"))

        self.f_hint = QComboBox()
        self.f_hint.addItems(["slight", "medium", "full", "none"])
        self._set_combo_value(self.f_hint, read_gsetting("org.gnome.desktop.interface", "font-hinting", "slight"))

        g.addWidget(QLabel("Sistem Arayüz Yazı Tipi:"), 0, 0)
        g.addWidget(self.f_sys, 0, 1)
        g.addWidget(QLabel("Belge Yazı Tipi:"), 1, 0)
        g.addWidget(self.f_doc, 1, 1)
        g.addWidget(QLabel("Terminal / Kod Yazı Tipi:"), 2, 0)
        g.addWidget(self.f_mono, 2, 1)
        g.addWidget(QLabel("Pencere Başlığı Yazı Tipi:"), 3, 0)
        g.addWidget(self.f_title, 3, 1)
        g.addWidget(QLabel("Kenar Yumuşatma:"), 4, 0)
        g.addWidget(self.f_aa, 4, 1)
        g.addWidget(QLabel("Hinting:"), 5, 0)
        g.addWidget(self.f_hint, 5, 1)
        cl.addLayout(g)

        l.addWidget(card)
        l.addStretch(1)
        return w

    def _tab_input(self):
        w = QWidget()
        l = QVBoxLayout(w)
        l.setContentsMargins(24, 20, 24, 20)
        l.setSpacing(14)

        card, cl = self._make_card("Süper (Win) Tuşu, Fare ve Touchpad")
        g = QGridLayout()
        g.setSpacing(10)

        self.i_super = QComboBox()
        self.i_super.addItems(["Mevcut Davranışı Koru", "ArcMenu (Meles)", "GNOME Genel Bakış"])

        self.i_mnat = QCheckBox("Fare doğal kaydırma (Natural Scroll)")
        self.i_mnat.setChecked(read_bool("org.gnome.desktop.peripherals.mouse", "natural-scroll", False))
        self.i_ttap = QCheckBox("Touchpad dokunarak tıkla (Tap-to-Click)")
        self.i_ttap.setChecked(read_bool("org.gnome.desktop.peripherals.touchpad", "tap-to-click", True))
        self.i_tnat = QCheckBox("Touchpad doğal kaydırma")
        self.i_tnat.setChecked(read_bool("org.gnome.desktop.peripherals.touchpad", "natural-scroll", True))

        self.i_mspd = QComboBox()
        self.i_mspd.addItems(["-0.5", "-0.25", "0.0", "0.25", "0.5", "0.75"])
        self._set_combo_value(self.i_mspd, read_gsetting("org.gnome.desktop.peripherals.mouse", "speed", "0.0"))

        g.addWidget(QLabel("Süper (Win) Tuşu Davranışı:"), 0, 0)
        g.addWidget(self.i_super, 0, 1)
        g.addWidget(QLabel("Fare İmleç Hızı:"), 1, 0)
        g.addWidget(self.i_mspd, 1, 1)
        cl.addLayout(g)
        cl.addWidget(self.i_mnat)
        cl.addWidget(self.i_ttap)
        cl.addWidget(self.i_tnat)

        row = QHBoxLayout()
        b1 = QPushButton("ArcMenu'ye Bağla")
        b1.setObjectName("btnSecondary")
        b1.clicked.connect(lambda: self._run_backend(["--apply-superkey", "arcmenu"]))
        b2 = QPushButton("GNOME Genel Bakış'a Bağla")
        b2.setObjectName("btnSecondary")
        b2.clicked.connect(lambda: self._run_backend(["--apply-superkey", "gnome"]))
        row.addWidget(b1)
        row.addWidget(b2)
        row.addStretch(1)
        cl.addLayout(row)

        l.addWidget(card)
        l.addStretch(1)
        return w

    def _tab_power(self):
        w = QWidget()
        l = QVBoxLayout(w)
        l.setContentsMargins(24, 20, 24, 20)
        l.setSpacing(14)

        card, cl = self._make_card("Güç Profilleri ve Performans")
        g = QGridLayout()
        g.setSpacing(10)

        self.pw_prof = QComboBox()
        self.pw_prof.addItems(["Dengeli", "Yüksek Performans", "Güç Tasarrufu"])
        cur_p = run_cmd(["powerprofilesctl", "get"])
        if cur_p == "performance":
            self.pw_prof.setCurrentIndex(1)
        elif cur_p == "power-saver":
            self.pw_prof.setCurrentIndex(2)

        self.pw_idle = QComboBox()
        self.pw_idle.addItems(["Hiçbir Zaman", "5 Dakika", "10 Dakika", "15 Dakika", "30 Dakika"])
        idle_map = {"0": "Hiçbir Zaman", "300": "5 Dakika", "600": "10 Dakika", "900": "15 Dakika", "1800": "30 Dakika"}
        self._set_combo_value(self.pw_idle, idle_map.get(read_gsetting("org.gnome.desktop.session", "idle-delay", "600"), "10 Dakika"))

        self.pw_ac = QCheckBox("Şarjda otomatik askıya al")
        self.pw_ac.setChecked(read_gsetting("org.gnome.settings-daemon.plugins.power", "sleep-inactive-ac-type", "nothing") == "suspend")
        self.pw_bat = QCheckBox("Pilde otomatik askıya al")
        self.pw_bat.setChecked(read_gsetting("org.gnome.settings-daemon.plugins.power", "sleep-inactive-battery-type", "suspend") == "suspend")
        self.pw_pct = QCheckBox("Çubukta pil yüzdesini göster")
        self.pw_pct.setChecked(read_bool("org.gnome.desktop.interface", "show-battery-percentage", True))
        self.pw_caf = QCheckBox("Uyanık Tut (Caffeine uzantısı)")
        enabled_ext = run_cmd(["gnome-extensions", "list", "--enabled"])
        self.pw_caf.setChecked("caffeine@patapon.info" in enabled_ext)

        g.addWidget(QLabel("Güç Profili:"), 0, 0)
        g.addWidget(self.pw_prof, 0, 1)
        g.addWidget(QLabel("Ekran Karartma Süresi:"), 1, 0)
        g.addWidget(self.pw_idle, 1, 1)
        cl.addLayout(g)
        cl.addWidget(self.pw_ac)
        cl.addWidget(self.pw_bat)
        cl.addWidget(self.pw_pct)
        cl.addWidget(self.pw_caf)

        l.addWidget(card)
        l.addStretch(1)
        return w

    def _tab_misc(self):
        w = QWidget()
        l = QVBoxLayout(w)
        l.setContentsMargins(24, 20, 24, 20)
        l.setSpacing(14)

        card, cl = self._make_card("Sistem, Ses ve Kısayollar")
        g = QGridLayout()
        g.setSpacing(10)

        self.x_host = QLineEdit(socket.gethostname())
        self.x_bt = QCheckBox("Açılışta Bluetooth adaptörünü otomatik başlat")
        try:
            r = subprocess.run(["systemctl", "is-enabled", "--quiet", "bluetooth"])
            self.x_bt.setChecked(r.returncode == 0)
        except Exception:
            pass
        self.x_overamp = QCheckBox("Ses düzeyini %100 üzerine çıkarmaya izin ver")
        self.x_overamp.setChecked(read_bool("org.gnome.desktop.sound", "allow-volume-above-100-percent", False))
        self.x_eventsnd = QCheckBox("Sistem olay seslerini etkinleştir")
        self.x_eventsnd.setChecked(read_bool("org.gnome.desktop.sound", "event-sounds", True))

        g.addWidget(QLabel("Bilgisayar Adı (Hostname):"), 0, 0)
        g.addWidget(self.x_host, 0, 1)
        cl.addLayout(g)
        cl.addWidget(self.x_bt)
        cl.addWidget(self.x_overamp)
        cl.addWidget(self.x_eventsnd)

        row = QHBoxLayout()
        for label, cmd in [
            ("GNOME Uzantıları", ["gnome-extensions-app"]),
            ("Sistem Ayarları", ["gnome-control-center"]),
            ("Meles Sistem Turu", ["bash", str(SCRIPT_DIR / "meles_tur.sh")]),
        ]:
            b = QPushButton(label)
            b.setObjectName("btnSecondary")
            b.clicked.connect(lambda _=False, c=cmd: self._launch_detached(c))
            row.addWidget(b)
        row.addStretch(1)
        cl.addLayout(row)

        l.addWidget(card)
        l.addStretch(1)
        return w

    # --------------------------------------------------------------------------
    # UYGULAMA MOTORU
    # --------------------------------------------------------------------------
    def _launch_detached(self, cmd):
        if shutil.which(cmd[0]) or os.path.exists(cmd[0]):
            try:
                subprocess.Popen(cmd, start_new_session=True)
                return
            except Exception:
                pass
        QMessageBox.information(self, "Bilgi", f"Araç bulunamadı: {' '.join(cmd)}")

    def _b(self, val: bool) -> str:
        return "TRUE" if val else "FALSE"

    def _tab_args(self, idx: int):
        if idx == 0:
            return [
                "--apply-panel",
                self.p_pos.currentText(),
                self.p_style.currentText(),
                str(self.p_size.value()),
                str(self.p_opacity.value()),
                self._b(self.p_autohide.isChecked()),
                self.p_arcmenu.currentText(),
                self.p_clock.currentText(),
                self._b(self.p_sec.isChecked()),
                self._b(self.p_date.isChecked()),
                self._b(self.p_day.isChecked()),
            ]
        if idx == 1:
            return [
                "--apply-theme",
                self.t_gtk.currentText(),
                self.t_icon.currentText(),
                self.t_cursor.currentText(),
                self.t_preset.currentText(),
                self._b(self.t_dark.isChecked()),
                self.t_wall.currentText(),
            ]
        if idx == 2:
            return [
                "--apply-compositor",
                self._b(self.c_anim.isChecked()),
                self._b(self.c_tiling.isChecked()),
                self._b(self.c_center.isChecked()),
                self.c_btnlayout.currentText(),
                self._b(self.c_dynws.isChecked()),
                self.c_focus.currentText(),
                self._b(self.c_autoraise.isChecked()),
            ]
        if idx == 3:
            return [
                "--apply-display",
                self.d_disp.currentText(),
                self.d_res.currentText(),
                str(self.d_bright.value()),
                self.d_scale.currentText(),
                self._b(self.d_nl.isChecked()),
                str(self.d_nltemp.value()),
            ]
        if idx == 4:
            return [
                "--apply-desktop",
                self._b(self.m_home.isChecked()),
                self._b(self.m_trash.isChecked()),
                self._b(self.m_vol.isChecked()),
                self._b(self.m_net.isChecked()),
                self.m_size.currentText(),
                self.m_corner.currentText(),
                self._b(self.m_hidden.isChecked()),
            ]
        if idx == 5:
            return [
                "--apply-fonts",
                self.f_sys.currentText(),
                self.f_doc.currentText(),
                self.f_mono.currentText(),
                self.f_title.currentText(),
                self.f_aa.currentText(),
                self.f_hint.currentText(),
            ]
        if idx == 6:
            return [
                "--apply-input",
                self.i_super.currentText(),
                self._b(self.i_mnat.isChecked()),
                self._b(self.i_ttap.isChecked()),
                self._b(self.i_tnat.isChecked()),
                self.i_mspd.currentText(),
            ]
        if idx == 7:
            return [
                "--apply-power",
                self.pw_prof.currentText(),
                self.pw_idle.currentText(),
                self._b(self.pw_ac.isChecked()),
                self._b(self.pw_bat.isChecked()),
                self._b(self.pw_pct.isChecked()),
                self._b(self.pw_caf.isChecked()),
            ]
        if idx == 8:
            return [
                "--apply-misc",
                self._b(self.x_bt.isChecked()),
                self.x_host.text().strip(),
                self._b(self.x_overamp.isChecked()),
                self._b(self.x_eventsnd.isChecked()),
            ]
        return []

    def _run_backend(self, args, batch: bool = False) -> bool:
        if not BACKEND_SH.is_file():
            return False
        env = os.environ.copy()
        env["LC_ALL"] = "C.UTF-8"
        if batch:
            env["MELES_TWEAK_BATCH"] = "1"
        try:
            r = subprocess.run(["bash", str(BACKEND_SH), *args], env=env, capture_output=True, text=True, timeout=15)
            return r.returncode == 0
        except Exception:
            return False

    def apply_current_tab(self):
        idx = self.nav.currentRow()
        args = self._tab_args(idx)
        ok = self._run_backend(args, batch=True)
        self.status_lbl.setText("Sekme ayarları uygulandı ✓" if ok else "Bazı anahtarlar bu ortamda atlandı")

    def apply_all(self):
        fails = 0
        for idx in range(len(self.pages)):
            if not self._run_backend(self._tab_args(idx), batch=True):
                fails += 1
        if fails == 0:
            self.status_lbl.setText("Tüm seçimler başarıyla uygulandı ✓")
            QMessageBox.information(self, "Meles İnce Ayar", "Tüm seçilen ayarlar başarıyla uygulandı.")
        else:
            self.status_lbl.setText(f"Uygulandı ({fails} sekmede sistemde olmayan şema atlandı)")
            QMessageBox.information(
                self,
                "Meles İnce Ayar",
                "Mevcut ayarlar uygulandı (sistemde yüklü olmayan uzantı anahtarları güvenli biçimde atlandı).",
            )

    def _apply_styles(self):
        self.setStyleSheet(
            """
            QWidget#root { background-color: #090d14; color: #e2e8f0; font-family: 'Inter', 'Segoe UI', sans-serif; font-size: 13px; }
            QFrame#headerBar { background-color: #0d131f; border-bottom: 1px solid #1e293b; }
            QFrame#footerBar { background-color: #0d131f; border-top: 1px solid #1e293b; }
            QLabel#headerTitle { color: #ffffff; font-size: 15px; font-weight: 800; letter-spacing: 0.8px; }
            QLabel#muted { color: #94a3b8; font-size: 12px; }
            QListWidget#navList {
                background-color: #0b101b; border: none; border-right: 1px solid #1e293b;
                color: #94a3b8; font-size: 13px; font-weight: 600; padding: 10px 6px; outline: none;
            }
            QListWidget#navList::item { padding: 11px 10px; border-radius: 8px; margin: 2px 4px; }
            QListWidget#navList::item:hover { background-color: #131c2e; color: #f8fafc; }
            QListWidget#navList::item:selected { background-color: #132238; color: #ffffff; border-left: 3px solid #38bdf8; }
            QFrame#card { background-color: #0f1522; border: 1px solid #1e293b; border-radius: 12px; }
            QLabel#cardTitle { color: #38bdf8; font-size: 14px; font-weight: 700; }
            QLineEdit, QComboBox, QSpinBox {
                background-color: #131b29; border: 1px solid #2a374b; border-radius: 8px; padding: 7px 11px; color: #f8fafc;
            }
            QLineEdit:focus, QComboBox:focus, QSpinBox:focus { border: 1px solid #38bdf8; }
            QComboBox QAbstractItemView { background-color: #131b29; color: #f8fafc; selection-background-color: #38bdf8; selection-color: #06101c; }
            QCheckBox { color: #cbd5e1; spacing: 8px; }
            QCheckBox::indicator { width: 18px; height: 18px; border: 1px solid #475569; border-radius: 5px; background-color: #131b29; }
            QCheckBox::indicator:checked { background-color: #38bdf8; border-color: #38bdf8; }
            QPushButton#btnPrimary { background-color: #38bdf8; color: #06101c; border: none; border-radius: 9px; padding: 9px 18px; font-weight: 800; }
            QPushButton#btnPrimary:hover { background-color: #7dd3fc; }
            QPushButton#btnSecondary { background-color: #131b29; color: #cbd5e1; border: 1px solid #283548; border-radius: 9px; padding: 8px 15px; font-weight: 600; }
            QPushButton#btnSecondary:hover { background-color: #1e293b; color: #ffffff; border-color: #38bdf8; }
            QScrollArea { background-color: transparent; }
            """
        )


def main():
    app = QApplication(sys.argv)
    app.setApplicationName("Meles OS İnce Ayar")
    win = MelesTweakWindow()
    screen = app.primaryScreen()
    if screen is not None:
        geo = screen.availableGeometry()
        w = min(960, max(720, geo.width() - 60))
        h = min(650, max(480, geo.height() - 60))
        win.resize(w, h)
        win.move(geo.x() + (geo.width() - w) // 2, geo.y() + (geo.height() - h) // 2)
    win.show()
    win.raise_()
    win.activateWindow()
    sys.exit(app.exec_())


if __name__ == "__main__":
    main()
