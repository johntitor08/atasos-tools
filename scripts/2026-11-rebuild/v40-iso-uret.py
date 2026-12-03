import re
src='/home/eren/atasos-112-v39-iso.sh'; dst='/home/eren/atasos-116-v40-iso.sh'
s=open(src).read()
def r(a,b,n=1):
    global s
    c=s.count(a); assert c==n,(c,a[:70]); s=s.replace(a,b)
r('#!/usr/bin/env bash\n# atasOS v39 CANLI ISO (atasos-112)','''#!/usr/bin/env bash
# atasOS v40 CANLI ISO (atasos-116) = v39 + KDE YIGINI YUKSELTMESI (plan: atasos-tools/docs/notes/v40-plan.md):
#   Qt 6.12.1 LTS (CUPS + FFmpeg multimedia), KDE Frameworks 6.32.0, Plasma 6.6.7 LTS (X11 oturumu: kwin-x11), Gear 26.08.3
#   (dolphin, konsole, kate), yeni: plasma-integration, kscreen, kde-cli-tools, kinfocenter, kde-gtk-config + breeze-gtk,
#   ocean-sound-theme, knighttime, kholidays, libsecret; temel: wayland 1.26.0, wayland-protocols 1.50, libinput 1.32.0.
#   - v40 paketleri atasos-115 ile derlendi (/veri/atasos-paket/v40/paketler, SHA256SUMS); sira v40/sira.txt.
#     sassc + pycairo YALNIZ DERLEME ARACI: ISO'ya kurulmaz.
#   - Kanal paketlerinden v40'in daha yenisini getirdikleri (kcoreaddons, konsole, dolphin, polkit-kde-agent) ve ISO'ya ozel
#     xdg-desktop-portal-kde 6.3.4 kurulmaz.
#   - ESKI YIGIN TEMIZLIGI: Qt 6.8.1 / KF 6.13 / Plasma 6.3.4 atspkg'ye kayitli degildi -> yeni paketler ayni adli dosyalari ezer,
#     gerisi (surumlu kutuphaneler, eski eklenti/QML/plasmoid dosyalari, ozel basliklar) Qt/KDE dizinlerinde HICBIR atspkg
#     paketine ait degilse silinir; yeniden derlenmeyen bilesenler (phonon, kpmcore, Calamares, SDDM QML, qca, QCoro) korunur.
#   - Paketler Calamares'ten ONCE kurulur: Calamares yeni Qt/KF'ye karsi derlenir.
#
# (v39 aciklamasi) atasOS v39 CANLI ISO (atasos-112)''')
r('# Kullanim (Konsole): sudo bash /home/eren/atasos-112-v39-iso.sh   (internet gerekir: Firefox indirilir; ~1-1,5 saat)',
  '# Kullanim (Konsole): sudo bash /home/eren/atasos-116-v40-iso.sh   (internet gerekir: Firefox indirilir; ~1,5 saat)')
r('SUR=39\n','SUR=40\n')
# kanal ISO listesi: v40'in yenisini getirdikleri cikar (satir sonunda da olabilir -> belirtec olarak)
for x in ['kcoreaddons-6.13.0-1','konsole-24.12.3-1','dolphin-24.12.3-1','polkit-kde-agent-6.3.4-1','xdg-desktop-portal-kde-6.3.4-1']:
    yeni, n = re.subn(r'(?<=[\s(])' + re.escape(x) + r'(?=[\s)])', '', s)
    assert n == 1, (x, n); s = yeni
r('''    [[ " ${ISO_PAKETLER[*]} " == *" $ad-$en "* ]] || { echo "HATA: kanalda $ad-$en var ama ISO listesinde yok/eski. Hicbir sey yapilmadi."; exit 1; }''',
  '''    [[ " ${ISO_PAKETLER[*]} " == *" $ad-$en "* ]] && continue
    # v40: kanaldaki surumden YENISI v40 paketlerinde varsa (kcoreaddons, konsole, dolphin, polkit-kde-agent) ISO onu kurar
    v4=$(ls $V4/paketler/$ad-[0-9]*.atspkg.tar.zst 2>/dev/null | sed "s|.*/$ad-||; s|\\.atspkg\\.tar\\.zst||" | sort -V | tail -1)
    [ -n "$v4" ] && [ "$(printf '%s\\n%s\\n' "$en" "$v4" | sort -V | tail -1)" = "$v4" ] && { echo "  kanal $ad-$en yerine v40: $ad-$v4"; continue; }
    echo "HATA: kanalda $ad-$en var ama ISO listesinde yok/eski. Hicbir sey yapilmadi."; exit 1''')
