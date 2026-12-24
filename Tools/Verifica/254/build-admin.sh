#!/bin/sh
# Builds admingen.exe (issue #254, rcon and the operator commands of the server), the oracle of SVC_RemoteCommand and
# of the commands of sv_ccmds.c:
#   build-admin.sh <work folder>
# then:  <work folder>/admingen.exe Tests/Data/Q3Host/admin.cases.txt > Tests/Data/Q3Host/admin.golden.txt
# The real functions are cut out of Quake III 1.32 by line ranges: the players, "kick", "clientkick", "status", "say",
# "serverinfo", "systeminfo" and "dumpuser" of server/sv_ccmds.c; SV_FlushRedirect and SVC_RemoteCommand of
# server/sv_main.c; the redirection, Com_Printf and Info_Print of qcommon/common.c; the tokenizer of qcommon/cmd.c;
# the string functions of game/q_shared.c. The rest is a stub in admingen.c. gcc of w64devkit, -O0 -fwrapv.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=${DELPHIDOOM_ROOT:-/c/Progetti/DelphiDoom}
CODE=$ROOT/Reference/quake3/code
KIT=$ROOT/Reference/_dati/_strumenti/w64devkit/w64devkit/bin
OUT=${1:-$HERE/out}
mkdir -p "$OUT"
sed -n '711,867p' "$CODE/game/q_shared.c" > "$OUT/admin_shared.inc"
sed -n '317,320p;329,378p;425,428p;442,542p' "$CODE/qcommon/cmd.c" > "$OUT/admin_cmd.inc"
sed -n '107,131p;143,199p;480,520p' "$CODE/qcommon/common.c" > "$OUT/admin_common.inc"
{ sed -n '419,421p;432,490p' "$CODE/server/sv_main.c"
  sed -n '42,126p;330,380p;499,524p;531,589p;596,621p;643,659p;669,691p' "$CODE/server/sv_ccmds.c"
} > "$OUT/admin_server.inc"
cp "$HERE/admingen.c" "$OUT/admingen.c"
"$KIT/gcc.exe" -O0 -w -fwrapv -o "$OUT/admingen.exe" "$OUT/admingen.c"
echo "built in $OUT"
