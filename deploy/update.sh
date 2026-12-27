#!/bin/sh
# Run on the Pi from a separate staging directory as the normal service user.
set -eu
umask 077
cd "$(dirname "$0")"
live="$HOME/ascend"
[ "$(uname -m)" = aarch64 ] || { echo "Expected a 64-bit ARM Pi"; exit 1; }
[ "$(pwd -P)" != "$(realpath "$live")" ] || { echo "Stage outside ~/ascend"; exit 1; }
for f in ascend.arm64 ascend.pck server.cfg start.sh; do
    [ -f "$live/$f" ] || { echo "Missing installed file $live/$f"; exit 1; }
done
sha256sum -c SHA256SUMS
chmod u+x ascend.arm64
# No network socket, config changes or changes to the running instance.
./ascend.arm64 --headless --audio-driver Dummy -- --server --verify-server

service_active=no
if systemctl --user is-active --quiet ascend.service; then
    service_active=yes
    systemctl --user stop ascend.service
fi
exec 9>"$live/server.lock"
flock -n 9 || { echo "Stop the manual server with ~/ascend/stop.sh and retry"; exit 1; }
backup=$(mktemp -d "$HOME/ascend-previous.XXXXXXXX")
echo "Previous release saved in $backup"
cp -p "$live/ascend.arm64" "$live/ascend.pck" "$backup/"
install -m 750 ascend.arm64 "$live/ascend.arm64.new"
install -m 640 ascend.pck "$live/ascend.pck.new"
mv -f "$live/ascend.arm64.new" "$live/ascend.arm64"
mv -f "$live/ascend.pck.new" "$live/ascend.pck"
flock -u 9
exec 9>&-
if [ "$service_active" = yes ]; then
    systemctl --user start ascend.service
    systemctl --user status ascend.service --no-pager
else
    echo "Update complete. Start manually with ~/ascend/start.sh"
fi
