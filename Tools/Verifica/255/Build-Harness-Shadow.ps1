# Issue #255 (Doom 3, phase 8, third slice: light and shadow geometry): builds and runs the parity harness against the REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 (the real idlib, patched in
# the scratch COPY as that script says) and adds, cut out of the source at build time (see the header of harness_shadow.cpp for the list):
# the types of Model.h, Interaction.h and tr_local.h, R_AxisToModelMatrix/R_GlobalPointToLocal/R_GlobalPlaneToLocal of tr_main.cpp, the
# silhouette and face plane functions of tr_trisurf.cpp, the cull and light triangle functions of Interaction.cpp and the whole
# tr_stencilshadow.cpp and tr_turboshadow.cpp. Every scenario Tests\Data\D3Render\shadow\scenarios\<name>.scn gives
# Tests\Data\D3Render\shadow\golden\<name>.golden.txt.
#
# Usage: Tools\Verifica\255\Build-Harness-Shadow.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild] [-Only <scenario>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255shadow'),
	[switch]$NoBuild,
	[string]$Only = ''
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3Render\shadow'
$src = Join-Path $env:TEMP 'dd255shadowsrc'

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
function Get-Between($text, $from, $to, $what) {
	$a = $text.IndexOf($from)
	if ($a -lt 0) { throw "start not found: $what" }
	$b = $text.IndexOf($to, $a)
	if ($b -lt 0) { throw "end not found: $what" }
	return $text.Substring($a, $b - $a)
}
function Remove-Includes($text) {
	return $text.Replace('#include "../idlib/precompiled.h"', '').Replace('#pragma hdrstop', '').Replace('#include "tr_local.h"', '')
}

