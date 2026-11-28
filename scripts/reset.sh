#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $# == 2 && $1 =~ ^[1-5]$ && $2 =~ ^(start|complete)$ ]] || { echo 'Usage: reset.sh DAY start|complete (destroys lab)'; exit 2; }
./scripts/destroy.sh
./scripts/deploy.sh "$1" "$2"
