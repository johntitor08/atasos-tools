#!/usr/bin/env bash
# atasOS v42 CANLI ISO (atasos-120) = v41 + WINDOWS'TAN USB'SIZ KURULUM (USB girisi olmayan/bozuk bilgisayarlar):
#   - ISO'da windows/ klasoru (Joliet adlariyla): atasos-windows-hazirla.cmd/.ps1 (ATASOS FAT32 bolumunu denetler, live/ + boot/
#     kopyalar, sha256 dogrular, EFI bolumune \EFI\atasos-kurulum\atasos-kurulum.efi koyar, bcdedit ile BIR KERELIK acilis
#     girdisi ekler; Windows'un girdisine dokunmaz), atasos-windows-geri-al, OKUBENI.txt. Kaynak: atasos-tools/windows.
#   - atasos-kurulum.efi: standalone GRUB; ATASOS bolumunu atasos-kurulum.isaret ile bulur, "atasos.ram=1" verir.
#   - initramfs RAM kipi: squashfs ATASOS bolumunden RAM'e kopyalanir, isaretteki boyut + sha256 ile dogrulanir, bolum AYRILIR
#     (kurulum programi ic diske guvenle yazar). atasos-live-medium.service RAM kipinde RAM kopyasini /mnt/isomedium'a baglar.
#   - os-prober UEFI alt denetimleri (efi/20microsoft): UEFI'deki Windows artik kurulan sistemin GRUB menusunde (once HIC yoktu).
#   - kurulum-temizle artik KULLANICI SILMEZ (kullanici adi "eren" secilince yeni hesap siliniyordu: gercek donanimda giris
#     ekraninda kullanici yoktu); canli oturumda WiFi/ag yonetimi parolasiz (canli wheel'de degil, parola soruluyordu).
#   - ISO dosyasi + RAM kipi: "atasos.iso=... atasos.ram=1" (atasos-122 Kubuntu GRUB girdisi) -> ISO'dan RAM'e, ISO ve bolum ayrilir,
#     kurulum acik (USB'siz Linux bilgisayarda kurulum; once ISO dosyasindan acilista kurulum hep kapaliydi).
#   - os-prober/linux-boot-prober/grub-mkconfig her zaman C yerel ayarinda (tr_TR'de "grep -i efi" EFI'yi bulmuyor, tr ceviri
#     sirali printf bicimiyle grub-mkconfig'i durduruyordu); os-prober /dev/root yuzunden calisan sistemi listelemiyor.
#   Sanal makinede (sahte Windows diski: EFI + NTFS + ATASOS + bos alan) denendi: RAM kopyasi, sha256, canli masaustu,
#   "Bolumu degistir" -> Bos Alan onerisi. Windows tarafi (PowerShell/bcdedit) burada calistirilamadi.
#
# (v41 aciklamasi) atasOS v41 CANLI ISO (atasos-118) = v40 + SPECTACLE (PrintScreen tusu): spectacle 6.6.7 + opencv 4.14.0 (core+imgproc),
#   highway 1.4.0, kquickimageeditor 0.7.0.1. QR tarama kapali (zxing-cpp yok). Paketler v40/sira.txt'ten okunur.
#   Ayrica: kurulum penceresi KDE temasiyla (pkexec ortami temizliyordu -> beyaz), atasos-masaustu 1.5 (Hos Geldin penceresi
#   ekranin ortasinda ve tam boyda; sol uste kayip masaustundeki 'atasOS Kur' simgesini kapatiyordu). 1.5 once atasos-82 ile derlenir.
#
# (v40 aciklamasi) atasOS v40 CANLI ISO (atasos-116) = v39 + KDE YIGINI YUKSELTMESI (plan: atasos-tools/docs/notes/v40-plan.md):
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
# (v39 aciklamasi) atasOS v39 CANLI ISO (atasos-112) = v38 + GUNCELLEME KANALININ TAMAMI (1.-20. parti) + atas9 CEKIRDEGI + KOK 'rw':
#   - ISO'ya kanalin her paketinin en yeni surumu (archive.org'daki dosyalarla AYNI) + ISO'ya ozel 3 paket: 48 paket.
#     Ozetle: openssl 3.5.9, curl 8.23, sudo, expat 2.11, zlib 1.4, xz, dbus 1.16.4, libxml2/libxslt, libpng, libarchive,
#     libtasn1/gnutls 3.8.14, glib 2.82.5, nspr/nss 3.134, sqlite 3.54.1, libcups 2.4.20, python 3.13.18, git 2.56.1,
#     libjpeg-turbo, freetype, harfbuzz 15.2, X yigini (xorg-server 21.1.26, xwayland 24.1.15, libx11 ...), ffmpeg 7.1.5,
#     pipewire 1.2.8, polkit 128 + polkit-kde-agent, upower 1.91.5 (PIL GOSTERGESI; v38'de hic yoktu), KDE guvenlik
#     yamalari (kcoreaddons/konsole/dolphin), openssh 10.6p2, atasos-masaustu 1.4 (SysRq), atasos-guncelleme 1.16.
#   - CEKIRDEK: kanaldaki linux 6.18.65-3 = 6.18.65-atas9 (6.18 LTS; WARP icin TUN/WireGuard/nftables/IPv6 politika
#     yonlendirmesi). v38 p5'in atas6'sini kullaniyordu; v39 cekirdegi paketten secer (paketler kurulduktan SONRA).
#   - KURULAN SISTEMIN GRUB'u kok bolumu 'rw' baglar: initramfs yok; 'ro' + kirli/orphan'li ext4 kok baglanamiyor ve
#     sistem ACILMIYORDU (VM'de 1 Ara 2026 bulundu; masaustu 1.4 kancasi kurulu sistemleri duzeltti, v39'da bastan dogru).
#   - Firefox: uretim sirasinda Mozilla'nin imzali en yeni surumune guncellenir (atasos-guncelleme paketindeki
#     atasos-firefox-guncelle ile; SHA512SUMS + Mozilla imzasi). Guncelleyici betik/menu/polkit artik PAKETTEN gelir.
#   - p5 SALT-OKUNUR LOOP ile baglanir (atasos-guvenli-bagla.sh; 'mount -o ro' kirli ext4'te gunlugu oynatip YAZAR).
#   - KDE yigini (Qt 6.8 / KF6 6.13 / Plasma 6.3.4) DEGISMEDI: yukseltme v40'a ertelendi (kullanici karari, 1 Ara 2026).
#
# (v38 aciklamasi) atasOS v38 CANLI ISO = v37 + canli kullanici "canli" (atasOS Canli; eski "eren"), gelistirme hesabi "oyun" ISO'dan
#   silindi, canli oturumda "Sistemi Guncelle" parolasiz, atasos-masaustu 1.2 (GTK/Firefox %200 yazi DPI duzeltmesi).
# (v37 aciklamasi) atasOS v37 CANLI ISO = v36 + GUNCEL PAKETLER + MASAUSTU PORTALI + VARSAYILAN AYARLAR (atasos-88; plan: docs/notes/v37-plan.md):
#   - Guncelleme kanali paketleri ISO'da hazir kurulu (atasos-82 ile derlenmis, archive.org'dakilerle AYNI dosyalar):
#     openssl 3.5.9, curl 8.23.0, sudo 1.9.17p2, expat 2.10.0, zlib 1.3.2, atasos-guncelleme 1.2 ("Sistemi Guncelle"), fastfetch 2.71.0
#   - Masaustu paketleri (atasos-82, kaynaklar bagimsiz dogrulandi): nspr 4.36, sqlite 3.49.1, nss 3.108, libcups 2.4.11
#     (yalniz kutuphane), atasos-xdg-open, xdg-desktop-portal 1.18.4 + xdg-desktop-portal-kde 6.3.4 (flatpak
#     uygulamalarinda KDE dosya secici, baglanti acma, koyu tema, ekran goruntusu)
#   - Paketler ISO GORUNUMUNE 'atspkg kur' ile kurulur (p5'e dokunulmaz) ve atspkg veritabanina kaydolur.
#   - /etc/skel: Turkce kullanici klasorleri (Masaustu, Indirilenler, Belgeler, Resimler, Muzik, Videolar)
#   - atasOS MASAUSTU varsayilan: AtasOS renkleri, atasos masaustu temasi, ortada yuzen alt panel, atasOS Baslat,
#     acilis ekrani, ilk giriste "atasOS'a Hos Geldin" (atasos-masaustu paketi; kaynak atasos-tools/masaustu)
#   - HiDPI (%200): Xft.dpi 192 + GDK_DPI_SCALE=0.5 kosulsuz (Firefox/Electron 4x olmasin) + Steam olcegi
#   - claude-desktop ISO'ya GIRMEZ (dagitim izni yok); son kontrolde aranir.
#   - (atasos-87) p5:/home-kurulu (kurulu sistemin /home'u: ~/.ssh, tarayici profili, oturumlar) ISO'ya girmez;
#     ISO'da hicbir yerde .ssh/ dizini olmamali.
#
# (v36 aciklamasi) atasOS v36 CANLI ISO = v35 + YAMALI CALAMARES 3.3.14 (kaynaktan, overlay icinde derlenir; p5'e dokunulmaz):
#   - "Yanina kur": yeni bolum 1 MiB sinirindan baslar (eskiden kuculen bolumun sonu + 2 sektor: hizasiz)
#   - "Yanina kur": cubugun varsayilani bolumdeki verinin altina inemez (eskiden %45'ten dolu bolumde imkansiz kucultme)
#   - "Diski sil": son "Simdi kur" onayinda silinecek disk adiyla kirmizi DIKKAT uyarisi
#   - menude "Firefox'u Guncelle": Mozilla'nin imzali en yeni Firefox'u /opt/firefox'a kurar (pkexec, Konsole)
#   - GUNCELLEME KANALI GUVEN TEMELI (atasos-79): atspkg 0.3.0 + depo acik anahtari (atasos-78 uretir):
#     depo dizini (atspkg.index) yalniz bu anahtarla imzaliysa kabul edilir; indirmelerde TLS her zaman dogrulanir
#   - kurulan sistemin GRUB'u: diskte baska isletim sistemi yoksa menu gizli (1 sn, Esc ile acilir), varsa 3 sn
#   - (atasos-81) "Sistemi sifrele" kutusu gizli: initramfs yok -> LUKS kok acilista cozulemez. Otomatik secenekler
#     partition.conf enableLuksAutomatedPartitioning: false; elle bolumlemede ayni ayar yamayla uygulanir
#   Kaynaklar + yama: /veri/atasos-iso/calamares-yama/ (sha256 denetlenir). Kubuntu GRUB'una ISO girdisi EKLENMEZ (atasos-75).
# v35 = v34 + Calamares'in diger sistemlere saygisi (v34 sanal NVMe testlerinde bulundu, atasos-73):
#   - EFI yedek onyukleyicisi (EFI/BOOT/BOOTX64.EFI) artik YALNIZ YOKSA yazilir; vardi ise (Kubuntu shim'i) dokunulmaz
#   - kurulan GRUB root=PARTUUID=... kullanir (eskiden root=/dev/nvme0n1pN: disk sirasi degisirse acilmazdi)
#   - kurulan sisteme gereksiz /tcl-backup klasoru girmez
# v34 = v33 + kurulumda BOS SIFRE ENGELI ve calisan "parolasiz otomatik giris" kutusu
# (v33 sanal makine kurulum testinde bulundu: bos sifre kabul ediliyordu -> kurulan sisteme hic girilemiyordu).
# v33 = v32 + Flatpak 1.16.1 ve Flathub deposu (atasos-65; Steam: flatpak install flathub com.valvesoftware.Steam).
# v32 = v31 + giris ekraninda Wayland oturumu gizli (v31 kurulum testinde: Wayland calismiyor ama
# yeni sistemde varsayilan seciliydi -> ilk giris acilmiyordu). v31: v30 + atas6 cekirdegi (AMD/NVIDIA/MediaTek), atasos-59 masaustu: koyu tema,
# duvar kagidi, panel, GRUB temasi; v30 kurulum testinde bulunan duzeltmeler: sudo, varsayilan X11 oturumu, simge, renkler). Temmuz hattinin (v20 /root/.bash_history'den kurtarilan build-live-iso.sh +
# finalize5.sh) yeniden kurulmus hali; araclar (mksquashfs, grub-mkrescue, xorriso, mtools) atasOS'un KENDISINDEN calisir.
#
# p5'e DOKUNMAZ: ISO, p5'in ustune kurulan bir overlay gorunumunden (/veri/atasos-iso/kaynak) uretilir. Canliya ozel
# degisiklikler ve kisisel veri temizligi yalniz bu gorunumde yapilir:
#   - /home: yalniz canli, /etc/skel'den TEMIZ (senin dosyalarin, Firefox profili, olcek ayarin ISO'ya girmez)
#   - /root bos; sifre hash'leri silinir (canli sifresiz canli kullanici, digerleri kilitli)
#   - kayitli WiFi sifreleri, SSH anahtarlari, machine-id, bluetooth eslesmeleri, gunlukler silinir
#   - /boot ve /usr/lib/modules: yalniz en yeni atas cekirdegi
#   - canliya ozel: sifresiz kurulum (sudoers + polkit); Calamares bunlari kurulan sistemden siler
#   - kurulan sisteme GRUB gfxpayload=keep (gercek donanimda siyah ekran duzeltmesi)
#   - kurulan sistemde Calamares (program, kutuphaneler, ayarlar, menu girdisi) kurulumun sonunda silinir
# Cikti: /veri/atasos-iso/atasos-live-v37.iso (+ .sha256)
# Kullanim (Konsole): sudo bash /home/eren/atasos-118-v41-iso.sh   (internet gerekir: Firefox indirilir; ~1,5 saat)
set -uo pipefail
export LC_ALL=C
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0"; exit 1; }
exec 9>/run/atasos-betik.lock
flock -n 9 || { echo "  Baska bir atasOS betigi su an calisiyor. O bitince tekrar calistir. Hicbir sey yapilmadi."; exit 1; }
. "$(dirname "$(readlink -f "$0")")/atasos-guvenli-bagla.sh" || { echo "HATA: atasos-guvenli-bagla.sh yok"; exit 1; }
SUR=42
A=/mnt/atasos
I=/veri/atasos-iso
CY=$I/calamares-yama  # kaynak arsivleri (ar/) + atasos-calamares-3.3.14.patch
K=$I/kaynak          # overlay birlesik gorunum (p5 + canli degisiklikler)
U=$I/ust; WK=$I/is   # overlay ust katman + calisma dizini
O=$I/cikti           # ISO agaci + ara dosyalar
ISO=$I/atasos-live-v$SUR.iso
BB=/home/eren/atas3-loglar/iso-inceleme/initrd/bin/busybox
LOG=$I/v$SUR-uretim.log
grep -q '^/dev/nvme0n1p5 ' /proc/mounts && { echo "  p5 baska bir yerde bagli; once onu ayir. Hicbir sey yapilmadi."; exit 1; }
[ -x "$BB" ] && file "$BB" | grep -q 'statically linked' || { echo "HATA: statik busybox yok: $BB"; exit 1; }
# v41: Windows'tan USB'siz kurulum dosyalari (atasos-tools/windows) ISO'nun windows/ klasorune girer
WD=/home/eren/atasos-tools/windows
for f in atasos-windows-hazirla.ps1 atasos-windows-geri-al.ps1 OKUBENI.txt; do
    [ -s $WD/$f ] || { echo "HATA: $WD/$f yok. Hicbir sey yapilmadi."; exit 1; }
