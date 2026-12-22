#!/usr/bin/env bash
# Instala NEPLAN 360 Student en un prefijo de Wine nuevo y separado.
# Otro prefijo: NEPLAN_PREFIX=/ruta ./instalar.sh
set -euo pipefail
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export WINEPREFIX="${NEPLAN_PREFIX:-$HOME/.wine-neplan}" WINEDEBUG=-all
export WINEDLLOVERRIDES="winemenubuilder.exe=d"
WV2_URL='https://go.microsoft.com/fwlink/?linkid=2124701'

for c in wine wineserver winetricks cabextract curl python3; do
  command -v "$c" >/dev/null || { echo "Falta instalar: $c" >&2; exit 1; }
done
if [ -e "$WINEPREFIX" ]; then
  echo "Ya existe $WINEPREFIX; no lo toco. Usa NEPLAN_PREFIX=/otra/ruta." >&2
  exit 1
fi

echo "Se instalará en $WINEPREFIX (unos 3 GB):"
echo "  - .NET Framework 4.0 y 4.8, de Microsoft"
echo "  - Microsoft Edge WebView2 Runtime, de Microsoft"
echo "  - NEPLAN 360 Student, de demo.neplan.ch"
read -r -p "¿Aceptas las licencias de Microsoft y de NEPLAN? [s/N] " r
[[ "$r" == [sS] ]] || exit 1

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo "== 1/5 Prefijo nuevo"
wineboot -i

echo "== 2/5 .NET Framework 4.8 (tarda varios minutos)"
winetricks -q dotnet48
wine winecfg -v win10   # winetricks lo deja en Windows 7

echo "== 3/5 WebView2 (tarda varios minutos)"
curl -fL -o "$TMP/webview2.exe" "$WV2_URL"
# El actualizador de Edge puede quedarse colgado después de terminar:
# se mira su registro en vez de esperar a que salga.
wine "$TMP/webview2.exe" /silent /install &
LOG="$WINEPREFIX/drive_c/Program Files/msedge_installer.log"
listo=
for _ in $(seq 1 180); do
  if grep -aqs 'Installation complete, returning: 0' "$LOG"; then listo=1; break; fi
  sleep 5
done
[ -n "$listo" ] || { echo "WebView2 no terminó de instalarse. Revisa: $LOG" >&2; exit 1; }
sleep 5
wineserver -k || true
wait || true

echo "== 4/5 NEPLAN"
python3 "$AQUI/bajar_neplan.py" "$WINEPREFIX/drive_c/NEPLAN" | tee "$TMP/neplan.txt"
EXE="$(tail -n 1 "$TMP/neplan.txt")"

echo "== 5/5 Ajuste de WebView2"
"$AQUI/ajustar_webview2.sh" "$EXE"

echo "Listo. Abre NEPLAN con: $AQUI/neplan.sh"
