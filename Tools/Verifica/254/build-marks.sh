#!/bin/sh
# Builds marksgen.exe (issue #254, RE_MarkFragments) and writes the cases and the golden of the marks:
#   build-marks.sh <work folder> <map.bsp> gen > Tests/Data/Q3Render/marks.<map>.cases.txt
#   build-marks.sh <work folder> <map.bsp> run <cases.txt> > Tests/Data/Q3Render/marks.<map>.golden.txt
# renderer/tr_marks.c and renderer/tr_curve.c of Quake III are compiled as they are, with game/q_math.c and
# game/q_shared.c; marksgen.c includes renderer/tr_bsp.c (the real loaders of the world). bcc32c of RAD Studio
# (clang, 32 bit; gcc is not on the machine), x87 code with the precision control of the FPU at 24 bits
# (_control87(PC_24) in marksgen.c): every operation is rounded to a float, as SSE does and as the Delphi port does
# (it stores every partial result in a Single). How that was checked: the golden of the 301 + 479 cases of the first
# version (no grid cases from the back side) is the same byte for byte with -march=pentium3 (SSE floats) and with the
# x87 at 24 bits; the x87 at its default 64 bits gives 607 and 1212 different lines. SSE is not used for the golden
# because the code of bcc32c assumes a stack (and static data) aligned to 16 bytes that its runtime does not give:
# an aligned SSE move stops the program depending on the layout (it did, after an unrelated change to marksgen.c).
# -DC_ONLY keeps the x86 assembler of BoxOnPlaneSide out. Paths absolute.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=${DELPHIDOOM_ROOT:-/c/Progetti/DelphiDoom}
CODE=$ROOT/Reference/quake3/code
CC=${BCC32C:-"/c/Program Files (x86)/Embarcadero/Studio/22.0/bin/bcc32c.exe"}
OUT=${1:-$HERE/out-marks}
MAP=$2
MODE=$3
CASES=$4
mkdir -p "$OUT"
cp "$HERE/marksgen.c" "$OUT/marksgen.c"
cp "$CODE/renderer/tr_marks.c" "$CODE/renderer/tr_curve.c" "$CODE/game/q_math.c" "$CODE/game/q_shared.c" "$OUT/"
cd "$OUT"
"$CC" -Od -w -DC_ONLY -DWIN32 -D_WIN32 -I"$CODE/renderer" -I"$CODE/game" -I"$CODE/qcommon" \
  -o marksgen.exe marksgen.c tr_marks.c tr_curve.c q_math.c q_shared.c > build.log 2>&1 \
  || { cat build.log >&2; exit 1; }
./marksgen.exe "$MODE" "$MAP" $CASES
