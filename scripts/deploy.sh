#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $# == 2 && $1 =~ ^[1-5]$ && $2 =~ ^(start|complete)$ ]] || { echo 'Usage: deploy.sh DAY start|complete'; exit 2; }
if [[ -d clab-vxlan-training ]] || [[ -n $(sudo docker ps -aq --filter name=^/clab-vxlan-training-) ]]; then
 echo 'Existing lab detected. Run scripts/destroy.sh first.'; exit 1
fi
sudo containerlab deploy -t "labs/day$1-$2.clab.yml"
