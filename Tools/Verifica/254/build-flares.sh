#!/bin/sh
# Builds flaresgen.exe (issue #254, the light flares of r_flares) and writes the cases and the golden:
#   build-flares.sh <work folder> gen > Tests/Data/Q3Render/flares.cases.txt
#   build-flares.sh <work folder> run <cases.txt> > Tests/Data/Q3Render/flares.golden.txt
# renderer/tr_flares.c of Quake III is compiled as it is (flaresgen.c includes it), with game/q_math.c and
# game/q_shared.c; R_TransformModelToClip and R_TransformClipToWindow are cut out of renderer/tr_main.c. bcc32c of RAD
# Studio (clang, 32 bit; gcc is not on the machine), x87 with the precision control at 24 bits (_control87(PC_24) in
# flaresgen.c), as build-marks.sh. Paths absolute.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=${DELPHIDOOM_ROOT:-/c/Progetti/DelphiDoom}
CODE=$ROOT/Reference/quake3/code
CC=${BCC32C:-"/c/Program Files (x86)/Embarcadero/Studio/22.0/bin/bcc32c.exe"}
OUT=${1:-$HERE/out-flares}
MODE=$2
CASES=$3
mkdir -p "$OUT"
cp "$HERE/flaresgen.c" "$OUT/flaresgen.c"
cp "$CODE/renderer/tr_flares.c" "$CODE/game/q_math.c" "$CODE/game/q_shared.c" "$OUT/"
awk '/^void R_TransformModelToClip|^void R_TransformClipToWindow/ { copy = 1 } copy { print } copy && /^}/ { copy = 0 }' \
  "$CODE/renderer/tr_main.c" > "$OUT/q3_transform.inc"
cd "$OUT"
"$CC" -Od -w -DC_ONLY -DWIN32 -D_WIN32 -I"$CODE/renderer" -I"$CODE/game" -I"$CODE/qcommon" \
  -o flaresgen.exe flaresgen.c q_math.c q_shared.c > build.log 2>&1 \
  || { cat build.log >&2; exit 1; }
./flaresgen.exe "$MODE" $CASES
