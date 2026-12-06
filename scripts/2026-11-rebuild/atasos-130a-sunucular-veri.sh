#!/usr/bin/env bash
# atasos-130a (KUBUNTU, normal kullanici, sudo YOK): oyun sunucularini ve kayit verilerini /veri/sunucular'a tasir,
#   eski yerlerine baglanti (symlink) koyar -> Kubuntu ve atasOS AYNI dunyalari kullanir (ayni anda tek sistem acik).
#   Tasinanlar: ~/.local/share/{belowhell,kadim-diyar,mycity,nakavt,pil-avi}-sunucu (sunucu programlari)
#               ~/.local/share/godot/app_userdata/{Below Hell,Kadim Diyar Online,MyCity Online,Nakavt Online,Pil Avı} (kayitlar)
#   Guvenlik: kopya once DOGRULANIR (diff -r), asil klasor SILINMEZ: <ad>.yedek-130 olarak kalir (sonra elle silinebilir).
#   Sunucular tasima sirasinda kisa sure durur; sonunda yeniden baslatilir ve calistigi denetlenir.
#   Ayrica atasos-130b icin GitHub giris belirteci (gh auth token) ~/.cache/atasos-130/gh-token'a (600) yazilir; EKRANA YAZILMAZ.
# Kullanim: bash /home/eren/atasos-130a-sunucular-veri.sh
set -uo pipefail
export LC_ALL=C
[ "$(id -u)" -ne 0 ] || { echo "root olarak calistirma: bash $0"; exit 1; }
mountpoint -q /veri || { echo "HATA: /veri bagli degil"; exit 1; }
H=/veri/sunucular
SUN=(belowhell kadim-diyar mycity nakavt pil-avi)
OYUN=("Below Hell" "Kadim Diyar Online" "MyCity Online" "Nakavt Online" "Pil Avı")
TUNEL=(belowhell-web-tunel kadim-diyar-web-tunel mycity-web-tunel nakavt-web-tunel pil-avi-web-tunel playit)
SUNUCU=(belowhell-sunucu kadim-diyar-sunucu mycity-sunucu nakavt-sunucu pil-avi-sunucu)
UD=$HOME/.local/share/godot/app_userdata

echo "########## 1/4  GITHUB BELIRTECI (atasOS icin; gosterilmez) ##########"
mkdir -p ~/.cache/atasos-130 && chmod 700 ~/.cache/atasos-130
( umask 077; gh auth token > ~/.cache/atasos-130/gh-token 2>/dev/null )
[ -s ~/.cache/atasos-130/gh-token ] && echo "  belirtec alindi ($(wc -c < ~/.cache/atasos-130/gh-token) bayt, ~/.cache/atasos-130/gh-token, izin 600)" \
    || { rm -f ~/.cache/atasos-130/gh-token; echo "  UYARI: gh belirteci alinamadi; atasOS'ta 'gh auth login' gerekecek"; }

echo
echo "########## 2/4  SUNUCULAR DURDURULUYOR ##########"
baslat(){ systemctl --user start "${SUNUCU[@]/%/.service}" "${TUNEL[@]/%/.service}" playit-bekci.timer 2>/dev/null; }
trap 'echo "  (cikista sunucular yeniden baslatiliyor)"; baslat' EXIT
systemctl --user stop playit-bekci.timer "${TUNEL[@]/%/.service}" "${SUNUCU[@]/%/.service}"
for s in "${SUNUCU[@]}" "${TUNEL[@]}"; do systemctl --user is-active -q $s.service && { echo "HATA: $s durmadi"; exit 1; }; done
echo "  11 servis durdu"

echo
echo "########## 3/4  /veri/sunucular'A TASINIYOR ##########"
mkdir -p "$H/sunucu" "$H/userdata"
tasi(){ # $1 kaynak klasor, $2 hedef
    local k="$1" h="$2"
    if [ -L "$k" ]; then echo "  zaten baglanti: $k -> $(readlink "$k")"; return 0; fi
    [ -d "$k" ] || { echo "  yok, atlandi: $k"; return 0; }
    [ -e "$h" ] && { echo "HATA: hedef zaten var: $h"; exit 1; }
    cp -a "$k" "$h" || { echo "HATA: kopyalanamadi: $k"; exit 1; }
    diff -r "$k" "$h" >/dev/null || { echo "HATA: kopya farkli: $k"; exit 1; }
    mv "$k" "$k.yedek-130" && ln -s "$h" "$k" || { echo "HATA: baglanti kurulamadi: $k"; exit 1; }
    echo "  $k -> $h ($(du -sh "$h" | cut -f1)); eski klasor: $k.yedek-130"
}
for s in "${SUN[@]}"; do tasi "$HOME/.local/share/$s-sunucu" "$H/sunucu/$s"; done
for o in "${OYUN[@]}"; do tasi "$UD/$o" "$H/userdata/$o"; done

echo
echo "########## 4/4  SUNUCULAR BASLATILIYOR ##########"
trap - EXIT
baslat; sleep 8
H1=0
for s in "${SUNUCU[@]}" "${TUNEL[@]}"; do
    systemctl --user is-active -q $s.service && echo "  calisiyor: $s" || { echo "  CALISMIYOR: $s <<<"; H1=1; }
done
systemctl --user is-active -q playit-bekci.timer && echo "  calisiyor: playit-bekci.timer"
[ $H1 = 0 ] && echo "  TAMAM. Simdi: sudo bash /home/eren/atasos-130b-atasos-sunucular.sh" || echo "  Bir servis calismiyor; bana goster (journalctl --user -u <servis> -n 30)."
