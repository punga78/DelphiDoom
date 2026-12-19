#!/bin/sh
# Builds portalgen.exe (issue #254, the views through the portals and the mirrors) and writes the cases and the golden:
#   build-portal.sh <work folder> <map.bsp> gen <spec> > Tests/Data/Q3Render/portal.<map>.cases.txt
#   build-portal.sh <work folder> <map.bsp> run <spec> <cases.txt> > Tests/Data/Q3Render/portal.<map>.golden.txt
#   build-portal.sh <work folder> <map.bsp> info <spec>                       (the portal faces of the map)
# renderer/tr_main.c, renderer/tr_world.c, renderer/tr_bsp.c and game/q_math.c of Quake III are included as they are
# by portalgen.c; RB_SurfaceFace and RB_SurfaceTriangles (tr_surface.c) and RB_BeginSurface (tr_shade.c) are cut out
# of their files by awk into rb_cut.c. bcc32c of RAD Studio (gcc is not on the machine), x87 at 24 bits with the
# library sin, cos and tan at 53 bits (see portalgen.c). Paths absolute.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=${DELPHIDOOM_ROOT:-/c/Progetti/DelphiDoom}
CODE=$ROOT/Reference/quake3/code
CC=${BCC32C:-"/c/Program Files (x86)/Embarcadero/Studio/22.0/bin/bcc32c.exe"}
OUT=${1:-$HERE/out-portal}
MAP=$2
MODE=$3
SPEC=$4
CASES=$5
mkdir -p "$OUT"
cp "$HERE/portalgen.c" "$OUT/portalgen.c"
cp "$CODE/renderer/tr_main.c" "$CODE/renderer/tr_world.c" "$CODE/renderer/tr_bsp.c" "$CODE/game/q_math.c" \
  "$CODE/game/q_shared.c" "$CODE/renderer/tr_curve.c" "$OUT/"
# a function from its first line to the first line that is a closing brace
cut_function() {
  awk -v head="$2" 'index($0, head) == 1 { on = 1 } on { print } on && /^}/ { on = 0 }' "$1"
}
{
  cut_function "$CODE/renderer/tr_shade.c" "void RB_BeginSurface("
  cut_function "$CODE/renderer/tr_surface.c" "void RB_SurfaceTriangles("
  cut_function "$CODE/renderer/tr_surface.c" "void RB_SurfaceFace("
} > "$OUT/rb_cut.c"
cd "$OUT"
"$CC" -Od -w -DC_ONLY -DWIN32 -D_WIN32 -I"$CODE/renderer" -I"$CODE/game" -I"$CODE/qcommon" \
  -o portalgen.exe portalgen.c q_shared.c tr_curve.c > build.log 2>&1 \
  || { cat build.log >&2; exit 1; }
./portalgen.exe "$MODE" "$MAP" "$SPEC" $CASES