r('''echo "  ISO paketleri: ${#ISO_PAKETLER[@]} dosya, sha256 tamam; kanaldaki her paketin en yeni surumu listede"''',
  '''echo "  ISO paketleri: ${#ISO_PAKETLER[@]} dosya, sha256 tamam; kanaldaki her paketin en yeni surumu listede"
# v40 KDE yigini: v40/sira.txt sirasiyla; kanal: girdileri kanal paketinden (ISO listesinde zaten varsa atlanir)
V40_PAKETLER=()
while read -r is; do
    case $is in
        kanal:*) f=${is#kanal:}; [[ " ${ISO_PAKETLER[*]} " == *" $f "* ]] && continue
                 h=$(awk -v f="$f.atspkg.tar.zst" '$2==f{print $1}' $PK/SHA256SUMS)
                 [ -n "$h" ] && [ "$(sha256sum $PK/$f.atspkg.tar.zst | cut -d' ' -f1)" = "$h" ] || { echo "HATA: kanal paketi $f dogrulanamadi"; exit 1; }
                 V40_PAKETLER+=("$PK/$f.atspkg.tar.zst") ;;
        sassc|pycairo) continue ;;   # yalniz derleme araci
        *) sr=$(bash -c '. "$1"; echo "$name-$version-$release"' _ "$V4/tarifler/$is/tarif") || { echo "HATA: $is tarifi okunamadi"; exit 1; }
           f=$V4/paketler/$sr.atspkg.tar.zst; h=$(awk -v f="${f##*/}" '$2==f{print $1}' $V4/paketler/SHA256SUMS)
           [ -n "$h" ] && [ -f "$f" ] && [ "$(sha256sum "$f" | cut -d' ' -f1)" = "$h" ] || { echo "HATA: v40 paketi $sr yok ya da SHA256SUMS tutmuyor (once atasos-115)"; exit 1; }
           V40_PAKETLER+=("$f") ;;
    esac
done < <(sed 's/#.*//; s/[[:space:]]*$//; /^$/d' $V4/sira.txt)
echo "  v40 KDE yigini: ${#V40_PAKETLER[@]} paket, sha256 tamam (sassc/pycairo haric)"''')
r('PK=/veri/atasos-paket/paketler\n','PK=/veri/atasos-paket/paketler\nV4=/veri/atasos-paket/v40   # v40 KDE yigini (atasos-115)\n')
# 3b (Calamares) 3c'den (paketler) SONRAYA
i3b=s.index('echo "########## 3b  CALAMARES'); i3c=s.index('echo "########## 3c  PAKETLER'); iu=s.index('umount $K/sys $K/proc $K/dev/pts $K/dev\n', i3c)
b3b=s[i3b:i3c]; b3c=s[i3c:iu]
baglama='''for m in dev dev/pts proc sys; do mkdir -p $K/$m; done
mount --bind /dev $K/dev; mount --bind /dev/pts $K/dev/pts; mount -t proc proc $K/proc; mount -t sysfs sysfs $K/sys
crk(){ chroot $K /usr/bin/env -i HOME=/tmp/cal TERM=${TERM:-dumb} LC_ALL=C PATH=/usr/bin:/usr/sbin:/bin:/sbin "$@"; }
'''
assert b3b.count(baglama)==1
b3b=b3b.replace(baglama,'')
v40kur=open('/tmp/claude-1000/-home-eren/ab68e643-7ddd-4467-ae69-fe806e8daec6/scratchpad/v40-kur.sh').read()
a='rm -rf $K/tmp/paketler\ncrk ldconfig\n'
assert b3c.count(a)==1
b3c=b3c.replace(a, a+v40kur)
b3c=b3c.replace('echo "########## 3c  PAKETLER (atspkg kur; yalniz ISO gorunumune) ##########"\n',
                'echo "########## 3c  PAKETLER (kanal + v40 KDE yigini; Calamares\'ten ONCE) ##########"\n'+baglama)
