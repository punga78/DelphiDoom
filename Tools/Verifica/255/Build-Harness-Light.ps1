# Issue #255 (Doom 3, phase 8, fifth slice: the volume of a light): builds and runs the parity harness against the REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 (the real idlib, patched in
# the scratch COPY as that script says) and adds, cut out of the source at build time (see the header of harness_light.cpp for the list):
# the projection, frustum and polytope of a light (tr_lightrun.cpp, tr_polytope.cpp), its areas (RenderWorld.cpp, RenderWorld_load.cpp),
# its scissor rectangle (tr_light.cpp, tr_main.cpp) and the fog of the portals (RenderWorld_portals.cpp). Every scenario
# Tests\Data\D3Render\light\scenarios\<name>.scn gives Tests\Data\D3Render\light\golden\<name>.golden.txt.
#
# Sixth slice: also FloodLightThroughArea_r, FlowLightThroughPortals and the reading of the portals and nodes of a .proc
# (RenderWorld_portals.cpp, RenderWorld_load.cpp); the scenarios Tests\Data\D3Render\lightflow\scenarios\<name>.scn give
# ...\lightflow\golden\<name>.golden.txt, and every <name>.scn in -External (the real mars_city1 written by the tests) gives
# <name>.golden.txt next to it.
#
# Usage: Tools\Verifica\255\Build-Harness-Light.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild] [-Only <scenario>]
#        [-External <folder>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255light'),
	[switch]$NoBuild,
	[string]$Only = '',
	# the folder DelphiDoom.Tests.D3Render writes the scenario of mars_city1 in (DD_D3RENDER_FLOW_FOLDER)
	[string]$External = $env:DD_D3RENDER_FLOW_FOLDER
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3Render\light'
$src = Join-Path $env:TEMP 'dd255lightsrc'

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
function Get-Functions($text, $names) {
	return (($names | ForEach-Object { Get-Function $text $_ }) -join "`n")
}

