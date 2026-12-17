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

gdm_config=/etc/gdm3/custom.conf
if [ -f "$gdm_config" ]; then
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
fi

# Masaüstünden debian-installer ikonlarını kaldır
rm -f "$install_home/Desktop/debian-installer-launcher.desktop"
rm -f "$install_home/Masaüstü/debian-installer-launcher.desktop"
rm -f "$install_home/Desktop/install-debian.desktop"
rm -f "$install_home/Masaüstü/install-debian.desktop"
rm -f /usr/share/applications/debian-installer-launcher.desktop

# Kurulumdan sonra Meles Kurulum Sihirbazı masaüstünden kalkar
rm -f "$install_home/Desktop/Meles_OS_Kurulum.desktop"
rm -f "$install_home/Masaüstü/Meles_OS_Kurulum.desktop"
rm -f /usr/share/applications/Meles_OS_Kurulum.desktop
rm -f /etc/skel/Desktop/Meles_OS_Kurulum.desktop
rm -f /etc/skel/Masaüstü/Meles_OS_Kurulum.desktop

# Karşılama ekranı her zaman açılacak, autostart dosyasını koru (kaldırma yok)
rm -f "$install_home/.config/autostart/meles-first-run.desktop"
rm -f /etc/xdg/autostart/meles-first-run.desktop
