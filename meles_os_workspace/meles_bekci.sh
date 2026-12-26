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

# Durum Bayrakları (Spam engelleme kilidi)
ONCEKI_SARJ_DURUMU=""
UYARI_20_VERILDI=0
UYARI_10_VERILDI=0
RAM_UYARI_VERILDI=0
GUNCELLEME_SAYISI=-1
DONGU=0
RAM_ASIM=0
CPU_ASIM=0
SON_TETIK=0
SON_KERNEL_HATASI="$(kernel_hatasi_son || true)"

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
    # 3. RAM / CPU AŞIRI YÜK İZLEME (BSOD TETİKLEYİCİ)
    # --------------------------------------------------------------------------
    if [ $((SIMDI - SON_TETIK)) -ge 60 ]; then
        RAM_ORAN=$(awk '/MemTotal:/ {total=$2} /MemAvailable:/ {available=$2} END {if (total > 0) printf "%.0f", (total-available)/total*100}' /proc/meminfo 2>/dev/null)
        RAM_MB=$(awk '/MemAvailable:/ {printf "%.0f", $2/1024}' /proc/meminfo 2>/dev/null)
        RAM_PSI=$(psi_oku /proc/pressure/memory full avg10)
        CPU_SAY=$(nproc 2>/dev/null || grep -c '^processor' /proc/cpuinfo 2>/dev/null || echo 1)
        YUK=$(awk '{print $1}' /proc/loadavg 2>/dev/null)
        CPU_ORAN=$(awk -v y="${YUK:-0}" -v c="${CPU_SAY:-1}" 'BEGIN { if (c > 0) printf "%.0f", (y / c) * 100; else print 0 }')
        CPU_PSI=$(psi_oku /proc/pressure/cpu some avg60)

        if [ "${RAM_ORAN:-0}" -ge 85 ] && [ "$RAM_UYARI_VERILDI" -eq 0 ] && [ "${RAM_ORAN:-0}" -lt 94 ]; then
            bildir "Yüksek Bellek Kullanımı" "RAM kullanımı %$RAM_ORAN seviyesinde. Önbelleği temizleyebilirsiniz." "dialog-warning" "normal"
            RAM_UYARI_VERILDI=1
        elif [ "${RAM_ORAN:-0}" -lt 75 ]; then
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
