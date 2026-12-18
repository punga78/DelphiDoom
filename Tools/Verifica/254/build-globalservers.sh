#!/bin/sh
# Builds gsgen.exe (issue #254, globalservers), the oracle of the list of the servers of the master:
#   build-globalservers.sh <work folder>
# then:  <work folder>/gsgen.exe Tests/Data/Q3Host/globalservers.cases.txt > Tests/Data/Q3Host/globalservers.golden.txt
# The real functions are cut out of cl_main.c of Quake III 1.32 by line ranges: CL_InitServerInfo, MAX_SERVERSPERPACKET
# and CL_ServersResponsePacket (1619-1762), CL_GlobalServers_f (2851-2902); the rest is a stub in gsgen.c.
# gcc of w64devkit, -O0 -fwrapv.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=${DELPHIDOOM_ROOT:-/c/Progetti/DelphiDoom}
CODE=$ROOT/Reference/quake3/code
KIT=$ROOT/Reference/_dati/_strumenti/w64devkit/w64devkit/bin
OUT=${1:-$HERE/out}
mkdir -p "$OUT"
sed -n '1619,1762p;2851,2902p' "$CODE/client/cl_main.c" > "$OUT/gsgen_real.inc"
cp "$HERE/gsgen.c" "$OUT/gsgen.c"
"$KIT/gcc.exe" -O0 -w -fwrapv -o "$OUT/gsgen.exe" "$OUT/gsgen.c"
echo "built in $OUT"
