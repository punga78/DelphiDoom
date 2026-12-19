# Issue #255 (Doom 3, phase 8, ARB2 backend, slice 3: the light loop and the stencil shadows): builds and runs the parity harness
# against the REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). Cuts out of the source at build time (see the header of
# harness_stencilshadow.cpp) the types of Image.h, Material.h and tr_local.h and the functions of tr_main.cpp, tr_backend.cpp,
# tr_render.cpp, tr_light.cpp, Simd_Generic.cpp, draw_common.cpp, draw_arb2.cpp and Image_init.cpp, and compiles them with
# bcc32c (no idlib). Every scenario Tests\Data\D3Backend\shadow\scenarios\<name>.scn gives
# Tests\Data\D3Backend\shadow\golden\<name>.golden.txt; -External <folder> runs the scenarios of a folder outside the repository
# (the one of mars_city1, written by the test MarsCityShadows with DD_D3SHADOW_FOLDER) and writes the golden next to them.
#
# Usage: Tools\Verifica\255\Build-Harness-StencilShadow.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild] [-Only <scenario>]
#        [-External <folder>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255stencilshadow'),
	[string]$Compiler = 'C:\Program Files (x86)\Embarcadero\Studio\22.0\bin\bcc32c.exe',
	[switch]$NoBuild,
	[string]$Only = '',
	[string]$External = ''
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3Backend\shadow'

function Read-Text($path) { [IO.File]::ReadAllText($path, [Text.Encoding]::GetEncoding(1252)).Replace("`r`n", "`n") }
function Write-Text($path, $text) { [IO.File]::WriteAllText($path, $text, [Text.Encoding]::GetEncoding(1252)) }
function Get-Match($text, $pattern, $what) {
	$m = [regex]::Match($text, $pattern)
	if (-not $m.Success) { throw "not found: $what" }
	return $m.Value
}
# a function definition: its first line starts at column 0, the parameters reach '{' without ';', the body ends at the first '}' at column 0
function Get-Function($text, $name) {
	return (Get-Match $text ("(?ms)^[A-Za-z_][^\n(;]*\b" + [regex]::Escape($name) + "\s*\([^;{]*?\{[ \t]*\n.*?^\}[ \t]*\n") $name)
}
function Get-Functions($file, $names) {
	$text = Read-Text (Join-Path $neo $file)
	$result = ''
	foreach ($name in $names) { $result += (Get-Function $text $name) + "`n" }
	return $result
}

