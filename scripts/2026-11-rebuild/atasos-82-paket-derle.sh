#!/usr/bin/env bash
# atasos-82: guncelleme kanali paketlerini (atspkg .atspkg.tar.zst) atasOS'un KENDI ortaminda derler ve dener.
#   - p5 SALT-OKUNUR baglanir; uzerine gecici bir overlay (/veri/atasos-paket/kok) kurulur. p5'e HICBIR SEY yazilmaz.
#   - kaynak arsivleri /veri/atasos-paket/kaynak/DOGRULANMIS.txt'teki sha256 ile denetlenir (imzalari Claude dogruladi)
#   - her tarif chroot icinde 'atspkg derle' ile paketlenir (atspkg 0.3.1: Electron .desktop'larina env GDK_SCALE=1)
#   - paket denetimi: yasak yollar (/etc/sudoers, /etc/ssl/openssl.cnf ...), setuid, derleme yolu sizintisi (RPATH)
#   - DUMAN TESTI: paketler ayni GECICI katmana 'atspkg kur' ile kurulur, sonra openssl/curl/sudo calistirilir,
#     curl ile archive.org'a TLS baglantisi denenir. Katman bir sonraki calismada silinir.
#   - cikti: /veri/atasos-paket/paketler/*.atspkg.tar.zst (+ sha256)
# Kullanim (Konsole'da): sudo bash /home/eren/atasos-82-paket-derle.sh [openssl curl sudo]
set -uo pipefail
export LC_ALL=C
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0"; exit 1; }
. "$(dirname "$(readlink -f "$0")")/atasos-guvenli-bagla.sh" || { echo "HATA: atasos-guvenli-bagla.sh yok"; exit 1; }
exec 9>/run/atasos-betik.lock
flock -n 9 || { echo "  Baska bir atasOS betigi calisiyor. Hicbir sey yapilmadi."; exit 1; }
P=/veri/atasos-paket
A=/mnt/atasos
K=$P/kok; U=$P/ust; W=$P/is
KN=/veri/atasos-iso/kanal
LOG=$P/derleme-$(date +%Y%m%d-%H%M).log
PAKETLER=("$@"); [ ${#PAKETLER[@]} -gt 0 ] || PAKETLER=(openssl curl sudo)
# bagimlilik sirasi: her paket derlenir derlenmez gecici katmana kurulur, sonrakiler ona karsi derlenir (nss -> nspr+sqlite)
SIRA=(openssl curl sudo expat zlib xz dbus libxml2 libxslt libpng libarchive libtasn1 gnutls glib wayland-protocols wayland libinput nspr sqlite nss libcups python git libjpeg-turbo freetype harfbuzz libx11 libxrender libxi libxtst libxpm libfontenc libxfont2 xorg-server xwayland ffmpeg pipewire polkit polkit-kde-agent upower kcoreaddons konsole dolphin openssh linux atasos-xdg-open xdg-desktop-portal xdg-desktop-portal-kde fastfetch atasos-masaustu os-prober atasos-guncelleme)
S2=(); for s in "${SIRA[@]}"; do for p in "${PAKETLER[@]}"; do [ "$p" = "$s" ] && S2+=("$p"); done; done
for p in "${PAKETLER[@]}"; do [[ " ${SIRA[*]} " == *" $p "* ]] || S2+=("$p"); done
PAKETLER=("${S2[@]}")
for p in "${PAKETLER[@]}"; do
    case $p in nss) for d in nspr sqlite; do [[ " ${PAKETLER[*]} " == *" $d "* ]] || { echo "HATA: nss icin $d de ayni calismada derlenmeli (sira: nspr sqlite nss)"; exit 1; }; done ;; esac
done
grep -q '^/dev/nvme0n1p5 ' /proc/mounts && { echo "  p5 baska bir yerde bagli; once ayir. Hicbir sey yapilmadi."; exit 1; }
[ "$(sha256sum $KN/atspkg-0.3.1 2>/dev/null | cut -d' ' -f1)" = cc9062e27607cca8a3d194342af68107d12e2805abad0b6469ba78cf634f855a ] \
    || { echo "HATA: $KN/atspkg-0.3.1 yok/bozuk (atasos-tools: scripts/2026-11-rebuild/atspkg-0.3.1)"; exit 1; }
[ -s $KN/depo-anahtari.gpg ] || { echo "HATA: $KN/depo-anahtari.gpg yok"; exit 1; }

# kaynak denetimi (agir isten once)
declare -A KAYNAK
for p in "${PAKETLER[@]}"; do
    T=$P/tarifler/$p/tarif
    [ -f "$T" ] || { echo "HATA: tarif yok: $T"; exit 1; }
    s=$(bash -c '. "$1"; printf "%s\n" "${source[@]}"' _ "$T") || { echo "HATA: tarif okunamadi: $T"; exit 1; }
    for f in $s; do
        case "$f" in *://*) echo "HATA: $p tarifi kaynagi internetten indiriyor ($f); dogrulanmis yerel arsiv olmali"; exit 1;; esac
        h=$(awk -v f="$f" '$2==f{print $1}' $P/kaynak/DOGRULANMIS.txt)
        [ -n "$h" ] && [ "$(sha256sum "$P/kaynak/$f" 2>/dev/null | cut -d' ' -f1)" = "$h" ] \
            || { echo "HATA: $f DOGRULANMIS.txt'te yok ya da sha256 tutmuyor. Hicbir sey yapilmadi."; exit 1; }
        KAYNAK[$p]+="$f "
    done
done

mkdir -p $A $K $P/paketler
# p5 SALT-OKUNUR loop uzerinden (diske hicbir kosulda yazilmaz); p5 kirliyse derleme YAPILMAZ
guvenli_bagla /dev/nvme0n1p5 $A || exit 1
temizle(){
    cd /
    for m in $K/mnt/tarifler $K/tmp $K/sys $K/proc $K/dev/pts $K/dev $K; do mountpoint -q "$m" && umount "$m"; done
    guvenli_ayir $A || echo "  UYARI: p5 ayrilamadi"
    chown -R 1000:1000 $P/paketler $P/tarifler "$LOG" 2>/dev/null; true; }
trap temizle EXIT
exec > >(tee -a "$LOG") 2>&1
echo "########## atasOS 82: paket derleme  ($(date '+%F %T'))  paketler: ${PAKETLER[*]} ##########"

echo
echo "########## 1/4  GECICI KATMAN ##########"
SYSRQ_ONCE=$(cat /proc/sys/kernel/sysrq)   # Kubuntu'nun degeri: kurulum kancalari (chroot, ortak cekirdek) degistirmemeli
rm -rf "$U" "$W"; mkdir -p "$U" "$W"
mount -t overlay overlay -o lowerdir=$A,upperdir=$U,workdir=$W $K || { echo "HATA: overlay"; exit 1; }
install -m 755 $KN/atspkg-0.3.1 $K/usr/bin/atspkg
install -d $K/usr/share/atspkg; install -m 644 $KN/depo-anahtari.gpg $K/usr/share/atspkg/depo-anahtari.gpg
rm -f $K/etc/resolv.conf; cat /etc/resolv.conf > $K/etc/resolv.conf
mkdir -p $K/mnt/tarifler
# isaret: kurulum kancalari bunu gorunce GRUB/os-prober gibi sistem disi islerden kacinir (linux kancasi)
mkdir -p $K/run && : > $K/run/atasos-82-katman
mount --bind /dev $K/dev; mount --bind /dev/pts $K/dev/pts; mount -t proc proc $K/proc; mount -t sysfs sysfs $K/sys
mount -t tmpfs -o size=6G tmpfs $K/tmp
mount --bind $P/tarifler $K/mnt/tarifler
cr(){ chroot $K /usr/bin/env -i HOME=/root TERM=${TERM:-dumb} LC_ALL=C LANG=C PATH=/usr/bin:/usr/sbin:/bin:/sbin "$@"; }
echo "  katman: $K (alt: p5 salt-okunur, ust: $U)  atspkg: $(cr atspkg surum)"

echo
echo "########## 2/4  DERLEME ##########"
declare -A DOSYA
for p in "${PAKETLER[@]}"; do
    D=$P/tarifler/$p
    for f in ${KAYNAK[$p]}; do cp -f "$P/kaynak/$f" "$D/$f"; done
    rm -f "$D"/*.atspkg.tar.zst
    # makedepends (tarifte; atspkg okumaz): katmanda yoksa paketler/'deki en yeni dogrulanmis surumu once kur
    for md in $(bash -c '. "$1"; echo "${makedepends[@]}"' _ "$D/tarif"); do
        [ -d $K/var/lib/atspkg/db/$md ] && continue
        E=$(ls $P/paketler/$md-[0-9]*.atspkg.tar.zst 2>/dev/null | sort -V | tail -1)
        h=$(awk -v f="${E##*/}" '$2==f{print $1}' $P/paketler/SHA256SUMS)
        [ -n "$E" ] && [ -n "$h" ] && [ "$(sha256sum "$E" | cut -d' ' -f1)" = "$h" ] \
            || { echo "  HATA: $p icin derleme bagimliligi $md paketler/'de yok ya da dogrulanamadi"; exit 1; }
        cp -f "$E" $K/tmp/ && cr atspkg kur "/tmp/${E##*/}" > "$D/makedep-$md.log" 2>&1 \
            || { echo "  HATA: derleme bagimliligi ${E##*/} kurulamadi:"; tail -n 5 "$D/makedep-$md.log" | sed 's/^/    /'; exit 1; }
        rm -f "$K/tmp/${E##*/}"; echo "  derleme bagimliligi kuruldu: ${E##*/}"
    done
    # p5'te olmayan ama ISO'da/kanalda ESKI surumu olan paketler (nss 3.108, sqlite 3.49.1 ...): once eski dogrulanmis
    # paketi gecici katmana kur -> ABI denetimi gercek eski kutuphaneyle yapilir + v38 kullanicisinin yukseltme yolu denenir
    if [ ! -d $K/var/lib/atspkg/db/$p ]; then
        yv=$(bash -c '. "$1"; echo "$version-$release"' _ "$D/tarif")
        E=$(ls $P/paketler/$p-[0-9]*.atspkg.tar.zst 2>/dev/null | sort -V | tail -1)
        ev=${E##*/}; ev=${ev#$p-}; ev=${ev%.atspkg.tar.zst}
        if [ -n "$E" ] && [ "$ev" != "$yv" ] && [ "$(printf '%s\n%s\n' "$ev" "$yv" | sort -V | tail -1)" = "$yv" ]; then
            h=$(awk -v f="${E##*/}" '$2==f{print $1}' $P/paketler/SHA256SUMS)
            if [ -n "$h" ] && [ "$(sha256sum "$E" | cut -d' ' -f1)" = "$h" ]; then
                cp -f "$E" $K/tmp/ && cr atspkg kur "/tmp/${E##*/}" > "$D/eski-kurulum.log" 2>&1 \
                    || { echo "  HATA: eski ${E##*/} gecici katmana kurulamadi:"; tail -n 5 "$D/eski-kurulum.log" | sed 's/^/    /'; exit 1; }
                rm -f "$K/tmp/${E##*/}"
                echo "  once eski surum kuruldu (ABI + yukseltme denemesi): ${E##*/}"
            else echo "  UYARI: ${E##*/} SHA256SUMS ile tutmuyor; eski surum kurulmadi, ABI denetimi p5'e gore"; fi
        fi
    fi
    B=$(date +%s)
    echo "== $p derleniyor (kayit: $D/derleme.log)"
    if ! cr atspkg derle /mnt/tarifler/$p > "$D/derleme.log" 2>&1; then
        echo "  HATA: $p derlenemedi. Son satirlar:"; grep -E "error|Error|hata" "$D/derleme.log" | tail -n 10 | sed 's/^/    /'
        tail -n 8 "$D/derleme.log" | sed 's/^/    /'; exit 1
    fi
    DOSYA[$p]=$(ls "$D"/$p-*.atspkg.tar.zst 2>/dev/null | head -1)
    [ -f "${DOSYA[$p]}" ] || { echo "  HATA: $p paketi olusmadi"; exit 1; }
    rm -rf "$D/work"
    echo "  tamam: ${DOSYA[$p]##*/} ($(du -h "${DOSYA[$p]}" | cut -f1), $(( ($(date +%s)-B)/60 )) dk)"
    # sonraki paketler buna karsi derlensin diye HEMEN gecici katmana kur (p5'e dokunmaz)
    [ "$p" = sudo ] && { chown root:root $K/etc/sudoers && chmod 0440 $K/etc/sudoers; }
    cr atspkg kur "/mnt/tarifler/$p/${DOSYA[$p]##*/}" > "$D/kurulum.log" 2>&1 \
        || { echo "  HATA: $p gecici katmana kurulamadi:"; tail -n 8 "$D/kurulum.log" | sed 's/^/    /'; exit 1; }
    echo "  gecici katmana kuruldu: $p"
done

echo
echo "########## 3/4  PAKET DENETIMI ##########"
H=0
for p in "${PAKETLER[@]}"; do
    F=${DOSYA[$p]}; L=$(tar -tvf "$F")
    yasak=$(tar -tf "$F" | sed 's|^\./||' | grep -E '^(etc/sudoers|etc/sudo\.conf|etc/sudo_logsrvd\.conf|etc/ssl/openssl\.cnf|etc/passwd|etc/shadow|etc/group)$|^(etc/sudoers\.d|etc/ssl/certs|etc/dbus-1|etc/ssh|var/lib/sshd|etc/X11|var/lib/xkb|tmp|mnt|root|home|var/lib/sudo|var/lib/dbus|run)(/|$)' || true)
    [ -z "$yasak" ] && echo "  $p: yasak yol yok" || { echo "  $p: YASAK YOL <<<"; echo "$yasak" | sed 's/^/      /'; H=1; }
    X=$(mktemp -d /run/atasos-paket.XXXX); tar -xf "$F" -C "$X"
    rp=$(find "$X" -type f \( -name '*.so*' -o -perm -u+x \) -exec sh -c 'readelf -d "$1" 2>/dev/null | grep -E "R(UN)?PATH" | grep -c -E "/mnt/tarifler|/tmp|work/" >/dev/null && echo "$1"' _ {} \; | sed "s|$X/||")
    [ -z "$rp" ] && echo "  $p: derleme yolu sizintisi yok" || { echo "  $p: RPATH'te derleme yolu <<<"; echo "$rp" | sed 's/^/      /'; H=1; }
    rm -rf "$X"
    case $p in
        sudo) grep -qE '^-rws..x..x .* (\./)?usr/bin/sudo$' <<< "$L" && echo "  sudo: setuid root" || { echo "  sudo: setuid YOK <<<"; H=1; } ;;
        openssh) grep -qE '^-rws--x--x .* (\./)?usr/libexec/ssh-keysign$' <<< "$L" && echo "  openssh: ssh-keysign setuid root (4711)" || { echo "  openssh: ssh-keysign izni beklenmedik <<<"; H=1; }
                 grep -qE " (\./)?etc/" <<< "$L" && { echo "  openssh: /etc pakette (ssh ayarlari ezilirdi) <<<"; H=1; } || echo "  openssh: /etc pakette yok (ssh ayarlari korunur)" ;;
        # Xorg.wrap: v38'deki gibi setuid root 4555 (Xwrapper.config needs_root_rights=yes); lib64 vesa/libinput baglantilari atasOS'un
        xorg-server) grep -qE '^-r-sr-xr-x .* (\./)?usr/libexec/Xorg.wrap$' <<< "$L" && echo "  xorg-server: Xorg.wrap setuid root (4555)" || { echo "  xorg-server: Xorg.wrap izni beklenmedik <<<"; grep Xorg.wrap <<< "$L" | sed 's/^/      /'; H=1; }
                 grep -qE " (\./)?etc/" <<< "$L" && { echo "  xorg-server: /etc pakette (Xwrapper.config/xorg.conf.d ezilirdi) <<<"; H=1; } || echo "  xorg-server: /etc pakette yok (atasOS X ayarlari korunur)"
                 grep -qE " (\./)?usr/lib64/xorg/modules/(drivers/vesa_drv|input/libinput_drv)\.so" <<< "$L" && { echo "  xorg-server: vesa/libinput baglantisi pakette <<<"; H=1; } || echo "  xorg-server: lib64 vesa/libinput baglantilarina dokunmuyor" ;;
        xwayland) grep -qE " (\./)?usr/bin/Xvfb$" <<< "$L" && { echo "  xwayland: Xvfb pakette (xorg-server'inkini ezerdi) <<<"; H=1; } || echo "  xwayland: Xvfb pakette yok" ;;
        # ffmpeg: v38'deki gibi 7 kutuphane /usr/lib64'te, ffplay YOK (SDL'e baglanirdi)
        ffmpeg) for y in libavcodec.so.61 libavdevice.so.61 libavfilter.so.10 libavformat.so.61 libavutil.so.59 libswresample.so.5 libswscale.so.8; do
                    grep -qE " (\./)?usr/lib64/$y " <<< "$L" || { echo "  ffmpeg: usr/lib64/$y YOK <<<"; H=1; }; done
                grep -qE " (\./)?usr/lib/lib(av|sw)" <<< "$L" && { echo "  ffmpeg: /usr/lib'e kutuphane koyuyor <<<"; H=1; }
                grep -qE " (\./)?usr/bin/ffplay$" <<< "$L" && { echo "  ffmpeg: ffplay pakette <<<"; H=1; } || echo "  ffmpeg: 7 kutuphane lib64'te, ffplay yok" ;;
        openssl) for y in usr/lib/libcrypto.so.3 usr/lib64/libcrypto.so.3 usr/lib/libssl.so.3 usr/lib64/libssl.so.3 usr/bin/openssl; do
                     grep -qE " (\./)?$y$" <<< "$L" || { echo "  openssl: $y YOK <<<"; H=1; }; done; echo "  openssl: lib + lib64 kopyalari var" ;;
        # launch-helper pakette setuid'siz 0700; root:messagebus 4110'u kurulum kancasi verir (tar sahipleri 0:0 paketler)
        dbus) grep -qE '^-rwx------ .* (\./)?usr/libexec/dbus-daemon-launch-helper$' <<< "$L" && echo "  dbus: launch-helper pakette 0700 (setuid'i kanca verir)" || { echo "  dbus: launch-helper izni beklenmedik <<<"; grep launch-helper <<< "$L" | sed 's/^/      /'; H=1; }
              tar -xOf "$F" .INSTALL 2>/dev/null | grep -q 'chmod 4110' && echo "  dbus: kurulum kancasi var" || { echo "  dbus: .INSTALL kancasi YOK <<<"; H=1; } ;;
        polkit) for y in usr/bin/pkexec usr/lib/polkit-1/polkit-agent-helper-1; do
                    grep -qE "^-rwsr-xr-x .* (\./)?$y$" <<< "$L" && echo "  polkit: $y setuid root" || { echo "  polkit: $y setuid DEGIL <<<"; H=1; }; done
                grep -qE " (\./)?etc/" <<< "$L" && { echo "  polkit: /etc pakette (atasOS kurallari ezilirdi) <<<"; H=1; } || echo "  polkit: /etc pakette yok (atasOS kurallari korunur)" ;;
        # upower (20. parti, yeni paket): setuid YOK; /etc altinda yalniz kendi UPower.conf'u; kancada hwdb + chroot algisi
        upower) grep -qE '^-..s|^-.....s' <<< "$L" && { echo "  upower: setuid/setgid dosya <<<"; H=1; } || echo "  upower: setuid yok"
                e=$(grep -oE " (\./)?etc/[^ ]*$" <<< "$L" | sed 's|^ ||; s|^\./||' | grep -v '/$' | grep -vxE 'etc/UPower/UPower\.conf|etc/UPower/UPower\.conf\.d/README\.md')
                [ -z "$e" ] && echo "  upower: /etc'de yalniz UPower.conf (+ UPower.conf.d/README.md)" || { echo "  upower: /etc'ye beklenmeyen dosya <<<"; echo "$e" | sed 's/^/      /'; H=1; }
                k=$(tar -xOf "$F" .INSTALL 2>/dev/null); grep -q 'systemd-hwdb update' <<< "$k" && grep -q '^chroot_ici()' <<< "$k" \
                    && echo "  upower: kanca var (hwdb + chroot algisi)" || { echo "  upower: kanca eksik <<<"; H=1; } ;;
        linux) KR=$(tar -tf "$F" | sed -n 's|^\(\./\)\{0,1\}boot/vmlinuz-||p' | head -1)
               for y in boot/vmlinuz-$KR boot/config-$KR boot/System.map-$KR usr/lib/modules/$KR/modules.dep usr/lib/modules/$KR/modules.builtin; do
                   grep -qE " (\./)?$y$" <<< "$L" || { echo "  linux: $y YOK <<<"; H=1; }; done
               grep -qE " (\./)?usr/lib/modules/$KR/(build|source)( |$)" <<< "$L" && { echo "  linux: build/source baglantisi pakette <<<"; H=1; }
               tar -xOf "$F" .INSTALL 2>/dev/null | grep -q 'grub-mkconfig' && echo "  linux: $KR, kanca (depmod + grub-mkconfig) var" || { echo "  linux: kanca YOK <<<"; H=1; } ;;
    esac
