#!/usr/bin/env python3
# atasOS v40: KF 6.32 + ucuncu taraf tarif ureteci (Claude). Calistir: python3 -I v40-tarif-uret.py <v40-dizini> <grup>
#   grup = kf : kaynak/kf ve kaynak/diger arsivlerinden SECILI olanlarin tariflerini yazar ve bagimlilik sirasini (CMakeLists'teki
#               find_package(KF6 ...)/find_package(KF6X ...)/PolkitQt6-1/PlasmaWaylandProtocols/KirigamiAddons) topolojik siraya koyar.
#   Tarifler v40/tarifler/<ad>/tarif; sira v40/sira.txt'e 'qt6' satirindan sonra eklenir (onceki uretim satirlari yenilenir).
# Arsivlerden YALNIZ CMakeLists.txt okunur (hicbir sey calistirilmaz).
import sys, re, tarfile, os, glob

V = sys.argv[1]; GRUP = sys.argv[2]
KAYNAK = os.path.join(V, 'kaynak')

# v39'da kurulu 61 framework + kholidays (plasma-workspace/kdeplasma-addons/knighttime/plasma5support ZORUNLU ister) + ECM
KF = """extra-cmake-modules attica breeze-icons karchive kauth kbookmarks kcmutils kcodecs kcolorscheme kcompletion kconfig
kconfigwidgets kcontacts kcoreaddons kcrash kdbusaddons kdeclarative kded kdesu kdnssd kdoctools kfilemetadata kglobalaccel
kguiaddons kholidays ki18n kiconthemes kidletime kimageformats kio kirigami kitemmodels kitemviews kjobwidgets knewstuff
knotifications knotifyconfig kpackage kparts kpty kquickcharts krunner kservice kstatusnotifieritem ksvg ktexteditor
ktexttemplate ktextwidgets kunitconversion kwallet kwidgetsaddons kwindowsystem kxmlgui modemmanager-qt networkmanager-qt
prison qqc2-desktop-style solid sonnet syndication syntax-highlighting threadweaver""".split()
DIGER = {'polkit-qt-1': '0.201.1', 'plasma-wayland-protocols': '1.23.0', 'kirigami-addons': '1.16.1', 'pulseaudio-qt': '1.9.0'}
# cmake paket adi -> tarif adi (bagimlilik cozumlemesi icin)
OZEL = {'ECM': 'extra-cmake-modules', 'PolkitQt6-1': 'polkit-qt-1', 'PlasmaWaylandProtocols': 'plasma-wayland-protocols',
        'KirigamiAddons': 'kirigami-addons', 'KF6KirigamiAddons': 'kirigami-addons', 'KF6PulseAudioQt': 'pulseaudio-qt'}

def cmake_metni(arsiv, kok):
    t = tarfile.open(arsiv); s = ''
    for m in t.getmembers():
        b = os.path.basename(m.name)
        if m.isfile() and (b == 'CMakeLists.txt' or (b.endswith('.cmake') and not b.startswith('Find') and '/cmake/' not in m.name and not b.endswith('Config.cmake.in'))) and '/autotests/' not in m.name and '/tests/' not in m.name and '/examples/' not in m.name:
            s += t.extractfile(m).read().decode('utf-8', 'replace') + '\n'
    return re.sub(r'#[^\n]*', '', s)

def kf_adi(tarif):   # tarif adi -> KF6 bilesen adi(lar)i (find_package(KF6 COMPONENTS X) icin)
    ozel = {'kirigami': ['Kirigami', 'Kirigami2', 'KirigamiPlatform'], 'kdesu': ['Su'], 'ki18n': ['I18n'], 'kio': ['KIO'],
            'kded': ['KDED'], 'kcmutils': ['KCMUtils'], 'kdnssd': ['DNSSD'], 'syntax-highlighting': ['SyntaxHighlighting'],
            'modemmanager-qt': ['ModemManagerQt'], 'networkmanager-qt': ['NetworkManagerQt'], 'breeze-icons': ['BreezeIcons'],
            'prison': ['Prison'], 'solid': ['Solid'], 'sonnet': ['Sonnet'], 'syndication': ['Syndication'], 'threadweaver': ['ThreadWeaver'],
            'attica': ['Attica'], 'kdoctools': ['DocTools'], 'qqc2-desktop-style': ['QQC2DesktopStyle'], 'kimageformats': ['ImageFormats'],
            'kquickcharts': ['QuickCharts'], 'kirigami-addons': ['KirigamiAddons'], 'kitemmodels': ['ItemModels'], 'kitemviews': ['ItemViews']}
    if tarif in ozel: return ozel[tarif]
    ad = tarif[1:] if tarif.startswith('k') else tarif
    return [w for w in [ad.replace('-', '')] ]

