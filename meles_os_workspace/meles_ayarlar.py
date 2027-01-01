#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Meles OS - MELES AYARLAR
Kategori tabanlı sistem, güvenlik, donanım, ağ ve kişiselleştirme merkezi.
Meles OS araçlarına ve yerel masaüstü ayar panellerine güvenli biçimde bağlanır.
"""

import datetime
import getpass
import json
import os
import platform
import pwd
import re
import shutil
import socket
import subprocess
import sys
import unicodedata
from pathlib import Path

if os.environ.get("QT_QPA_PLATFORM") not in ("offscreen", "minimal"):
    if os.environ.get("DISPLAY"):
        os.environ["QT_QPA_PLATFORM"] = "xcb"
    else:
        os.environ.setdefault("QT_QPA_PLATFORM", "xcb")
os.environ.setdefault("QT_XCB_GL_INTEGRATION", "none")
os.environ.setdefault("QT_STYLE_OVERRIDE", "Fusion")

from PyQt5.QtCore import QSize, Qt, QTimer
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
    QStackedWidget,
    QVBoxLayout,
    QWidget,
)


APP_TITLE = "Meles Ayarlar"
APP_VERSION = "26S03"
SCRIPT_DIR = Path(globals().get("__file__", sys.argv[0] if sys.argv else "/usr/local/bin/meles_ayarlar.py")).resolve().parent


def apply_dark_palette(app=None):
    app = app or QApplication.instance()
    if app is None:
        return
    pal = QPalette()
    pal.setColor(QPalette.Window, QColor("#0b1017"))
    pal.setColor(QPalette.WindowText, QColor("#f3f6fa"))
    pal.setColor(QPalette.Base, QColor("#0f151e"))
    pal.setColor(QPalette.AlternateBase, QColor("#151d28"))
    pal.setColor(QPalette.ToolTipBase, QColor("#0f151e"))
    pal.setColor(QPalette.ToolTipText, QColor("#f3f6fa"))
    pal.setColor(QPalette.Text, QColor("#f3f6fa"))
    pal.setColor(QPalette.Button, QColor("#18212d"))
    pal.setColor(QPalette.ButtonText, QColor("#f3f6fa"))
    pal.setColor(QPalette.BrightText, QColor("#ffffff"))
    pal.setColor(QPalette.Highlight, QColor("#38bdf8"))
    pal.setColor(QPalette.HighlightedText, QColor("#07131d"))
    pal.setColor(QPalette.Disabled, QPalette.WindowText, QColor("#64748b"))
    pal.setColor(QPalette.Disabled, QPalette.Text, QColor("#64748b"))
    pal.setColor(QPalette.Disabled, QPalette.ButtonText, QColor("#64748b"))
    app.setPalette(pal)


def normalize_search(text):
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


PAGE_DEFS = [
    {"id": "sistem", "title": "Sistem", "letter": "S", "color": "#38bdf8",
     "desc": "Sistem durumu, güncellemeler, yedekleme ve kurtarma"},
    {"id": "bluetooth", "title": "Bluetooth ve Cihazlar", "letter": "B", "color": "#60a5fa",
     "desc": "Bluetooth, Wi-Fi, yazıcı, ses, fare ve klavye aygıtları"},
    {"id": "ag", "title": "Ağ ve İnternet", "letter": "A", "color": "#22d3ee",
     "desc": "Kablosuz ağlar, bağlantı profilleri, DNS ve paylaşım"},
    {"id": "kisisellestirme", "title": "Kişiselleştirme", "letter": "K", "color": "#f472b6",
     "desc": "Tema, duvar kağıdı, panel, yazı tipleri ve ekran"},
    {"id": "uygulamalar", "title": "Uygulamalar", "letter": "U", "color": "#818cf8",
     "desc": "Uygulama yönetimi, varsayılanlar, başlangıç ve izinler"},
    {"id": "gizlilik", "title": "Gizlilik ve Güvenlik", "letter": "G", "color": "#ef4444",
     "desc": "Güvenlik duvarı, gizlilik izinleri, hesaplar ve siber güvenlik"},
    {"id": "hesaplar", "title": "Hesaplar", "letter": "H", "color": "#fbbf24",
     "desc": "Kullanıcı hesabı, şifre, yönetici yetkisi ve oturum açma"},
    {"id": "saat_dil", "title": "Saat ve Dil", "letter": "D", "color": "#34d399",
     "desc": "Dil, bölge, saat dilimi, tarih ve klavye düzeni"},
    {"id": "oyun", "title": "Oyun", "letter": "O", "color": "#a78bfa",
     "desc": "Oyun uygulamaları, performans modu ve ekran kartı sürücüleri"},
    {"id": "erisilebilirlik", "title": "Erişilebilirlik", "letter": "E", "color": "#2dd4bf",
     "desc": "Kontrast, yazı boyutu, ekran okuyucu, klavye ve hareket"},
    {"id": "guc", "title": "Güç ve Pil", "letter": "P", "color": "#f97316",
     "desc": "Güç profili, pil durumu, bellek ve performans"},
    {"id": "depolama", "title": "Depolama", "letter": "D", "color": "#94a3b8",
     "desc": "Disk kullanımı, bölümler, temizlik, yedekleme ve USB yazıcı"},
    {"id": "guncelleme", "title": "Güncelleme ve Kurtarma", "letter": "G", "color": "#10b981",
     "desc": "Meles ve sistem güncellemeleri, onarım, kurtarma ve önyükleme"},
    {"id": "gelismis", "title": "Gelişmiş", "letter": "A", "color": "#c084fc",
     "desc": "Gelişmiş araçlar, servisler, donanım profili ve sistem turu"},
]


def _T(tool, *args):
    return {"tool": tool, "args": list(args)}


def _C(*args):
    return {"cmd": list(args)}


def _SP(special):
    return {"special": special}


def act(label, *candidates):
    return {"label": label, "candidates": list(candidates)}


CARD_DEFS = [
    # ------------------------------- SİSTEM -------------------------------
    {"id": "sistem_hakkinda", "page": "sistem", "kind": "info", "info_key": "sysinfo",
     "title": "Sistem Hakkında",
     "desc": "Meles OS sürümü, çekirdek, işlemci, bellek ve masaüstü ortamı",
     "keywords": "hakkinda surum cekirdek kernel islemci ram bellek masaustu bilgisayar adi"},
    {"id": "sistem_guncelleme", "page": "sistem", "kind": "actions",
     "title": "Güncellemeler",
     "desc": "Meles uygulamalarını ve sistem paketlerini güncelleyin",
     "keywords": "guncelleme update apt flatpak paket merkezi",
     "actions": [
         act("Meles Güncelleme Merkezi", _T("meles-os-guncelleme"), _T("meles_guncelleme_merkezi.py")),
         act("Paket Kurma ve Güncelleme", _T("meles-guncelleme-merkezi"), _T("guncelleme_merkezi.sh")),
         act("Meles Paket Merkezi", _T("meles-hizli-yukleyici.sh")),
     ]},
    {"id": "sistem_kontrol", "page": "sistem", "kind": "actions",
     "title": "Sistem İzleme ve Kontrol",
     "desc": "Görev yöneticisi, kaynak izleme ve sistem turu araçları",
     "keywords": "gorev yoneticisi tasking kontrol merkezi kaynak tur",
     "actions": [
         act("Meles Görev Yöneticisi", _T("meles-tasking"), _C("gnome-system-monitor"), _C("xfce4-taskmanager")),
         act("Meles Kontrol Merkezi", _T("meles_glass_center.py")),
         act("Meles Sistem Turu", _T("meles-tur"), _T("Meles_Karsilama/meles_tur.sh")),
     ]},
    {"id": "sistem_donanim", "page": "sistem", "kind": "info_actions", "info_key": "hardware",
     "title": "Donanım Profili ve Sürücüler",
     "desc": "Kaynak denetimi, önerilen masaüstü profili ve sürücü kurulumu",
     "keywords": "donanim profil dusuk kaynak ram cpu disk surucu",
     "actions": [
         act("Sürücü Kurma Merkezi", _T("meles-surucu-merkezi"), _T("meles_surucu_merkezi.py")),
         act("Meles Kontrol Merkezi", _T("meles_glass_center.py")),
     ]},
    {"id": "sistem_yedek", "page": "sistem", "kind": "actions",
     "title": "Yedekleme ve Geri Yükleme",
     "desc": "Timeshift ile sistem yedeği alın veya geri yükleyin",
     "keywords": "yedek yedekleme timeshift geri yukleme snapshot",
     "actions": [
         act("Meles Yedekleme", _T("meles-yedekleme"), _C("timeshift-launcher"), _C("timeshift-gtk"), _C("deja-dup")),
     ]},
    {"id": "sistem_onarim", "page": "sistem", "kind": "actions",
     "title": "Sistem Onarımı",
     "desc": "Paket, önyükleme ve sürücü tanılaması çalıştırın",
     "keywords": "onarim tamir sistem onarim paket grub tani",
     "actions": [
         act("Meles Sistem Onarımı", _T("meles-sistem-onarim.py")),
         act("Sistem Günlükleri", _C("gnome-logs"), _T("meles_glass_center.py")),
     ]},

    # ------------------------- BLUETOOTH VE CİHAZLAR ----------------------
    {"id": "bluetooth_durum", "page": "bluetooth", "kind": "info", "info_key": "bluetooth_status",
     "title": "Bluetooth Durumu",
     "desc": "Bluetooth servisinin güncel durumu ve aygıt yönetimi",
     "keywords": "bluetooth durum aygit service"},
    {"id": "bluetooth_aygitlar", "page": "bluetooth", "kind": "actions",
     "title": "Bluetooth Aygıtları",
     "desc": "Bluetooth aygıtlarını eşleştirin, bağlayın ve yönetin",
     "keywords": "bluetooth eslestir kulaklik fare klavye hoparlor aygit",
     "actions": [
         act("Cihaz Bağlantı Merkezi", _T("meles-baglanti"), _T("cihaz_baglama.sh")),
         act("Bluetooth Ayarları", _C("gnome-control-center", "bluetooth"), _C("bluetooth-manager")),
     ]},
    {"id": "bluetooth_wifi", "page": "bluetooth", "kind": "actions",
     "title": "Wi-Fi Ağları",
     "desc": "Kablosuz ağlara bağlanın ve bağlantıları yönetin",
     "keywords": "wifi kablosuz ag internet baglanti",
     "actions": [
         act("Cihaz Bağlantı Merkezi", _T("meles-baglanti"), _T("cihaz_baglama.sh")),
         act("Wi-Fi Ayarları", _C("gnome-control-center", "wifi"), _C("nm-connection-editor")),
     ]},
    {"id": "bluetooth_yazicilar", "page": "bluetooth", "kind": "actions",
     "title": "Yazıcılar",
     "desc": "Yazıcı ekleyin, kaldırın ve yazdırma kuyruğunu yönetin",
     "keywords": "yazici printer yazdirma cups kuyruk",
     "actions": [
         act("Yazıcı Ayarları", _C("gnome-control-center", "printers"), _C("system-config-printer")),
         act("Yazıcı Servisleri", _T("meles_arac_kutusu.py", "--tab", "services")),
     ]},
    {"id": "bluetooth_ses", "page": "bluetooth", "kind": "actions",
     "title": "Ses ve Hoparlör",
     "desc": "Ses aygıtlarını, giriş çıkış düzeylerini ve bildirim seslerini ayarlayın",
     "keywords": "ses hoparlor kulaklik mikrofon volume sound pavucontrol",
     "actions": [
         act("Ses Ayarları", _C("gnome-control-center", "sound"), _C("pavucontrol")),
         act("Meles İnce Ayar", _T("meles-ince-ayar"), _T("Meles_Karsilama/meles_ince_ayar.sh")),
     ]},
    {"id": "bluetooth_fare", "page": "bluetooth", "kind": "actions",
     "title": "Fare ve Dokunmatik Yüzey",
     "desc": "Fare hızı, doğal kaydırma ve dokunmatik yüzey seçenekleri",
     "keywords": "fare mouse touchpad dokunmatik yuzey imlec",
     "actions": [
         act("Fare ve Dokunmatik Ayarları", _C("gnome-control-center", "mouse"), _C("xfce4-mouse-settings")),
         act("Meles İnce Ayar", _T("meles-ince-ayar"), _T("Meles_Karsilama/meles_ince_ayar.sh")),
     ]},
    {"id": "bluetooth_klavye", "page": "bluetooth", "kind": "actions",
     "title": "Klavye",
     "desc": "Klavye düzeni, kısayollar ve giriş yöntemleri",
     "keywords": "klavye keyboard kisayol giris yontemi",
     "actions": [
         act("Klavye Ayarları", _C("gnome-control-center", "keyboard"), _C("xfce4-keyboard-settings")),
     ]},
    {"id": "bluetooth_telefon", "page": "bluetooth", "kind": "actions",
     "title": "Telefon Bağlantısı",
     "desc": "Telefonunuzu bilgisayara bağlayın ve bildirimleri eşitleyin",
     "keywords": "telefon telefon baglantisi kdeconnect gsconnect",
     "actions": [
         act("Telefon Bağlantısı", _T("meles-telefon"), _C("kdeconnect-app")),
     ]},

    # --------------------------- AĞ VE İNTERNET ---------------------------
    {"id": "ag_durum", "page": "ag", "kind": "info", "info_key": "network_status",
     "title": "Ağ Durumu",
     "desc": "Etkin ağ bağlantıları, arayüzler ve yerel adresler",
     "keywords": "ag durum ip baglanti internet wifi kablolu"},
    {"id": "ag_wifi", "page": "ag", "kind": "actions",
     "title": "Wi-Fi ve Bluetooth",
     "desc": "Kablosuz ağ ve Bluetooth aygıtlarını yönetin",
     "keywords": "wifi kablosuz bluetooth ag aygit",
     "actions": [
         act("Cihaz Bağlantı Merkezi", _T("meles-baglanti"), _T("cihaz_baglama.sh")),
         act("Wi-Fi Ayarları", _C("gnome-control-center", "wifi"), _C("nm-connection-editor")),
     ]},
    {"id": "ag_ayarlar", "page": "ag", "kind": "actions",
     "title": "Ağ Bağlantıları",
     "desc": "Kablolu ve kablosuz bağlantı profillerini düzenleyin",
     "keywords": "ag ayarlari baglanti profil dns ip kablolu",
     "actions": [
         act("Ağ Ayarları", _C("gnome-control-center", "network"), _C("nm-connection-editor")),
         act("Cihaz Bağlantı Merkezi", _T("meles-baglanti"), _T("cihaz_baglama.sh")),
     ]},
    {"id": "ag_dns", "page": "ag", "kind": "actions",
     "title": "Ağ ve DNS Sıfırla",
     "desc": "Ağ servisini yeniden başlatıp DNS önbelleğini temizleyin",
     "keywords": "dns sifirla ag yenile coz networkmanager",
     "actions": [
         act("Ağ ve DNS'yi Sıfırla", _T("meles-ayarlar", "--net-reset"), _T("gelismis_ayarlar.sh", "--net-reset")),
     ]},
    {"id": "ag_proxy", "page": "ag", "kind": "actions",
     "title": "Proxy Ayarları",
     "desc": "HTTP, HTTPS ve SOCKS vekil sunucularını yapılandırın",
     "keywords": "proxy vekil sunucu http https socks",
     "actions": [
         act("Ağ ve Proxy Ayarları", _C("gnome-control-center", "network"), _C("nm-connection-editor")),
     ]},
    {"id": "ag_paylasim", "page": "ag", "kind": "actions",
     "title": "Dosya Paylaşımı ve Erişim Noktası",
     "desc": "Yerel dosya paylaşımı ve kablosuz erişim noktası seçenekleri",
     "keywords": "paylasim hotspot erisim noktasi samba sharing",
     "actions": [
         act("Paylaşım Ayarları", _C("gnome-control-center", "sharing")),
         act("Cihaz Bağlantı Merkezi", _T("meles-baglanti"), _T("cihaz_baglama.sh")),
     ]},

    # --------------------------- KİŞİSELLEŞTİRME --------------------------
    {"id": "kisisel_tema", "page": "kisisellestirme", "kind": "choice",
     "schema": "org.gnome.desktop.interface", "key": "color-scheme",
     "options": [("Koyu", "prefer-dark"), ("Açık", "prefer-light")],
     "title": "Tema Modu",
     "desc": "Koyu veya açık arayüz temasını seçin",
     "keywords": "tema koyu acik dark light gorunum renk semasi"},
    {"id": "kisisel_duvar", "page": "kisisellestirme", "kind": "actions",
     "title": "Duvar Kağıdı ve Görünüm",
     "desc": "Arka plan resmi, renkler, ikonlar ve pencere görünümü",
     "keywords": "duvar kagidi wallpaper arka plan tema simge gorunum",
     "actions": [
         act("Meles İnce Ayar", _T("meles-ince-ayar"), _T("Meles_Karsilama/meles_ince_ayar.sh")),
         act("Arka Plan Ayarları", _C("gnome-control-center", "background")),
     ]},
    {"id": "kisisel_panel", "page": "kisisellestirme", "kind": "actions",
     "title": "Panel, Dock ve Başlat Menüsü",
     "desc": "Görev çubuğu, dock, saat biçimi ve başlat menüsü görünümü",
     "keywords": "panel dock gorev cubugu baslat menusu saat arcmennu dash",
     "actions": [
         act("Meles İnce Ayar", _T("meles-ince-ayar"), _T("Meles_Karsilama/meles_ince_ayar.sh")),
         act("Flutbox Görev Çubuğu", _T("meles_flutbox_panel_menu.py", "--settings")),
     ]},
    {"id": "kisisel_font", "page": "kisisellestirme", "kind": "actions",
     "title": "Yazı Tipleri ve Ölçekleme",
     "desc": "Sistem yazı tiplerini, punto boyutunu ve metin ölçeğini ayarlayın",
     "keywords": "yazi tipi font punto olcek scaling",
     "actions": [
         act("Meles İnce Ayar", _T("meles-ince-ayar"), _T("Meles_Karsilama/meles_ince_ayar.sh")),
         act("Yazı Tipi İyileştirme", _C("gnome-tweaks")),
     ]},
    {"id": "kisisel_ekran", "page": "kisisellestirme", "kind": "actions",
     "title": "Ekran ve Çözünürlük",
     "desc": "Ekran çözünürlüğü, ölçekleme, parlaklık ve gece ışığı",
     "keywords": "ekran monitor cozunurluk olcek parlaklik gece isigi",
     "actions": [
         act("Meles İnce Ayar", _T("meles-ince-ayar"), _T("Meles_Karsilama/meles_ince_ayar.sh")),
         act("Ekran Ayarları", _C("gnome-control-center", "display")),
     ]},
    {"id": "kisisel_gece", "page": "kisisellestirme", "kind": "toggle",
     "schema": "org.gnome.settings-daemon.plugins.color", "key": "night-light-enabled",
     "default": False,
     "title": "Gece Işığı",
     "desc": "Akşam saatlerinde mavi ışığı azaltarak göz yorgunluğunu düşürün",
     "keywords": "gece isigi night light mavi isik ekran"},
    {"id": "kisisel_ekran_alintisi", "page": "kisisellestirme", "kind": "actions",
     "title": "Ekran Alıntısı",
     "desc": "Ekranın tamamının veya bir bölümünün görüntüsünü alın",
     "keywords": "ekran alintisi screenshot resim goruntu yakala",
     "actions": [
         act("Hızlı Ekran Alıntısı", _T("meles-ekran-alintisi"), _C("gnome-screenshot", "--interactive")),
     ]},

    # ------------------------------ UYGULAMALAR ---------------------------
    {"id": "uygulamalar_merkez", "page": "uygulamalar", "kind": "actions",
     "title": "Meles Merkez",
     "desc": "Tüm uygulamaları, ayarları ve seçenekleri tek yerden arayın",
     "keywords": "meles merkez uygulamalar baslatici arama",
     "actions": [
         act("Meles Merkez'i Aç", _T("meles_merkez.py")),
     ]},
    {"id": "uygulamalar_paket", "page": "uygulamalar", "kind": "actions",
     "title": "Paket ve Uygulama Yönetimi",
     "desc": "Uygulama kurun, kaldırın ve sistem paketlerini yönetin",
     "keywords": "paket uygulama kur kaldir magaza apt flatpak",
     "actions": [
         act("Meles Paket Merkezi", _T("meles-hizli-yukleyici.sh")),
         act("Paket Kurma ve Güncelleme", _T("meles-guncelleme-merkezi"), _T("guncelleme_merkezi.sh")),
         act("Uygulama Mağazası", _C("gnome-software")),
     ]},
    {"id": "uygulamalar_varsayilan", "page": "uygulamalar", "kind": "actions",
     "title": "Varsayılan Uygulamalar",
     "desc": "Tarayıcı, dosya yöneticisi, e-posta ve medya varsayılanlarını seçin",
     "keywords": "varsayilan uygulamalar default tarayici mime dosya",
     "actions": [
         act("Varsayılan Uygulamalar", _C("gnome-control-center", "default-apps"), _C("xfce4-mime-settings")),
     ]},
    {"id": "uygulamalar_baslangic", "page": "uygulamalar", "kind": "actions",
     "title": "Başlangıç Uygulamaları",
     "desc": "Oturum açıldığında otomatik başlayan uygulamaları yönetin",
     "keywords": "baslangic autostart oturum uygulama startup",
     "actions": [
         act("Başlangıç Uygulamaları", _C("gnome-session-properties"), _C("xfce4-session-settings"), _SP("open_autostart")),
     ]},
    {"id": "uygulamalar_kaldir", "page": "uygulamalar", "kind": "actions",
     "title": "Yüklü Uygulamaları Yönet",
     "desc": "Uygulamaları dondurun, kaldırın veya Meles araçlarını seçerek silin",
     "keywords": "kaldir sil dondur uygulama yonetimi purge",
     "actions": [
         act("Tüm Uygulamaları Yönet", _T("meles-ayarlar", "--all-apps"), _T("gelismis_ayarlar.sh", "--all-apps")),
         act("Meles Araçlarını Seçerek Sil", _T("meles-ayarlar", "--remove-meles-apps"), _T("gelismis_ayarlar.sh", "--remove-meles-apps")),
     ]},
    {"id": "uygulamalar_izinler", "page": "uygulamalar", "kind": "actions",
     "title": "Uygulama İzinleri",
     "desc": "Kamera, mikrofon, konum, dosya ve bildirim izinlerini yönetin",
     "keywords": "uygulama izinleri permissions kamera mikrofon flatpak flatseal",
     "actions": [
         act("Uygulama İzinleri", _C("gnome-control-center", "applications"), _C("flatseal")),
         act("Gizlilik Ayarları", _C("gnome-control-center", "privacy")),
     ]},

    # -------------------------- GİZLİLİK VE GÜVENLİK ----------------------
    {"id": "guvenlik_duvari", "page": "gizlilik", "kind": "firewall",
     "title": "Güvenlik Duvarı (UFW)",
     "desc": "Gelen bağlantıları engelleyin, giden bağlantılara izin verin",
     "keywords": "guvenlik duvari firewall ufw koruma ag saldiri"},
    {"id": "guvenlik_kurallari", "page": "gizlilik", "kind": "info_actions", "info_key": "firewall_detail",
     "title": "Güvenlik Duvarı Kuralları",
     "desc": "Etkin güvenlik duvarı kurallarını görüntüleyin ve grafik araçla yönetin",
     "keywords": "ufw kural firewall kural gufw port",
     "actions": [
         act("Grafik Güvenlik Duvarı (Gufw)", _C("gufw"), _T("meles-ayarlar", "--fw-toggle"), _T("gelismis_ayarlar.sh", "--fw-toggle")),
     ]},
    {"id": "gizlilik_konum", "page": "gizlilik", "kind": "toggle",
     "schema": "org.gnome.system.location", "key": "enabled", "default": False,
     "title": "Konum Servisleri",
     "desc": "Uygulamaların konum bilginize erişmesine izin verin",
     "keywords": "konum location gizlilik gps servis"},
    {"id": "gizlilik_kamera", "page": "gizlilik", "kind": "toggle",
     "schema": "org.gnome.desktop.privacy", "key": "disable-camera", "default": False,
     "invert": True,
     "title": "Kameraya Erişime İzin Ver",
     "desc": "Kapatıldığında uygulamalar kamerayı kullanamaz",
     "keywords": "kamera camera gizlilik izin"},
    {"id": "gizlilik_mikrofon", "page": "gizlilik", "kind": "toggle",
     "schema": "org.gnome.desktop.privacy", "key": "disable-microphone", "default": False,
     "invert": True,
     "title": "Mikrofona Erişime İzin Ver",
     "desc": "Kapatıldığında uygulamalar mikrofona erişemez",
     "keywords": "mikrofon microphone gizlilik izin"},
    {"id": "gizlilik_gecmis", "page": "gizlilik", "kind": "toggle",
     "schema": "org.gnome.desktop.privacy", "key": "remember-recent-files", "default": True,
     "title": "Son Kullanılan Dosyaları Hatırla",
     "desc": "Son açılan dosyaları uygulamalarda ve dosya yöneticisinde listele",
     "keywords": "gecmis recent dosya gizlilik"},
    {"id": "gizlilik_rapor", "page": "gizlilik", "kind": "toggle",
     "schema": "org.gnome.desktop.privacy", "key": "report-technical-problems", "default": False,
     "title": "Teknik Hata Raporlarını Gönder",
     "desc": "Çökmelerde anonim teknik tanılama bilgisi paylaşın",
     "keywords": "rapor telemetri hata gizlilik"},
    {"id": "gizlilik_kullanim", "page": "gizlilik", "kind": "toggle",
     "schema": "org.gnome.desktop.privacy", "key": "send-software-usage-stats", "default": False,
     "title": "Kullanım İstatistiklerini Gönder",
     "desc": "Uygulama kullanımına ilişkin anonim istatistikleri paylaşın",
     "keywords": "istatistik telemetri kullanim gizlilik"},
    {"id": "guvenlik_ekran_kilidi", "page": "gizlilik", "kind": "toggle",
     "schema": "org.gnome.desktop.screensaver", "key": "lock-enabled", "default": True,
     "title": "Ekran Kilidi",
     "desc": "Ekran koruyucu veya boşta kalma başladığında parola isteyin",
     "keywords": "ekran kilit sifre screensaver guvenlik"},
    {"id": "guvenlik_hesaplar", "page": "gizlilik", "kind": "actions",
     "title": "Kullanıcı Hesapları ve Şifre",
     "desc": "Hesap bilgilerini, parolayı ve yönetici yetkilerini yönetin",
     "keywords": "hesap sifre parola kullanici yonetici sudo guvenlik",
     "actions": [
         act("Kullanıcı Yöneticisi", _T("meles_arac_kutusu.py", "--tab", "users")),
         act("Hesap Ayarları", _C("gnome-control-center", "user-accounts")),
     ]},
    {"id": "guvenlik_parola_kasasi", "page": "gizlilik", "kind": "actions",
     "title": "Parola Kasası ve Sertifikalar",
     "desc": "KeePassXC parola kasası, anahtarlar ve sistem sertifikaları",
     "keywords": "parola kasasi keepassxc sertifika seahorse anahtar guvenlik",
     "actions": [
         act("KeePassXC Parola Kasası", _C("keepassxc")),
         act("Sertifikalar ve Anahtarlar", _C("seahorse"), _C("org.gnome.CertificateViewer")),
     ]},
    {"id": "guvenlik_araclar", "page": "gizlilik", "kind": "actions",
     "title": "Siber Güvenlik Araçları",
     "desc": "Ağ analizi, sızma testi, parola denetimi ve güvenlik taraması",
     "keywords": "siber guvenlik wireshark nmap lynis ettercap tarama analiz",
     "actions": [
         act("Siber Güvenlik Uygulamaları", _T("meles_merkez.py", "--kategori", "Siber Güvenlik")),
         act("Wireshark", _C("wireshark")),
         act("KeePassXC", _C("keepassxc")),
     ]},
    {"id": "guvenlik_guncelleme", "page": "gizlilik", "kind": "actions",
     "title": "Güvenlik Güncellemeleri",
     "desc": "Meles uygulama ve sistem güvenlik güncellemelerini yükleyin",
     "keywords": "guvenlik guncelleme update yama patch",
     "actions": [
         act("Meles Güncelleme Merkezi", _T("meles-os-guncelleme"), _T("meles_guncelleme_merkezi.py")),
         act("Paket Güncellemeleri", _T("meles-guncelleme-merkezi"), _T("guncelleme_merkezi.sh")),
         act("Sistem Güncellemesi (APT)", _T("meles-ayarlar", "--sys-update"), _T("gelismis_ayarlar.sh", "--sys-update")),
     ]},

    # ------------------------------- HESAPLAR -----------------------------
    {"id": "hesaplar_bilgi", "page": "hesaplar", "kind": "info", "info_key": "account",
     "title": "Hesap Bilgileri",
     "desc": "Oturum açan kullanıcı, ev dizini, kabuk ve grup bilgileri",
     "keywords": "hesap kullanici profil bilgi ev dizini"},
    {"id": "hesaplar_yonet", "page": "hesaplar", "kind": "actions",
     "title": "Kullanıcıları Yönet",
     "desc": "Yeni kullanıcı ekleyin, silin ve yönetici (sudo) yetkisi verin",
     "keywords": "kullanici ekle sil yonetici sudo hesap",
     "actions": [
         act("Kullanıcı Yöneticisi", _T("meles_arac_kutusu.py", "--tab", "users")),
         act("Hesap Ayarları", _C("gnome-control-center", "user-accounts")),
     ]},
    {"id": "hesaplar_sifre", "page": "hesaplar", "kind": "actions",
     "title": "Şifre Değiştir",
     "desc": "Oturum açma parolanızı ve kullanıcı parolalarını güncelleyin",
     "keywords": "sifre parola degistir hesap",
     "actions": [
         act("Kullanıcı Yöneticisi", _T("meles_arac_kutusu.py", "--tab", "users")),
         act("Hesap Ayarları", _C("gnome-control-center", "user-accounts")),
     ]},
    {"id": "hesaplar_otomatik", "page": "hesaplar", "kind": "actions",
     "title": "Oturum Açma ve Giriş",
     "desc": "Otomatik giriş, oturum türü ve giriş ekranı seçenekleri",
     "keywords": "oturum giris otomatik login gdm ekran",
     "actions": [
         act("Hesap Ayarları", _C("gnome-control-center", "user-accounts")),
         act("Meles İnce Ayar", _T("meles-ince-ayar"), _T("Meles_Karsilama/meles_ince_ayar.sh")),
     ]},
    {"id": "hesaplar_parola_kasasi", "page": "hesaplar", "kind": "actions",
     "title": "Parola Kasası",
     "desc": "KeePassXC ile parolalarınızı ve anahtarlarınızı güvenle saklayın",
     "keywords": "keepassxc parola kasa sifre hesap",
     "actions": [
         act("KeePassXC", _C("keepassxc")),
     ]},

    # ----------------------------- SAAT VE DİL -----------------------------
    {"id": "dil_bilgi", "page": "saat_dil", "kind": "info", "info_key": "locale_info",
     "title": "Dil, Saat ve Bölge",
     "desc": "Geçerli sistem dili, saat dilimi, klavye düzeni ve tarih",
     "keywords": "dil saat bolge tarih klavye locale timezone"},
    {"id": "dil_ayarlari", "page": "saat_dil", "kind": "actions",
     "title": "Dil ve Bölge",
     "desc": "Sistem dilini, bölgesel biçimleri ve para birimini ayarlayın",
     "keywords": "dil bolge language locale cevirme",
     "actions": [
         act("Dil ve Bölge Ayarları", _C("gnome-control-center", "region")),
         act("Meles İnce Ayar", _T("meles-ince-ayar"), _T("Meles_Karsilama/meles_ince_ayar.sh")),
     ]},
    {"id": "saat_ayarlari", "page": "saat_dil", "kind": "actions",
     "title": "Tarih ve Saat",
     "desc": "Saat dilimi, otomatik saat ve sistem saati ayarları",
     "keywords": "tarih saat time date timezone ntp",
     "actions": [
         act("Tarih ve Saat Ayarları", _C("gnome-control-center", "datetime")),
         act("Meles İnce Ayar", _T("meles-ince-ayar"), _T("Meles_Karsilama/meles_ince_ayar.sh")),
     ]},
    {"id": "dil_klavye", "page": "saat_dil", "kind": "actions",
     "title": "Klavye Düzeni",
     "desc": "Klavye düzeni, giriş kaynakları ve kısayollar",
     "keywords": "klavye duzen layout input kaynak",
     "actions": [
         act("Klavye Ayarları", _C("gnome-control-center", "keyboard"), _C("xfce4-keyboard-settings")),
     ]},
    {"id": "dil_bicim", "page": "saat_dil", "kind": "actions",
     "title": "Saat ve Tarih Biçimi",
     "desc": "Panel saatinde tarih, saniye ve 12/24 saat biçimini ayarlayın",
     "keywords": "saat bicim tarih format panel 24h am pm",
     "actions": [
         act("Meles İnce Ayar", _T("meles-ince-ayar"), _T("Meles_Karsilama/meles_ince_ayar.sh")),
     ]},

    # -------------------------------- OYUN --------------------------------
    {"id": "oyun_uygulamalar", "page": "oyun", "kind": "actions",
     "title": "Oyun Uygulamaları",
     "desc": "Steam, Lutris ve Meles Merkez'deki oyun araçlarını açın",
     "keywords": "oyun steam lutris oyun uygulama oyunlar",
     "actions": [
         act("Oyun Uygulamalarını Gör", _T("meles_merkez.py", "--kategori", "Oyun")),
         act("Steam", _C("steam")),
         act("Lutris", _C("lutris")),
     ]},
    {"id": "oyun_turbo", "page": "oyun", "kind": "actions",
     "title": "Meles Turbo (Performans Modu)",
     "desc": "İşlemci performans profilini en yüksek düzeye ayarlayın",
     "keywords": "turbo performans hiz oyun islemci governor",
     "actions": [
         act("Meles Turbo'yu Başlat", _T("meles-turbo-launcher.sh"), _T("meles-turbo.sh")),
     ]},
    {"id": "oyun_surucu", "page": "oyun", "kind": "actions",
     "title": "Ekran Kartı ve Oyun Sürücüleri",
     "desc": "Ekran kartı, Wi-Fi, ses ve sistem sürücülerini algılayıp kurun",
     "keywords": "surucu ekran karti gpu nvidia amd oyun",
     "actions": [
         act("Sürücü Kurma Merkezi", _T("meles-surucu-merkezi"), _T("meles_surucu_merkezi.py")),
     ]},
    {"id": "oyun_profil", "page": "oyun", "kind": "info_actions", "info_key": "hardware",
     "title": "Oyun İçin Donanım Profili",
     "desc": "Kaynak profili, önerilen masaüstü ve performans değerlendirmesi",
     "keywords": "donanim profil oyun performans dusuk kaynak",
     "actions": [
         act("Meles Kontrol Merkezi", _T("meles_glass_center.py")),
         act("Meles Görev Yöneticisi", _T("meles-tasking"), _C("gnome-system-monitor")),
     ]},

    # --------------------------- ERİŞİLEBİLİRLİK --------------------------
    {"id": "erisim_kontrast", "page": "erisilebilirlik", "kind": "toggle",
     "schema": "org.gnome.desktop.a11y.interface", "key": "high-contrast", "default": False,
     "title": "Yüksek Kontrast",
     "desc": "Metin ve arayüz öğelerinin kontrastını artırın",
     "keywords": "erisilebilirlik kontrast gorme az goren"},
    {"id": "erisim_yazi", "page": "erisilebilirlik", "kind": "choice",
     "schema": "org.gnome.desktop.interface", "key": "text-scaling-factor",
     "options": [("Normal (%100)", "1.0"), ("Büyük (%125)", "1.25"), ("Çok Büyük (%150)", "1.5")],
     "title": "Yazı Boyutu",
     "desc": "Sistem genelindeki metin ölçeğini ayarlayın",
     "keywords": "erisilebilirlik yazi boyutu buyuk scaling okuma"},
    {"id": "erisim_ekran_okuyucu", "page": "erisilebilirlik", "kind": "toggle",
     "schema": "org.gnome.desktop.a11y.applications", "key": "screen-reader-enabled", "default": False,
     "title": "Ekran Okuyucu",
     "desc": "Ekrandaki metni ve arayüz öğelerini sesli okuyun (Orca)",
     "keywords": "erisilebilirlik ekran okuyucu orca sesli"},
    {"id": "erisim_ekran_klavyesi", "page": "erisilebilirlik", "kind": "toggle",
     "schema": "org.gnome.desktop.a11y.applications", "key": "screen-keyboard-enabled", "default": False,
     "title": "Ekran Klavyesi",
     "desc": "Fare veya dokunmatik ekranla yazmak için ekran klavyesini göster",
     "keywords": "erisilebilirlik ekran klavyesi tus"},
    {"id": "erisim_yavas_tuslar", "page": "erisilebilirlik", "kind": "toggle",
     "schema": "org.gnome.desktop.a11y.keyboard", "key": "slowkeys-enable", "default": False,
     "title": "Yavaş Tuşlar",
     "desc": "Yanlışlıkla tuşa basmayı önlemek için kısa basışları yok sayın",
     "keywords": "erisilebilirlik yavas tuslar klavye"},
    {"id": "erisim_yapiskan_tuslar", "page": "erisilebilirlik", "kind": "toggle",
     "schema": "org.gnome.desktop.a11y.keyboard", "key": "stickykeys-enable", "default": False,
     "title": "Yapışkan Tuşlar",
     "desc": "Kısayol tuşlarını tek tek basarak kullanın",
     "keywords": "erisilebilirlik yapiskan tuslar klavye"},
    {"id": "erisim_animasyon", "page": "erisilebilirlik", "kind": "toggle",
     "schema": "org.gnome.desktop.interface", "key": "enable-animations", "default": True,
     "title": "Animasyonları Göster",
     "desc": "Hareketi azaltmak veya performans için animasyonları kapatın",
     "keywords": "erisilebilirlik animasyon hareket azalt"},
    {"id": "erisim_fare", "page": "erisilebilirlik", "kind": "toggle",
     "schema": "org.gnome.desktop.a11y.mouse", "key": "dwell-click-enabled", "default": False,
     "title": "Bakışla Tıklama (Dwell Click)",
     "desc": "Fare imleci durduğunda otomatik tıklama yapın",
     "keywords": "erisilebilirlik fare dwell click"},
    {"id": "erisim_ayarlar", "page": "erisilebilirlik", "kind": "actions",
     "title": "Erişilebilirlik Ayarları",
     "desc": "Tüm erişilebilirlik ve yardımcı teknoloji seçeneklerini açın",
     "keywords": "erisilebilirlik universal access yardimci teknoloji",
     "actions": [
         act("Erişilebilirlik Ayarları", _C("gnome-control-center", "universal-access")),
     ]},

    # ----------------------------- GÜÇ VE PİL -----------------------------
    {"id": "guc_profil", "page": "guc", "kind": "actions",
     "title": "Güç Profili",
     "desc": "Güç tasarrufu, dengeli veya yüksek performans modunu seçin",
     "keywords": "guc profil performans tasarruf pil governor power",
     "actions": [
         act("Güç Tasarrufu", _SP("power_saver")),
         act("Dengeli", _SP("power_balanced")),
         act("Yüksek Performans", _SP("power_performance")),
         act("Güç Ayarları", _C("gnome-control-center", "power")),
     ]},
    {"id": "guc_pil", "page": "guc", "kind": "info", "info_key": "battery",
     "title": "Pil Durumu",
     "desc": "Pil doluluk oranı ve şarj durumu",
     "keywords": "pil batarya sarj battery"},
    {"id": "guc_pil_ayarlar", "page": "guc", "kind": "actions",
     "title": "Pil ve Uyku Ayarları",
     "desc": "Askıya alma, ekran karartma ve güç kullanımı seçenekleri",
     "keywords": "pil uyku askiya guc ekran karartma",
     "actions": [
         act("Güç ve Uyku Ayarları", _C("gnome-control-center", "power")),
         act("Meles İnce Ayar", _T("meles-ince-ayar"), _T("Meles_Karsilama/meles_ince_ayar.sh")),
     ]},
    {"id": "guc_bellek", "page": "guc", "kind": "actions",
     "title": "RAM ve Önbellek Temizle",
     "desc": "Sistem önbelleğini boşaltarak belleği rahatlatın",
     "keywords": "ram bellek onbellek temizle hiz cache",
     "actions": [
         act("RAM ve Önbelleği Temizle", _T("meles-ayarlar", "--clear-ram"), _T("gelismis_ayarlar.sh", "--clear-ram")),
     ]},
    {"id": "guc_swappiness", "page": "guc", "kind": "actions",
     "title": "Disk Takas (Swappiness)",
     "desc": "RAM dolmadan diske yazma eğilimini ayarlayın",
     "keywords": "swappiness swap takas disk bellek",
     "actions": [
         act("Swappiness Ayarı", _T("meles-ayarlar", "--swap-tune"), _T("gelismis_ayarlar.sh", "--swap-tune")),
     ]},
    {"id": "guc_turbo", "page": "guc", "kind": "actions",
     "title": "Meles Turbo",
     "desc": "Performans modu ve tepsi araçları",
     "keywords": "turbo performans guc islemci",
     "actions": [
         act("Meles Turbo'yu Başlat", _T("meles-turbo-launcher.sh"), _T("meles-turbo.sh")),
     ]},

    # ------------------------------ DEPOLAMA ------------------------------
    {"id": "depolama_disk", "page": "depolama", "kind": "info", "info_key": "diskinfo",
     "title": "Depolama Alanı",
     "desc": "Kök dizin ve ev dizini kullanımı",
     "keywords": "disk depolama alan bos dolu gb"},
    {"id": "depolama_arac", "page": "depolama", "kind": "actions",
     "title": "Diskler ve Bölümler",
     "desc": "Diskleri, bölümleri ve bağlama noktalarını yönetin",
     "keywords": "disk bolum gparted gnome disks bicimlendirme",
     "actions": [
         act("Diskler", _C("gnome-disks")),
         act("GParted Bölüm Yöneticisi", _C("gparted")),
         act("Sistem Bilgisi", _T("meles_arac_kutusu.py", "--tab", "sysinfo")),
     ]},
    {"id": "depolama_temizlik", "page": "depolama", "kind": "actions",
     "title": "Sistem Temizliği",
     "desc": "Önbellek, günlük ve geçici dosyaları temizleyin",
     "keywords": "temizlik onbellek cache journal cop kutusu gereksiz",
     "actions": [
         act("Sistem Temizliği", _T("meles_arac_kutusu.py", "--tab", "cleanup")),
     ]},
    {"id": "depolama_yedek", "page": "depolama", "kind": "actions",
     "title": "Yedekleme ve Geri Yükleme",
     "desc": "Sistem yedeği alın veya önceki bir yedekten geri yükleyin",
     "keywords": "yedek yedekleme timeshift geri yukleme",
     "actions": [
         act("Meles Yedekleme", _T("meles-yedekleme"), _C("timeshift-launcher")),
     ]},
    {"id": "depolama_usb", "page": "depolama", "kind": "actions",
     "title": "USB'ye ISO Yaz",
     "desc": "Meles OS veya başka bir ISO dosyasını çıkarılabilir USB belleğe yazın",
     "keywords": "usb iso yazici bellek format dogrulama",
     "actions": [
         act("Meles USB Yazıcı", _T("meles_usb_yazici.py")),
     ]},
    {"id": "depolama_cop", "page": "depolama", "kind": "actions",
     "title": "Çöp Kutusu ve Geçici Dosyalar",
     "desc": "Çöp kutusunu açın veya geçici dosyaları temizleyin",
     "keywords": "cop kutusu trash gecici tmp temizle",
     "actions": [
         act("Çöp Kutusunu Aç", _SP("open_trash")),
         act("Sistem Temizliği", _T("meles_arac_kutusu.py", "--tab", "cleanup")),
     ]},

    # ------------------------ GÜNCELLEME VE KURTARMA ----------------------
    {"id": "guncelleme_meles", "page": "guncelleme", "kind": "info_actions", "info_key": "version",
     "title": "Meles Güncelleme Merkezi",
     "desc": "Meles uygulamalarını GitHub sunucusundan güncelleyin",
     "keywords": "guncelleme meles github surum update",
     "actions": [
         act("Meles Güncelleme Merkezi", _T("meles-os-guncelleme"), _T("meles_guncelleme_merkezi.py")),
     ]},
    {"id": "guncelleme_sistem", "page": "guncelleme", "kind": "actions",
     "title": "Sistem ve Paket Güncellemeleri",
     "desc": "APT, Flatpak ve sistem paketlerini güncelleyin",
     "keywords": "apt flatpak paket guncelleme sistem yukseltme",
     "actions": [
         act("Paket Kurma ve Güncelleme", _T("meles-guncelleme-merkezi"), _T("guncelleme_merkezi.sh")),
         act("Meles Paket Merkezi", _T("meles-hizli-yukleyici.sh")),
         act("Sistemi Güncelle (APT)", _T("meles-ayarlar", "--sys-update"), _T("gelismis_ayarlar.sh", "--sys-update")),
     ]},
    {"id": "guncelleme_onarim", "page": "guncelleme", "kind": "actions",
     "title": "Sistem Onarımı",
     "desc": "Kırık paketleri, önyüklemeyi ve sistem günlüklerini onarın",
     "keywords": "onarim tamir paket dpkg grub sistem",
     "actions": [
         act("Meles Sistem Onarımı", _T("meles-sistem-onarim.py")),
         act("Paketleri Onar ve Temizle", _T("meles-ayarlar", "--sys-repair"), _T("gelismis_ayarlar.sh", "--sys-repair")),
     ]},
    {"id": "guncelleme_kurtarma", "page": "guncelleme", "kind": "actions",
     "title": "Kurtarma ve Hata Ekranı",
     "desc": "Kurtarma menüsünü ve hata ekranı testini açın",
     "keywords": "kurtarma recovery bsod hata ekran test",
     "actions": [
         act("Kurtarma Menüsü Testi", _T("meles-kurtarma-test"), _T("meles-kurtarma-test.sh")),
         act("Meles Sistem Onarımı", _T("meles-sistem-onarim.py")),
     ]},
    {"id": "guncelleme_boot", "page": "guncelleme", "kind": "actions",
     "title": "Önyükleme (GRUB) Ayarları",
     "desc": "Açılış menüsü bekleme süresi ve önyükleme seçenekleri",
     "keywords": "grub boot onyukleme acilis timeout menu",
     "actions": [
         act("Açılış Ayarları", _T("meles-ayarlar", "--boot-opts"), _T("gelismis_ayarlar.sh", "--boot-opts")),
     ]},

    # ------------------------------ GELİŞMİŞ ------------------------------
    {"id": "gelismis_ayarlar", "page": "gelismis", "kind": "actions",
     "title": "Gelişmiş Ayarlar (Kontrol Merkezi)",
     "desc": "Temalar, ağ, güvenlik, performans ve bakım araçlarını tek yerde açın",
     "keywords": "gelismis ayarlar kontrol merkezi tema ag guvenlik bakim",
     "actions": [
         act("Gelişmiş Ayarlar", _T("meles-ayarlar-gui"), _T("meles_ayarlar_menu.py"), _T("meles-ayarlar")),
         act("Meles İnce Ayar (Tüm Sekmeler)", _T("meles-ince-ayar"), _T("Meles_Karsilama/meles_ince_ayar.sh")),
     ]},
    {"id": "gelismis_kontrol", "page": "gelismis", "kind": "actions",
     "title": "Meles Kontrol Merkezi",
     "desc": "Donanım, kaynak izleme, performans ve görünüm yönetimi",
     "keywords": "kontrol merkezi donanim kaynak performans gorunum",
     "actions": [
         act("Meles Kontrol Merkezi", _T("meles_glass_center.py")),
     ]},
    {"id": "gelismis_arac_kutusu", "page": "gelismis", "kind": "actions",
     "title": "Meles Araç Kutusu",
     "desc": "Sistem temizliği, servisler, kullanıcılar ve sistem bilgisi",
     "keywords": "arac kutusu temizlik servis kullanici sistem bilgisi",
     "actions": [
         act("Hızlı İşlemler", _T("meles_arac_kutusu.py")),
         act("Gelişmiş Araçlar", _T("meles_arac_kutusu.py", "--tab", "cleanup")),
     ]},
    {"id": "gelismis_servisler", "page": "gelismis", "kind": "actions",
     "title": "Servis Yöneticisi",
     "desc": "Sistem servislerini başlatın, durdurun ve açılışta etkinleştirin",
     "keywords": "servis systemctl servis yoneticisi daemon",
     "actions": [
         act("Servis Yöneticisi", _T("meles_arac_kutusu.py", "--tab", "services")),
     ]},
    {"id": "gelismis_donanim", "page": "gelismis", "kind": "info_actions", "info_key": "hardware",
     "title": "Donanım Denetimi ve Düşük Kaynak Modu",
     "desc": "Kaynak profili, önerilen masaüstü ve düşük kaynak uyumu",
     "keywords": "donanim denetimi dusuk kaynak modu profil ram cpu disk",
     "actions": [
         act("Meles Kontrol Merkezi", _T("meles_glass_center.py")),
         act("Meles Görev Yöneticisi", _T("meles-tasking"), _C("gnome-system-monitor")),
     ]},
    {"id": "gelismis_tur", "page": "gelismis", "kind": "actions",
     "title": "Meles Sistem Turu",
     "desc": "Sistem ve masaüstü araçlarını adım adım tanıyın",
     "keywords": "sistem turu rehber tanitim tur",
     "actions": [
         act("Meles Sistem Turu", _T("meles-tur"), _T("Meles_Karsilama/meles_tur.sh")),
     ]},
    {"id": "gelismis_uzantilar", "page": "gelismis", "kind": "actions",
     "title": "Masaüstü Uzantıları",
     "desc": "GNOME uzantılarını ve masaüstü eklentilerini yönetin",
     "keywords": "uzanti extension gnome eklenti masaustu",
     "actions": [
         act("Uzantılar", _C("gnome-extensions-app"), _C("gnome-extensions", "list")),
     ]},
]


PAGE_BY_ID = {page["id"]: page for page in PAGE_DEFS}
PAGE_INDEX = {page["id"]: idx for idx, page in enumerate(PAGE_DEFS)}
CARD_BY_ID = {card["id"]: card for card in CARD_DEFS}
CARD_PAGE = {card["id"]: card["page"] for card in CARD_DEFS}

def _catalog_action_keys(card):
    """Meles Merkez'in aksiyon bazlı tekilleştirmesi için aday anahtarları."""
    groups = []
    for action in card.get("actions", []) or []:
        keys = []
        for cand in action.get("candidates", []) or []:
            if not isinstance(cand, dict):
                continue
            tool = cand.get("tool")
            if tool:
                parts = [str(tool).strip().lower()]
                args = cand.get("args") or []
                if isinstance(args, (list, tuple)):
                    parts.extend(str(arg).strip().lower() for arg in args)
                keys.append(" ".join(part for part in parts if part))
            cmd = cand.get("cmd")
            if isinstance(cmd, (list, tuple)) and cmd:
                keys.append(" ".join(str(part).strip().lower() for part in cmd if str(part).strip()))
            special = cand.get("special")
            if special:
                keys.append("special:" + str(special).strip().lower())
        if keys:
            groups.append(sorted(set(keys)))
    return groups


