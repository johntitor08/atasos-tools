#!/usr/bin/env bash
# atasos-100: SALT-OKUNUR teshis. (1) p5'in (veri/kaynak, atasOS'ta /home) dosya sistemi durumu, (2) p4'teki (kurulu
#   atasOS) kalici gunlukten SON acilisin kapanis kayitlari: atasOS kapanirken p5'i neden temiz ayirmiyor?
#   - p5: dumpe2fs -h + e2fsck -fn (-n: HICBIR SEY YAZMAZ, onarmaz). p5 bagliysa bu adim atlanir.
#   - p4: salt-okunur loop ile baglanir (atasos-guvenli-bagla.sh; diske yazilmaz), journalctl -D ile okunur, ayrilir.
#   - cikti: ~/atasos-p5-teshis.txt (Claude okur). Hicbir diske yazilmaz (cikti dosyasi Kubuntu'nun /home'unda).
# Kullanim (Konsole'da): sudo bash ~/atasos-100-p5-kapanis-oku.sh
set -uo pipefail
export LC_ALL=C
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0"; exit 1; }
. "$(dirname "$(readlink -f "$0")")/atasos-guvenli-bagla.sh" || { echo "HATA: atasos-guvenli-bagla.sh yok"; exit 1; }
exec 9>/run/atasos-betik.lock
flock -n 9 || { echo "  Baska bir atasOS betigi calisiyor. Hicbir sey yapilmadi."; exit 1; }
P4=/dev/nvme0n1p4; P5=/dev/nvme0n1p5
U=${SUDO_USER:-eren}; OUT=$(getent passwd "$U" | cut -d: -f6)/atasos-p5-teshis.txt
[ "$(blkid -s LABEL -o value $P4)" = atasos-kurulu ] || { echo "HATA: $P4 etiketi atasos-kurulu degil"; exit 1; }
{
echo "########## atasos-100  $(date '+%F %T') ##########"
echo "== 1/2 p5 ($P5, $(blkid -s LABEL -o value $P5)) dosya sistemi"
if grep -q "^$P5 " /proc/mounts; then echo "  p5 su an bagli: $(grep "^$P5 " /proc/mounts) -> denetim atlandi"
else
    dumpe2fs -h $P5 2>/dev/null | grep -E '^(Filesystem state|Last mount time|Last write time|Last mounted on|Mount count|Last checked|Filesystem features|Orphan file)' | sed 's/^/  /'
    echo "  -- e2fsck -fn (salt-okunur):"; e2fsck -fn $P5 2>&1 | tail -n 12 | sed 's/^/  /'; echo "  e2fsck cikis kodu: ${PIPESTATUS[0]}"
fi
echo
echo "== 2/2 p4 gunlugu (son acilislar + son acilisin kapanisi)"
grep -q "^$P4 " /proc/mounts && { echo "  p4 baska yerde bagli; once ayir"; exit 1; }
M=/mnt/atasos-p4-ro; mkdir -p $M
guvenli_bagla $P4 $M okuma || exit 1
J=$M/var/log/journal
if [ -d $J ]; then
    journalctl -D $J --list-boots --no-pager 2>/dev/null | tail -n 4 | sed 's/^/  /'
    echo "  -- son acilis: p5 / home baglama kayitlari"
    journalctl -D $J -b 0 --no-pager -o short-monotonic 2>/dev/null | grep -iE 'nvme0n1p5|home\.mount|EXT4-fs \(nvme0n1p5\)|fstab|/home' | head -n 25 | sed 's/^/  /'
    echo "  -- son acilis: kapanis (Reached target/Stopping/Unmount/umount/home/p5/zaman asimi/hata), son 120 satirdan"
    journalctl -D $J -b 0 --no-pager -o short-monotonic 2>/dev/null | tail -n 400 \
        | grep -iE 'shutdown|reboot|power-?off|Reached target|Stopping|Stopped|Unmount|umount|home|nvme0n1p5|timed out|time-?out|Failed|failed|busy|kill|SIGKILL|EXT4|sync|Journal stopped' \
        | tail -n 120 | cut -c1-220 | sed 's/^/  /'
    echo "  -- son acilisin EN SON 15 satiri:"; journalctl -D $J -b 0 --no-pager -o short-monotonic 2>/dev/null | tail -n 15 | cut -c1-220 | sed 's/^/  /'
    echo "  -- p4 fstab:"; grep -v '^#' $M/etc/fstab | grep . | sed 's/^/  /'
    echo "  -- home baglama birimi (varsa):"; ls -la $M/etc/systemd/system/*.mount 2>/dev/null | sed 's/^/  /'
else echo "  p4'te kalici gunluk yok ($J)"; fi
cd /; guvenli_ayir $M && echo "  p4 ayrildi"
} 2>&1 | tee "$OUT"
chown "$U": "$OUT" 2>/dev/null; echo "cikti: $OUT"