def bagimliliklar(metin, adlar):
    ad2tarif = {}
    for t in adlar:
        for k in kf_adi(t): ad2tarif[k.lower()] = t
    b = set()
    for blk in re.findall(r'find_package\s*\(\s*KF6\b([^)]*)\)', metin, re.S):
        ana = blk.split('OPTIONAL_COMPONENTS')[0]
        for w in re.findall(r'\b[A-Za-z0-9]+\b', ana):
            if w.lower() in ad2tarif: b.add(ad2tarif[w.lower()])
    for m in re.finditer(r'find_package\s*\(\s*(KF6[A-Za-z0-9]+|ECM|PolkitQt6-1|PlasmaWaylandProtocols|KirigamiAddons)\b([^)]*)\)', metin):
        n = m.group(1)
        if n in OZEL: b.add(OZEL[n]); continue
        k = n[3:].lower()
        if k in ad2tarif: b.add(ad2tarif[k])
    return b

TARIF = r'''# atasOS v40 tarifi (v40-tarif-uret.py ile uretildi): {ad} {surum}. {aciklama}
# Yerlesim v39 ile ayni: -DKDE_INSTALL_USE_QT_SYS_PATHS=ON (eklenti /usr/plugins, qml /usr/qml), kutuphane /usr/lib64,
# CMAKE_INSTALL_LIBEXECDIR=libexec. Testler/QCH/Python baglamalari kapali (PySide6/Shiboken6 yok; v39'da da yoktu).
# Derleme sonu: (1) dosyalar yalniz izinli dizinlerde; (2) ABI: v39'da ayni SONAME'li kutuphanenin KALDIRILAN guclu sembolleri
# yeniden derlenmeyecek bir tuketicide (SDDM/Calamares/kpmcore/qca/phonon/QCoro) kullaniliyorsa DUR. Eski: tum disa acik
# GUCLU sembolleri yenide (zayif/tekil sablon ornekleri haric; KF'nin kendi API'si).
name={paket}
version={surum}
release={release}
description="{aciklama}"
depends=()
source=({arsiv})

build() {{
    cd "$srcdir/{dizin}" || exit 1
{hazirlik}    export PKG_CONFIG_PATH=/usr/lib64/pkgconfig:/usr/lib/pkgconfig:/usr/share/pkgconfig
    cmake -S . -B build -G Ninja -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_INSTALL_LIBEXECDIR=libexec -DCMAKE_BUILD_TYPE=Release \
        -DKDE_INSTALL_USE_QT_SYS_PATHS=ON -DBUILD_TESTING=OFF -DBUILD_QCH=OFF -DBUILD_PYTHON_BINDINGS=OFF {ek} || exit 1
    # -k 0: bir dosya derlenemezse digerlerini surdur -> bir calismada TUM hatali dosyalar gorulur
    cmake --build build --parallel "$(nproc)" -- -k 0 || exit 1
    DESTDIR="$pkgdir" cmake --install build || exit 1
    local LC_ALL=C f d n=0 eksik y e kullanan u
    d=$(cd "$pkgdir" && find . ! -type d | sed 's|^\./||' | grep -vE '^(usr/(bin|lib64|libexec|include|share|plugins|qml|mkspecs|metatypes|modules|lib/(systemd|udev|sysctl\.d|tmpfiles\.d|pam\.d|environment\.d|cmake|pkgconfig)|lib/[^/]*\.so[.0-9]*$)|etc/(xdg|dbus-1|udev))/' || true)
    [ -z "$d" ] || {{ echo "izinsiz dizine dosya:"; echo "$d" | head; exit 1; }}
    [ {abi} = 1 ] || echo "ABI: bu grupta karsilastirma yok (Plasma/Gear ABI garantisi vermez; tum tuketiciler yeniden derlenir)"
    [ {abi} = 1 ] && for f in "$pkgdir"/usr/lib64/lib*.so.[0-9]*; do
        [ -L "$f" ] || continue; y=${{f##*/}}; case $y in *.so.[0-9]|*.so.[0-9][0-9]) ;; *) continue;; esac
        e=$(readlink -f "/usr/lib64/$y" 2>/dev/null); [ -f "$e" ] || continue
        # yalniz GUCLU semboller (T/D/B/R/G): zayif (W/V) ve tekil (u) olanlar Qt basliklarindan gelen sablon ornekleri
        # (QSharedDataPointer::detach_helper, qRegisterNormalizedMetaType ...) - kutuphanenin kendi API'si degil
        eksik=$(comm -23 <(nm -D --defined-only "$e" | awk '$2 ~ /^[TDBRG]$/{{print $3}}' | sort -u) <(nm -D --defined-only "$(readlink -f "$f")" | awk '$2 ~ /^[TDBRG]$/{{print $3}}' | sort -u))
        if [ -z "$eksik" ]; then echo "ABI: $y eski surumun tum sembollerini veriyor"; continue; fi
        # kaldirilan sembol YALNIZ yeniden derlenmeyecek bir tuketici (SDDM, Calamares, kpmcore, qca, phonon, QCoro) kullaniyorsa
        # sorun: KF/Plasma/Gear zaten yeniden derleniyor. (kauth: BackendsManager::auth/helper ic statikler -> yanlis alarm idi)
        kullanan=$(find /usr/bin /usr/sbin /usr/lib /usr/lib64 /usr/libexec /usr/plugins -xdev -type f \( -name '*sddm*' -o -name '*qca*' -o -name '*phonon*' -o -name 'libQCoro6*' -o -name '*kpmcore*' -o -path '*/calamares/*' -o -name '*calamares*' \) 2>/dev/null \
            | while read -r u; do nm -D --undefined-only "$u" 2>/dev/null | awk '{{print $2}}' | sed 's/@.*//' | sort -u | comm -12 - <(echo "$eksik") | sed "s|^|$u: |"; done)
        if [ -n "$kullanan" ]; then echo "ABI: $y kaldirilan sembolleri yeniden derlenmeyecek tuketici kullaniyor:"; echo "$kullanan" | head -5; n=1
        else echo "ABI: $y $(echo "$eksik" | wc -l) sembol kaldirildi (or. $(echo "$eksik" | head -1)); yeniden derlenmeyecek hicbir tuketici kullanmiyor"; fi
    done
    [ $n = 0 ] || exit 1
    echo "{ad} {surum}: $(cd "$pkgdir" && find . ! -type d | wc -l) dosya"
}}
'''

