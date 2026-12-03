#!/usr/bin/env bash
# atasos-114: v40 (KDE yigini yukseltmesi) icin p5 ENVANTERI. SALT-OKUNUR: p5 losetup -r ile baglanir, HICBIR SEY yazilmaz.
#   1) /sources altindaki kaynak arsivleri (Qt/KDE/ucuncu taraf hangi surumlerden derlendi)
#   2) Qt6 / KF6 / Plasma kutuphanelerine bagli her ELF (NEEDED) -> yukseltmede yeniden derlenmesi ya da denetlenmesi gerekenler
#   3) Qt6 eklentileri ve QML modulleri ozeti
# Cikti: /veri/atasos-paket/v40/envanter-*.txt (eren'e ait)
# Kullanim (Konsole): sudo bash /home/eren/atasos-114-v40-envanter.sh
set -uo pipefail
export LC_ALL=C
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0"; exit 1; }
. "$(dirname "$(readlink -f "$0")")/atasos-guvenli-bagla.sh" || { echo "HATA: atasos-guvenli-bagla.sh yok"; exit 1; }
exec 9>/run/atasos-betik.lock
flock -n 9 || { echo "  Baska bir atasOS betigi calisiyor. Hicbir sey yapilmadi."; exit 1; }
A=/mnt/atasos; C=/veri/atasos-paket/v40
grep -q '^/dev/nvme0n1p5 ' /proc/mounts && { echo "  p5 baska bir yerde bagli; once ayir. Hicbir sey yapilmadi."; exit 1; }
mkdir -p $C
guvenli_bagla /dev/nvme0n1p5 $A okuma || exit 1
trap 'guvenli_ayir $A; chown -R 1000:1000 $C 2>/dev/null' EXIT
echo "== p5 salt-okunur bagli: $(findmnt -no SOURCE,OPTIONS $A)"

echo "== 1/3 kaynak arsivleri (/sources)"
if [ -d $A/sources ]; then
    find $A/sources -maxdepth 3 -type f \( -name '*.tar*' -o -name '*.tgz' -o -name '*.zip' \) -printf '%P\t%s\n' | sort > $C/envanter-kaynaklar.txt
    echo "   $(wc -l < $C/envanter-kaynaklar.txt) arsiv"
    grep -iE 'qt|kf|plasma|kwin|breeze|kde|kirigami|phonon|polkit-qt|qcoro|wayland|ecm|extra-cmake' $C/envanter-kaynaklar.txt | wc -l | sed 's/^/   Qt\/KDE ile ilgili: /'
else
    echo "   $A/sources YOK" | tee $C/envanter-kaynaklar.txt
fi

echo "== 2/3 Qt6/KF6/Plasma'ya bagli ELF'ler (birkac dakika)"
: > $C/envanter-bagimlilar.txt
find $A/usr $A/opt $A/etc -xdev -type f \( -perm -u+x -o -name '*.so' -o -name '*.so.*' \) 2>/dev/null | while read -r f; do
    n=$(readelf -d "$f" 2>/dev/null | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p' | grep -E '^lib(Qt6|KF6|Plasma|kwin|kworkspace|KWayland|PlasmaQuick|phonon4qt6|polkit-qt6|QCoro6|KPipeWire|KScreenLocker|KSysGuard|taskmanager|notificationmanager|LayerShellQt|kdecorations3)' | tr '\n' ' ')
    [ -n "$n" ] && printf '%s\t%s\n' "${f#$A}" "$n"
done | sort > $C/envanter-bagimlilar.txt
echo "   $(wc -l < $C/envanter-bagimlilar.txt) ELF Qt6/KF6/Plasma'ya bagli"

echo "== 3/3 eklenti/QML ozeti"
{ echo "# Qt6 eklenti dizinleri"; find $A/usr/plugins $A/usr/lib/qt6/plugins $A/usr/lib64/qt6/plugins -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sed "s|^$A||" | sort
  echo "# QML modulleri (ust duzey)"; find $A/usr/qml $A/usr/lib/qt6/qml $A/usr/lib64/qt6/qml -mindepth 1 -maxdepth 2 -type d 2>/dev/null | sed "s|^$A||" | sort
  echo "# atspkg kayitli paketler (p5)"; ls $A/var/lib/atspkg/db 2>/dev/null
  echo "# cmake / meson / ninja / python"; ls $A/usr/share | grep -E '^cmake-'; for b in meson ninja python3 perl; do [ -x $A/usr/bin/$b ] && echo "$b var"; done
} > $C/envanter-ozet.txt
echo "   $(wc -l < $C/envanter-ozet.txt) satir"
echo
echo "  TAMAM. Ciktilar: $C/envanter-*.txt (p5'e hicbir sey yazilmadi)"
