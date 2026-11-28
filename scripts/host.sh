#!/usr/bin/env bash
set -euo pipefail
[[ $# == 1 && $1 =~ ^Host[123]$ ]] || { echo 'Usage: host.sh Host1|Host2|Host3'; exit 2; }
sudo docker exec -it "clab-vxlan-training-$1" sh
