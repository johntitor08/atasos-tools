#!/usr/bin/env bash
# atasos-128: v42 (p4) kurulumundan sonra kalan eksikler.
#   1) Kubuntu GRUB: 45_atasos_kurulu yeni p4'e (v42) yonlendirilir (eski v35 UUID/PARTUUID'si artik yok);
#      gecici kurulum girdisi 47_atasos_kurulum_ram kaldirilir; update-grub.
#   2) p4 (atasOS): /veri acilista baglanir (fstab: nofail, fsck YOK - fsck'i Kubuntu yapar); ~/Veri kisayolu.
#   3) p4: yazi ekraninda (tty) root girisi neden olmuyor -> yalniz TESHIS (parola/ozet yazilmaz, yalniz ozet TURU).
#   Yazilanlar: Kubuntu /etc/grub.d (45, 47), p4 /etc/fstab + /veri klasoru + /home/eren/Veri. p2 kok/p3/p5'e baska dokunulmaz.
# Kullanim (Konsole'da): sudo bash /home/eren/atasos-128-eksikler.sh
set -uo pipefail
export LC_ALL=C
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0"; exit 1; }
exec 9>/run/atasos-betik.lock
flock -n 9 || { echo "  Baska bir atasOS betigi calisiyor. Hicbir sey yapilmadi."; exit 1; }
D=/dev/nvme0n1p4; P4U=1fd3119c-6709-4682-829e-0df8eb837ebb
VU=da6d2d2f-b9b3-41e5-9de9-f7cfeebfe291   # p3 /veri
M=/mnt/atasos-p4-eksik
[ "$(blkid -o value -s UUID $D)" = $P4U ] || { echo "HATA: $D beklenen v42 kurulumu degil. Hicbir sey yapilmadi."; exit 1; }
[ "$(blkid -o value -s UUID /dev/nvme0n1p3)" = $VU ] || { echo "HATA: p3 UUID beklenen degil"; exit 1; }
P4P=$(blkid -o value -s PARTUUID $D); [ -n "$P4P" ] || { echo "HATA: p4 PARTUUID okunamadi"; exit 1; }
grep -q "^$D " /proc/mounts && { echo "HATA: $D zaten bagli"; exit 1; }
mkdir -p $M; mount $D $M || { echo "HATA: $D baglanamadi"; exit 1; }
temizle(){ cd /; for m in $M/proc $M/sys $M/dev; do mountpoint -q $m && umount $m; done; umount $M 2>/dev/null || echo "  UYARI: $M ayrilamadi"; }
trap temizle EXIT
grep -q atasOS $M/etc/os-release || { echo "HATA: p4'te atasOS yok"; exit 1; }

echo "########## 1/3  KUBUNTU GRUB ##########"
KV=$(ls $M/boot/vmlinuz-* 2>/dev/null | sed 's|.*/vmlinuz-||' | sort -V | tail -1)
[ -n "$KV" ] || { echo "HATA: p4'te cekirdek yok"; exit 1; }
G=/etc/grub.d/45_atasos_kurulu
[ -f $G ] && cp -a $G /etc/grub.d-atasos-yedek/45_atasos_kurulu.v35-$(date +%Y%m%d) 2>/dev/null || { mkdir -p /etc/grub.d-atasos-yedek; [ -f $G ] && cp -a $G /etc/grub.d-atasos-yedek/45_atasos_kurulu.v35-$(date +%Y%m%d); }
cat > $G <<EOF
#!/bin/sh
exec tail -n +3 \$0
menuentry "atasOS v42 (kurulu, p4)" --class atasos {
    insmod part_gpt
    insmod ext2
    insmod all_video
    insmod gfxterm
    set gfxpayload=keep
    search --no-floppy --fs-uuid --set=root $P4U
    linux /boot/vmlinuz-$KV root=PARTUUID=$P4P rw rootwait quiet loglevel=3
}
EOF
chmod 755 $G
[ -f /etc/grub.d/47_atasos_kurulum_ram ] && rm -f /etc/grub.d/47_atasos_kurulum_ram && echo "  gecici kurulum girdisi (47) kaldirildi"
update-grub 2>&1 | grep -iE 'error|done' | sed 's/^/  /'
grep -q "atasOS v42 (kurulu, p4)" /boot/grub/grub.cfg && grep -q "$P4P" /boot/grub/grub.cfg && ! grep -q 'atasOS v42 Kurulum (ISO' /boot/grub/grub.cfg \
    && echo "  Kubuntu menusu: 'atasOS v42 (kurulu, p4)' -> PARTUUID $P4P, cekirdek $KV" || { echo "  HATA: grub.cfg beklenen degil"; exit 1; }

