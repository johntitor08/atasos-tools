#!/usr/bin/env bash
# atasos-105: GERCEKTEN salt-okunur teshis - kirli kapanis incelemesi.
#   ONEMLI: 'mount -o ro,noload' diske YAZABILIR (kirli ext4'te 'orphan cleanup on readonly fs' bitmap'leri gunluk oynatilmadan
#   degistirir; 28 Kas'ta p4/p5 bitmap bozulmasinin sebebi buydu). Bu betik bolumu once SALT-OKUNUR loop aygiti yapar
#   (losetup -r): cekirdek o aygita HICBIR SEY yazamaz, orphan temizligini de atlar. Sonra loop aygiti ro,noload baglanir.
#   - p4/p5 dosya sistemi durumu (needs_recovery / orphan / hata sayisi)
#   - p4 kalici gunlugu: her acilisin cekirdegi, baslangic/bitis, nasil bittigi (duzgun kapanis mi, ani kesilme mi)
#   - 28 Kas 01:04 oturumunun (kirli kapanan) son satirlari; 30 Kas aksami acilisin WARP durumu
#   cikti: ~/atasos-kapanis-teshis.txt
# Kullanim (Konsole'da): sudo bash ~/atasos-105-kapanis-guvenli-oku.sh
set -uo pipefail
export LC_ALL=C
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0"; exit 1; }
exec 9>/run/atasos-betik.lock
flock -n 9 || { echo "  Baska bir atasOS betigi calisiyor. Hicbir sey yapilmadi."; exit 1; }
P4=/dev/nvme0n1p4; P5=/dev/nvme0n1p5; U=${SUDO_USER:-eren}; OUT=$(getent passwd "$U" | cut -d: -f6)/atasos-kapanis-teshis.txt
[ "$(blkid -s LABEL -o value $P4)" = atasos-kurulu ] || { echo "HATA: $P4 etiketi atasos-kurulu degil"; exit 1; }
for d in $P4 $P5; do grep -q "^$d " /proc/mounts && { echo "  $d bagli; once ayir. Hicbir sey yapilmadi."; exit 1; }; done
L4=$(losetup -r -f --show $P4) || { echo "HATA: p4 icin salt-okunur loop olusturulamadi"; exit 1; }
M=/mnt/atasos-p4-guvenli; mkdir -p $M
temizle(){ cd /; mountpoint -q $M && umount $M; losetup -d $L4 2>/dev/null; }
trap temizle EXIT
[ "$(blockdev --getro $L4)" = 1 ] || { echo "HATA: $L4 salt-okunur degil; durduruldu"; exit 1; }
mount -o ro,noload $L4 $M || { echo "HATA: p4 (loop) baglanamadi"; exit 1; }
J=$M/var/log/journal
{
echo "########## atasos-105  $(date '+%F %T')  (p4 -> $L4, blockdev --getro=1) ##########"
for d in $P4 $P5; do
    echo "== $d ($(blkid -s LABEL -o value $d))"
    dumpe2fs -h $d 2>/dev/null | grep -E '^(Filesystem state|Filesystem features|FS Error count|Last mount time|Last write time|Last mounted on)' | sed 's/^/  /'
    dumpe2fs -h $d 2>/dev/null | grep -q 'needs_recovery' && echo "  >>> needs_recovery: KIRLI (temiz ayrilmamis)" || echo "  needs_recovery yok (temiz ayrilmis)"
done
echo; echo "== p4 gunlugu: tum acilislar (cekirdek, bitis bicimi)"
journalctl -D $J --list-boots --no-pager 2>/dev/null | sed 's/^/  /'
for b in $(journalctl -D $J --list-boots --no-pager 2>/dev/null | awk 'NR>1{print $1}'); do
    k=$(journalctl -D $J -b $b --no-pager 2>/dev/null | grep -m1 -o 'Linux version [^ ]*' | cut -d' ' -f3)
    son=$(journalctl -D $J -b $b --no-pager -o short-iso 2>/dev/null | tail -n 1 | cut -c1-140)
    kap=$(journalctl -D $J -b $b --no-pager 2>/dev/null | grep -cE 'systemd-shutdown\[1\]|Reached target (System Reboot|System Power Off|Power-Off)|Journal stopped')
    echo "  acilis $b: $k | kapanis izi: $kap satir | son: $son"
done
echo; echo "== 28 Kas 01:04 oturumu (kirli kapanan): son 40 satir"
B=$(journalctl -D $J --list-boots --no-pager 2>/dev/null | awk '/2026-11-28 01:0/{print $1; exit}')
[ -n "$B" ] && journalctl -D $J -b $B --no-pager -o short-iso 2>/dev/null | tail -n 40 | cut -c1-200 | sed 's/^/  /' || echo "  bulunamadi"
echo; echo "== 30 Kas aksami (22:5x-23:0x) acilis: cekirdek + WARP durumu"
B2=$(journalctl -D $J --list-boots --no-pager 2>/dev/null | awk '/2026-11-30 2[23]:/{print $1}' | tail -1)
if [ -n "$B2" ]; then
    journalctl -D $J -b $B2 --no-pager 2>/dev/null | grep -m1 -o 'Linux version [^ ]*' | sed 's/^/  /'
    journalctl -D $J -b $B2 --no-pager -o short-iso 2>/dev/null | grep 'warp-svc' | grep -E 'StatusChanged\((Connected|Disconnected)|Connection startup error|fwmark' | grep -v DEBUG | tail -n 8 | cut -c1-200 | sed 's/^/  /'
else echo "  30 Kas aksami atasOS acilisi gunlukte YOK"; fi
} 2>&1 | tee "$OUT"
chown "$U": "$OUT" 2>/dev/null; echo "cikti: $OUT"
