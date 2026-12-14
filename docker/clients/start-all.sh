#!/bin/sh
set -eu
cd "$(dirname "$0")"
sh memory-hermes-test/start.sh "${1:-/data1/rhole/rhole-image.tar.gz}"
sh memory-pg-ripple-http/start.sh "${1:-/data1/rhole/rhole-image.tar.gz}"
