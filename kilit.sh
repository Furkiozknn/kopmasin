#!/bin/sh
# _ortak/kilit.ps1 ile ayni protokol (ayni kilit klasoru, 700 MB bos bellek esigi,
# 10 dk bayat kilit, 15 dk bekleme). Bu makinede .ps1 calistirmak yurutme ilkesiyle
# kapali oldugu icin kabuk surumu kullaniliyor.
#   ./kilit.sh al | birak | durum
KD="$(cd "$(dirname "$0")/.." && pwd)/_ortak/kilit"
KIM="halatli-arabalar"
bos_mb() {
	powershell -NoProfile -Command "[math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory/1KB)" 2>/dev/null | tr -d '\r\n '
}
sahip() { [ -f "$KD/sahip.txt" ] && sed 's/^\xEF\xBB\xBF//' "$KD/sahip.txt" | tr -d '\r\n ' ; }
case "$1" in
durum)
	if [ -d "$KD" ]; then echo "KILITLI sahip=$(sahip) yas=$(( $(date +%s) - $(stat -c %Y "$KD") ))sn bosMB=$(bos_mb)"; else echo "BOS bosMB=$(bos_mb)"; fi ;;
birak)
	if [ -d "$KD" ]; then
		s="$(sahip)"
		if [ "$s" = "$KIM" ] || [ -z "$s" ]; then rm -rf "$KD"; echo BIRAKILDI; else echo "BASKASININ sahip=$s"; exit 1; fi
	else echo "ZATEN BOS"; fi ;;
al)
	bitis=$(( $(date +%s) + 900 ))
	while [ "$(date +%s)" -lt "$bitis" ]; do
		if [ -d "$KD" ]; then
			yas=$(( $(date +%s) - $(stat -c %Y "$KD") ))
			[ "$yas" -gt 600 ] && rm -rf "$KD"
		fi
		if [ ! -d "$KD" ]; then
			b="$(bos_mb)"
			if [ "${b:-0}" -ge 700 ] && mkdir "$KD" 2>/dev/null; then
				printf '%s' "$KIM" > "$KD/sahip.txt"
				echo "ALINDI bosMB=$b"; exit 0
			fi
		fi
		sleep 10
	done
	echo "ZAMAN ASIMI sahip=$(sahip) bosMB=$(bos_mb)"; exit 1 ;;
*) echo "kullanim: kilit.sh al|birak|durum"; exit 2 ;;
esac
