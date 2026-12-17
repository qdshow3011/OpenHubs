#!/bin/sh
# Skydive desktop agent launcher (macOS/Linux).
# Default: loopback only. For LAN/VPN control: ./start.sh --lan
set -eu
cd "$(dirname "$0")"
if command -v python3 >/dev/null 2>&1; then
  exec python3 skydive_agent.py "$@"
fi
echo "python3 not found; install Python 3.8+ first" >&2
exit 1
