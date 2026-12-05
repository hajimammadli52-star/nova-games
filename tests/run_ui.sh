#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
profile=$(mktemp -d)
trap 'rm -rf "$profile"' EXIT
export XDG_DATA_HOME="$profile"
for phase in first continue_battle resume; do
    if [ -n "${NOVA_SCREENSHOTS:-}" ]; then
        mkdir -p "$NOVA_SCREENSHOTS"
        godot --resolution "${NOVA_RESOLUTION:-960x540}" --audio-driver Dummy --path . --script res://tests/ui_acceptance.gd -- "$phase"
    else
        timeout 180 godot --headless --path . --script res://tests/ui_acceptance.gd -- "$phase"
    fi
done
