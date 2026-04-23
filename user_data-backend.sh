#!/bin/sh
set -eu
export DEBIAN_FRONTEND=noninteractive
export NEEDRESTART_MODE=a
apt-get update -q && apt-get install -qy caddy
