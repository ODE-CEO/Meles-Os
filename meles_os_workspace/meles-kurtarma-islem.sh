#!/bin/bash
# ==============================================================================
# MELES AYARLAR VE KURTARMA MENÜSÜ - İŞLEM ARKA UCU
# Görsel C++/Qt5 kurtarma menüsü, metin menüsü ve hata yönlendirmesi bu betiği
# kullanır. Tüm işlemler root yetkisiyle çalışır.
# ==============================================================================
set -u

export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export LC_ALL=C.UTF-8

if [ "${EUID:-$(id -u)}" -ne 0 ]; then
    echo "HATA: Bu işlem yönetici (root) yetkisi gerektirir." >&2
    exit 1
fi

LOG="${MELES_KURTARMA_LOG:-/var/log/meles-kurtarma.log}"
ROOT_MNT="${MELES_KURTARMA_ROOT_MNT:-/mnt/meles-kurtarma-root}"
PROBE_MNT="/mnt/meles-kurtarma-probe"
YEDEK_MNT="/mnt/meles-kurtarma-yedek"
LOCAL_CONF="${MELES_KURTARMA_CONF:-/etc/meles-kurtarma.conf}"
TANILAMA_RAPORU="/var/log/meles-kurtarma-tanilama.txt"
VARSAYILAN_MESAJ="Bilgisayarınızda bir hata oluştu. Kurtarma menüsüne yönlendirildiniz."

mkdir -p /var/log /run 2>/dev/null || true
: >> "$LOG" 2>/dev/null || LOG=/dev/null

BIND_KURULDU=0
ROOT_BIZ_BAGLADIK=0
ESP_BAGLANDI=0
YEDEK_BAGLANDI=0
HEDEF_KOK=""
ROOT_PART=""
KOK_OVERRIDE=""

kaydet() {
    printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >>"$LOG" 2>/dev/null || true
}

temizlik() {
    if [ "$BIND_KURULDU" = "1" ]; then
        for d in run sys proc dev/pts dev; do
            umount "$ROOT_MNT/$d" 2>/dev/null || true
        done
        BIND_KURULDU=0
    fi
    if [ "$ESP_BAGLANDI" = "1" ]; then
        umount "$ROOT_MNT/boot/efi" 2>/dev/null || true
        ESP_BAGLANDI=0
    fi
    if [ "$ROOT_BIZ_BAGLADIK" = "1" ]; then
        umount "$ROOT_MNT" 2>/dev/null || true
        ROOT_BIZ_BAGLADIK=0
    fi
    if [ "$YEDEK_BAGLANDI" = "1" ]; then
        umount "$YEDEK_MNT" 2>/dev/null || true
        YEDEK_BAGLANDI=0
    fi
}
trap temizlik EXIT

# ------------------------------------------------------------------------------
# ORTAM VE HEDEF KÖK BÖLÜM YARDIMCILARI
# ------------------------------------------------------------------------------
canli_mod() {
    grep -qw 'boot=live' /proc/cmdline 2>/dev/null && return 0
    [ -d /run/live/medium ] && return 0
    [ -d /lib/live/mount/medium ] && return 0
    [ -d /usr/lib/live/mount/medium ] && return 0
    return 1
}

firmware_tipi() {
    if [ -d /sys/firmware/efi ]; then
        echo "uefi"
    else
        echo "bios"
    fi
}

ext_bolumler() {
    lsblk -rpno PATH,TYPE,FSTYPE,MOUNTPOINT 2>/dev/null |
        awk '$2 == "part" && $3 ~ /^(ext2|ext3|ext4|btrfs|xfs)$/ && $4 !~ /^(\/run\/live|\/lib\/live|\/usr\/lib\/live)/ { print $1 }'
}

koku_bul() {
    local bolum
    mkdir -p "$PROBE_MNT" 2>/dev/null || return 1
    for bolum in $(ext_bolumler); do
        findmnt -rn -S "$bolum" >/dev/null 2>&1 && continue
        if mount -o ro "$bolum" "$PROBE_MNT" 2>/dev/null; then
            if [ -f "$PROBE_MNT/etc/os-release" ] && [ -d "$PROBE_MNT/usr" ]; then
                umount "$PROBE_MNT" 2>/dev/null || true
                echo "$bolum"
                return 0
            fi
            umount "$PROBE_MNT" 2>/dev/null || true
        fi
    done
    return 1
}

kok_coz() {
    if ! canli_mod; then
        ROOT_PART=""
        return 0
    fi
    ROOT_PART="${KOK_OVERRIDE:-${MELES_KURTARMA_KOK:-$(koku_bul || true)}}"
    [ -n "$ROOT_PART" ] || return 1
    [ -b "$ROOT_PART" ] || return 1
    return 0
}

# Canlı ortamda kurulu sistemin kök bölümünü ROOT_MNT'ye bağlar.
# Kurulu sistemden çalışırken HEDEF_KOK boş kalır (doğrudan / kullanılır).
hedef_bul() {
    if ! canli_mod; then
        HEDEF_KOK=""
        return 0
    fi
    kok_coz || return 1
    mkdir -p "$ROOT_MNT" 2>/dev/null || return 1
    if ! findmnt -rn -M "$ROOT_MNT" >/dev/null 2>&1; then
        mount "$ROOT_PART" "$ROOT_MNT" >/dev/null 2>&1 || return 1
        ROOT_BIZ_BAGLADIK=1
    fi
    HEDEF_KOK="$ROOT_MNT"
    return 0
}

kok_yolu() {
    printf '%s%s' "$HEDEF_KOK" "$1"
}

chroot_bagla() {
    [ -n "$HEDEF_KOK" ] || return 0
    mount --rbind /dev "$ROOT_MNT/dev" 2>/dev/null || true
    mount --make-rslave "$ROOT_MNT/dev" 2>/dev/null || true
    mount -t proc proc "$ROOT_MNT/proc" 2>/dev/null || true
    mount -t sysfs sysfs "$ROOT_MNT/sys" 2>/dev/null || true
    mount -t devpts devpts "$ROOT_MNT/dev/pts" 2>/dev/null || true
    mount --rbind /run "$ROOT_MNT/run" 2>/dev/null || true
    mount --make-rslave "$ROOT_MNT/run" 2>/dev/null || true
    if [ -f /etc/resolv.conf ] && [ -d "$ROOT_MNT/etc" ] && [ ! -L "$ROOT_MNT/etc/resolv.conf" ]; then
        cp /etc/resolv.conf "$ROOT_MNT/etc/resolv.conf" 2>/dev/null || true
    fi
    BIND_KURULDU=1
}

