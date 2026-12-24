#!/bin/sh
# Builds lightgen.exe (issue #254, R_LightForPoint) and writes the cases and the golden of the light of the grid:
#   build-light.sh <work folder> <map.bsp> gen > Tests/Data/Q3Render/light.<map>.cases.txt
#   build-light.sh <work folder> <map.bsp> run <cases.txt> > Tests/Data/Q3Render/light.<map>.golden.txt
# renderer/tr_light.c and renderer/tr_curve.c of Quake III are compiled as they are, with game/q_math.c and
# game/q_shared.c; lightgen.c includes renderer/tr_bsp.c (R_LoadEntities, R_LoadSubmodels, R_LoadLightGrid). bcc32c
# of RAD Studio (clang, 32 bit; gcc is not on the machine), x87 code with the precision control at 24 bits after the
# table of the sine is made (see lightgen.c and build-marks.sh). -DC_ONLY keeps the x86 assembler of BoxOnPlaneSide
# out. Paths absolute; the map is the one of pak1-maps.pk3 (pak6-patch088 has other versions of some maps).
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=${DELPHIDOOM_ROOT:-/c/Progetti/DelphiDoom}
CODE=$ROOT/Reference/quake3/code
CC=${BCC32C:-"/c/Program Files (x86)/Embarcadero/Studio/22.0/bin/bcc32c.exe"}
OUT=${1:-$HERE/out-light}
MAP=$2
MODE=$3
CASES=$4
mkdir -p "$OUT"
cp "$HERE/lightgen.c" "$OUT/lightgen.c"
cp "$CODE/renderer/tr_light.c" "$CODE/renderer/tr_curve.c" "$CODE/game/q_math.c" "$CODE/game/q_shared.c" "$OUT/"
cd "$OUT"
"$CC" -Od -w -DC_ONLY -DWIN32 -D_WIN32 -I"$CODE/renderer" -I"$CODE/game" -I"$CODE/qcommon" \
  -o lightgen.exe lightgen.c tr_light.c tr_curve.c q_math.c q_shared.c > build.log 2>&1 \
  || { cat build.log >&2; exit 1; }
./lightgen.exe "$MODE" "$MAP" $CASES
