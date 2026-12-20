#!/bin/sh
# Builds shadowgen.exe (issue #254, the stencil shadows of cg_shadows 2) and writes the golden of a cases file:
#   build-shadow.sh <work folder> <cases.txt> > Tests/Data/Q3Render/shadow.<name>.golden.txt
# The cases are written by the Delphi test (DELPHIDOOM_Q3RENDER_SHADOW_OUT and DELPHIDOOM_Q3_NETSHADOW_OUT).
# renderer/tr_shadows.c of Quake III is compiled as it is, with game/q_math.c and game/q_shared.c; bcc32c of RAD
# Studio (clang, 32 bit; gcc is not on the machine), x87 with the precision control at 24 bits (_control87(PC_24) in
# shadowgen.c), as build-marks.sh. SHADOWGEN_FULL=1 prints every strip instead of folding them. Paths absolute.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=${DELPHIDOOM_ROOT:-/c/Progetti/DelphiDoom}
CODE=$ROOT/Reference/quake3/code
CC=${BCC32C:-"/c/Program Files (x86)/Embarcadero/Studio/22.0/bin/bcc32c.exe"}
OUT=${1:-$HERE/out-shadow}
CASES=$2
mkdir -p "$OUT"
cp "$HERE/shadowgen.c" "$OUT/shadowgen.c"
cp "$CODE/renderer/tr_shadows.c" "$CODE/game/q_math.c" "$CODE/game/q_shared.c" "$OUT/"
cd "$OUT"
"$CC" -Od -w -DC_ONLY -DWIN32 -D_WIN32 -I"$CODE/renderer" -I"$CODE/game" -I"$CODE/qcommon" \
  -o shadowgen.exe shadowgen.c tr_shadows.c q_math.c q_shared.c > build.log 2>&1 \
  || { cat build.log >&2; exit 1; }
./shadowgen.exe run "$CASES"
