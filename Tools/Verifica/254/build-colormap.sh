#!/bin/sh
# Builds colormapgen.exe (issue #254, vid_restart of the renderer) and writes the golden of R_SetColorMappings:
#   build-colormap.sh <work folder> > Tests/Data/Q3Render/colormap.golden.txt
# R_SetColorMappings is cut out of renderer/tr_image.c of Quake III by function (awk: from its first line to its
# closing brace, nothing is edited). bcc32c of RAD Studio (clang, 32 bit, x87), as the Win32 build of the original.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=${DELPHIDOOM_ROOT:-/c/Progetti/DelphiDoom}
CODE=$ROOT/Reference/quake3/code
CC=${BCC32C:-"/c/Program Files (x86)/Embarcadero/Studio/22.0/bin/bcc32c.exe"}
OUT=${1:-$HERE/out-colormap}
mkdir -p "$OUT"
awk '/^void R_SetColorMappings\( void \) \{/ { on = 1 } on { print } on && /^}/ { exit }' \
  "$CODE/renderer/tr_image.c" > "$OUT/q3_colormap_real.inc"
cp "$HERE/colormapgen.c" "$OUT/colormapgen.c"
cd "$OUT"
"$CC" -Od -w -I. -o colormapgen.exe colormapgen.c > build.log 2>&1 || { cat build.log >&2; exit 1; }
./colormapgen.exe
