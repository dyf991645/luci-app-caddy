#!/bin/sh
# Run with a temporary module copy on OpenWrt; never touches installed services.
set -eu
modules="$1"
tests="${2:-$modules}"
root="$(mktemp -d /tmp/luci-caddy-worker-resources-XXXXXX)"
chmod 700 "$root"
printf "config manager 'config'\n option schema '3'\n" > "$root/caddy"
chmod 600 "$root/caddy"
cat > "$root/options.json" <<JSON
{"module":"$tests/notification-worker-resources.uc","modules":"$modules","root":"$root"}
JSON
ucode "$modules/notification-worker.uc" "$root/options.json"
