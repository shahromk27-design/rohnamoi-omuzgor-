#!/bin/sh
cd "$(dirname "$0")" || exit 1
exec python3 server/server.py --port 8765 --open