done
# Paketler arasi ortak dosya (12. parti: xwayland Xserver.1/protocol.txt'yi xorg-server'la paylasiyordu). atspkg cakisma
# denetlemez: son kurulan ezer, 'atspkg dogrula' digerini bozuk sanar, 'atspkg sil' digerinin dosyasini siler -> DUR.
# Karsilastirilan: bu calismadaki paketler + paketler/'deki DIGER her paketin en yeni surumu.
{ for p in "${PAKETLER[@]}"; do tar -tf "${DOSYA[$p]}" | sed "s|^\./||; /\/\$/d; /^\.PKGINFO\$/d; /^\.INSTALL\$/d; /^\.\{0,1\}\$/d; s|\$|	$p|"; done
  for ad in $(ls $P/paketler/*.atspkg.tar.zst 2>/dev/null | sed 's|.*/||; s|\.atspkg\.tar\.zst$||; s|-[^-]*-[^-]*$||' | sort -u); do
      [[ " ${PAKETLER[*]} " == *" $ad "* ]] && continue
      E=$(ls $P/paketler/$ad-[0-9]*.atspkg.tar.zst 2>/dev/null | sort -V | tail -1); [ -n "$E" ] || continue
      tar -tf "$E" | sed "s|^\./||; /\/\$/d; /^\.PKGINFO\$/d; /^\.INSTALL\$/d; /^\.\{0,1\}\$/d; s|\$|	$ad|"
  done; } | LC_ALL=C sort -u | awk -F'\t' '{n[$1]++; s[$1]=s[$1]" "$2} END{for(k in n) if(n[k]>1) print k":"s[k]}' > /run/atasos-ortak.txt
oy=""; oe=""   # bu calismadaki bir paketi iceren -> DUR; yalniz onceden yayinlanmis paketler arasi -> uyari (ayri duzeltilir)
while IFS= read -r s; do b=0; for p in "${PAKETLER[@]}"; do [[ " ${s#*:} " == *" $p "* ]] && b=1; done
    [ $b -eq 1 ] && oy+="$s"$'\n' || oe+="$s"$'\n'; done < /run/atasos-ortak.txt
[ -n "$oy" ] && { echo "  ORTAK DOSYA (iki paket ayni yolu kuruyor) <<<"; printf '%s' "$oy" | sed 's/^/      /' | head -20; H=1; } \
             || echo "  bu calismanin paketlerinde ortak dosya yok"
[ -n "$oe" ] && { echo "  uyari: onceki paketler arasi ortak dosya (bu calismayi durdurmaz):"; printf '%s' "$oe" | sed 's/^/      /' | head -10; }
rm -f /run/atasos-ortak.txt
[ $H -eq 0 ] || { echo "  DURDU: paket denetimi basarisiz."; exit 1; }

echo
echo "########## 4/4  DUMAN TESTI (yalniz gecici katmanda) ##########"
# p5 (gelistirme sistemi) /etc/sudoers 0440 degil; ISO ve kurulu sistemlerde 0440 -> gecici katmanda kurulu sistemi taklit et
chown root:root $K/etc/sudoers && chmod 0440 $K/etc/sudoers
# paketler derleme adiminda zaten gecici katmana kuruldu
# gnutls/libtasn1 release 2: info/dir paketlerde YOK; kurulum kancasi tum info dosyalarindan yeniden uretir. Yukseltmede atspkg
# eski paketin dir'ini siler -> kanca calismasaydi dizin kaybolurdu. Denetim: dir var, iki paketin girdisi + libc/coreutils var.
info_dizin_denetle() {
    local c n; c=$(cr sh -c 'grep -cE "^\* (GnuTLS|libtasn1|Libc|Coreutils|libc|coreutils):" /usr/share/info/dir 2>/dev/null'); n=$(grep -c '^\* ' $K/usr/share/info/dir 2>/dev/null)
    grep -q "^usr/share/info/dir$" $K/var/lib/atspkg/db/$p/files 2>/dev/null && { echo "  $p: info/dir hala paket kaydinda <<<"; H=1; }
    echo "  $p: info dizini yeniden uretildi: ${n:-0} girdi (GnuTLS/libtasn1/libc/coreutils basliklari: ${c:-0})"
    [ "${n:-0}" -ge 100 ] && [ "${c:-0}" -ge 3 ] || H=1
    # release 3: kancada ldconfig (release 2'de yanlislikla dusmustu) + kurulumdan sonra ld.so.cache'te kutuphane var
    tar -xOf "${DOSYA[$p]}" .INSTALL 2>/dev/null | grep -qE '^[[:space:]]*ldconfig' && echo "  $p: kancada ldconfig var" || { echo "  $p: kancada ldconfig YOK <<<"; H=1; }
    case $p in gnutls) l=libgnutls.so.30;; *) l=libtasn1.so.6;; esac
    # grep -c (sonuna kadar okur): 'set -o pipefail' altinda grep -q erken cikinca ldconfig SIGPIPE alir -> eslesse de "basarisiz"
    n=$(cr ldconfig -p 2>/dev/null | grep -c "^[[:space:]]$l ")
    [ "${n:-0}" -ge 1 ] && echo "  $p: ld.so.cache'te $l var ($n kayit)" || { echo "  $p: ld.so.cache'te $l YOK <<<"; H=1; }
}
for p in "${PAKETLER[@]}"; do
    case $p in
        openssl) v=$(cr openssl version 2>&1); echo "  openssl version: $v"; grep -q "^OpenSSL 3.5.9" <<< "$v" || H=1
                 for so in /usr/lib/libcrypto.so.3 /usr/lib64/libcrypto.so.3; do cr sh -c "strings $so | grep -m1 '^OpenSSL 3'" | sed "s|^|  $so: |"; done ;;
        curl)    v=$(cr curl --version 2>&1 | head -1); echo "  curl: $v"; grep -q "^curl 8.23.0" <<< "$v" || H=1
                 c=$(cr curl -sSL -o /dev/null -w '%{http_code}' https://archive.org/download/atasos-depo/atspkg.index 2>&1)
                 echo "  curl https://archive.org (TLS dogrulamali): $c"; [ "$c" = 200 ] || H=1 ;;
        expat)   v=$(cr xmlwf -v 2>&1 | head -1); echo "  expat: $v"; grep -q "expat_2.11.0" <<< "$v" || H=1
                 p=$(cr python3 -c 'import pyexpat; print(pyexpat.EXPAT_VERSION)' 2>&1); echo "  python pyexpat: $p (bilgi; python kendi expat'ini gomulu kullaniyor olabilir)" ;;
        # zlib: GERCEK tuketiciler (GNU gzip kendi deflate'ini kullanir, zlib'i SINAMAZ): python zlib/gzip modulu (libz.so.1),
        # curl'un bagli oldugu libz surumu, git nesne sikistirma (zlib) gidis-donusu
        zlib)    b=$(bash -c '. "$1"; echo "$version"' _ $P/tarifler/zlib/tarif)
                 p=$(cr python3 -c 'import zlib; print(zlib.ZLIB_RUNTIME_VERSION)' 2>&1); echo "  zlib (python calisma ani): $p (beklenen $b)"; [ "$p" = "$b" ] || H=1
                 c=$(cr python3 -c '
import zlib, gzip, os, hashlib
v = os.urandom(1 << 20) + b"atasOS " * 200000          # rastgele + cok tekrarli veri
ok = all(zlib.decompress(zlib.compress(v, l)) == v for l in (0, 1, 6, 9))
d = zlib.decompressobj(); parcali = b"".join(d.decompress(c) for c in [zlib.compress(v)[i:i+4096] for i in range(0, len(zlib.compress(v)), 4096)]) + d.flush()
ok = ok and parcali == v and gzip.decompress(gzip.compress(v)) == v
ok = ok and zlib.crc32(v) == zlib.crc32(v[1000:], zlib.crc32(v[:1000])) and zlib.adler32(b"atasOS") == 0x085e024c   # parcali crc32 + bilinen adler32
print("tamam" if ok else "HATA")' 2>&1 | tail -1); echo "  python zlib/gzip gidis-donus (seviye 0/1/6/9, parcali acma, crc32/adler32): $c"; [ "$c" = tamam ] || H=1
                 c=$(cr curl -V 2>&1 | head -1 | grep -o ' zlib/[0-9.]*' | tr -d ' '); echo "  curl'un calisma anindaki zlib'i: ${c:-YOK}"; [ "$c" = "zlib/$b" ] || H=1
                 c=$(cr sh -c 'd=$(mktemp -d); cd $d && git init -q && echo atasos-zlib > a && h=$(git hash-object -w a) && git cat-file -p $h; rm -rf $d' 2>&1); echo "  git nesne (zlib) gidis-donus: $c"; [ "$c" = atasos-zlib ] || H=1 ;;
        openssh) v=$(cr ssh -V 2>&1); echo "  openssh: $v"; grep -q "^OpenSSH_10.6p2" <<< "$v" || H=1
                 # gercek giris denemesi: gecici anahtarlarla 127.0.0.1:22022'de sshd, ssh ile baglan, komut calistir
                 c=$(cr sh -c 'd=$(mktemp -d) && ssh-keygen -q -t ed25519 -N "" -f $d/hk && ssh-keygen -q -t ed25519 -N "" -f $d/ik && cp $d/ik.pub $d/ak \
                     && /usr/sbin/sshd -t -f /etc/ssh/sshd_config -h $d/hk && echo "sshd -t tamam" \
                     && { /usr/sbin/sshd -D -f /etc/ssh/sshd_config -h $d/hk -E $d/log -o ListenAddress=127.0.0.1 -o Port=22022 -o PidFile=none \
                            -o AuthorizedKeysFile=$d/ak -o StrictModes=no -o PermitRootLogin=prohibit-password & s=$!; sleep 2
                          timeout 20 ssh -F /etc/ssh/ssh_config -p 22022 -i $d/ik -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
                            -o LogLevel=ERROR root@127.0.0.1 "echo giris-$(echo tamam)"; kill $s 2>/dev/null; wait $s 2>/dev/null; }
                     r=$?; [ -s $d/log ] && [ $r -ne 0 ] && tail -n 5 $d/log; rm -rf $d' 2>&1)
                 echo "$c" | sed 's/^/  ssh: /'; grep -qx "giris-tamam" <<< "$c" || { echo "  openssh: yerel giris denemesi BASARISIZ <<<"; H=1; }
                 c=$(cr sh -c 'd=$(mktemp -d); ssh-keygen -q -t ed25519 -N "" -f $d/k && echo atasos > $d/m && ssh-keygen -q -Y sign -f $d/k -n dosya $d/m \
                     && echo "atas $(cat $d/k.pub)" > $d/izin && ssh-keygen -Y verify -f $d/izin -I atas -n dosya -s $d/m.sig < $d/m; rm -rf $d' 2>&1)
                 echo "  ssh-keygen imza/dogrulama: $c"; grep -q "^Good" <<< "$c" || H=1 ;;
        sudo)    v=$(cr sudo -V 2>&1 | head -1); echo "  sudo: $v"; grep -q "1.9.17p2" <<< "$v" || H=1
                 cr sudo -V 2>&1 | grep -q -- '--without-pam' && echo "  sudo: PAM'siz (ozgun gibi)" || { echo "  sudo: --without-pam YOK <<<"; H=1; }
                 cr visudo -c 2>&1 | sed 's/^/  visudo: /' ;;
        xz)      v=$(cr xz --version 2>&1 | head -2 | tr '\n' ' '); echo "  xz: $v"; [ "$(grep -o '5\.8\.4' <<< "$v" | wc -l)" = 2 ] || { echo "  xz/liblzma 5.8.4 degil <<<"; H=1; }
                 c=$(cr sh -c 'echo atasos | xz -9e | xz -d && echo atasos | lzma | unlzma' 2>&1 | tr '\n' ' '); echo "  xz/lzma gidis-donus: $c"; [ "$c" = "atasos atasos " ] || H=1
                 c=$(cr python3 -c 'import lzma; print(lzma.decompress(lzma.compress(b"atasos")).decode())' 2>&1); echo "  python lzma: $c"; [ "$c" = atasos ] || H=1
                 c=$(cr kmod --version 2>&1 | grep -o '+XZ'); echo "  kmod (liblzma'ya bagli, modul yukleme): ${c:-XZ YOK}"; [ "$c" = +XZ ] || H=1 ;;
        dbus)    v=$(cr dbus-daemon --version 2>&1 | head -1); echo "  dbus: $v"; grep -q "1\.16\.4" <<< "$v" || H=1
                 # chroot ICINDE: grup adi atasOS'un /etc/group'undan (messagebus=18; Kubuntu'da 996, disaridan UNKNOWN gorunur)
                 c=$(cr stat -c '%a %U %G' /usr/libexec/dbus-daemon-launch-helper); echo "  launch-helper: $c (kanca sonrasi)"; [ "$c" = "4110 root messagebus" ] || H=1
                 c=$(cr dbus-run-session -- dbus-send --session --print-reply --dest=org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus.GetId 2>&1 | grep -c string)
                 echo "  oturum veri yolu (dbus-run-session + dbus-send): $c"; [ "$c" = 1 ] || H=1
                 for k in '<user>messagebus</user>' '<listen>unix:path=/run/dbus/system_bus_socket</listen>' '<servicehelper>/usr/libexec/dbus-daemon-launch-helper</servicehelper>' '<pidfile>/run/dbus/pid</pidfile>'; do
                     grep -qF "$k" $K/usr/share/dbus-1/system.conf && grep -qF "$k" $A/usr/share/dbus-1/system.conf || { echo "  system.conf: $k farkli <<<"; H=1; }; done
                 echo "  system.conf: kullanici/soket/yardimci/pid eskisiyle ayni"
                 for f in /etc/dbus-1/system.d/wpa_supplicant.conf /etc/dbus-1/system.conf /var/lib/dbus/machine-id; do [ -e $K$f ] || [ -L $K$f ] || { echo "  $f kayboldu <<<"; H=1; }; done ;;
        python)  v=$(cr python3 --version 2>&1); echo "  python: $v"; [ "$v" = "Python 3.13.18" ] || H=1
                 c=$(cr python3 -c 'import ssl, lzma, bz2, zlib, ctypes, readline, curses, dbm.gnu, uuid, hashlib, pyexpat, sqlite3, decimal, json, venv
hashlib.sha3_256(); hashlib.blake2b(); ctypes.CDLL("libc.so.6")
c = sqlite3.connect(":memory:"); c.execute("create virtual table t using fts5(x)")
print("ok", ssl.OPENSSL_VERSION.split()[1], "sqlite", sqlite3.sqlite_version)' 2>&1); echo "  python standart moduller (ssl/lzma/ctypes/readline/curses/dbm/sqlite3 ...): $c"; grep -qE "^ok 3\.5\.[0-9]+ sqlite 3\.54\.1" <<< "$c" || H=1
                 c=$(cr python3 -c 'import yaml, markupsafe._speedups, mesonbuild, jinja2, mako; yaml.CLoader; print("ok")' 2>&1); echo "  site-packages C eklentileri (yaml, markupsafe) + meson/jinja2/mako (libxslt.py p5'te zaten bozuk: libxml2mod yok): $c"; [ "$c" = ok ] || H=1
                 c=$(cr sh -c 'pip3 --version | cut -d" " -f1-2; meson --version' 2>&1 | tr '\n' ' '); echo "  sistem pip + meson (pakete girmedi, calisiyor): $c"; grep -q "^pip 26" <<< "$c" || H=1 ;;
        git)     v=$(cr git --version 2>&1); echo "  git: $v"; [ "$v" = "git version 2.56.1" ] || H=1
                 c=$(cr sh -c 'd=$(mktemp -d) && cd $d && git init -q && git -c user.name=a -c user.email=a@b commit -q --allow-empty -m atasos && git log --format=%s; rm -rf $d' 2>&1); echo "  git init/commit/log: $c"; [ "$c" = atasos ] || H=1
                 c=$(cr sh -c 'git ls-remote https://git.kernel.org/pub/scm/git/git.git refs/heads/master 2>&1 | grep -c refs/heads/master'); echo "  git https (git.kernel.org ls-remote, curl'lu; p5'te calismiyordu): $c"; [ "$c" = 1 ] || H=1 ;;
        libjpeg-turbo) v=$(cr djpeg -version 2>&1 | head -1); echo "  libjpeg-turbo: $v"; grep -q "3\.2\.1" <<< "$v" || H=1
                 c=$(cr sh -c 'd=$(mktemp -d) && printf "P6\n2 2\n255\n\377\0\0\0\377\0\0\0\377\377\377\377" > $d/a.ppm && cjpeg -quality 95 $d/a.ppm > $d/a.jpg && djpeg $d/a.jpg | head -c 2; rm -rf $d' 2>&1); echo "  cjpeg/djpeg gidis-donus: $c"; [ "$c" = P6 ] || H=1
                 c=$(cr python3 -c 'import ctypes; l=ctypes.CDLL("libturbojpeg.so.0"); l.tj3Init; print("ok")' 2>&1); echo "  libturbojpeg (tj3 API): $c"; [ "$c" = ok ] || H=1 ;;
        freetype) v=$(cr freetype-config --ftversion 2>&1); echo "  freetype: $v"; [ "$v" = 2.15.0 ] || H=1
                 c=$(cr python3 -c 'import ctypes
f = ctypes.CDLL("libfreetype.so.6"); lib = ctypes.c_void_p(); f.FT_Init_FreeType(ctypes.byref(lib))
a, b, c = ctypes.c_int(), ctypes.c_int(), ctypes.c_int(); f.FT_Library_Version(lib, ctypes.byref(a), ctypes.byref(b), ctypes.byref(c)); print("%d.%d.%d" % (a.value, b.value, c.value))' 2>&1); echo "  libfreetype calisma ani surumu: $c"; [ "$c" = 2.15.0 ] || H=1
                 c=$(cr sh -c 'f=$(find /usr/share/fonts -name "*.ttf" -o -name "*.otf" | head -1); fc-scan --format "%{family}\n" "$f" | head -1' 2>&1); echo "  fontconfig fc-scan (freetype ile yazi tipi ayristirma): $c"; [ -n "$c" ] || H=1 ;;
        # harfbuzz: gercek sekillendirme (Turkce harflerle; 0 = .notdef/eksik glif) + subset + Qt6Gui/pango/GTK3 RTLD_NOW ile yukleniyor mu
        harfbuzz) c=$(cr python3 -c 'import ctypes, glob
h = ctypes.CDLL("libharfbuzz.so.0"); V = ctypes.c_void_p
h.hb_version_string.restype = ctypes.c_char_p
for f in ("hb_blob_create_from_file", "hb_face_create", "hb_font_create", "hb_buffer_create"): getattr(h, f).restype = V
h.hb_blob_create_from_file.argtypes = [ctypes.c_char_p]; h.hb_face_create.argtypes = [V, ctypes.c_uint]; h.hb_font_create.argtypes = [V]
h.hb_buffer_add_utf8.argtypes = [V, ctypes.c_char_p, ctypes.c_int, ctypes.c_uint, ctypes.c_int]
h.hb_buffer_guess_segment_properties.argtypes = [V]; h.hb_shape.argtypes = [V, V, V, ctypes.c_uint]; h.hb_buffer_get_length.argtypes = [V]
class GI(ctypes.Structure): _fields_ = [("g", ctypes.c_uint32), ("m", ctypes.c_uint32), ("c", ctypes.c_uint32), ("a", ctypes.c_uint32), ("b", ctypes.c_uint32)]
h.hb_buffer_get_glyph_infos.restype = ctypes.POINTER(GI); h.hb_buffer_get_glyph_infos.argtypes = [V, V]
yt = (glob.glob("/usr/share/fonts/**/DejaVuSans.ttf", recursive=True) + sorted(glob.glob("/usr/share/fonts/**/*.ttf", recursive=True)))[0]
font = h.hb_font_create(h.hb_face_create(h.hb_blob_create_from_file(yt.encode()), 0)); buf = h.hb_buffer_create()
h.hb_buffer_add_utf8(buf, "atasOS şğıİç".encode(), -1, 0, -1); h.hb_buffer_guess_segment_properties(buf); h.hb_shape(font, buf, None, 0)
n = h.hb_buffer_get_length(buf); gi = h.hb_buffer_get_glyph_infos(buf, None)
s = ctypes.CDLL("libharfbuzz-subset.so.0"); s.hb_subset_input_create_or_fail.restype = V
print(h.hb_version_string().decode(), n, sum(1 for i in range(n) if gi[i].g == 0), "subset" if s.hb_subset_input_create_or_fail() else "subset-YOK")' 2>&1)
                 echo "  harfbuzz surum / 'atasOS şğıİç' glif sayisi / eksik glif / subset: $c"; [ "$c" = "15.2.0 12 0 subset" ] || H=1
                 c=$(cr python3 -c 'import ctypes, os
for l in ("libQt6Gui.so.6", "libpango-1.0.so.0", "libpangoft2-1.0.so.0", "libgtk-3.so.0"): ctypes.CDLL(l, mode=os.RTLD_NOW | os.RTLD_GLOBAL)
print("ok")' 2>&1); echo "  Qt6Gui/pango/pangoft2/GTK3 yeni harfbuzz ile yukleniyor (RTLD_NOW): $c"; [ "$c" = ok ] || H=1 ;;
        polkit-kde-agent) B=/usr/libexec/polkit-kde-authentication-agent-1
                 [ -x $K$B ] && echo "  polkit-kde-agent: $B var" || { echo "  polkit-kde-agent: $B YOK <<<"; H=1; }
                 for f in /etc/xdg/autostart/polkit-kde-authentication-agent-1.desktop /usr/lib/systemd/user/plasma-polkit-agent.service /usr/share/locale/tr/LC_MESSAGES/polkit-kde-authentication-agent-1.mo; do
                     [ -s $K$f ] && echo "  polkit-kde-agent: $f var" || { echo "  polkit-kde-agent: $f YOK <<<"; H=1; }; done
                 grep -q 'plasma-polkit-agent.service' $K/usr/lib/systemd/user/plasma-workspace.target && echo "  plasma-workspace.target ajani istiyor (Wants)" || { echo "  plasma-workspace.target ajani istemiyor <<<"; H=1; }
                 c=$(cr sh -c "QT_QPA_PLATFORM=offscreen $B --help 2>&1 | head -3 | grep -ci usage"); echo "  ajan calisiyor (--help): $c"; [ "${c:-0}" -ge 1 ] || echo "  (bilgi: --help yaniti yok; ldd + VM denemesi esas)" ;;
        pipewire) v=$(cr pipewire --version 2>&1 | grep -o 'libpipewire [0-9.]*' | sort -u); echo "  pipewire (derlenen + baglanan): $v"; [ "$v" = "libpipewire 1.2.8" ] || H=1
                 # videotestsrc + audiomixer: spa-inspect veri dongusu/sistem arayuzu vermedigi icin impl_init hata yolunda
                 # cokuyor (1.2.7'de de, Kubuntu'nun 1.6.2'sinde de ayni; pipewire sunucusunda bu yol yok) -> haric
                 c=$(cr sh -c 'n=0; for f in $(find /usr/lib64/spa-0.2 -name "*.so" ! -name libspa-videotestsrc.so ! -name libspa-audiomixer.so); do spa-inspect "$f" >/dev/null 2>&1 || { echo "BOZUK $f"; n=1; }; done; [ $n = 0 ] && echo ok' 2>&1); echo "  spa-inspect (SPA eklentileri yukleniyor; videotestsrc/audiomixer haric): $c"; [ "$c" = ok ] || H=1
                 c=$(cr sh -c 'pw-cli --version >/dev/null && pw-cat --help >/dev/null && echo ok' 2>&1); echo "  pw-cli/pw-cat: $c"; [ "$c" = ok ] || H=1
                 for f in /etc/security/limits.d/25-pw-rlimits.conf /usr/lib/systemd/user/pipewire.socket /usr/lib/systemd/user/pipewire-pulse.socket; do [ -e $K$f ] || { echo "  $f YOK <<<"; H=1; }; done ;;
        polkit)  v=$(cr pkaction --version 2>&1); echo "  polkit: $v"; grep -q "128" <<< "$v" || H=1
                 c=$(cr stat -c '%a %U' /usr/bin/pkexec /usr/lib/polkit-1/polkit-agent-helper-1 | tr '\n' ' '); echo "  setuid (kurulum sonrasi): $c"; [ "$c" = "4755 root 4755 root " ] || H=1
                 c=$(ls $K/etc/polkit-1/rules.d/ | tr '\n' ' '); echo "  /etc/polkit-1/rules.d (atasOS kurallari): $c"; grep -q 49-atasos-guc <<< "$c" || H=1
                 c=$(cr /usr/lib/polkit-1/polkitd --help 2>&1 | grep -c -- '--replace'); echo "  polkitd calisiyor (--help): $c"; [ "$c" -ge 1 ] || H=1
                 [ -s $K/etc/pam.d/polkit-1 ] && [ -s $K/usr/lib/pam.d/polkit-1 ] && echo "  PAM: /etc/pam.d/polkit-1 (atasOS) + /usr/lib/pam.d/polkit-1 var" || { echo "  PAM dosyasi eksik <<<"; H=1; } ;;
        linux)   KR=$(tar -tf "${DOSYA[linux]}" | sed -n 's|^\(\./\)\{0,1\}boot/vmlinuz-||p' | head -1); echo "  cekirdek: $KR"
                 c=$(cr sh -c "dd if=/boot/vmlinuz-$KR bs=1 skip=514 count=4 2>/dev/null; echo; strings /boot/vmlinuz-$KR | grep -m1 -o '^$KR'" 2>&1 | tr '\n' ' '); echo "  vmlinuz: $c"; [ "$c" = "HdrS $KR " ] || H=1
                 c=$(cr modinfo -k $KR -F vermagic i915 2>&1); echo "  i915 vermagic: $c"; grep -q "^$KR " <<< "$c" || H=1
                 c=$(cr modprobe -S $KR --show-depends amdgpu 2>&1 | grep -c '^insmod'); echo "  amdgpu bagimlilik zinciri (modules.dep): $c modul"; [ "${c:-0}" -ge 2 ] || H=1
                 c=$(cr sh -c "grep -cE '^CONFIG_(BLK_DEV_NVME|EXT4_FS|DRM_SIMPLEDRM|FRAMEBUFFER_CONSOLE|DEVTMPFS_MOUNT|EFI_STUB)=y' /boot/config-$KR"); echo "  acilis suruculeri gomulu (6/6): $c"; [ "$c" = 6 ] || H=1
                 [ -e $K/boot/vmlinuz-6.16.1-atas6 ] && echo "  eski cekirdek atas6 yerinde (yedek)" || { echo "  atas6 kayboldu <<<"; H=1; }
                 # atas8: Cloudflare WARP modulleri (TUN, WireGuard, nftables) bu cekirdek icin derlenmis ve bagimliliklari cozuluyor
                 c=$(cr sh -c "for m in tun wireguard nf_tables nft_ct nft_nat nft_masq nft_reject_inet nft_fib_inet; do modinfo -k $KR -F vermagic \$m 2>/dev/null | grep -q '^$KR ' && echo \$m; done" | tr '\n' ' ')
                 echo "  WARP modulleri ($KR vermagic): $c"; [ "$(wc -w <<< "$c")" = 8 ] || H=1
                 c=$(cr modprobe -S $KR --show-depends wireguard 2>&1 | grep -c '^insmod'); echo "  wireguard bagimlilik zinciri: $c modul"; [ "${c:-0}" -ge 2 ] || H=1
                 # nouveau kurali: modprobe 'install' ile yonlendiriyor mu + karar mantigi (sahte sysfs; modprobe CAGRILMAZ)
                 c=$(cr modprobe -c 2>/dev/null | grep -c '^install nouveau /usr/lib/atasos/nouveau-yukle'); echo "  modprobe yapilandirmasi: install nouveau kurali $c"; [ "$c" = 1 ] || H=1
                 c=$(cr sh -c 'T=$(mktemp -d); m(){ mkdir -p $T/$1/bus/pci/devices/x; echo $2 > $T/$1/bus/pci/devices/x/vendor; echo $3 > $T/$1/bus/pci/devices/x/class; }; m h 0x10de 0x030200; m v 0x10de 0x030000; for s in h v; do ATASOS_SYSFS=$T/$s ATASOS_DENEME=1 /usr/lib/atasos/nouveau-yukle; done | tr "\n" " "; rm -rf $T'); echo "  nouveau karari (hibrit 3D denetleyici / VGA NVIDIA): $c"; [ "$c" = "atla yukle " ] || H=1
                 grep -q 'GRUB atlandi' /veri/atasos-paket/tarifler/linux/kurulum.log && echo "  kanca: derleme katmaninda GRUB'a dokunmadi" || { echo "  kanca GRUB'a dokunmus olabilir <<<"; H=1; } ;;
        xorg-server) v=$(cr /usr/libexec/Xorg -version 2>&1 | grep -o 'X.Org X Server [0-9.]*'); echo "  Xorg: $v"; [ "$v" = "X.Org X Server 1.21.1.26" ] || H=1
                 c=$(cr stat -c '%a %U' /usr/libexec/Xorg.wrap); echo "  Xorg.wrap (kurulum sonrasi): $c"; [ "$c" = "4555 root" ] || H=1
                 c=$(grep -h needs_root_rights $K/etc/X11/Xwrapper.config 2>/dev/null); echo "  /etc/X11/Xwrapper.config korunuyor: ${c:-YOK}" ;;
        xwayland) v=$(cr Xwayland -version 2>&1 | grep -m1 -i 'version'); echo "  Xwayland: $v"; grep -q '24\.1\.15' <<< "$v" || H=1 ;;
        # 18. parti KDE guvenlik yamalari (surum ayni, yamali):
        # kcoreaddons: KURULU kutuphaneye karsi kucuk program derle -> KShell::quoteArg("a\001b c") kontrol karakterini atmali
        # (SEKIZLIK \001: C++'ta "\x01b" 0x1b=ESC olarak okunur, b'yi yutar -> ilk denemede test yanlisti)
        kcoreaddons) c=$(cr sh -c 'd=$(mktemp -d); cat > $d/t.cpp <<"CPP"
#include <KShell>
#include <QString>
#include <cstdio>
int main() { printf("%s|%s\n", KShell::quoteArg(QStringLiteral("a\001b c")).toUtf8().constData(), KShell::quoteArg(QStringLiteral("\001")).toUtf8().constData()); }
CPP
g++ -std=c++17 -fPIC $d/t.cpp -I/usr/include -I/usr/include/QtCore -I/usr/include/KF6/KCoreAddons -L/usr/lib64 -lKF6CoreAddons -L/usr/lib -lQt6Core -o $d/t 2>&1 | tail -3 && $d/t; rm -rf $d' 2>&1)
                 echo "  KShell::quoteArg (kurulu kutuphane; a<0x01>b c | <0x01>): $c (beklenen: 'ab c'|'')"; [ "$c" = "'ab c'|''" ] || H=1 ;;
        # konsole: offscreen gercek calistirma. Denetim: gecerli programla '-c touch b' -> b OLUSUR (Konsole calisiyor);
        # var olmayan programla '-c touch a' -> yamali Konsole argumanlari atar -> a OLUSMAMALI (eskisi bash -c ile olustururdu)
        konsole) c=$(cr sh -c 'export QT_QPA_PLATFORM=offscreen XDG_RUNTIME_DIR=$(mktemp -d); chmod 700 $XDG_RUNTIME_DIR; rm -f /tmp/kanit-a /tmp/kanit-b
                     timeout 20 dbus-run-session -- konsole --separate -e /bin/sh -c "touch /tmp/kanit-b" >/dev/null 2>&1
                     timeout 20 dbus-run-session -- konsole --separate -e yok-boyle-telnet -c "touch /tmp/kanit-a" >/dev/null 2>&1
                     echo "b:$([ -e /tmp/kanit-b ] && echo var || echo yok) a:$([ -e /tmp/kanit-a ] && echo var || echo yok)"; rm -f /tmp/kanit-a /tmp/kanit-b' 2>&1 | tail -1)
                 echo "  Konsole (b: denetim komutu calisti mi, a: bulunamayan programin argumani calisti mi): $c"; [ "$c" = "b:var a:yok" ] || H=1 ;;
        dolphin) c=$(cr sh -c 'QT_QPA_PLATFORM=offscreen dolphin --version 2>&1 | tail -1'); echo "  dolphin: $c"; grep -q '24\.12\.3' <<< "$c" || H=1
                 true ;;
        # ffmpeg: H.264 Main + AAC deneme videosu (kaynak/, DOGRULANMIS'te) -> video kareleri v38 ffmpeg 7.1'in framemd5'iyle
        # BIREBIR ayni olmali (H.264 cozucu bit-exact); ses sonuna kadar cozulmeli; yerlesik kodlayicilarla gidis-donus
        ffmpeg) v=$(cr ffmpeg -hide_banner -version 2>&1 | head -1); echo "  ffmpeg: $v"; grep -q '^ffmpeg version 7\.1\.5 ' <<< "$v" || H=1
                for f in atasos-ffmpeg-deneme.mp4 atasos-ffmpeg-deneme-v38.framemd5; do
                    h=$(awk -v f="$f" '$2==f{print $1}' $P/kaynak/DOGRULANMIS.txt)
                    [ -n "$h" ] && [ "$(sha256sum $P/kaynak/$f | cut -d' ' -f1)" = "$h" ] && cp $P/kaynak/$f $K/tmp/ || { echo "  ffmpeg: $f dogrulanamadi <<<"; H=1; }; done
                c=$(cr sh -c 'ffmpeg -hide_banner -loglevel error -threads 1 -i /tmp/atasos-ffmpeg-deneme.mp4 -map 0:v -f framemd5 - | grep -v "^#" | cmp -s - /tmp/atasos-ffmpeg-deneme-v38.framemd5 && echo ayni || echo FARKLI')
                echo "  H.264 cozme (250 kare, v38 7.1 framemd5 ile): $c"; [ "$c" = ayni ] || H=1
                c=$(cr sh -c 'ffmpeg -hide_banner -loglevel error -i /tmp/atasos-ffmpeg-deneme.mp4 -map 0:a -f null - && echo tamam')
                echo "  AAC cozme: ${c:-HATA}"; [ "$c" = tamam ] || H=1
                c=$(cr sh -c 'd=$(mktemp -d); ffmpeg -hide_banner -loglevel error -f lavfi -i testsrc2=size=320x240:rate=25:duration=2 -f lavfi -i sine=duration=2 \
                      -c:v mpeg4 -c:a flac $d/g.mkv && ffprobe -v error -count_frames -show_entries stream=codec_name,nb_read_frames -of csv=p=0 $d/g.mkv | tr "\n" " "; rm -rf $d')
                echo "  gidis-donus (mpeg4+flac, mkv): $c"; grep -q '^mpeg4,50 flac,' <<< "$c" || H=1 ;;
        libx11|libxi|libxrender|libxtst|libxpm|libfontenc|libxfont2)
                 case $p in libx11) pc=x11;; libxi) pc=xi;; libxrender) pc=xrender;; libxtst) pc=xtst;; libxpm) pc=xpm;; libfontenc) pc=fontenc;; libxfont2) pc=xfont2;; esac
                 v=$(cr pkg-config --modversion $pc 2>&1); b=$(bash -c '. "$1"; echo "$version"' _ $P/tarifler/$p/tarif)
                 echo "  $p: $v (beklenen $b)"; [ "$v" = "$b" ] || H=1 ;;
        nspr)    v=$(cr nspr-config --version 2>&1); echo "  nspr: $v"; case "$v" in 4.41|4.41.0) ;; *) H=1;; esac ;;
        sqlite)  v=$(cr sqlite3 --version 2>&1 | cut -d' ' -f1); echo "  sqlite3: $v"; [ "$v" = 3.54.1 ] || H=1
                 c=$(cr sqlite3 :memory: "create virtual table t using fts5(x); insert into t values('atasos'); select x from t where t match 'atasos';" 2>&1)
                 echo "  sqlite fts5 sorgusu: $c"; [ "$c" = atasos ] || H=1 ;;
        nss)     v=$(cr nss-config --version 2>&1); echo "  nss: $v"; case "$v" in 3.134|3.134.0) ;; *) H=1;; esac
                 c=$(cr sh -c 'd=$(mktemp -d) && certutil -N -d sql:$d --empty-password && certutil -L -d sql:$d >/dev/null && ls $d/cert9.db >/dev/null && echo ok; rm -rf $d' 2>&1)
                 echo "  certutil sql: veritabani (softokn3 + sistem sqlite): $c"; [ "$c" = ok ] || H=1 ;;
        libcups) c=$(cr python3 -c 'import ctypes; l=ctypes.CDLL("libcups.so.2"); l.cupsGetDefault; print("ok")' 2>&1)
                 echo "  libcups.so.2 yuklenip sembol bulundu: $c"; [ "$c" = ok ] || H=1
                 c=$(cr sh -c 'strings /usr/lib/libcups.so.2 | grep -m1 -o "CUPS/2\.4\.[0-9]*"'); echo "  libcups surumu: $c"; [ "$c" = CUPS/2.4.20 ] || H=1 ;;
        atasos-xdg-open) cr sh -n /usr/bin/xdg-open && [ -x $K/usr/bin/xdg-open ] && echo "  xdg-open: calistirilabilir, sozdizimi tamam" || { echo "  xdg-open sorunlu <<<"; H=1; } ;;
        # upower: GERCEK pil denemesi. /sys Kubuntu'nunki (bind) -> katmanda ozel bir test D-Bus'i (etkinlestirme yok, yalniz bu
        # katmanin /run'inda), upowerd onu kullanir; cekirdegin gordugu her pil UPower'da da gorunmeli + DisplayDevice yuzdesi.
        # (upower istemcisi veri yolu yokken surum bile yazmiyor -> surumler test D-Bus'i acikken alinir)
        upower) b=$(bash -c '. "$1"; echo "$version"' _ $P/tarifler/upower/tarif)
                cat > $K/tmp/upower-deneme.sh <<'USH'
