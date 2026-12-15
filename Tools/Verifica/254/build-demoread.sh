#!/bin/sh
# Builds demoread.exe (issue #254), the oracle of the real demo files of OpenArena, and writes one golden per demo:
#   build-demoread.sh <work folder> <folder of the demos> <golden folder>
# The parser is the real cl_parse.c of Quake III 1.32 with the line ranges of Tools/Verifica/121/build-demo.sh (called
# here: it also builds its own tool); demoread.c reads the file like CL_ReadDemoMessage. The demos are not in the
# repository: they are in the .pk3 of Reference/openarena/openarena-0.8.8 (baseoa/pak6-misc.pk3: *.dm_70;
# baseoa/pak6-patch088.pk3: demo088-test1.dm_71; missionpack/mp-pak0.pk3: boomtest.dm_68), extracted by hand.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=${DELPHIDOOM_ROOT:-/c/Progetti/DelphiDoom}
KIT=$ROOT/Reference/_dati/_strumenti/w64devkit/w64devkit/bin
OUT=${1:-$HERE/out}
DEMOS=$2
GOLDEN=$3
mkdir -p "$OUT"
sh "$HERE/../121/build-demo.sh" "$OUT" > /dev/null
cp "$HERE/demoread.c" "$OUT/"
"$KIT/gcc.exe" -O0 -w -fwrapv -ffp-contract=off -o "$OUT/demoread.exe" "$OUT/demoread.c" -lm
if [ -n "$DEMOS" ] && [ -n "$GOLDEN" ]; then
  mkdir -p "$GOLDEN"
  for DEMO in "$DEMOS"/*.dm_6? "$DEMOS"/*.dm_7?; do
    [ -f "$DEMO" ] || continue
    "$OUT/demoread.exe" "$DEMO" > "$GOLDEN/$(basename "$DEMO").golden.txt"
  done
fi
echo "built in $OUT"