def yaz(ad, surum, arsiv, aciklama, ek='', abi=1, hazirlik='', release=1, paket=None):
    dizin = os.path.basename(arsiv)[:-len('.tar.xz')]
    d = os.path.join(V, 'tarifler', ad); os.makedirs(d, exist_ok=True)
    open(os.path.join(d, 'tarif'), 'w').write(TARIF.format(ad=ad, paket=paket or ad, surum=surum, arsiv=os.path.basename(arsiv), dizin=dizin, aciklama=aciklama, ek=ek, abi=abi, hazirlik=hazirlik, release=release))
    open(os.path.join(d, 'kancalar'), 'w').write('kurulum_sonrasi() { ldconfig 2>/dev/null; true; }\n')

def sira_yaz(grup, sira):
    """sira.txt'te '# --- <grup> (uretildi' blogunu (varsa) yenisiyle degistirir; diger bloklar ve elle yazilan bas korunur."""
    sf = os.path.join(V, 'sira.txt'); satirlar = open(sf).read().rstrip('\n').split('\n')
    bloklar, bas, ad = {}, [], None
    for l in satirlar:
        m = re.match(r'^# --- (\w+) \(uretildi', l)
        if m: ad = m.group(1); bloklar.setdefault(ad, []); continue
        (bloklar[ad] if ad else bas).append(l)
    bloklar[grup] = sira
    sirali = [g for g in ('kf', 'arac', 'plasma') if g in bloklar]
    out = bas + sum([[f'# --- {g} (uretildi: v40-tarif-uret.py {g})'] + [x for x in bloklar[g] if x.strip()] for g in sirali], [])
    open(sf, 'w').write('\n'.join(out) + '\n')

