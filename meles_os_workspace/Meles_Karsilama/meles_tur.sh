#!/bin/bash
# ==============================================================================
# MELES OS: İNTERAKTİF SİSTEM TURU (MELES TOUR)
# Öncelik: Modern PyQt5 Tur Arayüzü | Yedek: Saf Bash + YAD/GTK3
# ==============================================================================

export GTK_THEME="${GTK_THEME:-Adwaita:dark}"
# shc ile ELF'e derlenmiş betiklerde BASH_SOURCE güvenilir olmayabilir.
_meles_bul_dizin() {
    local hedef="$1" aday src="${BASH_SOURCE[0]:-}"
    if [ -n "$src" ] && [ -f "$src" ]; then
        aday="$(cd "$(dirname "$src")" && pwd)"
        [ -f "$aday/$hedef" ] && { printf '%s\n' "$aday"; return 0; }
    fi
    if [ -n "${0:-}" ] && [ -f "$0" ]; then
        aday="$(cd "$(dirname "$0")" && pwd)"
        [ -f "$aday/$hedef" ] && { printf '%s\n' "$aday"; return 0; }
    fi
    for aday in "/usr/local/share/meles_karsilama" "$HOME/.local/share/meles_karsilama"; do
        [ -f "$aday/$hedef" ] && { printf '%s\n' "$aday"; return 0; }
    done
    if [ -n "$src" ] && [ -f "$src" ]; then
        (cd "$(dirname "$src")" && pwd)
    elif [ -n "${0:-}" ] && [ -f "$0" ]; then
        (cd "$(dirname "$0")" && pwd)
    else
        printf '%s\n' "/usr/local/share/meles_karsilama"
    fi
}
SCRIPT_DIR="$(_meles_bul_dizin "meles_tur_ui.py")"
BELGELER_DIR="$SCRIPT_DIR/belgeler"

if python3 -c "import PyQt5" >/dev/null 2>&1 && [ -f "$SCRIPT_DIR/meles_tur_ui.py" ]; then
    exec python3 "$SCRIPT_DIR/meles_tur_ui.py" "$@"
fi

LOGO_ARG=()
for aday in "/usr/share/icons/meleslogo.png" "$SCRIPT_DIR/../meleslogo.png"; do
    if [ -f "$aday" ]; then
        LOGO_ARG=(--window-icon="$aday" --image="$aday")
        break
    fi
done

ADIM=1
TOPLAM_ADIM=6

