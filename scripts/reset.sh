#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $# == 2 && $1 =~ ^[1-5]$ && $2 =~ ^(start|complete|asymmetric)$ ]] || { echo 'Usage: reset.sh DAY start|complete (or 3 asymmetric) (destroys lab)'; exit 2; }
[[ $2 != asymmetric || $1 == 3 ]] || { echo "asymmetric is only valid on Day 3"; exit 2; }
./scripts/destroy.sh
./scripts/deploy.sh "$1" "$2"
