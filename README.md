THIRD-PARTY COMPONENTS & LINUX KERNEL NOTICE:
While original scripts, configuration files, and custom tools developed by 
Melesuyesi are licensed under the MIT License above, any modified or 
included Linux kernel source code and third-party open-source components 
remain subject to their original licenses (such as GNU GPLv2).

---------------------------------------------------------------

ÜÇÜNCÜ TARAF BİLEŞENLER VE LINUX ÇEKİRDEĞİ BİLDİRİMİ:
Melesuyesi tarafından geliştirilen özgün betikler, yapılandırma dosyaları ve özel araçlar yukarıdaki MIT Lisansı kapsamında lisanslanmış olsa da, üzerinde değişiklik yapılmış veya dahil edilmiş Linux çekirdeği kaynak kodu ve üçüncü taraf açık kaynak bileşenler, kendi özgün lisanslarına (örneğin GNU GPLv2) tabi olmaya devam ederler.
<img width="1364" height="699" alt="Ekran görüntüsü_2026-12-14_18-40-32" src="https://github.com/user-attachments/assets/e2496565-d21b-4dde-b4a9-8c4425a243c2" />
<img width="1363" height="702" alt="Ekran görüntüsü_2026-12-14_18-40-55" src="https://github.com/user-attachments/assets/5fb2e849-bd63-4cd2-a00d-fa1346ede8d5" />
<img width="1366" height="700" alt="Ekran görüntüsü_2026-12-14_18-42-03" src="https://github.com/user-attachments/assets/ba02ca8d-1f1e-4662-886c-605aa1af3463" />
<img width="1365" height="690" alt="Ekran görüntüsü_2026-12-14_18-42-33" src="https://github.com/user-attachments/assets/9cb9fc69-7af9-42a9-9d61-19e8950588df" />
<img width="1366" height="701" alt="Ekran görüntüsü_2026-12-14_18-43-42" src="https://github.com/user-attachments/assets/09123447-ccec-44af-a252-32556d95e201" />
<img width="1366" height="698" alt="Ekran görüntüsü_2026-12-14_18-44-04" src="https://github.com/user-attachments/assets/38e17810-e450-4ab6-b23f-197bbad5821a" />
# Latest Updates

26S03:

> **Unified Single ISO & In-Installer Appearance Selection!** Separate desktop ISOs are gone—there is now a single unified ISO! The live session boots with **GNOME** as the default main appearance, and during installation (`Meles OS Kurulum` / `meles-kurulum`), you can choose your preferred desktop appearance directly from the wizard (**GNOME Titanium (Default)**, **XFCE Modern**, **KDE Plasma**, **Meles Aqua**, or **Flutbox Ultra Hafif**).

> **Flutbox Appearance Added!** A new ultra-lightweight **Fluxbox**-based session (`Flutbox Ultra Hafif`) designed for low-spec computers: LightDM, thin `tint2` bottom panel with centered icon taskbar and clock, `rofi` app launcher, `xterm`, `feh` wallpaper, and dark Meles Fluxbox styling.

> **Updated Appearances & `Meles Aqua`:** Existing desktop appearances (GNOME, XFCE, KDE Plasma) have been refreshed with centered icon taskbars and cleaner layouts, alongside the new **Meles Aqua** appearance (top Meles menu bar, centered translucent Plank dock, and left-side window buttons).

> **Recovery Menu (`meles-kurtarma.sh`):** Added/updated the 8-action recovery menu accessible from GRUB (`3 - Kurtarma menusune git` and post-install `Meles OS Kurtarma Menüsü`) and ISOLINUX (`label recovery`) for filesystem, GRUB, password, network, and package repairs.

> **Meles Kurulum Updated:** The unified PyQt5 + Bash installer (`meles_kurulum_ui.py`, `meles_kurulum_backend.sh`) has been updated with the new desktop/appearance selection step, improved disk/system profile handling, and smoother installation flow.

> **Bug Fixes:** Various system, installer, and desktop appearance bugs have been fixed.

# Coming Soon

> Bugs will be fixed.

# Son Güncellemeler

26S03:

> **Artık Ayrı Ayrı Görünüm ISO'ları Yok — Kurulumda Görünüm Seçme Var!** Her masaüstü için ayrı ISO indirme dönemi sona erdi; artık tek bir birleşik ISO sunuluyor. Canlı oturum ilk açılışta **ana görünüm olarak GNOME** ile gelir ve kurulum sırasında (`Meles OS Kurulum` / `meles-kurulum`) istediğiniz görünümü doğrudan sihirbazdan seçebilirsiniz (**GNOME Titanium (Varsayılan)**, **XFCE Modern**, **KDE Plasma**, **Meles Aqua** veya **Flutbox Ultra Hafif**).

> **Flutbox Görünümü Eklendi!** Düşük donanımlı bilgisayarlar için **Fluxbox** tabanlı ultra hafif **Flutbox** oturumu eklendi: LightDM, ortalanmış ikon görev çubuklu ve saatli ince `tint2` alt paneli, `rofi` uygulama başlatıcı, `xterm`, `feh` duvar kağıdı ve koyu Meles Fluxbox stiliyle minimum RAM ve CPU tüketimi sunar.

> **Görünümler Değişti & Yenilendi:** GNOME, XFCE ve KDE Plasma görünümleri (ortalanmış ikon görev çubukları ve modern düzenlerle) güncellendi; ayrıca üstte Meles menü çubuğu, altta Plank dock ve solda pencere düğmeleri sunan **Meles Aqua** görünümü eklendi.

> **Kurtarma Menüsü (`meles-kurtarma.sh`):** GRUB (`3 - Kurtarma menusune git` ve kurulum sonrası `Meles OS Kurtarma Menüsü`) ile ISOLINUX (`label recovery`) üzerinden erişilebilen 8 eylemli kurtarma menüsü eklendi/güncellendi.

> **Meles Kurulum Güncellendi:** Birleşik PyQt5 + Bash kurulum sihirbazı (`meles_kurulum_ui.py`, `meles_kurulum_backend.sh`) yeni masaüstü/görünüm seçme adımı, geliştirilmiş kurulum akışı ve profil desteğiyle güncellendi.

> **Hatalar Düzeltildi:** Sistem, kurulum sihirbazı ve masaüstü görünümlerindeki çeşitli hatalar giderildi.

# Yakında Gelicekler

> Hatalar düzeltilecek.

## System Requirements

### GNOME

#### Minimum
* **Processor:** 64-bit (x86_64) single-core processor
* **Memory:** 2 GB RAM
* **Storage:** 20 GB of free disk space
* **GPU & VRAM:** 16 MB or more of video memory, OpenGL 2.1 compatible graphics card
* **Display Resolution:** 720p (1280x720) or higher, 24-bit color depth
* **Boot:** UEFI or BIOS (Legacy); a signed bootloader may be required if Secure Boot is enabled

#### Recommended
* **Processor:** 64-bit (x86_64) dual-core or higher processor
* **Memory:** 4 GB or more RAM
* **Storage:** 50 GB or larger SSD
* **GPU & VRAM:** 128 MB or more of video memory, OpenGL 3.3+ or Vulkan compatible graphics card
* **Display Resolution:** 1080p (1920x1080) or higher, 24-bit color depth
* **Network:** Internet connection (for system updates, Flatpak repositories, and online features)

---

### KDE Plasma

#### Minimum
* **Processor:** 64-bit (x86_64) single-core processor
* **Memory:** 2 GB RAM
* **Storage:** 25 GB of free disk space
* **GPU & VRAM:** 16 MB or more of video memory, OpenGL 2.1 compatible graphics card
* **Display Resolution:** 720p (1280x720) or higher, 24-bit color depth
* **Boot:** UEFI or BIOS (Legacy); a signed bootloader may be required if Secure Boot is enabled

#### Recommended
* **Processor:** 64-bit (x86_64) dual-core or higher processor
* **Memory:** 4 GB or more RAM
* **Storage:** 50 GB or larger SSD
* **GPU & VRAM:** 128 MB or more of video memory, OpenGL 3.3+ or Vulkan compatible graphics card
* **Display Resolution:** 1080p (1920x1080) or higher, 24-bit color depth
* **Network:** Internet connection (for system updates, Flatpak repositories, and online features)

---

### Xfce

#### Minimum
* **Processor:** 64-bit (x86_64) single-core processor
* **Memory:** 2 GB RAM (runs even lighter than GNOME and KDE Plasma)
* **Storage:** 15 GB of free disk space
* **GPU & VRAM:** 16 MB or more of video memory, OpenGL 2.1 compatible graphics card
* **Display Resolution:** 720p (1280x720) or higher, 24-bit color depth
* **Boot:** UEFI or BIOS (Legacy); a signed bootloader may be required if Secure Boot is enabled

