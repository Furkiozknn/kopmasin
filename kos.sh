#!/bin/sh
# Kilidi bekleyip (gerekirse tekrar tekrar) verilen komutu çalıştırır, sonra bırakır.
cd "$(dirname "$0")"
until ./kilit.sh al >/dev/null; do sleep 15; done
sh -c "$*"
./kilit.sh birak >/dev/null
