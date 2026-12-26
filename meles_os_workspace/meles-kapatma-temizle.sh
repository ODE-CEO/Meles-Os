#!/bin/bash
# ==============================================================================
# MELES AYARLAR VE KURTARMA MENÜSÜ - TEMİZ KAPANMA İŞARETİ
# meles-bekci.service durdurulurken (normal kapanma/yeniden başlatma) çalışır.
# Beklenmeyen kapanma veya kernel panic sonrası bu işaret silinmez; sonraki
# açılışta meles-hata-denetle.sh bunu algılayıp BSOD ekranını açar.
# ==============================================================================
rm -f /var/lib/meles-kurtarma/acik-oturum 2>/dev/null || true
exit 0
