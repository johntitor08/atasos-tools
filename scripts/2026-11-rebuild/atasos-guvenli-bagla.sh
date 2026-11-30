# atasos-guvenli-bagla.sh: diger atasOS betiklerince 'source' edilir (tek basina calistirilmaz).
# NEDEN: 'mount -o ro,noload' diske YAZABILIR. Kirli (temiz ayrilmamis) ext4'te cekirdek 'orphan cleanup on readonly fs'
#   yapar ve gunluk oynatilmadan eski bitmap'ler uzerine yazar -> 28 Kas 2026'da p4 ve p5'te bitmap saglama bozulmasi
#   (p4 grup 44, p5 grup 674/681/690) boyle olustu. Duz 'ro' da kirli bolumde gunlugu oynatmak icin yazar.
# COZUM: bolum once SALT-OKUNUR loop aygiti yapilir (losetup -r; blockdev --getro=1). Cekirdek o aygita HICBIR SEY yazamaz,
#   orphan temizligini de atlar. Temiz bolum 'ro', kirli bolum (yalniz okuma izniyle) 'ro,noload' baglanir.
#
# guvenli_bagla AYGIT HEDEF [okuma]
#   - bolum kirliyse (needs_recovery) ve 3. arguman 'okuma' DEGILSE: baglamaz, aciklama basar, 1 doner
#     (82 kirli p5 uzerine derleme yapmaz; gunlugu oynatilmamis tutarsiz bir kok uzerinde derlemek yanlis olur)
#   - 'okuma' ile kirli bolum gunluk oynatilmadan okunur (teshis icin; diske yine YAZILMAZ)
# guvenli_ayir HEDEF: ayirir ve loop aygitini siler
guvenli_bagla() {
    local dev=$1 hedef=$2 izin=${3:-} lp kirli=0
    [ -b "$dev" ] || { echo "HATA: $dev blok aygiti degil"; return 1; }
    dumpe2fs -h "$dev" 2>/dev/null | grep -q '^Filesystem features:.*needs_recovery' && kirli=1
    if [ $kirli = 1 ] && [ "$izin" != okuma ]; then
        echo "HATA: $dev KIRLI (temiz ayrilmamis: needs_recovery). Bu betik onun uzerinde calismaz."
        echo "  Cozum: atasOS'u bir kez acip duzgun kapat (gunluk kendi icinde oynatilir) ya da Claude'a sor (e2fsck onayinla)."
        return 1
    fi
    lp=$(losetup -r -f --show "$dev") || { echo "HATA: $dev icin salt-okunur loop olusturulamadi"; return 1; }
    [ "$(blockdev --getro "$lp")" = 1 ] || { losetup -d "$lp"; echo "HATA: $lp salt-okunur degil; durduruldu"; return 1; }
    mkdir -p "$hedef"
    if [ $kirli = 1 ]; then mount -o ro,noload "$lp" "$hedef"; else mount -o ro "$lp" "$hedef"; fi \
        || { losetup -d "$lp"; echo "HATA: $dev ($lp) baglanamadi"; return 1; }
    [ $kirli = 1 ] && echo "  UYARI: $dev kirli; gunluk oynatilmadan okunuyor (salt-okunur loop: diske yazilmaz, son yazilanlar gorunmeyebilir)"
    return 0
}
guvenli_ayir() {
    local hedef=$1 lp
    lp=$(findmnt -nfo SOURCE "$hedef" 2>/dev/null)
    mountpoint -q "$hedef" && umount "$hedef"
    case $lp in /dev/loop*) losetup -d "$lp" 2>/dev/null ;; esac
    return 0
}
