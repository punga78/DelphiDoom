#!/bin/sh
# Builds bansgen.exe (issue #295, the ban file of ioquake3), the oracle of the bans of the server:
#   build-bans.sh <work folder>
# then:  <work folder>/bansgen.exe Tests/Data/Q3Host/bans.cases.txt > Tests/Data/Q3Host/bans.golden.txt
# The real functions are cut out of Reference/ioquake3 by line ranges: NetadrToSockadr, SockadrToNetadr,
# SearchAddrInfo, Sys_StringToSockaddr, Sys_SockaddrToString (qcommon/net_ip.c 219-359), Sys_StringToAdr (366-388),
# NET_CompareBaseAdrMask, NET_CompareBaseAdr, NET_AdrToString (397-481), NET_StringToAdr (qcommon/net_chan.c
# 629-690), SV_GetPlayerByNum (server/sv_ccmds.c 105-141), SV_RehashBans_f to SV_ExceptDel_f (635-1137), SV_IsBanned
# (server/sv_client.c 288-312). getaddrinfo is given AI_NUMERICHOST (bansgen.c): numbers only, no name leaves the
# machine. gcc of w64devkit, -O0 -fwrapv, Winsock of Windows.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
REFERENCE=${DELPHIDOOM_REFERENCE:-/c/Progetti/DelphiDoom/Reference}
IOQ3=$REFERENCE/ioquake3/code
KIT=$REFERENCE/_dati/_strumenti/w64devkit/w64devkit/bin
OUT=${1:-$HERE/out}
mkdir -p "$OUT"
{
  sed -n '219,359p;366,388p;397,481p' "$IOQ3/qcommon/net_ip.c"
  sed -n '629,690p' "$IOQ3/qcommon/net_chan.c"
  sed -n '105,141p;635,1137p' "$IOQ3/server/sv_ccmds.c"
  sed -n '288,312p' "$IOQ3/server/sv_client.c"
} > "$OUT/bansgen_real.inc"
cp "$HERE/bansgen.c" "$OUT/bansgen.c"
"$KIT/gcc.exe" -O0 -w -fwrapv -o "$OUT/bansgen.exe" "$OUT/bansgen.c" -lws2_32
echo "built in $OUT"