# Meles Merkez'in "Ayarlar ve Seçenekler" kataloğu için düz liste.
SETTING_CATALOG = []
for _card in CARD_DEFS:
    _page = PAGE_BY_ID.get(_card["page"], {})
    _keywords = " ".join(
        part for part in (
            _card.get("keywords", ""),
            _page.get("title", ""),
            _page.get("desc", ""),
            "ayar seçenek seçenekleri",
        ) if part
    )
    SETTING_CATALOG.append(
        {
            "id": _card["id"],
            "page": _card["page"],
            "page_title": _page.get("title", ""),
            "title": _card["title"],
            "desc": _card["desc"],
            "keywords": _keywords,
            "action_keys": _catalog_action_keys(_card),
        }
    )


TOOL_ALIASES = {
    "meles-os-guncelleme": ("meles_guncelleme_merkezi.py",),
    "meles-guncelleme-merkezi": ("guncelleme_merkezi.sh",),
    "meles-baglanti": ("cihaz_baglama.sh",),
    "meles-ayarlar-gui": ("meles_ayarlar_menu.py",),
    "meles-ayarlar": ("gelismis_ayarlar.sh",),
    "meles-ince-ayar": ("Meles_Karsilama/meles_ince_ayar_ui.py", "Meles_Karsilama/meles_ince_ayar.sh"),
    "meles-tur": ("Meles_Karsilama/meles_tur_ui.py", "Meles_Karsilama/meles_tur.sh"),
    "meles-kurtarma-test": ("meles-kurtarma-test.sh",),
    "meles-donanim-denetimi.sh": ("meles_donanim_denetimi.sh",),
    "meles-surucu-merkezi": ("meles_surucu_merkezi.py",),
}


