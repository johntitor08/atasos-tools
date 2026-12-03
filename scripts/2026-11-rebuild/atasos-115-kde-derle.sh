#!/usr/bin/env bash
# atasos-115: v40 KDE yigini (Qt 6.12.1 / KF 6.32 / Plasma 6.6.7 / Gear 26.08.3) DERLEYICISI. Plan: atasos-tools/docs/notes/v40-plan.md
#   - p5 SALT-OKUNUR (losetup -r) baglanir; uzerine KALICI bir overlay (/veri/atasos-paket/v40/kok, ust katman v40/ust).
#     p5'e HICBIR SEY yazilmaz. Katman --sifirla verilmedikce SILINMEZ: yarida kalan calisma kaldigi yerden surer.
#   - sira: /veri/atasos-paket/v40/sira.txt (satir = tarif adi [v40/tarifler/<ad>/tarif] ya da 'kanal:<paket-dosya-koku>'
#     [82'de derlenmis, /veri/atasos-paket/paketler'deki dogrulanmis paket, or. kanal:wayland-1.26.0-1]); # yorum.
#   - paket v40/paketler/'de (SHA256SUMS'u tutuyorsa) YENIDEN DERLENMEZ; katmanda kurulu degilse kurulur.
#   - kaynaklar /veri/atasos-paket/v40/DOGRULANMIS.txt'teki sha256 ile denetlenir (tarifte yalin dosya adi).
#   - her paket: yasak yol, RPATH sizintisi, v40 paketleri arasi ortak dosya; tarifte duman() varsa katmanda calistirilir.
#   - ILK HATADA DURUR.
# Kullanim (Konsole'da): sudo bash /home/eren/atasos-115-kde-derle.sh [--sifirla] [--kadar <ad>]
#   --sifirla   : katmani bastan kur (v40/paketler'deki paketler korunur, yeniden kurulur)
#   --kadar ad  : sirada <ad> dahil oraya kadar calis, sonra dur
set -uo pipefail
export LC_ALL=C
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0"; exit 1; }
. "$(dirname "$(readlink -f "$0")")/atasos-guvenli-bagla.sh" || { echo "HATA: atasos-guvenli-bagla.sh yok"; exit 1; }
exec 9>/run/atasos-betik.lock
flock -n 9 || { echo "  Baska bir atasOS betigi calisiyor. Hicbir sey yapilmadi."; exit 1; }
P=/veri/atasos-paket; V=$P/v40
A=/mnt/atasos; K=$V/kok; U=$V/ust; W=$V/is; PK=$V/paketler; TR=$V/tarifler; KN=/veri/atasos-iso/kanal
SIRA=$V/sira.txt; DOG=$V/DOGRULANMIS.txt
LOG=$V/derleme-$(date +%Y%m%d-%H%M).log
SIFIRLA=0; KADAR=""
while [ $# -gt 0 ]; do case $1 in --sifirla) SIFIRLA=1;; --kadar) KADAR=${2:-}; shift;; *) echo "bilinmeyen secenek: $1"; exit 1;; esac; shift; done
[ -s "$SIRA" ] || { echo "HATA: $SIRA yok"; exit 1; }
[ -s "$DOG" ] || { echo "HATA: $DOG yok"; exit 1; }
grep -q '^/dev/nvme0n1p5 ' /proc/mounts && { echo "  p5 baska bir yerde bagli; once ayir. Hicbir sey yapilmadi."; exit 1; }
[ "$(sha256sum $KN/atspkg-0.3.0 2>/dev/null | cut -d' ' -f1)" = 9fd185ccca487009508847ce0b3ac15efeabb11dc4c012e62b93db585b634049 ] \
    || { echo "HATA: $KN/atspkg-0.3.0 yok/bozuk"; exit 1; }
[ -s $KN/depo-anahtari.gpg ] || { echo "HATA: $KN/depo-anahtari.gpg yok"; exit 1; }
mapfile -t ISLER < <(sed 's/#.*//; s/[[:space:]]*$//; /^$/d' "$SIRA")
[ -z "$KADAR" ] || printf '%s\n' "${ISLER[@]}" | grep -qx "$KADAR" || { echo "HATA: --kadar $KADAR sirada yok"; exit 1; }
# tum tariflerin kaynaklari once denetlenir (agir isten once)
for is in "${ISLER[@]}"; do
    case $is in kanal:*) continue;; esac
    [ -f "$TR/$is/tarif" ] || { echo "HATA: tarif yok: $TR/$is/tarif"; exit 1; }
    s=$(bash -c '. "$1"; printf "%s\n" "${source[@]}"' _ "$TR/$is/tarif") || { echo "HATA: tarif okunamadi: $is"; exit 1; }
    for f in $s; do
        case "$f" in *://*) echo "HATA: $is tarifi internetten indiriyor ($f)"; exit 1;; esac
        n=$(awk -v f="$f" '{b=$2; sub(/.*\//,"",b)} b==f' "$DOG" | wc -l)
        [ "$n" = 1 ] || { echo "HATA: $f DOGRULANMIS.txt'te ${n} kez (1 olmali). Hicbir sey yapilmadi."; exit 1; }
    done
