#!/bin/bash
# ==============================================================================
# PROJE ADI: Meles OS ISO Derleme Betiği (BETA Edition - Ultimate Boot Update)
# GELİŞTİRİCİ: Yağız & Kaan | Mimari: Vibe-Coding Standard
# ==============================================================================
set -e

export ASIL_DIZIN="$(pwd)"
PROJE_DIZINI="$ASIL_DIZIN/../meles_os_new_a/source_code"
LOG_DOSYASI="$ASIL_DIZIN/meles_build_log.txt"

hata_yakala() {
    echo -e "\e[31m[-] KRİTİK HATA: Süreç $(caller) satırında tıkandı.\e[0m"
    exit 1
}
trap hata_yakala ERR
exec > >(tee -a "$LOG_DOSYASI") 2>&1

echo ">>> [1/11] Sistem paketleri ve araçlar doğrulanıyor..."
apt update -qq
apt install -y live-build debootstrap curl wget coreutils imagemagick unzip zip fonts-dejavu-core syslinux-common -qq

echo ">>> [2/11] Çalışma alanı inşa ediliyor..."
mkdir -p "$PROJE_DIZINI"
cd "$PROJE_DIZINI"

echo ">>> [3/11] Şantiye temizleniyor..."
lb clean --purge > /dev/null 2>&1 || true
lb clean > /dev/null 2>&1 || true

echo ">>> [4/11] Meles OS modülleri yükleniyor..."
source "$ASIL_DIZIN/01_ayarlar_ve_paketler.sh"
source "$ASIL_DIZIN/02_kancalar_ve_boot.sh"
source "$ASIL_DIZIN/03_meles_arayuz_ve_sistem.sh"
source "$ASIL_DIZIN/04_meles_uygulamalar_ve_ai.sh"

echo ">>> [5/11] Harici uygulama katmanı (app.sh) kontrol ediliyor..."
if [ -f "$ASIL_DIZIN/app.sh" ]; then
    bash "$ASIL_DIZIN/app.sh"
fi

echo ">>> [6/11] Boot ekranı Meles markasıyla imzalanıyor (UEFI & BIOS Dual Destek)..."

# --- UEFI (GRUB) HİBRİT YAPILANDIRMASI ---
mkdir -p config/bootloaders/grub-pc/meles config/bootloaders/grub-efi/meles
cat << 'GRUB_EOF' > config/bootloaders/grub-pc/grub.cfg
insmod part_gpt
insmod part_msdos
insmod iso9660
insmod fat
insmod ext2
insmod search_fs_file
insmod linux
insmod gzio
insmod xzio
insmod all_video
insmod png
set gfxmode=auto
insmod gfxterm
terminal_output gfxterm

if [ -z "${iso_path}" ]; then
    if ! search --no-floppy --set=root --file /live/.meles-os-live; then
        search --no-floppy --set=root --file /live/vmlinuz
    fi
fi

if [ -e ($root)/boot/grub/meles/theme.txt ]; then
    set prefix=($root)/boot/grub
fi

set meles_iso_arg=""
if [ -n "${iso_path}" ]; then
    set meles_iso_arg="findiso=${iso_path}"
fi

loadfont unicode
loadfont $prefix/meles/meles-title.pf2
loadfont $prefix/meles/meles-brand.pf2
loadfont $prefix/meles/meles-menu.pf2
set theme=$prefix/meles/theme.txt
set default=0
set timeout=15
set timeout_style=menu

menuentry "1 - Live Oturum" --class meles {
    if [ -z "${iso_path}" ]; then
        if ! search --no-floppy --set=root --file /live/.meles-os-live; then
            search --no-floppy --set=root --file /live/vmlinuz
        fi
    fi
    linux /live/vmlinuz boot=live components ${meles_iso_arg} zswap.enabled=1 zswap.compressor=lz4 zswap.max_pool_percent=20 locales=tr_TR.UTF-8 keyboard-layouts=tr quiet splash loglevel=3 systemd.show_status=false rd.systemd.show_status=false vt.global_cursor_default=0 panic=10 panic_print=0x3f meles_mode=live live-config.user-fullname="Meles_Kullanicisi" live-config.username=meles
    initrd /live/initrd.img
}