def topo(bag, liste):
    sira, gorulen, gecici = [], set(), set()
    def ziyaret(t):
        if t in gorulen: return
        if t in gecici: sys.exit('dongu: ' + t)
        gecici.add(t)
        for b in sorted(bag[t]): ziyaret(b)
        gecici.discard(t); gorulen.add(t); sira.append(t)
    for t in sorted(liste): ziyaret(t)
    return sira

if GRUP == 'kf':
    liste = {}
    for t in KF:
        a = os.path.join(KAYNAK, 'kf', f'{t}-6.32.0.tar.xz'); assert os.path.isfile(a), a
        liste[t] = ('6.32.0', a, f'KDE Frameworks {t} 6.32.0 (v39: 6.13.0)')
    for t, s in DIGER.items():
        a = os.path.join(KAYNAK, 'diger', f'{t}-{s}.tar.xz'); assert os.path.isfile(a), a
        liste[t] = (s, a, f'{t} {s} (KDE yigini, v40)')
    liste['kholidays'] = ('6.32.0', liste['kholidays'][1], 'KDE Frameworks kholidays 6.32.0 (YENI: Plasma 6.6 takvim tatilleri, zorunlu)')
    bag = {t: bagimliliklar(cmake_metni(a, t), list(liste)) - {t} for t, (s, a, _) in liste.items()}
    for t in liste:
        if t != 'extra-cmake-modules': bag[t].add('extra-cmake-modules')
    # kauth polkit arka ucu, kwindowsystem wayland eklentisi -> once polkit-qt-1, plasma-wayland-protocols
    bag['kauth'].add('polkit-qt-1'); bag['kwindowsystem'].add('plasma-wayland-protocols')
    bag['polkit-qt-1'].discard('extra-cmake-modules'); bag['plasma-wayland-protocols'] |= set()
    sira = topo(bag, liste)
    for t in sira:
        s, a, ac = liste[t]
        ek = ''
        if t == 'prison': ek = '-DWITH_DMTX=OFF -DWITH_ZXING=OFF -DWITH_MULTIMEDIA=OFF'   # v39: yalniz qrencode; libdmtx/zxing yok, PrisonScanner yoktu
        if t == 'polkit-qt-1': ek = '-DQT_MAJOR_VERSION=6'   # QT_MAJOR_VERSION verilmezse Qt5 arar
        if t == 'breeze-icons': ek = '-DWITH_ICON_GENERATION=OFF'   # v39: lxml yok, 24px uretilmemis; rcc yok (varsayilan OFF)
        KFHAZ = {'kcmutils': r"""    # KF 6.32'de KCMUtilsQuick'in Qt6::Qml baglantisi PUBLIC'ten PRIVATE'a alindi; v39 KF 6.13'te PUBLIC'ti. Plasma 6.6.7
    # (KF 6.22 alt siniri) buna gore yazilmadi: qqml.h / QQmlParserStatus kullanan KCM'ler (kinfocenter vb.) derlenmiyor.
    # Eski arayuz geri getirilir: Qt6::Qml PUBLIC'e de eklenir (PRIVATE'taki kopya zararsiz).
    grep -q '^    Qt6::QmlIntegration$' src/quick/CMakeLists.txt || exit 1
    sed -i 's/^    Qt6::QmlIntegration$/    Qt6::QmlIntegration\n    Qt6::Qml/' src/quick/CMakeLists.txt
    [ "$(grep -c '^    Qt6::Qml$' src/quick/CMakeLists.txt)" = 2 ] || { echo "kcmutils Qt6::Qml PUBLIC eklenemedi"; exit 1; }
"""}
        KFREL = {'kcmutils': 2}   # release 2: Qt6::Qml PUBLIC (2026-12-02)
        yaz(t, s, a, ac, ek, hazirlik=KFHAZ.get(t, ''), release=KFREL.get(t, 1))

    sira_yaz('kf', sira)
    print(len(sira), 'tarif;', 'sira:', ' '.join(sira))
    for t in sira: print(f'  {t}: {" ".join(sorted(bag[t] - {"extra-cmake-modules"}))}')

