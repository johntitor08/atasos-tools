#!/usr/bin/env bash
# WARP DNS duzeltmesi: warp-svc acilista dbus'tan once basliyor ("Failed to ping systemd-resolved ...
# failed to connect to the system DBus"), bu yuzden DNS'i systemd-resolved'a veremiyor; sadece /etc/resolv.conf'u
# eziyor. nsswitch "resolve" ile resolved'a sordugu icin isimler hala modem DNS'inden (192.168.1.1) cozuluyor
# ve Turk Telekom engeli (discord.com -> engel sunucusu) devam ediyor.
# Cozum: warp-svc'ye dbus + systemd-resolved'dan SONRA baslama kurali (drop-in), sonra servisi yeniden baslat.
# Kullanim: sudo bash /home/ata/atasos-tools/scripts/2026-11-rebuild/atasos-109-warp-dns-dbus.sh
set -uo pipefail
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0"; exit 1; }
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
D=/etc/systemd/system/warp-svc.service.d
mkdir -p $D
cat > $D/atasos-dbus.conf <<'EOF'
# atasos-109: warp-svc DNS'i systemd-resolved'a D-Bus uzerinden verir; dbus hazir olmadan baslamasin.
# atasOS'ta /var/run -> /run symlink'i yok (bos klasor); warp-svc (zbus) varsayilan olarak
# /var/run/dbus/system_bus_socket'i ariyor. Dogru adresi acikca ver.
[Unit]
Wants=dbus.service
After=dbus.service systemd-resolved.service

[Service]
Environment=DBUS_SYSTEM_BUS_ADDRESS=unix:path=/run/dbus/system_bus_socket
EOF
echo /etc/systemd/system/warp-svc.service.d/atasos-dbus.conf >> /usr/share/atasos/warp-dosyalar.txt
sort -u -o /usr/share/atasos/warp-dosyalar.txt /usr/share/atasos/warp-dosyalar.txt
systemctl daemon-reload
systemctl restart warp-svc
for i in $(seq 1 20); do [ -S /run/cloudflare-warp/warp_service ] && break; sleep 1; done
sleep 5
echo "--- warp-svc: $(systemctl is-active warp-svc)"
journalctl -u warp-svc -b --no-pager --since '-30s' 2>/dev/null | grep -E 'dns_owner|DBus|resolved' | tail -5 | sed 's/^/  /'
echo "--- resolvectl:"
resolvectl status 2>&1 | grep -E '^Link|Current DNS|DNS Servers|DNS Domain' | sed 's/^/  /'
echo "--- discord.com -> $(getent ahosts discord.com | head -1 | awk '{print $1}')"
