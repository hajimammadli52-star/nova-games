#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
: "${1:?Provide an absolute web output directory}"
mkdir -p "$1"
godot --headless --path . --export-release Web "$1/index.html"
cp web-account/account.js web-account/account.css web-account/cloud-store.mjs "$1/"
if [ -n "${FIREBASE_WEB_CONFIG:-}" ]; then
  cp "$FIREBASE_WEB_CONFIG" "$1/firebase-config.json"
fi
