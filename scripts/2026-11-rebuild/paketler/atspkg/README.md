# atspkg — atasOS paket yöneticisi

LFS tabanlı atasOS için tek dosyalık (bash) paket yöneticisi. Phase E'nin
"package management" ayağı. Arch'ın pacman'inden esinlenen, dosya-listesi
tabanlı basit bir sistem: paket = metaverili tar arşivi, veritabanı = düz
dizin/dosyalar. Hiçbir dış bağımlılığı yok — LFS temel sistemindeki bash,
GNU tar, zstd, coreutils, flock yeterli.

## Kavramlar

| Şey            | Nerede / Ne |
|----------------|-------------|
| Paket dosyası  | `ad-sürüm-yayın.atspkg.tar.zst` — içinde `.PKGINFO`, isteğe bağlı `.INSTALL`, ve `/` köküne göre dosyalar (`usr/bin/...`) |
| Veritabanı     | `/var/lib/atspkg/db/<ad>/{PKGINFO,files,sums,INSTALL}` |
| Önbellek       | `/var/cache/atspkg/` (depodan inen paketler) |
| Depo ayarı     | `/etc/atspkg/atspkg.conf` → `DEPO=<url>` |
| Depo dizini    | `<url>/atspkg.index` — satır: `ad sürüm yayın dosyaadı sha256` |
| Tarif          | dizinde `tarif` dosyası (aşağıda) + varsa `kancalar` |

## Komutlar

```
atspkg derle    <tarif-dizini>   # tariften paket üret          (build)
atspkg kur      <dosya|ad>...    # kur / yükselt                (install)
atspkg sil      <ad>...          # kaldır                       (remove)
atspkg listele                   # kurulu paketler              (list)
atspkg bilgi    <ad>             # metaveri                     (info)
atspkg dosyalar <ad>             # dosya listesi                (files)
atspkg sahip    <yol>            # dosya kimin?                 (owner)
atspkg dogrula  <ad>...          # sha256 bütünlük denetimi     (verify)
atspkg ara      <desen>          # kurulu + depoda ara          (search)
atspkg guncelle                  # depo dizinini indir          (update)
atspkg yukselt                   # yeni sürümleri kur           (upgrade)
atspkg kaydet <ad> <sürüm> <liste> [açıklama]
                                 # elle kurulmuşu DB'ye al      (adopt)
```

`kaydet`: atspkg'den önce elle kurulmuş yazılımı, dosyalarına dokunmadan
veritabanına alır (liste = satır başına bir mutlak yol; dizinler sonu `/`
ile; `#` yorumdur; olmayan yollar uyarıyla atlanır). Kayıt sonrası
`sil`/`dogrula`/`sahip` normal çalışır — retroaktif envanter bu komutla
yapılır.

`--zorla` (`--force`): bağımlılık denetimlerini atlar.
`ATSPKG_ROOT=/sahte/kok`: bütün işlemleri o kökte yapar (deneme, kurtarma,
chroot hazırlığı). Gerçek köke yazan komutlar root ister.

## Tarif biçimi

```bash
name=paketadi
version=1.2.3
release=1
description="tek satır açıklama"
depends=(rsync acl)                 # atspkg veritabanındaki adlar
source=(https://.../x-1.2.3.tar.xz) # URL veya tarif dizinindeki dosya

build() {
    # cwd = açılan kaynak dizini; $srcdir ve $pkgdir hazır.
    ./configure --prefix=/usr --libdir=/usr/lib64
    make -j"$(nproc)"
    make DESTDIR="$pkgdir" install
}
```

İsteğe bağlı `kancalar` dosyası paketle taşınır ve şu fonksiyonları
içerebilir: `kurulum_sonrasi <sürüm>`, `kaldirma_oncesi`, `kaldirma_sonrasi`.
Örnekler: `ornekler/merhaba` (çalışan asgari örnek), `ornekler/sablon-autotools`.

### Electron uygulamaları ve %200 ölçek (0.3.1)

`atasos-hidpi.sh` %200'de `GDK_SCALE=2` + `Xft.dpi: 192` verir; Chromium/Electron ikisini
çarpıp 4x açılır (`GDK_DPI_SCALE`'i yok sayar). `derle`, paket içinde `chrome-sandbox` ya da
`v8_context_snapshot.bin` görürse `usr/share/applications` ve `etc/xdg/autostart` altındaki
`.desktop` dosyalarının `Exec=` satırlarını `env GDK_SCALE=1 ...` ile başlatır (ölçek yalnız
`Xft.dpi`'dan gelir, %100'de etkisiz). Zaten `GDK_SCALE` veren satıra dokunmaz; bir satır
düzeltilemezse derleme durur. Kapatmak için tarife: `electron_olcek=hayir`.
Paket dışındaki başlatıcılar (ör. `/usr/bin/<ad>` sarmalayıcısı) tarifin işidir.

## Tasarım notları (atasOS'a özgü)

- **`--keep-directory-symlink`** ile açılır: `/bin`, `/sbin`, `/lib` →
  `usr/*` symlink'leri ASLA gerçek dizine dönüştürülmez (lfs.img'deki
  /sbin faciasının tekrarını engeller). Test edildi.
- Paket içi yollar `..` veya `/` ile başlıyorsa kurulum reddedilir.
- İndirici sırayla curl → wget → python3 (doğrulamasız SSL bağlamı;
  atasOS'ta sertifika deposu yok).
- Yükseltmede eski sürümün artık pakette olmayan dosyaları silinir;
  silmede dizinler yalnızca boşsa kaldırılır (`rmdir`), paylaşılan
  dizinlere dokunulmaz.
- Eşzamanlı çalışmaya karşı `flock` kilidi (`/var/lib/atspkg/kilit`).
- Depo dizini + paketler sha256 ile doğrulanır.

## atasOS'a kurulum (henüz yapılmadı)

VM açıkken seri konsoldan ya da VM kapalıyken `sudo qemu-nbd` ile:

```
install -Dm755 atspkg /usr/bin/atspkg
mkdir -p /var/lib/atspkg/db /var/cache/atspkg /etc/atspkg
```

Sonrası: mevcut sistemin envanterini çıkarmak (kurulu BLFS yazılımlarını
birer db kaydına dönüştürmek) ve archive.org ya da başka bir HTTP kaynağı
üzerinde gerçek bir depo yayınlamak — ikisi de Phase E'nin sonraki adımları.