export LC_ALL=C
mkdir -p /run/dbus; rm -f /run/dbus/system_bus_socket
cat > /tmp/up-bus.conf <<'EOF'
<!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN" "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
<busconfig><type>system</type><listen>unix:path=/run/dbus/system_bus_socket</listen><auth>EXTERNAL</auth>
<policy context="default"><allow user="*"/><allow own="*"/><allow send_destination="*"/><allow receive_sender="*"/></policy></busconfig>
EOF
dbus-daemon --config-file=/tmp/up-bus.conf --nofork --nopidfile > /tmp/up-bus.log 2>&1 & b=$!
for i in $(seq 25); do [ -S /run/dbus/system_bus_socket ] && break; sleep 0.2; done
[ -S /run/dbus/system_bus_socket ] || { echo "test D-Bus ACILMADI"; tail -n 3 /tmp/up-bus.log; kill $b 2>/dev/null; exit 1; }
/usr/libexec/upowerd -v > /tmp/upowerd.log 2>&1 & u=$!
for i in $(seq 50); do upower -e 2>/dev/null | grep -q DisplayDevice && break; sleep 0.2; done
echo "aygitlar: $(upower -e 2>/dev/null | sed 's|.*/devices/||' | tr '\n' ' ')"
echo "istemci: $(upower --version 2>/dev/null | grep -i client)"
echo "daemon: $(upower --version 2>/dev/null | grep -i daemon)"
echo "yuzde: $(upower -i /org/freedesktop/UPower/devices/DisplayDevice 2>/dev/null | awk '/percentage:/{print $2}')"
kill $u 2>/dev/null; wait $u 2>/dev/null; kill $b 2>/dev/null; wait $b 2>/dev/null
[ -s /tmp/upowerd.log ] && grep -iE 'critical|error|fail' /tmp/upowerd.log | grep -viE 'logind|login1|inhibit' | sed 's/\x1b\[[0-9;]*m//g' | head -n 3 | sed 's/^/upowerd (bilgi): /'
USH
                c=$(cr timeout 60 bash /tmp/upower-deneme.sh 2>&1); echo "$c" | sed 's/^/  upower: /'
                ns=$(cr sh -c 'n=0; for d in /sys/class/power_supply/*; do [ "$(cat $d/type 2>/dev/null)" = Battery ] && [ "$(cat $d/scope 2>/dev/null)" != Device ] && n=$((n+1)); done; echo $n')
                nu=$(grep '^aygitlar:' <<< "$c" | grep -o 'battery_[^ ]*' | wc -l)
                echo "  upower: cekirdekte $ns pil (sistem), UPower'da $nu pil (Kubuntu'nun /sys'i)"
                grep -q '^aygitlar: .*DisplayDevice' <<< "$c" && grep -q "^daemon: .* $b\$" <<< "$c" && grep -q "^istemci: .* $b\$" <<< "$c" || { echo "  upower: hizmet test D-Bus'inda calismadi <<<"; H=1; }
                [ "$nu" -ge "$ns" ] || { echo "  upower: cekirdegin gordugu pil UPower'da YOK <<<"; H=1; }
                [ "$ns" -eq 0 ] || grep -qE '^yuzde: [0-9]' <<< "$c" || { echo "  upower: pil yuzdesi okunamadi <<<"; H=1; }
                for f in /usr/lib/systemd/system/upower.service /usr/share/dbus-1/system-services/org.freedesktop.UPower.service /var/lib/upower; do [ -e $K$f ] || { echo "  upower: $f YOK <<<"; H=1; }; done
                grep -q 'chroot icinde: upower' $P/tarifler/upower/kurulum.log && echo "  kanca: derleme katmaninda calisan sisteme dokunmadi" || { echo "  upower kancasi calisan sisteme dokunmus olabilir <<<"; H=1; } ;;
        # v40 temel: wayland / wayland-protocols / libinput (kwin 6.6.7 alt sinirlari). Kutuphaneler SONAME ayni; asil tuketiciler
        # (Mesa EGL, Qt Wayland, GTK3, Xwayland, xf86-input-libinput) yeni surumle RTLD_NOW yuklenmeli.
        wayland) v=$(cr wayland-scanner --version 2>&1); echo "  wayland-scanner: $v"; [ "$v" = "wayland-scanner 1.26.0" ] || H=1
                 c=$(cr python3 -c 'import ctypes, os
for l in ("libwayland-client.so.0", "libwayland-server.so.0", "libwayland-cursor.so.0", "libwayland-egl.so.1", "libEGL.so.1", "libQt6WaylandClient.so.6", "libgtk-3.so.0"): ctypes.CDLL(l, mode=os.RTLD_NOW | os.RTLD_GLOBAL)
w = ctypes.CDLL("libwayland-client.so.0"); w.wl_display_connect.restype = ctypes.c_void_p
os.environ.pop("WAYLAND_DISPLAY", None); os.environ["XDG_RUNTIME_DIR"] = "/tmp"
print("ok" if not w.wl_display_connect(b"atasos-yok-0") else "beklenmedik-baglanti")' 2>&1); echo "  libwayland + EGL/QtWaylandClient/GTK3 yukleniyor, sunucusuz connect NULL: $c"; [ "$c" = ok ] || H=1
                 c=$(cr sh -c 'for b in /usr/bin/Xwayland /usr/bin/kwin_wayland /usr/lib64/libQt6WaylandClient.so.6 /usr/lib/libQt6WaylandClient.so.6; do [ -e $b ] && ldd $b; done 2>/dev/null | grep -c "not found"'); echo "  Xwayland/kwin_wayland/QtWaylandClient eksik kutuphane: $c"; [ "$c" = 0 ] || H=1 ;;
        wayland-protocols) v=$(cr pkg-config --modversion wayland-protocols 2>&1); echo "  wayland-protocols: $v"; [ "$v" = 1.50 ] || H=1 ;;
        libinput) v=$(cr libinput --version 2>&1); echo "  libinput: $v"; [ "$v" = 1.32.0 ] || H=1
                 c=$(cr sh -c 'ldd /usr/lib64/xorg/modules/input/libinput_drv.so /usr/lib/xorg/modules/input/libinput_drv.so /usr/bin/kwin_x11 /usr/bin/kwin_wayland 2>/dev/null | grep -c "not found"'); echo "  xf86-input-libinput/kwin eksik kutuphane: $c"; [ "$c" = 0 ] || H=1
                 c=$(cr python3 -c 'import ctypes, os; l = ctypes.CDLL("libinput.so.10", mode=os.RTLD_NOW); l.libinput_udev_create_context; l.libinput_path_add_device; print("ok")' 2>&1); echo "  libinput.so.10 RTLD_NOW + temel semboller: $c"; [ "$c" = ok ] || H=1 ;;
        xdg-desktop-portal) cr /usr/libexec/xdg-desktop-portal --help >/dev/null 2>&1 && echo "  xdg-desktop-portal: calisiyor (--help)" || { echo "  xdg-desktop-portal calismiyor <<<"; H=1; }
                 for f in /usr/share/dbus-1/services/org.freedesktop.portal.Desktop.service /usr/lib/systemd/user/xdg-desktop-portal.service; do [ -e $K$f ] && echo "  portal: $f var" || { echo "  portal: $f YOK <<<"; H=1; }; done ;;
        atasos-masaustu) for f in /usr/share/plasma/look-and-feel/org.atasos.masaustu/contents/layouts/org.kde.plasma.desktop-layout.js \
                     /usr/share/plasma/plasmoids/org.atasos.baslat/contents/ui/main.qml /usr/share/plasma/plasmoids/org.atasos.hosgeldin/contents/ui/main.qml \
                     /usr/share/plasma/desktoptheme/atasos/colors /usr/share/color-schemes/AtasOS.colors /etc/xdg/autostart/atasos-hosgeldin.desktop /etc/xdg/fastfetch/config.jsonc /usr/share/atasos/fastfetch/atasos.txt /etc/xdg/plasma-workspace/env/atasos-yazi-dpi.sh; do
                     [ -s $K$f ] && echo "  masaustu: $f var" || { echo "  masaustu: $f YOK <<<"; H=1; }; done
                 cr sh -n /usr/bin/atasos-hosgeldin && [ -n "$(cr /usr/bin/atasos-hosgeldin --durum)" ] && echo "  atasos-hosgeldin: calisiyor" || { echo "  atasos-hosgeldin sorunlu <<<"; H=1; }
                 # 1.5: Hos Geldin penceresi ortalayicidan acilir (KWin betigi yalniz kendi PID'inin penceresini ortalar)
                 cr sh -n /usr/bin/atasos-hosgeldin-pencere && [ "$(grep -c 'exec /usr/bin/atasos-hosgeldin-pencere ;;$' $K/usr/bin/atasos-hosgeldin)" = 2 ] \
                     && grep -q 'w.pid !== PID' $K/usr/bin/atasos-hosgeldin-pencere && echo "  Hos Geldin: ortalayici var, iki acilis yolu ondan geciyor" || { echo "  Hos Geldin ortalayicisi YOK/eksik <<<"; H=1; }
                 [ -x $K/usr/bin/fastfetch ] && { c=$(cr fastfetch --pipe -s os 2>&1 | head -1); echo "  fastfetch atasOS ayariyla: $c"; grep -q "atasOS" <<< "$c" || H=1; }
                 # 1.4: SysRq REISUB - dosya + deger; systemd-sysctl'in okuyacagi sirada 50-default'tan sonra mi
                 c=$(grep -x 'kernel.sysrq = [0-9]*' $K/usr/lib/sysctl.d/60-atasos-sysrq.conf 2>/dev/null); echo "  SysRq: ${c:-YOK} (/usr/lib/sysctl.d/60-atasos-sysrq.conf)"; [ "$c" = "kernel.sysrq = 244" ] || H=1
                 c=$(cr sh -c 'ls /usr/lib/sysctl.d/ | grep -E "^(50-default|60-atasos-sysrq)\.conf$" | tr "\n" " "'); echo "  sysctl.d sirasi: $c"; [ "$c" = "50-default.conf 60-atasos-sysrq.conf " ] || H=1
                 c=$(cat /proc/sys/kernel/sysrq); echo "  Kubuntu kernel.sysrq once/sonra: $SYSRQ_ONCE/$c (kanca derleme katmaninda sysctl ATLAMALI)"; [ "$c" = "$SYSRQ_ONCE" ] || H=1
                 # 1.4: kok 'rw' GRUB duzeltmesi pakette (kanca) ve derleme katmaninda GRUB'a DOKUNMADI
                 tar -xOf "${DOSYA[atasos-masaustu]}" .INSTALL 2>/dev/null | grep -q '^kok_rw()' && echo "  kanca: kok rw GRUB duzeltmesi var" || { echo "  kanca: kok_rw YOK <<<"; H=1; }
                 grep -q 'GRUB (kok rw) atlandi' $P/tarifler/atasos-masaustu/kurulum.log && echo "  kanca: derleme katmaninda GRUB'a dokunmadi" || { echo "  kanca GRUB'a dokunmus olabilir <<<"; H=1; } ;;
        libxml2) v=$(cr xmllint --version 2>&1 | head -1); echo "  libxml2: $v"; grep -q "21309" <<< "$v" || H=1
                 c=$(cr sh -c 'printf "<a><b>atasos</b></a>" | xmllint --xpath "string(/a/b)" -' 2>&1); echo "  xmllint xpath: $c"; [ "$c" = atasos ] || H=1 ;;
        libpng)  v=$(cr libpng-config --version 2>&1); echo "  libpng: $v"; [ "$v" = 1.6.59 ] || H=1
                 c=$(cr sh -c 'f=$(find /usr/share/icons -name "*.png" -size +1k | head -1); pngfix --quiet "$f" && echo ok' 2>&1); echo "  pngfix (gercek PNG): $c"; [ "$c" = ok ] || H=1 ;;
        libarchive) v=$(cr bsdtar --version 2>&1 | head -1); echo "  bsdtar: $v"; grep -q "libarchive 3.8.11" <<< "$v" || H=1
                 for oz in zlib liblzma bz2lib libzstd liblz4; do grep -q "$oz" <<< "$v" || { echo "  bsdtar: $oz destegi YOK <<<"; H=1; }; done
                 c=$(cr sh -c 'd=$(mktemp -d) && cd $d && echo atasos > a && bsdtar --zstd -cf a.tar.zst a && rm a && bsdtar -xf a.tar.zst && cat a; rm -rf $d' 2>&1); echo "  bsdtar zstd gidis-donus: $c"; [ "$c" = atasos ] || H=1 ;;
        libxslt) v=$(cr xsltproc --version 2>&1 | head -1); echo "  libxslt: $v"; grep -q "libxslt 10143" <<< "$v" || H=1
                 c=$(cr sh -c 'd=$(mktemp -d) && printf "<a><b>atasos</b></a>" > $d/x.xml && printf "<xsl:stylesheet version=\"1.0\" xmlns:xsl=\"http://www.w3.org/1999/XSL/Transform\"><xsl:output method=\"text\"/><xsl:template match=\"/\"><xsl:value-of select=\"/a/b\"/></xsl:template></xsl:stylesheet>" > $d/s.xsl && xsltproc $d/s.xsl $d/x.xml; rm -rf $d' 2>&1); echo "  xsltproc donusum: $c"; [ "$c" = atasos ] || H=1 ;;
        libtasn1) v=$(cr asn1Parser --version 2>&1 | head -1); echo "  libtasn1: $v"; grep -q "4\.21\.0" <<< "$v" || H=1
                 info_dizin_denetle ;;
        gnutls)  v=$(cr gnutls-cli --version 2>&1 | head -1); echo "  gnutls: $v"; grep -q "3\.8\.14" <<< "$v" || H=1
                 cmp -s $K/usr/lib/libgnutls.so.30 $K/usr/lib64/libgnutls.so.30 && echo "  gnutls: lib ve lib64 kopyalari ayni" || { echo "  gnutls: lib64 kopyasi farkli <<<"; H=1; }
                 c=$(cr sh -c 'gnutls-cli --port 443 archive.org < /dev/null 2>&1 | grep -c "Handshake was completed"'); echo "  gnutls TLS (archive.org, sertifika dogrulamali): $c"; [ "$c" = 1 ] || H=1
                 info_dizin_denetle ;;
        glib)    v=$(cr gsettings --version 2>&1); echo "  glib (gsettings): $v"; [ "$v" = 2.82.5 ] || H=1
                 c=$(cr sh -c 'gio info / 2>&1 | grep -c "standard::type"'); echo "  gio info /: $c alan"; [ "${c:-0}" -ge 1 ] || H=1
                 cr glib-compile-schemas --strict --dry-run /usr/share/glib-2.0/schemas >/dev/null 2>&1 && echo "  glib-compile-schemas: semalar gecerli" || { echo "  glib-compile-schemas HATA <<<"; H=1; } ;;
        atspkg)  v=$(cr atspkg surum 2>&1); echo "  atspkg: $v"; [ "$v" = "atspkg 0.3.1" ] || H=1
                 cmp -s $K/usr/share/atspkg/depo-anahtari.gpg $KN/depo-anahtari.gpg && echo "  atspkg: depo anahtari degismedi" || { echo "  atspkg: depo anahtari FARKLI <<<"; H=1; }
                 grep -q '^electron_olcek_duzelt()' $K/usr/bin/atspkg && echo "  atspkg: Electron olcek duzeltmesi var" || { echo "  atspkg: Electron olcek duzeltmesi YOK <<<"; H=1; } ;;
        atasos-guncelleme) cr bash -n /usr/bin/atasos-guncelle && cr bash -n /usr/bin/atasos-guncelleme-denetle && [ -s $K/etc/xdg/autostart/atasos-guncelleme-denetle.desktop ] \
                     && echo "  guncelleyici + gunluk denetleyici: sozdizimi tamam, autostart var" || { echo "  guncelleyici/denetleyici sorunlu <<<"; H=1; }
                 # 1.12: Firefox guncelleyici pakette (betik + menu + polkit eylemi)
                 cr bash -n /usr/bin/atasos-firefox-guncelle && [ -x $K/usr/bin/atasos-firefox-guncelle ] && [ -s $K/usr/share/applications/atasos-firefox-guncelle.desktop ] \
                     && [ -s $K/usr/share/polkit-1/actions/org.atasos.firefox-guncelle.policy ] && echo "  Firefox guncelleyici: betik + menu + polkit eylemi var" || { echo "  Firefox guncelleyici eksik <<<"; H=1; }
                 grep -q 'atasos-firefox-guncelle --en-yeni' $K/usr/bin/atasos-guncelleme-denetle && grep -q '/usr/bin/atasos-firefox-guncelle; rc' $K/usr/bin/atasos-guncelle \
                     && echo "  bildirim + Sistemi Guncelle Firefox'u da denetliyor" || { echo "  Firefox adimi eksik <<<"; H=1; }
                 c=$(cr /usr/bin/atasos-firefox-guncelle --en-yeni 2>&1); echo "  Firefox (kurulu en-yeni): ${c:-/opt/firefox yok ya da Mozillaya ulasilamadi (bilgi)}"
                 for t in xz dbus nspr sqlite nss libcups python git libjpeg-turbo freetype linux pipewire polkit harfbuzz polkit-kde-agent openssh libx11 libxrender libxi libxtst libxpm libfontenc libxfont2 xorg-server xwayland ffmpeg kcoreaddons konsole dolphin upower os-prober; do grep -qx "$t" $K/usr/share/atasos-guncelleme/temel.list || { echo "  temel.list: $t YOK <<<"; H=1; }; done
                 [ "$(grep -nx nspr $K/usr/share/atasos-guncelleme/temel.list | cut -d: -f1)" -lt "$(grep -nx nss $K/usr/share/atasos-guncelleme/temel.list | cut -d: -f1)" ] \
                     && echo "  temel.list: 6. parti var (nspr/sqlite nss'ten once)" || { echo "  temel.list: sira yanlis <<<"; H=1; } ;;
        # 21. parti: os-prober (calistirilmaz: derleme katmaninda gercek diskleri tarardi)
        os-prober) for f in /usr/bin/os-prober /usr/bin/linux-boot-prober /usr/lib/os-probes/mounted/05efi /usr/lib/os-probes/mounted/efi/20microsoft /usr/lib/os-probes/mounted/efi/10elilo /usr/lib/os-prober/newns; do
                     [ -x $K$f ] && cr sh -n $f 2>/dev/null || [ $f = /usr/lib/os-prober/newns ] && [ -x $K$f ] || { echo "  os-prober: $f YOK/bozuk <<<"; H=1; }; done
                 grep -qx 'export LC_ALL=C' $K/usr/bin/os-prober && grep -qx 'export LC_ALL=C' $K/usr/bin/linux-boot-prober && grep -q 'kokaygit=' $K/usr/bin/os-prober \
                     && grep -q 'bootmgfw.efi' $K/usr/lib/os-probes/mounted/efi/20microsoft && echo "  os-prober: UEFI Windows denetimi + Turkce (LC_ALL=C) + /dev/root yamalari var" || { echo "  os-prober yamalari YOK <<<"; H=1; }
                 tar -xOf "${DOSYA[os-prober]}" .INSTALL 2>/dev/null | grep -q 'export LC_ALL=C' && echo "  kanca: /etc/default/grub LC_ALL=C + menu yeniden uretimi var" || { echo "  os-prober kancasi YOK <<<"; H=1; }
                 grep -q 'derleme katmani: GRUB atlandi' $P/tarifler/os-prober/kurulum.log && echo "  kanca: derleme katmaninda GRUB'a dokunmadi" || { echo "  os-prober kancasi GRUB'a dokunmus olabilir <<<"; H=1; } ;;
        fastfetch) v=$(cr fastfetch --version 2>&1 | head -1); echo "  fastfetch: $v"; grep -q "2\.71\.0" <<< "$v" || H=1
                 c=$(cr fastfetch --pipe --logo none -s os:kernel 2>&1 | head -2 | tr "\n" " "); echo "  fastfetch cikti: $c"; grep -q "Kernel" <<< "$c" || H=1 ;;
        xdg-desktop-portal-kde) for f in /usr/share/xdg-desktop-portal/portals/kde.portal /usr/share/dbus-1/services/org.freedesktop.impl.portal.desktop.kde.service; do
                     [ -e $K$f ] && echo "  portal-kde: $f var" || { echo "  portal-kde: $f YOK <<<"; H=1; }; done ;;
    esac