done

mkdir -p $A $K $U $W $PK; touch $PK/SHA256SUMS
guvenli_bagla /dev/nvme0n1p5 $A || exit 1
temizle(){
    cd /
    for m in $K/mnt/tarifler $K/mnt/kanal $K/tmp $K/sys $K/proc $K/dev/pts $K/dev $K; do mountpoint -q "$m" && umount "$m"; done
    guvenli_ayir $A || echo "  UYARI: p5 ayrilamadi"
    chown -R 1000:1000 $PK $TR "$LOG" 2>/dev/null; true; }
trap temizle EXIT
exec > >(tee -a "$LOG") 2>&1
echo "########## atasOS 115: v40 KDE yigini  ($(date '+%F %T'))  is: ${#ISLER[@]}${KADAR:+  (--kadar $KADAR)} ##########"
if [ $SIFIRLA = 1 ]; then rm -rf "$U" "$W"; mkdir -p "$U" "$W"; echo "  katman SIFIRLANDI"; fi
mount -t overlay overlay -o lowerdir=$A,upperdir=$U,workdir=$W $K || { echo "HATA: overlay (ust katman p5'in baska bir surumunden kalmis olabilir: --sifirla)"; exit 1; }
install -m 755 $KN/atspkg-0.3.0 $K/usr/bin/atspkg
install -d $K/usr/share/atspkg; install -m 644 $KN/depo-anahtari.gpg $K/usr/share/atspkg/depo-anahtari.gpg
rm -f $K/etc/resolv.conf; cat /etc/resolv.conf > $K/etc/resolv.conf
mkdir -p $K/run $K/mnt/tarifler $K/mnt/kanal && : > $K/run/atasos-82-katman   # isaret: kancalar GRUB/sysctl gibi sistem islerinden kacinir
mount --bind /dev $K/dev; mount --bind /dev/pts $K/dev/pts; mount -t proc proc $K/proc; mount -t sysfs sysfs $K/sys
mount -t tmpfs -o size=6G tmpfs $K/tmp
mount --bind $TR $K/mnt/tarifler; mount --bind -o ro $P/paketler $K/mnt/kanal
cr(){ chroot $K /usr/bin/env -i HOME=/root TERM=${TERM:-dumb} LC_ALL=C LANG=C PATH=/usr/bin:/usr/sbin:/bin:/sbin "$@"; }
kurulu_mu(){   # $1 ad, $2 surum-yayin -> katmanda tam bu surum kurulu mu
    local d=$K/var/lib/atspkg/db/$1/PKGINFO
    [ -f "$d" ] && [ "$(sed -n 's/^version = //p' $d)-$(sed -n 's/^release = //p' $d)" = "$2" ]; }
sha_tutar(){ local h; h=$(awk -v f="${2##*/}" '$2==f{print $1}' "$1"); [ -n "$h" ] && [ "$(sha256sum "$2" | cut -d' ' -f1)" = "$h" ]; }
echo "  katman: $K (alt: p5 salt-okunur, ust: $U)  atspkg: $(cr atspkg surum)"

