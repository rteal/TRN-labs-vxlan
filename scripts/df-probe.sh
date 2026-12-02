#!/usr/bin/env bash
# Instructor-supervised Day 5 probe; use only from the completed Day 5 state.
set -euo pipefail
cd "$(dirname "$0")/.."
sudo -v
mkdir -p captures
# Refuse if the temporary host interface already exists.
if sudo docker exec Host3 ip link show eth1.10 >/dev/null 2>&1; then
  echo 'eth1.10 exists; stop and ask instructor.'; exit 1
fi
cleanup() {
  sudo docker exec Host3 ip link del eth1.10 2>/dev/null || true
  sudo docker exec Leaf3 Cli -p 15 -c $'configure terminal\ninterface Ethernet3\nswitchport mode access\nswitchport access vlan 20\nno switchport trunk native vlan\nno switchport trunk allowed vlan\nend' || echo 'Restore Leaf3 Ethernet3 to access VLAN 20 manually.'
}
trap cleanup EXIT
sudo docker exec Leaf3 Cli -p 15 -c $'configure terminal\ninterface Ethernet3\nswitchport trunk native vlan 20\nswitchport trunk allowed vlan 10,20\nswitchport mode trunk\nend'
sudo docker exec Host3 ip link add link eth1 name eth1.10 type vlan id 10
sudo docker exec Host3 ip addr add 192.168.10.13/24 dev eth1.10
sudo docker exec Host3 ip link set eth1.10 up
for iface in eth1 eth2; do
  sudo docker exec Host2 timeout 8 tcpdump -U -ni "$iface" -s 0 -w - arp > "captures/day5-df-$iface.pcap" &
  pids+=("$!")
done
sleep 2
sudo docker exec Host3 ping -I eth1.10 -c 1 -W 2 192.168.10.254 || true
for pid in "${pids[@]}"; do wait "$pid" || true; done
for iface in eth1 eth2; do
  echo "=== $iface ==="
  sudo tcpdump -nn -e -r "captures/day5-df-$iface.pcap" || echo 'Capture unavailable.'
done
