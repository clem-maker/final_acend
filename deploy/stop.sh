#!/bin/sh
set -eu
cd "$(dirname "$0")"
pid=$(cat server.pid)
case "$pid" in ''|*[!0-9]*) exit 1;; esac
[ "$pid" -gt 1 ] && [ "$(readlink -f "/proc/$pid/exe")" = "$(realpath ./ascend.arm64)" ] || { echo 'No matching server process'; exit 1; }
kill -TERM "$pid"
