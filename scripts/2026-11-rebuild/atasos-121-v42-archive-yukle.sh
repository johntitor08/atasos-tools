#!/usr/bin/env bash
# atasos-121 (v42): atasos-119 ile ayni (v41, v40, v39 ve v38 SILINMEZ, yedek kalir); ISO atasos-live-v42.iso, aciklama-v42.html.
# (atasos-119 aciklamasi) v41: atasos-117 ile ayni.
# (atasos-117 aciklamasi) v40: atasos-113 ile ayni; ia --log ayrintili gunluk.
# (atasos-113 aciklamasi) atasOS v39: atasos-93'un kopyasi. FARKLAR: ISO varsayilani atasos-live-v39.iso, aciklama-v39.html, WARP denetimi
#   (archive.org yuklemesi ISS engeli yuzunden WARP tam tunelle yapiliyor; betik WARP AYARINI DEGISTIRMEZ, yalniz bakar),
#   5. adimda HICBIR SEY SILINMEZ: v38 (v37 sizintisindan sonraki ilk temiz ISO) archive.org'da yedek olarak KALIR.
# (atasos-93 aciklamasi) atasOS canli ISO'yu (varsayilan: en yeni /veri/atasos-iso/atasos-live-vNN.iso) archive.org'daki
# 'atasos-live' item'ina yukler, yuklenen dosyayi dogrular, sonra eski ISO'lari TEK TEK sorarak siler.
# Siralama v14 yayinindaki gibi guvenli: yeni ISO archive.org'da dogrulanmadan hicbir sey silinmez.
# atasos-89 = atasos-63 + item aciklamasinin guncellenmesi + eski ISO'lar YEDEKLI silinir (history/; 2026-11-08 karari).
#
# ROOT DEGIL, normal kullanici olarak calistir (archive.org kimligi ~/.config/internetarchive/ia.ini'de):
#   bash /home/eren/atasos-121-v42-archive-yukle.sh [iso-yolu]
# Ilk calismada ia.ini yoksa 'ia configure' archive.org e-posta + parolani SORAR (sen yazarsin, betik saklamaz;
# ia bunlarla S3 anahtarlarini alip ia.ini'ye yazar). Hesap: atasOS'un archive.org hesabi.
set -uo pipefail
[ "$(id -u)" -ne 0 ] || { echo "root olarak calistirma (ia.ini root'un evine gider): bash $0"; exit 1; }

ITEM=atasos-live
ACIKLAMA=/veri/atasos-iso/aciklama-v42.html   # v42 aciklamasi
ISO=${1:-/veri/atasos-iso/atasos-live-v42.iso}
[ -n "$ISO" ] && [ -f "$ISO" ] && [ -f "$ISO.sha256" ] || { echo "HATA: ISO ya da $ISO.sha256 yok"; exit 1; }
AD=$(basename "$ISO")
BOY=$(stat -c %s "$ISO")
SHA=$(awk '{print $1}' "$ISO.sha256")
URL=https://archive.org/download/$ITEM/$AD
VENV=$HOME/.local/share/atasos/ia-venv
IA=$VENV/bin/ia
LOG=$(dirname "$ISO")/${AD%.iso}-yukleme.log
exec > >(tee -a "$LOG") 2>&1
echo "########## atasOS ISO -> archive.org/$ITEM  ($(date '+%F %T')) ##########"
echo "  ISO: $ISO ($((BOY/1024/1024)) MB)"
# WARP: yalniz bakilir (mod kullanicinin karari). Bagli degilse archive.org yuklemesi ISS'te takiliyor.
if command -v warp-cli >/dev/null; then
    W=$(warp-cli status </dev/null 2>&1 | head -1); M=$(warp-cli settings </dev/null 2>&1 | grep -o 'Mode: [A-Za-z]*' | head -1)
    echo "  WARP: ${W:-?} | ${M:-?}"
    case "$W" in *Connected*) ;; *) echo "  HATA: WARP bagli degil. WARP'i tam tunelde bagla (warp-cli mode warp; warp-cli connect), sonra tekrar calistir."; exit 1;; esac
fi

echo
echo "########## 1/5  YEREL DOGRULAMA ##########"
G=$(sha256sum "$ISO" | awk '{print $1}')
[ "$G" = "$SHA" ] && echo "  sha256 ayni: ${SHA:0:12}..." || { echo "  HATA: ISO .sha256 ile uyusmuyor, iptal."; exit 1; }
# .sha256 dosyasi yalniz dosya adini icersin (indiren 'sha256sum -c' calistirabilsin)
grep -q " [ *]\?$AD\$" "$ISO.sha256" || { echo "  UYARI: .sha256 icinde '$AD' adi yok:"; cat "$ISO.sha256"; }

echo
echo "########## 2/5  ia ARACI ##########"
if [ ! -x "$IA" ]; then
    python3 -m venv "$VENV" 2>/dev/null || { echo "  python3-venv yok: sudo apt install python3-venv"; exit 1; }
    "$VENV/bin/pip" install -q --upgrade internetarchive || { echo "  HATA: internetarchive kurulamadi"; exit 1; }
