#!/bin/bash
# ==============================================================================
# MELES AYARLAR VE KURTARMA MENÜSÜ
# Kurulum medyasından veya kurulu sistemden çalışır.
# ==============================================================================

if [ "$EUID" -ne 0 ]; then
    if command -v pkexec >/dev/null 2>&1; then
        exec pkexec "$0" "$@"
    fi
    echo "Kurtarma menüsü yönetici (root) yetkisi gerektirir." >&2
    exit 1
fi

if [ ! -t 0 ] || [ ! -t 1 ]; then
    if [ -c /dev/tty1 ]; then
        exec </dev/tty1 >/dev/tty1 2>&1
    fi
fi

export TERM="${TERM:-linux}"
export LC_ALL=C.UTF-8
LOG="/var/log/meles-kurtarma.log"
ISLEM="/usr/local/sbin/meles-kurtarma-islem.sh"
ROOT_MNT="/mnt/meles-kurtarma-root"
YEDEK_MNT="/mnt/meles-kurtarma-yedek"
BACKUP_SRC_MNT=""
BACKUP_DST_MNT=""
ROOT_PART=""
HATA_MOD=0
[ "${MELES_KURTARMA_HATA:-0}" = "1" ] && HATA_MOD=1
HATA_MESAJ="Bilgisayarınızda bir hata oluştu. Kurtarma menüsüne yönlendirildiniz."
if [ -x "$ISLEM" ]; then
    AYAR_MESAJ=$("$ISLEM" ayar-oku 2>/dev/null | sed -n 's/^hata_mesaji=//p' | head -n1 || true)
    [ -n "$AYAR_MESAJ" ] && HATA_MESAJ="$AYAR_MESAJ"
fi
export MELES_KURTARMA_HATA="$HATA_MOD"
mkdir -p /var/log 2>/dev/null || true
touch "$LOG" 2>/dev/null || LOG=/dev/null

kaydet() {
    printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >>"$LOG" 2>/dev/null || true
}

baslik() {
    clear
    echo -e "\e[1;95m"
    echo "============================================================"
    echo "             MELES AYARLAR VE KURTARMA MENÜSÜ"
    echo "============================================================"
    echo -e "\e[0m"
    if [ "$HATA_MOD" = "1" ]; then
        echo -e "\e[1;97;45m  ! $HATA_MESAJ  \e[0m"
        echo
    fi
    kaydet "$1"
}

bekle() {
    echo
    read -r -p "Devam etmek için Enter'a basın..." _
}

onay() {
    local cevap
    read -r -p "${1:-Devam edilsin mi?} [e/H]: " cevap
    [[ "$cevap" =~ ^[eE]$ ]]
}

canli_mod() {
    grep -qw 'boot=live' /proc/cmdline 2>/dev/null && return 0
    [ -d /run/live/medium ] && return 0
    [ -d /lib/live/mount/medium ] && return 0
    return 1
}

ext_bolumler() {
    lsblk -rno PATH,FSTYPE,MOUNTPOINT 2>/dev/null |
        awk '$2 ~ /^(ext2|ext3|ext4|btrfs|xfs)$/ && $3 !~ /^\/?(run|lib)\/live/ { print $1 }'
}

koku_bul() {
    local bolum
    mkdir -p /mnt/meles-kurtarma-probe
    for bolum in $(ext_bolumler); do
        findmnt -rn -S "$bolum" >/dev/null 2>&1 && continue
        if mount -o ro "$bolum" /mnt/meles-kurtarma-probe 2>/dev/null; then
            if [ -f /mnt/meles-kurtarma-probe/etc/os-release ] &&
                [ -d /mnt/meles-kurtarma-probe/usr ]; then
                umount /mnt/meles-kurtarma-probe 2>/dev/null || true
                echo "$bolum"
                return 0
            fi
            umount /mnt/meles-kurtarma-probe 2>/dev/null || true
        fi
    done
    return 1
}

koku_sec() {
    local secim
    ROOT_PART="$(koku_bul || true)"
    if [ -z "$ROOT_PART" ]; then
        echo "Kurulu Linux kök bölümü otomatik bulunamadı."
        echo
        echo "Mevcut bölümler:"
        lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINT 2>/dev/null || true
        echo
        read -r -p "Kök bölümünü girin (örn. /dev/sda2): " secim
        ROOT_PART="$secim"
    fi
    if [ ! -b "$ROOT_PART" ]; then
        echo "Geçersiz veya bulunamayan bölüm: $ROOT_PART"
        return 1
    fi
    kaydet "Kök bölümü seçildi: $ROOT_PART"
    echo "Kök bölüm: $ROOT_PART"
    return 0
}