done
# v36: Calamares kaynaklari + yama (indirilen resmi arsivler; sha256 sabit)
for kv in "ar/calamares-3.3.14.tar.gz 5547f80db067dea923ae693ba6bb88eb2b2eeac1da3ebec42fce453e31c290c0" \
          "ar/kpmcore-25.04.3.tar.xz 6c22e9068fa1e7a4a4a64def7636bb3498b977cf77752d126f1b4e1143f48c95" \
          "ar/yaml-cpp-0.8.0.tar.gz fbe74bbdcee21d656715688706da3c8becfd946d92cd44705cc6098bb23b3a16" \
          "atasos-calamares-3.3.14.patch 0fcc9a5272e275aca305593651f83c3e85302442ffaf3611a78917515c4577fc"; do
    f=$CY/${kv%% *}; h=${kv##* }
    [ -f "$f" ] && [ "$(sha256sum "$f" | cut -d' ' -f1)" = "$h" ] || { echo "HATA: $f yok ya da sha256 tutmuyor. Hicbir sey yapilmadi."; exit 1; }
done
# v36: guncelleme kanali (atspkg 0.3.0 + depo acik anahtari; anahtar atasos-78 ile kullanicinin bilgisayarinda uretilir)
KN=$I/kanal
[ "$(sha256sum $KN/atspkg-0.3.0 2>/dev/null | cut -d' ' -f1)" = 9fd185ccca487009508847ce0b3ac15efeabb11dc4c012e62b93db585b634049 ] \
    || { echo "HATA: $KN/atspkg-0.3.0 yok ya da sha256 tutmuyor. Hicbir sey yapilmadi."; exit 1; }
[ -s $KN/depo-anahtari.gpg ] && [ -s $KN/parmak-izi.txt ] \
    || { echo "HATA: depo anahtari yok. Once (root DEGIL): bash /home/eren/atasos-78-depo-anahtari.sh . Hicbir sey yapilmadi."; exit 1; }
DFPR=$(cat $KN/parmak-izi.txt)
GH=$(mktemp -d); KFPR=$(gpg --homedir "$GH" --batch --with-colons --show-keys $KN/depo-anahtari.gpg 2>/dev/null | awk -F: '$1=="fpr"{print $10; exit}'); rm -rf "$GH"
[ -n "$DFPR" ] && [ "$KFPR" = "$DFPR" ] || { echo "HATA: depo-anahtari.gpg parmak izi ($KFPR) parmak-izi.txt ($DFPR) ile tutmuyor"; exit 1; }
GH=$(mktemp -d); gpg --homedir "$GH" --batch --list-packets $KN/depo-anahtari.gpg 2>/dev/null | grep -c 'secret key packet' >/dev/null; GS=$?; rm -rf "$GH"; [ $GS -eq 0 ] \
    && { echo "HATA: depo-anahtari.gpg GIZLI anahtar iceriyor; ISO'ya konmaz"; exit 1; }
# v37: ISO'ya kurulacak paketler (bagimlilik sirasi). sha256'lar paketler/SHA256SUMS'tan; yayinlanmis olanlar
# archive.org dizinindeki (atspkg.index.yayinlanan) sha256 ile de AYNI olmali (ISO ile kanal ayni dosyayi dagitir).
PK=/veri/atasos-paket/paketler
V4=/veri/atasos-paket/v40   # v40 KDE yigini (atasos-115)
# v39: kanalin TAMAMI (her paketin en yeni surumu) + ISO'ya ozel atasos-xdg-open/xdg-desktop-portal(-kde); sira = atasos-82 SIRA
ISO_PAKETLER=(openssl-3.5.9-1 curl-8.23.0-1 sudo-1.9.17p2-1 expat-2.11.0-1 zlib-1.4-1 xz-5.8.4-1 dbus-1.16.4-1
              libxml2-2.13.9-1 libxslt-1.1.43-1 libpng-1.6.59-1 libarchive-3.8.11-1 libtasn1-4.21.0-3 gnutls-3.8.14-3
              glib-2.82.5-1 nspr-4.41-1 sqlite-3.54.1-1 nss-3.134-1 libcups-2.4.20-1 python-3.13.18-1 git-2.56.1-1
              libjpeg-turbo-3.2.1-1 freetype-2.15.0-1 harfbuzz-15.2.0-1 libx11-1.8.14-1 libxrender-0.9.13-1 libxi-1.8.4-1
              libxtst-1.2.6-1 libxpm-3.5.20-1 libfontenc-1.1.10-1 libxfont2-2.0.10-1 xorg-server-21.1.26-1 xwayland-24.1.15-1
              ffmpeg-7.1.5-1 pipewire-1.2.8-1 polkit-128-1  upower-1.91.5-1 
                openssh-10.6p2-1 linux-6.18.65-3 atasos-xdg-open-1.0-1
              xdg-desktop-portal-1.18.4-1  fastfetch-2.71.0-1 atasos-masaustu-1.5-1
              atasos-guncelleme-1.16-1)
for p in "${ISO_PAKETLER[@]}"; do
    f=$p.atspkg.tar.zst; h=$(awk -v f="$f" '$2==f{print $1}' $PK/SHA256SUMS 2>/dev/null)
    [ -n "$h" ] && [ -f $PK/$f ] && [ "$(sha256sum $PK/$f | cut -d' ' -f1)" = "$h" ] \
        || { echo "HATA: $PK/$f yok ya da SHA256SUMS ile tutmuyor (once atasos-82). Hicbir sey yapilmadi."; exit 1; }
    y=$(awk -v f="$f" '$4==f{print $5}' $PK/atspkg.index.yayinlanan 2>/dev/null)
    [ -z "$y" ] || [ "$y" = "$h" ] || { echo "HATA: $f yerel dosya archive.org'da yayinlanandan FARKLI. Hicbir sey yapilmadi."; exit 1; }
done
# v39: yayinlanan dizindeki HER paket adinin en yeni surumu listede olmali (kanal ile ISO ayni; atspkg'yi ISO kendisi koyar)
YD=$PK/atspkg.index.yayinlanan; [ -s $YD ] || { echo "HATA: $YD yok (84 yayin dizinini buraya yazar)"; exit 1; }
for ad in $(awk '{print $1}' $YD | sort -u); do
    [ "$ad" = atspkg ] && continue
    en=$(awk -v a="$ad" '$1==a{print $2"-"$3}' $YD | sort -V | tail -1)
    [[ " ${ISO_PAKETLER[*]} " == *" $ad-$en "* ]] && continue
    # v41: ISO kanaldakinden YENI (henuz yayinlanmamis) bir surumu kurabilir (atasos-masaustu 1.5: Hos Geldin ortada)
    yn=$(printf '%s\n' "${ISO_PAKETLER[@]}" | sed -n "s/^$ad-\([0-9][^-]*-[0-9]*\)$/\1/p" | head -1)
    [ -n "$yn" ] && [ "$yn" != "$en" ] && [ "$(printf '%s\n%s\n' "$en" "$yn" | sort -V | tail -1)" = "$yn" ] \
        && { echo "  kanal $ad-$en yerine ISO'da daha yeni: $ad-$yn (henuz yayinlanmadi)"; continue; }
    # v40: kanaldaki surumden YENISI v40 paketlerinde varsa (kcoreaddons, konsole, dolphin, polkit-kde-agent) ISO onu kurar
    v4=$(ls $V4/paketler/$ad-[0-9]*.atspkg.tar.zst 2>/dev/null | sed "s|.*/$ad-||; s|\.atspkg\.tar\.zst||" | sort -V | tail -1)
    [ -n "$v4" ] && [ "$(printf '%s\n%s\n' "$en" "$v4" | sort -V | tail -1)" = "$v4" ] && { echo "  kanal $ad-$en yerine v40: $ad-$v4"; continue; }
    echo "HATA: kanalda $ad-$en var ama ISO listesinde yok/eski. Hicbir sey yapilmadi."; exit 1
done
echo "  ISO paketleri: ${#ISO_PAKETLER[@]} dosya, sha256 tamam; kanaldaki her paketin en yeni surumu listede"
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
echo "  v40 KDE yigini: ${#V40_PAKETLER[@]} paket, sha256 tamam (sassc/pycairo haric)"
if [ -e "$ISO" ]; then mv -f "$ISO" "$ISO.onceki"; rm -f "$ISO.sha256"; echo "  onceki ISO kenara alindi: $ISO.onceki"; fi
mkdir -p $A "$I"
# v39: salt-okunur loop (kirli p5 uzerinde ISO uretilmez)
guvenli_bagla /dev/nvme0n1p5 $A || exit 1
temizle(){
    for m in $A/mnt/iso-cikti $A/mnt/iso-kaynak $A/tmp $A/sys $A/proc $A/dev/pts $A/dev "$K/sys" "$K/proc" "$K/dev/pts" "$K/dev" "$K"; do mountpoint -q "$m" && umount "$m"; done
    guvenli_ayir $A || echo "  UYARI: p5 ayrilamadi"
    chown eren:eren "$I" "$ISO" "$ISO.sha256" "$LOG" 2>/dev/null; true; }
trap temizle EXIT
for d in $A/mnt/iso-kaynak $A/mnt/iso-cikti; do [ -d $d ] || { echo "HATA: p5'te $d yok (v38 olusturmustu; p5 salt-okunur, burada olusturulmaz)"; exit 1; }; done
exec > >(tee -a "$LOG") 2>&1
echo "########## atasOS v$SUR CANLI ISO  ($(date '+%F %T')) ##########"

echo
echo "########## 1/8  CEKIRDEK + OVERLAY ##########"
# v39: cekirdek p5'ten DEGIL, kanaldaki linux paketinden (3c'de ISO gorunumune kurulur; diger cekirdekler sonra cikarilir)
KVER=6.18.65-atas9
n=$(tar -tf $PK/linux-6.18.65-3.atspkg.tar.zst | grep -cE "^(\./)?boot/vmlinuz-$KVER$")
[ "$n" = 1 ] || { echo "HATA: linux-6.18.65-3 paketinde boot/vmlinuz-$KVER yok"; exit 1; }
echo "  cekirdek: $KVER (linux-6.18.65-3 paketinden; paketler kurulduktan sonra secilir)"
rm -rf "$U" "$WK" "$O"; mkdir -p "$U" "$WK" "$K" "$O/agac/boot/grub" "$O/agac/live"
mount -t overlay overlay -o lowerdir=$A,upperdir="$U",workdir="$WK" "$K" || { echo "HATA: overlay kurulamadi"; exit 1; }
echo "  overlay: $K (alt: p5 salt-okunur, ust: $U)"

echo
echo "########## 2/8  KISISEL VERI TEMIZLIGI (yalniz ISO gorunumunde) ##########"
# v38: gelistirme sisteminin hesaplari ISO'da gorunmesin: 'oyun' silinir, canli kullanici 'eren' -> 'canli' ("atasOS Canli").
# Yalniz ISO gorunumunde (overlay); p5'teki hesaplar degismez.
if grep -q '^oyun:' $K/etc/passwd; then chroot $K /usr/sbin/userdel -r oyun 2>/dev/null; grep -q '^oyun:' $K/etc/passwd && { echo "HATA: oyun silinemedi"; exit 1; }; echo "  'oyun' hesabi ISO'dan silindi"; fi
# v38: ISO'da KURULU HESAP YOK. Canli kullanici 'canli' (uid 1000, "atasOS Canlı") acilista initramfs tarafindan BELLEKTE
# olusturulur (asagidaki init); squashfs'te ve dolayisiyla kurulan sistemde hic insan hesabi bulunmaz.
if grep -q '^eren:' $K/etc/passwd; then chroot $K /usr/sbin/userdel -r eren 2>/dev/null; grep -q '^eren:' $K/etc/passwd && { echo "HATA: eren silinemedi"; exit 1; }; echo "  'eren' hesabi ISO'dan silindi"; fi
grep -q '^eren:' $K/etc/group && chroot $K /usr/sbin/groupdel eren 2>/dev/null
for f in $K/etc/sddm.conf.d/*.conf; do [ -f "$f" ] && sed -i 's/^User=eren$/User=canli/' "$f"; done
# tty1 otomatik girisi (gelistirme sisteminden): canli kullaniciya; kurulumda kurulum-temizle.sh siler
G1=$K/etc/systemd/system/getty@tty1.service.d/autologin.conf; [ -f $G1 ] && sed -i 's/--autologin eren /--autologin canli /' $G1
# v38 GUVENLIK: shadow/passwd araclarinin yedekleri (shadow-, gshadow-, passwd-, group-) ve eski elle yedekler gelistirme
# sisteminin (p5) GERCEK parola ozetlerini tasiyordu; v37 ve oncesi ISO'larda /etc/shadow- vardi. ISO gorunumunden silinir.
rm -f $K/etc/shadow- $K/etc/gshadow- $K/etc/passwd- $K/etc/group- $K/etc/*.yedek-* $K/etc/shadow.* $K/etc/gshadow.* 2>/dev/null
echo "  parola dosyasi yedekleri (shadow-, gshadow-, passwd-, group-, *.yedek-*) ISO gorunumunden silindi"
grep -qE '^(eren|oyun):' $K/etc/passwd $K/etc/group $K/etc/shadow && { echo "HATA: eren/oyun kaydi kaldi"; exit 1; }
INSAN=$(awk -F: '$3>=1000 && $3<60000{print $1}' $K/etc/passwd | tr '\n' ' ')
[ -z "$INSAN" ] || { echo "HATA: ISO gorunumunde hala kullanici hesabi var: $INSAN"; exit 1; }
awk -F: '$3==1000' $K/etc/passwd $K/etc/group | grep -q . && { echo "HATA: uid/gid 1000 dolu (canli kullanici icin gerekli)"; exit 1; }
echo "  ISO'da insan hesabi yok (canli kullanici acilista bellekte olusturulacak)"
find $K/home -mindepth 1 -maxdepth 1 -exec rm -rf {} +
find $K/root -mindepth 1 -maxdepth 1 -exec rm -rf {} +
echo "  /home ve /root bosaltildi"
# v37: kurulu sistemin /home'u p5'te (atasos-kurulu fstab: /mnt/atasos/home-kurulu -> /home). ISO'ya ASLA girmez.
if [ -e $K/home-kurulu ]; then rm -rf $K/home-kurulu && echo "  /home-kurulu (kurulu sistemin kisisel verisi) ISO gorunumunden silindi"; fi
[ -e $K/home-kurulu ] && { echo "HATA: $K/home-kurulu silinemedi. Hicbir sey yayimlanmadi."; exit 1; }
rm -rf $K/etc/NetworkManager/system-connections/* $K/var/lib/NetworkManager/* $K/var/lib/iwd/* $K/var/lib/bluetooth/* 2>/dev/null
rm -f $K/etc/ssh/ssh_host_* $K/var/lib/systemd/random-seed $K/var/lib/systemd/credential.secret 2>/dev/null
rm -rf $K/var/lib/sddm/* $K/var/lib/systemd/coredump/* $K/var/lib/upower/* 2>/dev/null
: > $K/etc/machine-id; chmod 444 $K/etc/machine-id
# bu laptopa ozgu %200 giris ekrani (atasos-51) baska bilgisayarlarda dev gorunur
rm -f $K/etc/sddm.conf.d/20-atasos-olcek.conf
echo "  WiFi sifreleri, SSH anahtarlari, machine-id, bluetooth, sddm durumu temizlendi"
# sifre hash'leri: canli = sifresiz canli kullanici, hash'i olan herkes (root dahil) kilitli
cp -a $K/etc/shadow $K/etc/shadow.yeni
awk -F: 'BEGIN{OFS=":"} $1=="canli"{$2=""} $1!="canli" && $2 ~ /^\$/{$2="!"} {print}' $K/etc/shadow > $K/etc/shadow.yeni && cat $K/etc/shadow.yeni > $K/etc/shadow; rm -f $K/etc/shadow.yeni
echo "  shadow: $(awk -F: '$2 ~ /^\$/' $K/etc/shadow | wc -l) hash kaldi (0 olmali)"
# (v39: "yalniz ISO cekirdegi" temizligi 3c'de, linux paketi kurulduktan sonra)
for f in $K/boot/grub/grub.cfg $K/boot/grub/grubenv; do [ -e "$f" ] && rm -f "$f"; done

echo
echo "########## 3/8  CANLI KULLANICI + KURULUM AYARLARI ##########"
# v37: kullanici klasorleri (/etc/skel -> canli kullanici ve Calamares'in kurdugu kullanici). atasOS'ta xdg-user-dirs
# yok; Qt/GTK bu dosyayi dogrudan okur. Dosya yoksa Qt ~/Pictures'i kullaniyor, klasor de olmadigi icin portal-kde
# ekran goruntusunu kaydedemiyordu ("Ekran resmi alinamadi", 18 Kasim kurulu sistemde bulundu).
SK=$K/etc/skel
mkdir -p $SK/.config
cat > $SK/.config/user-dirs.dirs <<'UDD'
# atasOS: kullanici klasorleri (Turkce). Degistirmek icin bu dosyayi duzenleyin.
XDG_DESKTOP_DIR="$HOME/Masaüstü"
XDG_DOWNLOAD_DIR="$HOME/İndirilenler"
XDG_DOCUMENTS_DIR="$HOME/Belgeler"
XDG_PICTURES_DIR="$HOME/Resimler"
XDG_MUSIC_DIR="$HOME/Müzik"
XDG_VIDEOS_DIR="$HOME/Videolar"
XDG_TEMPLATES_DIR="$HOME/Şablonlar"
XDG_PUBLICSHARE_DIR="$HOME/Genel"
UDD
printf 'tr_TR\n' > $SK/.config/user-dirs.locale
for d in Masaüstü İndirilenler Belgeler Resimler Müzik Videolar Şablonlar Genel; do install -d -m 755 "$SK/$d"; done
echo "  /etc/skel: kullanici klasorleri (user-dirs.dirs + $(ls -d $SK/*/ | wc -l) klasor)"
# v38: canli kullanicinin ev dizini ISO'da yok; init acilista /etc/skel'den kurar. Calamares menu girdisinde dile ozel
# Icon[xx] satirlari Icon=atasos'u eziyordu (v30) -> silinir.
sed -i '/^Icon\[/d' $K/usr/share/applications/calamares.desktop
echo "  canli kullanici + ev dizini: acilista init olusturur (skel, ekran kilidi kapali, masaustunde 'atasOS Kur')"
mkdir -p $K/etc/sudoers.d
echo "canli ALL=(root) NOPASSWD: /usr/bin/atasos-kurulum, /usr/bin/calamares" > $K/etc/sudoers.d/40-live-calamares
# v41: kurulum penceresi BEYAZ aciliyordu: pkexec ortami temizler, Qt KDE platform temasini (plasma-integration) yuklemez ->
# varsayilan acik tema. Root /etc/xdg/kdeglobals'taki atasOS renklerini ancak bu degiskenlerle okur (VM'de KWrite ile denendi).
KU=$K/usr/bin/atasos-kurulum
[ "$(grep -c '^exec /usr/bin/calamares "\$@"$' $KU)" = 1 ] || { echo "HATA: $KU beklenen bicimde degil"; exit 1; }
grep -q 'QT_QPA_PLATFORMTHEME' $KU || sed -i 's|^exec /usr/bin/calamares "\$@"$|# v41: pkexec ortami temizler -> KDE temasi (atasOS renkleri) icin\nexport QT_QPA_PLATFORMTHEME=kde XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true\nexec /usr/bin/calamares "$@"|' $KU
grep -q '^export QT_QPA_PLATFORMTHEME=kde XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true$' $KU && sh -n $KU || { echo "HATA: kurulum baslaticisina tema eklenemedi"; exit 1; }
echo "  kurulum baslaticisi: KDE temasi (atasOS renkleri) - pkexec altinda da"
# v42: os-prober'in UEFI alt denetimleri (mounted/efi/: 10elilo, 20microsoft). atasos-46 kurulumda alt klasorleri atlamisti ->
# UEFI bilgisayarlarda WINDOWS kurulan sistemin GRUB menusune HIC eklenmiyordu (sanal makinede bulundu). Kaynak: os-prober 1.85.
OPF=/home/eren/atas3-loglar/indirme/os-prober_1.85.tar.xz
[ "$(sha256sum $OPF 2>/dev/null | cut -d' ' -f1)" = f06094db841a214f975e79d66e2a79ea8c2b39b0f762e9d384b2feffd4ae7447 ] \
    || { echo "HATA: $OPF yok ya da sha256 tutmuyor"; exit 1; }
