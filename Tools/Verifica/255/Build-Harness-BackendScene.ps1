# Issue #255 (Doom 3, phase 8, ARB2 backend, the scene adapter): builds and runs the independent check of what the scene adapter
# takes from the frontend (the whole vertexes of the .proc surfaces after R_CleanupTriangles, the view matrix and the matrices of
# the spaces of the entities) against the REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 (the real idlib,
# patched in the scratch COPY as that script says) and adds, cut out of the source at build time (see the header of
# harness_backendscene.cpp for the list), the types of Model.h, three functions of tr_main.cpp and the cleanup of tr_trisurf.cpp.
# The data are commercial: the Delphi test TTestD3BackendSceneMarsCity writes them into the folder of DD_D3BACKEND_SCENE_FOLDER
# (outside the repository) and this script writes the answers of the C++ next to them; the test compares them at its next run.
#
# Usage: Tools\Verifica\255\Build-Harness-BackendScene.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild] [-External <folder>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255backendscene'),
	[switch]$NoBuild,
	[string]$External = $env:DD_D3BACKEND_SCENE_FOLDER
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$src = Join-Path $env:TEMP 'dd255backendscenesrc'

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

$exe = Join-Path $Work 'harness.exe'
if (-not $NoBuild) {
	if (Test-Path $src) { Remove-Item -Recurse -Force $src }
	New-Item -ItemType Directory -Force $src | Out-Null
	Copy-Item (Join-Path $root 'Tools\Verifica\108\*') $src -Recurse -Force

	$model = Read-Text (Join-Path $neo 'renderer\Model.h')
	$modelTypes = Get-Match $model '(?s)typedef struct \{\s*// NOTE: making this a glIndex.*?\} srfTriangles_t;' 'srfTriangles_t'
	$modelTypes = [regex]::Replace($modelTypes, '(?s)typedef struct dominantTri_s \{.*?\} dominantTri_t;', '')

	$main = Read-Text (Join-Path $neo 'renderer\tr_main.cpp')
	$trMain = (Get-Function $main 'R_AxisToModelMatrix') + "`n" + (Get-Function $main 'myGlMultMatrix') + "`n" +
		(Get-Function $main 'R_SetViewMatrix')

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
		(Get-Function $tris 'R_RangeCheckIndexes') + "`n" + (Get-Function $tris 'R_CreateDupVerts') + "`n" +
		(Get-Function $tris 'R_FaceNegativePolarity') + "`n" +
		(Get-Match $tris '(?s)typedef struct \{\s*bool\s+polarityUsed\[2\];.*?\} tangentVert_t;' 'tangentVert_t') + "`n" +
		(Get-Function $tris 'R_DuplicateMirroredVertexes') + "`n" + (Get-Function $tris 'R_ReverseTriangles') + "`n" +
		(Get-Function $tris 'R_CopyStaticTriSurf') + "`n" +
		(Get-Match $tris '(?s)typedef struct \{\s*int\s+vertexNum;\s*int\s+faceNum;\s*\} indexSort_t;' 'indexSort_t') + "`n" +
		(Get-Function $tris 'IndexSort') + "`n" + (Get-Function $tris 'R_BuildDominantTris') + "`n" +
		(Get-Function $tris 'R_DeriveUnsmoothedTangents') + "`n" + (Get-Function $tris 'R_DeriveTangents') + "`n" +
		(Get-Match $tris '(?s)typedef struct \{\s*idVec3\s+tangents\[2\];.*?\} faceTangents_t;' 'faceTangents_t') + "`n" +
		(Get-Function $tris 'R_DeriveFaceTangents') + "`n" + (Get-Function $tris 'R_DeriveTangentsWithoutNormals') + "`n" +
		(Get-Function $tris 'R_TestDegenerateTextureSpace') + "`n" + (Get-Function $tris 'R_CleanupTriangles')

	$driver = Read-Text (Join-Path $here 'harness_backendscene.cpp')
	$driver = $driver.Replace('@@MODEL_TYPES@@', $modelTypes).Replace('@@TRMAIN@@', $trMain).Replace('@@TRISURF@@', $triSurf)
	Write-Text (Join-Path $src 'main_backendscene_full.cpp') $driver

	# the C++ library headers of bcc32c need this define with the options of the 108 build
	$b = Read-Text (Join-Path $src 'Build-Harness.ps1')
	Write-Text (Join-Path $src 'Build-Harness.ps1') $b.Replace('-c -w -std=c++11 -I. "harness\$Main"', '-c -w -D_HAS_NOEXCEPT_FUNCTION_TYPE=0 -I. "harness\$Main"')
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_backendscene_full.cpp'
	if (-not (Test-Path $exe)) { throw 'harness not built' }
}

if (-not $External) {
	Write-Host 'no folder: set DD_D3BACKEND_SCENE_FOLDER (or -External) to the folder the Delphi test wrote'
	exit 0
}
& $exe $External
if ($LASTEXITCODE -ne 0) { throw "harness failed (exit $LASTEXITCODE)" }
foreach ($name in 'proc_vertexes.cpp.txt', 'spaces.cpp.txt') {
	Write-Host ("{0,-24} {1,8} lines" -f $name, (Get-Content (Join-Path $External $name) | Measure-Object -Line).Lines)
}
