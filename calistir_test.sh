#!/bin/sh
# Mantık testlerini pencere açmadan koşar. Ortak kilidi alır ve bırakır.
cd "$(dirname "$0")"
./kilit.sh al || exit 2
godot --headless --path . -s res://testler/calistir.gd 2>&1 | grep -v "^$" | tail -n ${1:-40}
./kilit.sh birak
