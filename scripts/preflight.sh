#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
command -v containerlab; command -v docker
sudo docker image inspect ceos:4.33.11.2M >/dev/null
sudo modprobe bonding
sudo docker build -t vxlan-host:1.0 -f Dockerfile.host .
sudo docker network ls
printf 'Confirm 172.30.30.0/24 is free; destroy any previous training lab first.\n'
