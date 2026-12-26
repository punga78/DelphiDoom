#!/bin/sh
# Builds netchan288.exe (issue #288, protocol 71 of ioquake3) and writes the golden of the netchan with the checksum:
#   build-netchan.sh <work folder> > Tests/Data/Net/q3netchan-ioq3-golden.txt
# The code is not retyped: Netchan_Setup, Netchan_TransmitNextFragment, Netchan_Transmit and Netchan_Process are the
# line ranges of the real Reference/ioquake3/code/qcommon/net_chan.c, compiled with LEGACY_PROTOCOL (the default of
# ioquake3, q_shared.h); netchan_t and NETCHAN_GENCHECKSUM come from ioquake3's qcommon.h. The netchan only writes and
# reads out of band longs, shorts and data, so msg.c and huffman.c are the ones of Quake III 1.32 (the ranges of
# Tools/Verifica/121/build.sh; ioquake3 changed only their overflow checks, which these messages never reach).
# gcc of w64devkit, -O0 -fwrapv (sequence * challenge overflows as on the x86 of the time).
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
REFERENCE=${DELPHIDOOM_REFERENCE:-/c/Progetti/DelphiDoom/Reference}
CODE=$REFERENCE/quake3/code
IOQ3=$REFERENCE/ioquake3/code
KIT=$REFERENCE/_dati/_strumenti/w64devkit/w64devkit/bin
V121=$HERE/../121
OUT=${1:-$HERE/out}
mkdir -p "$OUT"
{
  sed -n '354p;362p;1082,1083p;1095,1096p;1129,1134p;1148,1215p;1248,1254p;1261,1327p' "$CODE/game/q_shared.h"
  sed -n '35,44p;127,149p;169,169p' "$CODE/qcommon/qcommon.h"
  sed -n '191p;197,229p' "$IOQ3/qcommon/qcommon.h"
  sed -n '1017,1047p' "$CODE/qcommon/qcommon.h"
} > "$OUT/q3_types.inc"
{
  sed -n '30,436p' "$CODE/qcommon/huffman.c"
  sed -n '25,1720p' "$CODE/qcommon/msg.c"
  sed -n '50,71p;79,408p' "$IOQ3/qcommon/net_chan.c"
} > "$OUT/q3_original.inc"
cp "$V121/stubs.h" "$HERE/netchan288.c" "$OUT/"
cd "$OUT"
"$KIT/gcc.exe" -O0 -w -fwrapv -ffp-contract=off -DLEGACY_PROTOCOL -o netchan288.exe netchan288.c -lm
./netchan288.exe