while true; do
    case $ADIM in
        1)
            BASLIK="1. Masaüstü ve Görev Çubuğu (Panel)"
            ICERIK="<span font='14' weight='bold' color='#f1f5f9'><b>MELES OS TURU (1/6) — Masaüstü</b></span>\n\n<span font='11' weight='bold' color='#38bdf8'>Masaüstü ve Kolay Erişim:</span>\n\n• Ekranın altındaki görev çubuğundan açık uygulamalarınızı yönetin.\n• Sol alt köşedeki <b>M</b> logosuna veya <b>Süper (Win)</b> tuşuna basarak başlat menüsünü açın.\n• Sağ alt köşede ağ, ses, pil ve bildirim kontrollerini bulabilirsiniz."
            BUTONLAR=(--button="Paneli Özelleştir:3" --button="İleri:0" --button="Turu Kapat:1")
            ;;
        2)
            BASLIK="2. Meles Merkez ve Uygulamalar"
            ICERIK="<span font='14' weight='bold' color='#f1f5f9'><b>MELES OS TURU (2/6) — Uygulamalar</b></span>\n\n<span font='11' weight='bold' color='#38bdf8'>Zengin Yazılım Ekosistemi:</span>\n\n• <b>Meles Merkez</b> tüm Meles uygulamalarını tek ekranda toplar.\n• <b>Paket ve Güncelleme Merkezi</b> ile APT ve Flathub üzerinden uygulama kurabilirsiniz.\n• Desteklenen <b>.exe / .msi</b> dosyalarını Meles Windows Köprüsü ile açabilirsiniz."
            BUTONLAR=(--button="Meles Merkez'i Aç:3" --button="Geri:2" --button="İleri:0" --button="Turu Kapat:1")
            ;;
        3)
            BASLIK="3. İnce Ayar ve Görsel Temalar"
            ICERIK="<span font='14' weight='bold' color='#f1f5f9'><b>MELES OS TURU (3/6) — Özelleştirme</b></span>\n\n<span font='11' weight='bold' color='#38bdf8'>Görünüm ve Kişiselleştirme:</span>\n\n• Titanium Dark, Obsidian Pure Black, Midnight Blue, Nord Slate ve Clean Light temaları.\n• Duvar kağıdı, yazı tipi, HiDPI ölçekleme ve Gece Işığı ayarları.\n• Güç profilleri ve dokunmatik yüzey (touchpad) kontrolleri."
            BUTONLAR=(--button="İnce Ayar'ı Aç:3" --button="Geri:2" --button="İleri:0" --button="Turu Kapat:1")
            ;;
        4)
            BASLIK="4. Donanım ve Sürücü Yönetimi"
            ICERIK="<span font='14' weight='bold' color='#f1f5f9'><b>MELES OS TURU (4/6) — Donanım &amp; Hız</b></span>\n\n<span font='11' weight='bold' color='#38bdf8'>Performans ve Bağlantılar:</span>\n\n• <b>Meles Kontrol Merkezi</b> ile ekran kartı sürücülerini ve kaynak kullanımını yönetin.\n• <b>Telefon Bağlantısı (GSConnect)</b> ile telefonunuzu kablosuz bağlayın."
            BUTONLAR=(--button="Kontrol Merkezini Aç:3" --button="Geri:2" --button="İleri:0" --button="Turu Kapat:1")
            ;;
        5)
            BASLIK="5. Yedekleme ve Sistem Onarımı"
            ICERIK="<span font='14' weight='bold' color='#f1f5f9'><b>MELES OS TURU (5/6) — Güvenlik &amp; Bakım</b></span>\n\n<span font='11' weight='bold' color='#38bdf8'>Tam Kontrol ve Güvenlik:</span>\n\n• <b>Timeshift</b> ile tek tıkla geri yükleme noktaları oluşturun.\n• <b>Meles Sistem Onarımı</b> ile paket ve GRUB sorunlarını kolayca çözün."
            BUTONLAR=(--button="Bakım Araçlarını Aç:3" --button="Geri:2" --button="İleri:0" --button="Turu Kapat:1")
            ;;
        6)
            BASLIK="6. Kısayollar ve Rehber"
            ICERIK="<span font='14' weight='bold' color='#f1f5f9'><b>MELES OS TURU (6/6) — Keşfe Hazırsınız!</b></span>\n\n<span font='11' weight='bold' color='#38bdf8'>Temel Kısayollar:</span>\n\n• <b>Süper (Win)</b>: Başlat Menüsü  |  <b>Ctrl+Alt+T</b>: Terminal\n• <b>Print</b>: Ekran Alıntısı  |  <b>Alt+Tab</b>: Pencere Değiştir\n\nDetaylı kılavuz için aşağıdaki düğmeyi kullanabilirsiniz."
            BUTONLAR=(--button="Kılavuzu Aç:3" --button="Geri:2" --button="Turu Bitir:0")
            ;;
    esac

    yad --form \
        "${LOGO_ARG[@]}" \
        --title="Meles OS - $BASLIK" \
        --width=680 --height=440 --center \
        --text="$ICERIK\n" \
        "${BUTONLAR[@]}"

    SECIM=$?

    if [ $SECIM -eq 3 ]; then
        case $ADIM in
            1|3) [ -x "$SCRIPT_DIR/meles_ince_ayar.sh" ] && "$SCRIPT_DIR/meles_ince_ayar.sh" & ;;
            2) (python3 /usr/local/bin/meles_merkez.py 2>/dev/null || "$SCRIPT_DIR/meles_araclar.sh") & ;;
            4) (python3 /usr/local/bin/meles_glass_center.py 2>/dev/null || "$SCRIPT_DIR/meles_araclar.sh") & ;;
            5) "$SCRIPT_DIR/meles_araclar.sh" & ;;
            6) xdg-open "$BELGELER_DIR/Kılavuz.odt" 2>/dev/null & ;;
        esac
        continue
    elif [ $SECIM -eq 0 ]; then
        [ $ADIM -ge $TOPLAM_ADIM ] && break || ADIM=$((ADIM + 1))
    elif [ $SECIM -eq 2 ]; then
        [ $ADIM -gt 1 ] && ADIM=$((ADIM - 1))
    else
        break
    fi
done

exit 0
