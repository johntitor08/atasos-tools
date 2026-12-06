#!/usr/bin/env bash
# atasos-125: p4'e kurulan v42'nin GIRIS EKRANI (SDDM: kullanici secilemiyor) ve WiFi yetkilendirme sorunlari icin teshis.
#   p4 SALT-OKUNUR loop ile baglanir (atasos-guvenli-bagla.sh); p4'e HICBIR SEY yazilmaz.
#   Cikti: /veri/atasos-yedek/p4-teshis-<tarih>.txt (Claude okur). PAROLA BILGISI YAZILMAZ: yalniz "parola var/yok/kilitli".
# Kullanim (Konsole'da): sudo bash /home/eren/atasos-125-p4-teshis.sh
set -uo pipefail
export LC_ALL=C
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0"; exit 1; }
. "$(dirname "$(readlink -f "$0")")/atasos-guvenli-bagla.sh" || { echo "HATA: atasos-guvenli-bagla.sh yok"; exit 1; }
exec 9>/run/atasos-betik.lock
flock -n 9 || { echo "  Baska bir atasOS betigi calisiyor. Hicbir sey yapilmadi."; exit 1; }
D=/dev/nvme0n1p4
M=/mnt/atasos-p4-teshis
C=/veri/atasos-yedek/p4-teshis-$(date +%Y%m%d-%H%M).txt
[ "$(blkid -o value -s UUID $D)" = 1fd3119c-6709-4682-829e-0df8eb837ebb ] || { echo "HATA: $D beklenen v42 kurulumu degil (UUID). Hicbir sey yapilmadi."; exit 1; }
grep -q "^$D " /proc/mounts && { echo "HATA: $D zaten bagli"; exit 1; }
mkdir -p /veri/atasos-yedek
guvenli_bagla $D $M okuma || exit 1
trap 'guvenli_ayir $M' EXIT
b(){ echo; echo "===== $* ====="; }
{
b "surum"; grep -h 'PRETTY_NAME\|VERSION=' $M/etc/os-release
b "kullanicilar (uid>=1000)"; awk -F: '$3>=1000 && $3<60000{print $1, "uid="$3, "gid="$4, "ad="$5, "ev="$6, "kabuk="$7}' $M/etc/passwd
for u in $(awk -F: '$3>=1000 && $3<60000{print $1}' $M/etc/passwd); do
    p=$(awk -F: -v u=$u '$1==u{print $2}' $M/etc/shadow)
    case "$p" in '') d="BOS";; '!'*|'*'*) d="kilitli";; '$'*) d="var";; *) d="bilinmeyen";; esac
    echo "  $u: parola $d | gruplar: $(awk -F: -v u=$u '{n=split($4,a,","); for(i=1;i<=n;i++) if(a[i]==u) printf "%s ", $1}' $M/etc/group)"
    ls -ld $M/home/$u 2>&1 | sed "s|$M||"; ls -la $M/home/$u 2>/dev/null | head -12 | sed "s|$M||"
done
b "sddm ayarlari"; for f in $M/etc/sddm.conf $M/etc/sddm.conf.d/*; do [ -f "$f" ] && { echo "-- ${f#$M}"; grep -v '^\s*#' "$f" | grep .; }; done
b "sddm temasi"; ls $M/usr/share/sddm/themes/; T=$(grep -rh '^Current=' $M/etc/sddm.conf $M/etc/sddm.conf.d/ 2>/dev/null | tail -1 | cut -d= -f2); echo "tema: $T"
[ -n "$T" ] && grep -v '^\s*#' $M/usr/share/sddm/themes/$T/theme.conf 2>/dev/null | grep .
b "Xorg.0.log (giris ekraninin X sunucusu): hata/uyari + ekran + giris aygitlari"
grep -E '\(EE\)|\(WW\)|Output .* connected|DPI|Using input driver|Virtual size|modeset\(0\): .*[Mm]ode' $M/var/log/Xorg.0.log 2>/dev/null | head -60
b "gunluk: acilislar"; journalctl --directory=$M/var/log/journal --list-boots --no-pager 2>&1 | tail -5
b "gunluk: sddm / pam / polkit / NetworkManager (son acilis)"
journalctl --directory=$M/var/log/journal -b 0 --no-pager -o short-monotonic 2>/dev/null \
  | grep -iE 'sddm|pam_|polkit|NetworkManager.*(auth|secret|denied|fail)|greeter|qml|authenticat' | tail -80
b "gunluk: hatalar (son acilis)"; journalctl --directory=$M/var/log/journal -b 0 -p err --no-pager 2>/dev/null | tail -40
b "polkit kurallari"; ls -la $M/etc/polkit-1/rules.d/ $M/usr/share/polkit-1/rules.d/ 2>&1
b "NetworkManager"; ls $M/etc/NetworkManager/system-connections/ 2>&1 | sed 's/^/  baglanti: /'; grep -v '^\s*#' $M/etc/NetworkManager/NetworkManager.conf 2>/dev/null | grep .
b "kurulum gunlugu (son satirlar)"; ls $M/var/log/ | grep -i calamares; tail -30 $M/var/log/installation.log 2>/dev/null
} > "$C" 2>&1
chown eren:eren "$C"; chmod 644 "$C"
echo "  TAMAM: $C ($(wc -l < "$C") satir). p4'e yazilmadi."
