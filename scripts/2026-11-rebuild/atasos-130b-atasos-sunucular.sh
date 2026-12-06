#!/usr/bin/env bash
# atasos-130b (KUBUNTU'dan, root): oyun sunuculari + tunelleri p4'teki atasOS'a kurar (130a'dan SONRA).
#   - cloudflared, playit, playit-cli, tunel betikleri -> atasOS ~/.local/bin; gh -> /usr/local/bin/gh
#   - giris bilgileri (kullanici karari 2026-12-06): gh (130a'nin aldigi belirtec + hosts/config.yml), playit.toml,
#     oyun-web-gist-id -> atasOS ~/.config (izin 600, sahibi eren). Gecici belirtec dosyasi sonra SILINIR.
#   - sunucu klasorleri ve kayitlar: /veri/sunucular'a baglanti (Kubuntu ile ORTAK, ayni anda tek sistem acik)
#   - Kubuntu'daki kullanici servisleri atasOS'ta SISTEM servisi olur (User=eren, oturum acmadan baslar, /veri bekler):
#     oyun-<ad>.service + oyun-playit-bekci.timer; acilista etkin.
#   p4'e YAZAR (yalniz UUID'si v42 kurulumu olan p4). p2/p3/p5'e yazmaz.
# Kullanim (Konsole'da): sudo bash /home/eren/atasos-130b-atasos-sunucular.sh
set -uo pipefail
export LC_ALL=C
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0"; exit 1; }
exec 9>/run/atasos-betik.lock
flock -n 9 || { echo "  Baska bir atasOS betigi calisiyor. Hicbir sey yapilmadi."; exit 1; }
D=/dev/nvme0n1p4; M=/mnt/atasos-p4-sunucu; KH=/home/eren
[ "$(blkid -o value -s UUID $D)" = 1fd3119c-6709-4682-829e-0df8eb837ebb ] || { echo "HATA: $D beklenen v42 kurulumu degil. Hicbir sey yapilmadi."; exit 1; }
grep -q "^$D " /proc/mounts && { echo "HATA: $D zaten bagli"; exit 1; }
for s in belowhell kadim-diyar mycity nakavt pil-avi; do
    [ -L $KH/.local/share/$s-sunucu ] || { echo "HATA: once atasos-130a calismali ($KH/.local/share/$s-sunucu baglanti degil). Hicbir sey yapilmadi."; exit 1; }
done
mkdir -p $M; mount $D $M || { echo "HATA: $D baglanamadi"; exit 1; }
temizle(){ cd /; for m in $M/proc $M/sys $M/dev; do mountpoint -q $m && umount $m; done; umount $M 2>/dev/null || echo "  UYARI: $M ayrilamadi"; }
trap temizle EXIT
grep -q atasOS $M/etc/os-release || { echo "HATA: p4'te atasOS yok"; exit 1; }
AH=$M/home/eren; [ -d $AH ] || { echo "HATA: atasOS'ta /home/eren yok"; exit 1; }
AU=$(awk -F: '$1=="eren"{print $3":"$4}' $M/etc/passwd); [ -n "$AU" ] || { echo "HATA: atasOS'ta eren yok"; exit 1; }
grep -q 'UUID=da6d2d2f-b9b3-41e5-9de9-f7cfeebfe291 /veri ' $M/etc/fstab || { echo "HATA: atasOS fstab'da /veri yok (atasos-128)"; exit 1; }

