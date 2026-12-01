#!/usr/bin/env bash
# WARP DNS duzeltmesi 2: WARP systemd surumunu "257.8" bicimde okuyamadigi icin ("could not find '-' in version slug")
# resolved'a DNS veremiyor, sadece /etc/resolv.conf'a 127.0.2.2 yaziyor. resolved bunu global DNS olarak aliyor,
# ama Wi-Fi baglantisinin modem DNS'i (192.168.1.1, DefaultRoute=yes) de paralel soruluyor ve Turk Telekom'un
# engel cevabi (discord.com -> 2a01:358:...) kazaniyor. Flatpak (Discord) da resolved'a soruyor.
# Cozum: NetworkManager DHCP'den gelen DNS'i resolved'a vermesin (dns=none).
#   WARP acikken: tek DNS 127.0.2.2/127.0.2.3 (WARP).  WARP kapaliyken: FallbackDNS 1.1.1.1 9.9.9.9 8.8.8.8 (90-atasos.conf).
# Geri almak icin: rm /etc/NetworkManager/conf.d/91-atasos-warp-dns.conf && systemctl reload NetworkManager
# Kullanim: sudo bash /home/ata/atasos-tools/scripts/2026-11-rebuild/atasos-110-warp-dns-nm.sh
set -uo pipefail
[ "$(id -u)" -eq 0 ] || { echo "root gerekli: sudo bash $0"; exit 1; }
export PATH=/usr/sbin:/usr/bin:/sbin:/bin
F=/etc/NetworkManager/conf.d/91-atasos-warp-dns.conf
cat > $F <<'EOF'
# atasos-110: modem (DHCP) DNS'i kullanma; Turk Telekom DNS'i Discord'u engel sunucusuna yonlendiriyor.
# WARP acikken DNS = WARP (127.0.2.2), kapaliyken resolved FallbackDNS (1.1.1.1 9.9.9.9 8.8.8.8).
[main]
dns=none
EOF
echo "  yazildi: $F"
systemctl reload NetworkManager
sleep 2
for l in $(resolvectl status 2>/dev/null | sed -n 's/^Link [0-9]* (\(.*\))$/\1/p'); do
    case "$l" in CloudflareWARP|lo) ;; *) resolvectl revert "$l" 2>/dev/null && echo "  resolved: $l DNS'i temizlendi";; esac
done
resolvectl flush-caches
sleep 1
echo "--- resolvectl:"
resolvectl status 2>&1 | grep -E '^Link|Current DNS|DNS Servers|Default Route' | sed 's/^/  /'
echo "--- discord.com -> $(getent ahosts discord.com | head -1 | awk '{print $1}')   (162.159.x.x / 2606:4700:... olmali)"