def _is_elf(path):
    try:
        with open(path, "rb") as handle:
            return handle.read(4) == b"\x7fELF"
    except OSError:
        return False


def _candidate_paths(name):
    if os.path.isabs(name):
        return [Path(name)]
    names = [name, *TOOL_ALIASES.get(name, ())]
    base_dirs = [
        Path("/usr/local/bin"),
        SCRIPT_DIR,
        Path("/usr/local/share/meles_karsilama"),
        Path("/usr/local/share/meles_kurulum"),
        SCRIPT_DIR / "Meles_Karsilama",
    ]
    result = []
    for item in names:
        if "/" in item:
            p = Path(item)
            if p.is_absolute():
                candidates = [p]
            else:
                candidates = [
                    SCRIPT_DIR / p,
                    Path("/usr/local/share/meles_karsilama") / p.name,
                    Path("/usr/local/bin") / p.name,
                ]
        else:
            candidates = [d / item for d in base_dirs]
        for candidate in candidates:
            if candidate not in result:
                result.append(candidate)
    return result


def tool_command(name, *args):
    """Meles aracı veya yerel betik için çalıştırılabilir komut üretir."""
    for path in _candidate_paths(name):
        if not path.is_file():
            continue
        if _is_elf(path):
            return [str(path), *args]
        if path.suffix == ".py":
            return [sys.executable or "python3", str(path), *args]
        if path.suffix == ".sh":
            if os.access(str(path), os.X_OK):
                return [str(path), *args]
            return ["bash", str(path), *args]
        if os.access(str(path), os.X_OK):
            return [str(path), *args]
        return ["bash", str(path), *args]
    resolved = shutil.which(name)
    if resolved:
        return [resolved, *args]
    return None