esp_bagla() {
    [ -n "$HEDEF_KOK" ] || return 0
    [ -d /sys/firmware/efi ] || return 0
    mkdir -p "$HEDEF_KOK/boot/efi" 2>/dev/null || true
    findmnt -rn -M "$HEDEF_KOK/boot/efi" >/dev/null 2>&1 && return 0
    local esp
    esp=$(awk '$2 == "/boot/efi" { print $1; exit }' "$HEDEF_KOK/etc/fstab" 2>/dev/null || true)
    if [ -n "$esp" ] && mount "$esp" "$HEDEF_KOK/boot/efi" 2>/dev/null; then
        ESP_BAGLANDI=1
    fi
}

hedefte_calistir() {
    local komut="$1"
    if [ -n "$HEDEF_KOK" ]; then
        chroot "$HEDEF_KOK" /bin/bash -c "export PATH=/usr/sbin:/usr/bin:/sbin:/bin; $komut"
    else
        /bin/bash -c "export PATH=/usr/sbin:/usr/bin:/sbin:/bin; $komut"
    fi
}

# ------------------------------------------------------------------------------
# AYARLAR
# ------------------------------------------------------------------------------
CONF_GRAFIK=1
CONF_OTOMATIK=1
CONF_TANILAMA=1
CONF_MESAJ="$VARSAYILAN_MESAJ"

conf_ayarlari_oku() {
    local dosya="$1" satir k v
    CONF_GRAFIK=1
    CONF_OTOMATIK=1
    CONF_TANILAMA=1
    CONF_MESAJ="$VARSAYILAN_MESAJ"
    [ -f "$dosya" ] || return 0
    while IFS= read -r satir || [ -n "$satir" ]; do
        case "$satir" in
            ''|'#'*) continue ;;
        esac
        k=${satir%%=*}
        v=${satir#*=}
        case "$k" in
            grafik)
                if [ "$v" = "0" ] || [ "$v" = "1" ]; then CONF_GRAFIK="$v"; fi
                ;;
            otomatik_yonlendirme)
                if [ "$v" = "0" ] || [ "$v" = "1" ]; then CONF_OTOMATIK="$v"; fi
                ;;
            tanilama_kaydet)
                if [ "$v" = "0" ] || [ "$v" = "1" ]; then CONF_TANILAMA="$v"; fi
                ;;
            hata_mesaji)
                [ -n "$v" ] && CONF_MESAJ="$v"
                ;;
        esac
    done < "$dosya"
}

cmd_ayar_oku() {
    local canli=0 kaynak="yerel" hedef="" yol="$LOCAL_CONF" grub_hedef=1
    if canli_mod; then
        canli=1
        kaynak="canli"
        grub_hedef=0
        if hedef_bul; then
            hedef="$HEDEF_KOK"
            yol="$HEDEF_KOK/etc/meles-kurtarma.conf"
            kaynak="kurulu"
            grub_hedef=1
        fi
    fi
    conf_ayarlari_oku "$yol"
    printf 'grafik=%s\n' "$CONF_GRAFIK"
    printf 'otomatik_yonlendirme=%s\n' "$CONF_OTOMATIK"
    printf 'tanilama_kaydet=%s\n' "$CONF_TANILAMA"
    printf 'hata_mesaji=%s\n' "$CONF_MESAJ"
    printf 'canli=%s\n' "$canli"
    printf 'kok_bolum=%s\n' "${ROOT_PART:-}"
    printf 'hedef=%s\n' "$hedef"
    printf 'ayar_yolu=%s\n' "$yol"
    printf 'kaynak=%s\n' "$kaynak"
    printf 'grub_hedef=%s\n' "$grub_hedef"
    printf 'firmware=%s\n' "$(firmware_tipi)"
}

cmd_ayar_yaz() {
    local yol
    if canli_mod; then
        if hedef_bul; then
            yol="$HEDEF_KOK/etc/meles-kurtarma.conf"
        else
            yol="$LOCAL_CONF"
            echo "UYARI: Kurulu sistem kök bölümü bulunamadı; ayarlar yalnızca bu canlı oturumda geçerli olacak." >&2
        fi
    else
        yol="$LOCAL_CONF"
    fi

    conf_ayarlari_oku "$yol"
    local kv k v
    for kv in "$@"; do
        k=${kv%%=*}
        v=${kv#*=}
        if [ "$kv" = "$k" ] || [ -z "$k" ]; then
            echo "HATA: Geçersiz ayar biçimi: $kv" >&2
            exit 2
        fi
        v=$(printf '%s' "$v" | tr -d '\r\n')
        case "$k" in
            grafik|otomatik_yonlendirme|tanilama_kaydet)
                if [ "$v" != "0" ] && [ "$v" != "1" ]; then
                    echo "HATA: $k için 0 veya 1 gerekli." >&2
                    exit 2
                fi
                ;;
            hata_mesaji)
                [ -n "$v" ] || v="$VARSAYILAN_MESAJ"
                if [ "${#v}" -gt 180 ]; then
                    v="${v:0:180}"
                fi
                ;;
            *)
                echo "HATA: Bilinmeyen ayar: $k" >&2
                exit 2
                ;;
        esac
        case "$k" in
            grafik) CONF_GRAFIK="$v" ;;
            otomatik_yonlendirme) CONF_OTOMATIK="$v" ;;
            tanilama_kaydet) CONF_TANILAMA="$v" ;;
            hata_mesaji) CONF_MESAJ="$v" ;;
        esac
    done

    mkdir -p "$(dirname "$yol")" 2>/dev/null || {
        echo "HATA: Ayar klasörü oluşturulamadı: $(dirname "$yol")" >&2
        exit 1
    }
    local tmp
    tmp=$(mktemp "$(dirname "$yol")/.meles-kurtarma.conf.XXXXXX" 2>/dev/null) || {
        echo "HATA: Geçici ayar dosyası oluşturulamadı." >&2
        exit 1
    }
    {
        echo "# Meles Ayarlar ve Kurtarma Menüsü ayarları"
        echo "grafik=$CONF_GRAFIK"
        echo "otomatik_yonlendirme=$CONF_OTOMATIK"
        echo "tanilama_kaydet=$CONF_TANILAMA"
        echo "hata_mesaji=$CONF_MESAJ"
    } > "$tmp" || {
        rm -f "$tmp"
        echo "HATA: Ayarlar yazılamadı: $yol" >&2
        exit 1
    }
    chmod 0644 "$tmp" 2>/dev/null || true
    mv -f "$tmp" "$yol" || {
        rm -f "$tmp"
        echo "HATA: Ayarlar kaydedilemedi: $yol" >&2
        exit 1
    }
    echo "Ayarlar kaydedildi: $yol"
    kaydet "Kurtarma ayarları güncellendi: $yol"
}