if GRUP == 'plasma':
    PL = """aurorae breeze kactivitymanagerd kdecoration kdeplasma-addons kglobalacceld kpipewire kscreenlocker kwayland kwin kwin-x11
    layer-shell-qt libkscreen libksysguard libplasma milou plasma5support plasma-activities plasma-activities-stats plasma-desktop
    plasma-nm plasma-pa plasma-workspace polkit-kde-agent-1 powerdevil qqc2-breeze-style systemsettings xdg-desktop-portal-kde
    plasma-integration kscreen kde-cli-tools kinfocenter kde-gtk-config breeze-gtk ocean-sound-theme knighttime spectacle""".split()
    # spectacle: 2026-12-02'de cikarilmisti (OpenCV>=4.7 + KQuickImageEditor ZORUNLU); 2026-12-03 kullanici karariyla GERI:
    # opencv (core+imgproc) + highway + kquickimageeditor 'arac' blogunda (KF'den sonra, Plasma'dan once)
    GEAR = ['dolphin', 'konsole', 'kate']
    liste = {}
    for t in PL:
        a = os.path.join(KAYNAK, 'plasma', f'{t}-6.6.7.tar.xz'); assert os.path.isfile(a), a
        liste[t] = ('6.6.7', a, f'KDE Plasma {t} 6.6.7 LTS')
    for t in GEAR:
        a = os.path.join(KAYNAK, 'gear', f'{t}-26.08.3.tar.xz'); assert os.path.isfile(a), a
        liste[t] = ('26.08.3', a, f'KDE Gear {t} 26.08.3')
    metin = {t: cmake_metni(a, t) for t, (_, a, _) in liste.items()}
    # her bilesenin KURDUGU cmake paket adlari (XxxConfig.cmake / install(EXPORT XxxTargets))
    saglar = {}
    for t, m in metin.items():
        for n in set(re.findall(r'\b([A-Za-z][A-Za-z0-9]+)Config\.cmake', m)) | set(re.findall(r'install\s*\(\s*EXPORT\s+([A-Za-z0-9]+)Targets', m)):
            if n.startswith('KF6') and t not in ('libkscreen',): continue
            saglar.setdefault(n, t)
    # libkscreen KF6Screen'i saglar; kwin KWinDBusInterface + KWinEffects; kwin-x11 KWinX11*
    bag = {}
    for t, m in metin.items():
        b = set()
        for n in re.findall(r'find_package\s*\(\s*([A-Za-z][A-Za-z0-9]+)', m):
            if n in saglar and saglar[n] != t: b.add(saglar[n])
        for blk in re.findall(r'find_package\s*\(\s*(?:Plasma|KF6)\b([^)]*)\)', m, re.S):   # find_package(Plasma 6 COMPONENTS ...)
            for w in re.findall(r'\b[A-Za-z0-9]+\b', blk.split('OPTIONAL_COMPONENTS')[0]):
                if w in saglar and saglar[w] != t: b.add(saglar[w])
        bag[t] = b
    # Plasma kitaplik adlari (find_package(Plasma) = libplasma; PlasmaQuick da libplasma)
    for t, m in metin.items():
        if re.search(r'find_package\s*\(\s*Plasma\b', m) and t != 'libplasma': bag[t].add('libplasma')
        if re.search(r'find_package\s*\(\s*KF6Screen\b|KF6 [^)]*\bScreen\b', m) and t != 'libkscreen': bag[t].add('libkscreen')
    sira = topo(bag, liste)
    for t in sira:
        s_, a, ac = liste[t]
        # breeze / plasma-integration: Qt5 surumu varsayilan ACIK; atasOS'ta Qt5 yok
        EK = {'breeze': '-DBUILD_QT5=OFF', 'plasma-integration': '-DBUILD_QT5=OFF',
              'plasma-nm': '-DBUILD_OPENCONNECT=OFF',   # openconnect + QtWebEngine yok
              'konsole': '-DWITH_LIBSSH=OFF'}   # libssh yok; v39 konsole 24.12 de libssh'siz
        # kaynak hazirligi (her degisiklik grep ile dogrulanir; eslesmezse DUR)
        HAZ = {'spectacle': r"""    # QR tarama KAPALI (kullanici, 2026-12-04): KF6::PrisonScanner zxing-cpp ister; prison v39 gibi tarayicisiz derlendi.
    # ExportManager::scanQRCode() bos kalir (QR bulunmamis gibi); diger ozellikler ayni.
    [ "$(grep -c '^#include <Prison/' src/ExportManager.cpp)" = 2 ] && [ "$(grep -c 'Prison::' src/ExportManager.cpp)" = 1 ] || { echo "Spectacle Prison kullanimi beklenenden farkli"; exit 1; }
    sed -i -e '/^#include <Prison\//d' -e '/^    auto scan = \[this\] {$/,/^    auto future = QtConcurrent::run(scan);$/d' src/ExportManager.cpp
    ! grep -q 'Prison' src/ExportManager.cpp && [ "$(grep -A2 '^void ExportManager::scanQRCode()$' src/ExportManager.cpp | tr -d '\n ')" = 'voidExportManager::scanQRCode(){}' ] || { echo "scanQRCode yamasi tutmadi"; exit 1; }
    sed -i '/^    KF6::PrisonScanner$/d' src/CMakeLists.txt && sed -i 's/ KF6::PrisonScanner//' tests/CMakeLists.txt
    ! grep -rq 'PrisonScanner' src/CMakeLists.txt tests/CMakeLists.txt || { echo "PrisonScanner baglantisi kaldi"; exit 1; }
""", 'plasma-workspace': r"""    # Qt 6.12 / KF 6.32 basliklari <QFileInfo>'yu artik dolayli getirmiyor; iconsmodel.cpp kendisi include etmiyordu
    grep -q '^#include <QCollator>$' kcms/icons/iconsmodel.cpp && ! grep -q '^#include <QFileInfo>$' kcms/icons/iconsmodel.cpp || exit 1
    sed -i 's/^#include <QCollator>$/#include <QCollator>\n#include <QFileInfo>/' kcms/icons/iconsmodel.cpp && grep -q '^#include <QFileInfo>$' kcms/icons/iconsmodel.cpp || exit 1
""", 'kinfocenter': r"""    # atasOS'ta Vulkan YOK (baslik/yukleyici/Mesa surucusu yok; Qt 6.12.1 vulkan'siz) -> vulkan KCM + yardimcisi cikarilir;
    # about-distro'nun kullandigi tek Vulkan enum'u yerinde tanimlanir. energy KCM: QQmlParserStatus (QtQml) baglanti
    # listesinde Qt::Qml yok (KCMUtils 6.32 artik tasimiyor) -> eklenir.
    sed -i '/add_subdirectory(vulkan)/d' kcms/CMakeLists.txt && ! grep -q 'add_subdirectory(vulkan)' kcms/CMakeLists.txt || exit 1
    sed -i '/add_subdirectory(vulkan-helper)/d' kcms/about-distro/src/CMakeLists.txt && ! grep -q vulkan-helper kcms/about-distro/src/CMakeLists.txt || exit 1
    # about-distro (GPUEntry*, opengl-helper) Vulkan'dan YALNIZ VkPhysicalDeviceType sabitlerini kullanir ve onlari <QVulkanInstance>
    # uzerinden alir. Bu enum Vulkan belirtiminde sabittir (OTHER=0 INTEGRATED=1 DISCRETE=2 VIRTUAL=3 CPU=4) -> include yerine tanim.
    k=$(grep -rohE '\bVk[A-Za-z]+|\bVK_[A-Z_]+' kcms/about-distro/src --include=*.cpp --include=*.h --exclude-dir=vulkan-helper | sort -u | tr '\n' ' ')
    [ "$k" = "VK_PHYSICAL_DEVICE_TYPE_CPU VK_PHYSICAL_DEVICE_TYPE_DISCRETE_GPU VK_PHYSICAL_DEVICE_TYPE_INTEGRATED_GPU VK_PHYSICAL_DEVICE_TYPE_MAX_ENUM VK_PHYSICAL_DEVICE_TYPE_OTHER VK_PHYSICAL_DEVICE_TYPE_VIRTUAL_GPU VkPhysicalDeviceType " ] \
        || { echo "about-distro beklenmeyen Vulkan sembolleri kullaniyor: $k"; exit 1; }
    for f in kcms/about-distro/src/GPUEntry.h kcms/about-distro/src/opengl-helper/main.cpp; do
        [ "$(grep -c '^#include <QVulkanInstance>$' "$f")" = 1 ] || { echo "$f: QVulkanInstance include'u beklenen bicimde degil"; exit 1; }
        sed -i 's|^#include <QVulkanInstance>$|/* atasOS: Qt Vulkan\x27siz; Vulkan belirtimindeki sabit enum */ typedef enum VkPhysicalDeviceType { VK_PHYSICAL_DEVICE_TYPE_OTHER = 0, VK_PHYSICAL_DEVICE_TYPE_INTEGRATED_GPU = 1, VK_PHYSICAL_DEVICE_TYPE_DISCRETE_GPU = 2, VK_PHYSICAL_DEVICE_TYPE_VIRTUAL_GPU = 3, VK_PHYSICAL_DEVICE_TYPE_CPU = 4, VK_PHYSICAL_DEVICE_TYPE_MAX_ENUM = 0x7FFFFFFF } VkPhysicalDeviceType;|' "$f"
        grep -q 'typedef enum VkPhysicalDeviceType' "$f" || exit 1
    done
    grep -q '^  Qt::Gui$' kcms/energy/CMakeLists.txt || exit 1
    sed -i 's/^  Qt::Gui$/  Qt::Gui\n  Qt::Qml/' kcms/energy/CMakeLists.txt && grep -q '^  Qt::Qml$' kcms/energy/CMakeLists.txt || exit 1
"""}
        # paket ADI kanaldakiyle ayni olmali: kanal 'polkit-kde-agent' (temel.list'te) -> aksi halde Sistemi Guncelle kanal 6.3.4'u
        # v40'in 6.6.7'sinin USTUNE kurar (iki paket ayni dosyalar). Tarif dizini arsiv adini (polkit-kde-agent-1) korur.
        PAKETAD = {'polkit-kde-agent-1': 'polkit-kde-agent'}
        yaz(t, s_, a, ac, EK.get(t, ''), abi=0, hazirlik=HAZ.get(t, ''), paket=PAKETAD.get(t))
    sira_yaz('plasma', sira)
    print(len(sira), 'tarif;', 'sira:', ' '.join(sira))
    for t in sira: print(f'  {t}: {" ".join(sorted(bag[t]))}')
    print('saglanan cmake adlari:', ' '.join(f'{k}->{v}' for k, v in sorted(saglar.items())))

if GRUP == 'arac':   # elle yazilmis derleme araci tarifleri (breeze-gtk icin); yalniz sira blogu
    # sassc/pycairo: YALNIZ derleme araci (ISO'ya girmez). highway/opencv/kquickimageeditor: Spectacle'in CALISMA ZAMANI kutuphaneleri.
    sira_yaz('arac', ['sassc', 'pycairo', 'highway', 'opencv', 'kquickimageeditor']); print('arac: sassc pycairo highway opencv kquickimageeditor')
