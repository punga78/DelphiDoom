#!/bin/sh
# Builds mdrgen.exe (issue #288, MDR models of ioquake3) and writes the golden:
#   build-mdr.sh <work folder> > Tests/Data/Q3Render/mdr.golden.txt
# The real functions are cut out of renderergl1/tr_model.c (the LL macro, R_LoadMDR, R_GetTag, R_GetAnimTag,
# R_LerpTag, R_ModelBounds) and renderergl1/tr_animation.c (RB_MDRSurfaceAnim, the MC_ macros, MC_UnCompress) of
# ioquake3 by line ranges, no line rewritten, and compiled with qcommon/q_shared.c and q_math.c of ioquake3 (the whole
# tr_model.c would bring the IQM loader with it). The models are built by mdrgen.c from Tests/Data/Q3Render/
# mdr.cases.txt: there is no real .mdr file. gcc of w64devkit, 32 bit with SSE (-mfpmath=sse, no contraction): every
# float operation in single precision, as build-md4.sh.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=${DELPHIDOOM_ROOT:-$(cd "$HERE/../../.." && pwd)}
REFERENCE=${DELPHIDOOM_REFERENCE:-/c/Progetti/DelphiDoom/Reference}
CODE=$REFERENCE/ioquake3/code
KIT=$REFERENCE/_dati/_strumenti/w64devkit/w64devkit/bin
OUT=${1:-$HERE/out}
mkdir -p "$OUT"
{
  sed -n '26p;529,870p;942,1124p' "$CODE/renderergl1/tr_model.c"
  sed -n '306,521p' "$CODE/renderergl1/tr_animation.c"
} > "$OUT/mdr_real.inc"
cd "$OUT"
"$KIT/gcc" -m32 -msse2 -mfpmath=sse -ffp-contract=off -O0 -fwrapv -w -std=gnu99 -DNDEBUG -DUSE_INTERNAL_SDL_HEADERS \
  -I"$CODE/thirdparty/SDL2-2.32.8/include" -I"$CODE/renderergl1" -I"$OUT" -o mdrgen.exe "$HERE/mdrgen.c" \
  "$CODE/qcommon/q_shared.c" "$CODE/qcommon/q_math.c" -lm
./mdrgen.exe "$(cygpath -m "$ROOT/Tests/Data/Q3Render/mdr.cases.txt")"