[ -x $K/usr/lib/os-probes/mounted/05efi ] || { echo "HATA: os-prober 05efi yok"; exit 1; }
mkdir -p $K/usr/lib/os-probes/mounted/efi
tar -xJf $OPF -C $K/usr/lib/os-probes/mounted/efi --strip-components=5 --no-same-owner --no-same-permissions \
    os-prober-1.85/os-probes/mounted/x86/efi/10elilo os-prober-1.85/os-probes/mounted/x86/efi/20microsoft || { echo "HATA: os-prober efi denetimleri cikarilamadi"; exit 1; }
chmod 755 $K/usr/lib/os-probes/mounted/efi $K/usr/lib/os-probes/mounted/efi/10elilo $K/usr/lib/os-probes/mounted/efi/20microsoft
for f in 10elilo 20microsoft; do
    sh -n $K/usr/lib/os-probes/mounted/efi/$f || { echo "HATA: efi/$f bozuk"; exit 1; }
    L=$K/var/lib/atasos-paketler/os-prober.list; [ -f $L ] && ! grep -qx "/usr/lib/os-probes/mounted/efi/$f" $L && echo "/usr/lib/os-probes/mounted/efi/$f" >> $L
done
grep -q 'bootmgfw.efi' $K/usr/lib/os-probes/mounted/efi/20microsoft && echo "  os-prober: UEFI Windows denetimi (efi/20microsoft) eklendi" || { echo "HATA: efi/20microsoft beklenen degil"; exit 1; }
# v42: TURKCE YEREL AYAR + /dev/root yamalari (kurulu v42 sanal makinesinde bulundu ve denendi):
#  1) os-prober/linux-boot-prober "grep -i efi" kullanir; tr_TR'de i'nin buyugu I degil -> EFI, Microsoft, bootmgfw HIC eslesmez.
#  2) grub-mkconfig: tr ceviri "%2$s ustunde %1$s bulundu" (sirali bicim); sh printf bilmez -> os-prober bir sey bulunca DURUR.
#  3) os-prober: initramfs yok, /proc/mounts koku /dev/root gosterir -> calisan atasOS'u "baska sistem" diye menuye ekliyordu.
#  (Kurulum sirasinda pkexec ortami temizledigi icin C yerel ayarindaydi; kurulu sistemde "sudo grub-mkconfig" bozuktu.)
python3 -I - "$K" <<'YAMA' || { echo "HATA: os-prober/grub-mkconfig yamalari uygulanamadi"; exit 1; }
import sys
K = sys.argv[1]
def yama(yol, eski, yeni, isaret):
    s = open(K + yol).read()
    if isaret in s:
        return
    assert s.count(eski) == 1, (yol, eski[:40])
    open(K + yol, 'w').write(s.replace(eski, yeni, 1))
LC = '# atasOS: Turkce yerel ayarda "grep -i" i/I eslesmez, ceviriler sirali printf bicimi kullanir -> her zaman C.\nexport LC_ALL=C\n'
yama('/usr/bin/os-prober', '#!/bin/sh\nset -e\n', '#!/bin/sh\nset -e\n' + LC, 'export LC_ALL=C\n')
yama('/usr/bin/linux-boot-prober', '#!/bin/sh\n', '#!/bin/sh\n' + LC, 'export LC_ALL=C\n')
yama('/usr/sbin/grub-mkconfig', '#! /bin/sh\nset -e\n', '#! /bin/sh\nset -e\n' + LC, 'export LC_ALL=C\n')
a = 'grep "^/dev/" /proc/mounts | parse_proc_mounts >"$OS_PROBER_TMP/mounted-map" || true\n'
kok = (
    '# atasOS: kok root=PARTUUID ile baglanir, /proc/mounts onu /dev/root gosterir -> gercek aygit eklenir (kendini listelemesin)\n'
    'if grep -q "^/dev/root " "$OS_PROBER_TMP/mounted-map" || ! grep -q " / " "$OS_PROBER_TMP/mounted-map"; then\n'
    '\tkokaygit="$(findmnt -nvo SOURCE / 2>/dev/null || true)"\n'
    '\tif [ -b "$kokaygit" ]; then\n'
    '\t\techo "$(mapdevfs "$kokaygit") / $(findmnt -nvo FSTYPE / 2>/dev/null || true)" >>"$OS_PROBER_TMP/mounted-map"\n'
    '\tfi\n'
    'fi\n')
yama('/usr/bin/os-prober', a, a + kok, 'kokaygit=')
YAMA
for f in usr/bin/os-prober usr/bin/linux-boot-prober usr/sbin/grub-mkconfig; do
    sh -n $K/$f && grep -qx 'export LC_ALL=C' $K/$f || { echo "HATA: /$f yamasi eksik ya da bozuk"; exit 1; }
done
grep -q 'kokaygit="$(findmnt -nvo SOURCE /' $K/usr/bin/os-prober || { echo "HATA: os-prober /dev/root yamasi yok"; exit 1; }
echo "  os-prober + grub-mkconfig: Turkce yerel ayarda da Windows'u bulur, menu uretir; calisan sistemi listelemez"
# v41: RAM kipinde (Windows'tan USB'siz kurulum) Calamares'in kaynagi RAM kopyasi: /run/live/medium -> /mnt/isomedium.
# ATASOS bolumu ic diskte oldugu icin ASLA baglanmaz. ExecStart'ta ${...} yok (systemd onu kendisi acardi).
LM=$K/etc/systemd/system/atasos-live-medium.service
grep -qx "ExecStart=/bin/sh -c 'DEV=\$(blkid -L ISOIMAGE 2>/dev/null); \[ -n \"\$DEV\" \] || exit 0; mkdir -p /mnt/isomedium; mountpoint -q /mnt/isomedium || mount -o ro \"\$DEV\" /mnt/isomedium'" $LM \
    || { echo "HATA: $LM beklenen bicimde degil"; exit 1; }
sed -i "s|^ExecStart=.*|ExecStart=/bin/sh -c 'mkdir -p /mnt/isomedium; mountpoint -q /mnt/isomedium \&\& exit 0; if [ -e /run/live/ram ]; then exec mount --bind /run/live/medium /mnt/isomedium; fi; DEV=\$(blkid -L ISOIMAGE 2>/dev/null); [ -n \"\$DEV\" ] \|\| exit 0; mount -o ro \"\$DEV\" /mnt/isomedium'|" $LM
grep -q 'if \[ -e /run/live/ram \]; then exec mount --bind /run/live/medium /mnt/isomedium; fi' $LM && ! grep -q '\${' $LM \
    && echo "  canli ortam servisi: RAM kipinde RAM kopyasini baglar (ic diskteki ATASOS bolumunu degil)" || { echo "HATA: $LM RAM kipi eklenemedi"; exit 1; }
chmod 440 $K/etc/sudoers.d/40-live-calamares
# LFS'nin sudoers'inda includedir yok -> sudoers.d hic okunmuyordu (v29 ilk uretimde sanal makinede bulundu)
grep -qE '^[@#]includedir[[:space:]]+/etc/sudoers\.d' $K/etc/sudoers || echo '@includedir /etc/sudoers.d' >> $K/etc/sudoers
chmod 440 $K/etc/sudoers
mkdir -p $K/etc/polkit-1/rules.d
cat > $K/etc/polkit-1/rules.d/49-atasos-live.rules <<'EOF'
// YALNIZ CANLI ISO: kurulum programi sifresiz calisir. Calamares bu dosyayi kurulan sistemden siler.
polkit.addRule(function(action, subject) {
    if ((action.id == "org.atasos.kurulum.run" || action.id == "com.github.calamares.calamares.pkexec.run" ||
         action.id == "org.atasos.guncelle.run" || action.id == "org.atasos.firefox-guncelle.run") &&
        subject.local && subject.active) {
        return polkit.Result.YES;
    }
    // v42: canli kullanici wheel'de degil -> WiFi'ye baglanirken bilinmeyen yonetici parolasi soruluyordu (gercek donanimda).
    if (action.id.indexOf("org.freedesktop.NetworkManager.") == 0 && subject.user == "canli") {
        return polkit.Result.YES;
    }
});
EOF
echo "  canliya ozel: sudoers.d/40-live-calamares + polkit 49-atasos-live.rules"
echo "  sddm autologin: $(grep -hE '^(User|Session)=' $K/etc/sddm.conf.d/*.conf 2>/dev/null | tr '\n' ' ')"
# Kurulan sistemde canliya ozel her seyi kaldiran betik (Calamares shellprocess, hedef chroot'ta calistirir).
# v29 ilk kurulum testinde bulundu: p5'in otomatik giris dosyasi 10-atasos-otomatik-giris.conf adinda ve
# icinde DisplayServer=x11 de var -> dosya silinmez, yalniz [Autologin] bolumu cikarilir.
mkdir -p $K/usr/lib/atasos
cat > $K/usr/lib/atasos/kurulum-temizle.sh <<'EOF'
#!/bin/sh
# atasOS: Calamares tarafindan KURULAN sistemde calisir; canli ortama ozel her seyi kaldirir, sonra kendini siler.
# v42: HICBIR KULLANICI SILINMEZ. Eskiden canli/eren/oyun hesaplari siliniyordu: kurulumda kullanici adi "eren" secilince
# Calamares'in az once olusturdugu hesap ev klasoruyle SILINIYORDU (gercek donanimda giris ekraninda kullanici yoktu).
# canli/eren/oyun zaten squashfs'te yok (ISO gorunumunden silinir; canli yalniz RAM'de olusturulur).
for f in /etc/sddm.conf.d/*.conf; do
    [ -f "$f" ] || continue
    awk 'BEGIN{s=0} /^\[/{s=($0=="[Autologin]")} !s' "$f" > "$f.yeni" && mv "$f.yeni" "$f" && chmod 644 "$f"
    grep -q '[^[:space:]]' "$f" || rm -f "$f"
done
rm -f /etc/sudoers.d/40-live-calamares /etc/polkit-1/rules.d/49-atasos-live.rules
# canli ortamin tty1 otomatik girisi kurulan sistemde olmamali
rm -f /etc/systemd/system/getty@tty1.service.d/autologin.conf; rmdir /etc/systemd/system/getty@tty1.service.d 2>/dev/null
# kurulu sistemde kurulum programina gerek yok (menude "atasOS Kur" kalmasin)
rm -rf /etc/calamares /usr/lib64/calamares /usr/share/calamares
rm -f /usr/bin/calamares /usr/bin/atasos-kurulum /usr/lib64/libcalamares.so* /usr/lib64/libcalamaresui.so* \
      /usr/share/applications/calamares.desktop* /usr/share/icons/hicolor/scalable/apps/calamares.svg \
      /usr/share/polkit-1/actions/com.github.calamares.calamares.policy /usr/share/polkit-1/actions/org.atasos.kurulum.policy
command -v gtk-update-icon-cache >/dev/null && gtk-update-icon-cache -qf /usr/share/icons/hicolor
command -v update-desktop-database >/dev/null && update-desktop-database -q /usr/share/applications
ldconfig 2>/dev/null
# v35: EFI yedek onyukleyici (bazi bilgisayarlar NVRAM girdisini unutunca buna bakar). Calamares'te kapali
# (installEFIFallback: false) cunku VARSA ustune yaziyordu: gercek diskte EFI/BOOT/BOOTX64.EFI Kubuntu'nun shim'i.
# Burada yalniz YOKSA (bos disk, "Diski sil") atasOS'un GRUB'u kopyalanir. vfat buyuk/kucuk harf duyarsiz.
if [ -f /boot/efi/EFI/atasOS/grubx64.efi ] && [ ! -e /boot/efi/EFI/BOOT/BOOTX64.EFI ]; then
    mkdir -p /boot/efi/EFI/BOOT && cp /boot/efi/EFI/atasOS/grubx64.efi /boot/efi/EFI/BOOT/BOOTX64.EFI \
        && echo "atasOS: EFI/BOOT/BOOTX64.EFI yoktu, atasOS GRUB'u yedek onyukleyici olarak yazildi"
else
    echo "atasOS: EFI/BOOT/BOOTX64.EFI zaten var (baska sistemin) ya da EFI yok -> dokunulmadi"
fi
rm -f /usr/lib/atasos/kurulum-temizle.sh
exit 0
EOF
chmod 755 $K/usr/lib/atasos/kurulum-temizle.sh
cat > $K/etc/calamares/modules/shellprocess.conf <<'EOF'
---
dontChroot: false
timeout: 120
verbose: true
script:
    - "/usr/lib/atasos/kurulum-temizle.sh"
EOF
echo "  Calamares shellprocess: /usr/lib/atasos/kurulum-temizle.sh (canli kullanicilar, [Autologin], canli kurallar, Calamares, EFI yedegi yalniz yoksa)"
# v35: Calamares EFI yedek onyukleyicisini VARSA DA ustune yaziyordu (v34 NVMe testi: EFI/boot/bootx64.efi her secenekte
# yazildi; gercek diskte orada Kubuntu'nun shim'i var). Kapatildi; yoksa yazma isi kurulum-temizle.sh'de.
BL=$K/etc/calamares/modules/bootloader.conf
sed -i -E 's/^(\s*installEFIFallback:).*/\1 false/' $BL
grep -qE '^\s*installEFIFallback:' $BL || echo 'installEFIFallback: false' >> $BL
echo "  bootloader.conf: $(grep -E '^\s*(installEFIFallback|efiBootloaderId):' $BL | tr -s ' ' | tr '\n' ' ')"
# Calamares 3.3 renk anahtarlari buyuk harfle (Sidebar...); v20'den gelen kucuk harfliler yok sayiliyordu (siyah kenar cubugu)
BD=$K/etc/calamares/branding/atasos/branding.desc
sed -i -E '/^\s*(sidebar|Sidebar)[A-Za-z]*:/d' $BD
sed -i -E 's/^style:\s*$/style:\n    SidebarBackground: "#1b2733"\n    SidebarText: "#ffffff"\n    SidebarBackgroundCurrent: "#3daee9"\n    SidebarTextCurrent: "#ffffff"/' $BD
grep -q '^style:' $BD || printf 'style:\n    SidebarBackground: "#1b2733"\n    SidebarText: "#ffffff"\n    SidebarBackgroundCurrent: "#3daee9"\n    SidebarTextCurrent: "#ffffff"\n' >> $BD
echo "  Calamares renkleri: $(grep -cE '^\s*Sidebar' $BD) anahtar"
# bilgisayar adi sanal makine/donanim adindan degil: <kullanici>-atasos
U_=$K/etc/calamares/modules/users.conf
sed -i '/^hostname:/,/^[^ ]/{/^hostname:/d;/^ /d}' $U_
printf 'hostname:\n    location: EtcFile\n    writeHostsFile: true\n    template: "${first}-atasos"\n    forbidden_names: [ localhost ]\n' >> $U_
# v30 kurulum testinde bulundu: kurulan kullanici wheel'de ama sudoers'ta %wheel kurali yoktu -> sudo calismiyordu.
# Calamares bu ayarla hedefe /etc/sudoers.d/10-installer yazar (@includedir yukarida ekleniyor).
sed -i '/^sudoersGroup:/d' $U_; echo 'sudoersGroup: wheel' >> $U_
echo "  users.conf: bilgisayar adi sablonu $(grep -E 'template:' $U_ | tr -s ' ')"
# v30 testinde bulundu: giris ekraninda iki "Plasma (X11)" (xsessions/plasma.desktop eski kopya) ve yeni sistemde
# varsayilan Wayland seciliydi. atasOS'un oturumu plasmax11.
[ -f $K/usr/share/xsessions/plasmax11.desktop ] && rm -f $K/usr/share/xsessions/plasma.desktop
grep -q '^DefaultSession=' $K/etc/sddm.conf.d/30-atasos-klavye.conf || sed -i 's/^\[General\]$/[General]\nDefaultSession=plasmax11.desktop/' $K/etc/sddm.conf.d/30-atasos-klavye.conf
# v31 kurulum testinde bulundu: Plasma Wayland oturumu atasOS'ta acilmiyor (giris ekranina geri donuyor), SDDM ise
# yeni sistemde onu secili getiriyordu. Wayland oturumlari giris ekranindan gizlenir (bos klasor) -> tek oturum X11.
mkdir -p $K/usr/share/atasos/wayland-oturum-yok
grep -q '^\[Wayland\]' $K/etc/sddm.conf.d/30-atasos-klavye.conf || printf '\n[Wayland]\n# atasOS: Plasma Wayland calismiyor; giris ekraninda yalniz X11\nSessionDir=/usr/share/atasos/wayland-oturum-yok\n' >> $K/etc/sddm.conf.d/30-atasos-klavye.conf
echo "  oturumlar: $(ls $K/usr/share/xsessions | tr '\n' ' ')/ $(grep -h '^DefaultSession=' $K/etc/sddm.conf.d/*.conf)"
# eski betiklerin biraktigi .yedek-* menu dosyalari ISO'ya girmesin
find $K/usr/share/applications -maxdepth 1 -name '*.yedek-*' -print -delete | sed 's|^|  silindi: |'
# DISK GUVENLIGI: v21-28 ISO'lari, kurulumda disk silindigi icin kayboldu. v20'den gelen ayarda "Diski sil" ONCEDEN
# SECILI geliyordu (initialPartitioningChoice: erase). Artik hicbir secenek secili gelmez; kullanici bilerek secmeden
# ilerleyemez. Kurulum baslamadan once son onay penceresi (prompt-install) de zorunlu.
sed -i 's|^\(\s*initialPartitioningChoice:\).*|\1 none|' $K/etc/calamares/modules/partition.conf
# v36 (atasos-81): sifreleme kapali (initramfs yok; sifreli kok acilmaz)
P_=$K/etc/calamares/modules/partition.conf
sed -i -E '/^\s*#?\s*enableLuksAutomatedPartitioning:/d; /^\s*#?\s*preCheckEncryption:/d' $P_
printf 'enableLuksAutomatedPartitioning: false\npreCheckEncryption: false\n' >> $P_
echo "  sifreleme: $(grep -E '^(enableLuksAutomatedPartitioning|preCheckEncryption):' $P_ | tr '\n' ' ')(initramfs yok)"
grep -q '^\s*initialPartitioningChoice:' $K/etc/calamares/modules/partition.conf || echo 'initialPartitioningChoice: none' >> $K/etc/calamares/modules/partition.conf
sed -i 's|^\(\s*prompt-install:\).*|\1 true|' $K/etc/calamares/settings.conf
grep -q '^\s*prompt-install:' $K/etc/calamares/settings.conf || echo 'prompt-install: true' >> $K/etc/calamares/settings.conf
echo "  disk guvenligi: $(grep -h -E '^\s*(initialPartitioningChoice|prompt-install):' $K/etc/calamares/modules/partition.conf $K/etc/calamares/settings.conf | tr -s ' ' | tr '\n' ' ')"
# v34 (v33 kurulum testinde bulundu): Calamares BOS sifreyi kabul ediyordu (allowWeakPasswords: true, kural yok;
# kutular bosken yesil onay isareti). Kullanici bos sifre hash'iyle olusuyor, PAM'de nullok olmadigi icin giris
# ekrani ve konsol girisi reddediyor, root da kilitli kaliyordu -> kurulan sisteme hic girilemiyordu.
# Artik tek kural "en az 1 karakter" ve zorunlu; zayif ama dolu sifreler kabul edilir.
# DIKKAT: Calamares 3.3.14 "nonempty: true" kuralini YOK SAYAR ("nonempty check is ignored; use minLength: 1");
# v34'un ilk uretimi bu yuzden bos sifreyi hala kabul ediyordu (VM testinde bulundu). minLength: 1 ile kutular
# bosken "Parola pek kisa" + Sonraki kapali (VM'de dogrulandi).
U_=$K/etc/calamares/modules/users.conf
sed -i -E '/^(allowWeakPasswords|allowWeakPasswordsDefault):/d' $U_
sed -i '/^passwordRequirements:/,/^[^ ]/{/^passwordRequirements:/d;/^ /d}' $U_
printf 'allowWeakPasswords: false\nallowWeakPasswordsDefault: false\npasswordRequirements:\n    minLength: 1\n' >> $U_
echo "  users.conf: bos sifre engelli ($(grep -E '^(allowWeakPasswords|  +minLength):' $U_ | tr -s ' ' | tr '\n' ' '))"
# v34: "Parolayi sormadan kendiliginden oturum ac" kutusu ise yaramiyordu: ayari giris ekranina yazan displaymanager
# adimi kurulum sirasinda hic calismiyordu. Calamares bunu /etc/sddm.conf [Autologin] olarak yazar (kutu bossa
# User satirini siler). kurulum-temizle.sh yalniz /etc/sddm.conf.d/*.conf'taki (canli sistemden kalan) [Autologin]'i
# siler, /etc/sddm.conf'a dokunmaz. displaymanager, shellprocess'ten SONRA calisir.
cat > $K/etc/calamares/modules/displaymanager.conf <<'EOF'
---
displaymanagers:
  - sddm