fi
echo "  $("$IA" --version 2>&1 | head -1)  ($IA)"
if [ ! -f "$HOME/.config/internetarchive/ia.ini" ] && [ ! -f "$HOME/.ia" ]; then
    echo "  archive.org kimligi yok. Simdi archive.org e-posta ve parolani gir (atasOS hesabi):"
    "$IA" configure || { echo "  HATA: ia configure basarisiz"; exit 1; }
fi
"$IA" metadata "$ITEM" >/dev/null 2>&1 || { echo "  HATA: '$ITEM' item'ina ulasilamadi (ag/kimlik?)"; exit 1; }
echo "  item'daki ISO'lar (liste gecikmeli tazelenebilir):"
mapfile -t ESKI < <("$IA" list "$ITEM" 2>/dev/null | grep -E '^atasos-live-v[0-9]+\.iso$' | grep -vx "$AD" | sort -V)
"$IA" list "$ITEM" 2>/dev/null | grep -E '\.iso$' | sed 's/^/    /'

echo
echo "########## 3/5  YUKLEME ##########"
# --checksum: ayni dosya zaten tam yuklenmisse atlar (yarida kalan bir denemeden sonra tekrar calistirmak guvenli).
# --retries 10: v14'te ilk deneme %94'te RemoteDisconnected ile dusmustu.
# v40: ia hata vermeden cikabiliyor (2026-12-03, ISO %0'da) -> ayrintili gunluk (kimlik bilgisi yazilmaz; yine de suzulur)
IALOG=$(dirname "$ISO")/${AD%.iso}-ia.log; rm -f "$IALOG"
( cd "$(dirname "$IALOG")" && "$IA" --log upload "$ITEM" "$ISO" "$ISO.sha256" --checksum --retries 10 ); RC=$?
[ -f "$(dirname "$IALOG")/internetarchive.log" ] && mv -f "$(dirname "$IALOG")/internetarchive.log" "$IALOG"
if [ $RC -ne 0 ]; then
    echo "  HATA: yukleme basarisiz (rc=$RC). ia gunlugunun sonu:"
    [ -f "$IALOG" ] && grep -viE 'authorization|secret|access.?key|LOW ' "$IALOG" | tail -n 12 | cut -c1-300 | sed 's/^/    /'
    echo "  Betigi tekrar calistir; --checksum biten dosyalari atlar."; exit 1
fi

echo
echo "########## 4/5  ARCHIVE.ORG'DA DOGRULAMA ##########"
# 'ia list' gecikmeli; kesin yol dogrudan indirme adresi: HTTP 200 + birebir boyut + .sha256 icerigi.
TAMAM=0
for i in $(seq 1 60); do
    H=$(curl -sIL --max-time 60 "$URL" | tr -d '\r')
    KOD=$(printf '%s\n' "$H" | awk '/^HTTP/{k=$2} END{print k}')
    UZ=$(printf '%s\n' "$H" | awk 'tolower($1)=="content-length:"{l=$2} END{print l}')
    if [ "$KOD" = 200 ] && [ "$UZ" = "$BOY" ]; then TAMAM=1; break; fi
    echo "  bekleniyor ($i/60): HTTP ${KOD:-?}, boyut ${UZ:-?} / $BOY"
    sleep 30
done
[ $TAMAM = 1 ] || { echo "  HATA: $URL 30 dakikada dogrulanamadi. Eski ISO'lara DOKUNULMADI."; exit 1; }
echo "  $URL -> HTTP 200, $BOY bayt (birebir)"
USHA=$(curl -sSfL --max-time 60 "$URL.sha256" | awk '{print $1}')
[ "$USHA" = "$SHA" ] && echo "  uzak .sha256 ayni: ${SHA:0:12}..." \
    || { echo "  HATA: uzak .sha256 '$USHA' != '$SHA'. Eski ISO'lara DOKUNULMADI."; exit 1; }

echo
echo "########## 4b  ITEM ACIKLAMASI ##########"
if [ -s "$ACIKLAMA" ]; then
    "$IA" metadata "$ITEM" --modify="description:$(cat "$ACIKLAMA")" >/dev/null \
        && echo "  aciklama guncellendi ($(wc -c < "$ACIKLAMA") bayt)" || echo "  UYARI: aciklama guncellenemedi (ISO yuklu; sonra elle)"
else
    echo "  $ACIKLAMA yok; aciklama degismedi"
fi

echo
echo "########## 5/5  ESKI ISO'LAR ##########"
# v39-v42: hicbir sey silinmez. Onceki surumler (v41, v40, v39, v38) yedek olarak kalir (genel 'archive.org'da yedek tut' kurali; v37 ve oncesi zaten silindi).
echo "  item'da kalan ISO'lar (silinmedi):"
"$IA" list "$ITEM" 2>/dev/null | grep -E '^atasos-live-v[0-9]+\.iso$' | sort -V | sed 's/^/    /'
echo
echo "  BITTI. Indirme: $URL"
echo "  Dogrulama (indiren icin): sha256sum -c $AD.sha256"
echo "  Kayit: $LOG"
