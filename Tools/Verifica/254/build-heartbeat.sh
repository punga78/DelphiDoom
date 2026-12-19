#!/bin/sh
# Builds hbgen.exe (issue #254, heartbeat to the masters), the oracle of SV_MasterHeartbeat:
#   build-heartbeat.sh <work folder>
# then:  <work folder>/hbgen.exe Tests/Data/Q3Host/heartbeat.cases.txt > Tests/Data/Q3Host/heartbeat.golden.txt
# The real functions are cut out of Quake III 1.32 by line ranges: SV_MasterHeartbeat and SV_MasterShutdown
# (server/sv_main.c 214-287), SV_Heartbeat_f (server/sv_ccmds.c 631-633); the rest is a stub in hbgen.c.
# gcc of w64devkit, -O0 -fwrapv.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=${DELPHIDOOM_ROOT:-/c/Progetti/DelphiDoom}
CODE=$ROOT/Reference/quake3/code
KIT=$ROOT/Reference/_dati/_strumenti/w64devkit/w64devkit/bin
OUT=${1:-$HERE/out}
mkdir -p "$OUT"
{ sed -n '214,287p' "$CODE/server/sv_main.c"; sed -n '631,633p' "$CODE/server/sv_ccmds.c"; } > "$OUT/hbgen_real.inc"
cp "$HERE/hbgen.c" "$OUT/hbgen.c"
"$KIT/gcc.exe" -O0 -w -fwrapv -o "$OUT/hbgen.exe" "$OUT/hbgen.c"
echo "built in $OUT"