$exe = Join-Path $Work 'harness.exe'
if (-not $NoBuild) {
	if (Test-Path $src) { Remove-Item -Recurse -Force $src }
	New-Item -ItemType Directory -Force $src | Out-Null
	Copy-Item (Join-Path $root 'Tools\Verifica\108\*') $src -Recurse -Force

	$model = Read-Text (Join-Path $neo 'renderer\Model.h')
	$modelTypes = Get-Match $model '(?s)typedef struct \{\s*// NOTE: making this a glIndex.*?\} srfTriangles_t;' 'srfTriangles_t'
	$modelTypes = [regex]::Replace($modelTypes, '(?s)typedef struct dominantTri_s \{.*?\} dominantTri_t;', '')

	$local = Read-Text (Join-Path $neo 'renderer\tr_local.h')
	$screenRect = Get-Match $local '(?s)class idScreenRect \{.*?\n\};' 'idScreenRect'

	$main = Read-Text (Join-Path $neo 'renderer\tr_main.cpp')
	$trMain = (Get-Function $main 'Clear') + "`n" + (Get-Function $main 'AddPoint') + "`n" + (Get-Function $main 'Expand') + "`n" +
		(Get-Functions $main @('R_AxisToModelMatrix', 'R_LocalVectorToGlobal', 'R_LocalPlaneToGlobal', 'R_TransformModelToClip',
			'R_TransformClipToDevice', 'myGlMultMatrix', 'R_SetViewMatrix', 'R_SetupProjection'))
	# idMath::SinCos is fsincos: the copy of the idlib falls back to sinf/cosf, which differ by an ULP or two
	$frustum = (Get-Function $main 'R_SetupViewFrustum').Replace('idMath::SinCos( ang, xs, xc );', 'xs = (float)sinl( ang ); xc = (float)cosl( ang );')
	if ($frustum -notmatch 'sinl') { throw 'R_SetupViewFrustum layout changed' }
	$trMain += "`n" + $frustum

	$tris = Read-Text (Join-Path $neo 'renderer\tr_trisurf.cpp')
	$triSurf = Get-Function $tris 'R_BoundTriSurf'

	$poly = Get-Function (Read-Text (Join-Path $neo 'renderer\tr_polytope.cpp')) 'R_PolytopeSurface'

	$run = Read-Text (Join-Path $neo 'renderer\tr_lightrun.cpp')
	$lightRun = Get-Functions $run @('R_SetLightProject', 'R_SetLightFrustum', 'R_FreeLightDefFrustum', 'R_DeriveLightData',
		'R_CreateLightRefs', 'WindingCompletelyInsideLight')

	$light = Read-Text (Join-Path $neo 'renderer\tr_light.cpp')
	$lightScissor = Get-Functions $light @('R_ClippedLightScissorRectangle', 'R_CalcLightScissorRectangle')

	$portals = Read-Text (Join-Path $neo 'renderer\RenderWorld_portals.cpp')
	# sixth slice: the stack of the flow and the flow of a light with a prelight model; the reading of the portals and nodes
	$portalStack = Get-Match $portals '(?s)const int MAX_PORTAL_PLANES.*?\} portalStack_t;' 'portalStack_t'
	$world = (Get-Functions (Read-Text (Join-Path $neo 'renderer\RenderWorld.cpp')) @('PointInArea', 'PushVolumeIntoTree_r', 'PushVolumeIntoTree')) + "`n" +
		(Get-Functions (Read-Text (Join-Path $neo 'renderer\RenderWorld_load.cpp')) @('CommonChildrenArea_r', 'ParseInterAreaPortals', 'ParseNodes')) + "`n" +
		(Get-Functions $portals @('PortalIsFoggedOut', 'FloodLightThroughArea_r', 'FlowLightThroughPortals'))

	$driver = Read-Text (Join-Path $here 'harness_light.cpp')
	$driver = $driver.Replace('@@MODEL_TYPES@@', $modelTypes).Replace('@@SCREENRECT@@', $screenRect).Replace('@@TRMAIN@@', $trMain)
	$driver = $driver.Replace('@@TRISURF@@', $triSurf).Replace('@@POLYTOPE@@', $poly).Replace('@@LIGHTRUN@@', $lightRun)
	$driver = $driver.Replace('@@LIGHT@@', $lightScissor).Replace('@@WORLD@@', $world).Replace('@@PORTALSTACK@@', $portalStack)
	Write-Text (Join-Path $src 'main_light_full.cpp') $driver

	# the C++ library headers of bcc32c need this define with the options of the 108 build
	$b = Read-Text (Join-Path $src 'Build-Harness.ps1')
	Write-Text (Join-Path $src 'Build-Harness.ps1') $b.Replace('-c -w -std=c++11 -I. "harness\$Main"', '-c -w -D_HAS_NOEXCEPT_FUNCTION_TYPE=0 -I. "harness\$Main"')
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_light_full.cpp'
	if (-not (Test-Path $exe)) { throw 'harness not built' }
}

# the volume of a light (fifth slice), the flow of the lights through the portals (sixth slice: Tests\Data\D3Render\lightflow) and,
# when DelphiDoom.Tests.D3Render wrote it, the scenario of the real mars_city1 in -External (never in the repository: the
# golden is written next to it and the test compares it at the next run)
$sets = @($data, (Join-Path $root 'Tests\Data\D3Render\lightflow'))
foreach ($set in $sets) {
	New-Item -ItemType Directory -Force (Join-Path $set 'golden') | Out-Null
	foreach ($scn in Get-ChildItem (Join-Path $set 'scenarios\*.scn') | Sort-Object Name) {
		$name = [IO.Path]::GetFileNameWithoutExtension($scn.Name)
		if ($Only -and ($name -ne $Only)) { continue }
		$golden = Join-Path $set "golden\$name.golden.txt"
		& $exe $scn.FullName $golden
		if ($LASTEXITCODE -ne 0) { Write-Host "FAILED $name (exit $LASTEXITCODE)"; continue }
		Write-Host ("{0,-28} {1,6} lines" -f $name, (Get-Content $golden | Measure-Object -Line).Lines)
	}
}
if ($External -and (Test-Path $External)) {
	foreach ($scn in Get-ChildItem (Join-Path $External '*.scn') | Sort-Object Name) {
		$golden = [IO.Path]::ChangeExtension($scn.FullName, '.golden.txt')
		& $exe $scn.FullName $golden
		if ($LASTEXITCODE -ne 0) { Write-Host "FAILED $($scn.Name) (exit $LASTEXITCODE)"; continue }
		Write-Host ("{0,-28} {1,6} lines (external)" -f $scn.BaseName, (Get-Content $golden | Measure-Object -Line).Lines)
	}
}