defaultDesktopEnvironment:
    executable: "startplasma-x11"
    desktopFile: "plasmax11"
basicSetup: false
sysconfigSetup: false
EOF
S_=$K/etc/calamares/settings.conf
grep -qE '^\s*-\s*displaymanager\s*$' $S_ || sed -i -E 's/^(\s*)-\s*shellprocess\s*$/&\n\1- displaymanager/' $S_
echo "  otomatik giris: $(grep -E '^\s*-\s*(shellprocess|displaymanager)\s*$' $S_ | tr -d ' ' | tr '\n' ' ')"
# kurulan sistemin GRUB'u: gercek donanimda siyah ekran duzeltmesi (simpledrm GRUB'un cerceve tamponunu devralir)
G=$K/etc/default/grub; mkdir -p $K/etc/default; touch $G
for kv in 'GRUB_DISTRIBUTOR="atasOS"' 'GRUB_TIMEOUT=3' 'GRUB_CMDLINE_LINUX_DEFAULT="quiet loglevel=3 rw"' 'GRUB_TERMINAL_OUTPUT="gfxterm"' 'GRUB_GFXMODE="auto"' 'GRUB_GFXPAYLOAD_LINUX="keep"' 'GRUB_DISABLE_OS_PROBER=false' 'GRUB_THEME="/usr/share/grub/themes/atasos/theme.txt"' 'GRUB_DISABLE_LINUX_PARTUUID=false'; do
    k=${kv%%=*}; grep -q "^$k=" $G && sed -i "s|^$k=.*|$kv|" $G || echo "$kv" >> $G; done
# v39: 'rw' -> kok bolumu cekirdek okuma-yazma baglar. initramfs yok; GRUB 10_linux 'ro' ekler, kirli + orphan'li ext4 kok
# 'ro' baglanamiyordu (sistem acilmiyordu). Satir 'ro ... rw' olur, cekirdekte SONUNCUSU gecerli (masaustu 1.4 ile ayni).
# v35: initramfs yok -> root=UUID= calismaz; 10_linux PARTUUID'yi yalniz bu ayar false ise kullanir, yoksa
# root=/dev/nvme0n1pN yaziyordu (v34 NVMe testi). PARTUUID'yi cekirdek initramfs'siz cozer (72 betigi de boyle).
echo "  /etc/default/grub: $(grep -E '^GRUB_(GFXPAYLOAD_LINUX|TERMINAL_OUTPUT|DISABLE_LINUX_PARTUUID)=' $G | tr '\n' ' ')"
HARIC=(sources home-kurulu tcl-backup 'tmp/*' 'var/tmp/*' 'var/cache/*' 'var/log/*' 'lost+found' kurtarma 'var/lib/atasos-paketler/yedek-*' 'mnt/iso-kaynak/*' 'mnt/iso-cikti/*' swapfile 'proc/*' 'sys/*' 'dev/*' 'run/*')
KB=$(du -sxk $K 2>/dev/null | cut -f1)
for h in $K/sources $K/home-kurulu $K/var/cache $K/var/log $K/var/tmp $K/tmp $K/kurtarma $K/lost+found $K/swapfile $K/var/lib/atasos-paketler/yedek-*; do
    [ -e "$h" ] && KB=$(( KB - $(du -sxk "$h" 2>/dev/null | cut -f1) )); done
GB=$(( (KB * 13 / 10) / 1024 / 1024 + 2 ))
sed -i "s|^\(\s*requiredStorage:\).*|\1 $GB.0|" $K/etc/calamares/modules/welcome.conf
echo "  kurulu boyut ~$((KB/1024/1024)) GB -> Calamares gereken disk: $GB GB"

# v39: Firefox guncelleyicisi (atasos-firefox-guncelle + menu + polkit) atasos-guncelleme paketinden gelir (1.12+);
# burada yalniz Firefox'un kendi "guncellenemedi" uyarisini kapatan politika. Firefox 3c'de en yeni surume guncellenir.
mkdir -p $K/etc/firefox/policies
[ -e $K/etc/firefox/policies/policies.json ] && { echo "HATA: $K/etc/firefox/policies/policies.json zaten var; elle birlestir"; exit 1; }
printf '{\n  "policies": {\n    "DisableAppUpdate": true\n  }\n}\n' > $K/etc/firefox/policies/policies.json
echo "  Firefox ici guncelleme kapali (policies.json); guncelleyici paketten gelecek"
# v36: guncelleme kanali guven temeli
install -m 755 $KN/atspkg-0.3.0 $K/usr/bin/atspkg
install -d -m 755 $K/usr/share/atspkg
install -m 644 $KN/depo-anahtari.gpg $K/usr/share/atspkg/depo-anahtari.gpg
DB=$K/var/lib/atspkg/db/atspkg
[ -f $DB/PKGINFO ] || { echo "HATA: $DB/PKGINFO yok"; exit 1; }
sed -i -E "s/^version = .*/version = 0.3.0/; s/^builddate = .*/builddate = $(date -u '+%F %T') UTC (atasos-79)/" $DB/PKGINFO
printf 'usr/bin/atspkg\nusr/share/atspkg//\nusr/share/atspkg/depo-anahtari.gpg\nusr/share/doc/atspkg//\nusr/share/doc/atspkg/README.md\n' > $DB/files
( cd $K && sha256sum usr/bin/atspkg usr/share/atspkg/depo-anahtari.gpg usr/share/doc/atspkg/README.md ) > $DB/sums
rm -f $K/var/lib/atspkg/index $K/var/lib/atspkg/index.sig
echo "  guncelleme kanali: atspkg 0.3.0 + depo anahtari ${DFPR:0:16}... (imzasiz dizin reddedilir)"
# v36: GRUB menu suresi (kurulan sistem). 30_os-prober'dan sonra calisir; 00_header'in timeout'unu ezer.
cat > $K/etc/grub.d/31_atasos_menu_suresi <<'GRS'
#!/bin/sh
# atasOS: diskte baska isletim sistemi yoksa menu gizli (1 sn; Esc ile acilir), varsa 3 sn menu gosterilir.
if [ "${GRUB_DISABLE_OS_PROBER:-true}" = "false" ] && command -v os-prober >/dev/null 2>&1 && [ -n "$(os-prober 2>/dev/null)" ]; then
    echo "atasOS: baska isletim sistemi bulundu -> menu 3 sn" >&2
    printf 'set timeout_style=menu\nset timeout=3\n'
else
    echo "atasOS: baska isletim sistemi yok -> menu gizli (1 sn, Esc ile acilir)" >&2
    printf 'set timeout_style=hidden\nset timeout=1\n'
fi
GRS
chmod 755 $K/etc/grub.d/31_atasos_menu_suresi
echo "  GRUB menu suresi: tek sistemde gizli (Esc), cok sistemde 3 sn"
# v37: HiDPI (%200) duzeltmesi (18 Kasim kurulu sistemde bulundu). Eskiden GDK_DPI_SCALE yalniz Xft.dpi oturum acilirken
# zaten >96 ise konuyordu; degilse Firefox (GDK_SCALE=2) ve Electron uygulamalari (Xft.dpi'dan okur) ya yarim ya 4x
# oluyordu. Artik %200'de Xft.dpi 192 bu betikte yazilir ve GDK_DPI_SCALE=0.5 kosulsuz; Steam (flatpak) ortami devralir.
HD=$K/etc/xdg/plasma-workspace/env/atasos-hidpi.sh
python3 -I - "$HD" <<'PYH' || { echo "HATA: atasos-hidpi.sh guncellenemedi (beklenen blok yok)"; exit 1; }
import sys
p = sys.argv[1]; s = open(p, encoding="utf-8").read()
eski_bas = "    # Xft.dpi zaten buyutulmusse (orn. 192) GTK yazilari iki kez buyumesin\n"
eski_son = "        export GDK_DPI_SCALE=$(awk \"BEGIN{printf \\\"%.3g\\\", 96/${_x%%.*}}\")\n    fi\n"
i = s.find(eski_bas); j = s.find(eski_son, i)
if i < 0 or j < 0 or s.count(eski_bas) != 1: sys.exit(1)
yeni = ("    # atasOS v37: %200'de Xft.dpi her zaman 192 (Electron/Chromium ve Firefox olcegi buradan okur) ve GTK yazilari\n"
        "    # iki kez buyumesin diye GDK_DPI_SCALE=0.5 KOSULSUZ (eskiden yalniz Xft.dpi zaten >96 ise; degilse 4x oluyordu)\n"
        "    printf 'Xft.dpi: 192\\n' | xrdb -merge 2>/dev/null\n"
        "    export GDK_DPI_SCALE=0.5\n"
        "    # Steam (flatpak) arayuzu de 2x\n"
        "    export STEAM_FORCE_DESKTOPUI_SCALING=2\n")
s = s[:i] + yeni + s[j + len(eski_son):]
open(p, "w", encoding="utf-8").write(s)
PYH
sh -n $HD && grep -q '^    export GDK_DPI_SCALE=0.5$' $HD && grep -q "Xft.dpi: 192" $HD && ! grep -q '_x=\$(xrdb' $HD \
    || { echo "HATA: atasos-hidpi.sh dogrulanamadi"; exit 1; }
echo "  HiDPI: %200'de Xft.dpi 192 + GDK_DPI_SCALE=0.5 (kosulsuz) + STEAM_FORCE_DESKTOPUI_SCALING=2"

echo
echo "########## 3c  PAKETLER (kanal + v40 KDE yigini; Calamares'ten ONCE) ##########"
for m in dev dev/pts proc sys; do mkdir -p $K/$m; done
mount --bind /dev $K/dev; mount --bind /dev/pts $K/dev/pts; mount -t proc proc $K/proc; mount -t sysfs sysfs $K/sys
crk(){ chroot $K /usr/bin/env -i HOME=/tmp/cal TERM=${TERM:-dumb} LC_ALL=C PATH=/usr/bin:/usr/sbin:/bin:/sbin "$@"; }
mkdir -p $K/tmp/paketler; for p in "${ISO_PAKETLER[@]}"; do cp $PK/$p.atspkg.tar.zst $K/tmp/paketler/ || { echo "HATA: $p kopyalanamadi"; exit 1; }; done
for p in "${ISO_PAKETLER[@]}"; do
    crk atspkg kur /tmp/paketler/$p.atspkg.tar.zst > $O/kur-$p.log 2>&1 \
        || { echo "HATA: $p kurulamadi:"; tail -n 10 $O/kur-$p.log | sed 's/^/    /'; exit 1; }
    echo "  kuruldu: $p"