done
# X yigini (12. parti): yeni Xvfb'yi gercekten ac, yeni kutuphanelerle istemci calistir. Herhangi bir X paketi derlendiyse calisir.
if [[ " ${PAKETLER[*]} " =~ \ (xorg-server|xwayland|libx11|libxi|libxrender|libxtst|libxpm|libfontenc|libxfont2)\  ]]; then
    cat > $K/tmp/x-deneme.sh <<'XSH'
export DISPLAY=:93 LC_ALL=C
Xvfb :93 -screen 0 1024x768x24 -nolisten tcp -noreset > /tmp/xvfb.log 2>&1 & s=$!
for i in $(seq 50); do [ -S /tmp/.X11-unix/X93 ] && break; sleep 0.2; done
[ -S /tmp/.X11-unix/X93 ] || { echo "Xvfb ACILMADI"; tail -n 5 /tmp/xvfb.log; kill $s 2>/dev/null; exit 1; }
echo "xvfb: acildi"
echo "uzanti: $(xdpyinfo | grep -cE '^ +(RENDER|XInputExtension|XTEST|RECORD|RANDR|Composite|MIT-SHM|XKEYBOARD)$')"
echo "xinput: $(xinput list 2>&1 | grep -c 'Virtual core')"
setxkbmap -layout tr 2>&1 | head -2; echo "xkb: $(setxkbmap -query | sed -n 's/^layout: *//p')"
# PCF: kcmmouse imlec PCF'leri gecici yazi tipi dizinine -> mkfontdir (libfontenc) -> sunucuda ac (libXfont2 PCF ayristirici)
d=$(mktemp -d); f=""
# mkfontdir dosyaya 'cursor' adini verir = yerlesik yazi tipiyle ayni ad -> fonts.dir'i benzersiz adla yeniden yaz ki
# yukleme YALNIZ PCF ayristirilarak basarabilsin
if ls /usr/share/kcmmouse/*.pcf.gz >/dev/null 2>&1; then
    cp /usr/share/kcmmouse/*.pcf.gz $d/ && mkfontdir $d && echo "mkfontdir: $(head -1 $d/fonts.dir) yazi tipi"
    printf '1\n%s atasos-pcf-deneme\n' "$(ls $d | grep -m1 '\.pcf\.gz$')" > $d/fonts.dir
    chmod -R a+rX $d && xset +fp $d && xset fp rehash && f=atasos-pcf-deneme
fi
python3 - "$f" <<'PY'
import ctypes, sys
V = ctypes.c_void_p; I = ctypes.c_int; P = ctypes.POINTER(ctypes.c_int); r = ctypes.byref
X = ctypes.CDLL("libX11.so.6"); X.XOpenDisplay.restype = V; X.XOpenDisplay.argtypes = [ctypes.c_char_p]
d = X.XOpenDisplay(None)
if not d: print("XOpenDisplay-YOK"); sys.exit(0)
X.XLoadQueryFont.restype = V; X.XLoadQueryFont.argtypes = [V, ctypes.c_char_p]
o = ["fixed" if X.XLoadQueryFont(d, b"fixed") else "fixed-YOK"]
o.append(("pcf" if X.XLoadQueryFont(d, sys.argv[1].encode()) else "pcf-YOK") if sys.argv[1] else "pcf-dosyasi-yok")
a, b, c, e = I(), I(), I(), I()
R = ctypes.CDLL("libXrender.so.1"); R.XRenderQueryExtension.argtypes = [V, P, P]
o.append("render" if R.XRenderQueryExtension(d, r(a), r(b)) else "render-YOK")
T = ctypes.CDLL("libXtst.so.6"); T.XTestQueryExtension.argtypes = [V, P, P, P, P]
o.append("xtest" if T.XTestQueryExtension(d, r(a), r(b), r(c), r(e)) else "xtest-YOK")
Xi = ctypes.CDLL("libXi.so.6"); Xi.XIQueryVersion.argtypes = [V, P, P]; a.value, b.value = 2, 2
o.append("xi2" if Xi.XIQueryVersion(d, r(a), r(b)) == 0 else "xi2-YOK")
o.append("xpm%d" % ctypes.CDLL("libXpm.so.4").XpmLibraryVersion())
print("istemci: " + " ".join(o))
PY
# Xnest (xorg-server paketinden): Xvfb icinde ic ice X sunucusu, ona istemci baglan
Xnest :94 -display :93 -nolisten tcp > /tmp/xnest.log 2>&1 & n=$!
for i in $(seq 50); do [ -S /tmp/.X11-unix/X94 ] && break; sleep 0.2; done
echo "xnest: $(xdpyinfo -display :94 2>/dev/null | grep -c '^vendor string:.*X.Org')"
kill $n $s 2>/dev/null; wait 2>/dev/null; rm -rf $d
XSH
    c=$(cr timeout 120 sh /tmp/x-deneme.sh 2>&1); echo "$c" | sed 's/^/  X: /'
    # xinput 4 = 2 ana aygit (Virtual core pointer/keyboard) + 2 XTEST yan aygiti; xpm30411 = XpmIncludeVersion (3.4k bicimi, sabit)
    for k in "xvfb: acildi" "uzanti: 8" "xinput: 4" "xkb: tr" "istemci: fixed pcf render xtest xi2 xpm30411" "xnest: 1"; do
        grep -qx "$k" <<< "$c" || { echo "  X yigini: '$k' bekleniyordu <<<"; H=1; }; done
    # Xwayland gercek calisma: KWin sanal (ekransiz) Wayland oturumu + Xwayland, icinde xdpyinfo (bilgi; asil deneme VM'de)
    if [[ " ${PAKETLER[*]} " == *" xwayland "* ]]; then
        c=$(cr sh -c 'export XDG_RUNTIME_DIR=$(mktemp -d) LC_ALL=C; chmod 700 $XDG_RUNTIME_DIR; timeout 60 dbus-run-session -- kwin_wayland --virtual --xwayland --exit-with-session "sh -c \"xdpyinfo | grep -m1 vendor.string\"" 2>/dev/null | grep -m1 "vendor string"' 2>&1)
        echo "  Xwayland (kwin_wayland --virtual icinde xdpyinfo): ${c:-yanit yok (bilgi; asil deneme VMde)}"
    fi
fi
ek=$(cr sh -c 'for b in /usr/bin/openssl /usr/bin/curl /usr/bin/sudo /usr/lib/sudo/sudoers.so /usr/lib/libcurl.so.4 /usr/bin/xmlwf /usr/lib/libexpat.so.1 /usr/lib/libz.so.1 /usr/lib/libnspr4.so /usr/lib/libnss3.so /usr/lib/libsoftokn3.so /usr/bin/certutil /usr/bin/sqlite3 /usr/lib/libsqlite3.so.0 /usr/lib/libcups.so.2 /usr/libexec/xdg-desktop-portal /usr/libexec/xdg-document-portal /usr/libexec/xdg-permission-store /usr/libexec/xdg-desktop-portal-kde /usr/bin/fastfetch /usr/bin/xmllint /usr/lib/libxml2.so.2 /usr/lib/libpng16.so.16 /usr/bin/pngfix /usr/lib/libarchive.so.13 /usr/bin/bsdtar /usr/bin/xsltproc /usr/lib/libxslt.so.1 /usr/lib/libgnutls.so.30 /usr/bin/gnutls-cli /usr/lib64/libglib-2.0.so.0 /usr/lib64/libgio-2.0.so.0 /usr/bin/gsettings /usr/bin/plasmashell /usr/bin/xz /usr/lib/liblzma.so.5 /usr/bin/kmod /usr/lib/systemd/systemd /usr/bin/dbus-daemon /usr/lib/libdbus-1.so.3 /usr/libexec/dbus-daemon-launch-helper /usr/bin/NetworkManager /usr/bin/python3.13 /usr/lib/libpython3.13.so.1.0 /usr/bin/git /usr/libexec/git-core/git-remote-https /usr/lib/libjpeg.so.62 /usr/lib/libturbojpeg.so.0 /usr/lib/libfreetype.so.6 /usr/bin/fc-list /usr/lib/libharfbuzz.so.0 /usr/lib/python3.13/site-packages/libxsltmod.so /usr/lib/python3.13/site-packages/yaml/_yaml.cpython-313-x86_64-linux-gnu.so /usr/bin/pipewire /usr/lib64/libpipewire-0.3.so.0 /usr/lib/polkit-1/polkitd /usr/bin/pkexec /usr/lib64/libpolkit-gobject-1.so.0 /usr/lib64/libharfbuzz.so.0 /usr/lib64/libharfbuzz-subset.so.0 /usr/lib/libQt6Gui.so.6 /usr/lib64/libpango-1.0.so.0 /usr/lib64/libgtk-3.so.0 /usr/libexec/polkit-kde-authentication-agent-1 /usr/bin/ssh /usr/sbin/sshd /usr/libexec/sshd-session /usr/libexec/sshd-auth /usr/bin/ssh-keygen /usr/libexec/Xorg /usr/bin/Xvfb /usr/bin/Xnest /usr/bin/Xwayland /usr/lib64/xorg/modules/libglamoregl.so /usr/lib64/xorg/modules/drivers/modesetting_drv.so /usr/lib64/xorg/modules/extensions/libglx.so /usr/lib/libX11.so.6 /usr/lib/libXi.so.6 /usr/lib/libXrender.so.1 /usr/lib/libXtst.so.6 /usr/lib/libXpm.so.4 /usr/bin/sxpm /usr/lib/libfontenc.so.1 /usr/lib/libXfont2.so.2 /usr/bin/kwin_x11 /usr/bin/kwin_wayland /usr/bin/ffmpeg /usr/bin/ffprobe /usr/lib64/libavcodec.so.61 /usr/lib64/libavformat.so.61 /usr/lib64/libavdevice.so.61 /usr/lib64/libavfilter.so.10 /usr/plugins/kf6/kfilemetadata/kfilemetadata_ffmpegextractor.so; do [ -e $b ] && ldd $b; done 2>/dev/null | grep "not found" | sort -u')
[ -z "$ek" ] && echo "  eksik kutuphane yok" || { echo "  EKSIK KUTUPHANE <<<"; echo "$ek" | sed 's/^/    /'; H=1; }
cr atspkg listele 2>&1 | sed 's/^/  kurulu: /'
[ $H -eq 0 ] || { echo "  DURDU: duman testi basarisiz; paketler yayinlanmamali."; exit 1; }

for p in "${PAKETLER[@]}"; do mv -f "${DOSYA[$p]}" $P/paketler/; done
(cd $P/paketler && sha256sum *.atspkg.tar.zst > SHA256SUMS)
echo
echo "########## OZET ##########"
sed 's/^/  /' $P/paketler/SHA256SUMS
echo "  Paketler: $P/paketler  | kayit: $LOG"
echo "  Sonraki adim: Claude sanal makinede v36 kurulu sisteme kurup dener; sonra yayin (imzali dizin)."
