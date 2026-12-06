# atasOS rehberi

İndirmeden kuruluma, ilk açılıştan bilinen sorunlara kadar atasOS hakkında
bilinmesi gerekenler.

**İndir:** <https://archive.org/details/atasos-live>
(doğrudan bağlantı: [atasos-live-v42.iso](https://archive.org/download/atasos-live/atasos-live-v42.iso),
2,9 GB; önceki sürümler v41, v40, v39 ve v38 de aynı sayfada)

```
sha256  ce4142178ec0fb1692a46ed01691777c1ad23951cca16f988865327f86f32dba  atasos-live-v42.iso
```

## İçindekiler

1. [atasOS nedir](#1-atasos-nedir)
2. [Gereksinimler](#2-gereksinimler)
3. [İndirme ve doğrulama](#3-i̇ndirme-ve-doğrulama)
4. [USB belleğe yazma](#4-usb-belleğe-yazma)
   - [USB olmadan kurulum (Windows'tan ya da Linux'tan)](#4b-usb-olmadan-kurulum)
5. [Canlı oturumu açma](#5-canlı-oturumu-açma)
6. [Kurulum](#6-kurulum)
7. [İlk açılış](#7-i̇lk-açılış)
8. [Günlük kullanım ve ayarlar](#8-günlük-kullanım-ve-ayarlar)
9. [Paketler ve güncelleme](#9-paketler-ve-güncelleme)
10. [Bilinen sorunlar](#10-bilinen-sorunlar)
11. [Kaynak kod](#11-kaynak-kod)
12. [atasOS nasıl üretiliyor](#12-atasos-nasıl-üretiliyor)
13. [Sürüm geçmişi](#13-sürüm-geçmişi)

## 1. atasOS nedir

atasOS, sıfırdan derlenmiş bir Linux dağıtımıdır:

- **Temel:** Linux From Scratch (LFS) 12.3 ve BLFS; paket yöneticisi olan bir
  dağıtımın üstüne kurulmamıştır, her paket kaynağından derlenmiştir.
- **Masaüstü:** KDE Plasma 6.6 LTS (X11 oturumu; Qt 6.12, KDE Frameworks 6.32), atasOS renkleri ve teması, ortada yüzen alt panel, atasOS Başlat menüsü.
- **Çekirdek:** Linux 6.18.65-atas9 (6.18 LTS, kendi ayarlarıyla derlenmiş; v38 ve öncesinde 6.16.1-atas6).
- **Dil:** Türkçe arayüz, Türkçe Q klavye, saat dilimi İstanbul.
- **Kurulum:** Calamares kurulum programıyla canlı ISO'dan.
- **Uygulamalar:** Flatpak ve Flathub (Steam dahil).

Hem BIOS hem UEFI bilgisayarlarda açılır.

## 2. Gereksinimler

| | En az | Önerilen |
|---|---|---|
| İşlemci | 64 bit x86 (Intel / AMD) | |
| Bellek (RAM) | 1 GB (kurulum programının sınırı) | 4 GB ve üstü |
| Disk | 13 GB boş alan (kurulum programının sınırı) | 30 GB ve üstü |
| USB bellek | 4 GB | |

**Desteklenen donanım (çekirdek atas9; atas6'dan beri aynı sürücüler):**

- Ekran kartı: Intel (i915), AMD (amdgpu, radeon), NVIDIA (nouveau; NVIDIA'nın
  kendi sürücüsü yok). Sanal makineler: QEMU/KVM (virtio, bochs, qxl),
  VirtualBox, VMware.
- Kablosuz ağ: Intel (iwlwifi), MediaTek (mt7921/mt7925), Realtek (rtw88/rtw89,
  rtl8xxxu). Bluetooth.
- Disk: NVMe, SATA, USB (UAS dahil).
- Ses: HDMI ses ve standart HD Audio kartları. Kamera (UVC).

Gerçek donanımda yalnızca geliştiricinin dizüstü bilgisayarında denenmiştir;
kurulum testleri sanal makinede yapılmıştır. v42, geliştiricinin dizüstünde
(Huawei, Intel, 3000×2000) USB'siz, ISO dosyasından kurularak açıldı.

## 3. İndirme ve doğrulama

ISO'yu ve `.sha256` dosyasını aynı klasöre indirin:

```bash
wget https://archive.org/download/atasos-live/atasos-live-v42.iso
wget https://archive.org/download/atasos-live/atasos-live-v42.iso.sha256
sha256sum -c atasos-live-v42.iso.sha256
```

`atasos-live-v42.iso: OK` (Türkçe sistemlerde `TAMAM`) görmelisiniz. Başka bir
şey çıkarsa dosya bozuk inmiştir; yeniden indirin.

Windows'ta PowerShell ile:

```powershell
Get-FileHash .\atasos-live-v42.iso -Algorithm SHA256
```

Çıkan değer yukarıdaki sha256 ile aynı olmalı.

## 4. USB belleğe yazma

> **Dikkat:** USB bellekteki her şey silinir. Doğru aygıtı seçtiğinizden emin
> olun; yanlış aygıta yazmak o diskteki verileri yok eder. USB bellek en az
> 4 GB olmalı.

**Linux:** önce USB belleğin adını bulun (`lsblk`; `TRAN` sütununda `usb` yazan
disk). Sonra:

```bash
sudo dd if=atasos-live-v42.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

`/dev/sdX` yerine USB belleğin adını yazın (bölüm değil disk: `sdb1` değil
`sdb`).

atasOS kaynak deposunda bunu daha güvenli yapan bir betik var:
[`scripts/2026-11-rebuild/atasos-61-usb-yaz.sh`](../scripts/2026-11-rebuild/atasos-61-usb-yaz.sh).
Yalnızca USB diskleri kabul eder (NVMe diskleri listelemez), aygıt adını elle
yazdırır ve `evet` onayı ister; yazmadan önce ISO'nun sha256'sını, yazdıktan
sonra USB'den geri okuyarak yazılanı doğrular:

```bash
sudo bash atasos-61-usb-yaz.sh atasos-live-v42.iso
```

**Windows:** [Rufus](https://rufus.ie) ya da balenaEtcher kullanın. Rufus
sorarsa **DD kipi**ni seçin (ISO kipi değil).

## 4b. USB olmadan kurulum

USB girişi olmayan ya da USB'den açılmayan bilgisayarlar için (v42'den itibaren).
Sistem açılışta kendini RAM'e kopyalar ve kaynağı bırakır; kurulum programı diske
bu yüzden güvenle yazabilir. **En az 8 GB RAM** ve **UEFI** gerekir; Secure Boot
kapalı olmalı.

**Windows'tan:** ISO'yu Windows'ta indirin, çift tıklayıp açın ve içindeki
`windows\OKUBENI.txt` dosyasındaki adımları izleyin. Kısaca:

1. Disk Yönetimi'nde C:'yi küçültün; açılan alanda **4096 MB FAT32** bir bölüm
   açın, etiketi **ATASOS** olsun. Kalan alanı (en az 30 GB) **Ayrılmamış**
   bırakın.
2. ISO'daki `windows\atasos-windows-hazirla.cmd` dosyasını çalıştırın (yönetici
   izni ister). Betik UEFI, Secure Boot, BitLocker, RAM ve bölümü denetler, ne
   yapacağını yazıp `evet` bekler; dosyaları kopyalayıp sha256 ile doğrular ve
   açılış listesine **bir kerelik** "atasOS Kurulum" girdisi ekler. Windows'un
   kendi açılış girdisine dokunmaz.
3. Secure Boot'u kapatıp yeniden başlatın. Kurulumda **Bölümü başkasıyla
   değiştir** → **Boş Alan**'ı seçin.

Kurulumdan sonra `windows\atasos-windows-geri-al.cmd` ile "atasOS Kurulum"
girdisini kaldırabilir, ATASOS bölümünü Disk Yönetimi'nde silip C:'ye
ekleyebilirsiniz (Birimi Sil, sonra C: → Birimi Genişlet). BitLocker açıksa
kurtarma anahtarını önceden kaydedin; Windows'ta **Hızlı başlatma**yı kapatın.
(2026-12-06: gerçek bir UEFI Windows bilgisayarda baştan sona denendi; kurulan
sistemin menüsünde Windows görünüyor.)

**Linux'tan:** ISO dosyasını ext4 bir bölüme koyup mevcut GRUB'a bir girdi
ekleyin (`/etc/grub.d/40_custom` sonuna, ardından `sudo update-grub`):

```
menuentry "atasOS Kurulum (ISO dosyasindan, RAM)" {
    insmod part_gpt
    insmod ext2
    insmod loopback
    insmod iso9660
    search --no-floppy --fs-uuid --set=root <ISO'nun bölümünün UUID'si>
    loopback loop /atasos-live-v42.iso
    linux (loop)/boot/vmlinuz atasos.iso=/atasos-live-v42.iso atasos.ram=1
    initrd (loop)/boot/initramfs.img
}
```

`atasos.iso=` yolu, ISO'nun o bölümün kökünden itibaren yoludur. `atasos.ram=1`
olmadan sistem ISO'dan çalışır ama kurulum programı kapalı kalır.

## 5. Canlı oturumu açma

1. **Secure Boot'u kapatın.** atasOS ISO'su imzasızdır; Secure Boot açıkken
   bilgisayar onu başlatmaz. BIOS/UEFI ayarlarına (açılışta genellikle F2, F10,
   Del ya da Esc) girip Secure Boot'u **Disabled** yapın.
2. Bilgisayarı USB bellekten açın (açılış menüsü genellikle F12, F11, F8 ya da
   Esc ile gelir).
3. atasOS GRUB menüsünde ilk girdiyi seçin.
4. Masaüstü kendiliğinden açılır: canlı oturum parolasız **atasOS Canlı**
   kullanıcısıyla başlar. Bu kullanıcı yalnızca açılışta bellekte oluşturulur;
   ISO'da ve kurulan sistemde hazır bir hesap yoktur.
5. Ekranın ortasında **atasOS'a Hoş Geldin** penceresi açılır: kurulum,
   güncelleme, Flathub, Sistem Ayarları ve sistem bilgisi kısayolları.

Canlı oturumda yaptığınız değişiklikler bellekte tutulur; bilgisayarı
kapattığınızda kaybolur. Kurulum yapmadan atasOS'u bu şekilde deneyebilirsiniz.

Yüksek çözünürlüklü ekranlarda (170 dpi ve üstü, ör. 3000×2000 dizüstü ekranlar)
arayüz kendiliğinden %200 ölçeklenir.

## 6. Kurulum

> **Önce yedek alın.** Kurulum diske yazar. Diskte önemli veri varsa başka bir
> yere kopyalayın.

Masaüstündeki **atasOS Kur** simgesine çift tıklayın (ya da Hoş Geldin
penceresinde **atasOS'u bilgisayarına kur**). Kurulum programı sırayla şunları
sorar:

### 6.1 Hoş geldiniz

Dil seçimi (Türkçe hazır gelir) ve gereksinim denetimi: en az 13 GB boş disk ve
1 GB bellek yoksa kurulum ilerlemez.

### 6.2 Konum

Saat dilimi (Avrupa/İstanbul hazır gelir) ve dil/biçim ayarları.

### 6.3 Klavye

Klavye düzeni. Türkçe Q hazır gelir; F klavye kullanıyorsanız buradan seçin.
Alttaki kutuya yazarak deneyebilirsiniz.

### 6.4 Bölümler (disk)

atasOS'ta bu adımda **hiçbir seçenek önceden seçili gelmez**. Ne yapılacağını
siz seçmeden **İleri** düğmesi açılmaz. Bu bilinçli bir güvenlik önlemidir:
yanlışlıkla bir diskin tamamen silinmesini önler.

> **⚠️ Kurulumdan önce önemli dosyalarınızı başka bir diske ya da buluta
> yedekleyin.** "Diski sil", "Bölüm değiştir" ve "Yanına kur" diske yazar; yanlış
> disk ya da bölüm seçimi, elektrik kesilmesi veya bozuk bir dosya sistemi veri
> kaybına yol açabilir. Kurulum programı geri alma imkânı vermez.

Önce üstten **doğru diski** seçin: adına ve boyutuna bakın (örneğin
`/dev/nvme0n1`, 953,9 GiB). Bilgisayarda birden fazla disk ya da takılı bir USB
bellek varsa özellikle dikkat edin. Diskte başka işletim sistemleri (Windows,
başka bir Linux) varsa adlarıyla gösterilir. Sonra seçeneklerden birini seçin:

- **Diski sil:** seçili diskteki **her şey silinir** (diğer işletim sistemleri
  ve kişisel dosyalar dahil) ve atasOS diskin tamamına kurulur. Yalnızca boş bir
  diskte ya da verilerini gözden çıkardığınız bir diskte seçin.
  - v35'te son onay penceresi genel bir uyarıdır ("Bu değişiklikleri geri
    alamayacaksınız"); diskte başka sistem ya da veri olduğunu ayrıca
    hatırlatmaz.
  - v36'dan itibaren son onayda silinecek diskin adı kırmızı bir **DİKKAT**
    uyarısıyla yazılır. Disk adı beklediğiniz değilse **Geri Git**'e basın.
- **Yanına kur:** mevcut bir bölüm küçültülür, açılan yere atasOS kurulur.
  Açılışta GRUB menüsünden hangi sistemi açacağınızı seçersiniz.
  **Dikkat, devam etmeden önce alttaki çubuğu mutlaka kontrol edin:**
  - Varsayılan bölme noktası bölümün yarısıdır, ama atasOS'a gereken yer
    (yaklaşık 15 GB) ayrılmak zorunda olduğundan küçük bir bölümde küçültülen
    bölüme çok az yer kalabilir. Çubuğu sürükleyerek o bölüme yeterince boş yer
    bırakın.
  - v35'te, yarısından fazlası dolu bir bölümde varsayılan bölme noktası
    bölümdeki verinin altına düşebilir; küçültme yapılamaz ve kurulum yarıda
    kalır. Çubuğu, mevcut verinin rahatça sığacağı yere çekin.
  - v35'te bu seçenekle açılan yeni bölüm 1 MiB sınırına hizalanmaz (veri kaybı
    olmaz, SSD'de biraz yavaşlatabilir). Hizalama önemliyse yeri önceden açıp
    **Bölüm değiştir** ya da **Elle bölümleme** kullanın.
  - v36'dan itibaren bu iki sorun düzeltildi; çubuğu yine de kontrol edin.
  - Windows bölümünü küçültecekseniz önce Windows'ta **Hızlı başlatma**yı
    kapatın ve BitLocker açıksa askıya alın; aksi halde bölüm küçültülemez ya da
    Windows açılmayabilir.
  - **Windows (NTFS) bölümleri için bu seçenek çıkmaz:** atasOS'ta NTFS'yi
    küçültecek araç yoktur. Yer açmayı Windows'ta Disk Yönetimi'yle yapın, sonra
    **Bölüm değiştir** ile **Boş Alan**'ı seçin.
- **Bölüm değiştir:** var olan bir bölümün yerine atasOS kurulur; o bölümdeki
  veriler silinir. Çubukta **Boş Alan**'a tıklarsanız atasOS ayrılmamış alana
  kurulur; hiçbir bölüm silinmez.
- **Elle bölümleme:** bölümleri kendiniz oluşturursunuz. Gerekenler:
  - kök bölüm `/`, **ext4**, en az 13 GB;
  - UEFI bilgisayarlarda bir EFI bölümü, `/boot/efi` olarak bağlı (FAT32, var
    olanı kullanabilirsiniz; biçimlendirmeyin, içinde Windows'un açılış dosyaları
    olabilir).

**Disk şifreleme** desteklenmez: atasOS'ta açılışta şifreyi soracak bir
initramfs yoktur, şifreli bir kök bölüm açılamaz. Bu yüzden v36'dan itibaren
"Sistemi şifrele" seçeneği gösterilmez (v35'te görünür; **seçmeyin**).

Takas (swap): **Takas yok** ya da **Takas dosyası** seçilebilir. 8 GB'tan az
belleğiniz varsa takas dosyası önerilir.

Kök bölüm için yalnızca ext4 desteklenir.

EFI bölümündeki başka sistemlerin dosyalarına dokunulmaz: atasOS yalnızca
`EFI/atasOS` klasörünü ekler. Yedek önyükleyici `EFI/BOOT/BOOTX64.EFI` yalnızca
yoksa yazılır (v34 ve öncesi, örneğin Ubuntu/Kubuntu'nun bu dosyasının üstüne
yazıyordu). Kurulum, bilgisayarın açılış listesine "atasOS" girdisini ekler ve
genellikle ilk sıraya koyar; diğer sistemler atasOS'un GRUB menüsünde listelenir.

> **Başka sistemlerin ve veri bölümlerinin olduğu bir diske kuruyorsanız**
> (ör. Windows ya da Linux + ayrı bir veri bölümü): **Diski sil**'i seçmeyin.
> atasOS için önceden boş bir bölüm açın ve **Bölüm değiştir** ile yalnızca o
> bölümü seçin. Son onayda biçimlendirilecek bölüm listesinde yalnızca o bölüm
> olmalı; başka bir bölüm görürseniz **Geri** deyin.

### 6.5 Kullanıcılar

- Adınız, giriş adınız ve parolanız.
- Bilgisayar adı adınızdan kendiliğinden üretilir (ör. `ayse-atasos`);
  değiştirebilirsiniz.
- Bu kullanıcı yönetici yetkisi alır (`wheel` grubu): `sudo` ile kendi
  parolasıyla komut çalıştırabilir.
- Varsayılan olarak root parolası kullanıcı parolasıyla aynıdır.
- Parola boş bırakılamaz: parola kutuları boşken **Sonraki** düğmesi kapalıdır
  ("Parola pek kısa"). Kısa ve basit parolalar kabul edilir.
- **Parolayı sormadan kendiliğinden oturum aç** işaretlenirse bilgisayar
  açılışta giriş ekranında beklemeden doğrudan masaüstüne açılır. Parola yine
  vardır: `sudo` ve ekran kilidi onu ister.

### 6.6 Özet ve son onay

Yapılacak her şey listelenir; disk değişiklikleri kırmızıyla gösterilir.
**Kur** düğmesine bastığınızda bir kez daha onay istenir. Diske ancak bu onaydan
sonra yazılır. Emin değilseniz **Geri** ile dönün; bu noktaya kadar diske
hiçbir şey yazılmamıştır.

### 6.7 Kurulum ve bitiş

Kurulum disk hızına göre 5–20 dakika sürer. Bittiğinde **Şimdi yeniden başlat**
seçeneğini işaretleyip **Bitti**ye basın, istendiğinde USB belleği çıkarın.

Kurulum programı, kurulan sistemden kendini kaldırır; kurulu atasOS'ta "atasOS
Kur" simgesi yoktur.

## 7. İlk açılış

1. **GRUB menüsü:** diskte yalnızca atasOS varsa menü gösterilmez ve atasOS
   hemen açılır (menüyü görmek için açılışta **Esc**'ye basın). Diskte başka
   sistemler varsa atasOS temalı menü 3 saniye gösterilir; ilk girdi atasOS'tur.
2. **Giriş ekranı:** kullanıcınızı seçip parolanızı yazın. (Kurulumda
   "Parolayı sormadan kendiliğinden oturum aç" seçildiyse bu adım atlanır.)
   - Klavyeniz yoksa ya da çalışmıyorsa **Ekran klavyesi** düğmesi Türkçe ekran
     klavyesini açar.
   - Oturum olarak **Plasma (X11)** seçili gelir; başka seçenek yoktur (bkz.
     [Bilinen sorunlar](#10-bilinen-sorunlar)).
   - Yeniden başlatma ve kapatma düğmeleri de giriş ekranındadır.
3. **Masaüstü:** atasOS renkleri ve teması, atasOS duvar kağıdı. Ortada yüzen
   alt panelde atasOS Başlat menüsü (Meta tuşu da açar), Dolphin (dosyalar),
   Firefox, Konsole (uçbirim) ve Sistem Ayarları bulunur. İlk girişte
   **atasOS'a Hoş Geldin** penceresi açılır; "Açılışta gösterme" ile kapatılır.

## 8. Günlük kullanım ve ayarlar

### Ekran ölçeği

Yüksek çözünürlüklü ekranlarda ölçek kendiliğinden %200 olur. Değiştirmek için:

- **Sistem Ayarları → Ekran** bölümünden ölçek seçin; seçtiğiniz değer
  kendiliğinden ayarın yerine geçer.
- Ya da elle: `~/.config/atasos-olcek` (yalnız sizin için) veya
  `/etc/atasos/olcek` (bütün kullanıcılar için) dosyasına şunlardan birini yazın:

  ```
  OLCEK=1
  OLCEK=2
  OLCEK=otomatik
  ```

  Değişiklik bir sonraki girişte geçerli olur.

### Ekran görüntüsü

**PrintScreen** tuşu (v41'den itibaren) Spectacle'ı açar: bölgeyi seçip
kaydedin. Görüntüler **Resimler/Ekran Görüntüleri** klasörüne kaydedilir.
Spectacle uygulama menüsünde de vardır.

### Dokunmatik yüzey (touchpad)

Dokunarak tıklama, dokunup sürükleme ve yazarken dokunmatik yüzeyi kapatma
açıktır. **Sistem Ayarları → Giriş Aygıtları → Dokunmatik Yüzey**'den
değiştirebilirsiniz.

### Yönetici komutları

Kurulumda oluşturduğunuz kullanıcı `sudo` kullanabilir:

```bash
sudo komut
```

### Kablosuz ağ

Panelin sağındaki ağ simgesinden ağı seçip parolasını girin.

### Diğer işletim sistemleri

atasOS'u Windows ya da başka bir Linux'un yanına kurduysanız, GRUB menüsü her
açılışta 3 saniye boyunca hangisini başlatacağınızı sorar. Sonradan başka bir
sistem kurarsanız atasOS'ta `sudo grub-mkconfig -o /boot/grub/grub.cfg`
çalıştırın; menü kendiliğinden yeniden görünür.

**v41 ve öncesi:** UEFI'deki Windows atasOS menüsüne eklenmez (Windows'u açmak
için açılışta F12 ile **Windows Boot Manager**'ı seçin) ve yukarıdaki komut
Türkçe sistemde "biçim karakteri geçersiz" hatasıyla durur; komutu
`sudo LC_ALL=C grub-mkconfig -o /boot/grub/grub.cfg` olarak çalıştırın. v42'de
ikisi de düzeltildi.

## 9. Paketler ve güncelleme

v36'dan itibaren atasOS'un **imzalı bir güncelleme kanalı** vardır: paketler
archive.org'daki `atasos-depo` deposundan gelir, depo dizini atasOS depo
anahtarıyla imzalıdır ve her paketin sha256 toplamı bu imzalı dizinde yazılıdır.

**v36 kurduysanız bir kez** uçbirimde şunu çalıştırın (güncelleyiciyi kurar):

```bash
sudo atspkg guncelle && sudo atspkg kur atasos-guncelleme
```

Bundan sonra uygulama menüsündeki **Sistemi Güncelle** (ya da uçbirimde
`atasos-guncelle`) güncellemeleri kurar: ilk çalıştırmada atasOS'un temel
paketlerini yeni sürümleriyle değiştirir, sonra her çalıştırmada yeni sürümleri
getirir. Parolanız sorulur. Güncellemeden sonra bilgisayarı yeniden başlatın.

Kanaldaki temel paketler: çekirdek (6.18 LTS), OpenSSL, curl, sudo, OpenSSH,
GnuTLS, NSS, glib, Python, Git, FFmpeg, PipeWire, polkit, UPower, X.Org ve
Xwayland, KDE güvenlik yamaları (Konsole, Dolphin, KCoreAddons), atasOS masaüstü
ve diğerleri. Güncelleyicinin kendisi de bu kanaldan güncellenir: **Sistemi
Güncelle** önce kendi yeni sürümünü kurar, sonra yeni eklenen temel paketleri
ilk kez kurar. **Qt, KDE Frameworks ve Plasma kanalda yoktur:** v40'taki Plasma
6.6 yükseltmesi yalnızca yeni ISO ile gelir.

İki paket aracı geliştirme aşamasındadır:

- **atspkg** (sistemde kurulu): kendi paket biçimini kurar, kaldırır, doğrular.
  Paket deposu: <https://archive.org/details/atasos-depo>. Şimdilik depoda
  yalnızca atspkg'nin kendisi vardır. v36'daki atspkg 0.3.0, depo dizinini
  yalnızca atasOS depo anahtarıyla imzalıysa kabul eder (anahtar
  `/usr/share/atspkg/depo-anahtari.gpg`, parmak izi
  `0D5A 09FA 2D63 998C 3936  430C AD37 7A27 2348 72E2`) ve indirmelerde TLS
  sertifikasını her zaman doğrular.

  ```
  atspkg guncelle          # depo dizinini indir
  atspkg ara <desen>       # kurulu paketlerde ve depoda ara
  atspkg kur <dosya|ad>    # kur / yükselt
  atspkg sil <ad>          # kaldır
  atspkg listele           # kurulu paketler
  atspkg dogrula <ad>      # sha256 bütünlük denetimi
  ```

- **apm** (bu depodaki [`apm/`](../apm)): bağımlılık çözen, kurulumu
  ya-hep-ya-hiç yapan ve başarısızlıkta geri alan prototip paket yöneticisi.
  Henüz ISO'da yoktur.

### Firefox güncellemesi

Firefox, Mozilla'nın resmi Linux sürümüdür (`/opt/firefox`). v36'dan itibaren
uygulama menüsündeki **Firefox'u Güncelle** en yeni sürümü indirir, Mozilla'nın
imzasını ve sha512 toplamını doğrular, sonra kurar (parolanız sorulur; Firefox
açıksa önce kapatın). Uçbirimden: `atasos-firefox-guncelle`. Firefox'un kendi
içindeki güncelleme kapalıdır.

### Flatpak ve Steam

Flatpak (1.16.1) ve Flathub deposu v33'ten itibaren kurulu gelir. Flathub'daki
uygulamalar kendi kütüphaneleriyle kurulur:

```bash
flatpak install flathub <uygulama-kimliği>
flatpak search <ad>
flatpak update
```

**Steam:** atasOS yalnızca 64 bit derlendiği için Steam'in istediği 32 bit
kütüphaneler sistemde yoktur; Steam bu yüzden Flatpak ile kurulur (Flatpak
sürümü 32 bit kütüphaneleri ve ekran kartı sürücülerini kendisi getirir):

```bash
flatpak install flathub com.valvesoftware.Steam
flatpak run com.valvesoftware.Steam
```

İlk kurulum yaklaşık 1–2 GB indirir. Canlı oturumda değil, kurulu sistemde
kurun: canlı oturumun yazılabilir alanı bellekte ve küçüktür. Kurulumdan sonra Steam uygulama menüsünde
de görünür (görünmezse oturumu kapatıp açın). Kurulan kullanıcı (`wheel`
grubu) Flatpak uygulamalarını parola sormadan kurabilir.

Kolu olanlar için: atasOS çekirdeğinde `uinput` / `uhid` henüz kapalı olduğu
için Steam Input'un kol eşleme özellikleri sınırlıdır; klavye ve fareyle
oynamayı etkilemez.

Yarıda kalan bir kurulumdan sonra (ör. disk doldu) imza ya da "no signatures
found" hatası alırsanız: `sudo flatpak repair`, ardından kurulumu yeniden
başlatın.

## 10. Bilinen sorunlar

| Sorun | Durum / geçici çözüm |
|---|---|
| **Secure Boot** desteklenmiyor | ISO imzasız. BIOS/UEFI ayarlarında Secure Boot'u kapatın. |
| **Plasma Wayland** oturumu açılmıyor | Giriş ekranında gizlendi; yalnızca X11 oturumu var. |
| **AMD dizüstülerde dahili mikrofon** (SoundWire / ACP) çalışmıyor | Çekirdekte ASoC desteği kapalı. Kulaklık ve USB mikrofon çalışır. |
| **NVIDIA'nın kendi sürücüsü** yok | Açık kaynak nouveau kullanılır; yeni NVIDIA kartlarda 3B hızlandırma sınırlıdır. |
| **Steam** doğrudan kurulamaz (32 bit kütüphane yok) | Flatpak ile kurulur; bkz. [Flatpak ve Steam](#flatpak-ve-steam). |
| **Güncelleme kanalı** Qt / KDE Frameworks / Plasma içermez | Çekirdek ve temel paketler **Sistemi Güncelle** ile güncellenir; Plasma 6.6 (v40) için yeni ISO gerekir. Firefox menüden güncellenir. Bkz. [Paketler ve güncelleme](#9-paketler-ve-güncelleme). |
| **Disk şifreleme** (LUKS) yok | Initramfs olmadığı için şifreli kök açılamaz; v36'da seçenek gizlendi. |
| Gerçek donanımda **sınırlı test** | v42 geliştiricinin dizüstünde (ISO dosyasından) ve bir UEFI Windows bilgisayarda (Windows'tan, USB'siz) kurulup açıldı; diğer testler sanal makinede yapıldı. Sorun bildirirseniz düzeltilir. |
| **v41 ve öncesi**: kullanıcı adı `eren` seçilirse hesap silinir | Kurulum sonrası temizlik eski geliştirme hesaplarını siliyordu; giriş ekranında kullanıcı görünmez. v42'de düzeltildi; v41 ile kuruyorsanız başka bir kullanıcı adı seçin. |

Sorun bildirmek için: <https://github.com/johntitor08/atasos-tools/issues>.
Mümkünse bilgisayar modelini ve şu komutların çıktısını ekleyin:

```bash
uname -r
lspci -k
journalctl -b -p err --no-pager | tail -50
```

## 11. Kaynak kod

atasOS'taki yazılımların çoğu GPL ve benzeri özgür lisanslarla dağıtılır.
Kaynak kodları:

- **atasOS kaynak paketi:** <https://github.com/johntitor08/atasos-tools/releases/tag/v32-kaynak>
  ve v33'te eklenen Flatpak zinciri:
  <https://github.com/johntitor08/atasos-tools/releases/tag/v33-kaynak>
  - ISO'daki paketlerin kaynak arşivleri ve LFS yamaları
  - çekirdeğin kaynağı (`linux-6.16.1.tar.xz`) ve atasOS'un çekirdek ayarı
    (`config-6.16.1-atas6`)
  - kurulu sistemdeki bütün kütüphane ve KDE bileşenlerinin tam sürüm listesi
- **Derleme betikleri, tasarım dosyaları, paket araçları:** bu depo
  (<https://github.com/johntitor08/atasos-tools>).
- **Değiştirilmeden kullanılan üst kaynak paketleri** (KDE Plasma ve
  Frameworks, Qt 6, Mesa, Firefox, Calamares ve diğerleri) kendi projelerinin
  sitelerinden aynı sürüm numarasıyla indirilebilir; sürümler kaynak
  paketindeki `surumler/` klasöründe listelidir.

## 12. atasOS nasıl üretiliyor

Bu bölüm atasOS'u kendisi derlemek ya da değiştirmek isteyenler içindir.

**Kaynak sistem.** atasOS, ayrı bir disk bölümüne (geliştiricinin bilgisayarında
`/dev/nvme0n1p5`) LFS 12.3 kitabı ve BLFS izlenerek kurulmuş, üstüne KDE
Plasma 6 derlenmiştir. Bütün değişiklikler, Kubuntu'dan root olarak çalışan
numaralı betiklerle yapılır
([`scripts/2026-11-rebuild/`](../scripts/2026-11-rebuild/README.md)):

- betikler bölümü `/mnt/atasos`'a bağlar, aynı anda iki betik çalışmasın diye
  ortak bir kilit alır ve çıkarken bölümü ayırır;
- değiştirdikleri dosyaların önce yedeğini alırlar.

**Çekirdek.** `atasos-58-cekirdek-atas6.sh` Linux 6.16.1'i atasOS ayarlarıyla
derler. Initramfs kullanılmaz: açılış için gereken sürücüler (NVMe, SATA,
ext4…) çekirdeğe gömülüdür.

**Canlı ISO** (`atasos-81-v36-iso.sh`; güncel sürüm `atasos-120-v42-iso.sh`):

1. Kaynak bölüm salt okunur kullanılır; ISO'ya özel değişiklikler bir overlay
   katmanında yapılır (canlı kullanıcı, otomatik giriş, kurulum programı
   ayarları), kaynak sisteme dokunulmaz.
2. Katmanlı kök dizin **squashfs** (zstd) olarak sıkıştırılır.
3. Küçük bir **busybox initramfs**, açılışta ISOIMAGE etiketli ortamı bulur,
   squashfs'i salt okunur, üstüne bellekte yazılabilir bir katman bağlar.
4. `grub-mkrescue` BIOS ve UEFI'den açılabilen hibrit ISO üretir; GRUB teması
   ISO'ya da eklenir.
5. Betik, disk güvenliği ayarlarını (`initialPartitioningChoice: none`,
   `prompt-install: true`), sudo yetkisini, boş parola engelini, otomatik giriş
   adımını, EFI yedek önyükleyici ayarını, `root=PARTUUID` ayarını ve oturum
   ayarlarını denetler; biri eksikse ISO üretmez.
6. v36'dan itibaren Calamares 3.3.14 resmi kaynağından, atasOS yamasıyla
   ([`atasos-calamares-3.3.14.patch`](../scripts/2026-11-rebuild/atasos-calamares-3.3.14.patch))
   aynı overlay içinde derlenir; kaynak sisteme yine dokunulmaz.

**Yayın.** `atasos-63-archive-yukle.sh` (güncel: `atasos-121-v42-archive-yukle.sh`)
ISO'yu archive.org'a yükler, indirme adresini ve sha256'yı doğrular. v39'dan
itibaren eski sürümler silinmez, yedek olarak indirilebilir kalır.

**Tasarım dosyaları** (logo, giriş ekranı teması, duvar kağıdı, GRUB teması,
kurulum slaytları): [`branding/`](../branding/README.md).

**Kurulum güvenliği neden bu kadar sıkı?** v21–v28 ISO'ları, başka bir
dağıtımın kurulum programı diski sildiği için kayboldu. atasOS'un kurulum
programı bu yüzden hiçbir disk seçeneğini önceden seçmez ve diske yazmadan önce
son bir onay ister.

## 13. Sürüm geçmişi

| Sürüm | Tarih | Değişiklikler |
|---|---|---|
| **v42** | 2026-12-06 | **USB olmadan kurulum:** Windows'tan (ISO'daki `windows\` betikleri; ATASOS bölümü + bir kerelik açılış girdisi) ya da Linux'tan (GRUB ile ISO dosyasından); sistem RAM'e kopyalanır. Kurulan sistemin açılış menüsünde **Windows artık görünür** (UEFI'de hiç eklenmiyordu); Türkçe sistemde `grub-mkconfig` çalışır; menüde atasOS'un kendi kopyası çıkmaz. Kurulumda seçilen kullanıcı adı `eren` olunca hesabın silinmesi düzeltildi. Canlı oturumda WiFi'ye bağlanmak parola istemez. ISO'da Joliet adları (Windows'ta doğru dosya adları). |
| v41 | 2026-12-05 | **PrintScreen** ile ekran görüntüsü (Spectacle 6.6.7; QR kod tarama yok). Kurulum programı penceresi atasOS koyu temasıyla açılır (önceden beyazdı). **atasOS'a Hoş Geldin** penceresi ekranın ortasında ve tam boyda açılır (önceden sol üste kayıp masaüstündeki "atasOS Kur" simgesini kapatabiliyor, alt satırı kesiliyordu; atasos-masaustu 1.5). |
| v40 | 2026-12-03 | KDE yığını yenilendi: **Qt 6.12.1 LTS**, **KDE Frameworks 6.32**, **Plasma 6.6.7 LTS** (X11 oturumu), Dolphin/Konsole/Kate 26.08.3. Qt uygulamalarından **yazıcıya yazdırma** (CUPS) ve **ses/video** (FFmpeg). Yeni: Bilgi Merkezi, ekran ayarları (kscreen), GTK uygulamalarında Breeze görünümü (kde-gtk-config + breeze-gtk), gece ışığı, takvimde resmî tatiller, bildirim sesleri; KWallet parola saklama libsecret ile. Wayland 1.26, libinput 1.32. Not: PrintScreen tuşu için ekran görüntüsü aracı (Spectacle) yok. v39 ve öncesindeki kurulumlar "Sistemi Güncelle" ile KDE 6.6'ya geçmez. |
| v39 | 2026-12-01 | Güncelleme kanalındaki tüm paketler hazır kurulu (OpenSSL 3.5.9, curl 8.23.0, zlib 1.4, GnuTLS 3.8.14, NSS 3.134, SQLite 3.54.1, Python 3.13.18, Git 2.56.1, OpenSSH 10.6p2, FFmpeg 7.1.5, X.Org 21.1.26, PipeWire 1.2.8, polkit 128; Konsole, Dolphin ve KCoreAddons güvenlik yamaları). Çekirdek **6.18.65-atas9** (6.18 LTS; WireGuard/WARP desteği). Dizüstünde **pil göstergesi** (UPower). Grafik parola penceresi. Firefox 161. Kurulan sistem, elektrik kesintisi ya da donma gibi temiz olmayan bir kapanıştan sonra da açılır (kök bölüm okuma-yazma bağlanır). SysRq (REISUB) açık. |
| v38 | 2026-11-19 | ISO'da hazır kullanıcı hesabı ve parola dosyası yedeği yok (canlı kullanıcı açılışta bellekte oluşturulur); canlı oturumda "Sistemi Güncelle" parolasız; %200 ölçekte Firefox yazı boyutu düzeltildi. |
| v37 | 2026-11-18 | İmzalı güncelleme kanalından paketler hazır kurulu; menüde **Sistemi Güncelle**; Flatpak uygulamalarında KDE dosya seçici ve koyu tema (xdg-desktop-portal); Türkçe kullanıcı klasörleri; atasOS masaüstü (renkler, ortada yüzen panel, atasOS Başlat, hoş geldin penceresi). |
| v36 | 2026-11-17 | Yamalı Calamares: "Yanına kur" ile açılan bölüm 1 MiB sınırından başlar, çubuğun varsayılanı bölümdeki verinin altına inmez, "Diski sil" son onayında silinecek disk kırmızı uyarıyla yazılır, disk şifreleme seçeneği gizlendi (initramfs olmadığı için şifreli sistem açılmıyordu). Menüde **Firefox'u Güncelle**. atspkg 0.3.0: depo dizini imzalı olmak zorunda, indirmelerde TLS her zaman doğrulanır. Tek sistemli diskte GRUB menüsü gizli (Esc ile açılır). |
| v35 | 2026-11-14 | Kurulum, EFI bölümündeki başka bir sistemin yedek önyükleyicisinin (`EFI/BOOT/BOOTX64.EFI`, ör. Kubuntu'nun) üstüne yazmaz, yalnızca yoksa yazar; kurulan GRUB sistemi `root=PARTUUID=` ile açar (önceden aygıt adıyla, ör. `/dev/nvme0n1p4`; disk sırası değişince açılmazdı). Sanal NVMe diskte dört bölümleme seçeneğinin hepsiyle denendi. |
| v34 | 2026-11-13 | Kurulumda boş parola kabul edilmez (v33 boş parolayla kurulan sisteme girilemiyordu); "Parolayı sormadan kendiliğinden oturum aç" seçeneği artık çalışır. |
| v33 | 2026-11-08 | Flatpak 1.16.1 ve Flathub deposu (Steam Flatpak ile kurulur). |
| v32 | 2026-11-08 | Wayland oturumu giriş ekranında gizlendi (açılmıyordu ve yeni kullanıcılar için seçili geliyordu). |
| v31 | 2026-11-07 | Çekirdek atas6 (AMD, NVIDIA, MediaTek/Realtek Wi-Fi); Breeze Koyu + atasOS mavisi, duvar kağıdı, GRUB teması; dokunarak tıklama; ISO dosyasından açılabilme. |
| v30 | 2026-11-07 | Kurulumdan sonra kurulum programı kaldırılır; kurulan kullanıcıya sudo; logo, Türkçe ekran klavyeli giriş ekranı, otomatik HiDPI ölçeği. |
| v29 | 2026-11-07 | Disk silinmesinin ardından yeniden kurulan sistemden ilk ISO. |
| v13–v20 | 2026-07 – 2026-09 | İlk canlı ISO'lar ve Calamares kurulumu. |

İndirilebilen sürümler: v42 (en son), v41, v40, v39 ve v38.
