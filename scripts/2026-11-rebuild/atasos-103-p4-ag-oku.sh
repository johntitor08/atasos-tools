#!/usr/bin/env bash
# atasos-103: SALT-OKUNUR teshis - p4'te (kurulu atasOS) son acilista internet neden calismadi?
#   p4 SALT-OKUNUR loop uzerinden baglanir (atasos-guvenli-bagla.sh; diske HICBIR SEY yazilmaz); kalici gunlukten son acilislarin ag kayitlari okunur.
#   NOT: p4 kirliyse gunluk oynatilmadan okunur, EN SON yazilanlar gorunmeyebilir (cikti bunu acilis listesinden belli eder).
#   cikti: ~/atasos-p4-ag-teshis.txt (Claude okur)
# Kullanim (Konsole'da): sudo bash ~/atasos-103-p4-ag-oku.sh
set -uo pipefail
export LC_ALL=C
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0"; exit 1; }
. "$(dirname "$(readlink -f "$0")")/atasos-guvenli-bagla.sh" || { echo "HATA: atasos-guvenli-bagla.sh yok"; exit 1; }
exec 9>/run/atasos-betik.lock
flock -n 9 || { echo "  Baska bir atasOS betigi calisiyor. Hicbir sey yapilmadi."; exit 1; }
P4=/dev/nvme0n1p4; U=${SUDO_USER:-eren}; OUT=$(getent passwd "$U" | cut -d: -f6)/atasos-p4-ag-teshis.txt
[ "$(blkid -s LABEL -o value $P4)" = atasos-kurulu ] || { echo "HATA: $P4 etiketi atasos-kurulu degil"; exit 1; }
grep -q "^$P4 " /proc/mounts && { echo "  p4 bagli; once ayir. Hicbir sey yapilmadi."; exit 1; }
M=/mnt/atasos-p4-ro; mkdir -p $M
guvenli_bagla $P4 $M okuma || exit 1
trap 'cd /; guvenli_ayir $M' EXIT
J=$M/var/log/journal
{
echo "########## atasos-103  $(date '+%F %T') ##########"
echo "== p4 dosya sistemi durumu: $(dumpe2fs -h $P4 2>/dev/null | sed -n 's/^Filesystem state: *//p')"
echo "== acilislar (son 4) ve cekirdekleri:"
journalctl -D $J --list-boots --no-pager 2>/dev/null | tail -n 4 | sed 's/^/  /'
for b in -1 0; do echo "  acilis $b: $(journalctl -D $J -b $b --no-pager 2>/dev/null | grep -m1 -o 'Linux version [^ ]*')"; done
J0="journalctl -D $J -b 0 --no-pager -o short-monotonic"
echo; echo "== son acilis: kablosuz surucu / firmware (iwlwifi, firmware, wlp)"
$J0 2>/dev/null | grep -iE 'iwlwifi|firmware|wlp0|cfg80211|rfkill' | head -n 25 | cut -c1-200 | sed 's/^/  /'
echo; echo "== son acilis: NetworkManager / wpa_supplicant (baglanti durumlari)"
$J0 2>/dev/null | grep -E 'NetworkManager|wpa_supplicant' | grep -iE 'state change|activat|fail|error|disconnect|connected|CTRL-EVENT|dhcp4|warn' | head -n 40 | cut -c1-200 | sed 's/^/  /'
echo; echo "== son acilis: WARP (warp-svc) + tun/wireguard/nftables"
$J0 2>/dev/null | grep -iE 'warp|CloudflareWARP|wireguard|tun:|nf_tables|nftables|nft ' | grep -viE 'slog\.(file|module)' | head -n 40 | cut -c1-220 | sed 's/^/  /'
echo; echo "== son acilis: modul yukleme hatalari / DNS (resolved)"
$J0 2>/dev/null | grep -iE 'modprobe|module .*not found|Unknown symbol|disagrees about version|resolved|Using degraded' | head -n 25 | cut -c1-200 | sed 's/^/  /'
echo; echo "== p4 ag ayarlari"
ls -la $M/etc/NetworkManager/system-connections/ 2>/dev/null | tail -n +2 | awk '{print "  "$1, $NF}'
ls $M/etc/systemd/system/multi-user.target.wants/ 2>/dev/null | grep -iE 'warp|network|resolv|wpa' | sed 's/^/  etkin: /'
ls -la $M/etc/resolv.conf 2>/dev/null | sed 's/^/  /'
echo "  modules-load.d: $(cat $M/etc/modules-load.d/*.conf 2>/dev/null | grep -v '^#' | tr '\n' ' ')"
ls $M/usr/lib/modules/ | sed 's/^/  moduller: /'
for m in tun wireguard nf_tables iwlwifi iwlmvm; do printf '  %-10s %s\n' $m "$(find $M/usr/lib/modules/6.18.65-atas8 -name "$m.ko*" | head -1 | sed "s|$M||")"; done
} 2>&1 | tee "$OUT"
chown "$U": "$OUT" 2>/dev/null; echo "cikti: $OUT"