echo
echo "########## 2/3  /veri atasOS'TA ##########"
U=$(awk -F: '$1=="eren"{print $3}' $M/etc/passwd); KU=$(id -u eren)
echo "  eren uid: atasOS $U, Kubuntu $KU $( [ "$U" = "$KU" ] && echo '(ayni: dosya sahipligi uyusur)' || echo '(FARKLI: dosyalar baska kullaniciya ait gorunur)')"
if grep -q "UUID=$VU" $M/etc/fstab; then
    echo "  fstab'da /veri zaten var"
else
    cp -a $M/etc/fstab $M/etc/fstab.atasos128-oncesi
    printf '# atasos-128: Kubuntu ile ortak veri bolumu (p3). nofail: yoksa acilis beklemez; fsck 0: denetimi Kubuntu yapar.\nUUID=%s /veri ext4 defaults,noatime,nofail,x-systemd.device-timeout=10s 0 0\n' $VU >> $M/etc/fstab
    echo "  fstab'a /veri eklendi (yedek: /etc/fstab.atasos128-oncesi)"
fi
mkdir -p $M/veri
if [ -d $M/home/eren ] && [ ! -e $M/home/eren/Veri ]; then ln -s /veri $M/home/eren/Veri && chown -h ${U:-1000}:${U:-1000} $M/home/eren/Veri && echo "  ~/Veri -> /veri kisayolu"; fi
tail -2 $M/etc/fstab | sed 's/^/    /'

echo
echo "########## 3/3  TESHIS: yazi ekraninda root girisi ##########"
mount --bind /dev $M/dev; mount -t proc proc $M/proc; mount -t sysfs sysfs $M/sys
cr(){ chroot $M /usr/bin/env -i HOME=/root LC_ALL=C PATH=/usr/bin:/usr/sbin:/bin:/sbin "$@"; }
for b in /bin/login /usr/bin/login /sbin/agetty /usr/sbin/agetty; do [ -e $M$b ] && echo "  $b -> $(readlink -f $M$b | sed "s|^$M||") $(cr sh -c "ldd $b 2>/dev/null | grep -oE 'lib(pam|crypt)[^ ]*' | tr '\n' ' '")"; done
echo "  /etc/pam.d: $(ls $M/etc/pam.d 2>/dev/null | tr '\n' ' ')"
[ -f $M/etc/pam.d/login ] && { echo "  pam.d/login:"; grep -v '^\s*#' $M/etc/pam.d/login | grep . | sed 's/^/    /'; }
ozet(){ awk -F: -v u=$1 '$1==u{print $2}' $M/etc/shadow | cut -c1-3; }
echo "  parola ozeti turu: root '$(ozet root)' | eren '$(ozet eren)'   (\$6\$=SHA-512, \$y\$=yescrypt)"
grep -hE '^(ENCRYPT_METHOD|USE_TCB|LOGIN_RETRIES|CONSOLE)' $M/etc/login.defs 2>/dev/null | sed 's/^/  login.defs: /'
cr sh -c 'ls /usr/lib/systemd/system/getty@.service /etc/systemd/system/getty@tty1.service.d 2>&1; grep -h ExecStart /usr/lib/systemd/system/getty@.service' 2>/dev/null | sed 's/^/  /'
sync
echo
echo "  TAMAM. Teshis ciktisini bana goster."
