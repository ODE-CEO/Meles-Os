#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
MELES OS - İNTERAKTİF SİSTEM TURU (TITANIUM TOUR UI)
"""

import os
import shutil
import subprocess
import sys
from pathlib import Path

from PyQt5.QtCore import Qt, QSize
from PyQt5.QtGui import QIcon, QPixmap
from PyQt5.QtWidgets import (
    QApplication,
    QFrame,
    QGridLayout,
    QHBoxLayout,
    QLabel,
    QMainWindow,
    QMessageBox,
    QPushButton,
    QStackedWidget,
    QVBoxLayout,
    QWidget,
)


def find_logo() -> str:
    here = Path(__file__).resolve().parent
    for candidate in (
        Path("/usr/share/icons/meleslogo.png"),
        here.parent / "meleslogo.png",
        here / "meleslogo.png",
        Path("/home/yagiz/meles_os_workspace/meleslogo.png"),
    ):
        if candidate.is_file():
            return str(candidate)
    return ""


def find_asset(rel: str) -> str:
    here = Path(__file__).resolve().parent
    for base in (here, Path("/usr/local/share/meles_karsilama"), Path("/usr/local/bin")):
        target = base / rel
        if target.exists():
            return str(target)
    return ""


def launch_command(cmds):
    """Try candidate command lists in order and detach."""
    for cmd in cmds:
        exe = cmd[0]
        if os.path.isabs(exe):
            if not os.path.exists(exe):
                continue
        elif shutil.which(exe) is None:
            continue
        try:
            subprocess.Popen(cmd, start_new_session=True)
            return True
        except OSError:
            continue
    return False


TOUR_SLIDES = [
    {
        "badge": "ADIM 1 / 6  •  MASAÜSTÜ",
        "title": "Modern Masaüstü ve Görev Çubuğu",
        "subtitle": "Sade, hızlı ve alıştığınız düzene uyumlu Titanium arayüz",
        "accent": "#38bdf8",
        "cards": [
            (
                "Sol Alt Köşe — Meles Başlat Menüsü",
                "Görev çubuğundaki M logosuna tıklayarak veya klavyeden Süper (Windows) tuşuna basarak tüm uygulamalara ve aramaya anında ulaşın.",
            ),
            (
                "Sağ Alt — Sistem Tepsisi ve Bildirimler",
                "Ses, Wi-Fi, Bluetooth, pil ve bildirim kontrolleri sağ alt köşede toplanır. Bildirimler dikkatinizi dağıtmadan sağ alttan belirir.",
            ),
            (
                "Esnek Panel Yerleşimi",
                "Görev çubuğunu alta, üste, sola veya sağa alabilir; yüksekliğini, saydamlığını ve simge stilini istediğiniz gibi değiştirebilirsiniz.",
            ),
        ],
        "actions": [
            ("Paneli & Saati Özelleştir", "ince_ayar"),
        ],
    },
    {
        "badge": "ADIM 2 / 6  •  UYGULAMALAR",
        "title": "Meles Merkez ve Paket Ekosistemi",
        "subtitle": "İhtiyacınız olan tüm uygulamalara tek noktadan ulaşın",
        "accent": "#22c55e",
        "cards": [
            (
                "Meles Merkez",
                "Oyun, ofis, yazılım geliştirme ve sistem araçlarını kategorilere ayrılmış temiz bir ekranda görüp tek tıkla başlatın.",
            ),
            (
                "Meles Paket & Güncelleme Merkezi",
                "APT ve Flathub depolarından yeni programlar arayın, kurun ve tüm sistem güncellemelerini grafik arayüzle yönetin.",
            ),
            (
                "Windows Uygulama Köprüsü (.exe / .msi)",
                "Wine tabanlı Meles Windows Köprüsü ile desteklenen .exe ve .msi kurulum dosyalarını doğrudan çift tıklayarak çalıştırabilirsiniz.",
            ),
        ],
        "actions": [
            ("Meles Merkez'i Aç", "merkez"),
            ("Paket Merkezini Aç", "paket"),
        ],
    },
    {
        "badge": "ADIM 3 / 6  •  ÖZELLEŞTİRME",
        "title": "Görünüm, Temalar ve İnce Ayar",
        "subtitle": "Meles OS'i tamamen kendi zevkinize göre şekillendirin",
        "accent": "#a855f7",
        "cards": [
            (
                "Hazır Meles Temaları ve Duvar Kağıtları",
                "Titanium Dark, Obsidian Pure Black, Midnight Blue, Nord Slate ve Clean Light temaları arasında canlı önizleme ile geçiş yapın.",
            ),
            (
                "Yazı Tipi, Ölçekleme ve Gece Işığı",
                "HiDPI ekran ölçekleme, sistem/terminal yazı tipleri ve göz yorgunluğunu azaltan Gece Işığı filtresini kolayca ayarlayın.",
            ),
            (
                "Pencere ve Giriş Kontrolleri",
                "Pencere düğmelerini sağa veya sola alın, kenara yaslamayı, touchpad dokunarak tıklama ve doğal kaydırmayı özelleştirin.",
            ),
        ],
        "actions": [
            ("İnce Ayar Merkezini Aç", "ince_ayar"),
        ],
    },
    {
        "badge": "ADIM 4 / 6  •  DONANIM & HIZ",
        "title": "Donanım, Sürücü ve Güç Yönetimi",
        "subtitle": "Performansı ve bağlantıları tek panelden kontrol edin",
        "accent": "#f59e0b",
        "cards": [
            (
                "Meles Kontrol Merkezi",
                "Ekran kartı sürücülerini algılayıp kurun, sistem kaynak kullanımını ve donanım durumunu cam arayüzden takip edin.",
            ),
            (
                "Güç Profilleri & ZRAM Optimizasyonu",
                "Yüksek Performans, Dengeli ve Güç Tasarrufu modları arasında geçiş yapın; ZRAM ve EarlyOOM ile bellek kararlılığını koruyun.",
            ),
            (
                "Telefon Bağlantısı (GSConnect)",
                "Android telefonunuzu kablosuz eşleştirerek bildirimleri, dosya paylaşımını ve pano eşitlemesini masaüstüne taşıyın.",
            ),
        ],
        "actions": [
            ("Kontrol Merkezini Aç", "kontrol"),
            ("Telefon Bağlantısı", "telefon"),
        ],
    },
    {
        "badge": "ADIM 5 / 6  •  GÜVENLİK & BAKIM",
        "title": "Yedekleme, Onarım ve Kurtarma",
        "subtitle": "Sisteminiz her senaryoya karşı güvende",
        "accent": "#ef4444",
        "cards": [
            (
                "Timeshift ile Anlık Sistem Yedekleme",
                "Önemli değişikliklerden önce geri yükleme noktaları oluşturun; sorun yaşarsanız sisteminizi güvenle önceki haline döndürün.",
            ),
            (
                "Meles Sistem Onarımı",
                "Bozuk paketleri, önyükleyici (GRUB) sorunlarını ve sürücü yapılandırmalarını otomatik tanılayıp onarın.",
            ),
            (
                "Açılış Kurtarma Menüsü",
                "Sistem açılmazsa GRUB menüsündeki 'Meles OS Kurtarma Menüsü' üzerinden gelişmiş kurtarma araçlarına ulaşabilirsiniz.",
            ),
        ],
        "actions": [
            ("Yedeklemeyi Aç", "yedek"),
            ("Sistem Onarımı", "onarim"),
        ],
    },
    {
        "badge": "ADIM 6 / 6  •  KISAYOLLAR & REHBER",
        "title": "Hızlı Kısayollar ve Keşfetmeye Hazırsınız",
        "subtitle": "Günlük işlerinizi hızlandıracak temel kısayollar ve belgeler",
        "accent": "#06b6d4",
        "cards": [
            (
                "Temel Klavye Kısayolları",
                "• Süper (Win): Başlat Menüsü    • Ctrl+Alt+T: Terminal\n"
                "• Alt+Tab: Pencere Değiştir    • Print: Ekran Görüntüsü",
            ),
            (
                "Kullanım Kılavuzu ve Meles Araçları",
                "Detaylı bilgi için Meles Kullanım Kılavuzunu açabilir veya tüm kurulu programları listelemek için Meles Araçlar'ı kullanabilirsiniz.",
            ),
            (
                "Topluluk ve Kaynak Kod",
                "Geri bildirim, öneri ve güncellemeler için GitHub sayfamızı ziyaret edebilirsiniz: github.com/ODE-CEO/Meles-Os",
            ),
        ],
        "actions": [
            ("Kullanım Kılavuzunu Aç", "kilavuz"),
            ("Meles Araçlarını Aç", "araclar"),
        ],
    },
]


class MelesTourWindow(QMainWindow):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("Meles OS — Etkileşimli Sistem Turu")
        self.resize(920, 640)
        self.setMinimumSize(780, 560)
        logo = find_logo()
        if logo:
            self.setWindowIcon(QIcon(logo))

        self.current_index = 0
        self.step_pills = []
        self._build_ui(logo)
        self._apply_styles()
        self._go_to(0)

    def _build_ui(self, logo_path: str):
        root = QWidget()
        root.setObjectName("root")
        self.setCentralWidget(root)

        outer = QVBoxLayout(root)
        outer.setContentsMargins(0, 0, 0, 0)
        outer.setSpacing(0)

        # Üst Başlık Çubuğu
        header = QFrame()
        header.setObjectName("headerBar")
        header.setFixedHeight(74)
        hl = QHBoxLayout(header)
        hl.setContentsMargins(24, 12, 24, 12)
        hl.setSpacing(14)

        logo_lbl = QLabel()
        if logo_path:
            pix = QPixmap(logo_path).scaled(
                42, 42, Qt.KeepAspectRatio, Qt.SmoothTransformation
            )
            logo_lbl.setPixmap(pix)
        else:
            logo_lbl.setText("M")
            logo_lbl.setObjectName("fallbackLogo")
        hl.addWidget(logo_lbl)

        brand_col = QVBoxLayout()
        brand_col.setSpacing(2)
        brand_title = QLabel("MELES OS SİSTEM TURU")
        brand_title.setObjectName("brandTitle")
        brand_sub = QLabel("Yeni sisteminizin özelliklerini adım adım keşfedin")
        brand_sub.setObjectName("brandSub")
        brand_col.addWidget(brand_title)
        brand_col.addWidget(brand_sub)
        hl.addLayout(brand_col)
        hl.addStretch(1)

        # Adım göstergesi pill butonları
        pills_row = QHBoxLayout()
        pills_row.setSpacing(8)
        for i in range(len(TOUR_SLIDES)):
            pill = QPushButton(str(i + 1))
            pill.setObjectName("stepPill")
            pill.setFixedSize(34, 34)
            pill.setCursor(Qt.PointingHandCursor)
            pill.clicked.connect(lambda _=False, idx=i: self._go_to(idx))
            self.step_pills.append(pill)
            pills_row.addWidget(pill)
        hl.addLayout(pills_row)
        outer.addWidget(header)

        # Orta Slayt Alanı
        self.stack = QStackedWidget()
        for slide in TOUR_SLIDES:
            self.stack.addWidget(self._create_slide_widget(slide))
        outer.addWidget(self.stack, 1)

        # Alt Gezinme Çubuğu
        footer = QFrame()
        footer.setObjectName("footerBar")
        footer.setFixedHeight(68)
        fl = QHBoxLayout(footer)
        fl.setContentsMargins(24, 12, 24, 12)

        self.btn_close = QPushButton("Turu Kapat")
        self.btn_close.setObjectName("btnSecondary")
        self.btn_close.setCursor(Qt.PointingHandCursor)
        self.btn_close.clicked.connect(self.close)

        self.progress_lbl = QLabel("1 / 6")
        self.progress_lbl.setObjectName("progressLabel")

        self.btn_prev = QPushButton("← Geri")
        self.btn_prev.setObjectName("btnSecondary")
        self.btn_prev.setCursor(Qt.PointingHandCursor)
        self.btn_prev.clicked.connect(lambda: self._go_to(self.current_index - 1))

        self.btn_next = QPushButton("İleri →")
        self.btn_next.setObjectName("btnPrimary")
        self.btn_next.setCursor(Qt.PointingHandCursor)
        self.btn_next.clicked.connect(self._on_next)

        fl.addWidget(self.btn_close)
        fl.addSpacing(16)
        fl.addWidget(self.progress_lbl)
        fl.addStretch(1)
        fl.addWidget(self.btn_prev)
        fl.addSpacing(8)
        fl.addWidget(self.btn_next)
        outer.addWidget(footer)

    def _create_slide_widget(self, slide: dict) -> QWidget:
        page = QWidget()
        layout = QVBoxLayout(page)
        layout.setContentsMargins(36, 26, 36, 22)
        layout.setSpacing(14)

        badge = QLabel(slide["badge"])
        badge.setStyleSheet(
            f"color: {slide['accent']}; font-size: 11px; font-weight: 700; letter-spacing: 1.5px;"
        )
        layout.addWidget(badge)

        title = QLabel(slide["title"])
        title.setObjectName("slideTitle")
        layout.addWidget(title)

        sub = QLabel(slide["subtitle"])
        sub.setObjectName("slideSub")
        sub.setWordWrap(True)
        layout.addWidget(sub)

        layout.addSpacing(4)

        grid = QGridLayout()
        grid.setSpacing(12)
        for idx, (card_title, card_desc) in enumerate(slide["cards"]):
            card = QFrame()
            card.setObjectName("infoCard")
            cl = QVBoxLayout(card)
            cl.setContentsMargins(18, 14, 18, 14)
            cl.setSpacing(6)

            ct = QLabel(card_title)
            ct.setObjectName("cardTitle")
            ct.setStyleSheet(f"color: {slide['accent']}; font-size: 14px; font-weight: 700;")
            cd = QLabel(card_desc)
            cd.setObjectName("cardDesc")
            cd.setWordWrap(True)
            cl.addWidget(ct)
            cl.addWidget(cd)
            grid.addWidget(card, idx, 0)
        layout.addLayout(grid)

        if slide.get("actions"):
            layout.addSpacing(4)
            act_row = QHBoxLayout()
            act_row.setSpacing(10)
            for label, action_id in slide["actions"]:
                btn = QPushButton(f"⚡  {label}")
                btn.setObjectName("btnAction")
                btn.setCursor(Qt.PointingHandCursor)
                btn.setMinimumHeight(40)
                btn.clicked.connect(lambda _=False, aid=action_id: self._run_action(aid))
                act_row.addWidget(btn)
            act_row.addStretch(1)
            layout.addLayout(act_row)

        layout.addStretch(1)
        return page

    def _run_action(self, action_id: str):
        here = Path(__file__).resolve().parent
        ws = here.parent
        mapping = {
            "ince_ayar": [
                ["bash", str(here / "meles_ince_ayar.sh")],
                ["/usr/local/bin/meles-ince-ayar"],
                ["bash", "/usr/local/share/meles_karsilama/meles_ince_ayar.sh"],
            ],
            "araclar": [
                ["bash", str(here / "meles_araclar.sh")],
                ["/usr/local/bin/meles-araclar"],
            ],
            "merkez": [
                ["python3", "/usr/local/bin/meles_merkez.py"],
                ["python3", str(ws / "meles_merkez.py")],
                ["gtk-launch", "Meles_Merkez"],
            ],
            "paket": [
                ["/usr/local/bin/meles-guncelleme-merkezi"],
                ["bash", str(ws / "guncelleme_merkezi.sh")],
                ["/usr/local/bin/meles-hizli-yukleyici.sh"],
            ],
            "kontrol": [
                ["python3", "/usr/local/bin/meles_glass_center.py"],
                ["python3", str(ws / "meles_glass_center.py")],
            ],
            "telefon": [
                ["/usr/local/bin/meles-telefon"],
                ["gnome-extensions", "prefs", "gsconnect@andyholmes.github.io"],
            ],
            "yedek": [
                ["/usr/local/bin/meles-yedekleme"],
                ["timeshift-launcher"],
                ["deja-dup"],
            ],
            "onarim": [
                ["python3", "/usr/local/bin/meles-sistem-onarim.py"],
                ["python3", str(ws / "meles-sistem-onarim.py")],
            ],
            "kilavuz": [
                ["xdg-open", str(here / "belgeler" / "Kılavuz.odt")],
                ["xdg-open", "/usr/local/share/meles_karsilama/belgeler/Kılavuz.odt"],
            ],
        }
        cmds = mapping.get(action_id, [])
        if not launch_command(cmds):
            QMessageBox.information(
                self,
                "Bilgi",
                "İlgili araç şu an sistemde bulunamadı (canlı ISO ortamında otomatik kullanılabilir).",
            )

    def _go_to(self, idx: int):
        if not (0 <= idx < len(TOUR_SLIDES)):
            return
        self.current_index = idx
        self.stack.setCurrentIndex(idx)
        self.progress_lbl.setText(f"Adım {idx + 1} / {len(TOUR_SLIDES)}")
        self.btn_prev.setEnabled(idx > 0)
        if idx == len(TOUR_SLIDES) - 1:
            self.btn_next.setText("Turu Bitir ✓")
        else:
            self.btn_next.setText("İleri →")

        for i, pill in enumerate(self.step_pills):
            pill.setProperty("active", i == idx)
            pill.setProperty("visited", i < idx)
            pill.style().unpolish(pill)
            pill.style().polish(pill)

    def _on_next(self):
        if self.current_index >= len(TOUR_SLIDES) - 1:
            self.close()
        else:
            self._go_to(self.current_index + 1)

    def _apply_styles(self):
        self.setStyleSheet(
            """
            QWidget#root { background-color: #090d14; color: #e2e8f0; font-family: 'Inter', 'Segoe UI', sans-serif; }
            QFrame#headerBar { background-color: #0d131f; border-bottom: 1px solid #1e293b; }
            QFrame#footerBar { background-color: #0d131f; border-top: 1px solid #1e293b; }
            QLabel#brandTitle { color: #f8fafc; font-size: 16px; font-weight: 800; letter-spacing: 1px; }
            QLabel#brandSub { color: #94a3b8; font-size: 12px; }
            QLabel#fallbackLogo { color: #38bdf8; font-size: 26px; font-weight: 900; }
            QLabel#slideTitle { color: #ffffff; font-size: 24px; font-weight: 800; }
            QLabel#slideSub { color: #94a3b8; font-size: 14px; }
            QLabel#progressLabel { color: #64748b; font-size: 12px; font-weight: 600; }
            QFrame#infoCard {
                background-color: #101827;
                border: 1px solid #1e293b;
                border-radius: 12px;
            }
            QFrame#infoCard:hover {
                border-color: #334155;
                background-color: #131d2f;
            }
            QLabel#cardDesc { color: #cbd5e1; font-size: 13px; line-height: 1.4; }
            QPushButton#stepPill {
                background-color: #151e2e;
                color: #94a3b8;
                border: 1px solid #243247;
                border-radius: 17px;
                font-weight: 700;
                font-size: 12px;
            }
            QPushButton#stepPill:hover { border-color: #38bdf8; color: #ffffff; }
            QPushButton#stepPill[visited="true"] {
                background-color: #0f2942;
                color: #7dd3fc;
                border-color: #0284c7;
            }
            QPushButton#stepPill[active="true"] {
                background-color: #38bdf8;
                color: #050a12;
                border-color: #38bdf8;
            }
            QPushButton#btnPrimary {
                background-color: #38bdf8;
                color: #050a12;
                border: none;
                border-radius: 9px;
                padding: 10px 22px;
                font-weight: 700;
                font-size: 13px;
            }
            QPushButton#btnPrimary:hover { background-color: #7dd3fc; }
            QPushButton#btnSecondary {
                background-color: #131b29;
                color: #cbd5e1;
                border: 1px solid #283548;
                border-radius: 9px;
                padding: 10px 18px;
                font-weight: 600;
                font-size: 13px;
            }
            QPushButton#btnSecondary:hover { background-color: #1e293b; color: #ffffff; }
            QPushButton#btnSecondary:disabled { color: #475569; border-color: #1e293b; }
            QPushButton#btnAction {
                background-color: #131f33;
                color: #38bdf8;
                border: 1px solid #1e3a5f;
                border-radius: 9px;
                padding: 8px 16px;
                font-weight: 700;
                font-size: 13px;
            }
            QPushButton#btnAction:hover {
                background-color: #1b2d4a;
                border-color: #38bdf8;
                color: #ffffff;
            }
            """
        )


def main():
    app = QApplication(sys.argv)
    app.setApplicationName("Meles OS Sistem Turu")
    win = MelesTourWindow()
    win.show()
    sys.exit(app.exec_())


if __name__ == "__main__":
    main()
