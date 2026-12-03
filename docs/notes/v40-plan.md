# v40 planı: KDE yığını yükseltmesi

Durum: v40 ISO ÜRETİLDİ + VM'de doğrulandı (2026-12-03; atasos-live-v40.iso, sha256 e1988ec6…). İlk durum: TASLAK (2026-12-01). KARAR (kullanıcı, 2026-12-01): Plasma 6.6 LTS, X11 kalır; 6.8 (yalnız Wayland) değil. v39 yayında (Qt 6.8.1 / KF6 6.13.0 / Plasma 6.3.4 / Gear 24.12.3).

## 1. Bugünkü yığın (v39 squashfs'inden)

| Katman | Sürüm | Kapsam |
|---|---|---|
| Qt | 6.8.1 | 101 modül kütüphanesi (qt-everywhere, QtWebEngine YOK); /usr/lib + /usr/lib/cmake |
| KDE Frameworks | 6.13.0 | ~62 framework (62 KF6 cmake paketi); /usr/lib64 |
| Plasma | 6.3.4 | ~35 kütüphaneli bileşen (kwin, plasma-workspace, powerdevil, kscreenlocker, ksysguard, kpipewire, kdecoration ...) + QML/KCM paketleri |
| KDE Gear | 24.12.3 | dolphin, konsole, kate/kwrite (+ 18. partideki güvenlik yamaları) |
| Üçüncü taraf | | phonon 4.12.0, polkit-qt6 0.200, qcoro6, kirigami-addons, plasma-wayland-protocols, KF6 dışı KDE kütüphaneleri |
| Araç/temel | | cmake 3.31, wayland 1.23.1, libinput (soname 10.13.0; paket sürümü envanterde), libdrm 2.4.123, libdisplay-info 0.2.0, pipewire 1.2.8, xkbcommon |

## 2. Hedef (Aralık 2026)

| Katman | Hedef | Neden |
|---|---|---|
| Qt | **6.12.1 LTS** (23 Kas 2026; 6.12.2 Ocak 2027) | 6.12 LTS; Plasma 6.6 en az Qt 6.10 ister, KF 6.32 en az 6.10 |
| KDE Frameworks | **6.32.0** (13 Kas 2026; aylık) | en az Qt 6.10; Plasma 6.6 en az KF 6.22 ister |
| Plasma | **6.6.7 LTS** (16 Eki 2026; 3 yıl hata düzeltmesi) | **X11 oturumu var.** Plasma 6.8 (Kas 2026) yalnız Wayland: X11 oturumu ve kwin-x11 KALDIRILDI. atasOS'ta Wayland oturumu v32'den beri gizli (açılmıyordu) |
| KDE Gear | 26.08.x (son kararlı) | dolphin/konsole/kate güncel; ayrı güvenlik yamasına gerek kalmaz |

