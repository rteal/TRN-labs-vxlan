#!/usr/bin/env bash
set -euo pipefail
[[ $# == 1 && $1 =~ ^[1-5]$ ]] || { echo 'Usage: validate.sh DAY (completed checkpoint)'; exit 2; }
for n in Spine1 Spine2 Leaf1 Leaf2 Leaf3 Border1 Border2; do
 echo "=== $n underlay ==="
 sudo docker exec "clab-vxlan-training-$n" Cli -p 15 -c 'show ip bgp summary'
 if (( $1 >= 2 )); then sudo docker exec "clab-vxlan-training-$n" Cli -p 15 -c 'show bgp evpn summary'; fi
done
sudo docker exec clab-vxlan-training-Host1 ping -c 3 -W 2 192.168.10.12
if (( $1 >= 3 )); then dst=192.168.20.13; else dst=192.168.10.13; fi
sudo docker exec clab-vxlan-training-Host1 ping -c 3 -W 2 "$dst"
if (( $1 >= 4 )); then sudo docker exec clab-vxlan-training-Host1 ping -c 3 -W 2 172.16.100.1; fi
if (( $1 == 5 )); then sudo docker exec clab-vxlan-training-Host2 cat /proc/net/bonding/bond0; fi
