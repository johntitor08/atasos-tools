#!/usr/bin/env bash
# 6.18.65-atas8 cekirdegi: atas7 (calisan /proc/config.gz) + Cloudflare WARP icin gerekenler:
#   TUN=m, WIREGUARD=m, NF_TABLES=m (+ INET/IPV4/IPV6/NETDEV/ARP) ve nft_ct/nat/masq/reject/fib/... modulleri.
# Derleme root'suz yapildi: /home/ata/build/kernel-6.18.65/linux-6.18.65 (vanilla 6.18.65, sha256 dogrulandi).
# Bu betik atasOS (p4) icinde calisir:
#   1) modulleri /usr/lib/modules/6.18.65-atas8'e, vmlinuz/System.map/config'i /boot'a kurar (initramfs yok, atas7 gibi)
#   2) Kubuntu'yu (p2) baglar, /etc/grub.d/45_atasos_atas8 yazar, chroot icinde update-grub calistirir
#   3) grub-reboot ile SADECE BIR SONRAKI acilisi atas8'e ayarlar. Acilmazsa tekrar baslatinca atas7 gelir.
# atas7'ye ve GRUB'daki mevcut atasOS girdisine DOKUNMAZ.
# Kullanim: sudo bash /home/ata/atasos-tools/scripts/2026-11-rebuild/atasos-106-cekirdek-atas8.sh
set -uo pipefail
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0"; exit 1; }
exec 9>/run/atasos-betik.lock
flock -n 9 || { echo "  Baska bir atasOS betigi calisiyor. Hicbir sey yapilmadi."; exit 1; }

K=/home/ata/build/kernel-6.18.65/linux-6.18.65
YENI=6.18.65-atas8
ROOT_UUID=10ac4657-4ffc-4740-932e-471ff87be841       # p4 atasos-kurulu (fs UUID)
ROOT_PARTUUID=b0607002-8d08-4410-8356-277cb661c3b1   # p4 (atas7 acilis satirindaki ile ayni)
KUB_DEV=/dev/nvme0n1p2                               # kubuntu_2510
KUB=/mnt/kubuntu-grub
BASLIK="atasOS (atas8 - WARP cekirdegi, deneme)"

cd "$K" || { echo "HATA: $K yok"; exit 1; }
echo "########## 1/5  DOGRULAMA ##########"
SURUM=$(cat include/config/kernel.release 2>/dev/null)
[ "$SURUM" = "$YENI" ] || { echo "  HATA: derlenen surum '$SURUM', beklenen $YENI. Hicbir sey kurulmadi."; exit 1; }
pgrep -f "make -j" -u ata >/dev/null && { echo "  HATA: derleme hala suruyor. Bitince tekrar calistir. Hicbir sey kurulmadi."; exit 1; }
grep -q '^MAKE_EXIT=0$' ../build.log || { echo "  HATA: ../build.log'da MAKE_EXIT=0 yok (derleme bitmemis ya da basarisiz). Hicbir sey kurulmadi."; exit 1; }
[ -f arch/x86/boot/bzImage ] || { echo "  HATA: bzImage yok (derleme bitmemis). Hicbir sey kurulmadi."; exit 1; }
for o in TUN WIREGUARD NF_TABLES NFT_CT NFT_NAT NFT_MASQ NFT_REJECT_INET; do
    grep -qE "^CONFIG_$o=[ym]" .config || { echo "  HATA: CONFIG_$o acik degil"; exit 1; }
done
echo "  surum $SURUM, bzImage $(du -h arch/x86/boot/bzImage | cut -f1), TUN/WIREGUARD/NF_TABLES acik"

echo; echo "########## 2/5  MODULLER + /boot ##########"
MD=/usr/lib/modules/$YENI
[ -d "$MD" ] && rm -rf "${MD:?}"
make -s modules_install INSTALL_MOD_STRIP=1 2>&1 | tail -3 | sed 's/^/    /'
depmod "$YENI" || { echo "  HATA: depmod"; exit 1; }
for m in tun wireguard nf_tables nft_ct nft_nat nft_masq nft_reject_inet; do
    f=$(find "$MD" -name "${m}.ko*" | head -1)
    printf '    %-18s %s\n' "$m" "$( [ -n "$f" ] && echo modul || echo YOK)"
done
cp arch/x86/boot/bzImage /boot/vmlinuz-$YENI
cp System.map /boot/System.map-$YENI
cp .config /boot/config-$YENI
ls -la /boot/vmlinuz-* | sed 's/^/  /'