$exe = Join-Path $Work 'harness_stencilshadow.exe'
if (-not $NoBuild) {
	if (-not (Test-Path $Compiler)) { throw "bcc32c not found: $Compiler" }
	if (Test-Path $Work) { Remove-Item -Recurse -Force $Work }
	New-Item -ItemType Directory -Force $Work | Out-Null
	Copy-Item (Join-Path $neo 'renderer\glext.h') (Join-Path $Work 'glext.h')

	$image = Read-Text (Join-Path $neo 'renderer\Image.h')
	$imageTypes = Get-Match $image '(?s)typedef enum \{\s*TT_DISABLED.*?\} textureType_t;' 'textureType_t'
	$material = Read-Text (Join-Path $neo 'renderer\Material.h')
	$materialTypes = Get-Match $material '(?s)typedef enum \{\s*CT_FRONT_SIDED.*?\} cullType_t;' 'cullType_t'
	$local = Read-Text (Join-Path $neo 'renderer\tr_local.h')
	$localTypes = (Get-Match $local '(?s)class idScreenRect \{.*?\n\};' 'idScreenRect') + "`n" +
		(Get-Match $local '(?s)typedef struct \{\s*int\s+current2DMap;.*?\} backEndCounters_t;' 'tmu_t .. backEndCounters_t') + "`n" +
		(Get-Match $local '(?s)const int GLS_SRCBLEND_ZERO.*?const int GLS_DEFAULT[^\n]*' 'GLS_*') + "`n" +
		(Get-Match $local '(?s)typedef enum \{\s*PROG_INVALID,.*?\} program_t;' 'program_t') + "`n" +
		(Get-Match $local '(?s)typedef enum \{\s*PP_LIGHT_ORIGIN = 4,.*?\} programParameter_t;' 'programParameter_t')
	$trMain = Get-Functions 'renderer\tr_main.cpp' @('idScreenRect::Equals', 'R_GlobalPointToLocal')
	$images = Get-Functions 'renderer\Image_init.cpp' @('idImageManager::BindNull')
	$trBackend = Get-Functions 'renderer\tr_backend.cpp' @('RB_SetDefaultGLState', 'GL_SelectTexture', 'GL_Cull', 'GL_TexEnv',
		'GL_ClearStateDelta', 'GL_State')
	$trRender = Get-Functions 'renderer\tr_render.cpp' @('RB_DrawShadowElementsWithCounters', 'RB_EnterWeaponDepthHack',
		'RB_EnterModelDepthHack', 'RB_LeaveDepthHack', 'RB_RenderDrawSurfChainWithFunction')
	$trLight = Get-Functions 'renderer\tr_light.cpp' @('R_CreatePrivateShadowCache', 'R_CreateVertexProgramShadowCache')
	$simd = Get-Functions 'idlib\math\Simd_Generic.cpp' @('idSIMD_Generic::CreateVertexProgramShadowCache')
	$drawCommon = Get-Functions 'renderer\draw_common.cpp' @('RB_T_Shadow', 'RB_StencilShadowPass')
	$drawArb2 = Get-Functions 'renderer\draw_arb2.cpp' @('RB_ARB2_DrawInteractions')

	$driver = Read-Text (Join-Path $here 'harness_stencilshadow.cpp')
	$driver = $driver.Replace('@@IMAGE_TYPES@@', $imageTypes).Replace('@@MATERIAL_TYPES@@', $materialTypes)
	$driver = $driver.Replace('@@TRLOCAL_TYPES@@', $localTypes).Replace('@@TRMAIN@@', $trMain).Replace('@@IMAGES@@', $images)
	$driver = $driver.Replace('@@TRBACKEND@@', $trBackend).Replace('@@TRRENDER@@', $trRender).Replace('@@TRLIGHT@@', $trLight)
	$driver = $driver.Replace('@@SIMD@@', $simd).Replace('@@DRAWCOMMON@@', $drawCommon).Replace('@@DRAWARB2@@', $drawArb2)
	Write-Text (Join-Path $Work 'main_stencilshadow.cpp') $driver

	Push-Location $Work
	try {
		# NDEBUG: the asserts of the original are not in its release build
		$out = & $Compiler -w -DNDEBUG -I. main_stencilshadow.cpp -o harness_stencilshadow.exe 2>&1
		if ($LASTEXITCODE -ne 0) { $out | Where-Object { "$_" -match 'error' } | Select-Object -First 30 | ForEach-Object { Write-Host $_ }; throw 'compilation failed' }
	} finally {
		Pop-Location
	}
	if (-not (Test-Path $exe)) { throw 'harness not built' }
}

function Invoke-Scenarios($scenarioFolder, $goldenFolder) {
	New-Item -ItemType Directory -Force $goldenFolder | Out-Null
	foreach ($scn in Get-ChildItem (Join-Path $scenarioFolder '*.scn') | Sort-Object Name) {
		$name = [IO.Path]::GetFileNameWithoutExtension($scn.Name)
		if ($Only -and ($name -ne $Only)) { continue }
		$golden = Join-Path $goldenFolder "$name.golden.txt"
		& $exe $scn.FullName $golden
		if ($LASTEXITCODE -ne 0) { Write-Host "FAILED $name (exit $LASTEXITCODE)"; continue }
		Write-Host ("{0,-28} {1,6} lines" -f $name, (Get-Content $golden | Measure-Object -Line).Lines)
	}
}

if ($External) {
	Invoke-Scenarios $External $External
} else {
	Invoke-Scenarios (Join-Path $data 'scenarios') (Join-Path $data 'golden')
}