# ------------------------------------------------------------------------------
# DİSK BİLGİLERİ
# ------------------------------------------------------------------------------
cmd_disk_json() {
    lsblk -J -b -o NAME,PATH,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINT 2>/dev/null ||
        printf '{"blockdevices":[]}\n'
}

cmd_disk_listele() {
    echo "== Diskler ve bölümler (lsblk) =="
    lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINT,UUID 2>/dev/null || true
    echo
    echo "== Bölüm kimlikleri (blkid) =="
    blkid 2>/dev/null || true
    echo
    echo "== Bağlı dosya sistemleri =="
    df -hT 2>/dev/null || true
    echo
    echo "== Disk bölüm tablosu =="
    fdisk -l 2>/dev/null || true
}

# ------------------------------------------------------------------------------
# HATA TESPİTİ
# ------------------------------------------------------------------------------
cmd_hata_tespit() {
    mkdir -p "$(dirname "$TANILAMA_RAPORU")" 2>/dev/null || true
    local rapor="$TANILAMA_RAPORU"
    local kritik=0 uyari=0
    local satir

    # Ayrıntılı ham rapor her zaman dosyaya kaydedilir.
    {
        echo "MELES AYARLAR VE KURTARMA MENÜSÜ - TANILAMA RAPORU - $(date '+%Y-%m-%d %H:%M:%S')"
        echo "Çekirdek komut satırı: $(cat /proc/cmdline 2>/dev/null || true)"
        echo "Önyükleme modu: $(firmware_tipi)"
        echo
        echo "=== Başarısız systemd servisleri ==="
        systemctl --failed --no-pager 2>&1 || true
        echo
        echo "=== Çekirdek hata mesajları ==="
        dmesg -T 2>/dev/null |
            grep -iE 'error|fail|corrupt|I/O error|ata[0-9].*(failed|error)|panic|segfault|oom|out of memory|lockup|stall' |
            tail -n 60 || true
        echo
        echo "=== Journal (err) ==="
        journalctl -p err -b --no-pager 2>&1 | tail -n 60 || true
        echo
        echo "=== Disk sağlığı (SMART) ==="
        if command -v smartctl >/dev/null 2>&1; then
            local disk
            for disk in $(lsblk -dno PATH 2>/dev/null); do
                echo "-- $disk"
                timeout 8 smartctl -H "$disk" 2>/dev/null |
                    grep -iE 'SMART overall|result|PASSED|FAILED' || true
            done
        else
            echo "smartmontools kurulu değil."
        fi
        echo
        echo "=== Dosya sistemi kontrolü (salt okunur) ==="
        local part
        for part in $(ext_bolumler); do
            if ! findmnt -rn -S "$part" >/dev/null 2>&1; then
                echo "-- $part"
                e2fsck -n "$part" 2>&1 | tail -n 10 || true
            fi
        done
    } > "$rapor" 2>&1 || true

    echo "== Meles Ayarlar ve Kurtarma Menüsü - Hata Tespiti =="
    echo "[BİLGİ] Ayrıntılı tanılama raporu: $rapor"
    echo

    # 1) Başarısız systemd servisleri
    local failed
    failed=$(systemctl --failed --no-legend --plain 2>/dev/null || true)
    if [ -n "$failed" ]; then
        while IFS= read -r satir; do
            [ -n "$satir" ] || continue
            echo "[KRİTİK] Başarısız systemd servisi: $satir"
            kritik=$((kritik + 1))
        done <<< "$failed"
    else
        echo "[BİLGİ] Başarısız systemd servisi bulunmadı."
    fi

    # 2) Çekirdek hata mesajları
    local kernel_lines
    kernel_lines=$(dmesg -T 2>/dev/null |
        grep -iE 'error|fail|corrupt|I/O error|ata[0-9].*(failed|error)|panic|segfault|oom|out of memory|lockup|stall' |
        tail -n 20 || true)
    if [ -n "$kernel_lines" ]; then
        local ksay=0
        while IFS= read -r satir; do
            [ -n "$satir" ] || continue
            case "$satir" in
                *[Pp]anic*|*"Out of memory"*|*"out of memory"*|*oom-kill*|*"Killed process"*|*"I/O error"*|*corrupt*|*segfault*|*lockup*|*stall*|*"Hardware Error"*)
                    echo "[KRİTİK] Çekirdek: $satir"
                    kritik=$((kritik + 1))
                    ;;
                *)
                    echo "[UYARI] Çekirdek: $satir"
                    uyari=$((uyari + 1))
                    ;;
            esac
            ksay=$((ksay + 1))
            [ "$ksay" -ge 12 ] && break
        done <<< "$kernel_lines"
    else
        echo "[BİLGİ] Çekirdek hata mesajı bulunmadı."
    fi

    # 3) Sistem günlüğü hata kayıtları
    local journal_lines
    journal_lines=$(journalctl -p err..emerg -b --no-pager -n 20 2>/dev/null |
        grep -v '^-- ' | tail -n 10 || true)
    if [ -n "$journal_lines" ]; then
        local jsay=0
        while IFS= read -r satir; do
            [ -n "$satir" ] || continue
            case "$satir" in
                *Failed*|*failed*|*fatal*|*Fatal*|*panic*|*Panic*|*oom*|*OOM*)
                    echo "[KRİTİK] Günlük: $satir"
                    kritik=$((kritik + 1))
                    ;;
                *)
                    echo "[UYARI] Günlük: $satir"
                    uyari=$((uyari + 1))
                    ;;
            esac
            jsay=$((jsay + 1))
            [ "$jsay" -ge 8 ] && break
        done <<< "$journal_lines"
    else
        echo "[BİLGİ] Bu açılışa ait journal hata kaydı bulunmadı."
    fi

    # 4) Disk sağlığı (SMART)
    if command -v smartctl >/dev/null 2>&1; then
        local disk sonuc
        for disk in $(lsblk -dno PATH 2>/dev/null); do
            sonuc=$(timeout 8 smartctl -H "$disk" 2>/dev/null |
                grep -iE 'SMART overall-health|result|PASSED|FAILED' | tail -n 1 || true)
            if printf '%s' "$sonuc" | grep -qi 'FAILED'; then
                echo "[KRİTİK] Disk sağlığı ($disk): $sonuc"
                kritik=$((kritik + 1))
            elif printf '%s' "$sonuc" | grep -qiE 'PASSED|OK'; then
                echo "[BİLGİ] Disk sağlığı ($disk): $sonuc"
            elif [ -n "$sonuc" ]; then
                echo "[UYARI] Disk sağlığı ($disk): $sonuc"
                uyari=$((uyari + 1))
            else
                echo "[BİLGİ] Disk sağlığı ($disk): SMART bilgisi alınamadı."
            fi
        done
    else
        echo "[BİLGİ] smartmontools kurulu değil; SMART denetimi atlandı."
    fi

    # 5) Dosya sistemi kontrolü (salt okunur)
    local fs_say=0 part fs_out fs_rc
    for part in $(ext_bolumler); do
        if ! findmnt -rn -S "$part" >/dev/null 2>&1; then
            fs_say=$((fs_say + 1))
            fs_out=$(e2fsck -n "$part" 2>&1)
            fs_rc=$?
            if [ "$fs_rc" -eq 0 ]; then
                echo "[BİLGİ] Dosya sistemi $part: temiz."
            elif [ "$fs_rc" -le 1 ]; then
                echo "[UYARI] Dosya sistemi $part: onarım veya denetim önerilir (e2fsck kodu $fs_rc)."
                uyari=$((uyari + 1))
            else
                echo "[KRİTİK] Dosya sistemi $part: hata bulundu (e2fsck kodu $fs_rc)."
                kritik=$((kritik + 1))
            fi
        fi
    done
    if [ "$fs_say" -eq 0 ]; then
        echo "[BİLGİ] Denetlenecek bağlı olmayan ext bölümü bulunmadı."
    fi

    echo
    if [ "$kritik" -gt 0 ]; then
        echo "[KRİTİK] Tanılama tamamlandı: $kritik kritik, $uyari uyarı bulundu. 'Onar' ile onarım çalıştırılabilir."
    elif [ "$uyari" -gt 0 ]; then
        echo "[UYARI] Tanılama tamamlandı: $uyari uyarı bulundu. 'Onar' ile onarım çalıştırılabilir."
    else
        echo "[BİLGİ] Tanılama tamamlandı: hata veya uyarı bulunmadı."
    fi
    kaydet "Hata tespiti çalıştırıldı: $rapor (kritik=$kritik uyari=$uyari)"
}
# ------------------------------------------------------------------------------
# GRUB / ÖNYÜKLEME AYARLARI
# ------------------------------------------------------------------------------
recovery_betik_hazirla() {
    local grubd
    grubd="$(kok_yolu /etc/grub.d)"
    mkdir -p "$grubd" 2>/dev/null || true
    # Güncel menü adı ve panic=10/panic_print=0x3f içeren girdiyi her zaman yaz;
    # eski sürümden kalan 40_meles_recovery dosyası güncellenmeden bırakılmaz.
    cat > "$grubd/40_meles_recovery" << 'GRUBREC_EOF'
#!/bin/sh
set -e
[ -d /boot ] || exit 0
kernel=$(ls -1 /boot/vmlinuz-* 2>/dev/null | sort -V | tail -n 1)
[ -n "$kernel" ] || exit 0
kver=${kernel#/boot/vmlinuz-}
root_uuid=""
if command -v findmnt >/dev/null 2>&1; then
    root_dev=$(findmnt -n -o SOURCE / 2>/dev/null || true)
    if [ -n "$root_dev" ]; then
        root_uuid=$(blkid -s UUID -o value "$root_dev" 2>/dev/null || true)
    fi
fi
if [ -z "$root_uuid" ] && [ -f /etc/fstab ]; then
    root_uuid=$(awk '$2 == "/" { print $1 }' /etc/fstab |
        sed -n 's/^UUID=//p' | head -n 1)
fi
[ -n "$root_uuid" ] || exit 0
cat << EOF
menuentry 'Meles Ayarlar ve Kurtarma Menüsü' --class meles --class gnu-linux {
    load_video
    insmod gzio
    insmod part_gpt
    insmod ext2
    search --no-floppy --fs-uuid --set=root $root_uuid
    linux /boot/vmlinuz-$kver root=UUID=$root_uuid ro quiet splash loglevel=3 panic=10 panic_print=0x3f meles_mode=recovery systemd.unit=multi-user.target systemd.mask=getty@tty1.service
    initrd /boot/initrd.img-$kver
}
EOF
GRUBREC_EOF
    chmod 0755 "$grubd/40_meles_recovery" 2>/dev/null || true
}

grub_guncelle_calistir() {
    hedefte_calistir 'if command -v update-grub >/dev/null 2>&1; then update-grub; else grub-mkconfig -o /boot/grub/grub.cfg; fi'
}

grub_ayarla() {
    local dosya="$1" anahtar="$2" deger="$3" tmp
    tmp=$(mktemp "${dosya}.XXXXXX" 2>/dev/null) || return 1
    awk -v k="$anahtar" -v v="$deger" '
        BEGIN { done=0 }
        index($0, k"=") == 1 { print k "=\"" v "\""; done=1; next }
        { print }
        END { if (!done) print k "=\"" v "\"" }
    ' "$dosya" > "$tmp" || { rm -f "$tmp"; return 1; }
    mv -f "$tmp" "$dosya"
}

cmd_grub_oku() {
    local grub_hedef=0 canli=0 hedef="" kok=""
    if canli_mod; then
        canli=1
        if hedef_bul; then
            grub_hedef=1
            hedef="$HEDEF_KOK"
            kok="$ROOT_PART"
        fi
    else
        grub_hedef=1
    fi
    printf 'grub_hedef=%s\n' "$grub_hedef"
    printf 'canli=%s\n' "$canli"
    printf 'kok_bolum=%s\n' "$kok"
    printf 'hedef=%s\n' "$hedef"
    printf 'firmware=%s\n' "$(firmware_tipi)"
    printf 'grub_surum=%s\n' "$(grub-install --version 2>/dev/null | head -n1 || true)"

    local dosya="$HEDEF_KOK/etc/default/grub"
    if [ "$grub_hedef" = "1" ] && [ -f "$dosya" ]; then
        printf 'grub_dosyasi_var=1\n'
        (
            # shellcheck disable=SC1090
            . "$dosya" >/dev/null 2>&1 || true
            printf 'GRUB_DEFAULT=%s\n' "${GRUB_DEFAULT:-0}"
            printf 'GRUB_TIMEOUT=%s\n' "${GRUB_TIMEOUT:-5}"
            printf 'GRUB_TIMEOUT_STYLE=%s\n' "${GRUB_TIMEOUT_STYLE:-menu}"
            printf 'GRUB_CMDLINE_LINUX_DEFAULT=%s\n' "${GRUB_CMDLINE_LINUX_DEFAULT:-}"
            printf 'GRUB_DISTRIBUTOR=%s\n' "${GRUB_DISTRIBUTOR:-}"
        )
    else
        printf 'grub_dosyasi_var=0\n'
        printf 'GRUB_DEFAULT=0\n'
        printf 'GRUB_TIMEOUT=5\n'
        printf 'GRUB_TIMEOUT_STYLE=menu\n'
        printf 'GRUB_CMDLINE_LINUX_DEFAULT=\n'
        printf 'GRUB_DISTRIBUTOR=\n'
    fi

    local rec=0
    if [ "$grub_hedef" = "1" ]; then
        if [ -x "$(kok_yolu /etc/grub.d/40_meles_recovery)" ] ||
            grep -qE 'Meles .*Kurtarma' "$(kok_yolu /boot/grub/grub.cfg)" 2>/dev/null; then
            rec=1
        fi
    fi
    printf 'recovery_girdi=%s\n' "$rec"
}

cmd_grub_menu() {
    if canli_mod && ! hedef_bul; then
        echo "HATA: Kurulu sistem kök bölümü bulunamadı; GRUB menüsü okunamadı." >&2
        exit 3
    fi
    local dosya
    dosya="$(kok_yolu /boot/grub/grub.cfg)"
    [ -f "$dosya" ] || exit 0
    awk '
        BEGIN { n = 0 }
        /^menuentry[[:space:]]/ {
            line = $0
            if (match(line, /\047[^\047]*\047/)) {
                title = substr(line, RSTART + 1, RLENGTH - 2)
            } else if (match(line, /"[^"]*"/)) {
                title = substr(line, RSTART + 1, RLENGTH - 2)
            } else {
                next
            }
            printf "%d\t%s\n", n, title
            n++
        }
    ' "$dosya"
}

cmd_grub_yaz() {
    local timeout="10" default="0" style="menu" cmdline=""
    local arg
    for arg in "$@"; do
        case "$arg" in
            --timeout=*) timeout="${arg#*=}" ;;
            --default=*) default="${arg#*=}" ;;
            --style=*) style="${arg#*=}" ;;
            --cmdline=*) cmdline="${arg#*=}" ;;
            *) echo "UYARI: Bilinmeyen argüman: $arg" >&2 ;;
        esac
    done

    if ! [[ "$timeout" =~ ^[0-9]{1,3}$ ]] || [ "$timeout" -gt 300 ]; then
        echo "HATA: Menü bekleme süresi 0-300 arasında bir sayı olmalı." >&2
        exit 2
    fi
    case "$style" in
        menu|countdown|hidden) ;;
        *) echo "HATA: Geçersiz bekleme modu: $style (menu, countdown veya hidden)." >&2; exit 2 ;;
    esac
    if [ -z "$default" ] || [ "${#default}" -gt 120 ]; then
        echo "HATA: Varsayılan açılış girdisi boş olamaz ve 120 karakteri geçemez." >&2
        exit 2
    fi
    case "$default" in
        *'$'*|*'`'*|*'\'*|*'"'*|*$'\n'*|*$'\r'*)
            echo "HATA: Varsayılan açılış girdisinde geçersiz karakter var." >&2
            exit 2
            ;;
    esac
    if [ "${#cmdline}" -gt 400 ]; then
        echo "HATA: Çekirdek komut satırı 400 karakteri geçemez." >&2
        exit 2
    fi
    if [ -n "$cmdline" ] && ! printf '%s' "$cmdline" | grep -Eq '^[A-Za-z0-9 _=.,:/@+-]+$'; then
        echo "HATA: Çekirdek komut satırında yalnızca harf, rakam, boşluk ve _ = . , : / @ + - karakterleri kullanılabilir." >&2
        exit 2
    fi
    # Kernel panic sonrası 10 saniyede yeniden başlayıp BSOD/kurtarma akışını tetikle.
    case " $cmdline " in
        *" panic="*) ;;
        *) cmdline="${cmdline:+$cmdline }panic=10" ;;
    esac
    if [ "${#cmdline}" -gt 400 ]; then
        echo "HATA: Çekirdek komut satırı 400 karakteri geçemez." >&2
        exit 2
    fi

    if canli_mod && ! hedef_bul; then
        echo "HATA: Kurulu sistem kök bölümü bulunamadı; GRUB ayarları değiştirilemedi." >&2
        exit 3
    fi

    local dosya
    dosya="$(kok_yolu /etc/default/grub)"
    mkdir -p "$(dirname "$dosya")" 2>/dev/null || true
    if [ ! -f "$dosya" ]; then
        {
            echo "# Meles OS GRUB ayarları"
            echo 'GRUB_DEFAULT="0"'
            echo 'GRUB_DISTRIBUTOR="Meles OS"'
            echo 'GRUB_THEME="/usr/share/grub/themes/meles/theme.txt"'
            echo 'GRUB_TIMEOUT="5"'
            echo 'GRUB_TIMEOUT_STYLE=menu'
            echo 'GRUB_GFXMODE=auto'
            echo 'GRUB_GFXPAYLOAD_LINUX=keep'
            echo 'GRUB_CMDLINE_LINUX_DEFAULT="quiet splash panic=10"'
            echo 'GRUB_CMDLINE_LINUX=""'
        } > "$dosya" || {
            echo "HATA: /etc/default/grub oluşturulamadı." >&2
            exit 4
        }
    fi

    grub_ayarla "$dosya" "GRUB_TIMEOUT" "$timeout" || { echo "HATA: GRUB_TIMEOUT yazılamadı." >&2; exit 4; }
    grub_ayarla "$dosya" "GRUB_DEFAULT" "$default" || { echo "HATA: GRUB_DEFAULT yazılamadı." >&2; exit 4; }
    grub_ayarla "$dosya" "GRUB_TIMEOUT_STYLE" "$style" || { echo "HATA: GRUB_TIMEOUT_STYLE yazılamadı." >&2; exit 4; }
    grub_ayarla "$dosya" "GRUB_CMDLINE_LINUX_DEFAULT" "$cmdline" || { echo "HATA: GRUB_CMDLINE_LINUX_DEFAULT yazılamadı." >&2; exit 4; }

    recovery_betik_hazirla
    if [ -n "$HEDEF_KOK" ]; then
        chroot_bagla
    fi
    echo "GRUB ayarları kaydedildi. Yapılandırma güncelleniyor..."
    if grub_guncelle_calistir; then
        echo "GRUB yapılandırması güncellendi."
        kaydet "GRUB ayarları güncellendi: timeout=$timeout default=$default style=$style"
    else
        echo "HATA: GRUB yapılandırması güncellenemedi (update-grub başarısız)." >&2
        exit 5
    fi
}