echo; echo "########## 3/5  KUBUNTU BAGLA ##########"
grep -q "^$KUB_DEV " /proc/mounts && { echo "  HATA: $KUB_DEV zaten bagli. Cekirdek /boot'ta hazir, GRUB'a eklenmedi."; exit 1; }
mkdir -p $KUB
mount "$KUB_DEV" $KUB || { echo "  HATA: $KUB_DEV baglanamadi"; exit 1; }
BAGLI=($KUB)
temizle() { sync; for ((i=${#BAGLI[@]}-1; i>=0; i--)); do umount "${BAGLI[$i]}" 2>/dev/null || umount -l "${BAGLI[$i]}" 2>/dev/null; done; }
trap temizle EXIT
[ -d $KUB/etc/grub.d ] && [ -x $KUB/usr/sbin/update-grub ] || { echo "  HATA: $KUB_DEV Kubuntu gibi gorunmuyor (grub.d/update-grub yok)"; exit 1; }
# Kubuntu'nun ayri /boot veya /boot/efi bolumu varsa onlari da bagla
for nokta in /boot /boot/efi; do
    s=$(awk -v n="$nokta" '$1!~/^#/ && $2==n {print $1}' $KUB/etc/fstab)
    [ -n "$s" ] || continue
    mount "$s" "$KUB$nokta" && BAGLI+=("$KUB$nokta") || { echo "  HATA: Kubuntu $nokta ($s) baglanamadi"; exit 1; }
    echo "  Kubuntu $nokta baglandi ($s)"
done
CFG=$KUB/boot/grub/grub.cfg
[ -f "$CFG" ] || { echo "  HATA: $CFG yok"; exit 1; }
echo "  Kubuntu GRUB'undaki mevcut atasOS girdileri:"
grep -n 'menuentry .*atas' "$CFG" | sed 's/^/    /'

echo; echo "########## 4/5  GRUB GIRDISI + update-grub ##########"
G=$KUB/etc/grub.d/45_atasos_atas8
cat > $G <<EOF
#!/bin/sh
exec tail -n +3 \$0
menuentry "$BASLIK" --class atasos {
    insmod part_gpt
    insmod ext2
    insmod all_video
    insmod gfxterm
    set gfxpayload=keep
    search --no-floppy --fs-uuid --set=root $ROOT_UUID
    linux /boot/vmlinuz-$YENI root=PARTUUID=$ROOT_PARTUUID rw rootwait quiet loglevel=3
}
EOF
chmod 755 $G
cp -a "$CFG" "$CFG.atas8-oncesi"
for d in dev dev/pts proc sys run; do mount --bind /$d $KUB/$d && BAGLI+=("$KUB/$d"); done
[ -d /sys/firmware/efi/efivars ] && mount --bind /sys/firmware/efi/efivars $KUB/sys/firmware/efi/efivars 2>/dev/null && BAGLI+=("$KUB/sys/firmware/efi/efivars")
chroot $KUB update-grub 2>&1 | grep -iE 'atas|error|hata|done|bitti|tamam' | sed 's/^/    /'
if ! grep -q "menuentry \"$BASLIK\"" "$CFG"; then
    echo "  HATA: yeni girdi grub.cfg'de yok. Eski grub.cfg geri yuklendi, 45_atasos_atas8 silindi."
    cp -a "$CFG.atas8-oncesi" "$CFG"; rm -f $G; exit 1
fi
grep -q 'vmlinuz-6.18.65-atas7' "$CFG" || echo "  UYARI: grub.cfg'de atas7 girdisi gorunmuyor (yedek: $CFG.atas8-oncesi)"
echo "  GRUB'daki atasOS girdileri:"
grep -n 'menuentry .*atas' "$CFG" | sed 's/^/    /'

echo; echo "########## 5/5  BIR SONRAKI ACILIS ##########"
if chroot $KUB grub-reboot "$BASLIK" 2>&1; then
    echo "  Sadece bir sonraki acilis: '$BASLIK'. Sonraki acilislar yine eskisi gibi."
else
    echo "  grub-reboot calismadi; GRUB menusunde '$BASLIK' girdisini elle sec."
fi
echo
echo "  Simdi yeniden baslat. Acildiktan sonra: uname -r  ->  $YENI olmali."
echo "  Acilmazsa: guc dugmesiyle kapat-ac, atas7 ile acilir. Hicbir eski dosya silinmedi."
