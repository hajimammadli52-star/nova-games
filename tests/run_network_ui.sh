#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
profiles=$(mktemp -d)
server=
trap '[ -z "$server" ] || kill "$server" 2>/dev/null || true; rm -rf "$profiles"' EXIT
mkdir -p "$profiles/server" "$profiles/client"
XDG_DATA_HOME="$profiles/server" godot --headless --path . -s net/server.gd > "$profiles/server.log" 2>&1 &
server=$!
python3 - "$server" <<'PY'
import os
import socket
import sys
import time

for _ in range(50):
    os.kill(int(sys.argv[1]), 0)
    try:
        with socket.create_connection(("127.0.0.1", 28472), timeout=0.1):
            break
    except OSError:
        time.sleep(0.1)
else:
    sys.exit("The local game server did not open TCP port 28472")
PY
export XDG_DATA_HOME="$profiles/client" NOVA_NETWORK_UI_TEST=1
if [ -n "${NOVA_SCREENSHOTS:-}" ]; then
    mkdir -p "$NOVA_SCREENSHOTS"
    timeout 60 godot --resolution "${NOVA_RESOLUTION:-960x540}" --audio-driver Dummy --path . -s tests/network_ui_test.gd
else
    timeout 60 godot --headless --path . -s tests/network_ui_test.gd
fi
