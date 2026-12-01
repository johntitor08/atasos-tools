#!/usr/bin/env bash
# atasos-107 hatasi duzeltmesi: "cp -a stage/. /" mevcut klasorlerin sahipligini stage'den (ata:ata) aldi.
# Etkilenen klasorler (stage agacinda olanlar): / /usr /usr/lib /usr/sbin /etc /etc/nftables /etc/nftables/osf
# ve /usr/share/atasos/warp-dosyalar.txt'deki tum dosyalar. Hepsi root:root yapilir; izinler (755/644) zaten dogru.
# Kullanim: sudo bash /home/ata/atasos-tools/scripts/2026-11-rebuild/atasos-108-warp-sahiplik-duzelt.sh
set -uo pipefail
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0"; exit 1; }
LISTE=/usr/share/atasos/warp-dosyalar.txt
[ -f $LISTE ] || { echo "HATA: $LISTE yok"; exit 1; }
chown root:root / /usr /usr/lib /usr/sbin /etc /etc/nftables /etc/nftables/osf
xargs -d '\n' chown -h root:root < $LISTE
chown root:root $LISTE /usr/share/atasos
echo "--- sonuc (hepsi root:root olmali):"
stat -c '  %U:%G %a %n' / /usr /usr/lib /usr/sbin /etc /etc/nftables /etc/nftables/osf
B=$(xargs -d '\n' stat -c '%U' < $LISTE | grep -vc '^root$')
echo "  listedeki root olmayan dosya: $B"
echo "--- / altinda baska ata:ata kalan sistem klasoru var mi (ilk seviye):"
find / /usr /etc -maxdepth 1 -mindepth 1 -user ata ! -path '/home*' ! -path '/mnt*' ! -path '/tmp*' ! -path '/run*' 2>/dev/null | sed 's/^/  /'
echo "  bitti"
