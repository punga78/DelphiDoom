#!/bin/sh
# Builds cachegen.exe (issue #254), the oracle of servercache.dat:
#   build-servercache.sh <work folder>
# then:  <work folder>/cachegen.exe > Tests/Data/Q3Host/servercache.golden.txt
# netadr_t of qcommon/qcommon.h, serverInfo_t of client/client.h and the two LAN_*Cached* functions of client/cl_ui.c
# are cut out of Quake III 1.32 by line ranges. 32 bit layout (the compiler of w64devkit is 64 bit, the structures
# have no pointer). gcc of w64devkit, -O0 -fwrapv.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=${DELPHIDOOM_ROOT:-/c/Progetti/DelphiDoom}
CODE=$ROOT/Reference/quake3/code
KIT=$ROOT/Reference/_dati/_strumenti/w64devkit/w64devkit/bin
OUT=${1:-$HERE/out}
mkdir -p "$OUT"
sed -n '127,149p' "$CODE/qcommon/qcommon.h" > "$OUT/cache_netadr.inc"
sed -n '228,242p' "$CODE/client/client.h" > "$OUT/cache_serverinfo.inc"
sed -n '50,70p;77,89p' "$CODE/client/cl_ui.c" > "$OUT/cache_lan.inc"
cp "$HERE/cachegen.c" "$OUT/cachegen.c"
"$KIT/gcc.exe" -O0 -w -fwrapv -o "$OUT/cachegen.exe" "$OUT/cachegen.c"
echo "built in $OUT"
