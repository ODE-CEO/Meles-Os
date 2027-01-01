#!/bin/bash
# ==============================================================================
# MELES OS: AKILLI BİLDİRİM, ÇÖKME VE KAYNAK BEKÇİSİ (SENTINEL DAEMON)
# Pil/RAM/güncelleme bildirimlerinin yanı sıra kernel panic, OOM ve aşırı
# RAM/CPU yükünü izler. Hata algılanınca mor-mavi BSOD ekranını tetikler ve
# Meles Ayarlar ve Kurtarma Menüsü'ne yönlendirir.
# ==============================================================================
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export LC_ALL=C.UTF-8

# Kurtarma ortamında çalışırken hata ekranını tekrar tetikleme.
if grep -qw 'meles_mode=recovery' /proc/cmdline 2>/dev/null; then
    exit 0
fi

TETIKLEYICI="/usr/local/sbin/meles-bsod-tetikle.sh"
[ -x "$TETIKLEYICI" ] || TETIKLEYICI="/usr/local/bin/meles-bsod-tetikle.sh"
KAYNAK_LOG="/var/log/meles-kurtarma.log"

# Bu oturum için açık oturum işareti bırak. Normal kapanmada systemd
# (meles-bekci.service ExecStop -> meles-kapatma-temizle.sh) bu işareti siler;
# beklenmeyen kapanma/panic sonrası işaret kalır ve sonraki açılışta
# meles-hata-denetle.sh mor-mavi BSOD ekranını tetikler.
mkdir -p /var/lib/meles-kurtarma 2>/dev/null || true
: > /var/lib/meles-kurtarma/acik-oturum 2>/dev/null || true

