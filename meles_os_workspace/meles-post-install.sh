#!/bin/sh
set -eu

install_user=$(getent passwd | awk -F: \
    '$3 >= 1000 && $3 < 60000 && $6 ~ /^\/home\// { print $1; exit }')
if [ -z "$install_user" ]; then
    echo "Kurulan kullanıcı /home altında bulunamadı; otomatik oturum açma ayarlanmadı." >&2
    exit 0
fi
install_home=$(getent passwd "$install_user" | cut -d: -f6)
if [ -z "$install_home" ] || [ "$install_home" = "/" ]; then
    echo "Kurulan kullanıcının ana klasörü belirlenemedi." >&2
    exit 0
fi

# Kurulum sihirbazı otomatik girişi açıkça kapattıysa (AutomaticLoginEnable=false)
# bunu ezme; aksi halde Debian gdm3 birincil dosyası daemon.conf dahil güncelle.
if ! grep -qs '^AutomaticLoginEnable=false' /etc/gdm3/daemon.conf /etc/gdm3/custom.conf; then
    for gdm_config in /etc/gdm3/daemon.conf /etc/gdm3/custom.conf; do
        [ -f "$gdm_config" ] || continue
        temporary_config=$(mktemp "${gdm_config}.XXXXXX")
        if awk -v user="$install_user" '
            /^\[daemon\]$/ {
                print
                print "AutomaticLoginEnable=true"
                print "AutomaticLogin=" user
                found=1
                next
            }
            /^AutomaticLoginEnable=/ || /^AutomaticLogin=/ { next }
            { print }
            END {
                if (!found) {
                    print "[daemon]"
                    print "AutomaticLoginEnable=true"
                    print "AutomaticLogin=" user
                }
            }
        ' "$gdm_config" > "$temporary_config"; then
            chmod 0644 "$temporary_config"
            mv "$temporary_config" "$gdm_config" || rm -f "$temporary_config"
        else
            rm -f "$temporary_config"
        fi
    done
fi

# Masaüstünden debian-installer ikonlarını kaldır
rm -f "$install_home/Desktop/debian-installer-launcher.desktop"
rm -f "$install_home/Masaüstü/debian-installer-launcher.desktop"
rm -f "$install_home/Desktop/install-debian.desktop"
rm -f "$install_home/Masaüstü/install-debian.desktop"
rm -f /usr/share/applications/debian-installer-launcher.desktop

# Kurulumdan sonra Meles Kurulum Sihirbazı masaüstünden kalkar; diğer
# uygulama kısayolları Meles Merkez içinden açılır.
for dir in "$install_home/Desktop" "$install_home/Masaüstü" /etc/skel/Desktop /etc/skel/Masaüstü; do
    rm -f "$dir/Meles_OS_Kurulum.desktop" \
          "$dir/Meles_Yedekleme.desktop" \
          "$dir/Meles_Telefon_Baglantisi.desktop" \
          "$dir/Kisisel_Klasor.desktop"
done
rm -f /usr/share/applications/Meles_OS_Kurulum.desktop

# Karşılama ekranı ilk oturumda bir kez açılır; skel autostart girdisi korunur
# ve ilk çalıştırmadan sonra kullanıcı tarafından otomatik olarak kaldırılır.
rm -f "$install_home/.config/autostart/meles-first-run.desktop"
rm -f /etc/xdg/autostart/meles-first-run.desktop