def command_candidate(args):
    if not args:
        return None
    first = args[0]
    if os.path.isabs(first):
        if Path(first).is_file() and os.access(first, os.X_OK):
            return list(args)
        return None
    resolved = shutil.which(first)
    if not resolved:
        return None
    return [resolved, *args[1:]]


def run_quiet(cmd, timeout=1.5):
    try:
        result = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        if result.returncode == 0:
            return result.stdout.strip()
    except Exception:
        pass
    return ""


def format_gb(value):
    try:
        return f"{value / (1024 ** 3):.1f} GB"
    except Exception:
        return "0 GB"


class ToggleSwitch(QPushButton):
    def __init__(self, checked=False, on_change=None, parent=None):
        super().__init__(parent)
        self._callback = on_change
        self._updating = False
        self.setObjectName("toggleButton")
        self.setCheckable(True)
        self.setFixedSize(78, 32)
        self.setCursor(Qt.PointingHandCursor)
        self.setChecked(bool(checked))
        self._sync_text()
        self.toggled.connect(self._handle_toggled)

    def _sync_text(self):
        self.setText("Açık" if self.isChecked() else "Kapalı")

    def _handle_toggled(self, checked):
        self._sync_text()
        if self._updating:
            return
        if callable(self._callback):
            self._callback(checked)

    def set_checked_silent(self, checked):
        self._updating = True
        self.setChecked(bool(checked))
        self._sync_text()
        self._updating = False


