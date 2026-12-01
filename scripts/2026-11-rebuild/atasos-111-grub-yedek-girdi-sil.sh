#!/usr/bin/env bash
# Kubuntu GRUB menusunden "yedek cekirdek 6.16.1-atas6" girdisini kaldirir. SADECE menu girdisi:
# /boot/*-6.16.1-atas6 ve /usr/lib/modules/6.16.1-atas6 diskte kalir (gerekirse girdi geri eklenebilir).
# Degisen /etc/grub.d dosyasinin eski hali /home/ata/grub-yedek-93/ altina kopyalanir.
# Kullanim: sudo bash /home/ata/atasos-tools/scripts/2026-11-rebuild/atasos-111-grub-yedek-girdi-sil.sh
set -uo pipefail
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0"; exit 1; }
exec 9>/run/atasos-betik.lock
flock -n 9 || { echo "  Baska bir atasOS betigi calisiyor. Hicbir sey yapilmadi."; exit 1; }
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
KUB_DEV=/dev/nvme0n1p2
KUB=/mnt/kubuntu-grub
ARA='yedek cekirdek 6.16.1-atas6'
Y=/home/ata/grub-yedek-93

grep -q "^$KUB_DEV " /proc/mounts && { echo "  HATA: $KUB_DEV zaten bagli. Hicbir sey yapilmadi."; exit 1; }
mkdir -p $KUB
mount "$KUB_DEV" $KUB || { echo "  HATA: $KUB_DEV baglanamadi"; exit 1; }
BAGLI=($KUB)
temizle() { sync; for ((i=${#BAGLI[@]}-1; i>=0; i--)); do umount "${BAGLI[$i]}" 2>/dev/null || umount -l "${BAGLI[$i]}" 2>/dev/null; done; }
trap temizle EXIT
for nokta in /boot /boot/efi; do
    s=$(awk -v n="$nokta" '$1!~/^#/ && $2==n {print $1}' $KUB/etc/fstab)
    [ -n "$s" ] || continue
    mount "$s" "$KUB$nokta" && BAGLI+=("$KUB$nokta") || { echo "  HATA: Kubuntu $nokta baglanamadi"; exit 1; }
done
CFG=$KUB/boot/grub/grub.cfg

echo "--- simdiki atasOS girdileri:"
grep -n 'menuentry .*atas' "$CFG" | sed 's/^/  /'
mapfile -t DOSYALAR < <(grep -l "$ARA" $KUB/etc/grub.d/* 2>/dev/null)
[ ${#DOSYALAR[@]} -eq 1 ] || { echo "  HATA: '$ARA' ${#DOSYALAR[@]} grub.d dosyasinda var (1 bekleniyordu): ${DOSYALAR[*]:-yok}. Hicbir sey yapilmadi."; exit 1; }
G=${DOSYALAR[0]}
echo "--- girdi su dosyada: ${G#$KUB}"
mkdir -p $Y && cp -a "$G" $Y/ && cp -a "$CFG" $Y/grub.cfg.onceki && chown -R ata:ata $Y
echo "  eski hali: $Y/$(basename $G)"

# Dosyadaki menuentry bloklarini say; sadece bu girdi varsa dosyayi grub.d'den cikar, yoksa yalnizca o blogu sil.
N=$(grep -c '^[[:space:]]*menuentry ' "$G")
if [ "$N" -eq 1 ]; then
    rm -f "$G"
    echo "  ${G#$KUB} sadece bu girdiyi iceriyordu, kaldirildi"
else
    awk -v ara="$ARA" '
        /^[[:space:]]*menuentry / && index($0, ara) { atla=1; derinlik=0 }
        atla { n=gsub(/{/,"{"); m=gsub(/}/,"}"); derinlik+=n-m; if (derinlik<=0 && (n||m)) { atla=0 }; next }
        { print }' "$Y/$(basename $G)" > "$G"
    grep -q "$ARA" "$G" && { echo "  HATA: blok silinemedi, dosya geri yuklendi"; cp -a "$Y/$(basename $G)" "$G"; exit 1; }
    K=$(grep -c '^[[:space:]]*menuentry ' "$G")
    S=$(( $(wc -l < "$Y/$(basename $G)") - $(wc -l < "$G") ))
    if [ "$K" -ne $((N-1)) ] || [ "$S" -gt 30 ]; then
        echo "  HATA: beklenmeyen sonuc ($K girdi kaldi, $S satir silindi). Dosya geri yuklendi, hicbir sey degismedi."
        cp -a "$Y/$(basename $G)" "$G"; exit 1
    fi
    diff "$Y/$(basename $G)" "$G" | sed 's/^/    /'
    echo "  ${G#$KUB} icinden sadece bu blok silindi ($N girdiden 1'i)"
fi

for d in dev dev/pts proc sys run; do mount --bind /$d $KUB/$d && BAGLI+=("$KUB/$d"); done
chroot $KUB update-grub 2>&1 | grep -iE 'error|hata|done|bitti' | sed 's/^/  /'
if grep -q "$ARA" "$CFG"; then
    echo "  HATA: girdi grub.cfg'de hala var. Eski dosyalar geri yuklendi."
    cp -a "$Y/$(basename $G)" "$G"; cp -a $Y/grub.cfg.onceki "$CFG"; exit 1
fi
grep -q 'menuentry "atasOS' "$CFG" || { echo "  HATA: grub.cfg'de hic atasOS girdisi kalmadi! Geri yuklendi."; cp -a "$Y/$(basename $G)" "$G"; cp -a $Y/grub.cfg.onceki "$CFG"; exit 1; }
echo "--- yeni atasOS girdileri:"
grep -n 'menuentry .*atas' "$CFG" | sed 's/^/  /'
echo "  bitti. atas6 cekirdek dosyalari /boot'ta duruyor."