cmd_grub_guncelle() {
    if canli_mod && ! hedef_bul; then
        echo "HATA: Kurulu sistem kök bölümü bulunamadı." >&2
        exit 3
    fi
    recovery_betik_hazirla
    if [ -n "$HEDEF_KOK" ]; then
        chroot_bagla
    fi
    echo "GRUB yapılandırması yenileniyor..."
    if grub_guncelle_calistir; then
        echo "GRUB yapılandırması yenilendi."
        kaydet "GRUB yapılandırması yenilendi"
    else
        echo "HATA: update-grub başarısız oldu." >&2
        exit 5
    fi
}

cmd_grub_onar() {
    if canli_mod && ! hedef_bul; then
        echo "HATA: Kurulu sistem kök bölümü bulunamadı." >&2
        exit 3
    fi
    recovery_betik_hazirla
    if [ -n "$HEDEF_KOK" ]; then
        esp_bagla
        chroot_bagla
    fi
    echo "Önyükleyici (GRUB) yeniden kuruluyor..."
    local kur_kod='if [ -d /sys/firmware/efi ]; then
    if command -v grub-install >/dev/null 2>&1; then
        grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=Meles --recheck ||
        grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=Meles --recheck --removable
    else
        echo "[UYARI] grub-install bulunamadı."; exit 1
    fi
else
    root_src=$(findmnt -n -o SOURCE / 2>/dev/null || true)
    disk=$(lsblk -no PKNAME "$root_src" 2>/dev/null | head -n1)
    if [ -z "$disk" ]; then
        echo "[UYARI] Kök disk belirlenemedi; BIOS GRUB kurulamadı."; exit 1
    fi
    case "$disk" in /dev/*) ;; *) disk="/dev/$disk" ;; esac
    if command -v grub-install >/dev/null 2>&1; then
        grub-install --target=i386-pc --recheck "$disk"
    else
        echo "[UYARI] grub-install bulunamadı."; exit 1
    fi
fi'
    local rc=0
    hedefte_calistir "$kur_kod" || rc=$?
    if [ "$rc" -ne 0 ]; then
        echo "UYARI: grub-install hatalarla tamamlandı (çıkış $rc); yapılandırma yine de yenileniyor."
    else
        echo "GRUB önyükleyici kurulumu tamamlandı."
    fi
    if grub_guncelle_calistir; then
        echo "GRUB yapılandırması güncellendi."
    else
        echo "UYARI: update-grub başarısız oldu." >&2
        exit 5
    fi
    kaydet "Önyükleyici (GRUB) onarıldı (grub-install rc=$rc)"
}

cmd_sonraki_kurtarma() {
    if canli_mod && ! hedef_bul; then
        echo "HATA: Kurulu sistem kök bölümü bulunamadı; sonraki açılış için kurtarma menüsü ayarlanamadı." >&2
        exit 3
    fi
    local grubcfg baslik envfile
    grubcfg="$(kok_yolu /boot/grub/grub.cfg)"
    baslik=$(grep -E '^menuentry ' "$grubcfg" 2>/dev/null | grep -i 'Kurtarma' | head -n1 |
        sed -E "s/^menuentry ['\"]([^'\"]+)['\"].*/\1/")
    if [ -z "$baslik" ]; then
        recovery_betik_hazirla
        if [ -n "$HEDEF_KOK" ]; then
            chroot_bagla
        fi
        grub_guncelle_calistir >/dev/null 2>&1 || true
        baslik=$(grep -E '^menuentry ' "$grubcfg" 2>/dev/null | grep -i 'Kurtarma' | head -n1 |
            sed -E "s/^menuentry ['\"]([^'\"]+)['\"].*/\1/")
    fi
    if [ -z "$baslik" ]; then
        echo "HATA: GRUB menüsünde kurtarma girdisi bulunamadı. Önce GRUB yapılandırmasını yenileyin." >&2
        exit 4
    fi
    if ! command -v grub-editenv >/dev/null 2>&1; then
        echo "HATA: grub-editenv bulunamadı." >&2
        exit 5
    fi
    envfile="$(kok_yolu /boot/grub/grubenv)"
    if [ ! -f "$envfile" ]; then
        mkdir -p "$(dirname "$envfile")" 2>/dev/null || true
        grub-editenv "$envfile" create >/dev/null 2>&1 || true
    fi
    if [ ! -f "$envfile" ]; then
        echo "HATA: GRUB ortam dosyası bulunamadı veya oluşturulamadı: $envfile" >&2
        exit 5
    fi
    if ! grub-editenv "$envfile" set next_entry="$baslik" >/dev/null 2>&1; then
        echo "HATA: GRUB next_entry ayarlanamadı." >&2
        exit 5
    fi
    if grub-editenv "$envfile" list 2>/dev/null | grep -qF "next_entry=$baslik"; then
        echo "Sonraki açılışta kurtarma menüsü seçildi: $baslik"
    else
        echo "HATA: GRUB next_entry doğrulanamadı." >&2
        exit 5
    fi

    local wants
    wants="$(kok_yolu /etc/systemd/system/multi-user.target.wants)"
    mkdir -p "$wants" 2>/dev/null || true
    ln -sfn ../meles-recovery.service "$wants/meles-recovery.service" 2>/dev/null || true
    kaydet "Sonraki açılış için kurtarma menüsü seçildi: $baslik"
}