kurtarma_baglari_kur() {
    mount --rbind /dev "$ROOT_MNT/dev" 2>/dev/null || true
    mount --make-rslave "$ROOT_MNT/dev" 2>/dev/null || true
    mount -t proc proc "$ROOT_MNT/proc" 2>/dev/null || true
    mount -t sysfs sysfs "$ROOT_MNT/sys" 2>/dev/null || true
    mount -t devpts devpts "$ROOT_MNT/dev/pts" 2>/dev/null || true
    mount --rbind /run "$ROOT_MNT/run" 2>/dev/null || true
    mount --make-rslave "$ROOT_MNT/run" 2>/dev/null || true
    if [ -f /etc/resolv.conf ]; then
        cp /etc/resolv.conf "$ROOT_MNT/etc/resolv.conf" 2>/dev/null || true
    fi
}

kurtarma_baglari_kaldir() {
    umount "$ROOT_MNT/dev/pts" 2>/dev/null || true
    umount "$ROOT_MNT/dev" 2>/dev/null || true
    umount "$ROOT_MNT/proc" 2>/dev/null || true
    umount "$ROOT_MNT/sys" 2>/dev/null || true
    umount "$ROOT_MNT/run" 2>/dev/null || true
}

temizlik() {
    kurtarma_baglari_kaldir
    [ -n "$BACKUP_SRC_MNT" ] && umount "$BACKUP_SRC_MNT" 2>/dev/null || true
    [ -n "$BACKUP_DST_MNT" ] && umount "$BACKUP_DST_MNT" 2>/dev/null || true
    umount "$ROOT_MNT" 2>/dev/null || true
    umount /mnt/meles-kurtarma-probe 2>/dev/null || true
}
trap temizlik EXIT

# ------------------------------------------------------------------------------
# 1. SİSTEM DOSYALARINI ONAR (ÖNYÜKLEYİCİ DÂHİL)
# ------------------------------------------------------------------------------
sistem_onar() {
    baslik "Sistem dosyaları onarılıyor"
    echo "Paketler, initramfs ve önyükleyici (GRUB) onarılacak."
    echo
    if ! onay "Onarım başlatılsın mı?"; then
        echo "İptal edildi."
        bekle
        return
    fi

    local chroot_cmd
    chroot_cmd=$(cat <<'ONAR_EOF'
export DEBIAN_FRONTEND=noninteractive
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
echo "[1/5] Paket yapılandırması..."
dpkg --configure -a || true
echo "[2/5] Depo güncellemesi ve bağımlılık onarımı..."
apt-get update || true
apt-get -f install -y || true
echo "[3/5] initramfs yenileniyor..."
update-initramfs -u -k all || true
echo "[4/5] GRUB yapılandırması yenileniyor..."
if command -v update-grub >/dev/null 2>&1; then update-grub || true; fi
echo "[5/5] Önyükleyici yeniden kuruluyor..."
if [ -d /sys/firmware/efi ]; then
    if command -v grub-install >/dev/null 2>&1; then
        grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=Meles --recheck || true
    fi
else
    root_src=$(findmnt -n -o SOURCE / 2>/dev/null || true)
    disk=$(lsblk -no PKNAME "$root_src" 2>/dev/null | head -n1)
    if [ -n "$disk" ] && command -v grub-install >/dev/null 2>&1; then
        grub-install --target=i386-pc --recheck "/dev/$disk" || true
    fi
fi
ONAR_EOF
)

    if canli_mod; then
        koku_sec || { bekle; return; }
        local fstype
        fstype=$(blkid -s TYPE -o value "$ROOT_PART" 2>/dev/null || true)
        if [[ "$fstype" =~ ^ext[234]$ ]]; then
            if onay "Dosya sistemi kontrolü (e2fsck) yapılsın mı?"; then
                echo "Dosya sistemi kontrol ediliyor..."
                e2fsck -f -y "$ROOT_PART" || true
            fi
        fi
        mkdir -p "$ROOT_MNT"
        if ! mount "$ROOT_PART" "$ROOT_MNT"; then
            echo "Kök bölüm bağlanamadı: $ROOT_PART"
            bekle
            return
        fi
        kurtarma_baglari_kur
        echo "Onarım komutları çalıştırılıyor..."
        chroot "$ROOT_MNT" /bin/bash -c "$chroot_cmd" 2>&1 | tee -a "$LOG"
        echo
        echo "Onarım tamamlandı. Günlük: $LOG"
        temizlik
    else
        echo "Kurulu sistem üzerinde onarım çalıştırılıyor..."
        bash -c "$chroot_cmd" 2>&1 | tee -a "$LOG"
        echo
        echo "Onarım tamamlandı. Günlük: $LOG"
    fi
    bekle
}