class MelesAyarlarWindow(QMainWindow):
    def __init__(self, start_page=None, start_focus=None, start_search=None):
        super().__init__()
        apply_dark_palette()
        self.setWindowTitle(APP_TITLE)
        self.resize(1120, 760)
        self.setMinimumSize(860, 560)
        self._gsettings_cache = {}
        self._pages = {}
        self._card_widgets = {}
        self._current_page = "sistem"
        self._syncing_nav = False

        self._build_ui()
        self._apply_styles()

        if start_page:
            self.open_page(start_page, start_focus)
        elif start_search:
            self.search.setText(start_search)
        else:
            self.navigate("sistem")

    # ------------------------------------------------------------------
    # ARAYÜZ
    # ------------------------------------------------------------------
    def _build_ui(self):
        root = QWidget()
        root.setObjectName("root")
        self.setCentralWidget(root)
        outer = QHBoxLayout(root)
        outer.setContentsMargins(0, 0, 0, 0)
        outer.setSpacing(0)

        # Sol kenar çubuğu
        sidebar = QFrame()
        sidebar.setObjectName("sidebar")
        sidebar.setFixedWidth(292)
        sl = QVBoxLayout(sidebar)
        sl.setContentsMargins(18, 20, 16, 16)
        sl.setSpacing(12)

        logo_row = QHBoxLayout()
        logo_row.setSpacing(10)
        logo_badge = QLabel("M")
        logo_badge.setObjectName("logoBadge")
        logo_badge.setFixedSize(38, 38)
        logo_badge.setAlignment(Qt.AlignCenter)
        logo_row.addWidget(logo_badge)
        title_col = QVBoxLayout()
        title_col.setSpacing(1)
        app_title = QLabel("Meles Ayarlar")
        app_title.setObjectName("appTitle")
        app_sub = QLabel("Sistem ve güvenlik merkezi")
        app_sub.setObjectName("mutedSmall")
        title_col.addWidget(app_title)
        title_col.addWidget(app_sub)
        logo_row.addLayout(title_col, 1)
        sl.addLayout(logo_row)

        self.search = QLineEdit()
        self.search.setObjectName("searchBox")
        self.search.setPlaceholderText("Ayar ara (güvenlik duvarı, wi-fi, tema…)")
        self.search.setClearButtonEnabled(True)
        sl.addWidget(self.search)

        self.nav = QListWidget()
        self.nav.setObjectName("navList")
        self.nav.setIconSize(QSize(26, 26))
        self.nav.setSpacing(2)
        self.nav.setVerticalScrollMode(QListWidget.ScrollPerPixel)
        for page in PAGE_DEFS:
            item = QListWidgetItem(self._make_badge_icon(page["letter"], page["color"], 28), page["title"])
            item.setSizeHint(QSize(0, 44))
            item.setData(Qt.UserRole, page["id"])
            self.nav.addItem(item)
        sl.addWidget(self.nav, 1)

        footer_logo = QLabel("Meles OS 26S03")
        footer_logo.setObjectName("mutedSmall")
        footer_logo.setAlignment(Qt.AlignCenter)
        sl.addWidget(footer_logo)
        outer.addWidget(sidebar)

        # Sağ içerik alanı
        right = QFrame()
        right.setObjectName("rightArea")
        rl = QVBoxLayout(right)
        rl.setContentsMargins(0, 0, 0, 0)
        rl.setSpacing(0)

        self.stack = QStackedWidget()
        self.stack.setObjectName("contentStack")

        for page in PAGE_DEFS:
            scroll = QScrollArea()
            scroll.setWidgetResizable(True)
            scroll.setFrameShape(QFrame.NoFrame)
            scroll.setObjectName("pageScroll")
            scroll.setWidget(self._build_page(page))
            self._pages[page["id"]] = scroll
            self.stack.addWidget(scroll)

        self.search_page = self._build_search_page()
        self.stack.addWidget(self.search_page)
        rl.addWidget(self.stack, 1)

        self.status_label = QLabel("Hazır")
        self.status_label.setObjectName("statusBarLabel")
        self.status_label.setFixedHeight(30)
        self.status_label.setContentsMargins(24, 0, 24, 0)
        rl.addWidget(self.status_label)
        outer.addWidget(right, 1)

        # Sinyaller (tüm sayfalar hazır olduktan sonra)
        self.nav.currentRowChanged.connect(self._on_nav_changed)
        self.search.textChanged.connect(self._on_search_changed)

    def _build_page(self, page):
        container = QWidget()
        container.setObjectName("pageContent")
        layout = QVBoxLayout(container)
        layout.setContentsMargins(32, 28, 32, 28)
        layout.setSpacing(14)

        title = QLabel(page["title"])
        title.setObjectName("pageTitle")
        desc = QLabel(page["desc"])
        desc.setObjectName("pageDesc")
        desc.setWordWrap(True)
        layout.addWidget(title)
        layout.addWidget(desc)
        layout.addSpacing(4)

        for card in CARD_DEFS:
            if card["page"] != page["id"]:
                continue
            layout.addWidget(self._build_card(card))
        layout.addStretch(1)
        return container

    def _build_card(self, card):
        frame = QFrame()
        frame.setObjectName("settingsCard")
        frame.setProperty("settingId", card["id"])
        frame.setProperty("highlighted", False)
        self._card_widgets[card["id"]] = frame

        outer = QVBoxLayout(frame)
        outer.setContentsMargins(18, 14, 18, 14)
        outer.setSpacing(10)

        top = QHBoxLayout()
        top.setSpacing(16)
        text_col = QVBoxLayout()
        text_col.setSpacing(3)
        title = QLabel(card["title"])
        title.setObjectName("cardTitle")
        desc = QLabel(card["desc"])
        desc.setObjectName("cardDesc")
        desc.setWordWrap(True)
        text_col.addWidget(title)
        text_col.addWidget(desc)
        top.addLayout(text_col, 1)

        kind = card.get("kind", "actions")
        if kind == "toggle":
            initial = self._read_bool(card["schema"], card["key"], card.get("default", False))
            if card.get("invert"):
                initial = not initial
            switch = ToggleSwitch(
                checked=initial,
                on_change=lambda checked, c=card: self._on_toggle_changed(c, checked),
            )
            top.addWidget(switch, 0, Qt.AlignVCenter)
        elif kind == "choice":
            combo = QComboBox()
            combo.setObjectName("settingsCombo")
            combo.setMinimumWidth(190)
            current = self._read_gsetting(card["schema"], card["key"], card["options"][0][1])
            selected = 0
            for idx, (label, value) in enumerate(card["options"]):
                combo.addItem(label, value)
                if self._choice_matches(current, value):
                    selected = idx
            combo.blockSignals(True)
            combo.setCurrentIndex(selected)
            combo.blockSignals(False)
            combo.currentIndexChanged.connect(
                lambda idx, c=card, cb=combo: self._on_choice_changed(c, cb.itemData(idx))
            )
            top.addWidget(combo, 0, Qt.AlignVCenter)
        elif kind == "firewall":
            active, label = self._ufw_state()
            right_col = QVBoxLayout()
            right_col.setSpacing(4)
            status_lbl = QLabel(label)
            status_lbl.setObjectName("statusChip")
            status_lbl.setAlignment(Qt.AlignRight | Qt.AlignVCenter)
            switch = ToggleSwitch(
                checked=active,
                on_change=lambda checked, s=status_lbl: self._on_firewall_toggled(checked, s),
            )
            right_col.addWidget(status_lbl, 0, Qt.AlignRight)
            right_col.addWidget(switch, 0, Qt.AlignRight)
            top.addLayout(right_col)
        outer.addLayout(top)

        if kind in ("info", "info_actions"):
            info_lbl = QLabel(self._info_text(card.get("info_key", "")))
            info_lbl.setObjectName("infoValue")
            info_lbl.setWordWrap(True)
            info_lbl.setTextInteractionFlags(Qt.TextSelectableByMouse)
            outer.addWidget(info_lbl)

        if kind in ("actions", "info_actions") and card.get("actions"):
            outer.addLayout(self._build_action_grid(card["actions"]))
        return frame

    def _build_action_grid(self, actions):
        grid = QGridLayout()
        grid.setContentsMargins(0, 2, 0, 0)
        grid.setHorizontalSpacing(10)
        grid.setVerticalSpacing(8)
        for idx, action in enumerate(actions):
            btn = QPushButton(action["label"])
            btn.setObjectName("actionButton")
            btn.setCursor(Qt.PointingHandCursor)
            btn.setMinimumHeight(36)
            btn.setToolTip(action["label"])
            btn.clicked.connect(lambda _checked=False, a=action: self._launch_action(a))
            grid.addWidget(btn, idx // 2, idx % 2)
        grid.setColumnStretch(0, 1)
        grid.setColumnStretch(1, 1)
        return grid

    def _build_search_page(self):
        page = QWidget()
        page.setObjectName("pageContent")
        layout = QVBoxLayout(page)
        layout.setContentsMargins(32, 28, 32, 28)
        layout.setSpacing(12)

        title = QLabel("Arama Sonuçları")
        title.setObjectName("pageTitle")
        self.search_summary = QLabel("Aramak istediğiniz ayarı yazın.")
        self.search_summary.setObjectName("pageDesc")
        self.search_summary.setWordWrap(True)
        layout.addWidget(title)
        layout.addWidget(self.search_summary)
        layout.addSpacing(4)

        self.search_list = QListWidget()
        self.search_list.setObjectName("searchList")
        self.search_list.setSpacing(4)
        self.search_list.setVerticalScrollMode(QListWidget.ScrollPerPixel)
        self.search_list.itemClicked.connect(self._on_search_result_clicked)
        self.search_list.itemActivated.connect(self._on_search_result_clicked)
        layout.addWidget(self.search_list, 1)
        return page

    # ------------------------------------------------------------------
    # ARAMA VE GEZİNME
    # ------------------------------------------------------------------
    def _on_search_changed(self, text):
        query = normalize_search(text).strip()
        if not query:
            self.search_list.clear()
            self.stack.setCurrentWidget(self._pages[self._current_page])
            return
        tokens = query.split()
        matches = []
        for item in SETTING_CATALOG:
            haystack = normalize_search(" ".join((item["title"], item["desc"], item["keywords"], item["page_title"])))
            if all(token in haystack for token in tokens):
                matches.append(item)
        self.search_list.clear()
        for item in matches:
            widget_item = QListWidgetItem(
                f"{item['title']}\n{item['page_title']}  •  {item['desc']}"
            )
            widget_item.setData(Qt.UserRole, item["id"])
            widget_item.setSizeHint(QSize(0, 64))
            widget_item.setToolTip(item["desc"])
            self.search_list.addItem(widget_item)
        if matches:
            self.search_summary.setText(
                f"'{text.strip()}' için {len(matches)} ayar bulundu. Açmak için bir sonuca tıklayın."
            )
        else:
            self.search_summary.setText(
                f"'{text.strip()}' ile eşleşen ayar bulunamadı. Farklı bir anahtar kelime deneyin."
            )
        self.stack.setCurrentWidget(self.search_page)

    def _on_search_result_clicked(self, item):
        setting_id = item.data(Qt.UserRole)
        if setting_id:
            self.open_setting(setting_id)

    def _on_nav_changed(self, row):
        if self._syncing_nav or not (0 <= row < len(PAGE_DEFS)):
            return
        self.navigate(PAGE_DEFS[row]["id"])

    def _clear_search_silently(self):
        if self.search.text():
            self.search.blockSignals(True)
            self.search.clear()
            self.search.blockSignals(False)
            self.search_list.clear()

    def navigate(self, page_id, focus_id=None):
        if page_id not in PAGE_INDEX:
            return
        self._current_page = page_id
        self._clear_search_silently()
        row = PAGE_INDEX[page_id]
        self._syncing_nav = True
        self.nav.setCurrentRow(row)
        self._syncing_nav = False
        self.stack.setCurrentWidget(self._pages[page_id])
        if focus_id:
            QTimer.singleShot(0, lambda: self._focus_card(focus_id))

    def open_page(self, page_id, focus_id=None):
        if page_id in ("guvenlik", "gizlilik_guvenlik"):
            page_id = "gizlilik"
        if page_id in ("ayarlar", "genel"):
            page_id = "sistem"
        self.navigate(page_id, focus_id)

    def open_setting(self, setting_id):
        if setting_id not in CARD_BY_ID:
            return
        card = CARD_BY_ID[setting_id]
        self.navigate(card["page"], setting_id)

    def _focus_card(self, setting_id):
        card = self._card_widgets.get(setting_id)
        if card is None:
            return
        page_id = CARD_PAGE.get(setting_id)
        scroll = self._pages.get(page_id)
        if scroll is not None:
            scroll.ensureWidgetVisible(card, 40, 90)
        self._set_highlight(card, True)
        self._set_status(f"Seçili ayar: {CARD_BY_ID[setting_id]['title']}")
        QTimer.singleShot(2200, lambda: self._set_highlight(card, False))

    @staticmethod
    def _set_highlight(card, enabled):
        card.setProperty("highlighted", bool(enabled))
        style = card.style()
        if style is not None:
            style.unpolish(card)
            style.polish(card)
        card.update()

    def _set_status(self, message):
        if hasattr(self, "status_label"):
            self.status_label.setText(message)

    # ------------------------------------------------------------------
    # GSETTINGS
    # ------------------------------------------------------------------
    def _read_gsetting(self, schema, key, default=""):
        cache_key = (schema, key)
        if cache_key in self._gsettings_cache:
            value = self._gsettings_cache[cache_key]
            return value if value is not None else default
        if not shutil.which("gsettings"):
            self._gsettings_cache[cache_key] = None
            return default
        out = run_quiet(["gsettings", "get", schema, key], timeout=1.2)
        if not out:
            self._gsettings_cache[cache_key] = None
            return default
        out = re.sub(r"^uint32\s+", "", out).strip()
        out = out.strip("'\" ")
        self._gsettings_cache[cache_key] = out
        return out

    def _read_bool(self, schema, key, default=False):
        raw = self._read_gsetting(schema, key, "")
        if raw == "true":
            return True
        if raw == "false":
            return False
        return bool(default)

    def _write_gsetting(self, schema, key, value):
        if not shutil.which("gsettings"):
            self._set_status("gsettings bulunamadı; ayar kaydedilemedi.")
            return False
        try:
            result = subprocess.run(
                ["gsettings", "set", schema, key, str(value)],
                capture_output=True, text=True, timeout=3,
            )
        except Exception as exc:
            self._set_status(f"Ayar yazılamadı: {exc}")
            return False
        if result.returncode != 0:
            detail = (result.stderr or "").strip()
            self._set_status(f"Ayar yazılamadı: {detail or 'gsettings hatası'}")
            return False
        self._gsettings_cache[(schema, key)] = str(value)
        return True

    @staticmethod
    def _choice_matches(current, expected):
        if str(current) == str(expected):
            return True
        try:
            return abs(float(current) - float(expected)) < 1e-6
        except (TypeError, ValueError):
            return False

    def _on_toggle_changed(self, card, checked):
        value = (not checked) if card.get("invert") else checked
        ok = self._write_gsetting(card["schema"], card["key"], "true" if value else "false")
        if ok:
            self._set_status(f"{card['title']}: {'açık' if checked else 'kapalı'}")

    def _on_choice_changed(self, card, value):
        if value is None:
            return
        ok = self._write_gsetting(card["schema"], card["key"], value)
        if ok:
            self._set_status(f"{card['title']} güncellendi.")

    # ------------------------------------------------------------------
    # GÜVENLİK DUVARI
    # ------------------------------------------------------------------
    def _ufw_state(self):
        out = run_quiet(["ufw", "status"], timeout=1.5)
        if "Status: active" in out:
            return True, "Aktif"
        if "Status: inactive" in out:
            return False, "Kapalı"
        try:
            conf = Path("/etc/ufw/ufw.conf").read_text(encoding="utf-8", errors="ignore")
            m = re.search(r"^\s*ENABLED\s*=\s*(\w+)", conf, re.M)
            if m:
                active = m.group(1).lower() in ("yes", "true", "1")
                return active, "Aktif" if active else "Kapalı"
        except OSError:
            pass
        return False, "Durum okunamadı"

    def _on_firewall_toggled(self, checked, status_label):
        if checked:
            command = "ufw default deny incoming; ufw default allow outgoing; ufw --force enable"
        else:
            command = "ufw --force disable"
        rc, output, error = self._run_privileged(command, timeout=60)
        if rc != 0:
            detail = (error or output or "Yönetici yetkisi alınamadı veya işlem iptal edildi.").strip()
            QMessageBox.warning(self, "Güvenlik Duvarı", f"Güvenlik duvarı değiştirilemedi:\n{detail}")
            active, label = self._ufw_state()
            # Anahtarın durumunu gerçek duruma geri al.
            parent = status_label.parentWidget()
            if parent is not None:
                for switch in parent.findChildren(ToggleSwitch):
                    switch.set_checked_silent(active)
                    break
            status_label.setText(label)
            self._set_status("Güvenlik duvarı değiştirilmedi.")
            return
        new_active, label = self._ufw_state()
        if new_active != checked:
            new_active, label = checked, ("Aktif" if checked else "Kapalı")
        status_label.setText(label)
        self._set_status(f"Güvenlik duvarı {'etkinleştirildi' if checked else 'kapatıldı'}.")

    @staticmethod
    def _run_privileged(command, timeout=60):
        if os.geteuid() == 0:
            full = ["bash", "-c", command]
        elif shutil.which("pkexec"):
            full = ["pkexec", "bash", "-c", command]
        elif shutil.which("sudo"):
            full = ["sudo", "-n", "bash", "-c", command]
        else:
            return 1, "", "pkexec veya sudo bulunamadı."
        try:
            result = subprocess.run(full, capture_output=True, text=True, timeout=timeout)
            return result.returncode, result.stdout.strip(), result.stderr.strip()
        except Exception as exc:
            return 1, "", str(exc)

    # ------------------------------------------------------------------
    # BİLGİ SAĞLAYICILAR
    # ------------------------------------------------------------------
    def _info_text(self, key):
        try:
            return {
                "sysinfo": self._info_sysinfo,
                "hardware": self._info_hardware,
                "bluetooth_status": self._info_bluetooth,
                "network_status": self._info_network,
                "firewall_detail": self._info_firewall_detail,
                "account": self._info_account,
                "locale_info": self._info_locale,
                "battery": self._info_battery,
                "diskinfo": self._info_disk,
                "version": self._info_version,
            }.get(key, lambda: "Bilgi bulunamadı.")()
        except Exception as exc:
            return f"Bilgi alınamadı: {exc}"

    def _info_sysinfo(self):
        version = "26S03"
        try:
            version = Path("/etc/meles-version").read_text(encoding="utf-8").strip() or version
        except OSError:
            pass
        cpu = "Bilinmiyor"
        try:
            with open("/proc/cpuinfo", encoding="utf-8", errors="ignore") as handle:
                for line in handle:
                    if line.lower().startswith("model name"):
                        cpu = line.split(":", 1)[1].strip()
                        break
        except OSError:
            pass
        ram_gb = 0.0
        try:
            meminfo = Path("/proc/meminfo").read_text(encoding="utf-8", errors="ignore")
            m = re.search(r"MemTotal:\s+(\d+)", meminfo)
            if m:
                ram_gb = int(m.group(1)) / (1024 * 1024)
        except OSError:
            pass
        desktop = (
            os.environ.get("XDG_CURRENT_DESKTOP")
            or os.environ.get("DESKTOP_SESSION")
            or "Bilinmiyor"
        )
        lines = [
            f"Meles OS {version} (Debian tabanlı)",
            f"Çekirdek: {platform.release()}",
            f"Masaüstü: {desktop}",
            f"Bilgisayar Adı: {socket.gethostname()}",
            f"İşlemci: {cpu}",
            f"Bellek: {ram_gb:.1f} GB",
        ]
        try:
            usage = shutil.disk_usage("/")
            lines.append(f"Kök Disk: {format_gb(usage.used)} / {format_gb(usage.total)} kullanılıyor")
        except OSError:
            pass
        return "\n".join(lines)

    def _info_hardware(self):
        data = None
        for name in ("meles-donanim-denetimi.sh", "meles_donanim_denetimi.sh"):
            cmd = tool_command(name, "--json")
            if not cmd:
                continue
            out = run_quiet(cmd, timeout=2.5)
            if out:
                try:
                    data = json.loads(out.splitlines()[-1])
                    break
                except (ValueError, IndexError):
                    pass
        if not data:
            for path in (Path("/etc/meles-donanim-profili"), Path("/run/meles-donanim-profili")):
                try:
                    content = path.read_text(encoding="utf-8", errors="ignore")
                except OSError:
                    continue
                data = {}
                for line in content.splitlines():
                    if "=" in line:
                        k, v = line.split("=", 1)
                        data[k.strip().lower()] = v.strip()
                if data:
                    data = {
                        "profil_adi": data.get("profil_adi", data.get("profil", "Bilinmiyor")),
                        "ram_mb": data.get("ram_mb", "?"),
                        "cpu": data.get("cpu_cekirdek", data.get("cpu", "?")),
                        "disk_gb": data.get("disk_gb", "?"),
                        "onerilen_masaustu_adi": data.get("onerilen_masaustu_adi", data.get("onerilen_masaustu", "?")),
                        "dusuk_kaynak_modu": str(data.get("dusuk_kaynak_modu", "0")).lower() in ("1", "true", "evet"),
                        "gerekce": data.get("gerekce", ""),
                    }
                    break
        if not data:
            return "Donanım profili bilgisi alınamadı."
        low = data.get("dusuk_kaynak_modu", False)
        if isinstance(low, str):
            low = low.lower() in ("1", "true", "evet")
        return "\n".join(
            [
                f"Profil: {data.get('profil_adi', 'Bilinmiyor')}",
                f"RAM: {data.get('ram_mb', '?')} MB  •  İşlemci: {data.get('cpu', '?')} çekirdek  •  Disk: {data.get('disk_gb', '?')} GB",
                f"Önerilen Masaüstü: {data.get('onerilen_masaustu_adi', '?')}",
                f"Düşük Kaynak Modu: {'Evet' if low else 'Hayır'}",
                f"Gerekçe: {data.get('gerekce', '-')}",
            ]
        )

    def _info_bluetooth(self):
        service = run_quiet(["systemctl", "is-active", "bluetooth"], timeout=1.2) or "bilinmiyor"
        lines = [f"Bluetooth servisi: {service}"]
        out = run_quiet(["bluetoothctl", "show"], timeout=1.2)
        if out:
            for line in out.splitlines():
                low = line.strip().lower()
                if low.startswith("name:") or low.startswith("powered:") or low.startswith("discoverable:"):
                    lines.append(line.strip().capitalize() if line.strip().startswith("name:") else line.strip())
        if len(lines) == 1:
            lines.append("Aygıtları eşleştirmek için Cihaz Bağlantı Merkezi'ni açın.")
        return "\n".join(lines[:6])

    def _info_network(self):
        out = run_quiet(["nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device"], timeout=1.5)
        lines = []
        if out:
            for row in out.splitlines():
                parts = row.split(":")
                if len(parts) >= 4:
                    dev, typ, state, conn = parts[:4]
                    if state != "unmanaged":
                        lines.append(f"{dev} ({typ}): {conn or state} — {state}")
        if not lines:
            ip_out = run_quiet(["ip", "-brief", "address"], timeout=1.2)
            if ip_out:
                lines = ip_out.splitlines()[:6]
        if not lines:
            return "Etkin ağ bağlantısı bulunamadı veya ağ bilgisi okunamadı."
        return "\n".join(lines[:7])

    def _info_firewall_detail(self):
        out = run_quiet(["ufw", "status", "verbose"], timeout=1.5)
        if out:
            return "\n".join(out.splitlines()[:10])
        active, label = self._ufw_state()
        lines = [f"UFW durumu: {label}"]
        if label == "Durum okunamadı":
            lines.append("Ayrıntılı kurallar için yönetici yetkisi gerekir; Gufw veya Güvenlik Duvarı düğmesini kullanın.")
        else:
            lines.append("Ayrıntılı kuralları görüntülemek için Gufw'u açın veya yönetici yetkisiyle 'ufw status verbose' çalıştırın.")
        return "\n".join(lines)

    def _info_account(self):
        user = getpass.getuser()
        try:
            entry = pwd.getpwnam(user)
        except KeyError:
            return f"Kullanıcı: {user}"
        groups = run_quiet(["id", "-Gn", user], timeout=1.0) or "-"
        full_name = entry.pw_gecos.split(",")[0] or "-"
        return "\n".join(
            [
                f"Kullanıcı: {entry.pw_name}",
                f"Ad Soyad: {full_name}",
                f"Ev Dizini: {entry.pw_dir}",
                f"Kabuk: {entry.pw_shell}",
                f"Gruplar: {groups}",
            ]
        )

    def _info_locale(self):
        lang = os.environ.get("LANG") or os.environ.get("LC_ALL") or "C"
        timezone = ""
        try:
            timezone = Path("/etc/timezone").read_text(encoding="utf-8").strip()
        except OSError:
            pass
        if not timezone:
            timezone = run_quiet(["timedatectl", "show", "-p", "Timezone", "--value"], timeout=1.2)
        keymap = ""
        out = run_quiet(["localectl", "status"], timeout=1.2)
        m = re.search(r"X11 Layout:\s*(\S+)", out)
        if m:
            keymap = m.group(1)
        now = datetime.datetime.now().strftime("%d.%m.%Y %H:%M")
        return "\n".join(
            [
                f"Dil / Yerel Ayar: {lang}",
                f"Saat Dilimi: {timezone or 'Bilinmiyor'}",
                f"Klavye Düzeni: {keymap or 'Bilinmiyor'}",
                f"Geçerli Tarih ve Saat: {now}",
            ]
        )

    def _info_battery(self):
        supplies = sorted(Path("/sys/class/power_supply").glob("BAT*")) if Path("/sys/class/power_supply").is_dir() else []
        if not supplies:
            return "Bu cihazda pil algılanmadı (masaüstü bilgisayar veya sanal makine olabilir)."
        lines = []
        for bat in supplies[:3]:
            capacity = "-"
            status = "-"
            try:
                capacity = (bat / "capacity").read_text(encoding="utf-8").strip()
            except OSError:
                pass
            try:
                status = (bat / "status").read_text(encoding="utf-8").strip()
            except OSError:
                pass
            lines.append(f"{bat.name}: %{capacity} — {status}")
        return "\n".join(lines)

    def _info_disk(self):
        lines = []
        for label, path in (("Kök (/)", "/"), ("Ev Dizini", str(Path.home()))):
            try:
                usage = shutil.disk_usage(path)
                used_pct = (usage.used / usage.total * 100.0) if usage.total else 0.0
                lines.append(
                    f"{label}: {format_gb(usage.used)} kullanılıyor / {format_gb(usage.total)} toplam "
                    f"(%{used_pct:.0f}), boş: {format_gb(usage.free)}"
                )
            except OSError:
                lines.append(f"{label}: bilgi alınamadı")
        return "\n".join(lines)

    def _info_version(self):
        version = "26S03"
        try:
            version = Path("/etc/meles-version").read_text(encoding="utf-8").strip() or version
        except OSError:
            pass
        return (
            f"Kurulu Meles OS sürümü: {version}\n"
            "Meles Güncelleme Merkezi yalnızca Meles uygulamalarını günceller; "
            "çekirdek ve sistem bileşenleri için sistem paket güncellemelerini veya yeni kurulumu kullanın."
        )

    # ------------------------------------------------------------------
    # AKSİYONLAR
    # ------------------------------------------------------------------
    def _launch_action(self, action):
        for candidate in action.get("candidates", []):
            if "special" in candidate:
                if self._run_special(candidate["special"]):
                    return
                continue
            if "tool" in candidate:
                cmd = tool_command(candidate["tool"], *candidate.get("args", []))
                if cmd:
                    self._spawn(cmd, action["label"])
                    return
            elif "cmd" in candidate:
                cmd = command_candidate(candidate["cmd"])
                if cmd:
                    self._spawn(cmd, action["label"])
                    return
        QMessageBox.information(
            self,
            "Araç Bulunamadı",
            f"{action['label']} için gerekli uygulama veya araç bulunamadı.\n\n"
            "İlgili paketi Meles Paket Merkezi'nden kurabilir veya "
            "Meles Merkez üzerinden başka bir aracı açabilirsiniz.",
        )

    def _spawn(self, cmd, label=""):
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
            self._set_status(f"Açılıyor: {label or cmd[0]}")
            return True
        except OSError as exc:
            QMessageBox.warning(self, "Açılamadı", f"{label or cmd[0]} açılamadı:\n{exc}")
            return False

    def _run_special(self, special):
        if special == "open_autostart":
            folder = Path.home() / ".config" / "autostart"
            try:
                folder.mkdir(parents=True, exist_ok=True)
            except OSError:
                pass
            opener = shutil.which("xdg-open")
            if opener:
                self._spawn([opener, str(folder)], "Başlangıç klasörü")
                return True
            return False
        if special == "open_trash":
            opener = shutil.which("xdg-open")
            trash = Path.home() / ".local" / "share" / "Trash"
            if opener:
                target = "trash:///" if trash.exists() else str(Path.home())
                self._spawn([opener, target], "Çöp Kutusu")
                return True
            return False
        if special in ("power_saver", "power_balanced", "power_performance"):
            self._set_power_profile(special)
            return True
        return False

    def _set_power_profile(self, special):
        mapping = {
            "power_saver": ("power-saver", "powersave", "Güç Tasarrufu"),
            "power_balanced": ("balanced", "schedutil", "Dengeli"),
            "power_performance": ("performance", "performance", "Yüksek Performans"),
        }
        pp_value, governor, label = mapping[special]
        if shutil.which("powerprofilesctl"):
            result = subprocess.run(
                ["powerprofilesctl", "set", pp_value],
                capture_output=True, text=True, timeout=15,
            )
            if result.returncode == 0:
                self._set_status(f"Güç profili: {label}")
                return
        rc, _out, err = self._run_privileged(
            f"echo {governor} | tee /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor >/dev/null",
            timeout=15,
        )
        if rc == 0:
            self._set_status(f"Güç profili: {label}")
        else:
            self._set_status(f"Güç profili değiştirilemedi: {(err or 'yetki veya destek yok').strip()}")
            QMessageBox.information(
                self,
                "Güç Profili",
                f"Güç profili değiştirilemedi.\n\n{(err or 'Bu cihazda güç profili desteği bulunmayabilir.').strip()}",
            )

    # ------------------------------------------------------------------
    # İKON VE STİL
    # ------------------------------------------------------------------
    @staticmethod
    def _make_badge_icon(letter, color_hex, size=28):
        pixmap = QPixmap(size, size)
        pixmap.fill(Qt.transparent)
        painter = QPainter(pixmap)
        painter.setRenderHint(QPainter.Antialiasing, True)
        painter.setRenderHint(QPainter.TextAntialiasing, True)
        color = QColor(color_hex if QColor(color_hex).isValid() else "#38bdf8")
        rect = pixmap.rect().adjusted(1, 1, -1, -1)
        painter.setBrush(QBrush(color))
        painter.setPen(QPen(color.darker(135), 1.0))
        painter.drawRoundedRect(rect, size * 0.28, size * 0.28)
        font = QFont("Inter")
        font.setPixelSize(int(size * 0.52))
        font.setWeight(QFont.DemiBold)
        painter.setFont(font)
        painter.setPen(QColor("#ffffff"))
        painter.drawText(rect, Qt.AlignCenter, str(letter or "?"))
        painter.end()
        return QIcon(pixmap)

    def _apply_styles(self):
        self.setStyleSheet(
            """
            QWidget { background: #0b1017; color: #f3f6fa; font-family: 'Inter', 'DejaVu Sans', sans-serif; }
            QFrame#sidebar { background: #111822; border-right: 1px solid #1e2938; }
            QFrame#rightArea { background: #0b1017; }
            QStackedWidget#contentStack { background: #0b1017; }
            QLabel#logoBadge {
                background: #38bdf8; color: #07131d; border-radius: 11px;
                font-size: 20px; font-weight: 900;
            }
            QLabel#appTitle { font-size: 17px; font-weight: 800; color: #f8fafc; }
            QLabel#mutedSmall { color: #7f8fa6; font-size: 11px; }
            QLabel#pageTitle { font-size: 26px; font-weight: 800; color: #f8fafc; }
            QLabel#pageDesc { color: #9fb0c4; font-size: 13px; }
            QLabel#cardTitle { font-size: 14px; font-weight: 700; color: #f8fafc; }
            QLabel#cardDesc { font-size: 12px; color: #93a4b8; }
            QLabel#infoValue {
                color: #cbd5e1; font-size: 12px; background: #0f1620;
                border: 1px solid #1e2a38; border-radius: 8px; padding: 10px 12px;
            }
            QLabel#statusChip { color: #7dd3fc; font-size: 11px; font-weight: 700; }
            QLabel#statusBarLabel {
                color: #8fa3ba; font-size: 11px; background: #0d141d;
                border-top: 1px solid #1b2634; padding-top: 6px;
            }
            QLineEdit#searchBox {
                background: #0c131c; color: #f8fafc; border: 1px solid #283548;
                border-radius: 10px; padding: 10px 12px; font-size: 12px;
            }
            QLineEdit#searchBox:focus { border-color: #38bdf8; }
            QListWidget#navList {
                background: transparent; border: none; outline: none; color: #cbd5e1;
            }
            QListWidget#navList::item {
                color: #b8c6d8; border-radius: 9px; padding: 0 8px; margin: 0;
            }
            QListWidget#navList::item:hover { background: #192434; color: #ffffff; }
            QListWidget#navList::item:selected { background: #1f3348; color: #ffffff; }
            QScrollArea#pageScroll { background: #0b1017; border: none; }
            QScrollArea#pageScroll > QWidget > QWidget { background: #0b1017; }
            QWidget#pageContent { background: #0b1017; }
            QFrame#settingsCard {
                background: #121a24; border: 1px solid #1f2c3b; border-radius: 12px;
            }
            QFrame#settingsCard[highlighted="true"] {
                background: #162536; border: 1px solid #38bdf8;
            }
            QPushButton#actionButton {
                background: #182331; color: #e2e8f0; border: 1px solid #2c3d52;
                border-radius: 9px; padding: 8px 12px; font-size: 12px; font-weight: 600;
                text-align: left;
            }
            QPushButton#actionButton:hover { background: #213449; border-color: #38bdf8; color: #ffffff; }
            QPushButton#actionButton:pressed { background: #1b2b3c; }
            QPushButton#toggleButton {
                background: #1a2432; color: #94a3b8; border: 1px solid #334155;
                border-radius: 16px; padding: 5px 10px; font-size: 11px; font-weight: 700;
            }
            QPushButton#toggleButton:checked {
                background: #0ea5e9; color: #04131e; border-color: #38bdf8;
            }
            QComboBox#settingsCombo {
                background: #17212e; color: #f8fafc; border: 1px solid #33465c;
                border-radius: 9px; padding: 8px 12px; font-size: 12px;
            }
            QComboBox#settingsCombo:hover { border-color: #38bdf8; }
            QComboBox QAbstractItemView {
                background: #141d28; color: #f8fafc; border: 1px solid #33465c;
                selection-background-color: #1f6f99; selection-color: #ffffff;
            }
            QListWidget#searchList { background: transparent; border: none; outline: none; }
            QListWidget#searchList::item {
                background: #121a24; color: #e2e8f0; border: 1px solid #1f2c3b;
                border-radius: 10px; padding: 10px 14px; margin: 2px 0;
            }
            QListWidget#searchList::item:hover { background: #1a2838; border-color: #3b5b7a; }
            QListWidget#searchList::item:selected { background: #1f3348; border-color: #38bdf8; }
            QScrollBar:vertical { background: #0b1017; width: 10px; margin: 0; border: none; }
            QScrollBar::handle:vertical { background: #2c3a4c; border-radius: 5px; min-height: 30px; }
            QScrollBar::handle:vertical:hover { background: #43566f; }
            QScrollBar::add-line:vertical, QScrollBar::sub-line:vertical { height: 0; }
            QDialog, QMessageBox { background: #111822; color: #f3f6fa; }
            QMessageBox QLabel { color: #f3f6fa; }
            QToolTip { background: #0f1722; color: #f3f6fa; border: 1px solid #33465c; padding: 4px 6px; }
            """
        )


def parse_args(argv):
    parsed = {"page": None, "focus": None, "search": None}
    args = list(argv)
    index = 0
    while index < len(args):
        arg = args[index]
        if arg in ("--sayfa", "--page", "--kategori") and index + 1 < len(args):
            parsed["page"] = args[index + 1]
            index += 2
        elif arg in ("--vurgu", "--odak", "--focus") and index + 1 < len(args):
            parsed["focus"] = args[index + 1]
            index += 2
        elif arg in ("--arama", "--search") and index + 1 < len(args):
            parsed["search"] = args[index + 1]
            index += 2
        else:
            index += 1
    return parsed


def main():
    if "--katalog-json" in sys.argv[1:]:
        print(json.dumps(SETTING_CATALOG, ensure_ascii=False))
        return
    app = QApplication(sys.argv)
    apply_dark_palette(app)
    app.setApplicationName(APP_TITLE)
    args = parse_args(sys.argv[1:])
    window = MelesAyarlarWindow(
        start_page=args["page"],
        start_focus=args["focus"],
        start_search=args["search"],
    )
    window.show()
    sys.exit(app.exec_())


if __name__ == "__main__":
    main()
