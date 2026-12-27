#!/bin/sh
set -eu
cd "$(dirname "$0")"
umask 077
exec 9>server.lock
flock -n 9 || { echo 'ASCEND is already running'; exit 1; }
echo "$$" > server.pid
exec ./ascend.arm64 --headless --audio-driver Dummy --max-fps 60 -- --server --config "$PWD/server.cfg"