#### Recommended
* **Processor:** 64-bit (x86_64) dual-core or higher processor
* **Memory:** 4 GB or more RAM
* **Storage:** 32 GB or larger SSD
* **GPU & VRAM:** 64 MB or more of video memory, OpenGL 2.1+ compatible graphics card
* **Display Resolution:** 1080p (1920x1080) or higher, 24-bit color depth
* **Network:** Internet connection (for system updates, Flatpak repositories, and online features)

---

### Flutbox

#### Minimum
* **Processor:** 64-bit (x86_64) single-core processor
* **Memory:** 512 MB RAM (~400 MB typical RAM usage)
* **Storage:** At least 5 GB of free disk space
* **GPU & VRAM:** Basic X11-compatible graphics card (16 MB or more video memory)
* **Display Resolution:** 720p (1280x720) or higher, 24-bit color depth
* **Boot:** UEFI or BIOS (Legacy); a signed bootloader may be required if Secure Boot is enabled

#### Recommended
* **Processor:** 64-bit (x86_64) dual-core or higher processor
* **Memory:** 1 GB or more RAM
* **Storage:** 10 GB or larger SSD
* **GPU & VRAM:** 32 MB or more of video memory
* **Display Resolution:** 1080p (1920x1080) or higher, 24-bit color depth
* **Network:** Internet connection (for system updates, Flatpak repositories, and online features)

---
### Meles Aqua

#### Minimum
* **Processor:** 64-bit (x86_64) single-core processor
* **Memory:** 2 GB RAM
* **Storage:** 25 GB of free disk space
* **GPU & VRAM:** 16 MB or more of video memory, OpenGL 2.1 compatible graphics card
* **Display Resolution:** 720p (1280x720) or higher, 24-bit color depth
* **Boot:** UEFI or BIOS (Legacy); a signed bootloader may be required if Secure Boot is enabled

#### Recommended
* **Processor:** 64-bit (x86_64) dual-core or higher processor
* **Memory:** 4 GB or more RAM
* **Storage:** 50 GB or larger SSD
* **GPU & VRAM:** 128 MB or more of video memory, OpenGL 3.3+ or Vulkan compatible graphics card
* **Display Resolution:** 1080p (1920x1080) or higher, 24-bit color depth
* **Network:** Internet connection (for system updates, Flatpak repositories, and online features)
---

## Sistem Gereksinimleri

### GNOME

#### Minimum
* **İşlemci:** 64-bit (x86_64) tek çekirdek işlemci
* **Bellek:** 2 GB RAM
* **Depolama:** 20 GB boş disk alanı
* **GPU ve VRAM:** 16 MB veya daha fazla video belleği, OpenGL 2.1 destekli ekran kartı
* **Ekran Çözünürlüğü:** 720p (1280x720) veya daha yüksek, 24 bit renk derinliği
* **Önyükleme:** UEFI veya BIOS (Legacy); Secure Boot etkinleştirildiğinde imzalı önyükleyici gerekebilir

#### Önerilen
* **İşlemci:** 64-bit (x86_64) dört çekirdek veya daha yüksek işlemci
* **Bellek:** 4 GB veya daha fazla RAM
* **Depolama:** 50 GB veya daha büyük SSD
* **GPU ve VRAM:** 128 MB veya daha fazla video belleği, OpenGL 3.3+ veya Vulkan destekli ekran kartı
* **Ekran Çözünürlüğü:** 1080p (1920x1080) veya daha yüksek, 24 bit renk derinliği
* **Ağ:** İnternet bağlantısı (sistem güncellemeleri, Flatpak depoları ve çevrimiçi özellikler için)

---

### KDE Plasma

#### Minimum
* **İşlemci:** 64-bit (x86_64) tek çekirdek işlemci
* **Bellek:** 2 GB RAM
* **Depolama:** 25 GB boş disk alanı
* **GPU ve VRAM:** 16 MB veya daha fazla video belleği, OpenGL 2.1 destekli ekran kartı
* **Ekran Çözünürlüğü:** 720p (1280x720) veya daha yüksek, 24 bit renk derinliği
* **Önyükleme:** UEFI veya BIOS (Legacy); Secure Boot etkinleştirildiğinde imzalı önyükleyici gerekebilir

#### Önerilen
* **İşlemci:** 64-bit (x86_64) dört çekirdek veya daha yüksek işlemci
* **Bellek:** 4 GB veya daha fazla RAM
* **Depolama:** 50 GB veya daha büyük SSD
* **GPU ve VRAM:** 128 MB veya daha fazla video belleği, OpenGL 3.3+ veya Vulkan destekli ekran kartı
* **Ekran Çözünürlüğü:** 1080p (1920x1080) veya daha yüksek, 24 bit renk derinliği
* **Ağ:** İnternet bağlantısı (sistem güncellemeleri, Flatpak depoları ve çevrimiçi özellikler için)

---

### Xfce

