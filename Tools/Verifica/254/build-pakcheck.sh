#!/bin/sh
# Builds pakcheck.exe (issue #254, pure paks), the oracle of the checksums of the paks of Quake III:
#   build-pakcheck.sh <work folder>
# then:  <work folder>/pakcheck.exe <game folder> <feed> ...   (see pakcheck.c)
# The real functions are cut out of the files of Quake III by line ranges (md4.c whole, FS_FilenameCompare, FS_PathCmp,
# FS_LoadedPakChecksums, FS_LoadedPakPureChecksums, FS_ReferencedPakChecksums and FS_ReferencedPakPureChecksums of
# files.c; Q_strncpyz, Q_stricmpn, Q_strcat and va of q_shared.c). gcc of w64devkit, -O0 -fwrapv.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=${DELPHIDOOM_ROOT:-/c/Progetti/DelphiDoom}
CODE=$ROOT/Reference/quake3/code
KIT=$ROOT/Reference/_dati/_strumenti/w64devkit/w64devkit/bin
OUT=${1:-$HERE/out}
mkdir -p "$OUT"
{
  sed -n '711,725p;727,764p;814,822p;902,916p' "$CODE/game/q_shared.c"
  sed -n '931,958p;2289,2319p;2923,2939p;2979,2995p;3005,3022p;3034,3073p' "$CODE/qcommon/files.c"
} > "$OUT/pakcheck_real.inc"
cp "$CODE/qcommon/md4.c" "$OUT/md4.c"
cp "$HERE/pakcheck.c" "$OUT/pakcheck.c"
"$KIT/gcc.exe" -O0 -w -fwrapv -o "$OUT/pakcheck.exe" "$OUT/pakcheck.c"
echo "built in $OUT"
