#!/usr/bin/env bash
# atasos-129: kurulu atasOS bolumunu (p4) 30 GiB'tan 100 GiB'a buyutur; yer /veri'nin (p3) SONUNDAN alinir.
#   Disk duzeni: p1 EFI | p3 /veri | p4 atasOS | p2 Kubuntu | p5 atasOS kaynaklari. p4, p3 ile p2 arasinda.
#   Yontem: p4'un dosya sistemi BLOK BLOK yeni baslangicina tasinir (eski ve yeni yer ORTUSMEZ), UUID ve PARTUUID AYNI kalir
#   -> acilis menusu (root=PARTUUID), fstab ve EFI girdisi degismez; sonra dosya sistemi 100 GiB'a genisletilir.
# Adimlar ve korumalar:
#   1) Denetim: p3/p4 UUID, p4 PARTUUID, p3->p4->p2 bitisik, p4 bagli degil, /veri'de yer, sarj kablosu. Plan + 'evet'.
#      Bolum tablosu once dosyaya yedeklenir.
#   2) /veri ayrilir (kullanan program varsa DURUR), e2fsck -f.
#   3) /veri dosya sistemi kucultulur (resize2fs; yeni bolumden 1 GiB kucuk).
#   4) p4 e2fsck -f; p4 ham olarak yeni yerine kopyalanir (dd), iki kopyanin sha256'si karsilastirilir.
#   5) Bolum tablosu: p3 kisalir, p4 yeni baslangicla 100 GiB olur (PARTUUID ayni oldugu denetlenir).
#   6) p4: e2fsck + resize2fs (100 GiB) + e2fsck; p3: e2fsck + resize2fs (bolumu doldurur); /veri baglanir;
#      dosya sayisi ve ISO sha256'si oncesiyle karsilastirilir.
#   p1 EFI, p2 Kubuntu, p5 atasOS kaynaklari DEGISMEZ. Islem sirasinda bilgisayari KAPATMA (sarj kablosu takili olsun).
# Kullanim (Konsole'da): sudo bash /home/eren/atasos-129-p4-100gb.sh
set -uo pipefail
export LC_ALL=C
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0"; exit 1; }
exec 9>/run/atasos-betik.lock
flock -n 9 || { echo "  Baska bir atasOS betigi calisiyor. Hicbir sey yapilmadi."; exit 1; }
LOG=/home/eren/atas3-loglar/atasos-129-p4-100gb.log
exec > >(tee -a "$LOG") 2>&1
echo "########## atasOS 129: p4 (atasOS) 100 GiB  ($(date '+%F %T')) ##########"

D=/dev/nvme0n1; P3=${D}p3; P4=${D}p4; B=/sys/block/nvme0n1
UUID3=da6d2d2f-b9b3-41e5-9de9-f7cfeebfe291
UUID4=1fd3119c-6709-4682-829e-0df8eb837ebb
PUUID4=b5b0db7d-dce0-493b-a2d1-40229b6d568f
HEDEF_GIB=100
GUVENLIK=$((1024*1024*1024))
YEDEK=/home/eren/atas3-loglar/bolum-tablosu-129-$(date +%Y%m%d-%H%M%S).sfdisk
dur(){ echo; echo "  DURDU: $*"; echo "  Kayit: $LOG"; exit 1; }
veri_bagla(){ mountpoint -q /veri || mount /veri && echo "  /veri baglandi" || echo "  UYARI: /veri baglanamadi (mount /veri)"; }
gib(){ echo "$(( $1*512/1024/1024/1024 )) GiB"; }

