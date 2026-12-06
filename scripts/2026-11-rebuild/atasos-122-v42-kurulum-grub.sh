#!/usr/bin/env bash
# atasos-122: Kubuntu GRUB menusune GECICI "atasOS v42 Kurulum (ISO dosyasindan, RAM)" girdisi ekler / kaldirir.
#   USB'siz GERCEK DONANIM kurulum testi: v42 ISO'su /veri'den loop ile acilir, initramfs squashfs'i RAM'e kopyalar,
#   ISO'nun isaretindeki boyut + sha256 ile dogrular, ISO'yu ve /veri bolumunu AYIRIR -> kurulum programi acik (atasos.ram=1).
#   - Dokunulan tek sey: /etc/grub.d/47_atasos_kurulum_ram (yeni dosya) + update-grub. p2/p3/p4/p5 ve EFI'ye bu betik dokunmaz.
#   - Kurulum hedefi (kullanici karari 2026-12-05): YALNIZ p4 atasos-kurulu, "Bolumu baskasiyla degistir".
#   - Deneme bitince: sudo bash ~/atasos-122-v42-kurulum-grub.sh kaldir
# Kullanim: sudo bash ~/atasos-122-v42-kurulum-grub.sh [ekle|kaldir]
set -uo pipefail
export LC_ALL=C
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0 ${1:-ekle}"; exit 1; }
G=/etc/grub.d/47_atasos_kurulum_ram
ISO=/veri/atasos-iso/atasos-live-v42.iso; SUR=v42

case "${1:-ekle}" in
kaldir)
    [ -e $G ] || { echo "  $G zaten yok; yapilacak bir sey yok."; exit 0; }
    rm -f $G && update-grub 2>&1 | grep -iE 'error|done' | sed 's/^/  /'
    grep -q "atasOS $SUR Kurulum (ISO" /boot/grub/grub.cfg && echo "  HATA: girdi grub.cfg'de hala var" || echo "  TAMAM: kurulum girdisi kaldirildi."
    exit 0 ;;
ekle) ;;
*) echo "Kullanim: sudo bash $0 [ekle|kaldir]"; exit 1 ;;
esac

[ -f "$ISO" ] && [ -f "$ISO.sha256" ] || { echo "HATA: $ISO ya da .sha256 yok"; exit 1; }
echo "  ISO dogrulaniyor..."; (cd "${ISO%/*}" && sha256sum -c --quiet "${ISO##*/}.sha256") || { echo "HATA: ISO sha256 tutmuyor"; exit 1; }
# ISO'nun initramfs'i ISO dosyasi + RAM kipini biliyor mu? (bilmeyen ISO kurulumu kapali acar)
T=$(mktemp -d); xorriso -osirrox on -indev "$ISO" -extract /boot/initramfs.img $T/i.img >/dev/null 2>&1
zcat $T/i.img 2>/dev/null | cpio -i --quiet --to-stdout init 2>/dev/null | grep -q 'ISO DOSYASI + RAM KIPI' && R=1 || R=0; rm -rf $T
[ $R = 1 ] || { echo "HATA: $ISO initramfs'i ISO dosyasi + RAM kipini bilmiyor (atasos-120 yeniden uretilmeli). Hicbir sey yapilmadi."; exit 1; }
xorriso -indev "$ISO" -find /windows/atasos-kurulum.isaret 2>/dev/null | grep -q isaret || { echo "HATA: ISO'da windows/atasos-kurulum.isaret yok"; exit 1; }
[ -e $G ] && { echo "  UYARI: $G zaten var, ustune yaziliyor:"; grep menuentry $G | sed 's/^/    /'; }
IUUID=$(findmnt -no UUID --target "$ISO"); IMP=$(findmnt -no TARGET --target "$ISO"); IYOL=${ISO#$IMP}
[ -n "$IUUID" ] && [ -n "$IYOL" ] && [ "$IYOL" != "$ISO" ] || { echo "HATA: ISO'nun bolumu/yolu bulunamadi"; exit 1; }
command -v update-grub >/dev/null || { echo "HATA: update-grub yok"; exit 1; }
cat > $G <<EOF
#!/bin/sh
exec tail -n +3 \$0
menuentry "atasOS $SUR Kurulum (ISO dosyasindan, RAM)" --class atasos {
    insmod part_gpt
    insmod ext2
    insmod iso9660
    insmod loopback
    insmod all_video
    insmod gfxterm
    set gfxpayload=keep
    search --no-floppy --fs-uuid --set=root $IUUID
    loopback loop $IYOL
    linux (loop)/boot/vmlinuz loglevel=4 atasos.iso=$IYOL atasos.ram=1
    initrd (loop)/boot/initramfs.img
}
EOF
chmod 755 $G
update-grub 2>&1 | grep -iE 'error|done' | sed 's/^/  /'
grep -n 'menuentry "atasOS' /boot/grub/grub.cfg | sed 's/^/  /'
grep -q "atasOS $SUR Kurulum (ISO" /boot/grub/grub.cfg && echo "  TAMAM: yeniden baslatinca GRUB menusunde 'atasOS $SUR Kurulum (ISO dosyasindan, RAM)' sec." || { echo "  HATA: girdi grub.cfg'ye girmedi"; exit 1; }
echo "  Deneme bitince: sudo bash $0 kaldir"