echo "########## 1/4  PROGRAMLAR ##########"
install -d -o ${AU%:*} -g ${AU#*:} $AH/.local $AH/.local/bin $AH/.local/share $AH/.local/share/godot $AH/.local/share/godot/app_userdata $AH/.local/state $AH/.local/state/playit $AH/.config
for f in cloudflared playit playit-cli belowhell-web-tunel.sh kadim-diyar-web-tunel.sh mycity-web-tunel.sh nakavt-web-tunel.sh pil-avi-web-tunel.sh; do
    install -m 755 -o ${AU%:*} -g ${AU#*:} $KH/.local/bin/$f $AH/.local/bin/$f || { echo "HATA: $f"; exit 1; }
done
# bekci: atasOS'ta playit SISTEM servisi (oyun-playit) -> yeniden baslatma komutu degisir
sed 's|systemctl --user restart playit.service|systemctl restart oyun-playit.service|' $KH/.local/bin/playit-bekci.sh > $AH/.local/bin/playit-bekci.sh
chmod 755 $AH/.local/bin/playit-bekci.sh; chown ${AU} $AH/.local/bin/playit-bekci.sh
install -m 755 /usr/bin/gh $M/usr/local/bin/gh
echo "  cloudflared, playit, tunel betikleri -> ~/.local/bin; gh -> /usr/local/bin/gh"

echo
echo "########## 2/4  GIRIS BILGILERI (600, gosterilmez) ##########"
install -d -m 700 -o ${AU%:*} -g ${AU#*:} $AH/.config/gh $AH/.config/playit_gg
install -m 600 -o ${AU%:*} -g ${AU#*:} $KH/.config/playit_gg/playit.toml $AH/.config/playit_gg/playit.toml
install -m 644 -o ${AU%:*} -g ${AU#*:} $KH/.config/oyun-web-gist-id $AH/.config/oyun-web-gist-id
install -m 600 -o ${AU%:*} -g ${AU#*:} $KH/.config/gh/config.yml $AH/.config/gh/config.yml
TK=$KH/.cache/atasos-130/gh-token
if [ -s $TK ]; then
    python3 -I - "$KH/.config/gh/hosts.yml" "$TK" "$AH/.config/gh/hosts.yml" <<'PY' || { echo "HATA: gh hosts.yml yazilamadi"; exit 1; }
import sys, os
kaynak, tk, hedef = sys.argv[1:4]
tok = open(tk).read().strip()
satirlar = open(kaynak).read().splitlines()
out = []; eklendi = False
for s in satirlar:
    out.append(s)
    if s.rstrip() == 'github.com:' and not eklendi:
        out.append('    oauth_token: ' + tok); eklendi = True
assert eklendi
fd = os.open(hedef, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
os.write(fd, ('\n'.join(out) + '\n').encode()); os.close(fd)
PY
    chown ${AU} $AH/.config/gh/hosts.yml; chmod 600 $AH/.config/gh/hosts.yml
    rm -f $TK; rmdir $KH/.cache/atasos-130 2>/dev/null
    echo "  gh girisi atasOS'a kondu (hosts.yml 600); gecici belirtec dosyasi silindi"
else
    install -m 600 -o ${AU%:*} -g ${AU#*:} $KH/.config/gh/hosts.yml $AH/.config/gh/hosts.yml
    echo "  UYARI: belirtec yok; atasOS'ta bir kez 'gh auth login' gerekecek"
fi
echo "  playit.toml, oyun-web-gist-id, gh config -> atasOS ~/.config"

echo
echo "########## 3/4  ORTAK SUNUCU KLASORLERI (/veri/sunucular) ##########"
for s in belowhell kadim-diyar mycity nakavt pil-avi; do
    l=$AH/.local/share/$s-sunucu; [ -e "$l" ] && [ ! -L "$l" ] && mv "$l" "$l.yedek-130"
    ln -sfn /veri/sunucular/sunucu/$s "$l"; chown -h ${AU} "$l"
done
for o in "Below Hell" "Kadim Diyar Online" "MyCity Online" "Nakavt Online" "Pil Avı"; do
    l="$AH/.local/share/godot/app_userdata/$o"; [ -e "$l" ] && [ ! -L "$l" ] && mv "$l" "$l.yedek-130"
    ln -sfn "/veri/sunucular/userdata/$o" "$l"; chown -h ${AU} "$l"
done
echo "  ~/.local/share/*-sunucu ve godot/app_userdata/<oyun> -> /veri/sunucular (Kubuntu ile ortak)"

echo
echo "########## 4/4  SISTEM SERVISLERI ##########"
python3 -I - "$KH/.config/systemd/user" "$M/etc/systemd/system" <<'PY' || { echo "HATA: servisler yazilamadi"; exit 1; }
import sys, os, re
kaynak, hedef = sys.argv[1], sys.argv[2]
adlar = ['belowhell-sunucu','belowhell-web-tunel','kadim-diyar-sunucu','kadim-diyar-web-tunel','mycity-sunucu',
         'mycity-web-tunel','nakavt-sunucu','nakavt-web-tunel','pil-avi-sunucu','pil-avi-web-tunel','playit']
def cevir(t):
    for a in adlar: t = re.sub(r'(?<![\w-])' + re.escape(a) + r'\.service', 'oyun-' + a + '.service', t)
    t = t.replace('%h', '/home/eren').replace('%t/playit.sock', '/run/oyun-playit/playit.sock')
    return t
for a in adlar:
    t = cevir(open(os.path.join(kaynak, a + '.service')).read())
    t = t.replace('[Unit]\n', '[Unit]\nRequiresMountsFor=/veri\nWants=network-online.target\n', 1)
    ek = 'User=eren\nEnvironment=HOME=/home/eren\n' + ('RuntimeDirectory=oyun-playit\n' if a == 'playit' else '')
    t = t.replace('[Service]\n', '[Service]\n' + ek, 1)
    t = re.sub(r'WantedBy=default\.target', 'WantedBy=multi-user.target', t)
    open(os.path.join(hedef, 'oyun-' + a + '.service'), 'w').write('# atasos-130b: Kubuntu kullanici servisinden (' + a + '); /veri/sunucular ortak\n' + t)
open(os.path.join(hedef, 'oyun-playit-bekci.service'), 'w').write(
    '# atasos-130b\n[Unit]\nDescription=playit tuneli bekcisi (takilirsa yeniden baslatir)\n[Service]\nType=oneshot\n'
    'Environment=HOME=/home/eren\nExecStart=/home/eren/.local/bin/playit-bekci.sh\n')
open(os.path.join(hedef, 'oyun-playit-bekci.timer'), 'w').write(
    '# atasos-130b\n[Unit]\nDescription=playit bekcisini 5 dakikada bir calistir\n[Timer]\nOnBootSec=2min\nOnUnitActiveSec=5min\n[Install]\nWantedBy=timers.target\n')
PY
mkdir -p $M/etc/systemd/system/multi-user.target.wants $M/etc/systemd/system/timers.target.wants
for f in $M/etc/systemd/system/oyun-*.service; do
    n=$(basename $f); [ $n = oyun-playit-bekci.service ] && continue
    ln -sfn /etc/systemd/system/$n $M/etc/systemd/system/multi-user.target.wants/$n
done
ln -sfn /etc/systemd/system/oyun-playit-bekci.timer $M/etc/systemd/system/timers.target.wants/oyun-playit-bekci.timer
mount --bind /dev $M/dev; mount -t proc proc $M/proc; mount -t sysfs sysfs $M/sys
cr(){ chroot $M /usr/bin/env -i LC_ALL=C PATH=/usr/local/bin:/usr/bin:/usr/sbin:/bin:/sbin "$@"; }
V=$(cr systemd-analyze verify /etc/systemd/system/oyun-*.service /etc/systemd/system/oyun-playit-bekci.timer 2>&1 | grep -vE 'not found|Failed to open|No such file|/veri' | head -8)
[ -z "$V" ] && echo "  systemd-analyze verify: sorun yok" || { echo "  systemd-analyze uyarilari:"; echo "$V" | sed 's/^/    /'; }
E=$(cr sh -c 'for b in /usr/local/bin/gh /home/eren/.local/bin/cloudflared /home/eren/.local/bin/playit; do ldd $b 2>&1 | grep "not found"; done; for b in /veri/*; do :; done' )
[ -z "$E" ] && echo "  gh/cloudflared/playit: eksik kutuphane yok" || { echo "  EKSIK: $E"; }
for b in BelowHell KadimDiyar MyCityOnline NakavtOnline PilAvi; do
    f=$(ls /veri/sunucular/sunucu/*/$b.x86_64 2>/dev/null | head -1); [ -n "$f" ] || continue
    cp "$f" $M/tmp/denetim.x86_64; e=$(cr ldd /tmp/denetim.x86_64 2>&1 | grep 'not found'); rm -f $M/tmp/denetim.x86_64
    [ -z "$e" ] && echo "  $b: eksik kutuphane yok" || echo "  $b EKSIK: $e"
done
ls $M/etc/systemd/system/multi-user.target.wants/ | grep -c '^oyun-' | sed 's/^/  acilista etkin servis: /'
sync
echo
echo "  TAMAM. atasOS'u acinca sunucular ve tuneller kendiliginden baslar (oturum acmadan)."
echo "  Durum (atasOS'ta): systemctl status 'oyun-*'   |  gunluk: journalctl -u oyun-mycity-sunucu -n 30"