menuentry "2 - Meles OS Kurulum" --class meles {
    if [ -z "${iso_path}" ]; then
        if ! search --no-floppy --set=root --file /live/.meles-os-live; then
            search --no-floppy --set=root --file /live/vmlinuz
        fi
    fi
    linux /live/vmlinuz boot=live components ${meles_iso_arg} locales=tr_TR.UTF-8 keyboard-layouts=tr quiet splash loglevel=3 systemd.show_status=false rd.systemd.show_status=false vt.global_cursor_default=0 panic=10 panic_print=0x3f meles_mode=install systemd.unit=multi-user.target systemd.mask=getty@tty1.service live-config.username=meles
    initrd /live/initrd.img
}

menuentry "3 - Kurtarma menusune git" --class meles {
    if [ -z "${iso_path}" ]; then
        if ! search --no-floppy --set=root --file /live/.meles-os-live; then
            search --no-floppy --set=root --file /live/vmlinuz
        fi
    fi
    linux /live/vmlinuz boot=live components ${meles_iso_arg} locales=tr_TR.UTF-8 keyboard-layouts=tr quiet splash loglevel=3 systemd.show_status=false rd.systemd.show_status=false vt.global_cursor_default=0 panic=10 panic_print=0x3f meles_mode=recovery systemd.unit=multi-user.target systemd.mask=getty@tty1.service live-config.username=meles
    initrd /live/initrd.img
}

menuentry "4 - Guvenli mod (Live, nomodeset)" --class meles {
    if [ -z "${iso_path}" ]; then
        if ! search --no-floppy --set=root --file /live/.meles-os-live; then
            search --no-floppy --set=root --file /live/vmlinuz
        fi
    fi
    linux /live/vmlinuz boot=live components ${meles_iso_arg} locales=tr_TR.UTF-8 keyboard-layouts=tr quiet loglevel=3 systemd.show_status=false rd.systemd.show_status=false vt.global_cursor_default=0 nomodeset noapic noacpi panic=10 panic_print=0x3f meles_mode=live live-config.user-fullname="Meles_Kullanicisi" live-config.username=meles plymouth.enable=0
    initrd /live/initrd.img
}

menuentry "5 - Meles OS (Dusuk Kaynak Modu)" --class meles {
    if [ -z "${iso_path}" ]; then
        if ! search --no-floppy --set=root --file /live/.meles-os-live; then
            search --no-floppy --set=root --file /live/vmlinuz
        fi
    fi
    linux /live/vmlinuz boot=live components ${meles_iso_arg} zswap.enabled=1 zswap.compressor=lz4 zswap.max_pool_percent=25 locales=tr_TR.UTF-8 keyboard-layouts=tr quiet splash loglevel=3 systemd.show_status=false rd.systemd.show_status=false vt.global_cursor_default=0 panic=10 panic_print=0x3f meles_mode=live meles_dusuk_kaynak=1 live-config.user-fullname="Meles_Kullanicisi" live-config.username=meles
    initrd /live/initrd.img
}

menuentry "6 - BIOS / UEFI ayarlarina don" --class meles {
    if [ "$grub_platform" = "efi" ]; then
        fwsetup
    else
        echo "Yeniden baslatiliyor. Firmware ayarlari icin acilista BIOS tusuna basin."
        sleep 3
        reboot
    fi
}
GRUB_EOF

cp config/bootloaders/grub-pc/grub.cfg config/bootloaders/grub-pc/loopback.cfg || true
cp config/bootloaders/grub-pc/grub.cfg config/bootloaders/grub-efi/loopback.cfg || true

cat << 'THEME_EOF' > config/bootloaders/grub-pc/meles/theme.txt
# Meles OS canli GRUB temasi: gradyan zemin, yuvarlak secim cubugu
desktop-image: "splash.png"
title-text: ""
title-color: "#f8fafc"

+ label {
    text = "MELES OS"
    font = "Meles Brand Bold 34"
    color = "#f8fafc"
    align = "center"
    left = 20%
    top = 7%
    width = 60%
    height = 52
}

+ label {
    text = "Canli oturum veya kurulum secin"
    font = "Meles Menu Regular 20"
    color = "#93c5fd"
    align = "center"
    left = 20%
    top = 18%
    width = 60%
    height = 34
}

+ boot_menu {
    left = 18%
    top = 34%
    width = 64%
    height = 54%
    item_font = "Meles Menu Regular 20"
    item_color = "#dbe6f5"
    selected_item_color = "#ffffff"
    selected_item_pixmap_style = "meles-select_*.png"
    item_height = 46
    item_padding = 10
    item_spacing = 6
    scrollbar = false
}
THEME_EOF
convert -size 960x540 xc:'#050a14' -sparse-color Barycentric '0,0 #050a14 0,539 #0d2036' \
    -fill 'rgba(56,189,248,0.10)' -draw 'circle 480,190 480,410' \
    -fill 'rgba(5,10,20,0.52)' -stroke 'rgba(56,189,248,0.50)' -strokewidth 1 \
    -draw 'roundrectangle 150,166 810,506 16,16' \
    \( "$ASIL_DIZIN/meleslogo.png" -trim +repage -resize 96x96 \) \
    -gravity North -geometry +0+12 -composite \
    -type TrueColor -depth 8 PNG24:config/bootloaders/grub-pc/meles/splash.png