$exe = Join-Path $Work 'harness.exe'
if (-not $NoBuild) {
	if (Test-Path $src) { Remove-Item -Recurse -Force $src }
	New-Item -ItemType Directory -Force $src | Out-Null
	Copy-Item (Join-Path $root 'Tools\Verifica\108\*') $src -Recurse -Force

	$model = Read-Text (Join-Path $neo 'renderer\Model.h')
	$modelTypes = Get-Match $model '(?s)typedef struct \{\s*// NOTE: making this a glIndex.*?\} srfTriangles_t;' 'srfTriangles_t'
	$modelTypes = [regex]::Replace($modelTypes, '(?s)typedef struct dominantTri_s \{.*?\} dominantTri_t;', '')

	$interH = Read-Text (Join-Path $neo 'renderer\Interaction.h')
	$interTypes = Get-Match $interH '(?s)#define LIGHT_TRIS_DEFERRED.*?\} srfCullInfo_t;' 'srfCullInfo_t'

	$local = Read-Text (Join-Path $neo 'renderer\tr_local.h')
	$localTypes = (Get-Match $local '(?s)typedef struct \{\s*int\s+numPlanes;.*?\} shadowFrustum_t;' 'shadowFrustum_t') + "`n" +
		(Get-Match $local '(?s)typedef enum \{\s*SG_DYNAMIC.*?\} shadowGen_t;' 'shadowGen_t') + "`n" +
		(Get-Match $local '(?s)typedef struct \{\s*idVec3\s*\*verts;.*?\} optimizedShadow_t;' 'optimizedShadow_t')

	$main = Read-Text (Join-Path $neo 'renderer\tr_main.cpp')
	$trMain = (Get-Function $main 'R_AxisToModelMatrix') + "`n" + (Get-Function $main 'R_GlobalPointToLocal') + "`n" +
		(Get-Function $main 'R_GlobalPlaneToLocal') + "`n" +
		# fifth slice: the planes of the light as R_DeriveLightData makes them
		(Get-Function $main 'R_LocalVectorToGlobal') + "`n" + (Get-Function $main 'R_LocalPlaneToGlobal') + "`n" +
		(Get-Function (Read-Text (Join-Path $neo 'renderer\tr_lightrun.cpp')) 'R_SetLightFrustum')

	$tris = Read-Text (Join-Path $neo 'renderer\tr_trisurf.cpp')
	# the two defines at the top of tr_trisurf.cpp (DERIVE_UNSMOOTHED_BITANGENT decides the bitangent scale of R_BuildDominantTris)
	$triSurf = (Get-Match $tris '(?m)^#define USE_INVA[^\n]*' 'USE_INVA') + "`n" + (Get-Match $tris '(?m)^#define DERIVE_UNSMOOTHED_BITANGENT[^\n]*' 'DERIVE_UNSMOOTHED_BITANGENT') + "`n" +
		(Get-Match $tris '(?s)const int MAX_SIL_EDGES.*?static int\s+numPlanes;' 'the silhouette edge statics') + "`n" +
		(Get-Function $tris 'R_BoundTriSurf') + "`n" + (Get-Function $tris 'R_CreateSilRemap') + "`n" +
		(Get-Function $tris 'R_CreateSilIndexes') + "`n" + (Get-Function $tris 'R_DeriveFacePlanes') + "`n" +
		(Get-Match $tris '(?m)^static int c_duplicatedEdges, c_tripledEdges;' 'c_duplicatedEdges') + "`n" +
		(Get-Function $tris 'R_DefineEdge') + "`n" + (Get-Function $tris 'SilEdgeSort') + "`n" +
		(Get-Match $tris '(?m)^int\s+c_coplanarSilEdges;\s*\nint\s+c_totalSilEdges;' 'c_coplanarSilEdges') + "`n" +
		(Get-Function $tris 'R_IdentifySilEdges') + "`n" + (Get-Function $tris 'R_RemoveDegenerateTriangles') + "`n" +
		# fourth slice: the deform info of the MD5 meshes and the back sides of FinishSurfaces
		(Get-Function $tris 'R_RangeCheckIndexes') + "`n" + (Get-Function $tris 'R_CreateDupVerts') + "`n" +
		(Get-Function $tris 'R_FaceNegativePolarity') + "`n" +
		(Get-Match $tris '(?s)typedef struct \{\s*bool\s+polarityUsed\[2\];.*?\} tangentVert_t;' 'tangentVert_t') + "`n" +
		(Get-Function $tris 'R_DuplicateMirroredVertexes') + "`n" + (Get-Function $tris 'R_ReverseTriangles') + "`n" +
		(Get-Function $tris 'R_BuildDeformInfo') + "`n" +
		# ninth slice: the tangents of the deformed surfaces (R_DeriveTangents as R_CreateAmbientCache calls it)
		(Get-Match $tris '(?s)typedef struct \{\s*int\s+vertexNum;\s*int\s+faceNum;\s*\} indexSort_t;' 'indexSort_t') + "`n" +
		(Get-Function $tris 'IndexSort') + "`n" + (Get-Function $tris 'R_BuildDominantTris') + "`n" +
		(Get-Function $tris 'R_DeriveUnsmoothedTangents') + "`n" + (Get-Function $tris 'R_DeriveTangents')
	$deformTypes = Get-Match $local '(?s)typedef struct deformInfo_s \{.*?\} deformInfo_t;' 'deformInfo_t'

	$inter = Read-Text (Join-Path $neo 'renderer\Interaction.cpp')
	$facing = $inter.IndexOf("R_CalcInteractionFacing`n")
	$ctor = $inter.IndexOf('idInteraction::idInteraction( void )')
	if ($facing -lt 0 -or $ctor -lt 0) { throw 'Interaction.cpp layout changed' }
	$start = $inter.LastIndexOf('/*', $facing)
	$end = $inter.LastIndexOf('/*', $ctor)
	$interaction = $inter.Substring($start, $end - $start)

	$stencil = Remove-Includes (Read-Text (Join-Path $neo 'renderer\tr_stencilshadow.cpp'))
	$turbo = Remove-Includes (Read-Text (Join-Path $neo 'renderer\tr_turboshadow.cpp'))

	$driver = Read-Text (Join-Path $here 'harness_shadow.cpp')
	$driver = $driver.Replace('@@MODEL_TYPES@@', $modelTypes).Replace('@@INTERACTION_TYPES@@', $interTypes).Replace('@@TRLOCAL_TYPES@@', $localTypes).Replace('@@DEFORM_TYPES@@', $deformTypes)
	$driver = $driver.Replace('@@TRMAIN@@', $trMain).Replace('@@TRISURF@@', $triSurf).Replace('@@INTERACTION@@', $interaction)
	$driver = $driver.Replace('@@STENCIL@@', $stencil).Replace('@@TURBO@@', $turbo)
	Write-Text (Join-Path $src 'main_shadow_full.cpp') $driver

	# the C++ library headers of bcc32c need this define with the options of the 108 build
	$b = Read-Text (Join-Path $src 'Build-Harness.ps1')
	Write-Text (Join-Path $src 'Build-Harness.ps1') $b.Replace('-c -w -std=c++11 -I. "harness\$Main"', '-c -w -D_HAS_NOEXCEPT_FUNCTION_TYPE=0 -I. "harness\$Main"')
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_shadow_full.cpp'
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
