#!/usr/bin/env bash
set -euo pipefail
[[ $# == 1 ]] || { echo 'Usage: cli.sh NODE'; exit 2; }
sudo docker exec -it "$1" Cli