# ------------------------------------------------------------------------------
# SİSTEM ONARIMI
# ------------------------------------------------------------------------------
cmd_sistem_onar() {
    local fsck=0 paket=1 initramfs=1 grub=1 bootloader=1 arg
    for arg in "$@"; do
        case "$arg" in
            --kok=*) KOK_OVERRIDE="${arg#*=}" ;;
            --fsck=*) fsck="${arg#*=}" ;;
            --paket=*) paket="${arg#*=}" ;;
            --initramfs=*) initramfs="${arg#*=}" ;;
            --grub=*) grub="${arg#*=}" ;;
            --bootloader=*) bootloader="${arg#*=}" ;;
            *) echo "UYARI: Bilinmeyen argüman: $arg" >&2 ;;
        esac
    done
    for arg in "$fsck" "$paket" "$initramfs" "$grub" "$bootloader"; do
        case "$arg" in 0|1) ;; *) echo "HATA: Onarım seçenekleri 0 veya 1 olmalı." >&2; exit 2 ;; esac
    done

    if canli_mod; then
        kok_coz || {
            echo "HATA: Kurulu sistem kök bölümü bulunamadı veya seçilen bölüm geçersiz: ${ROOT_PART:-yok}" >&2
            exit 3
        }
        echo "Hedef kök bölüm: $ROOT_PART"
        if [ "$fsck" = "1" ]; then
            local fst
            fst=$(blkid -s TYPE -o value "$ROOT_PART" 2>/dev/null || true)
            if [[ "$fst" =~ ^ext[234]$ ]]; then
                echo
                echo "== Dosya sistemi kontrolü (e2fsck) =="
                local frc=0
                e2fsck -f -y "$ROOT_PART" || frc=$?
                if [ "$frc" -eq 0 ]; then
                    echo "[TAMAM] Dosya sistemi kontrolü tamamlandı."
                else
                    echo "[UYARI] e2fsck hatalarla bitti (çıkış $frc); onarım adımlarına devam ediliyor."
                fi
            else
                echo "[BILGI] $ROOT_PART bölümü ${fst:-bilinmeyen}; e2fsck yalnızca ext2/3/4 için çalıştırılır."
            fi
        fi
        hedef_bul || {
            echo "HATA: Kök bölüm bağlanamadı: $ROOT_PART" >&2
            exit 3
        }
        chroot_bagla
        esp_bagla
    else
        if [ "$fsck" = "1" ]; then
            echo "[BILGI] Yerel sistem çalışırken kök dosya sistemi e2fsck ile kontrol edilemez; bu adım atlandı."
        fi
    fi

    if [ "$paket" = "1" ]; then
        echo
        echo "== [1/4] Paket yapılandırması ve bağımlılık onarımı =="
        if hedefte_calistir 'export DEBIAN_FRONTEND=noninteractive