#### Minimum
* **İşlemci:** 64-bit (x86_64) tek çekirdek işlemci
* **Bellek:** 2 GB RAM (GNOME ve KDE Plasma'ya göre daha düşük bellek tüketimi)
* **Depolama:** 15 GB boş disk alanı
* **GPU ve VRAM:** 16 MB veya daha fazla video belleği, OpenGL 2.1 destekli ekran kartı
* **Ekran Çözünürlüğü:** 720p (1280x720) veya daha yüksek, 24 bit renk derinliği
* **Önyükleme:** UEFI veya BIOS (Legacy); Secure Boot etkinleştirildiğinde imzalı önyükleyici gerekebilir

#### Önerilen
* **İşlemci:** 64-bit (x86_64) çift çekirdek veya daha yüksek işlemci
* **Bellek:** 4 GB veya daha fazla RAM
* **Depolama:** 32 GB veya daha büyük SSD
* **GPU ve VRAM:** 64 MB veya daha fazla video belleği, OpenGL 2.1+ destekli ekran kartı
* **Ekran Çözünürlüğü:** 1080p (1920x1080) veya daha yüksek, 24 bit renk derinliği
* **Ağ:** İnternet bağlantısı (sistem güncellemeleri, Flatpak depoları ve çevrimiçi özellikler için)

---

### Flutbox

#### Minimum
* **İşlemci:** 64-bit (x86_64) tek çekirdek işlemci
* **Bellek:** 512 MB RAM (yaklaşık 400 MB RAM kullanımı)
* **Depolama:** En az 5 GB boş disk alanı
* **GPU ve VRAM:** Temel X11 destekli ekran kartı (16 MB veya daha fazla video belleği)
* **Ekran Çözünürlüğü:** 720p (1280x720) veya daha yüksek, 24 bit renk derinliği
* **Önyükleme:** UEFI veya BIOS (Legacy); Secure Boot etkinleştirildiğinde imzalı önyükleyici gerekebilir

#### Önerilen
* **İşlemci:** 64-bit (x86_64) çift çekirdek veya daha yüksek işlemci
* **Bellek:** 1 GB veya daha fazla RAM
* **Depolama:** 10 GB veya daha büyük SSD
* **GPU ve VRAM:** 32 MB veya daha fazla video belleği
* **Ekran Çözünürlüğü:** 1080p (1920x1080) veya daha yüksek, 24 bit renk derinliği
* **Ağ:** İnternet bağlantısı (sistem güncellemeleri, Flatpak depoları ve çevrimiçi özellikler için)
---

### Meles Aqua

#### Minimum
* **İşlemci:** 64-bit (x86_64) tek çekirdek işlemci
* **Bellek:** 2 GB RAM
* **Depolama:** 25 GB boş disk alanı
* **GPU ve VRAM:** 16 MB veya daha fazla video belleği, OpenGL 2.1 destekli ekran kartı
* **Ekran Çözünürlüğü:** 720p (1280x720) veya daha yüksek, 24 bit renk derinliği
* **Önyükleme:** UEFI veya BIOS (Legacy); Secure Boot etkinleştirildiğinde imzalı önyükleyici gerekebilir

#### Önerilen
* **İşlemci:** 64-bit (x86_64) dört çekirdek veya daha yüksek işlemci
* **Bellek:** 4 GB veya daha fazla RAM
* **Depolama:** 50 GB veya daha büyük SSD
* **GPU ve VRAM:** 128 MB veya daha fazla video belleği, OpenGL 3.3+ veya Vulkan destekli ekran kartı
* **Ekran Çözünürlüğü:** 1080p (1920x1080) veya daha yüksek, 24 bit renk derinliği
* **Ağ:** İnternet bağlantısı (sistem güncellemeleri, Flatpak depoları ve çevrimiçi özellikler için)

---
### Görünümler Arasındaki Fark
* **GNOME:** Daha ağırdır ama modern bir yapı sunar (Dash-to-Panel, ArcMenu, Blur-my-Shell, GSConnect).
* **KDE Plasma:** Modern ve şıktır; ayrıca kaynak tüketimi GNOME'a göre biraz daha düşüktür (SDDM, MelesDark, KDE Connect, Plasma Discover).
* **Xfce:** Klasik, hızlı ve çok düşük kaynak tüketimine sahiptir (LightDM, Arc-Dark, Whisker Menu, Thunar, KDE Connect).
* **Meles Aqua:** KDE Plasma tabanlı; üstte Meles menü çubuğu, altta Plank dock ve solda pencere düğmeleriyle modern bir masaüstü düzeni sunar.
* **Flutbox:** En hafif seçenektir; Fluxbox pencere yöneticisi, ince `tint2` paneli, `rofi` başlatıcı ve `xterm` ile yaklaşık 400 MB RAM tüketir.

-----------------------------------------------------------------------------

# 🦊 Meles OS — Modern Debian-Based Live Operating System

> **Meles OS 26S03 Titanium** — A live ISO operating system project tailored for Türkiye, built on Debian Bookworm. It ships as a single unified ISO that boots into **GNOME** as the default main appearance and lets you choose between **GNOME**, **XFCE**, **KDE Plasma**, **Meles Aqua**, or **Flutbox** during installation—optimized to run smoothly even on machines with 2 GB of RAM.

Meles OS is not just another Debian spin; it is a full-featured operating system featuring a customizable desktop experience, its own unified PyQt5 installation wizard (`Meles OS Kurulum` / `meles-kurulum`) with boot kiosk & desktop modes, a "Fine-Tuning" ("İnce Ayar") customization center, a Driver Center, a System Repair tool, and a GRUB/ISOLINUX recovery environment.

---

## 🚀 Project Purpose

Meles OS is designed to provide the user with:

* **A fast and smooth live experience** — Runs reliably on computers with 2 GB of RAM using zram, earlyoom, zswap, and system service optimizations.
* **Single ISO with in-installer appearance selection** — No separate desktop ISOs; the live session starts with **GNOME** as the main appearance, and `Meles OS Kurulum` lets you install **GNOME Titanium**, **XFCE Modern**, **KDE Plasma**, **Meles Aqua**, or **Flutbox Ultra Hafif**.
* **Unified boot & desktop installer (`meles-kurulum`)** — PyQt5-based installation wizard supporting both direct X11 kiosk boot installation (`2 - Meles OS Kurulum`) and desktop execution (real disk install on Live ISO, safe simulation mode on installed systems).
* **Meles-branded visual identity** — Custom GRUB/Plymouth screens, M-logo themes, SDDM/LightDM/GDM3 dark themes, and a dark-mode-focused interface.
* **Comprehensive customization** — Manage the panel, theme, wallpaper, font, power profile, and more from one place with "Fine-Tuning" ("İnce Ayar", `meles_ince_ayar`).
* **Mobile integration** — Phone connectivity via **GSConnect** on GNOME and **KDE Connect** on KDE Plasma and XFCE.
* **Backup and recovery** — Timeshift and Déjà Dup integration; an 8-action recovery menu accessible via GRUB and ISOLINUX, plus GUI system repair (`meles-sistem-onarim.py`).

---

## 📦 Project Structure

```
meles_os_workspace/
├── baslat.sh                     # Main ISO build script (live-build, GNOME/KDE/XFCE selection)
├── meles_kurulum.sh              # Unified installer launcher & desktop shortcut setup
├── meles_kurulum_ui.py           # Unified PyQt5 installer UI (boot kiosk & desktop modes)
├── meles_kurulum_backend.sh      # Real disk installation engine (GPT, unsquashfs, GRUB, Plymouth)
├── 01_ayarlar_ve_paketler.sh     # live-build package lists (GNOME/KDE/XFCE) and boot parameters
├── 02_kancalar_ve_boot.sh        # Chroot hooks, display manager setup, kiosk mode, Plymouth, secrets
├── 03_meles_arayuz_ve_sistem.sh  # Desktop themes, GRUB theme, RAM optimization, XFCE wrappers, logo
├── 04_meles_uygulamalar_ve_ai.sh # App shortcuts, desktop icons, driver/repair/update tools
├── app.sh                        # Application and injector (part 1)
├── app_part2.sh                  # Windows Bridge (.exe/.msi), tray & quick access (part 2)
├── meles_merkez.py               # Meles Merkez (central PyQt5 application hub)
├── meles_surucu_merkezi.py       # Meles Driver Center (PyQt5 hardware/driver detector & installer)
├── meles-sistem-araci.sh         # Privileged backend for driver & memory management
├── meles-sistem-onarim.py        # Meles System Repair GUI (packages, boot/GRUB, hardware diagnostics)
├── meles-sistem-onarim.sh        # System repair shell backend
├── meles_glass_center.py         # Meles Control Center (glass-style hardware & resource manager)
├── gelismis_ayarlar.sh           # Advanced Settings / Control Center (bash)
├── meles_gorunum_insaa.sh        # Appearance & control center builder (bash/YAD)
├── meles_ayarlar_menu.py         # Advanced Settings modern PyQt5 menu
├── guncelleme_merkezi.sh         # Package Install & Update Center
├── meles-hizli-yukleyici.sh      # Meles Package Center (quick APT installer)
├── meles_first_run.py            # First-run / startup guide (Gaming, Office, Dev discovery)
├── meles-kurtarma.sh             # GRUB/ISOLINUX recovery menu (8 actions)
├── meles-bsod.sh                 # Emergency target boot failure diagnostic screen
├── meles-post-install.sh         # Post-install cleanup and automatic login configuration
├── Meles_Karsilama/
│   ├── meles_ince_ayar.sh        # Fine-Tuning bash engine (YAD-based)
│   ├── meles_ince_ayar_ui.py     # Fine-Tuning PyQt5 UI
│   ├── meles_karsilama.sh        # Welcome center
│   ├── meles_araclar.sh          # Meles tools
│   ├── meles_tur.sh              # Meles system tour launcher
│   └── meles_tur_ui.py           # Meles system tour PyQt5 UI
├── hurdaya çıkarıldı/            # Retired scripts (including legacy meleskurulum.sh)
├── meleslogo.png / meleslogo.svg # Meles brand logo (opaque, white-square issue fixed)
├── config/                       # live-build configuration (bootloader, includes.chroot, hooks)
└── README.md                     # This file
```

---

## 🎯 Key Features

### 1. Unified Installer (`Meles OS Kurulum` / `meles-kurulum`)

Meles OS replaces both the legacy Calamares script (`meleskurulum.sh`) and `melestestkurulum` with a single unified PyQt5 + Bash installer (`meles_kurulum_ui.py` + `meles_kurulum_backend.sh`):

| Feature | Boot Kiosk Mode (`--boot`) | Desktop Mode (`meles-kurulum`) |
| --- | --- | --- |
| Entry Point | Boot menu `2 - Meles OS Kurulum` (`meles_mode=install`) | Desktop icon `Meles OS Kurulum` or terminal `meles-kurulum` |
| Environment | Dedicated X11 kiosk session (`meles-kiosk.service` + `mutter`/`kwin_x11`/`xfwm4`) | Live desktop or installed desktop |
| Top Utility Bar | Online status, keyboard switcher (`tr`/`us`/`de`), resolution (`xrandr`), Wi-Fi, Drivers, GParted, Terminal, Switch to Desktop, Reboot, Shutdown, Clock | Standard desktop window |
| System Profiles | 5 card profiles: `Masaüstü`, `Oyun İstasyonu`, `Geliştirici`, `Sunucu`, `Minimal` | Same 5 profiles |
| Software Selection | Catalog-based checkboxes (APT & Flathub) | Same catalog |
| Fine-Tuning Integration | `dconf` transfer & launchable `Meles İnce Ayar` | Live preview + `dconf` transfer |
| Real Disk Installation | Yes (Live ISO SquashFS) | Yes (on Live ISO) |
| Simulation Mode | No | Yes (when run outside Live ISO) |

### 2. Desktop Environments & In-Installer Selection (`GNOME`, `XFCE`, `KDE Plasma`, `Meles Aqua`, `Flutbox`)

There are no longer separate ISOs per desktop environment. The unified ISO boots with **GNOME** as the default main appearance, and `Meles OS Kurulum` (`meles-kurulum`) lets you pick your desktop during installation:

* **GNOME (Titanium — Default)**: GDM3 (X11 forced), Dash-to-Panel centered icon taskbar, ArcMenu with Meles M-logo, Blur-my-Shell, Caffeine, AppIndicator, Adwaita-dark, GSConnect.
* **XFCE (Modern Meles)**: LightDM with dark `lightdm-gtk-greeter` theme, `Arc-Dark` + `Papirus-Dark`, centered icon-only panel, Whisker Menu with Meles logo, `xfce4-terminal`, `thunar`, `mousepad`, `ristretto`, `xfce4-notifyd`, KDE Connect.
* **KDE Plasma**: SDDM with custom `meles` theme, `MelesDark` color scheme, Papirus-Dark icons, compact centered icon taskbar (`icontasks`), Meles Kickoff start icon, KDE Connect, Plasma Discover.
* **Meles Aqua**: LightDM + KDE Plasma X11-based session featuring a top Meles menu bar, a centered translucent Plank dock, left-side window buttons, KWin blur/animations, and Papirus-Dark icons.
* **Flutbox (Ultra Lightweight)**: LightDM + Fluxbox X11 session for low-spec hardware, with an ultra-light `tint2` bottom panel, `rofi` app launcher, `xterm`, `feh` wallpaper, and dark Meles Fluxbox styling.

### 3. Meles Branding & Appearance

* **GRUB theme**: Black `#0a0a12` background, M logo, `#38bdf8` (Meles blue) accents, white/#e2e8f0 text, and automatic post-install `Meles OS Kurtarma Menüsü` entry.
* **Plymouth**: M logo on a black background with a circular loading animation.
* **Display Managers**: Customized dark login/greeter configs for GDM3, SDDM, and LightDM.
* **Logo**: `meleslogo.png` (1024×1024, opaque background) and `meleslogo.svg` backup.

### 4. Fine-Tuning Center (`meles_ince_ayar`)

Meles OS includes its own "Fine-Tuning" ("İnce Ayar") tool (`meles_ince_ayar_ui.py` / `meles_ince_ayar.sh`):

* **Panel & Clock**: Dash-to-Panel position, height, opacity, auto-hide, ArcMenu layout, clock format.
* **Theme & Wallpaper**: GTK, icon, and cursor themes; Titanium Dark, Obsidian, Midnight Blue, Nord Slate, Clean Light presets; wallpaper selection.
* **Compositor**: Animations, window tiling, window centering, button placement, focus mode.
* **Display**: Monitor output, resolution, brightness, HiDPI scaling, night light.
* **Desktop**: Home folder, trash, mounted drives, network shares, icon size, hidden files.
* **Fonts**: Interface, document, terminal, title fonts; antialiasing and hinting.
* **Input & Super Key**: Super key behavior (ArcMenu / GNOME Overview), mouse and touchpad settings.
* **Power & Performance**: Power profile, idle screen blanking, suspend, battery percentage, caffeine extension.
* **Miscellaneous**: Bluetooth, hostname, volume limit, event sounds, GNOME Extension Manager, system settings.

The interface runs in two modes: PyQt5 (default, stable) and YAD/GTK3 (fallback).

### 5. Driver Center, System Repair & Control Centers

* **Meles Sürücü Kurma Merkezi (`meles_surucu_merkezi.py`)**: Scans GPU (NVIDIA/AMD/Intel), Wi-Fi/LAN, audio, Bluetooth, and CPU microcode, displays active kernel drivers, and installs missing drivers in one click via `meles-sistem-araci.sh`.
* **Meles Sistem Onarımı (`meles-sistem-onarim.py`)**: GUI repair utility for fixing broken packages/dependencies, rebuilding `initramfs` and GRUB, and viewing hardware/driver diagnostics.
* **Meles Kontrol Merkezi (`meles_glass_center.py`)** & **Gelişmiş Ayarlar (`gelismis_ayarlar.sh` / `meles_ayarlar_menu.py`)**: Hardware/resource management, system reports, update management, and appearance controls.
* **Meles Paket Kurma ve Güncelleme Merkezi (`guncelleme_merkezi.sh`)** & **Meles Paket Merkezi (`meles-hizli-yukleyici.sh`)**: Application search, APT/Flatpak package management, and system updates.

### 6. Meles Merkez (Meles Hub)

An application suite (`meles_merkez.py`) from which you can launch all Meles applications and categorized apps from a single list. Supports search, category filtering (`Oyun`, `Ofis ve Öğrenci`, `Yazılım Geliştirme`, `Başlangıç ve Rehber`, `Sistem ve Güncellemeler`, `Meles Uygulamaları`), and quick launch of the First-Run Guide (`Meles_Ilk_Acilis`).

### 7. Phone Connection (GSConnect / KDE Connect)

* **GNOME**: Uses **GSConnect** (`gnome-shell-extension-gsconnect`).
* **KDE Plasma & XFCE**: Uses **KDE Connect** (`kdeconnect` / `kdeconnect-app`).
* Launched uniformly via `/usr/local/bin/meles-telefon` (`Meles_Telefon_Baglantisi.desktop`).

### 8. Backup (Timeshift + Déjà Dup)

Timeshift for system snapshots and Déjà Dup for personal file backups are integrated via `/usr/local/bin/meles-yedekleme` (`Meles_Yedekleme.desktop`).

### 9. Recovery Menu (`meles-kurtarma.sh`) & Boot Diagnostics (`meles-bsod.sh`)

An 8-action recovery menu accessible via GRUB (`3 - Kurtarma menusune git` and installed-system `Meles OS Kurtarma Menüsü`) and ISOLINUX (`label recovery`):

1. File system repair (fsck)
2. GRUB bootloader repair
3. Password reset
4. Reset network settings
5. Repair package database
6. Hardware info report
7. Drop to terminal
8. Reboot

Additionally, `meles-bsod.service` (`meles-bsod.sh`) attaches to `emergency.target` to present boot failure diagnostics if systemd enters emergency mode.

---

## 💾 2 GB RAM Optimization

Meles OS is carefully optimized for low-memory machines:

* **zram**: `PERCENT=10`, `ALGO=lz4`, `PRIORITY=100` (prevents aggressive swapping while keeping headroom).
* **earlyoom**: OOM protection with `-r 3600 -m 8 -s 5` thresholds.
* **zswap**: `zswap.enabled=1`, `zswap.compressor=lz4`, `zswap.max_pool_percent=20` (live boot parameter).
* **sysctl**: Memory pressure tuned with `vm.swappiness=180`, `vm.vfs_cache_pressure=50`, `vm.watermark_boost_factor=15000`, `vm.watermark_scale_factor=125`.
* **Service masking**: Heavy background services (`tracker-extract-3`, `tracker-miner-fs-3`, `tracker-writeback-3`, `evolution-source-registry`, `evolution-calendar-factory`, `gnome-software-service.desktop`) are disabled/masked.
* **Pure Terminal Mode (`Meles_Terminal_Modu.desktop`)**: Allows closing the graphical desktop (`masaustu-kapat`) to free RAM and returning with `masaustu-ac`.

---

## 🛠️ How to Build (Creating the ISO)

The project produces a Debian Bookworm-based live ISO using [live-build](https://wiki.debian.org/DebianLive/).

### Requirements

```bash
sudo apt install live-build debootstrap curl wget coreutils imagemagick unzip zip \
     fonts-dejavu-core syslinux-common squashfs-tools grub-pc-bin grub-efi-amd64-bin \
     syslinux isolinux xorriso plymouth plymouth-themes
```

### Build Steps

1. Prepare your working directory:

```bash
cd /home/yagiz/meles_os_workspace
```

2. Run the build script as root (select `gnome`, `kde`, or `xfce` when prompted, or pass `MELES_MASAUSTU=xfce sudo -E ./baslat.sh`):

```bash
sudo ./baslat.sh
```

3. When finished, the output ISO file is:

```bash
./meles-os-beta.iso
```

### Build Modules

`baslat.sh` runs the following steps in order:

| Module | Description |
| --- | --- |
| `01_ayarlar_ve_paketler.sh` | Package list (`gnome`/`kde`/`xfce`), Flathub hook, boot parameters, GRUB/ISOLINUX splash images |
| `02_kancalar_ve_boot.sh` | Chroot hooks, GDM3/SDDM/LightDM autologin, `meles-kiosk.service`, Plymouth theme, emergency BSOD, secret protocol |
| `03_meles_arayuz_ve_sistem.sh` | Desktop appearance (`gnome`/`kde`/`xfce`), GRUB theme, RAM optimization, XFCE wrappers, logo & wallpaper integration |
| `04_meles_uygulamalar_ve_ai.sh` | Unified `meles-kurulum`, driver/repair/update tools, desktop icons, sudoers, desktop trust autostart |
| `app.sh` & `app_part2.sh` | Application suite, Welcome center, Windows Bridge (`.exe`/`.msi`), sentinel & tray tools |

---

## 🖥️ Boot Menu & Installation Usage

### Boot Menu Entries (GRUB & ISOLINUX)

1. **`1 - Live Oturum`** — Standard live session (`meles_mode=live`, zswap enabled).
2. **`2 - Meles OS Kurulum`** — Direct X11 kiosk installer (`meles_mode=install`).
3. **`3 - Kurtarma menusune git`** — 8-action recovery menu (`meles_mode=recovery`).
4. **`4 - Guvenli mod (Live, nomodeset)`** — Failsafe live session with `nomodeset noapic noacpi` and Plymouth disabled.
5. **`5 - BIOS / UEFI ayarlarina don`** — Enters UEFI firmware setup (`fwsetup`) or reboots for BIOS access.

### Installing via Boot Menu or Live Desktop (`Meles OS Kurulum`)

1. Write the ISO to a USB drive (e.g., `dd` or Ventoy) and boot from it.
2. Either select **`2 - Meles OS Kurulum`** directly from the boot menu (launches the fullscreen X11 kiosk installer with top utility bar) **OR** boot **`1 - Live Oturum`** and double-click **Meles OS Kurulum** on the desktop (or run `meles-kurulum`).
3. Follow the 9-step PyQt5 wizard: Welcome → System Type → Disk Selection → User & Region → Software Selection → Customization (`Meles İnce Ayar`) → Summary → Install → Finish.
4. Real disk installation is enabled whenever a **Live ISO SquashFS** is detected; on an already installed desktop it runs in safe simulation/test mode.

---

## 🎨 Brand and Design Guide

### Color Palette

| Role | Color | Usage Area |
| --- | --- | --- |
| Background | `#0a0a0f` / `#0a0a12` | Window, sidebar, GRUB |
| Primary Accent | `#38bdf8` | Meles blue, buttons, progress bar |
| Text (Light) | `#e2e8f0` / `#f8fafc` | Headings, main text |
| Text (Dark / Sub) | `#94a3b8` / `#cbd5e1` | Secondary text, descriptions |
| Warning | `#fcd34d` | Warning boxes |
| Success | `#22c55e` | Confirmation, completed |

### Logo

* File: `meleslogo.png` (1024×1024, opaque background)
* SVG backup: `meleslogo.svg`
* Usage: GRUB, Plymouth, SDDM/LightDM, `Meles OS Kurulum` branding, desktop shortcut icons, ArcMenu / Kickoff / Whisker Menu button.

---

## 📱 Desktop and Menu Integration

Desktop shortcuts copied to `/etc/skel/{Desktop,Masaüstü}`:

* `Meles_Merkez.desktop` — Meles Merkez (application hub)
* `Meles_OS_Kurulum.desktop` — Unified Meles OS Installer (`meles-kurulum`, automatically removed after installation)
* `Meles_Yedekleme.desktop` — Timeshift / Déjà Dup backup
* `Meles_Telefon_Baglantisi.desktop` — GSConnect (GNOME) / KDE Connect (KDE & XFCE)
* `Kisisel_Klasor.desktop` — Home folder shortcut

Additional Meles applications under `/usr/share/applications`:

* `Meles_Surucu_Merkezi.desktop` — Meles Driver Center
* `Meles_Sistem_Onarim.desktop` — Meles System Repair
* `Meles_Kontrol_Merkezi.desktop` — Meles Control Center (glass UI)
* `Meles_Paket_Guncelleme.desktop` — Meles Package Install & Update Center
* `Meles_Paket_Yukleyici.desktop` — Meles Package Center
* `Meles_Ilk_Acilis.desktop` — Meles Startup Guide
* `Meles_Gelismis_Ayarlar.desktop` — Advanced Settings
* `Meles_Karsilama.desktop` — Welcome Center
* `Meles_Heroic.desktop` / `Meles_Uygulama_Magazasi.desktop` — Store & Heroic shortcuts
* `Meles_Tasking.desktop` / `Meles_Ekran_Alintisi.desktop` / `Meles_Terminal_Modu.desktop` — Desktop-aware task manager, screenshot, and terminal mode
* `Firefox.desktop` — Firefox ESR

---

## 🔧 Developer Notes

### `meles_kurulum_backend.sh` Flow

1. Locates the SquashFS image at `/run/live/medium/live/filesystem.squashfs` (with fallbacks under `/lib/live/mount/medium/live/` and `/run/live/rootfs/`).
2. Partitions the target disk as GPT (2 MiB `bios_grub` + 512 MiB FAT32 `ESP` + remaining EXT4 root).
3. Extracts the live system image to `/mnt/meles_target` with `unsquashfs`.
4. Configures `/etc/fstab`, hostname, timezone, keyboard layout, and user account, plus autologin for **GDM3**, **SDDM**, or **LightDM**.
5. Transfers `dconf` preferences (from Fine-Tuning) to `/etc/dconf/db/local.d/90-meles-installer-tweaks`.
6. Purges `live-boot` / `live-config` packages and installs profile + catalog packages (APT + Flathub) if online.
7. Performs GPU driver detection (NVIDIA/AMD/Intel) when requested.
8. Runs `meles-post-install.sh`, disables `meles-kiosk.service`, removes installer desktop shortcuts, seals Plymouth & `/etc/default/grub`, installs GRUB (UEFI and/or BIOS), and runs `update-initramfs` + `update-grub`.

### Fine-Tuning Backend Commands

`meles_ince_ayar.sh` supports the following command subsets:

```
--apply-panel
--apply-theme
--apply-compositor
--apply-display
--apply-desktop
--apply-fonts
--apply-input
--apply-power
--apply-misc
--apply-superkey (arcmenu | gnome)
--backup-panel / --reset-panel
--onizle-tema <tema_adi>
```

---

## 📄 License

This project is open source and based on Debian. Debian and derivative packages are subject to their respective licenses. Meles OS customizations, scripts, and themes belong to the project owner.

---

## 🤝 Contributing

1. Fork the repository.
2. Create a feature branch: `git checkout -b ozellik/yeni-ozellik`
3. Make your changes and check syntax with `bash -n` / `python3 -m py_compile`.
4. Submit a pull request.

---

## 📞 Contact

* **Project Owner**: Yagız
* **Repository**: [https://github.com/ODE-CEO/Meles-Os](https://github.com/ODE-CEO/Meles-Os)
* **Version**: Meles OS 26S03 Titanium (2026.12)

---

> ⚠️ **Warning**: `meles-kurulum` performs real disk partitioning and formatting when running on a Live ISO. Outside the Live ISO (on an installed system), it runs in safe simulation/test mode. Back up your data before use.

---

*Meles OS — Secure, Fast, and Modern Debian-Based Operating System.*

*All rights reserved. 🦊*

# 🦊 Meles OS — Debian Tabanlı Modern Canlı İşletim Sistemi

> **Meles OS 26S03 Titanium** — Debian Bookworm tabanlı, tek bir birleşik ISO olarak sunulan; ilk açılışta **ana görünüm olarak GNOME** ile başlayan ve kurulum sırasında **GNOME**, **XFCE**, **KDE Plasma**, **Meles Aqua** veya **Flutbox** görünümlerinden birinin seçilebildiği, 2 GB RAM'li makinelerde bile akıcı çalışacak şekilde optimize edilmiş, Türkiye'ye özel geliştirilmiş bir canlı (live) ISO işletim sistemi projesidir.

Meles OS, sadece bir Debian spinsi değil; özelleştirilebilir bir masaüstü deneyimi, hem boot menüsünden kiosk modda hem de masaüstünden çalışan birleşik PyQt5 kurulum sihirbazı (`Meles OS Kurulum` / `meles-kurulum`), "İnce Ayar" özelleştirme merkezi, Sürücü Kurma Merkezi, Sistem Onarımı aracı ve bir kurtarma ortamıyla birlikte gelen tam boyutlu bir işletim sistemidir.

---

## 🚀 Projenin Amacı

Meles OS, kullanıcıya şunları sunmak üzere tasarlanmıştır:

- **Hızlı ve akıcı bir canlı deneyim** — 2 GB RAM'li bilgisayarlarda zram, earlyoom, zswap ve sistem servis optimizasyonlarıyla sorunsuz çalışır.
- **Tek ISO, kurulumda görünüm seçme** — Artık ayrı ayrı görünüm ISO'ları yoktur; canlı oturum varsayılan **GNOME** görünümüyle açılır, kurulum sihirbazı (`meles-kurulum`) üzerinden **GNOME Titanium**, **XFCE Modern**, **KDE Plasma**, **Meles Aqua** veya **Flutbox Ultra Hafif** seçilebilir.
- **Birleşik boot ve masaüstü kurucusu (`meles-kurulum`)** — PyQt5 tabanlı kurulum sihirbazı hem boot menüsünden (`2 - Meles OS Kurulum` ile X11 kiosk modunda) hem de masaüstünden (Canlı ISO'da gerçek disk kurulumu, kurulu sistemde güvenli simülasyon modu) çalışır.
- **Meles markalı görsel kimlik** — Özel GRUB/Plymouth ekranları, M logolu temalar, GDM3/SDDM/LightDM koyu giriş ekranları ve dark-mode odaklı arayüz.
- **Kapsamlı özelleştirme** — "İnce Ayar" (`meles_ince_ayar`) ile panel, tema, duvar kağıdı, yazı tipi, güç profili ve daha fazlasını tek yerden yönetebilirsiniz.
- **Mobil entegrasyon** — GNOME'da **GSConnect**, KDE Plasma ve XFCE'de **KDE Connect** ile telefon bağlantısı.
- **Yedekleme ve kurtarma** — Timeshift ve Déjà Dup entegrasyonu; GRUB ve ISOLINUX üzerinden erişilebilir 8 eylemli kurtarma menüsü ve grafik arayüzlü **Meles Sistem Onarımı**.

---

## 📦 Proje Yapısı

```
meles_os_workspace/
├── baslat.sh                     # ISO derleme ana betiği (live-build, GNOME/KDE/XFCE seçimi)
├── meles_kurulum.sh              # Birleşik kurulum yükleyicisi ve masaüstü kısayolu
├── meles_kurulum_ui.py           # Birleşik PyQt5 kurulum arayüzü (boot kiosk & masaüstü)
├── meles_kurulum_backend.sh      # Gerçek disk kurulum motoru (GPT, unsquashfs, GRUB, Plymouth)
├── 01_ayarlar_ve_paketler.sh     # live-build paket listeleri (GNOME/KDE/XFCE) ve boot parametreleri
├── 02_kancalar_ve_boot.sh        # Chroot kancaları, GDM3/SDDM/LightDM, kiosk modu, Plymouth, gizli protokoller
├── 03_meles_arayuz_ve_sistem.sh  # Masaüstü temaları, GRUB teması, RAM optimizasyonu, XFCE sarmalayıcıları, logo
├── 04_meles_uygulamalar_ve_ai.sh # Uygulama kısayolları, masaüstü simgeleri, sürücü/onarım/güncelleme araçları
├── app.sh                        # Uygulama ve enjektör (kısım 1)
├── app_part2.sh                  # Windows Köprüsü (.exe/.msi), tepsi ve hızlı erişim (kısım 2)
├── meles_merkez.py               # Meles Merkez (PyQt5 uygulama kümesi)
├── meles_surucu_merkezi.py       # Meles Sürücü Kurma Merkezi (PyQt5 donanım/sürücü tarayıcı & kurucu)
├── meles-sistem-araci.sh         # Sürücü ve bellek yönetimi için yetkili arka uç betiği
├── meles-sistem-onarim.py        # Meles Sistem Onarımı GUI (paket, önyükleme/GRUB, donanım tanılaması)
├── meles-sistem-onarim.sh        # Sistem onarımı kabuk arka ucu
├── meles_glass_center.py         # Meles Kontrol Merkezi (cam görünümlü donanım ve kaynak yönetimi)
├── gelismis_ayarlar.sh           # Gelişmiş Ayarlar / Kontrol Merkezi (bash)
├── meles_gorunum_insaa.sh        # Görünüm ve kontrol merkezi aracı (bash/YAD)
├── meles_ayarlar_menu.py         # Gelişmiş Ayarlar modern PyQt5 menüsü
├── guncelleme_merkezi.sh         # Meles Paket Kurma ve Güncelleme Merkezi
├── meles-hizli-yukleyici.sh      # Meles Paket Merkezi (hızlı APT kurucu)
├── meles_first_run.py            # Meles Başlangıç Yardımcısı (oyun, ofis, kodlama keşfi)
├── meles-kurtarma.sh             # GRUB/ISOLINUX kurtarma menüsü (8 eylem)
├── meles-bsod.sh                 # Acil durum (emergency.target) boot tanılama ekranı
├── meles-post-install.sh         # Kurulum sonrası temizleme ve otomatik giriş yapılandırması
├── Meles_Karsilama/
│   ├── meles_ince_ayar.sh        # İnce Ayar bash motoru (YAD tabanlı)
│   ├── meles_ince_ayar_ui.py     # İnce Ayar PyQt5 arayüzü
│   ├── meles_karsilama.sh        # Karşılama merkezi
│   ├── meles_araclar.sh          # Meles araçları
│   ├── meles_tur.sh              # Meles sistem turu başlatıcısı
│   └── meles_tur_ui.py           # Meles sistem turu PyQt5 arayüzü
├── hurdaya çıkarıldı/            # Eski/kaldırılan betikler (eski meleskurulum.sh dahil)
├── meleslogo.png / meleslogo.svg # Meles marka logosu (opaque, beyaz kare sorunu giderildi)
├── config/                       # live-build yapılandırması (bootloader, includes.chroot, hooks)
└── README.md                     # Bu dosya
```

---

## 🎯 Temel Özellikler

### 1. Birleşik Kurulum Sistemi (`Meles OS Kurulum` / `meles-kurulum`)

Meles OS, önceki `meleskurulum.sh` (Calamares) ve `melestestkurulum` akışlarını kaldırarak tek bir birleşik PyQt5 + Bash kurulum sihirbazı (`meles_kurulum_ui.py` + `meles_kurulum_backend.sh`) sunar:

| Özellik | Boot Kiosk Modu (`--boot`) | Masaüstü Modu (`meles-kurulum`) |
|---------|---------------------------|--------------------------------|
| Başlatma Noktası | Boot menüsü `2 - Meles OS Kurulum` (`meles_mode=install`) | Masaüstü `Meles OS Kurulum` simgesi veya terminalden `meles-kurulum` |
| Çalışma Ortamı | Özel X11 kiosk oturumu (`meles-kiosk.service` + `mutter`/`kwin_x11`/`xfwm4`) | Canlı ISO masaüstü veya kurulu masaüstü |
| Üst Araç Çubuğu | Çevrimiçi durumu, klavye (`tr`/`us`/`de`), çözünürlük (`xrandr`), Wi-Fi, Sürücüler, GParted, Terminal, Masaüstüne Geç, Yeniden Başlat, Kapat, Saat | Standart masaüstü penceresi |
| Sistem Türü | 5 kart profili: `Masaüstü`, `Oyun İstasyonu`, `Geliştirici`, `Sunucu`, `Minimal` | Aynı 5 profil |
| Yazılım Seçimi | Katalog tabanlı checkbox seçimi (APT ve Flathub) | Aynı katalog |
| İnce Ayar Entegrasyonu | `dconf` aktarımı ve sihirbaz içinden `Meles İnce Ayar` açılışı | Canlı uygulama + `dconf` aktarımı |
| Gerçek Disk Kurumu | Evet (Canlı ISO SquashFS) | Evet (Canlı ISO’da) |
| Simülasyon Modu | Hayır | Evet (Canlı ISO dışı masaüstü test modu) |

### 2. Masaüstü Görünümleri ve Kurulumda Seçim (`GNOME`, `XFCE`, `KDE Plasma`, `Meles Aqua`, `Flutbox`)

Artık her masaüstü için ayrı ISO yoktur; tek birleşik ISO canlı oturumda ilk olarak **GNOME** ana görünümüyle açılır, `Meles OS Kurulum` (`meles-kurulum`) sihirbazında ise şu 5 görünümden biri seçilebilir:

- **GNOME (Titanium — Varsayılan)**: GDM3 (X11 zorunlu), ortalanmış Dash-to-Panel ikon çubuğu, M logolu ArcMenu, Blur-my-Shell, Caffeine, AppIndicator, Adwaita-dark, GSConnect.
- **XFCE (Modern Meles)**: Koyu `lightdm-gtk-greeter` temalı LightDM, `Arc-Dark` + `Papirus-Dark`, ortalanmış ikon görev çubuğu, M logolu Whisker Menu, `xfce4-terminal`, `thunar`, `mousepad`, `ristretto`, `xfce4-notifyd`, KDE Connect.
- **KDE Plasma**: Özel `meles` SDDM teması, `MelesDark` renk şeması, Papirus-Dark simgeler, kompakt ortalanmış ikon görev çubuğu (`icontasks`), Meles logolu Kickoff başlatıcı, KDE Connect, Plasma Discover.
- **Meles Aqua**: LightDM + KDE Plasma X11 tabanlı oturum; üstte Meles menü çubuğu, altta yarı saydam Plank dock, solda pencere düğmeleri, KWin blur/animasyonları ve Papirus-Dark simgeler.
- **Flutbox (Ultra Hafif)**: Düşük donanımlı bilgisayarlar için LightDM + Fluxbox X11 oturumu; ince `tint2` alt paneli, `rofi` uygulama başlatıcı, `xterm`, `feh` duvar kağıdı ve koyu Meles Fluxbox stiliyle çok düşük RAM/CPU kullanımı.

### 3. Meles Branding & Görünüm

- **GRUB teması**: Siyah `#0a0a12` arka plan, M logosu, `#38bdf8` (Meles mavisi) vurgular, beyaz/#e2e8f0 yazılar ve kurulum sonrası otomatik `Meles OS Kurtarma Menüsü` girdisi.
- **Plymouth**: Siyah arka plana M logosu ve dairesel yükleme animasyonu.
- **Giriş Yöneticileri**: GDM3, SDDM ve LightDM için Meles markalı koyu yapılandırmalar.
- **Logo**: `meleslogo.png` (1024×1024, opak arkaplan) ve `meleslogo.svg` yedeği.

### 4. İnce Ayar Merkezi (`meles_ince_ayar`)

Diğer dağıtımların sınırlı ayar kutularına alternatif olarak, Meles OS kendi "İnce Ayar" aracına sahiptir:

- **Panel & Saat**: Dash-to-Panel konumu, yüksekliği, opaklığı, otomatik gizleme, ArcMenu düzeni, saat biçimi.
- **Tema & Duvar Kağıdı**: GTK, simge ve imleç temaları; Titanium Dark, Obsidian, Midnight Blue, Nord Slate, Clean Light presetleri; duvar kağıdı seçimi.
- **Kompozitör**: Animasyonlar, kenara yaslama, pencere ortalama, düğme konumu, odak modu.
- **Görüntü**: Ekran çıkışı, çözünürlük, parlaklık, HiDPI ölçekleme, gece ışığı.
- **Masaüstü**: Ev klasörü, çöp kutusu, bağlı diskler, ağ paylaşımları, simge boyutu, gizli dosyalar.
- **Yazı Tipleri**: Arayüz, belge, terminal, başlık yazı tipleri; antialiasing ve hinting.
- **Giriş & Süper Tuş**: Süper tuş davranışı (ArcMenu / GNOME Genel Bakış), fare ve touchpad ayarları.
- **Güç & Performans**: Güç profili, boşta ekran karartma, askıya alma, pil yüzdesi, caffeine uzantısı.
- **Çeşitli**: Bluetooth, hostname, ses sınırı, olay sesleri, GNOME uzantı yöneticisi, sistem ayarları.

Arayüz iki modda çalışır: PyQt5 (varsayılan, kararlı) ve YAD/GTK3 (yedek).

### 5. Sürücü Merkezi, Sistem Onarımı & Kontrol Merkezleri

- **Meles Sürücü Kurma Merkezi (`meles_surucu_merkezi.py`)**: GPU (NVIDIA/AMD/Intel), Wi-Fi/LAN, ses, Bluetooth ve CPU mikro kodunu tarar; aktif çekirdek sürücülerini gösterir ve `meles-sistem-araci.sh` ile tek tıkla kurar.
- **Meles Sistem Onarımı (`meles-sistem-onarim.py`)**: Bekleyen paket/bağımlılık hatalarını giderir, `initramfs` ve GRUB'u yeniler, donanım/sürücü tanılaması sunar.
- **Meles Kontrol Merkezi (`meles_glass_center.py`)** ve **Gelişmiş Ayarlar (`gelismis_ayarlar.sh` / `meles_ayarlar_menu.py`)**: Cam görünümlü donanım/kaynak yönetimi, sistem raporu ve görünüm ayarları.
- **Meles Paket Kurma ve Güncelleme Merkezi (`guncelleme_merkezi.sh`)** ve **Meles Paket Merkezi (`meles-hizli-yukleyici.sh`)**: Uygulama arama, APT/Flatpak yönetimi ve sistem güncellemesi.

### 6. Meles Merkez

Tüm Meles uygulamalarını ve kategorize edilmiş yazılımları tek bir listeden açabileceğiniz PyQt5 uygulama kümesi (`meles_merkez.py`). Arama, kategori filtresi (`Oyun`, `Ofis ve Öğrenci`, `Yazılım Geliştirme`, `Başlangıç ve Rehber`, `Sistem ve Güncellemeler`, `Meles Uygulamaları`) ve Başlangıç Yardımcısı kısayolunu destekler.

### 7. Telefon Bağlantısı (GSConnect / KDE Connect)

- **GNOME**: **GSConnect** (`gnome-shell-extension-gsconnect`) kullanır.
- **KDE Plasma ve XFCE**: **KDE Connect** (`kdeconnect` / `kdeconnect-app`) kullanır.
- Tüm masaüstlerinde `/usr/local/bin/meles-telefon` (`Meles_Telefon_Baglantisi.desktop`) üzerinden açılır.

### 8. Yedekleme (Timeshift + Déjà Dup)

Sistem anlık görüntüleri için Timeshift, kişisel dosya yedeklemesi için Déjà Dup `/usr/local/bin/meles-yedekleme` (`Meles_Yedekleme.desktop`) üzerinden entegre edilmiştir.

### 9. Kurtarma Menüsü (`meles-kurtarma.sh`) & Boot Tanılama (`meles-bsod.sh`)

GRUB (`3 - Kurtarma menusune git` ve kurulu sistemdeki `Meles OS Kurtarma Menüsü`) ile ISOLINUX (`label recovery`) üzerinden erişilebilir 8 eylemli kurtarma menüsü:

1. Dosya sistemi onarımı (fsck)
2. GRUB önyükleyici onarımı
3. Şifre sıfırlama
4. Ağ ayarlarını sıfırlama
5. Paket veritabanını onarım
6. Donanım bilgisi raporu
7. Terminal’e geç
8. Yeniden başlat

Ek olarak `meles-bsod.service` (`meles-bsod.sh`), systemd `emergency.target` moduna düştüğünde açılış hatası tanılama ekranı gösterir.

---

## 💾 2 GB RAM Optimizasyonu

Meles OS, düşük bellekli makinelerde özellikle dikkatle optimize edilmiştir:

- **zram**: `PERCENT=10`, `ALGO=lz4`, `PRIORITY=100` (agresif takas engellenirken güvenli alan korunur).
- **earlyoom**: `-r 3600 -m 8 -s 5` sınırlarıyla OOM koruması.
- **zswap**: `zswap.enabled=1`, `zswap.compressor=lz4`, `zswap.max_pool_percent=20` (canlı önyükleme parametresi).
- **sysctl**: `vm.swappiness=180`, `vm.vfs_cache_pressure=50`, `vm.watermark_boost_factor=15000`, `vm.watermark_scale_factor=125` ayarlarıyla bellek baskısı azaltıldı.
- **Servis maskeleme**: `tracker-extract-3`, `tracker-miner-fs-3`, `tracker-writeback-3`, `evolution-source-registry`, `evolution-calendar-factory` ve `gnome-software-service.desktop` gibi ağır arkaplan servisleri devre dışı bırakıldı.
- **Saf Terminal Modu (`Meles_Terminal_Modu.desktop`)**: RAM boşaltmak için `masaustu-kapat` ile grafik arayüzü kapatıp `masaustu-ac` ile geri dönebilirsiniz.

---

## 🛠️ Nasıl Derlenir (ISO Oluşturma)

Proje, [live-build](https://wiki.debian.org/DebianLive/) kullanılarak Debian Bookworm tabanlı bir canlı ISO üretir.

### Gereksinimler

```bash
sudo apt install live-build debootstrap curl wget coreutils imagemagick unzip zip \
     fonts-dejavu-core syslinux-common squashfs-tools grub-pc-bin grub-efi-amd64-bin \
     syslinux isolinux xorriso plymouth plymouth-themes
```

### Derleme Adımları

1. Çalışma dizininize geçin:

```bash
cd /home/yagiz/meles_os_workspace
```

2. Derleme betiğini root olarak çalıştırın (istendiğinde `gnome`, `kde` veya `xfce` seçin, ya da `MELES_MASAUSTU=xfce sudo -E ./baslat.sh` ile doğrudan belirtin):

```bash
sudo ./baslat.sh
```

3. İşlem bittiğinde çıktı ISO dosyası:

```bash
./meles-os-beta.iso
```

### Derleme Modülleri

`baslat.sh` sırasıyla şu adımları çalıştırır:

| Modül | Açıklama |
|-------|----------|
| `01_ayarlar_ve_paketler.sh` | Masaüstüne göre (`gnome`/`kde`/`xfce`) paket listesi, Flathub kancası, boot parametreleri, GRUB/ISOLINUX splash görselleri |
| `02_kancalar_ve_boot.sh` | Chroot kancaları, GDM3/SDDM/LightDM otomatik giriş, `meles-kiosk.service`, Plymouth teması, BSOD, gizli protokoller |
| `03_meles_arayuz_ve_sistem.sh` | Masaüstü görünümü (`gnome`/`kde`/`xfce`), GRUB teması, RAM optimizasyonu, XFCE uyumluluk sarmalayıcıları, logo ve duvar kağıtları |
| `04_meles_uygulamalar_ve_ai.sh` | Birleşik `meles-kurulum`, sürücü/onarım/güncelleme araçları, masaüstü simgeleri, sudoers ve masaüstü güven kancası |
| `app.sh` & `app_part2.sh` | Uygulama kümesi, Karşılama merkezi, Windows Köprüsü (`.exe`/`.msi`), sistem bekçisi ve tepsi araçları |

---

## 🖥️ Boot Menüsü ve Kurulum Kullanımı

### Boot Menüsü Seçenekleri (GRUB ve ISOLINUX)

1. **`1 - Live Oturum`** — Standart canlı oturum (`meles_mode=live`, zswap etkin).
2. **`2 - Meles OS Kurulum`** — Doğrudan X11 kiosk kurulum arayüzü (`meles_mode=install`).
3. **`3 - Kurtarma menusune git`** — 8 eylemli kurtarma menüsü (`meles_mode=recovery`).
4. **`4 - Guvenli mod (Live, nomodeset)`** — `nomodeset noapic noacpi` ile Plymouth kapalı güvenli canlı oturum.
5. **`5 - BIOS / UEFI ayarlarina don`** — UEFI firmware ayarlarına (`fwsetup`) geçer veya BIOS için yeniden başlatır.

### Boot Menüsünden veya Masaüstünden Kurulum (`Meles OS Kurulum`)

1. ISO’yu USB belleğe yazdırın (ör. `dd` veya Ventoy) ve bilgisayarı USB’den önyükleyin.
2. Boot menüsünden doğrudan **`2 - Meles OS Kurulum`** seçeneğini seçin (üst araç çubuklu tam ekran X11 kiosk kurulumu açılır) **VEYA** **`1 - Live Oturum`** açıp masaüstündeki **Meles OS Kurulum** simgesine çift tıklayın (ya da terminalden `meles-kurulum` çalıştırın).
3. 9 adımlı PyQt5 sihirbazını izleyin: Hoş Geldiniz → Sistem Türü → Disk Seçimi → Kullanıcı & Bölge → Yazılım Seçimi → Özelleştirme (`Meles İnce Ayar`) → Kurulum Özeti → Kurulum → Tamamlandı.
4. Gerçek disk kurumu yalnızca **Canlı ISO SquashFS** algılandığında etkinleşir; kurulu sistem üzerinde masaüstü test/simülasyon modunda çalışır.

---

## 🎨 Marka ve Tasarım Rehberi

### Renk Paleti

| Rol | Renk | Kullanım Alanı |
|-----|------|----------------|
| Arka Plan | `#0a0a0f` / `#0a0a12` | Pencere, sidebar, GRUB |
| Ana Vurgu | `#38bdf8` | Meles mavisi, butonlar, progres bar |
| Metin (Açık) | `#e2e8f0` / `#f8fafc` | Başlıklar, ana yazılar |
| Metin (Koyu / Alt) | `#94a3b8` / `#cbd5e1` | İkincil yazılar, açıklamalar |
| Uyarı | `#fcd34d` | Uyarı kutuları |
| Başarılı | `#22c55e` | Onay, tamamlandı |

### Logo

- Dosya: `meleslogo.png` (1024×1024, opak arkaplan)
- SVG yedeği: `meleslogo.svg`
- Kullanım: GRUB, Plymouth, SDDM/LightDM, `Meles OS Kurulum` branding, masaüstü kısayolu ikonları, ArcMenu / Kickoff / Whisker Menu düğmesi.

---

## 📱 Masaüstü ve Menü Entegrasyonu

Masaüstüne (`/etc/skel/{Desktop,Masaüstü}`) eklenen kısayollar:

- `Meles_Merkez.desktop` — Meles Merkez (uygulama kümesi)
- `Meles_OS_Kurulum.desktop` — Birleşik Meles OS Kurulum (`meles-kurulum`, kurulum sonrası sistemden otomatik silinir)
- `Meles_Yedekleme.desktop` — Timeshift / Déjà Dup
- `Meles_Telefon_Baglantisi.desktop` — GSConnect (GNOME) / KDE Connect (KDE ve XFCE)
- `Kisisel_Klasor.desktop` — Kişisel klasör kısayolu

`/usr/share/applications` altına eklenen başlıca uygulamalar:

- `Meles_Surucu_Merkezi.desktop` — Meles Sürücü Kurma Merkezi
- `Meles_Sistem_Onarim.desktop` — Meles Sistem Onarımı
- `Meles_Kontrol_Merkezi.desktop` — Meles Kontrol Merkezi (cam arayüz)
- `Meles_Paket_Guncelleme.desktop` — Meles Paket Kurma ve Güncelleme Merkezi
- `Meles_Paket_Yukleyici.desktop` — Meles Paket Merkezi
- `Meles_Ilk_Acilis.desktop` — Meles Başlangıç Yardımcısı
- `Meles_Gelismis_Ayarlar.desktop` — Gelişmiş Ayarlar
- `Meles_Karsilama.desktop` — Karşılama Merkezi
- `Meles_Heroic.desktop` / `Meles_Uygulama_Magazasi.desktop` — Uygulama mağazası ve Heroic kısayolları
- `Meles_Tasking.desktop` / `Meles_Ekran_Alintisi.desktop` / `Meles_Terminal_Modu.desktop` — Masaüstüne uyumlu görev yöneticisi, ekran alıntısı ve saf terminal modu
- `Firefox.desktop` — Firefox ESR

---

## 🔧 Geliştirici Notları

### `meles_kurulum_backend.sh` Akışı

1. SquashFS görüntüsünü `/run/live/medium/live/filesystem.squashfs` konumundan bulur (`/lib/live/mount/medium/live/` ve `/run/live/rootfs/` yedek yollarıyla).
2. Hedef diski GPT olarak bölümlendirir (2 MiB `bios_grub` + 512 MiB FAT32 `ESP` + kök EXT4).
3. `unsquashfs` ile canlı sistem görüntüsünü `/mnt/meles_target` hedefine çıkarır.
4. `/etc/fstab`, hostname, saat dilimi, klavye düzeni, kullanıcı hesabı ile **GDM3**, **SDDM** veya **LightDM** otomatik giriş ayarlarını yapılandırır.
5. `dconf` tercihlerini (İnce Ayar sonucu) `/etc/dconf/db/local.d/90-meles-installer-tweaks` dosyasına aktarır.
6. `live-boot` / `live-config` paketlerini temizler; internet varsa seçilen sistem türü ve katalog paketlerini (APT ve Flathub) kurar.
7. İsteğe bağlı GPU sürücü algılaması (NVIDIA/AMD/Intel) yapar.
8. `meles-post-install.sh` çalıştırır, `meles-kiosk.service` servisini ve kurulum kısayollarını kapatır/temizler, Plymouth ve `/etc/default/grub` ayarlarını mühürler, GRUB kurar (UEFI/BIOS) ve `update-initramfs` + `update-grub` çalıştırır.

### İnce Ayar Backend Uygulamaları

`meles_ince_ayar.sh` şu komut alt kümelerini destekler:

```
--apply-panel
--apply-theme
--apply-compositor
--apply-display
--apply-desktop
--apply-fonts
--apply-input
--apply-power
--apply-misc
--apply-superkey (arcmenu | gnome)
--backup-panel / --reset-panel
--onizle-tema <tema_adi>
```

---

## 📄 Lisans

Bu proje açık kaynaklıdır ve Debian tabanlıdır. Debian ve derivative paketleri kendi lisanslarına tabidir. Meles OS özelleştirmeleri, betikleri ve temaları proje sahibine aittir.

---

## 🤝 Katkıda Bulunma

1. Fork yapın.
2. Bir özellik dalı oluşturun: `git checkout -b ozellik/yeni-ozellik`
3. Değişikliklerinizi yapın ve `bash -n` / `python3 -m py_compile` ile sözdizimini kontrol edin.
4. Pull request gönderin.

---

## 📞 İletişim

- **Proje Sahibi**: Yagız
- **Depo**: https://github.com/ODE-CEO/Meles-Os
- **Sürüm**: Meles OS 26S03 Titanium (2026.12)

---

> ⚠️ **Uyarı**: `meles-kurulum` yalnızca Canlı ISO ortamında gerçek disk bölümlendirme ve biçimlendirme işlemi yapar. Canlı ISO dışında (kurulmuş sistemde) güvenli simülasyon/test modunda çalışır. Kullanmadan önce verilerinizi yedekleyin.

---

*Meles OS — Güvenli, Hızlı ve Modern Debian Tabanlı İşletim Sistemi.*  
*Her hakkı saklıdır. 🦊*
