#!/usr/bin/env bash
# atasos-123: p4'teki (atasos-kurulu, v35) KULLANICI DOSYALARINI ve FLATPAK UYGULAMALARINI /veri'ye yedekler.
#   v42 p4'e kurulmadan ONCE calistirilir (kurulum p4'u bastan bicimlendirir). Sonra atasos-124 yeni kuruluma geri koyar.
#   - p4 SALT-OKUNUR loop ile baglanir (atasos-guvenli-bagla.sh; ro,noload ile DOGRUDAN baglanmaz). p4'e HICBIR SEY yazilmaz.
#   - kopyalananlar: /home (tum kullanicilar), /var/lib/flatpak (sistem geneli Flatpak uygulamalari + calisma ortamlari),
#     /etc/passwd ve /etc/group (yalniz kullanici adlari/kimlikleri icin; PAROLA dosyasi /etc/shadow KOPYALANMAZ).
#   - hedef: /veri/atasos-yedek/p4-v35-<tarih>/ (yeni klasor; hicbir sey silinmez, --delete yok)
# Kullanim (Konsole'da, v42 ISO uretimi BITTIKTEN sonra): sudo bash /home/eren/atasos-123-p4-yedek.sh
set -uo pipefail
export LC_ALL=C
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0"; exit 1; }
. "$(dirname "$(readlink -f "$0")")/atasos-guvenli-bagla.sh" || { echo "HATA: atasos-guvenli-bagla.sh yok"; exit 1; }
exec 9>/run/atasos-betik.lock
flock -n 9 || { echo "  Baska bir atasOS betigi calisiyor (ISO uretimi?). O bitince tekrar calistir. Hicbir sey yapilmadi."; exit 1; }
D=/dev/nvme0n1p4
M=/mnt/atasos-p4-yedek
H=/veri/atasos-yedek/p4-v35-$(date +%Y%m%d-%H%M)
[ "$(blkid -o value -s LABEL $D)" = atasos-kurulu ] || { echo "HATA: $D etiketi 'atasos-kurulu' degil. Hicbir sey yapilmadi."; exit 1; }
[ "$(blkid -o value -s UUID $D)" = 10ac4657-4ffc-4740-932e-471ff87be841 ] || { echo "HATA: $D UUID beklenen degil. Hicbir sey yapilmadi."; exit 1; }
grep -q "^$D " /proc/mounts && { echo "HATA: $D zaten bagli; once ayir. Hicbir sey yapilmadi."; exit 1; }
[ -d /veri/atasos-iso ] && mountpoint -q /veri || { echo "HATA: /veri bagli degil"; exit 1; }
[ -e "$H" ] && { echo "HATA: $H zaten var"; exit 1; }
guvenli_bagla $D $M okuma || exit 1
trap 'guvenli_ayir $M' EXIT

echo "########## 1/3  p4'TE NE VAR ##########"
echo "  surum: $(grep -h '^PRETTY_NAME=\|^VERSION=' $M/etc/os-release 2>/dev/null | tr '\n' ' ')"
echo "  kullanicilar (uid>=1000): $(awk -F: '$3>=1000 && $3<60000{printf "%s(%s) ", $1, $6}' $M/etc/passwd)"
for d in $M/home/*/; do [ -d "$d" ] && echo "  ev: ${d#$M} $(du -sh "$d" 2>/dev/null | cut -f1)"; done
echo "  sistem Flatpak uygulamalari: $(ls $M/var/lib/flatpak/app 2>/dev/null | tr '\n' ' ' || true)"
echo "  /var/lib/flatpak: $(du -sh $M/var/lib/flatpak 2>/dev/null | cut -f1)"
for d in $M/home/*/.local/share/flatpak/app; do [ -d "$d" ] && echo "  kullanici Flatpak (${d#$M/home/}): $(ls "$d" | tr '\n' ' ')"; done
GEREK=$(du -sbc $M/home $M/var/lib/flatpak 2>/dev/null | tail -1 | cut -f1)
BOS=$(df -B1 --output=avail /veri | tail -1)
echo "  yedeklenecek: $((GEREK/1024/1024)) MB, /veri'de bos: $((BOS/1024/1024)) MB"
[ "$GEREK" -lt $((BOS - 10*1024*1024*1024)) ] || { echo "HATA: /veri'de yer yetmiyor (10 GB pay birakilir)"; exit 1; }

echo
echo "########## 2/3  YEDEK -> $H ##########"
mkdir -p "$H/etc"
rsync -aHAX --numeric-ids $M/home/ "$H/home/" || { echo "HATA: /home kopyalanamadi"; exit 1; }
if [ -d $M/var/lib/flatpak ]; then rsync -aHAX --numeric-ids $M/var/lib/flatpak/ "$H/flatpak-sistem/" || { echo "HATA: flatpak kopyalanamadi"; exit 1; }; fi
cp -a $M/etc/passwd $M/etc/group "$H/etc/"
[ -f $M/etc/os-release ] && cp -a $M/etc/os-release "$H/etc/"
chmod 700 "$H"

echo
echo "########## 3/3  DOGRULAMA ##########"
H1=0
for k in home var/lib/flatpak; do
    [ -d $M/$k ] || continue
    h=$([ $k = home ] && echo home || echo flatpak-sistem)
    a=$(find $M/$k | wc -l); b=$(find "$H/$h" | wc -l)
    [ "$a" = "$b" ] && echo "  $k: $a oge, kopya ayni sayida" || { echo "  $k: kaynak $a, kopya $b <<<"; H1=1; }
done
[ -s "$H/etc/passwd" ] && ! [ -e "$H/etc/shadow" ] && echo "  etc: passwd + group (parola dosyasi YOK)" || H1=1
echo "  boyut: $(du -sh "$H" | cut -f1)"
[ $H1 = 0 ] && echo "  TAMAM. Yedek: $H  (p4'e yazilmadi)" || { echo "  SORUN VAR; kurulumdan once bana goster."; exit 1; }
