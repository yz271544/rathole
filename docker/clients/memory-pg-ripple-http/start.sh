#!/bin/sh
set -eu
cd "$(dirname "$0")"

image=rhole:v0.5.0-17-ga292f7e-dirty
archive=${1:-/data1/rhole/rhole-image.tar.gz}
expected=8b3d3c8cbdcb1228a99d02989eab33f47fb8afc1579a2c73a4eed0aaccb8ada6

if ! docker image inspect "$image" >/dev/null 2>&1; then
    if [ ! -f "$archive" ]; then
        echo "Image missing. Upload rhole-image.tar.gz to $archive, then rerun $0."
        exit 1
    fi
    printf '%s  %s\n' "$expected" "$archive" | sha256sum -c -
    docker load -i "$archive"
fi

docker network inspect memory-pg-ripple-http_default >/dev/null
test -f client.toml
docker compose config --quiet
docker compose up -d --pull never
docker compose ps
docker compose logs --tail 30