convert -size 620x48 xc:'#163a5c' -sparse-color Barycentric '0,0 #163a5c 0,47 #0b2238' -stroke '#38bdf8' -strokewidth 1 \
    -fill none -draw 'roundrectangle 1,1 618,46 10,10' \
    -type TrueColorMatte -depth 8 \
    PNG32:config/bootloaders/grub-pc/meles/selected.png
# 9 dilimli seçili öğe vurgusu (GRUB selected_item_pixmap_style)
convert config/bootloaders/grub-pc/meles/selected.png -crop 10x10+0+0 +repage PNG32:config/bootloaders/grub-pc/meles/meles-select_nw.png
convert config/bootloaders/grub-pc/meles/selected.png -crop 10x10+610+0 +repage PNG32:config/bootloaders/grub-pc/meles/meles-select_ne.png
convert config/bootloaders/grub-pc/meles/selected.png -crop 10x10+0+38 +repage PNG32:config/bootloaders/grub-pc/meles/meles-select_sw.png
convert config/bootloaders/grub-pc/meles/selected.png -crop 10x10+610+38 +repage PNG32:config/bootloaders/grub-pc/meles/meles-select_se.png
convert config/bootloaders/grub-pc/meles/selected.png -crop 32x10+10+0 +repage PNG32:config/bootloaders/grub-pc/meles/meles-select_n.png
convert config/bootloaders/grub-pc/meles/selected.png -crop 32x10+10+38 +repage PNG32:config/bootloaders/grub-pc/meles/meles-select_s.png
convert config/bootloaders/grub-pc/meles/selected.png -crop 10x28+0+10 +repage PNG32:config/bootloaders/grub-pc/meles/meles-select_w.png
convert config/bootloaders/grub-pc/meles/selected.png -crop 10x28+610+10 +repage PNG32:config/bootloaders/grub-pc/meles/meles-select_e.png
convert config/bootloaders/grub-pc/meles/selected.png -crop 32x28+10+10 +repage PNG32:config/bootloaders/grub-pc/meles/meles-select_c.png
grub-mkfont --size=48 --name="Meles Title" \
    --output=config/bootloaders/grub-pc/meles/meles-title.pf2 \
    /usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf
grub-mkfont --size=34 --name="Meles Brand" \
    --output=config/bootloaders/grub-pc/meles/meles-brand.pf2 \
    /usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf
grub-mkfont --size=20 --name="Meles Menu" \
    --output=config/bootloaders/grub-pc/meles/meles-menu.pf2 \
    /usr/share/fonts/truetype/dejavu/DejaVuSans.ttf
cp config/bootloaders/grub-pc/meles/splash.png config/bootloaders/grub-pc/splash.png
cp config/bootloaders/grub-pc/grub.cfg config/bootloaders/grub-efi/grub.cfg || true
cp -a config/bootloaders/grub-pc/meles/. config/bootloaders/grub-efi/meles/
cp config/bootloaders/grub-pc/splash.png config/bootloaders/grub-efi/splash.png

# --- LEGACY BIOS (ISOLINUX) YAPILANDIRMASI ---
mkdir -p config/bootloaders/isolinux
cat << 'ISO_EOF' > config/bootloaders/isolinux/menu.cfg
menu hshift 0
menu width 82
menu title MELES OS
menu background splash.png
menu color title * #FFFFFFFF *
menu color border * #00000000 #00000000 none
menu color sel * #FFFFFFFF #FF1d4f7a none
menu color unsel * #FFE2E8F0 * none
menu color hot * #FF7dd3fc *

label live
    menu label 1 - Live Oturum
    kernel /live/vmlinuz
    append initrd=/live/initrd.img boot=live components zswap.enabled=1 zswap.compressor=lz4 zswap.max_pool_percent=20 locales=tr_TR.UTF-8 keyboard-layouts=tr quiet splash loglevel=3 systemd.show_status=false rd.systemd.show_status=false vt.global_cursor_default=0 panic=10 panic_print=0x3f meles_mode=live live-config.user-fullname="Meles_Kullanicisi" live-config.username=meles

