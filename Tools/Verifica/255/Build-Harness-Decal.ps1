# Issue #255 (Doom 3, phase 8, seventh slice: decals and overlays): builds and runs the parity harness against the REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 (the real idlib,
# patched in the scratch COPY as that script says, and here also idMath::FtoiFast: the MSVC inline assembler (fld, fistp: round to
# nearest) is not accepted by bcc32c, it becomes rintf) and adds, cut out of the source at build time: srfTriangles_t of Model.h,
# decalInfo_t of Material.h, R_AxisToModelMatrix/R_GlobalPointToLocal/R_GlobalPlaneToLocal of tr_main.cpp, R_BoundTriSurf and
# R_DeriveFacePlanes of tr_trisurf.cpp and the whole ModelDecal.h, ModelDecal.cpp, ModelOverlay.h and ModelOverlay.cpp. Every
# scenario Tests\Data\D3Render\decal\scenarios\<name>.scn gives Tests\Data\D3Render\decal\golden\<name>.golden.txt.
#
# Usage: Tools\Verifica\255\Build-Harness-Decal.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild] [-Only <scenario>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255decal'),
	[switch]$NoBuild,
	[string]$Only = ''
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3Render\decal'
$src = Join-Path $env:TEMP 'dd255decalsrc'

function Read-Text($path) { [IO.File]::ReadAllText($path, [Text.Encoding]::GetEncoding(1252)).Replace("`r`n", "`n") }
function Write-Text($path, $text) { [IO.File]::WriteAllText($path, $text, [Text.Encoding]::GetEncoding(1252)) }
function Get-Match($text, $pattern, $what) {
	$m = [regex]::Match($text, $pattern)
	if (-not $m.Success) { throw "not found: $what" }
	return $m.Value
}
# a function definition: its first line starts at column 0, the parameters reach '{' without ';', the body ends at the first '}' at column 0
function Get-Function($text, $name) {
	return (Get-Match $text ("(?ms)^[A-Za-z_][^\n(;]*\b" + [regex]::Escape($name) + "\([^;{]*?\{[ \t]*\n.*?^\}[ \t]*\n") $name)
}
function Remove-Includes($text) {
	return $text.Replace('#include "../idlib/precompiled.h"', '').Replace('#pragma hdrstop', '').Replace('#include "tr_local.h"', '').Replace('#include "Model_local.h"', '')
}

$exe = Join-Path $Work 'harness.exe'
if (-not $NoBuild) {
	if (Test-Path $src) { Remove-Item -Recurse -Force $src }
	New-Item -ItemType Directory -Force $src | Out-Null
	Copy-Item (Join-Path $root 'Tools\Verifica\108\*') $src -Recurse -Force

	$model = Read-Text (Join-Path $neo 'renderer\Model.h')
	$modelTypes = Get-Match $model '(?s)typedef struct \{\s*// NOTE: making this a glIndex.*?\} srfTriangles_t;' 'srfTriangles_t'
	$modelTypes = [regex]::Replace($modelTypes, '(?s)typedef struct dominantTri_s \{.*?\} dominantTri_t;', '')

	$material = Read-Text (Join-Path $neo 'renderer\Material.h')
	$decalInfo = Get-Match $material '(?s)typedef struct \{\s*int\s+stayTime;.*?\} decalInfo_t;' 'decalInfo_t'

	$main = Read-Text (Join-Path $neo 'renderer\tr_main.cpp')
	$trMain = (Get-Function $main 'R_AxisToModelMatrix') + "`n" + (Get-Function $main 'R_GlobalPointToLocal') + "`n" +
		(Get-Function $main 'R_GlobalPlaneToLocal')

	$tris = Read-Text (Join-Path $neo 'renderer\tr_trisurf.cpp')
	$triSurf = (Get-Function $tris 'R_BoundTriSurf') + "`n" + (Get-Function $tris 'R_DeriveFacePlanes')

	$decalH = Read-Text (Join-Path $neo 'renderer\ModelDecal.h')
	$overlayH = Read-Text (Join-Path $neo 'renderer\ModelOverlay.h')
	$decalCpp = Remove-Includes (Read-Text (Join-Path $neo 'renderer\ModelDecal.cpp'))
	$overlayCpp = Remove-Includes (Read-Text (Join-Path $neo 'renderer\ModelOverlay.cpp'))

	$driver = Read-Text (Join-Path $here 'harness_decal.cpp')
	$driver = $driver.Replace('@@MODEL_TYPES@@', $modelTypes).Replace('@@DECALINFO_TYPE@@', $decalInfo)
	$driver = $driver.Replace('@@TRMAIN@@', $trMain).Replace('@@TRISURF@@', $triSurf)
	$driver = $driver.Replace('@@DECAL_H@@', $decalH).Replace('@@OVERLAY_H@@', $overlayH)
	$driver = $driver.Replace('@@DECAL_CPP@@', $decalCpp).Replace('@@OVERLAY_CPP@@', $overlayCpp)
	Write-Text (Join-Path $src 'main_decal_full.cpp') $driver

	# the C++ library headers of bcc32c need this define with the options of the 108 build; FtoiFast becomes rintf (round to nearest,
	# as fistp in the default mode of the FPU)
	$b = Read-Text (Join-Path $src 'Build-Harness.ps1')
	$b = $b.Replace('-c -w -std=c++11 -I. "harness\$Main"', '-c -w -D_HAS_NOEXCEPT_FUNCTION_TYPE=0 -I. "harness\$Main"')
	$patch = @'
$math = Read-Text (Join-Path $Work 'idlib\math\Math.h')
$math = $math.Replace("FtoiFast( float f ) {`r`n#ifdef _WIN32", "FtoiFast( float f ) {`r`n#if 1`r`n`treturn (int)rintf( f );`r`n#elif 0")
if ($math.IndexOf('return (int)rintf( f );') -lt 0) { throw 'FtoiFast not patched' }
Write-Text (Join-Path $Work 'idlib\math\Math.h') $math
$fc = Read-Text (Join-Path $Work 'framework\File.cpp')
'@
	$b = $b.Replace("`$fc = Read-Text (Join-Path `$Work 'framework\File.cpp')", $patch)
	Write-Text (Join-Path $src 'Build-Harness.ps1') $b
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_decal_full.cpp'
	if (-not (Test-Path $exe)) { throw 'harness not built' }
}

New-Item -ItemType Directory -Force (Join-Path $data 'golden') | Out-Null
foreach ($scn in Get-ChildItem (Join-Path $data 'scenarios\*.scn') | Sort-Object Name) {
	$name = [IO.Path]::GetFileNameWithoutExtension($scn.Name)
	if ($Only -and ($name -ne $Only)) { continue }
	$golden = Join-Path $data "golden\$name.golden.txt"
	& $exe $scn.FullName $golden
	if ($LASTEXITCODE -ne 0) { Write-Host "FAILED $name (exit $LASTEXITCODE)"; continue }
	Write-Host ("{0,-28} {1,6} lines" -f $name, (Get-Content $golden | Measure-Object -Line).Lines)
}