x='-DBUILD_SCHEMA_TESTING=OFF -DINSTALL_CONFIG=OFF'
assert b3b.count(x)==1
b3b=b3b.replace(x,'-DBUILD_SCHEMA_TESTING=OFF -DSKIP_MODULES=plasmalnf -DINSTALL_CONFIG=OFF')
y='echo "  moduller: eski $(echo "$ESKI" | wc -l), yeni $(echo "$YENI" | wc -l)${EKSIK:+; derlenmeyen (eskisi kalir): $EKSIK}"'
assert b3b.count(y)==1
b3b=b3b.replace(y,"""echo "  moduller: eski $(echo "$ESKI" | wc -l), yeni $(echo "$YENI" | wc -l)${EKSIK:+; derlenmeyen (SILINIR - eski Qt/KF/Plasma kutuphanelerine bagli): $EKSIK}"
# v40: derlenmeyen eski moduller eski kutuphanelere bagli (or. plasmalnf -> libPlasma.so.6; Plasma 6.6'da .so.7) -> silinir.
# atasOS settings.conf bunlari KULLANMAMALI:
for m in $EKSIK; do grep -qE "^\\s*-\\s*$m\\s*$" $K/etc/calamares/settings.conf && { echo "HATA: derlenmeyen Calamares modulu $m settings.conf'ta kullaniliyor"; exit 1; }; rm -rf $K/usr/lib64/calamares/modules/$m; done""")
s=s[:i3b]+b3c+'\necho\n'+b3b+s[iu:]
# dogrulama eklemeleri
r('''grep -qx 'GRUB_CMDLINE_LINUX_DEFAULT="quiet loglevel=3 rw"' $K/etc/default/grub''','''# v40
[ "$(readlink $K/usr/lib/libQt6Core.so.6)" = libQt6Core.so.6.12.1 ] && echo "  Qt: 6.12.1" || { echo "  Qt 6.12.1 degil <<<"; H=1; }
for d in plasma-workspace:6.6.7 kwin-x11:6.6.7 kio:6.32.0 kate:26.08.3 libsecret:0.21.8.2 xdg-desktop-portal-kde:6.6.7; do
    grep -qx "version = ${d#*:}" $K/var/lib/atspkg/db/${d%%:*}/PKGINFO 2>/dev/null && echo "  atspkg: ${d%%:*} ${d#*:}" || { echo "  atspkg: ${d%%:*} ${d#*:} YOK <<<"; H=1; }; done
for d in sassc pycairo; do [ -d $K/var/lib/atspkg/db/$d ] && { echo "  derleme araci ISO'da: $d <<<"; H=1; }; done
c=$(grep -cE '\\.so\\.(6\\.8\\.1|6\\.13\\.0|6\\.3\\.4|24\\.12\\.3)$' $O/icerik.txt); [ "$c" = 0 ] && echo "  eski yigin kutuphanesi kalmadi" || { echo "  eski yigin kutuphanesi kaldi: $c <<<"; grep -E '\\.so\\.(6\\.8\\.1|6\\.13\\.0|6\\.3\\.4|24\\.12\\.3)$' $O/icerik.txt | head -5; H=1; }
for y in usr/bin/kwin_x11 usr/bin/startplasma-x11 usr/plugins/printsupport/libcupsprintersupport.so usr/plugins/multimedia/libffmpegmediaplugin.so usr/plugins/platformthemes/KDEPlasmaPlatformTheme6.so usr/lib64/libsecret-1.so.0; do
    grep -qE "^squashfs-root/$y$" $O/icerik.txt && printf '  var : /%s\\n' "$y" || { printf '  YOK : /%s <<<\\n' "$y"; H=1; }; done
grep -qx 'GRUB_CMDLINE_LINUX_DEFAULT="quiet loglevel=3 rw"' $K/etc/default/grub''')
r('''echo "  Sonraki: sanal NVMe'de canli + 'Diski sil' kurulumu; kurulu sistemde: atas9, 'rw', pil (upower), Sistemi Guncelle 'sistem guncel'."''',
  '''echo "  Sonraki: sanal NVMe'de canli Plasma 6.6.7 oturumu + 'Diski sil' kurulumu; kurulu sistemde masaustu, Sistemi Guncelle, yazdirma."''')
open(dst,'w').write(s)
print('yazildi', dst)