done
rm -rf $K/tmp/paketler
crk ldconfig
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
EKS=$(crk sh -c 'find /usr/plugins /usr/qml /usr/lib64 -maxdepth 5 -name "*.so*" -type f -not -path "/usr/lib64/calamares/*" 2>/dev/null | while read f; do ldd "$f" 2>/dev/null | grep -q "not found" && echo "$f: $(ldd "$f" | grep "not found" | head -2 | tr -s " " | tr "\n" " ")"; done; for b in plasmashell kwin_x11 kwin_wayland startplasma-x11 systemsettings dolphin konsole kate kinfocenter spectacle sddm-greeter-qt6; do [ -e /usr/bin/$b ] && ldd /usr/bin/$b | grep -q "not found" && echo "/usr/bin/$b"; done' | head -20)
[ -z "$EKS" ] || { echo "HATA: eski yigin temizliginden/v40'tan sonra eksik kutuphane:"; echo "$EKS" | sed 's/^/    /'; exit 1; }
echo "  eksik kutuphane yok (eklentiler, QML, lib64, Plasma/KDE programlari)"
# v39: yalniz ISO cekirdegi (linux paketinin atas9'u); p5'ten gelen eski cekirdekler (atas6 ...) cikarilir
VMZ=$K/boot/vmlinuz-$KVER
[ -f "$VMZ" ] && [ -d $K/usr/lib/modules/$KVER ] && [ -s $K/usr/lib/modules/$KVER/modules.dep ] || { echo "HATA: linux paketi $KVER'i kurmadi"; exit 1; }
for f in $K/boot/vmlinuz-* $K/boot/System.map-* $K/boot/config-*; do [ -e "$f" ] || continue; case "$f" in *-$KVER) ;; *) rm -f "$f"; echo "  /boot'tan cikarildi: ${f#$K}";; esac; done
for d in $K/usr/lib/modules/*; do [ "${d##*/}" = "$KVER" ] || { rm -rf "$d"; echo "  modul dizini cikarildi: ${d#$K}"; }; done
for o in FUSE_FS=y IPV6_MULTIPLE_TABLES=y TUN=m WIREGUARD=m NF_TABLES=m; do grep -qx "CONFIG_$o" $K/boot/config-$KVER || { echo "HATA: $KVER cekirdeginde CONFIG_$o yok"; exit 1; }; done
echo "  cekirdek: $KVER ($(stat -c%s "$VMZ") bayt; FUSE + WARP secenekleri var)"
# v39: Firefox -> Mozilla'nin imzali en yeni surumu (paketteki guncelleyiciyle). Ag icin gecici resolv.conf (Kubuntu'nunki);
# ISO gorunumunun kendi resolv.conf'u sonra AYNEN geri konur.
FFO=$(sed -n 's/^Version=//p' $K/opt/firefox/application.ini 2>/dev/null | head -1)
cp -a $K/etc/resolv.conf $O/resolv.conf.iso 2>/dev/null; RV=$?
rm -f $K/etc/resolv.conf; cat /etc/resolv.conf > $K/etc/resolv.conf
crk /usr/bin/atasos-firefox-guncelle > $O/firefox-guncelle.log 2>&1; FR=$?
rm -f $K/etc/resolv.conf; [ $RV -eq 0 ] && cp -a $O/resolv.conf.iso $K/etc/resolv.conf
FFY=$(sed -n 's/^Version=//p' $K/opt/firefox/application.ini 2>/dev/null | head -1)
[ $FR -eq 0 ] && [ -n "$FFY" ] || { echo "HATA: Firefox guncellenemedi:"; tail -n 6 $O/firefox-guncelle.log | sed 's/^/    /'; exit 1; }
grep -q 'imza: Mozilla (gecerli)' $O/firefox-guncelle.log || grep -q 'zaten guncel' $O/firefox-guncelle.log || { echo "HATA: Firefox imza denetimi gorulmedi"; exit 1; }
[ -z "$(ls -d $K/opt/.firefox-yeni.* $K/opt/firefox.eski 2>/dev/null)" ] || { echo "HATA: Firefox gecici dizinleri kaldi"; exit 1; }
echo "  Firefox: ${FFO:-?} -> $FFY (Mozilla imzasi dogrulandi)"
# kanal kayitlari: index/indirme onbellegi ISO'ya girmesin (ilk 'atspkg guncelle' tazesini indirir)
rm -rf $K/var/lib/atspkg/index $K/var/lib/atspkg/index.sig $K/var/cache/atspkg
V_OSSL=$(crk openssl version 2>&1); V_CURL=$(crk curl --version 2>&1 | head -1); V_SUDO=$(crk sudo -V 2>&1 | head -1)
echo "  $V_OSSL | ${V_CURL%% (*} | $V_SUDO"
EKS=$(crk sh -c 'for b in /usr/bin/openssl /usr/bin/curl /usr/bin/sudo /usr/bin/xmlwf /usr/bin/sqlite3 /usr/bin/certutil /usr/lib/libnss3.so /usr/lib/libsoftokn3.so /usr/lib/libcups.so.2 /usr/libexec/xdg-desktop-portal /usr/libexec/xdg-desktop-portal-kde /usr/libexec/xdg-document-portal /usr/libexec/xdg-permission-store /usr/bin/plasmashell /usr/bin/kwin_x11 /usr/bin/konsole /usr/bin/flatpak /usr/bin/calamares /usr/libexec/upowerd /usr/bin/upower /usr/bin/ffmpeg /usr/bin/dolphin /usr/bin/ssh /usr/bin/python3 /usr/bin/git /usr/bin/pipewire /usr/bin/Xwayland /usr/bin/pkexec; do [ -e $b ] && ldd $b; done 2>/dev/null | grep "not found" | sort -u')
[ -z "$EKS" ] || { echo "HATA: paketlerden sonra eksik kutuphane:"; echo "$EKS" | sed 's/^/    /'; exit 1; }
echo "  eksik kutuphane yok (temel programlar + yeni paketler)"
# v37: atasOS MASAUSTU yeni kullanicilarin (canli 'canli' + Calamares'in kurdugu kullanici) varsayilani.
# KDE uygulamalari renkleri kdeglobals'taki [Colors:*] gruplarindan okur (sema adindan degil) -> gruplar AtasOS.colors'tan.
# skel'deki hazir panel dosyasi silinir: Plasma ilk giriste gorunum paketinin duzenini (ortada yuzen alt panel) kurar.
python3 -I - "$K" <<'PYK' || { echo "HATA: varsayilan gorunum yazilamadi"; exit 1; }
import sys, re
K = sys.argv[1]
def gruplar(metin):
    g, ad = {}, None
    for satir in metin.splitlines():
        m = re.match(r'^\[(.+)\]$', satir.strip())
        if m: ad = m.group(1); g.setdefault(ad, []); continue
        if ad is not None and satir.strip(): g[ad].append(satir)
    return g
renk = gruplar(open(K + "/usr/share/color-schemes/AtasOS.colors", encoding="utf-8").read())
kg = gruplar(open(K + "/etc/xdg/kdeglobals", encoding="utf-8").read())
for ad in list(kg):
    if ad.startswith(("Colors:", "ColorEffects:")) or ad == "WM": del kg[ad]
for ad, satirlar in renk.items():
    if ad.startswith(("Colors:", "ColorEffects:")) or ad == "WM": kg[ad] = satirlar
def ayarla(g, grup, anahtar, deger):
    g.setdefault(grup, []); g[grup] = [x for x in g[grup] if not x.startswith(anahtar + "=")] + [anahtar + "=" + deger]
ayarla(kg, "General", "ColorScheme", "AtasOS")
ayarla(kg, "KDE", "LookAndFeelPackage", "org.atasos.masaustu")
open(K + "/etc/xdg/kdeglobals", "w", encoding="utf-8").write("\n\n".join("[%s]\n%s" % (a, "\n".join(v)) for a, v in kg.items()) + "\n")
pr = gruplar(open(K + "/etc/xdg/plasmarc", encoding="utf-8").read())
ayarla(pr, "Theme", "name", "atasos")
open(K + "/etc/xdg/plasmarc", "w", encoding="utf-8").write("\n\n".join("[%s]\n%s" % (a, "\n".join(v)) for a, v in pr.items()) + "\n")
open(K + "/etc/xdg/ksplashrc", "w", encoding="utf-8").write("[KSplash]\nEngine=KSplashQML\nTheme=org.atasos.masaustu\n")
PYK
rm -f $K/etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc $K/home/canli/.config/plasma-org.kde.plasma.desktop-appletsrc
echo "  varsayilan gorunum: atasOS masaustu (kdeglobals renkleri, plasmarc atasos, ksplash, skel panel dosyasi silindi)"

echo
echo "########## 3b  CALAMARES 3.3.14 + atasOS YAMASI (overlay icinde derlenir, ~15-30 dk) ##########"
CB=$K/tmp/cal; rm -rf $CB; mkdir -p $CB/src
for a in calamares-3.3.14.tar.gz kpmcore-25.04.3.tar.xz yaml-cpp-0.8.0.tar.gz; do tar -xf $CY/ar/$a -C $CB/src || { echo "HATA: $a acilamadi"; exit 1; }; done
patch -d $CB/src/calamares-3.3.14 -p1 --no-backup-if-mismatch < $CY/atasos-calamares-3.3.14.patch | sed 's/^/  /' || { echo "HATA: yama uygulanamadi"; exit 1; }
cat > $CB/derle.sh <<'DERLE'
#!/bin/bash
# atasos-77 bunu chroot icinde (/tmp/cal) calistirir. Sistemdeki hicbir dosyaya yazmaz:
#   yaml-cpp: yalniz basliklar /tmp/cal/onek/include'a (kutuphane sistemde var: libyaml-cpp.so.0.8;
#             0.8.0'in kaynagi GCC 15 ile derlenmiyor, basliklari sorunsuz)
#   kpmcore : /tmp/cal/onek'e (baslik + cmake; calisma aninda sistemdeki ayni surum libkpmcore.so.13 kullanilir)
#   Calamares (yamali): DESTDIR=/tmp/cal/kur
set -euo pipefail
J=$(nproc); P=/tmp/cal/onek; S=/tmp/cal/src
export CMAKE_BUILD_PARALLEL_LEVEL=$J LANG=C.UTF-8
echo "== yaml-cpp 0.8.0 basliklari"
mkdir -p $P/include
cp -r $S/yaml-cpp-0.8.0/include/yaml-cpp $P/include/
[ -f $P/include/yaml-cpp/yaml.h ]
echo "== kpmcore 25.04.3"
cmake -S $S/kpmcore-25.04.3 -B $S/kpmcore-25.04.3/b -DCMAKE_INSTALL_PREFIX=$P -DKDE_INSTALL_LIBDIR=lib64 \
      -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF >/tmp/cal/kpmcore.log 2>&1
cmake --build $S/kpmcore-25.04.3/b >>/tmp/cal/kpmcore.log 2>&1
cmake --install $S/kpmcore-25.04.3/b >>/tmp/cal/kpmcore.log 2>&1
echo "== Calamares 3.3.14 + atasOS yamasi (yapilandirma)"
cmake -S $S/calamares-3.3.14 -B $S/calamares-3.3.14/b -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_INSTALL_LIBDIR=lib64 \
      -DCMAKE_BUILD_TYPE=Release -DWITH_QT6=ON -DCMAKE_PREFIX_PATH=$P -DYAMLCPP_DIR=$P -DBUILD_TESTING=OFF \
      -DBUILD_SCHEMA_TESTING=OFF -DSKIP_MODULES=plasmalnf -DINSTALL_CONFIG=OFF -DINSTALL_POLKIT=OFF -DCMAKE_SKIP_INSTALL_RPATH=ON >/tmp/cal/calamares.log 2>&1
grep -E "YAMLCPP|KPMcore" /tmp/cal/calamares.log | grep -iE "found" | sed 's/^/   /' || true
echo "== Calamares derleniyor"
cmake --build $S/calamares-3.3.14/b >>/tmp/cal/calamares.log 2>&1
DESTDIR=/tmp/cal/kur cmake --install $S/calamares-3.3.14/b >>/tmp/cal/calamares.log 2>&1
echo "== derleme bitti"
DERLE
chmod 755 $CB/derle.sh
B=$(date +%s)
crk /tmp/cal/derle.sh || { echo "HATA: derleme basarisiz. Son satirlar:"
    for l in kpmcore calamares; do [ -f $CB/$l.log ] && { echo "  --- $l.log"; grep -E "error|Error|not found|NOT find" $CB/$l.log | tail -n 15 | sed 's/^/    /'; tail -n 8 $CB/$l.log | sed 's/^/    /'; }; done
    echo "  Kayitlar: $U/tmp/cal/*.log (overlay ust katmani)"; exit 1; }
echo "  derleme: $(( ($(date +%s)-B) / 60 )) dk"
R=$CB/kur
for y in usr/bin/calamares usr/lib64/libcalamares.so.3.3.14 usr/lib64/libcalamaresui.so.3.3.14 usr/lib64/calamares/modules/partition/libcalamares_viewmodule_partition.so; do
    [ -f $R/$y ] || { echo "HATA: derlenen kurulumda /$y yok"; exit 1; }; done
{ strings -a -el $R/usr/lib64/libcalamaresui.so.3.3.14 | grep -c atasosEraseDisk >/dev/null; } && { strings -a -el $R/usr/lib64/calamares/modules/partition/libcalamares_viewmodule_partition.so | grep -c atasosEraseDisk >/dev/null; } \
    || { echo "HATA: yama derlenen kutuphanelerde yok"; exit 1; }
if readelf -d $R/usr/bin/calamares $R/usr/lib64/libcalamares*.so.3.3.14 $R/usr/lib64/calamares/modules/*/*.so 2>/dev/null | grep -E 'R(UN)?PATH' | grep -c /tmp/cal >/dev/null; then
    echo "HATA: derlenen dosyalarda /tmp/cal RPATH'i var"; exit 1; fi
ESKI=$(ls $K/usr/lib64/calamares/modules | sort); YENI=$(ls $R/usr/lib64/calamares/modules | sort)
EKSIK=$(comm -23 <(echo "$ESKI") <(echo "$YENI") | tr '\n' ' ')
echo "  moduller: eski $(echo "$ESKI" | wc -l), yeni $(echo "$YENI" | wc -l)${EKSIK:+; derlenmeyen (SILINIR - eski Qt/KF/Plasma kutuphanelerine bagli): $EKSIK}"
# v40: derlenmeyen eski moduller eski kutuphanelere bagli (or. plasmalnf -> libPlasma.so.6; Plasma 6.6'da .so.7) -> silinir.
# atasOS settings.conf bunlari KULLANMAMALI:
for m in $EKSIK; do grep -qE "^\s*-\s*$m\s*$" $K/etc/calamares/settings.conf && { echo "HATA: derlenmeyen Calamares modulu $m settings.conf'ta kullaniliyor"; exit 1; }; rm -rf $K/usr/lib64/calamares/modules/$m; done
# yalniz Calamares'in kendi dosyalari; /etc/calamares (atasOS ayarlari, marka) DOKUNULMAZ
cp -a $R/usr/bin/calamares $K/usr/bin/calamares
cp -a $R/usr/lib64/libcalamares*.so* $K/usr/lib64/
cp -a $R/usr/lib64/calamares/. $K/usr/lib64/calamares/
[ -d $R/usr/share/calamares/qml ] && cp -a $R/usr/share/calamares/qml/. $K/usr/share/calamares/qml/
EKS=$(crk sh -c 'ldd /usr/bin/calamares /usr/lib64/libcalamaresui.so.3.3 /usr/lib64/calamares/modules/*/*.so 2>/dev/null | grep "not found" | sort -u')
[ -z "$EKS" ] || { echo "HATA: eksik kutuphane:"; echo "$EKS" | sed 's/^/    /'; exit 1; }
V=$(crk sh -c 'QT_QPA_PLATFORM=offscreen calamares --version 2>&1' | grep -oE '3\.3\.14[^ ]*' | head -1)
echo "  kuruldu: Calamares ${V:-?} (yamali), eksik kutuphane yok"
rm -rf $CB

echo
umount $K/sys $K/proc $K/dev/pts $K/dev

echo
echo "########## 4/8  INITRAMFS (busybox-static) ##########"
IR=$O/initramfs; rm -rf $IR; mkdir -p $IR/{bin,proc,sys,dev,run,newroot,mnt/medium,mnt/squash}
cp "$BB" $IR/bin/busybox; chmod 755 $IR/bin/busybox
mknod -m 600 $IR/dev/console c 5 1; mknod -m 666 $IR/dev/null c 1 3
cat > $IR/init <<'INIT'
#!/bin/busybox sh
# atasOS canli init (v20 init'inin gelistirilmis hali): ortami bul -> squashfs + overlay -> systemd
export PATH=/bin
busybox mount -t proc proc /proc 2>/dev/null
busybox mount -t sysfs sys /sys 2>/dev/null
busybox mount -t devtmpfs dev /dev 2>/dev/null
log(){ echo "[atasOS-live] $*" > /dev/kmsg 2>/dev/null; echo "[atasOS-live] $*"; }
log "init basliyor"
# ISO DOSYASINDAN ACILIS (USB'siz donanim testi): GRUB "atasos.iso=/yol/atasos-live.iso" verirse ISO'yu
# disk bolumlerinde arar ve loop ile baglar. Bolum SALT-OKUNUR baglanir; bu modda kurulum programi kapatilir.
ISOF=$(busybox sed -n 's/.*atasos\.iso=\([^ ]*\).*/\1/p' /proc/cmdline)
if [ -n "$ISOF" ]; then
  log "ISO dosyasi araniyor: $ISOF"
  busybox mkdir -p /mnt/host
  n=0
  while [ $n -lt 80 ] && [ -z "${MED:-}" ]; do
    for d in /dev/nvme[0-9]n[0-9]p[0-9]* /dev/sd[a-z][0-9]* /dev/vd[a-z][0-9]* /dev/mmcblk[0-9]p[0-9]*; do
      [ -b "$d" ] || continue
      busybox mount -o ro "$d" /mnt/host 2>/dev/null || continue
      if [ -f "/mnt/host$ISOF" ] && busybox mount -t iso9660 -o ro,loop "/mnt/host$ISOF" /mnt/medium 2>/dev/null; then
        if [ -f /mnt/medium/live/filesystem.squashfs ]; then MED="$d:$ISOF"; ISOMOD=1; break 2; fi
        busybox umount /mnt/medium 2>/dev/null
      fi
      busybox umount /mnt/host 2>/dev/null
    done
    n=$((n+1)); busybox sleep 0.25
  done
  [ -n "${MED:-}" ] || log "ISO dosyasi bulunamadi, USB/CD aranacak"
fi
# v42 ISO DOSYASI + RAM KIPI (USB'siz bilgisayarda Linux'tan kurulum, atasos-122): GRUB "atasos.iso=... atasos.ram=1" verirse
# squashfs ISO'dan RAM'e kopyalanir, ISO'nun windows/atasos-kurulum.isaret'indeki boyut + sha256 ile dogrulanir, ISO ve bolum
# AYRILIR -> kurulum programi ic diske guvenle yazabilir. Bir denetim tutmazsa (bolum ayrilmadan once) duz ISO kipinde
# (kurulum KAPALI) devam edilir.
if [ "${ISOMOD:-0}" = 1 ] && busybox grep -q 'atasos\.ram=1' /proc/cmdline; then
  set -- $(busybox tr -d '\r' < /mnt/medium/windows/atasos-kurulum.isaret 2>/dev/null)
  BY=${3:-0}; SH=${4:-yok}
  GB=$(busybox stat -c %s /mnt/medium/live/filesystem.squashfs 2>/dev/null)
  MT=$(busybox awk '/^MemTotal:/{print $2}' /proc/meminfo)
  RAMHATA=""
  [ "${1:-}" = atasos-kurulum ] && [ "$GB" = "$BY" ] || RAMHATA="ISO isareti eksik ya da squashfs boyutu tutmuyor ($GB / $BY)"
  [ -z "$RAMHATA" ] && [ $((MT / 1024)) -lt $((BY / 1048576 + 2500)) ] && RAMHATA="RAM yetmiyor: $((MT / 1024)) MB var, en az $((BY / 1048576 + 2500)) MB gerekir"
  if [ -z "$RAMHATA" ]; then
    busybox mkdir -p /mnt/ram
    busybox mount -t tmpfs -o size=$((BY / 1048576 + 64))m,mode=0755 tmpfs /mnt/ram && busybox mkdir -p /mnt/ram/live || RAMHATA="RAM diski kurulamadi"
  fi
  if [ -z "$RAMHATA" ]; then
    log "atasOS ISO'dan RAM'e kopyalaniyor ($((BY / 1048576)) MB) - 1-2 dk surebilir"
    busybox cp /mnt/medium/live/filesystem.squashfs /mnt/ram/live/filesystem.squashfs || { RAMHATA="RAM'e kopyalama basarisiz"; busybox umount /mnt/ram; }
  fi
  if [ -n "$RAMHATA" ]; then
    log "RAM kipi KULLANILAMADI: $RAMHATA. ISO kipinde devam (kurulum kapali)."
  else
    busybox umount /mnt/medium || { log "ISO ayrilamadi"; exec busybox sh; }
    # loop aygiti kendiliginden birakilmadiysa (autoclear yok) elle birak, sonra bolumu ayir
    busybox umount /mnt/host 2>/dev/null || { for l in /dev/loop[0-9]*; do busybox losetup -d $l 2>/dev/null; done; busybox umount /mnt/host; } \
      || { log "ISO'nun bulundugu bolum ayrilamadi"; exec busybox sh; }
    log "sha256 denetleniyor"
    [ "$(busybox sha256sum /mnt/ram/live/filesystem.squashfs | busybox cut -d' ' -f1)" = "$SH" ] \
      || { log "sha256 TUTMUYOR: ISO dosyasi bozuk. Bilgisayari yeniden baslatin."; exec busybox sh; }
    busybox mount --move /mnt/ram /mnt/medium || { log "RAM diski tasinamadi"; exec busybox sh; }
    log "RAM kopyasi dogrulandi; ISO ve bolum ayrildi (kurulum acik)"
    MED="ram:$MED"; ISOMOD=0; RAMMOD=1
  fi
fi
# v41 WINDOWS'TAN USB'SIZ KURULUM: Windows'un EFI bolumundeki atasos-kurulum.efi (GRUB) "atasos.ram=1" verir.
# Ic diskteki FAT32 ATASOS bolumunde /atasos-kurulum.isaret + /live/filesystem.squashfs aranir; squashfs RAM'e (tmpfs)
# kopyalanir, isaretteki boyut + sha256 ile dogrulanir ve bolum AYRILIR: kurulum programi ic diske guvenle yazabilir.
if busybox grep -q 'atasos\.ram=1' /proc/cmdline && [ -z "${MED:-}" ]; then
  log "ATASOS bolumu araniyor (RAM kipi)"
  busybox mkdir -p /mnt/host
  n=0
  while [ $n -lt 80 ] && [ -z "${HOSTD:-}" ]; do
    for d in /dev/nvme[0-9]n[0-9]p[0-9]* /dev/sd[a-z][0-9]* /dev/vd[a-z][0-9]* /dev/mmcblk[0-9]p[0-9]*; do
      [ -b "$d" ] || continue
      busybox mount -t vfat -o ro "$d" /mnt/host 2>/dev/null || continue
      if [ -f /mnt/host/atasos-kurulum.isaret ] && [ -f /mnt/host/live/filesystem.squashfs ]; then HOSTD=$d; break 2; fi
      busybox umount /mnt/host 2>/dev/null
    done
    n=$((n+1)); busybox sleep 0.25
  done
  [ -n "${HOSTD:-}" ] || { log "ATASOS bolumu BULUNAMADI (FAT32; icinde atasos-kurulum.isaret ve live/filesystem.squashfs). Windows'ta atasos-windows-hazirla calistirildi mi?"; exec busybox sh; }
  set -- $(busybox tr -d '\r' < /mnt/host/atasos-kurulum.isaret)   # Windows CRLF yazar
  BY=${3:-0}; SH=${4:-yok}
  GB=$(busybox stat -c %s /mnt/host/live/filesystem.squashfs)
  MT=$(busybox awk '/^MemTotal:/{print $2}' /proc/meminfo)
  [ "$1" = atasos-kurulum ] && [ "$GB" = "$BY" ] || { log "squashfs boyutu isaretle tutmuyor ($GB / $BY): ATASOS bolumundeki kopya eksik"; exec busybox sh; }
  [ $((MT / 1024)) -ge $((BY / 1048576 + 2500)) ] || { log "RAM yetmiyor: $((MT / 1024)) MB var, en az $((BY / 1048576 + 2500)) MB gerekir"; exec busybox sh; }
  busybox mount -t tmpfs -o size=$((BY / 1048576 + 64))m,mode=0755 tmpfs /mnt/medium || { log "RAM diski kurulamadi"; exec busybox sh; }
  busybox mkdir -p /mnt/medium/live
  log "atasOS RAM'e kopyalaniyor ($((BY / 1048576)) MB, $HOSTD) - 1-2 dk surebilir"
  busybox cp /mnt/host/live/filesystem.squashfs /mnt/medium/live/filesystem.squashfs || { log "RAM'e kopyalama basarisiz"; exec busybox sh; }
  busybox umount /mnt/host || { log "ATASOS bolumu ayrilamadi"; exec busybox sh; }
  log "sha256 denetleniyor"
  [ "$(busybox sha256sum /mnt/medium/live/filesystem.squashfs | busybox cut -d' ' -f1)" = "$SH" ] \
    || { log "sha256 TUTMUYOR: ATASOS bolumundeki dosya bozuk. Windows'ta atasos-windows-hazirla'yi yeniden calistirin."; exec busybox sh; }
  log "RAM kopyasi dogrulandi; ATASOS bolumu ayrildi"
  MED="ram:$HOSTD"; RAMMOD=1
fi
# USB bellek / CD / sanal disk: 30 sn boyunca tum blok aygitlari dene (USB'nin taninmasi birkac saniye surer)
n=0
while [ -z "${MED:-}" ] && [ $n -lt 120 ]; do
  for d in /dev/sr[0-9] /dev/sd[a-z] /dev/sd[a-z][0-9] /dev/vd[a-z] /dev/vd[a-z][0-9] /dev/nvme[0-9]n[0-9] /dev/mmcblk[0-9]; do
    [ -b "$d" ] || continue
    busybox mount -t iso9660 -o ro "$d" /mnt/medium 2>/dev/null || continue
    if [ -f /mnt/medium/live/filesystem.squashfs ]; then MED="$d"; break 2; fi
    busybox umount /mnt/medium 2>/dev/null
  done
  n=$((n+1)); busybox sleep 0.25
done
if [ -z "${MED:-}" ]; then log "KURULUM ORTAMI BULUNAMADI - kabuga dusuluyor"; exec busybox sh; fi
log "ortam: $MED"
busybox mount -t squashfs -o ro,loop /mnt/medium/live/filesystem.squashfs /mnt/squash \
  || { log "squashfs baglanamadi"; exec busybox sh; }
busybox mount -t tmpfs -o mode=0755 tmpfs /run
busybox mkdir -p /run/upper /run/work
busybox mount -t overlay overlay -o lowerdir=/mnt/squash,upperdir=/run/upper,workdir=/run/work /newroot \
  || { log "overlay baglanamadi"; exec busybox sh; }
# canli sistemde fstab bos: systemd kurulum diskine dokunmasin
: > /newroot/etc/fstab 2>/dev/null
busybox mount -t tmpfs -o mode=0755 tmpfs /newroot/run
busybox mkdir -p /newroot/run/live/medium
busybox mount --move /mnt/medium /newroot/run/live/medium 2>/dev/null
# v41: RAM kipi isareti (atasos-live-medium.service bunu gorunce RAM kopyasini Calamares'e baglar)
[ "${RAMMOD:-0}" = 1 ] && : > /newroot/run/live/ram
# v38: canli kullanici 'canli' (uid/gid 1000, sifresiz, "atasOS Canli") YALNIZ bu oturum icin olusturulur (bellekteki ust katman).
# ISO'nun icinde (squashfs) hesap yoktur; Calamares squashfs'i kopyaladigi icin kurulan sisteme de gecmez.
R=/newroot
if ! busybox grep -q '^canli:' $R/etc/passwd; then
  echo 'canli:x:1000:1000:atasOS Canlı:/home/canli:/bin/bash' >> $R/etc/passwd
  echo 'canli::20000:0:99999:7:::' >> $R/etc/shadow
  echo 'canli:x:1000:' >> $R/etc/group
  [ -f $R/etc/gshadow ] && echo 'canli:!::' >> $R/etc/gshadow
  for g in audio video input render systemd-journal; do
    busybox sed -i -E "s/^($g:[^:]*:[0-9]+:.+)$/\1,canli/; s/^($g:[^:]*:[0-9]+:)$/\1canli/" $R/etc/group
  done
  busybox mkdir -p $R/home/canli
  busybox cp -a $R/etc/skel/. $R/home/canli/
  busybox mkdir -p $R/home/canli/.config $R/home/canli/Masaüstü
  busybox printf '[Daemon]\nAutolock=false\nLockOnResume=false\n' > $R/home/canli/.config/kscreenlockerrc
  if [ -f $R/usr/share/applications/calamares.desktop ]; then
    busybox sed 's|^Name=.*|Name=atasOS Kur|; s|^Name\[tr_TR\]=.*|Name[tr_TR]=atasOS Kur|' $R/usr/share/applications/calamares.desktop > $R/home/canli/Masaüstü/atasos-kurulum.desktop
    busybox chmod 755 $R/home/canli/Masaüstü/atasos-kurulum.desktop
  fi
  busybox chown -R 1000:1000 $R/home/canli
  busybox chmod 700 $R/home/canli
  log "canli kullanici olusturuldu (bellekte)"
fi
if [ "${ISOMOD:-0}" = 1 ]; then
  busybox mkdir -p /newroot/run/live/host
  busybox mount --move /mnt/host /newroot/run/live/host 2>/dev/null
  # dahili diskin bir bolumu bagliyken kurulum guvenli degil -> bu modda kurulum programi yok
  busybox rm -f /newroot/home/canli/Masaüstü/atasos-kurulum.desktop /newroot/usr/share/applications/calamares.desktop
  for b in /newroot/usr/bin/atasos-kurulum /newroot/usr/bin/calamares; do
    printf '#!/bin/sh\necho "atasOS: ISO dosyasindan acildi; kurulum bu modda kapali. Kurmak icin ISO yu USB ye yazip oradan acin."\nexit 1\n' > $b
  done
  log "ISO dosyasindan acildi ($MED): kurulum kapali"
fi
log "systemd'ye geciliyor"
exec busybox switch_root /newroot /sbin/init
INIT
chmod 755 $IR/init
(cd $IR && find . | cpio -o -H newc -R 0:0 --quiet | gzip -9 > $O/agac/boot/initramfs.img) || { echo "HATA: initramfs"; exit 1; }
cp "$VMZ" $O/agac/boot/vmlinuz
echo "  initramfs: $(stat -c%s $O/agac/boot/initramfs.img) bayt, vmlinuz: $(stat -c%s $O/agac/boot/vmlinuz) bayt"
# canli ISO'nun GRUB'u da atasOS temasiyla (yazi tipleri tek tek: GRUB joker (*) acmaz)
mkdir -p $O/agac/boot/grub/themes; cp -r $K/usr/share/grub/themes/atasos $O/agac/boot/grub/themes/
cat > $O/agac/boot/grub/grub.cfg <<GCFG
set default=0
set timeout=10
insmod all_video
insmod gfxterm
insmod png
set gfxmode=auto
if loadfont unicode ; then terminal_output gfxterm ; fi
loadfont /boot/grub/themes/atasos/dejavu-16.pf2
loadfont /boot/grub/themes/atasos/dejavu-24.pf2
loadfont /boot/grub/themes/atasos/dejavu-bold-24.pf2
loadfont /boot/grub/themes/atasos/dejavu-bold-32.pf2
set theme=/boot/grub/themes/atasos/theme.txt
menuentry "atasOS v$SUR Canli" {
    set gfxpayload=keep
    linux /boot/vmlinuz quiet loglevel=3
    initrd /boot/initramfs.img
}
menuentry "atasOS v$SUR Canli (nomodeset - ekran gelmezse)" {
    linux /boot/vmlinuz nomodeset loglevel=4
    initrd /boot/initramfs.img
}
menuentry "atasOS v$SUR Canli (ayrintili / hata ayiklama)" {
    set gfxpayload=keep
    linux /boot/vmlinuz loglevel=7 console=tty0 console=ttyS0,115200
    initrd /boot/initramfs.img
}
GCFG
# 4 GB'tan buyuk squashfs icin (finalize5.sh): grub-mkrescue'nun xorriso cagrisina -iso-level 3 ekle
cat > $O/xorriso-sarmal.sh <<'W'
#!/bin/bash
args=()
for a in "$@"; do args+=("$a"); [ "$a" = "mkisofs" ] && args+=("-iso-level" "3" "-J" "-joliet-long"); done
exec /usr/bin/xorriso "${args[@]}"
W
chmod 755 $O/xorriso-sarmal.sh

echo
echo "########## 5/8  SQUASHFS (zstd 15 - uzun surer) ##########"
mount --bind /dev $A/dev; mount --bind /dev/pts $A/dev/pts; mount -t proc proc $A/proc; mount -t sysfs sysfs $A/sys
mount --bind "$K" $A/mnt/iso-kaynak; mount --bind "$O" $A/mnt/iso-cikti
mount -t tmpfs -o size=4G tmpfs $A/tmp   # p5 salt-okunur; grub-mkrescue /tmp'ye yazar
cr(){ chroot $A /usr/bin/env -i HOME=/root TERM=${TERM:-dumb} LC_ALL=C PATH=/usr/bin:/usr/sbin:/bin:/sbin "$@"; }
B=$(date +%s)
cr mksquashfs /mnt/iso-kaynak /mnt/iso-cikti/agac/live/filesystem.squashfs -comp zstd -Xcompression-level 15 -noappend \
   -wildcards -e "${HARIC[@]}" || { echo "HATA: mksquashfs"; exit 1; }
echo "  squashfs: $(( $(stat -c%s $O/agac/live/filesystem.squashfs) / 1024 / 1024 )) MB, $(( ($(date +%s)-B) / 60 )) dk"
# v41: WINDOWS'TAN USB'SIZ KURULUM (windows/ klasoru): GRUB EFI (ATASOS bolumunu isaret dosyasiyla bulur), isaret
# (boyut + sha256), hazirlik/geri alma betikleri (UTF-8 BOM + CRLF: Windows PowerShell 5.1 Turkce harfleri ancak boyle okur).
WO=$O/agac/windows; rm -rf $WO; mkdir -p $WO
SQB=$(stat -c%s $O/agac/live/filesystem.squashfs); SQH=$(sha256sum $O/agac/live/filesystem.squashfs | cut -d' ' -f1)
[ $SQB -lt 4000000000 ] || { echo "HATA: squashfs FAT32'nin 4 GB dosya sinirini asiyor ($SQB): Windows yolu calismaz"; exit 1; }
printf 'atasos-kurulum v%s %s %s\r\n' "$SUR" "$SQB" "$SQH" > $WO/atasos-kurulum.isaret
cat > $O/kurulum-grub.cfg <<GCFG
insmod part_gpt
insmod part_msdos
insmod fat
# yalniz UEFI ekran suruculeri: all_video QEMU'da bochs surucusunu acip ekrani bozuyordu (gfxterm "glyphs too large")
insmod efi_gop
insmod efi_uga
insmod gfxterm
insmod png
# standalone GRUB'da root bastan (memdisk): arama AYRI degiskene, bulunamazsa bos kalir
search --no-floppy --file --set=atasos /atasos-kurulum.isaret
if [ -z "\$atasos" ]; then
    echo "atasOS: ATASOS bolumu bulunamadi (FAT32, icinde atasos-kurulum.isaret)."
    echo "Windows'ta atasos-windows-hazirla calistirildi mi? 15 sn sonra Windows'a donuluyor."
    sleep 15
    exit
fi
set root=\$atasos
set default=0
set timeout=10
set gfxmode=auto
if loadfont (\$root)/boot/grub/themes/atasos/dejavu-16.pf2 ; then
    loadfont (\$root)/boot/grub/themes/atasos/dejavu-24.pf2
    loadfont (\$root)/boot/grub/themes/atasos/dejavu-bold-24.pf2
    loadfont (\$root)/boot/grub/themes/atasos/dejavu-bold-32.pf2
    terminal_output gfxterm
    set theme=(\$root)/boot/grub/themes/atasos/theme.txt
fi
menuentry "atasOS v$SUR Kurulum (RAM'e kopyalanir)" {
    set gfxpayload=keep
    linux (\$root)/boot/vmlinuz quiet loglevel=3 atasos.ram=1
    initrd (\$root)/boot/initramfs.img
}
menuentry "atasOS v$SUR Kurulum (nomodeset - ekran gelmezse)" {
    linux (\$root)/boot/vmlinuz nomodeset loglevel=4 atasos.ram=1
    initrd (\$root)/boot/initramfs.img
}
menuentry "Windows'a don" {
    exit
}
GCFG
cr grub-mkstandalone -O x86_64-efi --locales= --themes= --fonts= -o /mnt/iso-cikti/agac/windows/atasos-kurulum.efi \
    "boot/grub/grub.cfg=/mnt/iso-cikti/kurulum-grub.cfg" > $O/kurulum-efi.log 2>&1 || { echo "HATA: grub-mkstandalone ($O/kurulum-efi.log)"; exit 1; }
crlf(){ { printf '\xef\xbb\xbf'; sed 's/\r$//; s/$/\r/' "$1"; } > "$2"; }
for f in atasos-windows-hazirla.ps1 atasos-windows-geri-al.ps1 OKUBENI.txt; do crlf $WD/$f $WO/$f; done
for b in hazirla geri-al; do
    printf '@echo off\r\nrem atasOS: %s betigini YONETICI olarak calistirir\r\npowershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process powershell -Verb RunAs -ArgumentList \x27-NoProfile\x27,\x27-ExecutionPolicy\x27,\x27Bypass\x27,\x27-File\x27,\x27%%~dp0atasos-windows-%s.ps1\x27"\r\n' "$b" "$b" > $WO/atasos-windows-$b.cmd
done
echo "  windows/: $(ls $WO | tr '\n' ' ')(EFI $(stat -c%s $WO/atasos-kurulum.efi) bayt)"

echo
echo "########## 6/8  DOGRULAMA (squashfs icerigi) ##########"
cr unsquashfs -l /mnt/iso-cikti/agac/live/filesystem.squashfs > $O/icerik.txt 2>/dev/null
H=0
for y in etc/sudoers.d/40-live-calamares etc/polkit-1/rules.d/49-atasos-live.rules usr/lib/atasos/kurulum-temizle.sh usr/bin/atasos-kurulum usr/bin/calamares \
         etc/calamares/settings.conf etc/systemd/system/multi-user.target.wants/atasos-live-medium.service boot/vmlinuz-$KVER usr/lib/modules/$KVER usr/bin/plasmashell usr/bin/mksquashfs \
         usr/share/icons/hicolor/256x256/apps/atasos.png usr/share/icons/hicolor/scalable/apps/atasos.svg etc/calamares/branding/atasos/show.qml \
         usr/share/sddm/themes/atasOS/Main.qml usr/share/sddm/themes/atasOS/logo.png etc/sddm.conf.d/30-atasos-klavye.conf \
         etc/xdg/plasma-workspace/env/atasos-hidpi.sh etc/atasos/olcek \
         usr/share/wallpapers/atasOS/contents/images/1920x1080.jpg usr/share/grub/themes/atasos/theme.txt usr/share/grub/themes/atasos/dejavu-24.pf2 \
         usr/share/sddm/themes/atasOS/background.jpg etc/xdg/kdeglobals etc/xdg/plasmarc etc/X11/xorg.conf.d/30-atasos-dokunmatik.conf; do
    grep -qE "^squashfs-root/$y$" $O/icerik.txt && printf '  var : /%s\n' "$y" || { printf '  YOK : /%s <<<\n' "$y"; H=1; }
done
for y in 'etc/NetworkManager/system-connections/' 'etc/ssh/ssh_host_' 'home/canli/.mozilla' 'home/eren/' 'home/oyun/' 'root/.' 'sources/' 'plasma-workspace/env/atasos-olcek' 'home-kurulu'; do
    c=$(grep -cF "squashfs-root/$y" $O/icerik.txt); printf '  temiz (%s): %s\n' "$y" "$([ "$c" -eq 0 ] && echo evet || { H=1; echo "HAYIR, $c girdi <<<"; })"
done
c=$(grep -c '/\.ssh/' $O/icerik.txt); printf '  temiz (herhangi bir .ssh/): %s\n' "$([ "$c" -eq 0 ] && echo evet || { H=1; echo "HAYIR, $c girdi <<<"; })"
grep -qE '^\s*initialPartitioningChoice:\s*none' $K/etc/calamares/modules/partition.conf && grep -qE '^\s*prompt-install:\s*true' $K/etc/calamares/settings.conf \
    && echo "  disk guvenligi: on-secim yok + son onay var" || { echo "  disk guvenligi: AYAR TUTMADI <<<"; H=1; }
grep -q '^ColorScheme=AtasOS' $K/etc/xdg/kdeglobals && grep -q '^LookAndFeelPackage=org.atasos.masaustu' $K/etc/xdg/kdeglobals && grep -q '^BackgroundNormal=24,31,43' $K/etc/xdg/kdeglobals && grep -q '^name=atasos' $K/etc/xdg/plasmarc && grep -q '^Theme=org.atasos.masaustu' $K/etc/xdg/ksplashrc && [ ! -e $K/etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc ] && [ -f $K/usr/share/plasma/look-and-feel/org.atasos.masaustu/contents/layouts/org.kde.plasma.desktop-layout.js ] && echo "  masaustu: atasOS gorunumu varsayilan (renkler, tema, acilis ekrani, ortada yuzen panel)" || { echo "  atasOS masaustu varsayilani YOK <<<"; H=1; }
grep -q '^SessionDir=/usr/share/atasos/wayland-oturum-yok' $K/etc/sddm.conf.d/30-atasos-klavye.conf && echo "  giris ekrani: Wayland gizli, yalniz X11" || { echo "  Wayland gizleme YOK <<<"; H=1; }
grep -q 'x11Secildi' $K/usr/share/sddm/themes/atasOS/Main.qml && echo "  giris temasi: guncel (X11 varsayilan)" || { echo "  giris temasi eski <<<"; H=1; }
[ -f $O/agac/boot/grub/themes/atasos/theme.txt ] && echo "  ISO GRUB temasi: var" || { echo "  ISO GRUB temasi YOK <<<"; H=1; }
case "$KVER" in *atas[6-9]*) echo "  cekirdek: $KVER (AMD/NVIDIA)";; *) echo "  cekirdek $KVER: atas6 degil (AMD/NVIDIA yok) <<<"; H=1;; esac
grep -q 'InputPanel' $K/usr/share/sddm/themes/atasOS/Main.qml && echo "  SDDM temasi: ekran klavyesi var" || { echo "  SDDM temasi eski (atasos-56 calismamis) <<<"; H=1; }
grep -q 'rm -rf /etc/calamares' $K/usr/lib/atasos/kurulum-temizle.sh && echo "  kurulum-temizle: Calamares'i kaldiriyor" || { echo "  kurulum-temizle: Calamares kaldirma YOK <<<"; H=1; }
[ -z "$(find $K/usr/share/applications -maxdepth 1 -name '*.yedek-*')" ] && echo "  menu: .yedek dosyasi yok" || { echo "  menu: .yedek dosyasi var <<<"; H=1; }
grep -q '^Icon\[' $K/usr/share/applications/calamares.desktop && { echo "  calamares.desktop: Icon[xx] satiri kaldi <<<"; H=1; } || echo "  calamares.desktop: yalniz Icon=atasos"
grep -q '^sudoersGroup: wheel' $K/etc/calamares/modules/users.conf && echo "  sudo: kurulan kullanici (wheel) sudo kullanabilir" || { echo "  sudoersGroup YOK <<<"; H=1; }
[ -x $K/usr/bin/grub-mount ] && [ -x $K/usr/bin/os-prober ] && echo "  os-prober + grub-mount var" || { echo "  os-prober/grub-mount YOK <<<"; H=1; }
[ -x $K/usr/lib/os-probes/mounted/efi/20microsoft ] && [ -x $K/usr/lib/os-probes/mounted/efi/10elilo ] \
    && echo "  os-prober: UEFI alt denetimleri var (Windows GRUB menusune eklenir)" || { echo "  os-prober efi/20microsoft YOK <<<"; H=1; }
