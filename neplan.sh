#!/usr/bin/env bash
# Abre NEPLAN.
set -euo pipefail
export WINEPREFIX="${NEPLAN_PREFIX:-$HOME/.wine-neplan}"
export WINEDLLOVERRIDES="winemenubuilder.exe=d" WINEDEBUG="${WINEDEBUG:--all}"
cd "$WINEPREFIX/drive_c/NEPLAN"
exec wine "NeplanApp Student.exe" "$@"