# ------------------------------------------------------------------------------
# 2. KULLANICI VERİLERİNİ YEDEKLE
# ------------------------------------------------------------------------------
veri_yedekle() {
    baslik "Kullanıcı verileri yedekleniyor"
    local kaynak hedef zaman yedek_dizin

    if canli_mod; then
        if koku_sec; then
            mkdir -p "$ROOT_MNT"
            if mount -o ro "$ROOT_PART" "$ROOT_MNT"; then
                BACKUP_SRC_MNT="$ROOT_MNT"
                kaynak="$ROOT_MNT/home"
            else
                echo "Kurulu sistem bağlanamadı; canlı oturumun /home dizini kullanılacak."
                kaynak="/home"
            fi
        else
            kaynak="/home"
        fi
    else
        kaynak="/home"
    fi

    if [ ! -d "$kaynak" ]; then
        echo "Yedeklenecek /home dizini bulunamadı: $kaynak"
        bekle
        return
    fi

    echo "Yedeklenecek kaynak: $kaynak"
    echo
    echo "Takılı disk ve bölümler:"
    lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINT 2>/dev/null || true
    echo
    echo "Örnek hedefler: /mnt/meles-yedek  |  takılı USB yolu (örn. /media/meles/USB)"
    echo "Bir bölüm cihazı da girebilirsiniz (örn. /dev/sdb1)."
    read -r -p "Yedek hedefi [/mnt/meles-yedek]: " hedef
    hedef="${hedef:-/mnt/meles-yedek}"

    if [ -b "$hedef" ]; then
        mkdir -p "$YEDEK_MNT"
        if mount "$hedef" "$YEDEK_MNT"; then
            BACKUP_DST_MNT="$YEDEK_MNT"
            hedef="$YEDEK_MNT"
        else
            echo "Hedef bölüm bağlanamadı: $hedef"
            bekle
            return
        fi
    fi

    mkdir -p "$hedef" 2>/dev/null || {
        echo "Hedef klasör oluşturulamadı: $hedef"
        bekle
        return
    }

    zaman=$(date '+%Y%m%d-%H%M%S')
    yedek_dizin="$hedef/meles-yedek-$zaman"
    mkdir -p "$yedek_dizin" || {
        echo "Yedek klasörü oluşturulamadı: $yedek_dizin"
        bekle
        return
    }

    echo
    echo "Yedek alınıyor -> $yedek_dizin"
    if command -v rsync >/dev/null 2>&1; then
        rsync -aHAX --info=progress2 \
            --exclude='.cache/' \
            --exclude='.local/share/Trash/' \
            "$kaynak/" "$yedek_dizin/home/" 2>&1 | tee -a "$LOG"
    else
        echo "rsync bulunamadı; tar arşivi oluşturuluyor..."
        tar -cpf "$yedek_dizin/home.tar" -C "$kaynak" . 2>&1 | tee -a "$LOG"
    fi

    echo
    echo "Yedekleme tamamlandı: $yedek_dizin"
    kaydet "Kullanıcı verileri yedeklendi: $yedek_dizin"
    bekle
}

# ------------------------------------------------------------------------------
# 3. DİSK BÖLÜMLERİNİ LİSTELE
# ------------------------------------------------------------------------------
disk_listele() {
    baslik "Disk bölümleri"
    echo "== lsblk =="
    lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINT,UUID 2>/dev/null || true
    echo
    echo "== blkid =="
    blkid 2>/dev/null || true
    echo
    echo "== Bağlı dosya sistemleri =="
    df -hT 2>/dev/null || true
    echo
    echo "== Diskler =="
    fdisk -l 2>/dev/null || true
    bekle
}