grep -qx 'export LC_ALL=C' $K/usr/bin/os-prober && grep -qx 'export LC_ALL=C' $K/usr/sbin/grub-mkconfig && grep -q 'kokaygit=' $K/usr/bin/os-prober \
    && echo "  os-prober/grub-mkconfig: Turkce + /dev/root yamalari var" || { echo "  os-prober/grub-mkconfig yamalari YOK <<<"; H=1; }
grep -qE '^[@#]includedir[[:space:]]+/etc/sudoers\.d' $K/etc/sudoers && echo "  sudoers: @includedir var" || { echo "  sudoers: @includedir YOK <<<"; H=1; }
# v34: bos sifre engeli + otomatik giris (displaymanager, shellprocess'ten hemen sonra)
grep -q '^allowWeakPasswords: false' $K/etc/calamares/modules/users.conf && grep -qE '^ +minLength: [1-9]' $K/etc/calamares/modules/users.conf \
    && ! grep -qE '^ +nonempty:' $K/etc/calamares/modules/users.conf \
    && echo "  users.conf: bos sifre engelli" || { echo "  bos sifre engeli YOK <<<"; H=1; }
grep -A1 -E '^\s*-\s*shellprocess\s*$' $K/etc/calamares/settings.conf | grep -qE '^\s*-\s*displaymanager\s*$' \
    && grep -q '^ *- sddm' $K/etc/calamares/modules/displaymanager.conf && [ -f $K/usr/share/xsessions/plasmax11.desktop ] \
    && echo "  otomatik giris: displaymanager adimi (sddm, plasmax11)" || { echo "  otomatik giris ayari YOK <<<"; H=1; }
