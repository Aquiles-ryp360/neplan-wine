#!/usr/bin/env bash
# El "parche": hace que WebView2 y la interfaz de NEPLAN (WPF) dibujen por software.
# Cierra lo que esté abierto en ese prefijo.
set -euo pipefail
export WINEPREFIX="${NEPLAN_PREFIX:-$HOME/.wine-neplan}" WINEDEBUG=-all
EXE="${1:-NeplanApp Student.exe}"
[ -f "$WINEPREFIX/system.reg" ] || { echo "No existe el prefijo $WINEPREFIX" >&2; exit 1; }

FLAGS="--use-angle=swiftshader --enable-unsafe-swiftshader --in-process-gpu"
FLAGS+=" --disable-direct-composition --no-proxy-server --ignore-gpu-blocklist"

wineserver -k || true
wine reg add 'HKCU\Software\Wine\AppDefaults\msedgewebview2.exe' /v Version /t REG_SZ /d win81 /f
for raiz in HKCU HKLM; do
  wine reg add "$raiz\\Software\\Policies\\Microsoft\\Edge\\WebView2\\AdditionalBrowserArguments" \
    /v "$EXE" /t REG_SZ /d "$FLAGS" /f
done
wine reg add 'HKCU\Software\Microsoft\Avalon.Graphics' /v DisableHWAcceleration /t REG_DWORD /d 1 /f
wineserver -w