# ------------------------------------------------------------------------------
# 4. HATAYI TESPİT ET
# ------------------------------------------------------------------------------
hata_tespit() {
    baslik "Hata tespiti ve tanılama"
    local rapor="/tmp/meles-kurtarma-tanilama.txt"
    {
        echo "=== Başarısız systemd servisleri ==="
        systemctl --failed --no-pager 2>/dev/null || true
        echo
        echo "=== Çekirdek hata mesajları ==="
        dmesg -T 2>/dev/null |
            grep -iE 'error|fail|corrupt|I/O error|ata[0-9].*(failed|error)' |
            tail -n 50 || true
        echo
        echo "=== Journal (err) ==="
        journalctl -p err -b --no-pager 2>/dev/null | tail -n 50 || true
        echo
        echo "=== Disk sağlığı (SMART) ==="
        if command -v smartctl >/dev/null 2>&1; then
            for disk in $(lsblk -dno PATH 2>/dev/null); do
                echo "-- $disk"
                smartctl -H "$disk" 2>/dev/null |
                    grep -iE 'SMART overall|result|PASSED|FAILED' || true
            done
        else
            echo "smartmontools kurulu değil."
        fi
        echo
        echo "=== Dosya sistemi kontrolü (salt okunur) ==="
        for part in $(ext_bolumler); do
            if ! findmnt -rn -S "$part" >/dev/null 2>&1; then
                echo "-- $part"
                e2fsck -n "$part" 2>&1 | tail -n 8 || true
            fi
        done
    } | tee "$rapor" | tee -a "$LOG"
    echo
    echo "Tanılama raporu: $rapor"
    bekle
}

# ------------------------------------------------------------------------------
# 5. ROOT TERMİNALE GEÇ
# ------------------------------------------------------------------------------
root_terminal() {
    clear
    echo "Root terminale geçildi. Menüye dönmek için 'exit' yazın."
    echo
    bash --login
}

# ------------------------------------------------------------------------------
# 6. KURTARMA MENÜSÜNDEN ÇIK / NORMAL AÇILIŞA DÖN
# ------------------------------------------------------------------------------
menuden_cik() {
    baslik "Kurtarma menüsünden çıkılıyor"
    echo "Normal açılışa (grafik oturum) geçiliyor..."
    sleep 1
    nohup systemctl isolate graphical.target >/dev/null 2>&1 &
    exit 0
}

# ------------------------------------------------------------------------------
# 7. YENİDEN BAŞLAT
# ------------------------------------------------------------------------------
yeniden_baslat() {
    baslik "Yeniden başlatılıyor"
    echo "Sistem yeniden başlatılıyor..."
    sync
    temizlik
    trap - EXIT
    sleep 1
    systemctl reboot
}

# ------------------------------------------------------------------------------
# 8. KURTARMAYI TAMAMLA
# ------------------------------------------------------------------------------
kurtarmayi_tamamla() {
    baslik "Kurtarma tamamlanıyor"
    echo "Bağlı kurtarma birimleri kaldırılıyor ve sistem yeniden başlatılıyor..."
    sync
    temizlik
    trap - EXIT
    sleep 1
    systemctl reboot
}

# ------------------------------------------------------------------------------
# 9. GRUB / ÖNYÜKLEME AYARLARI (metin arayüzü)
# ------------------------------------------------------------------------------
grub_ayarlari_menu() {
    baslik "GRUB / önyükleme ayarları"
    if [ ! -x "$ISLEM" ]; then
        echo "Kurtarma işlem yardımcısı bulunamadı: $ISLEM"
        bekle
        return
    fi
    local bilgi timeout default style cmdline cevap
    bilgi=$("$ISLEM" grub-oku 2>&1 || true)
    echo "$bilgi"
    echo
    timeout=$(printf '%s\n' "$bilgi" | sed -n 's/^GRUB_TIMEOUT=//p' | head -n1)
    default=$(printf '%s\n' "$bilgi" | sed -n 's/^GRUB_DEFAULT=//p' | head -n1)
    style=$(printf '%s\n' "$bilgi" | sed -n 's/^GRUB_TIMEOUT_STYLE=//p' | head -n1)
    cmdline=$(printf '%s\n' "$bilgi" | sed -n 's/^GRUB_CMDLINE_LINUX_DEFAULT=//p' | head -n1)
    timeout="${timeout:-10}"
    default="${default:-0}"
    style="${style:-menu}"
    echo "Değiştirmek istemediğiniz değer için Enter'a basın."
    echo
    read -r -p "Menü bekleme süresi (sn) [$timeout]: " cevap
    timeout="${cevap:-$timeout}"
    read -r -p "Varsayılan açılış girdisi [$default]: " cevap
    default="${cevap:-$default}"
    read -r -p "Bekleme modu (menu/countdown/hidden) [$style]: " cevap
    style="${cevap:-$style}"
    read -r -p "Çekirdek komut satırı [$cmdline]: " cevap
    cmdline="${cevap:-$cmdline}"
    echo
    if onay "GRUB ayarları kaydedilip yapılandırma güncellensin mi?"; then
        "$ISLEM" grub-yaz --timeout="$timeout" --default="$default" \
            --style="$style" --cmdline="$cmdline" 2>&1 | tee -a "$LOG"
        echo
        if onay "GRUB önyükleyici (grub-install) şimdi yeniden kurulsun mu?"; then
            "$ISLEM" grub-onar 2>&1 | tee -a "$LOG"
        fi
        echo
        if onay "Sonraki açılış için kurtarma menüsü seçilsin mi?"; then
            "$ISLEM" sonraki-kurtarma 2>&1 | tee -a "$LOG"
        fi
    else
        echo "İptal edildi."
    fi
    echo
    bekle
}

