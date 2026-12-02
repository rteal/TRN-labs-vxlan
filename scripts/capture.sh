#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $# == 2 && $1 =~ ^Leaf[123]$ && $2 =~ ^[A-Za-z0-9_-]+$ ]] || { echo 'Usage: capture.sh LeafN LABEL'; exit 2; }
mkdir -p captures
sudo -v
for iface in eth1 eth2; do
  sudo docker exec "$1" timeout 20 tcpdump -U -ni "$iface" -s 0 -w - 'udp dst port 4789' > "captures/$2-$iface.pcap" &
  pids+=("$!")
done
for pid in "${pids[@]}"; do wait "$pid" || true; done
for iface in eth1 eth2; do
  echo "=== $2-$iface ==="
  sudo tcpdump -nn -e -vv -r "captures/$2-$iface.pcap" || echo 'Capture unavailable; ask instructor.'
done