H=0; B0=$(date +%s)
for is in "${ISLER[@]}"; do
    case $is in
    kanal:*)
        f=$P/paketler/${is#kanal:}.atspkg.tar.zst
        [ -f "$f" ] && sha_tutar $P/paketler/SHA256SUMS "$f" || { echo "HATA: $f yok ya da SHA256SUMS tutmuyor"; H=1; break; }
        ad=$(tar -xOf "$f" .PKGINFO | sed -n 's/^name = //p'); sr=$(tar -xOf "$f" .PKGINFO | awk '/^version = /{v=$3} /^release = /{r=$3} END{print v"-"r}')
        if kurulu_mu "$ad" "$sr"; then echo "  hazir (kanal): $ad $sr"
        else cr atspkg kur "/mnt/kanal/${f##*/}" > $V/kur-$ad.log 2>&1 || { echo "HATA: $ad kurulamadi:"; tail -n 6 $V/kur-$ad.log | sed 's/^/    /'; H=1; break; }
             echo "  kuruldu (kanal): $ad $sr"; fi ;;
    *)
        D=$TR/$is
        sr=$(bash -c '. "$1"; echo "$version-$release"' _ "$D/tarif"); ad=$(bash -c '. "$1"; echo "$name"' _ "$D/tarif")
        PF=$PK/$ad-$sr.atspkg.tar.zst
        if [ -f "$PF" ] && sha_tutar $PK/SHA256SUMS "$PF"; then
            if kurulu_mu "$ad" "$sr"; then echo "  hazir: $ad $sr"
            else cp -f "$PF" $K/tmp/ && cr atspkg kur "/tmp/${PF##*/}" > $D/kurulum.log 2>&1 || { echo "HATA: $ad kurulamadi:"; tail -n 6 $D/kurulum.log | sed 's/^/    /'; H=1; break; }
                 rm -f "$K/tmp/${PF##*/}"; echo "  kuruldu (onceden derlenmis): $ad $sr"; fi
        else
            for f in $(bash -c '. "$1"; printf "%s\n" "${source[@]}"' _ "$D/tarif"); do
                y=$(awk -v f="$f" '{b=$2; sub(/.*\//,"",b)} b==f{print $2}' "$DOG"); h=$(awk -v f="$f" '{b=$2; sub(/.*\//,"",b)} b==f{print $1}' "$DOG")
                [ -f "$V/kaynak/$y" ] && [ "$(sha256sum "$V/kaynak/$y" | cut -d' ' -f1)" = "$h" ] || { echo "HATA: kaynak $f ($y) sha256 tutmuyor"; H=1; break 2; }
                [ -f "$D/$f" ] && [ "$(sha256sum "$D/$f" | cut -d' ' -f1)" = "$h" ] || cp -f "$V/kaynak/$y" "$D/$f"
            done
            F=$D/$ad-$sr.atspkg.tar.zst; B=$(date +%s)
            # derleme izi: tarifin derlemeyi etkileyen kismi (duman() HARIC) + kancalar + kaynaklar degismediyse ve paket duruyorsa
            # (or. yalniz duman testinde kalmisti) yeniden DERLENMEZ; denetim/kurulum/duman yeniden yapilir.
            govde=$( { sed '/^duman()/,/^}/d' "$D/tarif"; cat "$D/kancalar" 2>/dev/null; } | sha256sum | cut -d' ' -f1)
            if [ -f "$F" ] && [ -f "$D/.derleme-izi" ] && [ "$(cat "$D/.derleme-izi")" = "$govde $(sha256sum "$F" | cut -d' ' -f1)" ]; then
                echo "== $ad $sr: onceki derleme kullaniliyor (tarif govdesi ayni; denetimler yeniden)"
            else
                rm -f "$D"/*.atspkg.tar.zst "$D/.derleme-izi"
                echo "== $ad $sr derleniyor (kayit: $D/derleme.log)"
                if ! cr atspkg derle /mnt/tarifler/$is > "$D/derleme.log" 2>&1; then
                    echo "  HATA: $ad derlenemedi. Son satirlar:"; grep -E "error|Error|HATA|hata" "$D/derleme.log" | tail -n 12 | sed 's/^/    /'
                    f=$(grep -E '^FAILED: ' "$D/derleme.log" | sed -E 's/^FAILED: //; s/\.o( |$).*/.o/' | sort -u); [ -n "$f" ] && { echo "  derlenemeyen dosyalar ($(echo "$f" | wc -l)):"; echo "$f" | sed 's/^/    /' | head -30; }
                    tail -n 8 "$D/derleme.log" | sed 's/^/    /'; H=1; break
                fi
                [ -f "$F" ] || { echo "  HATA: paket olusmadi"; H=1; break; }
                echo "$govde $(sha256sum "$F" | cut -d' ' -f1)" > "$D/.derleme-izi"
            fi
            # genel denetimler
            yasak=$(tar -tf "$F" | sed 's|^\./||' | grep -E '^(etc/sudoers|etc/passwd|etc/shadow|etc/group)$|^(etc/sudoers\.d|etc/ssl/certs|etc/ssh|tmp|mnt|root|home|run|var/lib/dbus)(/|$)' || true)
            [ -z "$yasak" ] || { echo "  HATA: $ad YASAK YOL:"; echo "$yasak" | head | sed 's/^/      /'; H=1; break; }
            X=$(mktemp -d /run/atasos-115.XXXX); tar -xf "$F" -C "$X"
            rp=$(find "$X" -type f \( -name '*.so*' -o -perm -u+x \) -exec sh -c 'readelf -d "$1" 2>/dev/null | grep -E "R(UN)?PATH" | grep -qE "/mnt/tarifler|/tmp|work/" && echo "$1"' _ {} \; | sed "s|$X/||")
            rm -rf "$X"
            [ -z "$rp" ] || { echo "  HATA: $ad RPATH'te derleme yolu:"; echo "$rp" | head | sed 's/^/      /'; H=1; break; }
            ortak=$(comm -12 <(tar -tf "$F" | sed 's|^\./||; /\/$/d; /^\.PKGINFO$/d; /^\.INSTALL$/d' | sort -u) \
                             <(for o in $PK/*.atspkg.tar.zst; do [ -f "$o" ] || continue; b=${o##*/}; case $b in "$ad"-[0-9]*) continue;; esac
                                   tar -tf "$o" | sed 's|^\./||; /\/$/d; /^\.PKGINFO$/d; /^\.INSTALL$/d'; done | sort -u))
            [ -z "$ortak" ] || { echo "  HATA: $ad baska bir v40 paketiyle ORTAK dosya kuruyor:"; echo "$ortak" | head | sed 's/^/      /'; H=1; break; }
            cr atspkg kur "/mnt/tarifler/$is/${F##*/}" > "$D/kurulum.log" 2>&1 || { echo "  HATA: $ad katmana kurulamadi:"; tail -n 8 "$D/kurulum.log" | sed 's/^/    /'; H=1; break; }
            if bash -c '. "$1"; declare -F duman >/dev/null' _ "$D/tarif"; then
                # duman UTF-8 yerel ayarla (Qt/KDE araclari C yerelinde ilk satira uyari basiyor)
                if ! chroot $K /usr/bin/env -i HOME=/root TERM=${TERM:-dumb} LC_ALL=C.UTF-8 LANG=C.UTF-8 PATH=/usr/bin:/usr/sbin:/bin:/sbin \
                        bash -c ". /mnt/tarifler/$is/tarif; duman" > "$D/duman.log" 2>&1; then
                    echo "  HATA: $ad duman testi basarisiz:"; tail -n 10 "$D/duman.log" | sed 's/^/    /'; H=1; break; fi
                sed 's/^/    /' "$D/duman.log" | tail -n 6
            fi
            rm -f "$D/.derleme-izi"; mv -f "$F" "$PF"; sed -i "\|  ${PF##*/}\$|d" $PK/SHA256SUMS; (cd $PK && sha256sum "${PF##*/}" >> SHA256SUMS)
            rm -rf "$D/work"
            echo "  tamam: $ad $sr ($(du -h "$PF" | cut -f1), $(( ($(date +%s)-B)/60 )) dk)"
        fi ;;
    esac
    [ -n "$KADAR" ] && [ "$is" = "$KADAR" ] && { echo "  --kadar $KADAR: durduruldu"; break; }
done
echo
echo "  sure: $(( ($(date +%s)-B0)/60 )) dk | v40 paket: $(ls $PK/*.atspkg.tar.zst 2>/dev/null | wc -l) | kayit: $LOG"
[ $H -eq 0 ] && echo "  TAMAM." || { echo "  DURDU (hata). Duzeltip ayni komutla yeniden calistir: biten paketler atlanir."; exit 1; }
