#!/usr/bin/env bash
# atasos-127: Kubuntu'da kurulu Claude Desktop'i (Anthropic'in claude-desktop .deb paketi) p4'teki atasOS v42'ye kurar.
#   Kopyalanan: /usr/lib/claude-desktop (uygulama), /usr/bin/claude-desktop baglantisi, masaustu kisayolu, simgeler,
#   .mcpb/.dxt/.skill MIME turleri. chrome-sandbox root:root 4755 (Electron korumali alani; paketteki gibi).
#   Kopyalanmayan: apt deposu/anahtari, AppArmor profili, GNOME arama saglayicisi (atasOS'ta gereksiz).
#   Guncelleme: atasOS'ta kendiliginden GUNCELLENMEZ. Kubuntu'da claude-desktop guncellenince bu betigi tekrar calistir.
#   p4'e YAZAR (kullanici istegi 2026-12-06). Yalniz UUID'si v42 kurulumu olan p4'e dokunur; p2/p3/p5'e dokunulmaz.
# Kullanim (Konsole'da): sudo bash /home/eren/atasos-127-claude-desktop.sh
set -uo pipefail
export LC_ALL=C
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0"; exit 1; }
exec 9>/run/atasos-betik.lock
flock -n 9 || { echo "  Baska bir atasOS betigi calisiyor. Hicbir sey yapilmadi."; exit 1; }
D=/dev/nvme0n1p4
M=/mnt/atasos-p4-claude
S=/usr/lib/claude-desktop
SUR=$(dpkg-query -W -f='${Version}' claude-desktop 2>/dev/null)
[ -n "$SUR" ] && [ -x $S/claude-desktop ] || { echo "HATA: Kubuntu'da claude-desktop kurulu degil"; exit 1; }
dpkg --verify claude-desktop 2>/dev/null | grep -v ' c ' | grep -q . && { echo "HATA: Kubuntu'daki claude-desktop dosyalari pakettekinden farkli (dpkg --verify). Hicbir sey yapilmadi."; exit 1; }
[ "$(blkid -o value -s UUID $D)" = 1fd3119c-6709-4682-829e-0df8eb837ebb ] || { echo "HATA: $D beklenen v42 kurulumu degil (UUID). Hicbir sey yapilmadi."; exit 1; }
grep -q "^$D " /proc/mounts && { echo "HATA: $D zaten bagli; once ayir. Hicbir sey yapilmadi."; exit 1; }
mkdir -p $M
mount $D $M || { echo "HATA: $D baglanamadi"; exit 1; }
temizle(){ cd /; for m in $M/proc $M/sys $M/dev; do mountpoint -q $m && umount $m; done; umount $M 2>/dev/null || echo "  UYARI: $M ayrilamadi"; }
trap temizle EXIT
grep -q 'atasOS' $M/etc/os-release 2>/dev/null || { echo "HATA: $D'de atasOS yok"; exit 1; }
BOS=$(df -B1 --output=avail $M | tail -1); GEREK=$(du -sb $S | cut -f1)
[ "$BOS" -gt $((GEREK + 2*1024*1024*1024)) ] || { echo "HATA: p4'te yer yok ($((BOS/1024/1024)) MB bos, $((GEREK/1024/1024)) MB gerek + 2 GB pay)"; exit 1; }
echo "  Claude Desktop $SUR -> p4 (atasOS), $((GEREK/1024/1024)) MB"

# 1) uygulama klasoru (eski kopya varsa yenisiyle degisir; yalniz bu klasor)
rsync -a --delete $S/ $M$S/ || { echo "HATA: kopyalama basarisiz"; exit 1; }
chown root:root $M$S/chrome-sandbox && chmod 4755 $M$S/chrome-sandbox
ln -sfn ../lib/claude-desktop/claude-desktop $M/usr/bin/claude-desktop
[ -x $M$S/resources/bin/ccd ] && ln -sfn ../lib/claude-desktop/resources/bin/ccd $M/usr/bin/ccd
# 2) kisayol, simgeler, pixmap (paket listesinden; yalniz duz dosyalar)
n=0
while read -r f; do
    case "$f" in /usr/share/applications/*|/usr/share/icons/*|/usr/share/pixmaps/*) ;; *) continue ;; esac
    [ -f "$f" ] && [ ! -L "$f" ] || continue
    install -D -m 644 "$f" "$M$f" && n=$((n+1))
done < <(dpkg -L claude-desktop)
echo "  kisayol + simge: $n dosya"
# 2b) %200 olcek: menu girdisi 'env GDK_SCALE=1' ile baslasin (atasos-hidpi.sh GDK_SCALE=2 + Xft.dpi 192 verir, Electron
#     ikisini carpip 4x acilir; ayrinti claude-desktop tarifinde). Betik her calistiginda paketin dosyasi yeniden kopyalandigi
#     icin her seferinde uygulanir; sag tik eylemleri (claude://...) korunur, yalniz komutun onune ek gelir.
for d in $M/usr/share/applications/com.anthropic.Claude*.desktop; do
    [ -f "$d" ] || continue
    sed -i '/^Exec=[^ ]*claude-desktop/ s|^Exec=|Exec=env GDK_SCALE=1 |' "$d"
    if grep '^Exec=' "$d" | grep 'claude-desktop' | grep -qv '^Exec=env GDK_SCALE=1 '; then
        echo "  UYARI: ${d#$M} Exec satirlarina GDK_SCALE=1 eklenemedi (Claude %200'de 4x acilabilir)"
    else
        echo "  olcek: ${d#$M} -> env GDK_SCALE=1 ($(grep -c '^Exec=' "$d") Exec satiri)"
    fi
done
# 3) MIME turleri
[ -f $S/resources/linux-mime/com.anthropic.Claude.xml ] && install -D -m 644 $S/resources/linux-mime/com.anthropic.Claude.xml $M/usr/share/mime/packages/com.anthropic.Claude.xml
printf 'claude-desktop %s (Kubuntu paketinden, atasos-127, %s)\n' "$SUR" "$(date +%F)" > $M$S/ATASOS-KAYNAK

# 4) atasOS icinde: kutuphane denetimi + onbellekler
mount --bind /dev $M/dev; mount -t proc proc $M/proc; mount -t sysfs sysfs $M/sys
cr(){ chroot $M /usr/bin/env -i HOME=/root LC_ALL=C PATH=/usr/bin:/usr/sbin:/bin:/sbin "$@"; }
EKSIK=$(cr sh -c "ldd $S/claude-desktop $S/*.so 2>/dev/null | grep 'not found' | sort -u")
[ -z "$EKSIK" ] && echo "  eksik kutuphane yok (atasOS icinde ldd)" || { echo "  EKSIK KUTUPHANE:"; echo "$EKSIK" | sed 's/^/    /'; }
cr sh -c 'command -v update-mime-database >/dev/null && update-mime-database /usr/share/mime; command -v update-desktop-database >/dev/null && update-desktop-database -q /usr/share/applications; command -v gtk-update-icon-cache >/dev/null && gtk-update-icon-cache -qf /usr/share/icons/hicolor; true'
[ "$(stat -c '%U %a' $M$S/chrome-sandbox)" = "root 4755" ] && echo "  chrome-sandbox: root 4755" || echo "  UYARI: chrome-sandbox izni beklenen degil"
echo "  surum dosyasi (atasOS icinde): $(head -c 80 $M$S/version 2>/dev/null)"
sync
[ -z "$EKSIK" ] && echo "  TAMAM. atasOS'ta uygulama menusunde 'Claude' var." || { echo "  Kuruldu ama eksik kutuphane var; bana goster."; exit 1; }