dpkg --configure -a || echo "[UYARI] dpkg --configure -a hatalarla bitti."
apt-get -o Acquire::http::Timeout=15 -o Acquire::Retries=1 update || echo "[UYARI] Depo güncellemesi başarısız oldu (ağ bağlantısı olmayabilir)."
apt-get -f install -y || echo "[UYARI] Bağımlılık onarımı hatalarla bitti."'; then
            echo "[TAMAM] Paket onarımı adımı çalıştırıldı."
        else
            echo "[UYARI] Paket onarımı adımı hatalarla bitti."
        fi
    fi

    if [ "$initramfs" = "1" ]; then
        echo
        echo "== [2/4] initramfs yenileniyor =="
        if hedefte_calistir 'update-initramfs -u -k all'; then
            echo "[TAMAM] initramfs yenilendi."
        else
            echo "[UYARI] initramfs yenilenemedi."
        fi
    fi

    if [ "$grub" = "1" ]; then
        echo
        echo "== [3/4] GRUB yapılandırması yenileniyor =="
        recovery_betik_hazirla
        if grub_guncelle_calistir; then
            echo "[TAMAM] GRUB yapılandırması yenilendi."
        else
            echo "[UYARI] update-grub hatalarla bitti."
        fi
    fi

    if [ "$bootloader" = "1" ]; then
        echo
        echo "== [4/4] Önyükleyici (GRUB) yeniden kuruluyor =="
        local kur_kod='if [ -d /sys/firmware/efi ]; then
    if command -v grub-install >/dev/null 2>&1; then
        grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=Meles --recheck ||
        grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=Meles --recheck --removable
    else
        echo "[UYARI] grub-install bulunamadı."; exit 1
    fi
