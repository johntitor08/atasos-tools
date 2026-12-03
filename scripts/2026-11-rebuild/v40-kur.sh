# v40: KDE yigini (Qt 6.12.1 / KF 6.32 / Plasma 6.6.7 / Gear 26.08.3) - kanal paketlerinden SONRA, Calamares'ten ONCE
mkdir -p $K/tmp/v40
for f in "${V40_PAKETLER[@]}"; do
    cp "$f" $K/tmp/v40/ && crk atspkg kur "/tmp/v40/${f##*/}" > "$O/kur-v40-${f##*/}.log" 2>&1 \
        || { echo "HATA: ${f##*/} kurulamadi:"; tail -n 10 "$O/kur-v40-${f##*/}.log" | sed 's/^/    /'; exit 1; }
    rm -f "$K/tmp/v40/${f##*/}"
done
rmdir $K/tmp/v40; crk ldconfig
echo "  v40 KDE yigini kuruldu: ${#V40_PAKETLER[@]} paket ($(readlink $K/usr/lib/libQt6Core.so.6) | plasma-workspace $(sed -n 's/^version = //p' $K/var/lib/atspkg/db/plasma-workspace/PKGINFO))"
# v40: ESKI YIGIN TEMIZLIGI - Qt/KDE dizinlerinde HICBIR atspkg paketine ait olmayan dosyalar (yeniden derlenmeyenler korunur)
python3 -I - "$K" "$O/eski-yigin-silinen.txt" <<'PYE' || { echo "HATA: eski yigin temizligi"; exit 1; }
import sys, os, re, glob
from collections import Counter
K, liste = sys.argv[1], sys.argv[2]
sahipli = set()
for f in glob.glob(K + '/var/lib/atspkg/db/*/files'):
    for l in open(f, errors='replace'):
        l = l.strip().rstrip('/')
        if l: sahipli.add('/' + l.lstrip('/'))
if len(sahipli) < 50000: sys.exit('atspkg kayitlari beklenenden az (%d): v40 paketleri kurulmamis olabilir' % len(sahipli))
desen = re.compile(r'^/usr/(lib/libQt6|lib/cmake/Qt6|include/Qt|mkspecs/|plugins/|qml/|lib64/libKF6|lib64/cmake/KF6|include/KF6/|lib64/libexec/kf6/|share/kf6/|share/plasma/|share/kwin|share/knotifications6/|share/kservices6/|share/kservicetypes6/|libexec/qt6|'
                   r'lib64/(libplasma|libPlasma|libkwin|libkworkspace|libKWayland|libKScreen|libKSysGuard|libtaskmanager|libnotificationmanager|libkdecorations|libKPipeWire|libpowerdevil|libLayerShell|libKGlobalAccel|libkfontinst|libklipper|libkmpris|libcolorcorrect|libbatterycontrol|libprocesscore|libplasma-volume|libKF6Screen|libdolphin|libkonsole|libkate|libPlasmaActivities|libKirigami|libkquickcontrols|libQuickCharts|libkcmkwincommon|libweather_ion|libplasmanm_))')
# yeniden derlenmeyen bilesenler (v40'ta paketi yok, ISO'da kalmali)
koru = re.compile(r'^/usr/(plugins/kpmcore/|plugins/designer/phonon|qml/SddmComponents/|lib64/calamares/|share/calamares/|include/(qca|QCoro|qcoro)|lib/qca-qt6/|plugins/designer/libqca)')
sil = []
for kok, dizinler, dosyalar in os.walk(K + '/usr'):
    for d in dosyalar:
        tam = os.path.join(kok, d); y = tam[len(K):]
        if desen.match(y) and not koru.match(y) and y not in sahipli:
            sil.append(y)
for y in sil:
    os.unlink(K + y)
for kok, dizinler, dosyalar in sorted(os.walk(K + '/usr'), key=lambda x: -len(x[0])):
    y = kok[len(K):]
    if desen.match(y + '/') and not koru.match(y + '/') and not os.listdir(kok): os.rmdir(kok)
open(liste, 'w').write('\n'.join(sorted(sil)) + '\n')
c = Counter('/'.join(y.split('/')[:4]) for y in sil)
print('  eski yigin: %d dosya silindi (liste: %s); en cok: %s' % (len(sil), liste, ', '.join('%s %d' % kv for kv in c.most_common(5))))
PYE
# temizlikten sonra: eklenti/QML/lib64 kutuphanelerinde ve Plasma/KDE programlarinda eksik kutuphane OLMAMALI
# (Calamares haric: 3b'de yeni Qt/KF/Plasma'ya karsi yeniden derlenir ve kendi denetimi var; eski plasmalnf libPlasma.so.6 ister,
#  Plasma 6.6'da libPlasma.so.7)
EKS=$(crk sh -c 'find /usr/plugins /usr/qml /usr/lib64 -maxdepth 5 -name "*.so*" -type f -not -path "/usr/lib64/calamares/*" 2>/dev/null | while read f; do ldd "$f" 2>/dev/null | grep -q "not found" && echo "$f: $(ldd "$f" | grep "not found" | head -2 | tr -s " " | tr "\n" " ")"; done; for b in plasmashell kwin_x11 kwin_wayland startplasma-x11 systemsettings dolphin konsole kate kinfocenter sddm-greeter-qt6; do [ -e /usr/bin/$b ] && ldd /usr/bin/$b | grep -q "not found" && echo "/usr/bin/$b"; done' | head -20)
[ -z "$EKS" ] || { echo "HATA: eski yigin temizliginden/v40'tan sonra eksik kutuphane:"; echo "$EKS" | sed 's/^/    /'; exit 1; }
echo "  eksik kutuphane yok (eklentiler, QML, lib64, Plasma/KDE programlari)"
