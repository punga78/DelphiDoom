#!/bin/sh
# Builds md4gen.exe (issue #251, MD4 models) and writes the golden:
#   build-md4.sh <work folder> > Tests/Data/Q3Render/md4.golden.txt
# renderer/tr_model.c and tr_animation.c of Quake III are compiled as they are with game/q_math.c and q_shared.c; the
# models are the ones of Tools/Verifica/254/Make-Q3Md4.ps1 and the commands Tests/Data/Q3Render/md4.cases.txt. gcc of
# w64devkit, 32 bit with SSE (-mfpmath=sse, no contraction): every float operation in single precision, as
# build-surf.sh.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=${DELPHIDOOM_ROOT:-$(cd "$HERE/../../.." && pwd)}
REFERENCE=${DELPHIDOOM_REFERENCE:-/c/Progetti/DelphiDoom/Reference}
CODE=$REFERENCE/quake3/code
KIT=$REFERENCE/_dati/_strumenti/w64devkit/w64devkit/bin
OUT=${1:-$HERE/out}
mkdir -p "$OUT"
cd "$OUT"
"$KIT/gcc" -m32 -msse2 -mfpmath=sse -ffp-contract=off -O0 -fwrapv -w -std=gnu99 -D__STRICT_ANSI__ -DWIN32 -D_WIN32 -DC_ONLY \
  -I"$CODE/renderer" -o md4gen.exe "$HERE/md4gen.c" "$CODE/renderer/tr_model.c" "$CODE/renderer/tr_animation.c" \
  "$CODE/game/q_math.c" "$CODE/game/q_shared.c" -lm
./md4gen.exe "$(cygpath -m "$ROOT/Tests/Data/Q3Render/md4.cases.txt")" "$(cygpath -m "$ROOT/Tests/Data/Q3Render/md4")"
