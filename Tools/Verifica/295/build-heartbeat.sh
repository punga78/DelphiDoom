#!/bin/sh
# Builds hbgen295.exe (issue #295, heartbeat of ioquake3 to the masters), the oracle of SV_MasterHeartbeat of ioquake3:
#   build-heartbeat.sh <work folder>
# then:  <work folder>/hbgen295.exe Tests/Data/Q3Host/heartbeat-ioq3.cases.txt > Tests/Data/Q3Host/heartbeat-ioq3.golden.txt
# The real functions are cut out of Reference/ioquake3 by line ranges: NetadrToSockadr and SockadrToNetadr
# (qcommon/net_ip.c 219-258), Sys_SockaddrToString (348-359), NET_AdrToString and NET_AdrToStringwPort (463-497),
# NET_StringToAdr (qcommon/net_chan.c 629-690), SV_MasterHeartbeat and SV_MasterShutdown (server/sv_main.c 244-352),
# SV_Heartbeat_f (server/sv_ccmds.c 1376-1378); Sys_StringToAdr is a table in hbgen295.c (numbers only, read by
# getaddrinfo with AI_NUMERICHOST: no name leaves the machine). gcc of w64devkit, -O0 -fwrapv, Winsock of Windows.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
REFERENCE=${DELPHIDOOM_REFERENCE:-/c/Progetti/DelphiDoom/Reference}
IOQ3=$REFERENCE/ioquake3/code
KIT=$REFERENCE/_dati/_strumenti/w64devkit/w64devkit/bin
OUT=${1:-$HERE/out}
mkdir -p "$OUT"
{
  sed -n '219,258p;348,359p;463,497p' "$IOQ3/qcommon/net_ip.c"
  sed -n '629,690p' "$IOQ3/qcommon/net_chan.c"
  sed -n '244,352p' "$IOQ3/server/sv_main.c"
  sed -n '1376,1378p' "$IOQ3/server/sv_ccmds.c"
} > "$OUT/hbgen295_real.inc"
cp "$HERE/hbgen295.c" "$OUT/hbgen295.c"
"$KIT/gcc.exe" -O0 -w -fwrapv -o "$OUT/hbgen295.exe" "$OUT/hbgen295.c" -lws2_32
echo "built in $OUT"