# v33: Flatpak (atasos-65)
for y in usr/bin/flatpak usr/bin/bwrap usr/bin/xdg-dbus-proxy usr/bin/gpg usr/bin/ostree var/lib/flatpak/repo/config \
         etc/xdg/plasma-workspace/env/atasos-flatpak.sh etc/profile.d/flatpak.sh usr/share/polkit-1/rules.d/org.freedesktop.Flatpak.rules; do
    grep -qE "^squashfs-root/$y$" $O/icerik.txt && printf '  var : /%s\n' "$y" || { printf '  YOK : /%s <<<\n' "$y"; H=1; }
done
grep -q '^flatpak:' $K/etc/passwd && echo "  flatpak sistem kullanicisi var" || { echo "  flatpak kullanicisi YOK <<<"; H=1; }
grep -q 'flathub' $K/var/lib/flatpak/repo/config && echo "  Flathub deposu tanimli" || { echo "  Flathub deposu YOK <<<"; H=1; }
c=$(grep -cE '^squashfs-root/var/lib/flatpak/(app|runtime)/[^/]+$' $O/icerik.txt)
[ "$c" -eq 0 ] && echo "  flatpak: ISO'da kurulu uygulama/runtime yok (temiz)" || { echo "  flatpak: $c uygulama/runtime ISO'ya girdi (Steam vb. kurulmus) <<<"; H=1; }
# v35
grep -qE '^\s*installEFIFallback:\s*false' $K/etc/calamares/modules/bootloader.conf && grep -q 'EFI/BOOT/BOOTX64.EFI' $K/usr/lib/atasos/kurulum-temizle.sh \
    && echo "  EFI yedegi: Calamares yazmiyor, kurulum-temizle yalniz yoksa yaziyor" || { echo "  EFI yedegi ayari YOK <<<"; H=1; }
grep -q '^GRUB_DISABLE_LINUX_PARTUUID=false' $K/etc/default/grub && grep -q 'GRUB_DISABLE_LINUX_PARTUUID' $K/etc/grub.d/10_linux \
    && echo "  GRUB: root=PARTUUID" || { echo "  GRUB PARTUUID ayari YOK <<<"; H=1; }
grep -q '^squashfs-root/tcl-backup' $O/icerik.txt && { echo "  /tcl-backup ISO'ya girdi <<<"; H=1; } || echo "  /tcl-backup: yok"
# v36: yamali Calamares
{ strings -a -el $K/usr/lib64/libcalamaresui.so.3.3.14 | grep -c atasosEraseDisk >/dev/null; } && { strings -a -el $K/usr/lib64/calamares/modules/partition/libcalamares_viewmodule_partition.so | grep -c atasosEraseDisk >/dev/null; } \
    && echo "  Calamares: atasOS yamasi var (hizalama, cubuk alt siniri, Diski sil uyarisi)" || { echo "  Calamares yamasi YOK <<<"; H=1; }
grep -qE '^enableLuksAutomatedPartitioning: false$' $K/etc/calamares/modules/partition.conf \
    && [ "$(grep -cE '^\s*enableLuksAutomatedPartitioning:' $K/etc/calamares/modules/partition.conf)" = 1 ] \
    && echo "  sifreleme kutusu: kapali (otomatik + elle bolumleme)" || { echo "  sifreleme ayari YOK <<<"; H=1; }
grep -q '^squashfs-root/tmp/cal' $O/icerik.txt && { echo "  derleme dosyalari ISO'ya girdi <<<"; H=1; } || echo "  derleme dosyalari: yok"
grep -q '^ATSPKG_VERSION="0.3.0"' $K/usr/bin/atspkg && grep -q dizin_dogrula $K/usr/bin/atspkg && ! grep -qE 'curl -fskL|wget --no-check-certificate|_create_unverified_context' $K/usr/bin/atspkg \
    && cmp -s $K/usr/share/atspkg/depo-anahtari.gpg $KN/depo-anahtari.gpg && grep -q '^version = 0.3.0' $K/var/lib/atspkg/db/atspkg/PKGINFO \
    && echo "  atspkg 0.3.0: imzali dizin + TLS dogrulama + depo anahtari" || { echo "  atspkg 0.3.0 / depo anahtari YOK <<<"; H=1; }