label install
    menu label 2 - Meles OS Kurulum
    kernel /live/vmlinuz
    append initrd=/live/initrd.img boot=live components locales=tr_TR.UTF-8 keyboard-layouts=tr quiet splash loglevel=3 systemd.show_status=false rd.systemd.show_status=false vt.global_cursor_default=0 panic=10 panic_print=0x3f meles_mode=install systemd.unit=multi-user.target systemd.mask=getty@tty1.service live-config.username=meles

label recovery
    menu label 3 - Kurtarma menusune git
    kernel /live/vmlinuz
    append initrd=/live/initrd.img boot=live components locales=tr_TR.UTF-8 keyboard-layouts=tr quiet splash loglevel=3 systemd.show_status=false rd.systemd.show_status=false vt.global_cursor_default=0 panic=10 panic_print=0x3f meles_mode=recovery systemd.unit=multi-user.target systemd.mask=getty@tty1.service live-config.username=meles

label failsafe
    menu label 4 - Guvenli mod (Live, nomodeset)
    kernel /live/vmlinuz
    append initrd=/live/initrd.img boot=live components locales=tr_TR.UTF-8 keyboard-layouts=tr quiet loglevel=3 systemd.show_status=false rd.systemd.show_status=false vt.global_cursor_default=0 nomodeset noapic noacpi panic=10 panic_print=0x3f meles_mode=live live-config.user-fullname="Meles_Kullanicisi" live-config.username=meles plymouth.enable=0

label lowres
    menu label 5 - Meles OS (Dusuk Kaynak Modu)
    kernel /live/vmlinuz
    append initrd=/live/initrd.img boot=live components zswap.enabled=1 zswap.compressor=lz4 zswap.max_pool_percent=25 locales=tr_TR.UTF-8 keyboard-layouts=tr quiet splash loglevel=3 systemd.show_status=false rd.systemd.show_status=false vt.global_cursor_default=0 panic=10 panic_print=0x3f meles_mode=live meles_dusuk_kaynak=1 live-config.user-fullname="Meles_Kullanicisi" live-config.username=meles

label firmware
    menu label 6 - BIOS / UEFI ayarlarina don (yeniden baslat)
    kernel reboot.c32
ISO_EOF

cp /usr/lib/syslinux/modules/bios/reboot.c32 config/bootloaders/isolinux/reboot.c32

echo ">>> [7/11] Varlıklar (Assets) doğrulanıyor..."
mkdir -p config/includes.chroot/usr/share/backgrounds/meles

echo ">>> [8/11] Eski ISO dosyaları temizleniyor..."
rm -f "$ASIL_DIZIN/meles-os-beta.iso"
rm -f live-image-*.iso

echo ">>> [9/11] Derleme (lb build) başlatılıyor..."
# Keep local prototypes and test pages in the workspace, but never stage them
# into the live filesystem or ISO, including leftovers from earlier builds.
find config/includes.chroot -type f \( \
    -name 'Meles Kütüphane.html' -o \
    -name 'Meles formatter+.html' -o \
    -name 'melesgenelai.py' -o \
    -name 'Meles Kod.py' -o \
    -name 'Meles Kodlama.py' -o \
    -name 'Meles Oyun.html' -o \
    -name 'meles.html' -o \
    -name 'astıra 12.0 hd zom.html' -o \
    -name 'melesharita.html' -o \
    -name 'meles_menu.sh' -o \
    -name 'meles-oyun-modu.sh' -o \
    -name 'melesai.py' -o \
    -name 'Meles_AI.desktop' \
\) -delete

lb build

echo ">>> [10/11] ISO dosyası ana dizine taşınıyor..."
ISO_DOSYASI=$(ls live-image-*.iso 2>/dev/null | head -n 1)

if [ -n "$ISO_DOSYASI" ] && [ -f "$ISO_DOSYASI" ]; then
    mv "$ISO_DOSYASI" "$ASIL_DIZIN/meles-os-beta.iso"
fi

if [ -f "$ASIL_DIZIN/meles-os-beta.iso" ]; then
    echo -e "\e[32m[+][+][+] Meles OS Beta Başarıyla İnşa Edildi! Çıktı: $ASIL_DIZIN/meles-os-beta.iso\e[0m"
else
    echo -e "\e[31m[-] HATA: ISO dosyası üretilemedi veya taşınamadı.\e[0m"
    exit 1
fi

echo ">>> [11/11] Şantiye imha ediliyor..."
cd "$ASIL_DIZIN"
rm -rf "$PROJE_DIZINI"
