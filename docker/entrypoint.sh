#!/bin/sh
# Starts the core. The data folder is the volume /var/lib/bluegate-vpn.
# The first start opens the panel and the proxy to the network
# (bluegate-vpn-core -setup-server) and prints the logins.
set -eu

data=/var/lib/bluegate-vpn
mkdir -p "$data"
if [ ! -f "$data/config.json" ]; then
  bluegate-vpn-core -data-dir "$data" -setup-server=-
fi
exec bluegate-vpn-core -plain -data-dir "$data"