else
    root_src=$(findmnt -n -o SOURCE / 2>/dev/null || true)
    disk=$(lsblk -no PKNAME "$root_src" 2>/dev/null | head -n1)
    if [ -z "$disk" ]; then
        echo "[UYARI] Kök disk belirlenemedi; BIOS GRUB kurulamadı."; exit 1
    fi
    case "$disk" in /dev/*) ;; *) disk="/dev/$disk" ;; esac
    if command -v grub-install >/dev/null 2>&1; then
        grub-install --target=i386-pc --recheck "$disk"
    else
        echo "[UYARI] grub-install bulunamadı."; exit 1
    fi
fi'
        if hedefte_calistir "$kur_kod"; then
            echo "[TAMAM] Önyükleyici kurulumu tamamlandı."
        else
            echo "[UYARI] Önyükleyici kurulumu hatalarla bitti."
        fi
        if grub_guncelle_calistir; then
            echo "[TAMAM] GRUB yapılandırması son kez yenilendi."
        else
            echo "[UYARI] Son update-grub hatalarla bitti."
        fi
    fi

    echo
    echo "[MELES] Onarım işlemi tamamlandı."
    kaydet "Sistem onarımı tamamlandı: paket=$paket initramfs=$initramfs grub=$grub bootloader=$bootloader"
}

# ------------------------------------------------------------------------------
# VERİ YEDEKLEME
# ------------------------------------------------------------------------------
cmd_veri_yedekle() {
    local hedef="/mnt/meles-yedek" arg
    for arg in "$@"; do
        case "$arg" in
            --hedef=*) hedef="${arg#*=}" ;;
            --kok=*) KOK_OVERRIDE="${arg#*=}" ;;
            *) echo "UYARI: Bilinmeyen argüman: $arg" >&2 ;;
        esac
    done
    [ -n "$hedef" ] || hedef="/mnt/meles-yedek"
    if [[ "$hedef" == /dev/* ]] && [ ! -b "$hedef" ]; then
        echo "HATA: Hedef bölüm cihazı bulunamadı: $hedef" >&2
        exit 5
    fi

    local kaynak=""
    if canli_mod; then
        if hedef_bul; then
            kaynak="$HEDEF_KOK/home"
            echo "Kurulu sistem kök bölümü: $ROOT_PART"
        else
            kaynak="/home"
            echo "[BILGI] Kurulu sistem kök bölümü bulunamadı; canlı oturumun /home dizini yedeklenecek."
        fi
    else
        kaynak="/home"
    fi

    if [ ! -d "$kaynak" ]; then
        echo "HATA: Yedeklenecek /home dizini bulunamadı: $kaynak" >&2
        exit 4
    fi
    echo "Yedeklenecek kaynak: $kaynak"

    local hedef_dizin=""
    YEDEK_BAGLANDI=0
    if [ -b "$hedef" ]; then
        mkdir -p "$YEDEK_MNT" 2>/dev/null || {
            echo "HATA: Yedek bağlama noktası oluşturulamadı: $YEDEK_MNT" >&2
            exit 5
        }
        if ! mount "$hedef" "$YEDEK_MNT" 2>/dev/null; then
            echo "HATA: Hedef bölüm bağlanamadı: $hedef" >&2
            exit 5
        fi
        YEDEK_BAGLANDI=1
        hedef_dizin="$YEDEK_MNT"
    else
        mkdir -p "$hedef" 2>/dev/null || {
            echo "HATA: Hedef klasör oluşturulamadı: $hedef" >&2
            exit 5
        }
        hedef_dizin="$hedef"
    fi

    local zaman yedek_dizin
    zaman=$(date '+%Y%m%d-%H%M%S')
    yedek_dizin="$hedef_dizin/meles-yedek-$zaman"
    if ! mkdir -p "$yedek_dizin" 2>/dev/null; then
        echo "HATA: Yedek klasörü oluşturulamadı: $yedek_dizin" >&2
        exit 5
    fi
    echo "Yedek hedefi: $yedek_dizin"
    echo

    local rc=0
    if command -v rsync >/dev/null 2>&1; then
        local fst="" opts=(-aHAX)
        if [ -b "$hedef" ]; then
            fst=$(blkid -s TYPE -o value "$hedef" 2>/dev/null || true)
        else
            fst=$(stat -f -c %T "$hedef_dizin" 2>/dev/null || true)
        fi
        case "$fst" in
            vfat|msdos|exfat|ntfs|fuseblk|msdosfs|FAT*|NTFS*)
                opts=(-rtD --no-perms --no-owner --no-group --modify-window=2)
                echo "[BILGI] Hedef dosya sistemi ($fst) için uyumluluk seçenekleri kullanılıyor."
                ;;
        esac
        echo "Yedekleme başlıyor (rsync)..."
        rsync "${opts[@]}" --info=progress2 --no-inc-recursive \
            --exclude='.cache/' \
            --exclude='.local/share/Trash/' \
            "$kaynak/" "$yedek_dizin/home/" || rc=$?
        if [ "$rc" -eq 24 ]; then
            echo "[UYARI] Bazı kaynak dosyaları kopyalama sırasında değişti (rsync kodu 24); yedek büyük ölçüde tamamlandı."
            rc=0
        fi
    else
        echo "rsync bulunamadı; tar arşivi oluşturuluyor..."
        tar -cpf "$yedek_dizin/home.tar" -C "$kaynak" . || rc=$?
    fi

    if [ "$YEDEK_BAGLANDI" = "1" ]; then
        sync
        umount "$YEDEK_MNT" 2>/dev/null || true
        YEDEK_BAGLANDI=0
    fi

    if [ "$rc" -ne 0 ]; then
        echo "HATA: Yedekleme hatalarla tamamlandı (çıkış $rc). Yedek klasörü: $yedek_dizin" >&2
        exit 6
    fi
    echo
    echo "Yedekleme tamamlandı: $yedek_dizin"
    kaydet "Kullanıcı verileri yedeklendi: $yedek_dizin"
}

# ------------------------------------------------------------------------------
# OTURUM İŞLEMLERİ
# ------------------------------------------------------------------------------
cmd_yeniden_baslat() {
    echo "Sistem yeniden başlatılıyor..."
    # Kurtarma menüsünden bilinçli yeniden başlatma/kapatma: sonraki açılışta
    # gereksiz BSOD tetiklenmemesi için oturum işaretini temizle.
    rm -f /var/lib/meles-kurtarma/acik-oturum 2>/dev/null || true
    sync
    temizlik
    trap - EXIT
    sleep 1
    systemctl reboot
}

cmd_kapat() {
    echo "Sistem kapatılıyor..."
    # Kurtarma menüsünden bilinçli yeniden başlatma/kapatma: sonraki açılışta
    # gereksiz BSOD tetiklenmemesi için oturum işaretini temizle.
    rm -f /var/lib/meles-kurtarma/acik-oturum 2>/dev/null || true
    sync
    temizlik
    trap - EXIT
    sleep 1
    systemctl poweroff
}

cmd_normal_acilis() {
    echo "Normal grafik açılışa geçiliyor..."
    sync
    temizlik
    trap - EXIT
    systemctl isolate graphical.target
}

cmd_kurtarmayi_tamamla() {
    echo "Kurtarma tamamlanıyor; bağlı birimler kaldırılıyor ve sistem yeniden başlatılıyor..."
    # Kurtarma tamamlandı: sonraki açılışta eski hata işaretiyle tekrar BSOD
    # gösterilmemesi için açık oturum işaretini temizle.
    rm -f /var/lib/meles-kurtarma/acik-oturum 2>/dev/null || true
    sync
    temizlik
    trap - EXIT
    sleep 1
    systemctl reboot
}

# ------------------------------------------------------------------------------
# KÖK YETKİLİ TERMİNAL
# Görsel menüdeki Terminal kartı bu komutu çağırabilir; xterm varsa doğrudan
# renkli kök kabuğu açar, yoksa kurulu diğer terminallere, o da yoksa açık hata
# mesajına düşer.
# ------------------------------------------------------------------------------
cmd_terminal() {
    local term
    for term in xterm xfce4-terminal lxterminal qterminal konsole gnome-terminal; do
        command -v "$term" >/dev/null 2>&1 || continue
        case "$term" in
            xterm)
                exec xterm -fa 'DejaVu Sans Mono' -fs 11 \
                    -bg '#140a26' -fg '#eadfff' -geometry 120x36+60+40 \
                    -title 'Meles Kurtarma Terminali' -e /bin/bash -l
                ;;
            xfce4-terminal)
                exec xfce4-terminal --title='Meles Kurtarma Terminali' \
                    --command='/bin/bash -l'
                ;;
            konsole)
                exec konsole --title 'Meles Kurtarma Terminali' -e /bin/bash -l
                ;;
            gnome-terminal)
                exec gnome-terminal --title='Meles Kurtarma Terminali' \
                    -- /bin/bash -l
                ;;
            *)
                exec "$term" -e /bin/bash -l
                ;;
        esac
    done
    echo "HATA: Terminal uygulaması bulunamadı. Metin menüsünde 'Root terminale geç' seçeneğini kullanın." >&2
    exit 1
}

# ------------------------------------------------------------------------------
# KOMUT DAĞITICI
# ------------------------------------------------------------------------------
komut="${1:-}"
if [ "$#" -gt 0 ]; then
    shift
fi

case "$komut" in
    ayar-oku) cmd_ayar_oku ;;
    ayar-yaz) cmd_ayar_yaz "$@" ;;
    disk-json) cmd_disk_json ;;
    disk-listele) cmd_disk_listele ;;
    hata-tespit) cmd_hata_tespit ;;
    sistem-onar) cmd_sistem_onar "$@" ;;
    veri-yedekle) cmd_veri_yedekle "$@" ;;
    grub-oku) cmd_grub_oku ;;
    grub-menu) cmd_grub_menu ;;
    grub-yaz) cmd_grub_yaz "$@" ;;
    grub-guncelle) cmd_grub_guncelle ;;
    grub-onar) cmd_grub_onar ;;
    sonraki-kurtarma) cmd_sonraki_kurtarma ;;
    yeniden-baslat) cmd_yeniden_baslat ;;
    kapat) cmd_kapat ;;
    normal-acilis) cmd_normal_acilis ;;
    kurtarmayi-tamamla) cmd_kurtarmayi_tamamla ;;
    terminal) cmd_terminal ;;
    *)
        echo "Kullanım: $0 {ayar-oku|ayar-yaz|disk-json|disk-listele|hata-tespit|sistem-onar|veri-yedekle|grub-oku|grub-menu|grub-yaz|grub-guncelle|grub-onar|sonraki-kurtarma|yeniden-baslat|kapat|normal-acilis|kurtarmayi-tamamla|terminal}" >&2
        exit 64
        ;;
esac
