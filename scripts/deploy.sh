#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $# == 2 && $1 =~ ^[1-5]$ && $2 =~ ^(start|complete|asymmetric)$ ]] || { echo 'Usage: deploy.sh DAY start|complete (or 3 asymmetric)'; exit 2; }
[[ $2 != asymmetric || $1 == 3 ]] || { echo "asymmetric is only valid on Day 3"; exit 2; }
# Container names are global when prefix is empty.
for node in Spine1 Spine2 Leaf1 Leaf2 Leaf3 Border1 Border2 ExtRTR Host1 Host2 Host3; do
 if [[ -n $(sudo docker ps -aq --filter "name=^/${node}$")$(sudo docker ps -aq --filter "name=^/clab-vxlan-training-${node}$") ]]; then
  echo "Existing container name conflict: $node. Remove the old lab or resolve the conflict first."; exit 1
 fi
done
sudo containerlab deploy -t "labs/day$1-$2.clab.yml"