# Bildirim Gönderme Fonksiyonu: sistem servisi root olarak çalıştığı için
# masaüstü oturumunun kullanıcısına onun D-Bus/oturum ortamıyla iletilir.
bildirim_hedefi() {
    local d uid pid disp
    for d in /run/user/[0-9]*; do
        [ -S "$d/bus" ] || continue
        uid=${d##*/}
        disp=""
        for pid in $(pgrep -u "$uid" -x gnome-shell 2>/dev/null; \
                     pgrep -u "$uid" -x plasmashell 2>/dev/null; \
                     pgrep -u "$uid" -x xfce4-session 2>/dev/null; \
                     pgrep -u "$uid" -x fluxbox 2>/dev/null; \
                     pgrep -u "$uid" -x tint2 2>/dev/null; \
                     pgrep -u "$uid" -x xfdesktop 2>/dev/null; \
                     pgrep -u "$uid" -x Xorg 2>/dev/null; \
                     pgrep -u "$uid" -x Xwayland 2>/dev/null); do
            disp=$(tr '\0' '\n' < "/proc/$pid/environ" 2>/dev/null |
                sed -n 's/^DISPLAY=//p' | head -n 1)
            [ -n "$disp" ] && break
        done
        [ -n "$disp" ] || disp=":0"
        printf '%s\t%s\t%s\n' "$uid" "$d" "$disp"
        return 0
    done
    return 1
}

bildir() {
    local baslik="$1"
    local mesaj="$2"
    local ikon="$3"
    local aciliyet="${4:-normal}"
    local hedef uid d disp

    command -v notify-send >/dev/null 2>&1 || return 0
    if [ "${EUID:-$(id -u)}" -eq 0 ] && hedef="$(bildirim_hedefi 2>/dev/null)"; then
        IFS=$'\t' read -r uid d disp <<< "$hedef"
        if command -v runuser >/dev/null 2>&1; then
            if command -v timeout >/dev/null 2>&1; then
                timeout 3 runuser -u "#$uid" -- env \
                    XDG_RUNTIME_DIR="$d" \
                    DBUS_SESSION_BUS_ADDRESS="unix:path=$d/bus" \
                    DISPLAY="$disp" \
                    notify-send -u "$aciliyet" -i "$ikon" -a "Meles Sistemi" \
                    "$baslik" "$mesaj" >/dev/null 2>&1 || true
            else
                runuser -u "#$uid" -- env \
                    XDG_RUNTIME_DIR="$d" \
                    DBUS_SESSION_BUS_ADDRESS="unix:path=$d/bus" \
                    DISPLAY="$disp" \
                    notify-send -u "$aciliyet" -i "$ikon" -a "Meles Sistemi" \
                    "$baslik" "$mesaj" >/dev/null 2>&1 || true
            fi
        fi
        return 0
    fi
    if command -v timeout >/dev/null 2>&1; then
        timeout 3 notify-send -u "$aciliyet" -i "$ikon" -a "Meles Sistemi" "$baslik" "$mesaj" >/dev/null 2>&1 || true
    else
        notify-send -u "$aciliyet" -i "$ikon" -a "Meles Sistemi" "$baslik" "$mesaj" >/dev/null 2>&1 || true
    fi
}

buyuk_esit() {
    awk -v a="$1" -v b="$2" 'BEGIN { exit !((a + 0) >= (b + 0)) }'
}

psi_oku() {
    local dosya="$1" tur="$2" alan="$3"
    [ -r "$dosya" ] || return 0
    awk -v t="$tur" -v a="$alan" '
        $1 == t {
            for (i = 1; i <= NF; i++) {
                split($i, p, "=")
                if (p[1] == a) { print p[2]; exit }
            }
        }
    ' "$dosya" 2>/dev/null
}

kernel_hatasi_son() {
    local cikti=""
    if [ "${EUID:-$(id -u)}" -eq 0 ] && command -v dmesg >/dev/null 2>&1; then
        cikti=$(dmesg 2>/dev/null)
    elif command -v journalctl >/dev/null 2>&1; then
        cikti=$(journalctl -k -b --no-pager 2>/dev/null)
    fi
    printf '%s\n' "$cikti" |
        grep -iE 'Kernel panic|Oops:|BUG:|general protection|Out of memory: Killed process|oom-kill:|Killed process|hard LOCKUP|soft lockup' |
        tail -n 1 || true
}

tetikle() {
    local kod="$1" mesaj="$2" detay="$3"
    [ -x "$TETIKLEYICI" ] || return 0
    mkdir -p /var/log 2>/dev/null || true
    printf '[%s] Bekçi tetikledi: kod=%s detay=%s\n' \
        "$(date '+%Y-%m-%d %H:%M:%S')" "$kod" "$detay" >> "$KAYNAK_LOG" 2>/dev/null || true
    "$TETIKLEYICI" "--kod=$kod" "--mesaj=$mesaj" "--detay=$detay" \
        "--sure=${MELES_BEKCI_BSOD_SURESI:-10}" >> "$KAYNAK_LOG" 2>&1 || true
}

# Gercek anlik CPU kullanimi (/proc/stat iki ornek arasi fark).
CPU_PREV_TOTAL=""
CPU_PREV_IDLE=""
CPU_ANLIK_ORAN=""
cpu_anlik_guncelle() {
    [ -r /proc/stat ] || return 0
    local _cpu user nice system idle iowait irq softirq steal guest guest_nice
    read -r _cpu user nice system idle iowait irq softirq steal guest guest_nice < /proc/stat || return 0
    local total=$((user + nice + system + idle + iowait + irq + softirq + steal))
    local idle_all=$((idle + iowait))
    if [ -n "$CPU_PREV_TOTAL" ] && [ $((total - CPU_PREV_TOTAL)) -gt 0 ]; then
        local dt=$((total - CPU_PREV_TOTAL))
        local di=$((idle_all - CPU_PREV_IDLE))
        [ "$di" -lt 0 ] && di=0
        [ "$di" -gt "$dt" ] && di=$dt
        CPU_ANLIK_ORAN=$(( (dt - di) * 100 / dt ))
    fi
    CPU_PREV_TOTAL="$total"
    CPU_PREV_IDLE="$idle_all"
}

# En yuksek CPU sicakligini santigrat olarak dondurur (thermal_zone + hwmon).
sicaklik_oku() {
    local f v max="" c
    for f in /sys/class/thermal/thermal_zone*/temp /sys/class/hwmon/hwmon*/temp*_input; do
        [ -r "$f" ] || continue
        v=$(cat "$f" 2>/dev/null | tr -d '[:space:]')
        [[ "$v" =~ ^-?[0-9]+$ ]] || continue
        # Deger genellikle miliderecedir (85000); bazi suruculer dogrudan C verir.
        if [ "${v#-}" -gt 200 ]; then
            v=$((v / 1000))
        fi
        # Gecersiz/asiri degerleri (ornek -127 veya 0) yok say.
        [ "$v" -ge 1 ] && [ "$v" -le 150 ] || continue
        if [ -z "$max" ] || [ "$v" -gt "$max" ]; then max="$v"; fi
    done
    printf '%s' "$max"
}

# Durum Bayrakları (Spam engelleme kilidi)
ONCEKI_SARJ_DURUMU=""
UYARI_20_VERILDI=0
UYARI_10_VERILDI=0
RAM_UYARI_VERILDI=0
CPU_UYARI_VERILDI=0
SICAKLIK_UYARI_VERILDI=0
DISK_UYARI_SAYISI=0
declare -A DISK_UYARI_VERILDI=()
GUNCELLEME_SAYISI=-1
DONGU=0
RAM_ASIM=0
CPU_ASIM=0
SON_TETIK=0
SON_KERNEL_HATASI="$(kernel_hatasi_son || true)"

# Esik degerleri (ortam degiskeniyle ozellestirilebilir)
DISK_ESIK="${MELES_BEKCI_DISK_ESIK:-90}"
RAM_ESIK="${MELES_BEKCI_RAM_ESIK:-90}"
CPU_ESIK="${MELES_BEKCI_CPU_ESIK:-90}"
SICAKLIK_ESIK="${MELES_BEKCI_SICAKLIK_ESIK:-85}"

# Battery/RAM checks run every five seconds; package indexes are checked after
# ten minutes and then every six hours.
while true; do
    DONGU=$((DONGU + 1))
    SIMDI=$(date +%s)

    # --------------------------------------------------------------------------
    # 1. KERNEL PANIC / OOM İZLEME
    # --------------------------------------------------------------------------
    KERNEL_SIMDI="$(kernel_hatasi_son || true)"
    if [ -n "$KERNEL_SIMDI" ] && [ "$KERNEL_SIMDI" != "$SON_KERNEL_HATASI" ]; then
        SON_KERNEL_HATASI="$KERNEL_SIMDI"
        case "$KERNEL_SIMDI" in
            *"Out of memory"*|*oom-kill*|*"Killed process"*)
                tetikle "BELLEK_TUKENDI" "Bilgisayarınızda bir hata oluştu. Bellek tükendi (OOM)." "$KERNEL_SIMDI"
                ;;
            *)
                tetikle "KERNEL_PANIC" "Bilgisayarınızda bir hata oluştu. Çekirdek hatası (kernel panic) algılandı." "$KERNEL_SIMDI"
                ;;
        esac
        SON_TETIK=$(date +%s)
        RAM_ASIM=0
        CPU_ASIM=0
    fi

    # --------------------------------------------------------------------------
    # 2. PİL VE ŞARJ KONTROLÜ
    # --------------------------------------------------------------------------
    BAT_PATH=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -n 1)

    if [ -n "$BAT_PATH" ] && [ -d "$BAT_PATH" ]; then
        STATUS=$(cat "$BAT_PATH/status" 2>/dev/null)
        CAPACITY=$(cat "$BAT_PATH/capacity" 2>/dev/null)

        # Şarj Durum Değişimi Algılama
        if [ "$STATUS" != "$ONCEKI_SARJ_DURUMU" ] && [ -n "$ONCEKI_SARJ_DURUMU" ]; then
            if [ "$STATUS" == "Charging" ]; then
                bildir "Şarj Cihazı Bağlandı" "Pil doluyor (%$CAPACITY). Yüksek performans modu aktif edilebilir." "battery-charging" "normal"
                UYARI_20_VERILDI=0
                UYARI_10_VERILDI=0
            elif [ "$STATUS" == "Discharging" ]; then
                bildir "Güç Kablosu Çıkarıldı" "Sistem pilden çalışıyor (%$CAPACITY)." "battery-caution" "normal"
            fi
        fi
        ONCEKI_SARJ_DURUMU="$STATUS"

        # Pil Düşük Seviye Uyarıları
        if [ "$STATUS" == "Discharging" ] && [ -n "$CAPACITY" ] && [ "$CAPACITY" -eq "$CAPACITY" ] 2>/dev/null; then
            if [ "$CAPACITY" -le 10 ] && [ "$UYARI_10_VERILDI" -eq 0 ]; then
                bildir "KRİTİK PİL SEVİYESİ!" "Kalan Şarj: %$CAPACITY. Cihaz kapanabilir, şarja takın!" "battery-caution" "critical"
                UYARI_10_VERILDI=1
                UYARI_20_VERILDI=1
            elif [ "$CAPACITY" -le 20 ] && [ "$UYARI_20_VERILDI" -eq 0 ]; then
                bildir "Pil Azalıyor" "Kalan Şarj: %$CAPACITY. Güç tasarrufu önerilir." "battery-caution" "normal"
                UYARI_20_VERILDI=1
            elif [ "$CAPACITY" -gt 25 ]; then
                UYARI_20_VERILDI=0
                UYARI_10_VERILDI=0
            fi
        fi
    fi

    # --------------------------------------------------------------------------
    # 3. DİSK / RAM / CPU / SICAKLIK UYARILARI VE AŞIRI YÜK (BSOD) İZLEME
    # --------------------------------------------------------------------------
    # Anlik CPU kullanimini her dongude guncelle (uyari icin gercek oran).
    cpu_anlik_guncelle

    # 3a. Disk doluluk uyarilari: %90 ve uzeri bagli yerel diskler.
    if command -v df >/dev/null 2>&1; then
        while IFS='|' read -r D_MOUNT D_PCT; do
            [ -n "$D_MOUNT" ] || continue
            if [ "${D_PCT:-0}" -ge "$DISK_ESIK" ]; then
                if [ -z "${DISK_UYARI_VERILDI[$D_MOUNT]+x}" ]; then
                    DISK_UYARI_VERILDI["$D_MOUNT"]=1
                    DISK_UYARI_SAYISI=$((DISK_UYARI_SAYISI + 1))
                    bildir "Disk Alanı Doluyor" "$D_MOUNT bağlama noktasında disk kullanımı %$D_PCT seviyesine ulaştı. Gereksiz dosyaları temizleyin." "drive-harddisk" "normal"
                fi
            elif [ "${D_PCT:-0}" -lt $((DISK_ESIK - 5)) ]; then
                if [ -n "${DISK_UYARI_VERILDI[$D_MOUNT]+x}" ]; then
                    unset 'DISK_UYARI_VERILDI[$D_MOUNT]'
                    [ "$DISK_UYARI_SAYISI" -gt 0 ] && DISK_UYARI_SAYISI=$((DISK_UYARI_SAYISI - 1))
                fi
            fi
        done < <(df -P -l -x tmpfs -x devtmpfs -x squashfs -x iso9660 2>/dev/null |
            awk 'NR > 1 && $5 ~ /^[0-9]+%$/ { gsub(/%/, "", $5); print $6 "|" $5 }')
    fi

    # 3b. CPU sicaklik uyarisi: thermal_zone ve hwmon degerleri.
    SICAKLIK=$(sicaklik_oku)
    if [ -n "$SICAKLIK" ]; then
        if [ "$SICAKLIK" -ge "$SICAKLIK_ESIK" ]; then
            if [ "$SICAKLIK_UYARI_VERILDI" -eq 0 ]; then
                if [ "$SICAKLIK" -ge $((SICAKLIK_ESIK + 10)) ]; then
                    SICAKLIK_ACILIYET="critical"
                    SICAKLIK_BASLIK="KRİTİK CPU SICAKLIĞI!"
                else
                    SICAKLIK_ACILIYET="normal"
                    SICAKLIK_BASLIK="CPU Sıcaklığı Yükseldi"
                fi
                bildir "$SICAKLIK_BASLIK" "İşlemci sıcaklığı ${SICAKLIK}°C seviyesinde. Yoğun uygulamaları kapatın ve havalandırmayı kontrol edin." "dialog-warning" "$SICAKLIK_ACILIYET"
                SICAKLIK_UYARI_VERILDI=1
            fi
        elif [ "$SICAKLIK" -lt $((SICAKLIK_ESIK - 10)) ]; then
            SICAKLIK_UYARI_VERILDI=0
        fi
    fi

    # 3c. Anlik CPU kullanimi uyarisi (%90+) ve RAM uyarisi (%90+).
    if [ -n "${CPU_ANLIK_ORAN:-}" ] && [ "${CPU_ANLIK_ORAN:-0}" -ge "$CPU_ESIK" ]; then
        if [ "$CPU_UYARI_VERILDI" -eq 0 ]; then
            bildir "Yüksek İşlemci Kullanımı" "İşlemci kullanımı %$CPU_ANLIK_ORAN seviyesine ulaştı. Hangi uygulamanın yorduğunu kontrol edin." "dialog-warning" "normal"
            CPU_UYARI_VERILDI=1
        fi
    elif [ -n "${CPU_ANLIK_ORAN:-}" ] && [ "${CPU_ANLIK_ORAN:-0}" -lt $((CPU_ESIK - 15)) ]; then
        CPU_UYARI_VERILDI=0
    fi

    if [ $((SIMDI - SON_TETIK)) -ge 60 ]; then
        RAM_ORAN=$(awk '/MemTotal:/ {total=$2} /MemAvailable:/ {available=$2} END {if (total > 0) printf "%.0f", (total-available)/total*100}' /proc/meminfo 2>/dev/null)
        RAM_MB=$(awk '/MemAvailable:/ {printf "%.0f", $2/1024}' /proc/meminfo 2>/dev/null)
        RAM_PSI=$(psi_oku /proc/pressure/memory full avg10)
        CPU_SAY=$(nproc 2>/dev/null || grep -c '^processor' /proc/cpuinfo 2>/dev/null || echo 1)
        YUK=$(awk '{print $1}' /proc/loadavg 2>/dev/null)
        CPU_ORAN=$(awk -v y="${YUK:-0}" -v c="${CPU_SAY:-1}" 'BEGIN { if (c > 0) printf "%.0f", (y / c) * 100; else print 0 }')
        CPU_PSI=$(psi_oku /proc/pressure/cpu some avg60)

        if [ "${RAM_ORAN:-0}" -ge "$RAM_ESIK" ] && [ "$RAM_UYARI_VERILDI" -eq 0 ]; then
            bildir "Yüksek Bellek Kullanımı" "RAM kullanımı %$RAM_ORAN seviyesinde. Önbelleği temizleyebilir veya gereksiz uygulamaları kapatabilirsiniz." "dialog-warning" "normal"
            RAM_UYARI_VERILDI=1
        elif [ "${RAM_ORAN:-0}" -lt $((RAM_ESIK - 10)) ]; then
            RAM_UYARI_VERILDI=0
        fi

        if { [ "${RAM_ORAN:-0}" -ge 94 ] || buyuk_esit "${RAM_PSI:-0}" 35; } &&
           { [ "${RAM_MB:-999999}" -lt 768 ] || buyuk_esit "${RAM_PSI:-0}" 35; }; then
            RAM_ASIM=$((RAM_ASIM + 1))
        else
            RAM_ASIM=0
        fi

        if [ "${CPU_ORAN:-0}" -ge 200 ] && buyuk_esit "${CPU_PSI:-0}" 50; then
            CPU_ASIM=$((CPU_ASIM + 1))
        elif [ "${CPU_ORAN:-0}" -ge 300 ]; then
            CPU_ASIM=$((CPU_ASIM + 1))
        else
            CPU_ASIM=0
        fi

        if [ "$RAM_ASIM" -ge 3 ]; then
            DETAY="RAM kullanımı %${RAM_ORAN} (kullanılabilir ${RAM_MB} MB), bellek baskısı (PSI) avg10=${RAM_PSI:-0}. Aşırı bellek yükü algılandı; sistem kararlılığı risk altında."
            SON_TETIK=$SIMDI
            RAM_ASIM=0
            CPU_ASIM=0
            RAM_UYARI_VERILDI=1
            tetikle "BELLEK_BASKISI" "Bilgisayarınızda bir hata oluştu. Aşırı RAM kullanımı (bellek zorlanması) algılandı." "$DETAY"
        elif [ "$CPU_ASIM" -ge 12 ]; then
            DETAY="CPU yükü %${CPU_ORAN} (1 dk ortalama yük ${YUK}, ${CPU_SAY} çekirdek), CPU baskısı (PSI) avg60=${CPU_PSI:-0}. Aşırı işlemci yükü algılandı; sistem yanıt veremeyebilir."
            SON_TETIK=$SIMDI
            RAM_ASIM=0
            CPU_ASIM=0
            tetikle "ISLEMCI_YUKU" "Bilgisayarınızda bir hata oluştu. Aşırı CPU yükü (işlemci zorlanması) algılandı." "$DETAY"
        fi
    fi

    # --------------------------------------------------------------------------
    # 4. SESSİZ GÜNCELLEME KONTROLÜ
    # --------------------------------------------------------------------------
    if [ "$DONGU" -ge 120 ] && [ $(( (DONGU - 120) % 4320 )) -eq 0 ]; then
        APT_UPDATES=$(apt list --upgradable 2>/dev/null |
            awk 'NR > 1 && NF { count++ } END { print count + 0 }')
        if [ "${APT_UPDATES:-0}" -gt 0 ] && [ "${APT_UPDATES:-0}" -ne "$GUNCELLEME_SAYISI" ]; then
            bildir "Paket güncellemeleri hazır" "$APT_UPDATES paket güncellemesi bulundu. Güncelleme Merkezi'ni açın." "system-software-update" "normal"
        fi
        GUNCELLEME_SAYISI="${APT_UPDATES:-0}"
    fi

    sleep 5
done