# ------------------------------------------------------------------------------
# 10. KURTARMA AYARLARI (metin arayüzü)
# ------------------------------------------------------------------------------
kurtarma_ayarlari_menu() {
    baslik "Kurtarma ayarları"
    if [ ! -x "$ISLEM" ]; then
        echo "Kurtarma işlem yardımcısı bulunamadı: $ISLEM"
        bekle
        return
    fi
    local bilgi grafik otomatik tanilama mesaj cevap
    bilgi=$("$ISLEM" ayar-oku 2>&1 || true)
    echo "$bilgi"
    echo
    grafik=$(printf '%s\n' "$bilgi" | sed -n 's/^grafik=//p' | head -n1)
    otomatik=$(printf '%s\n' "$bilgi" | sed -n 's/^otomatik_yonlendirme=//p' | head -n1)
    tanilama=$(printf '%s\n' "$bilgi" | sed -n 's/^tanilama_kaydet=//p' | head -n1)
    mesaj=$(printf '%s\n' "$bilgi" | sed -n 's/^hata_mesaji=//p' | head -n1)
    grafik="${grafik:-1}"
    otomatik="${otomatik:-1}"
    tanilama="${tanilama:-1}"
    mesaj="${mesaj:-$HATA_MESAJ}"
    echo
    read -r -p "Görsel kurtarma menüsü etkin olsun mu? [e/h] (şu an: $grafik): " cevap
    case "$cevap" in e|E) grafik=1 ;; h|H) grafik=0 ;; esac
    read -r -p "Hata durumunda kurtarma menüsü açılsın mı? [e/h] (şu an: $otomatik): " cevap
    case "$cevap" in e|E) otomatik=1 ;; h|H) otomatik=0 ;; esac
    read -r -p "Hata tanılama raporu otomatik kaydedilsin mi? [e/h] (şu an: $tanilama): " cevap
    case "$cevap" in e|E) tanilama=1 ;; h|H) tanilama=0 ;; esac
    read -r -p "Hata mesajı [$mesaj]: " cevap
    mesaj="${cevap:-$mesaj}"
    echo
    if onay "Kurtarma ayarları kaydedilsin mi?"; then
        "$ISLEM" ayar-yaz "grafik=$grafik" "otomatik_yonlendirme=$otomatik" \
            "tanilama_kaydet=$tanilama" "hata_mesaji=$mesaj" 2>&1 | tee -a "$LOG"
        HATA_MESAJ="$mesaj"
    else
        echo "İptal edildi."
    fi
    echo
    bekle
}

# ------------------------------------------------------------------------------
# 11. SİSTEMİ KAPAT
# ------------------------------------------------------------------------------
sistemi_kapat() {
    baslik "Kapatılıyor"
    echo "Sistem kapatılıyor..."
    sync
    temizlik
    trap - EXIT
    sleep 1
    systemctl poweroff
}

# ------------------------------------------------------------------------------
# ANA MENÜ
# ------------------------------------------------------------------------------
while true; do
    baslik "Ana menü"
    echo "  1) Sistem dosyalarını onar (önyükleyici dâhil)"
    echo "  2) Kullanıcı verilerini yedekle"
    echo "  3) Disk bölümlerini listele"
    echo "  4) Hatayı tespit et"
    echo "  5) Kurtarma menüsünden çık (normal açılışa dön)"
    echo "  6) Root terminale geç"
    echo "  7) Yeniden başlat"
    echo "  8) Kurtarmayı tamamla"
    echo "  9) GRUB / önyükleme ayarları"
    echo " 10) Kurtarma ayarları"
    echo " 11) Sistemi kapat"
    echo
    read -r -p "Seçiminiz [1-11]: " secim
    case "$secim" in
        1) sistem_onar ;;
        2) veri_yedekle ;;
        3) disk_listele ;;
        4) hata_tespit ;;
        5) menuden_cik ;;
        6) root_terminal ;;
        7) yeniden_baslat ;;
        8) kurtarmayi_tamamla ;;
        9) grub_ayarlari_menu ;;
        10) kurtarma_ayarlari_menu ;;
        11) sistemi_kapat ;;
        *) echo "Geçersiz seçim."; sleep 1 ;;
    esac
done