echo
echo "########## 1/6  DENETIM ##########"
[ "$(blkid -s UUID -o value $P3)" = $UUID3 ] && [ "$(blkid -s LABEL -o value $P3)" = veri ] || dur "$P3 beklenen /veri bolumu degil"
[ "$(blkid -s UUID -o value $P4)" = $UUID4 ] || dur "$P4 beklenen atasOS v42 kurulumu degil (UUID)"
[ "$(blkid -s PARTUUID -o value $P4)" = $PUUID4 ] || dur "$P4 PARTUUID beklenen degil"
[ "$(blkid -p -s PTTYPE -o value $D 2>/dev/null)" = gpt ] || dur "$D GPT degil"
[ "$(cat $B/queue/logical_block_size)" = 512 ] || dur "sektor boyutu 512 degil"
grep -q "^$P4 " /proc/mounts && dur "$P4 bagli; once ayir"
S3=$(cat $B/nvme0n1p3/start); N3=$(cat $B/nvme0n1p3/size)
S4=$(cat $B/nvme0n1p4/start); N4=$(cat $B/nvme0n1p4/size); S2=$(cat $B/nvme0n1p2/start)
[ $((S3+N3)) -eq $S4 ] && [ $((S4+N4)) -eq $S2 ] || dur "p3 -> p4 -> p2 bitisik degil (p3 son $((S3+N3)), p4 $S4..$((S4+N4)), p2 $S2)"
HS=$((HEDEF_GIB*1024*1024*2))
S4Y=$(( (S2-HS)/2048*2048 )); N4Y=$((S2-S4Y)); N3Y=$((S4Y-S3))
[ $N4Y -ge $HS ] && [ $S4Y -lt $S4 ] && [ $N3Y -gt 0 ] || dur "hesap hatasi (S4Y=$S4Y N4Y=$N4Y N3Y=$N3Y)"
[ $((S4Y+N4)) -le $S4 ] || dur "eski ve yeni p4 yeri ORTUSUYOR (S4Y+N4=$((S4Y+N4)) > S4=$S4); ham kopya guvenli degil"
BS=$(dumpe2fs -h $P3 2>/dev/null | awk -F: '/^Block size/{gsub(/ /,"",$2);print $2}'); [ "$BS" = 4096 ] || dur "p3 blok boyutu 4096 degil"
FSHEDEF=$(( (N3Y*512 - GUVENLIK) / 4096 ))
KUL=$(df -B1 --output=used /veri | tail -1)
[ $((KUL + 20*1024*1024*1024)) -lt $((FSHEDEF*4096)) ] || dur "/veri'de yeterli bos yer yok (kullanilan $((KUL/1024/1024/1024)) GiB, yeni boyut $((FSHEDEF*4096/1024/1024/1024)) GiB, 20 GiB pay)"
AC=$(cat /sys/class/power_supply/A*/online 2>/dev/null | head -1)
[ "$AC" = 1 ] || dur "sarj kablosu takili degil (AC online=$AC). Kabloyu tak, tekrar calistir. Hicbir sey degismedi."
echo "  p3 /veri : baslangic $S3, $(gib $N3) -> $(gib $N3Y)  (kullanilan $((KUL/1024/1024/1024)) GiB)"
echo "  p4 atasOS: baslangic $S4 -> $S4Y, $(gib $N4) -> $(gib $N4Y)  (UUID $UUID4, PARTUUID $PUUID4 AYNI kalir)"
echo "  p1 EFI, p2 Kubuntu, p5 atasOS kaynaklari DEGISMEZ."
sfdisk -d $D > "$YEDEK" && chown eren:eren "$YEDEK" && echo "  bolum tablosu yedegi: $YEDEK" || dur "bolum tablosu yedeklenemedi"
echo
read -r -p "  /veri $(( (N3-N3Y)*512/1024/1024/1024 )) GiB kucultulsun, atasOS 100 GiB olsun mu? Bilgisayar islem bitene kadar acik kalmali. 'evet' yaz: " C
C=$(printf '%s' "$C" | tr -d '[:space:]' | sed 's/E/e/g; s/V/v/g; s/T/t/g')
[ "$C" = evet ] || { echo "  Iptal. Hicbir sey degismedi."; exit 0; }

echo
echo "########## 2/6  /veri AYRILIYOR + DENETIM ##########"
SAYI_ONCE=$(find /veri -xdev 2>/dev/null | wc -l); echo "  dosya+klasor sayisi (once): $SAYI_ONCE"
ISO=$(ls -1 /veri/atasos-iso/atasos-live-v*.iso 2>/dev/null | sort -V | tail -1)
KULLANAN=$(fuser -m /veri 2>/dev/null | tr -s ' ')
if [ -n "${KULLANAN// /}" ]; then
    echo "  /veri'yi kullanan programlar:"; ps -o pid=,comm= -p $(echo $KULLANAN | tr ' ' ',') 2>/dev/null | sed 's/^/    /'
    dur "once bu programlari kapat, sonra tekrar calistir. Hicbir sey degismedi."
fi
sync; umount /veri || dur "/veri ayrilamadi. Hicbir sey degismedi."
echo "  /veri ayrildi"
e2fsck -f -p $P3; R=$?; [ $R -le 1 ] || { veri_bagla; dur "/veri e2fsck hata kodu $R. Hicbir sey degismedi."; }
e2fsck -f -p $P4; R=$?; [ $R -le 1 ] || { veri_bagla; dur "atasOS (p4) e2fsck hata kodu $R. Hicbir sey degismedi."; }
echo "  iki dosya sistemi de temiz"

echo
echo "########## 3/6  /veri KUCULTULUYOR (resize2fs) ##########"
echo "  hedef: $FSHEDEF blok ($((FSHEDEF*4096/1024/1024/1024)) GiB)"
resize2fs -p $P3 $FSHEDEF || { e2fsck -f -p $P3; veri_bagla; dur "resize2fs basarisiz. Bolum tablosu DEGISMEDI."; }
FSB=$(dumpe2fs -h $P3 2>/dev/null | awk -F: '/^Block count/{gsub(/ /,"",$2);print $2}')
[ $((S3*512 + FSB*4096)) -le $((S4Y*512)) ] || { veri_bagla; dur "/veri dosya sistemi yeni p4 baslangicina tasiyor. Bolum tablosu DEGISMEDI."; }
echo "  /veri dosya sistemi: $((FSB*4096/1024/1024/1024)) GiB, sonu yeni p4 baslangicindan once"

