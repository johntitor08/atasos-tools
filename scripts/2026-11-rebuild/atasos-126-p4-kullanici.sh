#!/usr/bin/env bash
# atasos-126: p4'e kurulan v42'de SILINMIS kullanici hesabini Kubuntu'dan yeniden olusturur.
#   Neden: v42 kurulum-temizle.sh "eren" adli hesabi siliyordu (v42 betiginde duzeltildi). Kurulu sistemde kullanici yok,
#   giris ekraninda yalniz parola kutusu var; yazi ekraninda root parolasi klavye duzeni yuzunden tutmuyor.
#   p4'e YAZAR (kullanici karari 2026-12-06: p4'u duzelt). Yalniz UUID'si v42 kurulumu olan p4'e dokunur; p2/p3/p5'e dokunulmaz.
#   PAROLAYI SEN YAZARSIN (passwd sorar); betik parolayi gormez, kaydetmez.
# Kullanim (Konsole'da): sudo bash /home/eren/atasos-126-p4-kullanici.sh [kullanici-adi]   (varsayilan: eren)
set -uo pipefail
export LC_ALL=C
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0"; exit 1; }
exec 9>/run/atasos-betik.lock
flock -n 9 || { echo "  Baska bir atasOS betigi calisiyor. Hicbir sey yapilmadi."; exit 1; }
U=${1:-eren}
D=/dev/nvme0n1p4
M=/mnt/atasos-p4-kullanici
[[ "$U" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]] || { echo "HATA: gecersiz kullanici adi: $U"; exit 1; }
[ "$(blkid -o value -s UUID $D)" = 2b3483fb-ae2b-4775-bf88-716d07290f01 ] || { echo "HATA: $D beklenen v42 kurulumu degil (UUID). Hicbir sey yapilmadi."; exit 1; }
grep -q "^$D " /proc/mounts && { echo "HATA: $D zaten bagli; once ayir. Hicbir sey yapilmadi."; exit 1; }
mkdir -p $M
mount $D $M || { echo "HATA: $D baglanamadi"; exit 1; }
temizle(){ cd /; for m in $M/proc $M/sys $M/dev/pts $M/dev; do mountpoint -q $m && umount $m; done; umount $M 2>/dev/null || echo "  UYARI: $M ayrilamadi"; }
trap temizle EXIT
grep -q 'atasOS' $M/etc/os-release 2>/dev/null && [ -x $M/usr/sbin/useradd ] || { echo "HATA: $D'de atasOS bulunamadi"; exit 1; }
echo "  p4: $(grep -h PRETTY_NAME $M/etc/os-release) | mevcut kullanicilar (uid>=1000): $(awk -F: '$3>=1000 && $3<60000{printf "%s ", $1}' $M/etc/passwd)"
mount --bind /dev $M/dev; mount --bind /dev/pts $M/dev/pts; mount -t proc proc $M/proc; mount -t sysfs sysfs $M/sys
cr(){ chroot $M /usr/bin/env -i HOME=/root TERM=${TERM:-linux} LC_ALL=C PATH=/usr/bin:/usr/sbin:/bin:/sbin "$@"; }
if grep -q "^$U:" $M/etc/passwd; then
    echo "  '$U' zaten var; yalniz parolasi ayarlanacak."
else
    G=""; for g in users wheel audio video input network; do grep -q "^$g:" $M/etc/group && G="$G,$g"; done; G=${G#,}
    cr /usr/sbin/useradd -m -G "$G" -s /bin/bash -c "${U^}" "$U" || { echo "HATA: useradd basarisiz"; exit 1; }
    echo "  '$U' olusturuldu (gruplar: $G)"
fi
echo
echo "  Simdi '$U' icin YENI PAROLAYI iki kez yaz (ekranda gorunmez):"
for i in 1 2 3; do cr /usr/bin/passwd "$U" && { OK=1; break; }; echo "  Parolalar uyusmadi/olmadi, tekrar ($i/3)."; done
[ "${OK:-0}" = 1 ] || { echo "HATA: parola ayarlanamadi. Hesap var ama parolasiz kilitli; betigi tekrar calistir."; exit 1; }
grep -q "^$U:" $M/etc/passwd && [ -d $M/home/$U ] && id_s=$(awk -F: -v u=$U '$1==u{print $3}' $M/etc/passwd) \
    && echo "  TAMAM: $U (uid $id_s), ev /home/$U, gruplar: $(awk -F: -v u=$U '{n=split($4,a,","); for(i=1;i<=n;i++) if(a[i]==u) printf "%s ", $1}' $M/etc/group)"
echo "  Yazi ekrani klavye duzeni (vconsole): $(grep -h '^KEYMAP' $M/etc/vconsole.conf 2>/dev/null || echo 'ayarli degil (Ingilizce)')"
# teshis (parola GOSTERILMEZ): root'un parolasi var mi, yazi ekranindan root girisi kisitli mi
rp=$(awk -F: '$1=="root"{print $2}' $M/etc/shadow); case "$rp" in '') rd="BOS";; '!'*|'*'*) rd="kilitli/ayarlanmamis";; '$'*) rd="var";; *) rd="bilinmeyen";; esac
echo "  root parolasi: $rd | /etc/securetty: $([ -f $M/etc/securetty ] && { grep -qx tty2 $M/etc/securetty && echo 'var, tty2 izinli' || echo 'var, tty2 YOK (root yazi ekranindan giremez)'; } || echo yok)"
sync
echo "  Yeniden baslat, menuden atasOS'u sec; giris ekraninda '${U^}' gorunecek."