Neden 6.8 değil: 6.8'e geçmek önce atasOS'ta Wayland oturumunu çalışır hale getirmeyi gerektirir (sürücü/mesa/kwin_wayland; v31-v32'de açılmıyordu). Bu ayrı ve belirsiz bir iş. 6.6 LTS X11'i korur ve Şubat 2029'a kadar hata düzeltmesi alır. Wayland çalışmasi v41+ hedefi olabilir.

Risk: Plasma 6.6, Qt 6.10/6.11 ile çıktı; Qt 6.12 ile derlenmesi beklenir (LTS dağıtımlarının yolu) ama doğrulanmadı. Sorun çıkarsa yedek: Qt 6.11.3 (son 6.11).

## 3. Yöntem

- **Derleme:** 82'deki gibi p5 salt-okunur + overlay katman; her bileşen atspkg tarifi -> paket. Sıra: Qt -> ECM -> KF (bağımlılık sırası, tier 1-4) -> üçüncü taraf (phonon, polkit-qt6, qcoro, kirigami-addons, plasma-wayland-protocols) -> Plasma -> Gear. Yeni betik: `atasos-115-kde-derle.sh` (82'nin KDE'ye özel kardeşi; tarifler büyük ölçüde aynı cmake kalıbı -> tarif üreteci).
- **Kaynak doğrulama:** KDE tar'ları `.sig` (KDE release-keyring) + Arch PKGBUILD sha256 çapraz denetimi; Qt tar'ları download.qt.io sha256 + Arch sha256.
- **ABI:** Qt/KF/Plasma'ya bağlı ama yükseltilmeyen her şey (Calamares, kpmcore, flatpak'ın Qt'siz kısmı hariç, polkit-kde-agent, xdg-desktop-portal-kde, Firefox yok) yeniden derlenmeli ya da `ldd`/sembol denetiminden geçmeli. Liste: p5'te Qt6/KF6'ya bağlı tüm ELF'ler (envanter adımı).
- **Dağıtım:** v40 önce YALNIZ ISO. Kanal üzerinden kurulu sistemlere Qt/KDE yükseltmesi (çalışan oturumun altından ~200 paket) ayrı karar: v40 sonrası, ayrı deneme.
- **Deneme:** VM (canlı + Diski sil + kurulu); p4'e 97 ile değil (çok büyük) — p4 için ayrı yol düşünülecek.

## 3b. Envanter sonuçları (atasos-114, 2026-12-01; çıktı /veri/atasos-paket/v40/)

- p5 `/sources`'ta Qt/KDE arşivi YOK (yalnız kauth/milou/powerdevil 6.3.4). Qt/KDE başka yerde derlenmiş; bileşen listesi kurulu dosyalardan çıkarıldı.
- **Qt 6.8.1**: qt-everywhere (WebEngine, Quick3D yok). 6.12.1'de opcua/coap/mqtt alt modülleri yok (KDE kullanmıyor). Kaynak: tek arşiv `qt-everywhere-src-6.12.1.tar.xz` (424 MB).
- **Plasma 6.3.4, kurulu 28 bileşen:** aurorae, breeze, kactivitymanagerd, kdecoration, kdeplasma-addons, kglobalacceld, kmenuedit?, kpipewire, kscreenlocker, kwayland, kwin (6.3'te X11 dahil), layer-shell-qt, libkscreen, libksysguard, libplasma, milou, plasma5support, plasma-activities, plasma-activities-stats, plasma-desktop, plasma-nm, plasma-pa, plasma-workspace, polkit-kde-agent-1, powerdevil, qqc2-breeze-style, systemsettings, xdg-desktop-portal-kde. 6.6'da X11 için ayrıca **kwin-x11** (ayrı arşiv).
- **Kurulu OLMAYAN önemli Plasma bileşenleri:** plasma-integration (Qt uygulamalarında KDE teması + dosya penceresi; şu an yalnız xdgdesktopportal platform teması), kscreen (ekran ayarları KCM'i), kde-cli-tools (kioclient/kde-open), kinfocenter, kde-gtk-config + breeze-gtk (GTK uygulamalarında Breeze), ocean-sound-theme, bluedevil, spectacle, plasma-systemmonitor/ksystemstats, kwallet-pam.
- **KF 6.13**: ~60 framework kurulu (KF 6.32'de 74 arşiv; kurulu olmayanlar: baloo, bluez-qt, kio-extras yok vb.; tam eşleme tarif adımında).
- **Gear**: dolphin + konsole 24.12.3, **kate 26.04.3** (farklı), kpmcore 25.04.3 (Calamares). Hedef Gear 26.08.3.
- **Qt/KDE'ye bağlı KDE dışı**: SDDM (greeter Qt6), Calamares 3.3.14 + kpmcore (ISO üretiminde zaten derleniyor), qca-qt6 2.3.9, phonon 4.12.0, polkit-qt6 0.200 (-> polkit-qt-1 0.201.1), kirigami-addons 1.6.0 (-> 1.16.1), plasma-wayland-protocols (-> 1.23.0), pulseaudio-qt (-> 1.9.0), qcoro6.
- Araçlar: cmake 3.31.6, meson 1.8.3, ninja 1.13.1 (Qt 6.12 / KF 6.32 alt sınırları tarif adımında denetlenecek).

## 3c. Kaynaklar ve yeni sistem bağımlılıkları (2026-12-01)

- İndirildi + doğrulandı (`/veri/atasos-paket/v40/kaynak`, liste `/veri/atasos-paket/v40/DOGRULANMIS.txt`, 120 dosya):
  Qt 6.12.1 tek arşiv (download.qt.io .sha256), KF 6.32.0 74 arşiv (imza Nicolas Fella), Plasma 6.6.7 37 arşiv
  (imza Bhushan Shah; spectacle artık Plasma'da), Gear 26.08.3 dolphin/konsole/kate (imza Heiko Becker),
  polkit-qt-1 0.201.1, kirigami-addons 1.16.1, plasma-wayland-protocols 1.23.0, pulseaudio-qt 1.9.0. 118/118 .sig geçerli
  (anahtarlık: invent.kde.org/sysadmin/release-keyring a3d4b4d, 71 anahtar).
- Plasma bileşenleri (37): kurulu 28 (kmenuedit hariç; yalnız simgesi vardı) + kwin-x11 + seçilen ekler (plasma-integration,
  kscreen, kde-cli-tools, kinfocenter, kde-gtk-config, breeze-gtk, ocean-sound-theme, spectacle) + knighttime (6.6'da gece ışığı).
- **kwin-x11 tek başına yetmez:** plasma-workspace ve plasma-desktop `KWinDBusInterface`'i (Wayland kwin'inden) ZORUNLU ister ->
  kwin (Wayland) de derlenir. kwin şunları ZORUNLU ister: **Wayland ≥1.24** (atasOS 1.23.1), **wayland-protocols ≥1.45** (1.37),
  **libinput ≥1.28**. Güncel: wayland 1.26.0, wayland-protocols 1.50, libinput 1.32.0 (libei 1.6 isteğe bağlı: atlanır).
  kwin ile kwin-x11 aynı sistemde: ortak dosya denetimi (82'deki gibi) derlemede yapılmalı.
- Diğer kwin bağımlılıkları atasOS'ta var: libdrm 2.4.123 (≥2.4.118), gbm, epoxy, xkbcommon(-x11), canberra 0.2.5, lcms2, hwdata,
  libdisplay-info 0.2.0, libxcvt. QAccessibilityClient6 isteğe bağlı (yok).

## 3d. Temel parti (82) ve Qt bulguları

- 82 ile derlendi + duman testi geçti (2026-12-01, yayınlanmadı): wayland 1.26.0, wayland-protocols 1.50, libinput 1.32.0.
  ABI: libwayland-{client,server,cursor}.so.0, -egl.so.1, libinput.so.10 eski tüm sembolleri veriyor; 58 protokol XML'in hepsi var.
- Qt 6.8.1 yapılandırması (v39'dan): `-prefix /usr` varsayılan yerleşim (lib, plugins, qml, mkspecs, libexec, doc, translations;
  yapılandırma etc/xdg), release, shared, openssl (çalışma anında yüklenen, linked değil), dbus, glib, zstd, intelcet.
  Sistem kütüphaneleri: zstd, glib, zlib, double-conversion, pcre2-16, fontconfig, freetype, harfbuzz, png16, jpeg62, xcb-*,
  xkbcommon(-x11), libinput, mtdev, udev, drm, EGL/GL, wayland. Qt 6.12.1 arşivi v39'daki tüm modülleri içeriyor
  (coap/mqtt/opcua dahil); atlanacaklar (v39'da da yok ya da 6.12'de yeni): activeqt, canvaspainter, doc, graphs, openapi,
  quick3d, quick3dphysics, tasktree.
- v39'da QtMultimedia'nın arka uç eklentisi YOK (plugins/multimedia yok -> Qt ses/video çalmıyor). 6.12.1'de sistemdeki
  FFmpeg 7.1.5 bulunursa FFmpeg arka ucu derlenir (iyileştirme).

## 3e. Derleyici: atasos-115-kde-derle.sh

- 82'den farkı: katman KALICI (`/veri/atasos-paket/v40/{kok,ust,is}`); `--sifirla` olmadan silinmez. Yarıda kalan çalışma
  kaldığı yerden sürer: paketi `v40/paketler/`'de (kendi SHA256SUMS'u ile) olan bileşen yeniden derlenmez, katmanda kurulu
  değilse kurulur.
- Sıra dosyası `v40/sira.txt`: her satır bir tarif (`v40/tarifler/<ad>/tarif`) ya da `kanal:<paket>` (82'de derlenmiş kanal
  paketi, örn. wayland). İlk hatada durur.
- Kaynaklar `v40/DOGRULANMIS.txt`'ten (alt dizinli yollar; tarifte yalın dosya adı).
- Genel denetimler (82 gibi): yasak yol, RPATH sızıntısı, v40 paketleri arası ortak dosya (kwin <-> kwin-x11 özellikle).
- p5 salt-okunur (guvenli_bagla); p5 kirliyse çalışmaz.
- **Eski yığın artıkları:** Qt 6.8.1 / KF 6.13 / Plasma 6.3.4 atspkg'ye kayıtlı değil -> yeni paketler aynı adlı dosyaları ezer,
  ama sürümlü kütüphaneler (.so.6.8.1, .so.6.13.0, .so.6.3.4), sürümlü özel başlıklar ve yeni sürümde kaldırılan eklenti/QML
  dosyaları kalır. Eski eklentiler eski kütüphanelere bağlı -> yeni süreçte çakışma. v40 ISO üretiminde bunlar listelenip
  silinmeli (katman ile p5 karşılaştırması; liste elle gözden geçirilir).

## 3f. Tarifler ve sıra (2026-12-02)

- Üreteç `scripts/2026-11-rebuild/v40-tarif-uret.py` (`kf`, `arac`, `plasma` grupları). `v40/sira.txt`: 4 temel (3 kanal + qt6),
  66 KF (61 kurulu + kholidays + ECM + polkit-qt-1/plasma-wayland-protocols/kirigami-addons/pulseaudio-qt; CMake bağımlılık
  grafiğinden topolojik), 2 araç (sassc+libsass statik, pycairo), 40 Plasma/Gear (37 Plasma + dolphin/konsole/kate).
- KF: ABI karşılaştırması AÇIK (aynı soname'li eski kütüphane varsa eski semboller yenide). Plasma/Gear: KAPALI.
- Qt 6.12.1: Bodymovin -> Lottie, WaylandEglClientHwIntegration -> WaylandClient (yeniden adlandırma, Qt dışı kullanan yok).
  ABI denetimi "tüketici" biçiminde: yeniden derlenmeyecek SDDM/qca/phonon/QCoro/kpmcore/Calamares'in tüm Qt sembolleri yenide
  (v39 dosyalarıyla denendi: 61 dosya, eksik 0). FFmpeg multimedia ucu derleniyor.
- breeze, plasma-integration: `-DBUILD_QT5=OFF`. breeze-gtk derleme zamanı Sass + pycairo ister -> `sassc`, `pycairo`
  YALNIZ DERLEME ARACI: v40 ISO'ya kurulmamalı.

## 3g. Derleme sonucu ve ISO üretici (2026-12-03)

- atasos-115 ile 109 paket derlendi (v40/paketler). Yolda çözülenler: KF Python bağlamaları kapalı; yol denetimine
  usr/metatypes + usr/modules; polkit-qt-1 QT_MAJOR_VERSION=6; bağımlılık taraması .cmake dosyalarını da okur (kauth->kwindowsystem);
  KF ABI: yalnız güçlü semboller + kaldırılan sembol yalnız yeniden derlenmeyen tüketici kullanıyorsa DUR; kwallet 6.32 libsecret
  ister (libsecret 0.21.8.2 eklendi); prison dmtx/zxing/tarayıcı kapalı; plasma-nm OpenConnect kapalı; konsole libssh kapalı;
  **spectacle çıkarıldı** (OpenCV + KQuickImageEditor zorunlu); kinfocenter: Vulkan KCM/helper çıkarıldı + VkPhysicalDeviceType
  tanımı; **kcmutils release 2: Qt6::Qml PUBLIC** (KF 6.32 PRIVATE'a almıştı, Plasma 6.6.7 uymuyor); plasma-workspace eksik
  `<QFileInfo>`; **Qt 6.12.1 release 2: CUPS** (xdg-desktop-portal-kde 6.6.7 koşulsuz ister; libcups kanal paketi Qt'den önce).
- kwin ve kwin-x11 ortak dosya KURMUYOR (aynı sistemde birlikte).
- Eski yığın artığı (v39 dosyaları - v40 paket dosyaları, Qt/KDE dizinlerinde): ~4600 dosya; 240 sürümlü kütüphane, 18 eklenti,
  16 QML eklentisi, 296 eski plasmoid/kabuk QML dosyası, ~3450 Qt 6.8.1 özel başlığı.
- ISO üretici `atasos-116-v40-iso.sh` (atasos-112'den, dönüştürücü scripts/2026-11-rebuild/v40-iso-uret.py + v40-kur.sh):
  kanal ISO paketleri (v40'ın yenisini getirdikleri hariç) -> v40 yığını (sira.txt sırası; sassc/pycairo hariç) -> eski yığın
  temizliği (Qt/KDE dizinlerinde atspkg'ye ait OLMAYAN; phonon/kpmcore/Calamares/SDDM QML/qca/QCoro korunur) -> eksik kütüphane
  denetimi -> Calamares (yeni Qt/KF'ye karşı). Doğrulamada Qt 6.12.1, Plasma 6.6.7, kwin_x11, CUPS/FFmpeg eklentileri, eski
  sürümlü kütüphane kalmaması.

## 4. Adımlar

1. Envanter (`atasos-114-v40-envanter.sh`, salt-okunur): p5'te kurulu her KDE/Qt bileşeni + sürümü (p5'teki /sources tar listesi + v39 dosya listesi); Qt6/KF6'ya bağlı KDE dışı ELF'ler.
2. Hedef listesi: Qt 6.12.1 alt modülleri, KF 6.32 framework listesi, Plasma 6.6.7 tar listesi, Gear 26.08.x (yalnız kurulu uygulamalar); yeni bağımlılıklar (cmake, wayland-protocols, libdisplay-info, pipewire, xkbcommon sürüm alt sınırları).
3. Kaynak indirme (izinle; tahmini ~1,5 GB) + imza/sha256 doğrulama.
4. Qt 6.12.1 derleme + duman testi (Qt örnek uygulama, mevcut KF 6.13 ile ABI).
5. KF 6.32 -> Plasma 6.6.7 -> Gear derleme; her katmanda VM'de oturum denemesi.
6. v40 ISO üretici (atasos-112'nin kardeşi) + VM denemesi + yayın.