echo
echo "########## 4/6  atasOS (p4) YENI YERINE KOPYALANIYOR ##########"
dd if=$P4 of=$D bs=1M seek=$((S4Y/2048)) count=$((N4/2048)) conv=fsync,notrunc status=progress || { veri_bagla; dur "dd basarisiz. Bolum tablosu DEGISMEDI; p4 eski yerinde saglam."; }
echo "  sha256 karsilastiriliyor (eski ve yeni yer, $(gib $N4))..."
HE=$(dd if=$P4 bs=1M count=$((N4/2048)) status=none | sha256sum | cut -d' ' -f1)
HY=$(dd if=$D bs=1M skip=$((S4Y/2048)) count=$((N4/2048)) status=none | sha256sum | cut -d' ' -f1)
[ "$HE" = "$HY" ] || { veri_bagla; dur "kopya eski bolumle AYNI DEGIL. Bolum tablosu DEGISMEDI; p4 eski yerinde saglam."; }
echo "  kopya birebir ayni (${HE:0:16}...)"

echo
echo "########## 5/6  BOLUM TABLOSU ##########"
printf '%s,%s\n' $S3 $N3Y | sfdisk --no-reread --no-tell-kernel -N 3 $D >/dev/null || { veri_bagla; dur "p3 kisaltilamadi. Yedek: $YEDEK"; }
printf '%s,%s\n' $S4Y $N4Y | sfdisk --no-reread --no-tell-kernel -N 4 $D >/dev/null || dur "p4 tasinamadi! p3 kisaltildi (veri guvende). Bolum tablosu yedegi: $YEDEK - bana goster."
partx -u --nr 3 $D; partx -u --nr 4 $D; udevadm settle
[ "$(cat $B/nvme0n1p3/size)" = $N3Y ] && [ "$(cat $B/nvme0n1p4/start)" = $S4Y ] && [ "$(cat $B/nvme0n1p4/size)" = $N4Y ] \
    || dur "cekirdek yeni tabloyu gormedi; bilgisayari yeniden baslat ve bana bu kaydi goster"
P4U=$(blkid -p -s PART_ENTRY_UUID -o value $P4)
[ "$P4U" = $PUUID4 ] || { sfdisk --part-uuid $D 4 $PUUID4 && partx -u --nr 4 $D && udevadm settle; P4U=$(blkid -p -s PART_ENTRY_UUID -o value $P4); }
[ "$P4U" = $PUUID4 ] && echo "  p4 PARTUUID ayni: $P4U" || dur "p4 PARTUUID degisti ($P4U); acilis menusu guncellenmeli - bana goster"
sfdisk -l $D | grep -E "^$D" | sed 's/^/  /'

echo
echo "########## 6/6  DOSYA SISTEMLERI GENISLETILIYOR ##########"
e2fsck -f -p $P4; R=$?; [ $R -le 1 ] || dur "p4 e2fsck (yeni yer) hata kodu $R; bana goster"
[ "$(blkid -s UUID -o value $P4)" = $UUID4 ] || dur "p4 UUID beklenen degil"
resize2fs $P4 && e2fsck -f -n $P4 >/dev/null 2>&1 && echo "  atasOS: $(dumpe2fs -h $P4 2>/dev/null | awk -F: '/^Block count/{gsub(/ /,"",$2); printf "%d GiB", $2*4096/1024/1024/1024}'), temiz" || echo "  UYARI: p4 genisletme/denetim uyari verdi"
e2fsck -f -p $P3; R=$?; [ $R -le 1 ] || dur "/veri e2fsck (kucultme sonrasi) hata kodu $R. /veri BAGLANMADI; bana goster."
resize2fs $P3 || echo "  UYARI: /veri bolumu doldurmadi"
veri_bagla
SAYI_SONRA=$(find /veri -xdev 2>/dev/null | wc -l)
echo "  /veri dosya+klasor sayisi: once $SAYI_ONCE, sonra $SAYI_SONRA $( [ "$SAYI_ONCE" = "$SAYI_SONRA" ] && echo '(AYNI)' || echo '<<< FARKLI')"
if [ -n "$ISO" ] && [ -f "$ISO.sha256" ]; then (cd "${ISO%/*}" && sha256sum -c "${ISO##*/}.sha256" 2>&1 | sed 's/^/  ISO: /'); fi
df -h /veri | tail -1 | sed 's/^/  /'
echo
echo "  TAMAM. atasOS'u acip dene (df -h /). Kayit: $LOG"
