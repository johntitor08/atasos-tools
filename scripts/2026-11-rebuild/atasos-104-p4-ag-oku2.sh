#!/usr/bin/env bash
# atasos-104: SALT-OKUNUR teshis (103'un devami) - p4 son acilis: Wi-Fi baglandiktan SONRA ne oldu (NetworkManager son
#   durumlari, WARP baglanti/guvenlik duvari, nftables), p4 dosya sistemindeki kayitli hatalar. p4 salt-okunur loop ile baglanir.
#   cikti: ~/atasos-p4-ag-teshis2.txt
# Kullanim (Konsole'da): sudo bash ~/atasos-104-p4-ag-oku2.sh
set -uo pipefail
export LC_ALL=C
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0"; exit 1; }
. "$(dirname "$(readlink -f "$0")")/atasos-guvenli-bagla.sh" || { echo "HATA: atasos-guvenli-bagla.sh yok"; exit 1; }
exec 9>/run/atasos-betik.lock
flock -n 9 || { echo "  Baska bir atasOS betigi calisiyor. Hicbir sey yapilmadi."; exit 1; }
P4=/dev/nvme0n1p4; U=${SUDO_USER:-eren}; OUT=$(getent passwd "$U" | cut -d: -f6)/atasos-p4-ag-teshis2.txt
[ "$(blkid -s LABEL -o value $P4)" = atasos-kurulu ] || { echo "HATA: $P4 etiketi atasos-kurulu degil"; exit 1; }
grep -q "^$P4 " /proc/mounts && { echo "  p4 bagli; once ayir. Hicbir sey yapilmadi."; exit 1; }
M=/mnt/atasos-p4-ro; mkdir -p $M
guvenli_bagla $P4 $M okuma || exit 1
trap 'cd /; guvenli_ayir $M' EXIT
J=$M/var/log/journal; J0="journalctl -D $J -b 0 --no-pager -o short-monotonic"
{
echo "########## atasos-104  $(date '+%F %T') ##########"
echo "== p4 dosya sistemi hata kaydi"
dumpe2fs -h $P4 2>/dev/null | grep -E '^(Filesystem state|FS Error count|First error|Last error|Last mount time|Last write time|Mount count|Last checked)' | sed 's/^/  /'
echo; echo "== NetworkManager: 50. saniyeden sonra durum degisiklikleri (wlp0s20f3, CloudflareWARP, genel durum)"
$J0 2>/dev/null | grep 'NetworkManager' | awk -F'[][]' '$2+0>=50' | grep -E 'state change|NetworkManager state|Activation|connectivity|warn|error' | head -n 40 | cut -c1-200 | sed 's/^/  /'
echo; echo "== WARP: INFO/WARN/ERROR (DEBUG haric), 50. saniyeden sonra, ilk 70"
$J0 2>/dev/null | grep 'warp-svc' | awk -F'[][]' '$2+0>=50' | grep -E ' (INFO|WARN|ERROR) ' | grep -vE 'slog|quiche' | head -n 70 | cut -c1-230 | sed 's/^/  /'
echo; echo "== WARP: guvenlik duvari / nftables / tunel / baglanti sonucu (tum acilis)"
$J0 2>/dev/null | grep 'warp-svc' | grep -iE 'firewall|nft|tunnel|tun |Connected|Disconnected|connection state|Unable|Failed|error' | grep -v DEBUG | tail -n 40 | cut -c1-230 | sed 's/^/  /'
echo; echo "== cekirdek: nf_tables / tun / wireguard / netfilter iletileri"
$J0 2>/dev/null | grep 'kernel:' | grep -iE 'nf_tables|nft|netfilter|tun:|wireguard|CloudflareWARP' | head -n 20 | cut -c1-200 | sed 's/^/  /'
echo; echo "== acilisin son 25 satiri (nasil kapandi)"
$J0 2>/dev/null | tail -n 25 | cut -c1-200 | sed 's/^/  /'
echo; echo "== WARP ayarlari (p4)"
for f in settings.json final-overrides-settings.json; do [ -f $M/var/lib/cloudflare-warp/$f ] && { echo "  -- $f:"; sed 's/"license"[^,}]*/"license":"(gizli)"/g' $M/var/lib/cloudflare-warp/$f | head -c 1500 | sed 's/^/    /'; echo; }; done
} 2>&1 | tee "$OUT"
chown "$U": "$OUT" 2>/dev/null; echo "cikti: $OUT"
