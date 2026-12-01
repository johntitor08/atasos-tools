#!/usr/bin/env bash
# Cloudflare WARP (yalnizca servis + warp-cli; GUI/taskbar yok) ve bagimliliklari.
#   Gerekli cekirdek: 6.18.65-atas8 (TUN, NF_TABLES, WIREGUARD) -> atasos-106-cekirdek-atas8.sh
#   Kullanici tarafi root'suz derlendi, imzalari dogrulandi, /home/ata/build/warp/stage altinda:
#     libmnl 1.0.5, libnftnl 1.3.2, nftables 1.1.7 (nft), tpm2-tss 4.2.3 (fapi/policy kapali)
#   WARP: /home/ata/build/warp/deb/root  (cloudflare-warp_2026.8.2115.0_amd64.deb, sha256 dogrulandi)
# Kurulan her dosya /usr/share/atasos/warp-dosyalar.txt'ye yazilir (kaldirmak icin).
# Kayit (warp-cli registration new) BU BETIKTE YOK: Cloudflare kullanim kosullarini kullanici kabul eder.
# Kullanim: sudo bash /home/ata/atasos-tools/scripts/2026-11-rebuild/atasos-107-warp-kur.sh
set -uo pipefail
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0"; exit 1; }
exec 9>/run/atasos-betik.lock
flock -n 9 || { echo "  Baska bir atasOS betigi calisiyor. Hicbir sey yapilmadi."; exit 1; }
export PATH=/usr/sbin:/usr/bin:/sbin:/bin

W=/home/ata/build/warp
ST=$W/stage
WR=$W/deb/root
LISTE=/usr/share/atasos/warp-dosyalar.txt

echo "########## 1/5  DOGRULAMA ##########"
case "$(uname -r)" in *atas8*|*atas9*) echo "  cekirdek $(uname -r)";; *) echo "  HATA: cekirdek $(uname -r); atas8 ile acilmali. Hicbir sey kurulmadi."; exit 1;; esac
[ -c /dev/net/tun ] || { echo "  HATA: /dev/net/tun yok"; exit 1; }
modprobe nf_tables && modprobe tun || { echo "  HATA: nf_tables/tun modulu yuklenemedi"; exit 1; }
[ -x $ST/usr/sbin/nft ] && [ -f $ST/usr/lib/libtss2-esys.so.0 ] && [ -x $WR/bin/warp-svc ] || { echo "  HATA: $ST veya $WR eksik"; exit 1; }
for f in $(cd $ST && find . ! -type d | sed 's|^\.||') /usr/bin/warp-svc /usr/bin/warp-cli /usr/bin/warp-diag /usr/bin/warp-dex /usr/lib/systemd/system/warp-svc.service; do
    [ -e "$f" ] && ! grep -qxF "$f" "$LISTE" 2>/dev/null && { echo "  HATA: $f zaten var (baska bir paketin olabilir). Hicbir sey kurulmadi."; exit 1; }
done
echo "  tamam: modul yuklu, dosya cakismasi yok"

echo; echo "########## 2/5  KUTUPHANELER + nft ##########"
mkdir -p /usr/share/atasos
: > $LISTE.yeni
( cd $ST && find . ! -type d | sed 's|^\.||' ) >> $LISTE.yeni
# cp -a KULLANMA: mevcut klasorlere (/, /usr, /etc) stage'in sahipligini (ata) yazar.
tar -C $ST -cf - . | tar -C / -xf - --no-same-owner --no-overwrite-dir
ldconfig
nft --version | sed 's/^/  /'
nft list tables >/dev/null && echo "  nft cekirdekle konusabiliyor" || { echo "  HATA: nft list tables basarisiz"; exit 1; }

echo; echo "########## 3/5  WARP ##########"
for b in warp-svc warp-cli warp-diag warp-dex; do install -m 755 $WR/bin/$b /usr/bin/$b; echo /usr/bin/$b >> $LISTE.yeni; done
install -m 644 $WR/lib/systemd/system/warp-svc.service /usr/lib/systemd/system/warp-svc.service
echo /usr/lib/systemd/system/warp-svc.service >> $LISTE.yeni
sort -u $LISTE.yeni > $LISTE; rm -f $LISTE.yeni
ldd /usr/bin/warp-svc | grep -q 'not found' && { echo "  HATA: warp-svc eksik kutuphane:"; ldd /usr/bin/warp-svc | grep 'not found'; exit 1; }
warp-cli --version | head -1 | sed 's/^/  /'

echo; echo "########## 4/5  SERVIS ##########"
systemctl daemon-reload
systemctl enable --now warp-svc.service 2>&1 | sed 's/^/  /'
for i in $(seq 1 15); do [ -S /run/cloudflare-warp/warp_service ] && break; sleep 1; done
systemctl is-active warp-svc.service | sed 's/^/  warp-svc: /'
journalctl -u warp-svc -b --no-pager -n 8 2>/dev/null | sed 's/^/    /'

echo; echo "########## 5/5  OZET ##########"
echo "  Kurulan dosyalar: $LISTE ($(wc -l < $LISTE) dosya)"
echo "  Kaldirmak icin: systemctl disable --now warp-svc; xargs rm -f < $LISTE; ldconfig"
echo "  Siradaki adim (root gerekmez): warp-cli registration new   -> Cloudflare kosullarini sen kabul edersin"