[ -x $K/etc/grub.d/31_atasos_menu_suresi ] && grep -q '^GRUB_TIMEOUT=3' $K/etc/default/grub && echo "  GRUB menu suresi betigi var" || { echo "  GRUB menu suresi YOK <<<"; H=1; }
grep -qE '^squashfs-root/var/lib/atspkg/index' $O/icerik.txt && { echo "  eski paket dizini ISO'ya girdi <<<"; H=1; } || true
for y in usr/bin/atasos-firefox-guncelle usr/share/polkit-1/actions/org.atasos.firefox-guncelle.policy usr/share/applications/atasos-firefox-guncelle.desktop etc/firefox/policies/policies.json; do
    grep -qE "^squashfs-root/$y$" $O/icerik.txt && printf '  var : /%s\n' "$y" || { printf '  YOK : /%s <<<\n' "$y"; H=1; }
done
grep -q '14F26682D0916CDD81E37B6D61B7B526D98F0353' $K/usr/bin/atasos-firefox-guncelle && bash -n $K/usr/bin/atasos-firefox-guncelle \
    && echo "  Firefox guncelleyici: imza denetimi var, sozdizimi tamam" || { echo "  Firefox guncelleyici bozuk <<<"; H=1; }
# v37: paketler, portal, kullanici klasorleri, HiDPI, Claude Desktop yok
for p in "${ISO_PAKETLER[@]}"; do
    ad=${p%-*}; ad=${ad%-*}; sr=${p#$ad-}; sr=${sr%-*}
    grep -q "^version = $sr$" $K/var/lib/atspkg/db/$ad/PKGINFO 2>/dev/null && printf '  atspkg kayitli: %s %s\n' "$ad" "$sr" || { echo "  atspkg kaydi YOK: $ad $sr <<<"; H=1; }
done
for y in usr/libexec/xdg-desktop-portal usr/libexec/xdg-desktop-portal-kde usr/share/xdg-desktop-portal/portals/kde.portal \
         usr/lib/systemd/user/xdg-desktop-portal.service usr/share/dbus-1/services/org.freedesktop.portal.Desktop.service \
         usr/lib/libnss3.so usr/lib/libsoftokn3.chk usr/lib/libnspr4.so usr/lib/libsqlite3.so.0 usr/bin/sqlite3 usr/lib/libcups.so.2 usr/bin/xdg-open \
         usr/bin/atasos-guncelle usr/bin/fastfetch usr/bin/atasos-hosgeldin usr/bin/atasos-hosgeldin-pencere etc/xdg/autostart/atasos-hosgeldin.desktop usr/share/plasma/plasmoids/org.atasos.baslat/contents/ui/main.qml usr/share/applications/atasos-guncelle.desktop usr/share/polkit-1/actions/org.atasos.guncelle.policy \
         etc/skel/.config/user-dirs.dirs etc/skel/İndirilenler etc/skel/Resimler; do
    grep -qE "^squashfs-root/$y$" $O/icerik.txt && printf '  var : /%s\n' "$y" || { printf '  YOK : /%s <<<\n' "$y"; H=1; }
done
grep -q '^OpenSSL 3\.5\.9' <<< "$V_OSSL" && grep -q '^curl 8\.23\.0' <<< "$V_CURL" && grep -q '1\.9\.17p2' <<< "$V_SUDO" \
    && echo "  surumler: OpenSSL 3.5.9, curl 8.23.0, sudo 1.9.17p2" || { echo "  surumler beklenen degil ($V_OSSL | $V_CURL | $V_SUDO) <<<"; H=1; }
grep -q '^XDG_PICTURES_DIR="\$HOME/Resimler"$' $K/etc/skel/.config/user-dirs.dirs && echo "  kullanici klasorleri: Turkce (skel)" || { echo "  user-dirs.dirs YOK <<<"; H=1; }
grep -q '^    export GDK_DPI_SCALE=0.5$' $K/etc/xdg/plasma-workspace/env/atasos-hidpi.sh && grep -q 'STEAM_FORCE_DESKTOPUI_SCALING=2' $K/etc/xdg/plasma-workspace/env/atasos-hidpi.sh \
    && echo "  HiDPI: Xft.dpi 192 + GDK_DPI_SCALE=0.5 + Steam" || { echo "  HiDPI duzeltmesi YOK <<<"; H=1; }
for y in 'usr/lib/claude-desktop' 'usr/bin/claude-desktop' 'var/lib/atspkg/index' 'var/cache/atspkg/'; do
    c=$(grep -cF "squashfs-root/$y" $O/icerik.txt); printf '  temiz (%s): %s\n' "$y" "$([ "$c" -eq 0 ] && echo evet || { H=1; echo "HAYIR, $c girdi <<<"; })"
done
grep -qE '^(eren|oyun):' $K/etc/passwd && { echo "  eren/oyun hesabi ISO'da <<<"; H=1; } || echo "  hesaplar: eren/oyun yok"
oz=$(grep -rlE '^[^:]+:\$(y|gy|6|5|2[aby]|1)\$' $K/etc 2>/dev/null | sed "s|^$K||")
[ -z "$oz" ] && echo "  parola ozeti: /etc altinda HICBIR dosyada yok" || { echo "  /etc altinda PAROLA OZETI var <<<"; echo "$oz" | sed 's/^/      /'; H=1; }
for y in etc/shadow- etc/gshadow- etc/passwd- etc/group-; do grep -qE "^squashfs-root/$y$" $O/icerik.txt && { echo "  /$y ISO'da <<<"; H=1; }; done
grep -qs -- '--autologin eren' $K/etc/systemd/system/getty@tty1.service.d/autologin.conf && { echo "  tty1 hala eren <<<"; H=1; } || true
grep -q 'getty@tty1.service.d/autologin.conf' $K/usr/lib/atasos/kurulum-temizle.sh && echo "  kurulum-temizle: tty1 otomatik girisini kaldiriyor" || { echo "  kurulum-temizle tty1 YOK <<<"; H=1; }
c=$(awk -F: '$3>=1000 && $3<60000' $K/etc/passwd | wc -l); [ "$c" = 0 ] && echo "  ISO'da kullanici hesabi yok" || { echo "  ISO'da $c kullanici hesabi var <<<"; H=1; }
grep -q '^home/' <(sed 's|^squashfs-root/||' $O/icerik.txt | grep -E '^home/[^/]+$') && { echo "  /home altinda dizin var <<<"; H=1; } || echo "  /home bos"
grep -qh '^User=canli$' $K/etc/sddm.conf.d/*.conf && grep -q "canli:x:1000:1000:atasOS Canlı" $O/initramfs/init \
    && echo "  canli kullanici: acilista bellekte (uid 1000), otomatik giris" || { echo "  canli kullanici ayari YOK <<<"; H=1; }
grep -q 'org.atasos.guncelle.run' $K/etc/polkit-1/rules.d/49-atasos-live.rules && echo "  canlida Sistemi Guncelle parolasiz" || { echo "  canli guncelleme kurali YOK <<<"; H=1; }
grep -q 'org.freedesktop.NetworkManager.") == 0 && subject.user == "canli"' $K/etc/polkit-1/rules.d/49-atasos-live.rules \
    && echo "  canlida WiFi/ag yonetimi parolasiz" || { echo "  canli ag kurali YOK <<<"; H=1; }
grep -q 'userdel' $K/usr/lib/atasos/kurulum-temizle.sh && { echo "  kurulum-temizle KULLANICI SILIYOR <<<"; H=1; } || echo "  kurulum-temizle: hicbir kullanici silinmez (kurulumda secilen hesap korunur)"
# v39
for y in usr/libexec/upowerd usr/bin/upower usr/share/dbus-1/system-services/org.freedesktop.UPower.service usr/lib/systemd/system/upower.service \
         usr/lib/sysctl.d/60-atasos-sysrq.conf boot/config-$KVER usr/lib/modules/$KVER/modules.dep; do
    grep -qE "^squashfs-root/$y$" $O/icerik.txt && printf '  var : /%s\n' "$y" || { printf '  YOK : /%s <<<\n' "$y"; H=1; }
done
c=$(grep -cE '^squashfs-root/boot/vmlinuz-' $O/icerik.txt); m=$(grep -cE '^squashfs-root/usr/lib/modules/[^/]+$' $O/icerik.txt)
[ "$c" = 1 ] && [ "$m" = 1 ] && echo "  cekirdek: ISO'da yalniz $KVER (vmlinuz + moduller)" || { echo "  ISO'da $c vmlinuz / $m modul dizini <<<"; H=1; }
# v40
[ "$(readlink $K/usr/lib/libQt6Core.so.6)" = libQt6Core.so.6.12.1 ] && echo "  Qt: 6.12.1" || { echo "  Qt 6.12.1 degil <<<"; H=1; }
for d in plasma-workspace:6.6.7 kwin-x11:6.6.7 kio:6.32.0 kate:26.08.3 libsecret:0.21.8.2 xdg-desktop-portal-kde:6.6.7 spectacle:6.6.7 opencv:4.14.0 highway:1.4.0 kquickimageeditor:0.7.0.1; do
    grep -qx "version = ${d#*:}" $K/var/lib/atspkg/db/${d%%:*}/PKGINFO 2>/dev/null && echo "  atspkg: ${d%%:*} ${d#*:}" || { echo "  atspkg: ${d%%:*} ${d#*:} YOK <<<"; H=1; }; done
for d in sassc pycairo; do [ -d $K/var/lib/atspkg/db/$d ] && { echo "  derleme araci ISO'da: $d <<<"; H=1; }; done
c=$(grep -cE '\.so\.(6\.8\.1|6\.13\.0|6\.3\.4|24\.12\.3)$' $O/icerik.txt); [ "$c" = 0 ] && echo "  eski yigin kutuphanesi kalmadi" || { echo "  eski yigin kutuphanesi kaldi: $c <<<"; grep -E '\.so\.(6\.8\.1|6\.13\.0|6\.3\.4|24\.12\.3)$' $O/icerik.txt | head -5; H=1; }
for y in usr/bin/spectacle usr/share/applications/org.kde.spectacle.desktop usr/bin/kwin_x11 usr/bin/startplasma-x11 usr/plugins/printsupport/libcupsprintersupport.so usr/plugins/multimedia/libffmpegmediaplugin.so usr/plugins/platformthemes/KDEPlasmaPlatformTheme6.so usr/lib64/libsecret-1.so.0; do
    grep -qE "^squashfs-root/$y$" $O/icerik.txt && printf '  var : /%s\n' "$y" || { printf '  YOK : /%s <<<\n' "$y"; H=1; }; done
grep -q '^export QT_QPA_PLATFORMTHEME=kde' $K/usr/bin/atasos-kurulum && echo "  kurulum penceresi: KDE temasi" || { echo "  kurulum baslaticisinda tema YOK <<<"; H=1; }
# v41: Windows'tan USB'siz kurulum: windows/ klasoru, isaret (boyut + sha256), GRUB EFI, initramfs RAM kipi, servis
for f in atasos-kurulum.efi atasos-kurulum.isaret atasos-windows-hazirla.ps1 atasos-windows-hazirla.cmd atasos-windows-geri-al.ps1 atasos-windows-geri-al.cmd OKUBENI.txt; do
    [ -s $O/agac/windows/$f ] || { echo "  windows/$f YOK <<<"; H=1; }
done
[ "$(tr -d '\r' < $O/agac/windows/atasos-kurulum.isaret)" = "atasos-kurulum v$SUR $(stat -c%s $O/agac/live/filesystem.squashfs) $(sha256sum $O/agac/live/filesystem.squashfs | cut -d' ' -f1)" ] \
    && echo "  windows/atasos-kurulum.isaret: squashfs boyutu + sha256 tutuyor" || { echo "  windows/atasos-kurulum.isaret squashfs ile tutmuyor <<<"; H=1; }
file $O/agac/windows/atasos-kurulum.efi | grep -q 'PE32+ executable for EFI (application), x86-64' && grep -q 'atasos.ram=1' $O/kurulum-grub.cfg \
    && grep -q 'search --no-floppy --file --set=atasos /atasos-kurulum.isaret' $O/kurulum-grub.cfg \
    && echo "  windows/atasos-kurulum.efi: x86-64 EFI, ATASOS bolumunu isaretle bulur, atasos.ram=1" || { echo "  windows/atasos-kurulum.efi sorunlu <<<"; H=1; }
grep -q 'atasos\\.ram=1' $O/initramfs/init && grep -q 'busybox sha256sum /mnt/medium/live/filesystem.squashfs' $O/initramfs/init && grep -q ': > /newroot/run/live/ram' $O/initramfs/init \
    && echo "  initramfs: RAM kipi (ATASOS bolumu -> RAM, sha256, bolum ayrilir)" || { echo "  initramfs RAM kipi YOK <<<"; H=1; }
grep -q 'ISO DOSYASI + RAM KIPI' $O/initramfs/init && grep -q 'MED="ram:$MED"; ISOMOD=0; RAMMOD=1' $O/initramfs/init \
    && echo "  initramfs: ISO dosyasi + RAM kipi (Linux'tan USB'siz kurulum, atasos-122)" || { echo "  initramfs ISO + RAM kipi YOK <<<"; H=1; }
grep -q 'if \[ -e /run/live/ram \]; then exec mount --bind /run/live/medium /mnt/isomedium' $K/etc/systemd/system/atasos-live-medium.service \
    && echo "  canli ortam servisi: RAM kipi var" || { echo "  canli ortam servisinde RAM kipi YOK <<<"; H=1; }
grep -qx 'GRUB_CMDLINE_LINUX_DEFAULT="quiet loglevel=3 rw"' $K/etc/default/grub && echo "  kurulan sistem: kok 'rw' (GRUB)" || { echo "  GRUB 'rw' YOK <<<"; H=1; }
grep -qx upower $K/usr/share/atasos-guncelleme/temel.list && echo "  temel.list: upower var (guncelleyici 1.16)" || { echo "  temel.list'te upower YOK <<<"; H=1; }
[ "$(printf '%s\n%s\n' "$FFY" 157 | sort -V | head -1)" = 157 ] && echo "  Firefox: $FFY" || { echo "  Firefox eski: $FFY <<<"; H=1; }
grep -q 'nameserver' $K/etc/resolv.conf 2>/dev/null && ! [ -L $K/etc/resolv.conf ] && cmp -s $K/etc/resolv.conf /etc/resolv.conf && { echo "  ISO'ya Kubuntu'nun resolv.conf'u girdi <<<"; H=1; } || echo "  resolv.conf: ISO gorunumunun kendisi"
[ $H -eq 0 ] || { echo "  DURDU: squashfs dogrulamasi basarisiz. ISO uretilmedi (squashfs: $O/agac/live/)."; exit 1; }

echo
echo "########## 7/8  ISO (grub-mkrescue, BIOS + UEFI) ##########"
cr grub-mkrescue --xorriso=/mnt/iso-cikti/xorriso-sarmal.sh -o /mnt/iso-cikti/atasos-live-v$SUR.iso /mnt/iso-cikti/agac > $O/mkrescue.log 2>&1
S=$?; tail -4 $O/mkrescue.log | sed 's/^/  /'
[ $S -eq 0 ] && [ -s $O/atasos-live-v$SUR.iso ] || { echo "  HATA: grub-mkrescue (rc=$S, $O/mkrescue.log)"; exit 1; }
cr xorriso -indev /mnt/iso-cikti/atasos-live-v$SUR.iso -report_el_torito plain 2>/dev/null | grep -iE 'El Torito|platform' | head -6 | sed 's/^/  /' || true
mv $O/atasos-live-v$SUR.iso "$ISO"
echo "  etiket: $(blkid -o value -s LABEL "$ISO" 2>/dev/null)  (atasos-live-medium ISOIMAGE bekliyor)"
xorriso -indev "$ISO" -toc 2>&1 | grep -q 'ISO offers *:.*Joliet' && echo "  Joliet adlari var (Windows'ta windows/atasos-windows-hazirla.cmd vb. dogru adla gorunur)" \
    || { echo "  HATA: ISO'da Joliet yok (Windows dosya adlarini 8.3 bicimine cevirir)"; exit 1; }

echo
echo "########## 8/8  OZET ##########"
(cd "$I" && sha256sum "${ISO##*/}" > "${ISO##*/}.sha256")
echo "  ISO   : $ISO ($(( $(stat -c%s "$ISO") / 1024 / 1024 )) MB)"
echo "  sha256: $(cut -c1-16 "$ISO.sha256")..."
echo "  kayit : $LOG"
rm -rf "$O/initramfs"
echo "  Ara dosyalar $O ve overlay ust katmani $U icinde (silinebilir)."
echo "  Test: sanal NVMe (atasos-73) ya da USB. Kubuntu GRUB'una ISO girdisi eklenmedi (atasos-75 karari)."
echo "  Sonraki: sanal NVMe'de canli Plasma 6.6.7 oturumu + 'Diski sil' kurulumu; kurulu sistemde masaustu, Sistemi Guncelle, yazdirma."
