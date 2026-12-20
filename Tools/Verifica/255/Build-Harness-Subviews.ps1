# Issue #255 (Doom 3, phase 8, ARB2 backend, slice 8: the subviews, RC_COPY_RENDER, the copy of _currentRender and the cinematics):
# builds and runs the parity harness against the REAL Doom 3 sources (harness_subviews.cpp, a copy of harness_shaderpasses.cpp of
# slice 6 with the real idImage::CopyFramebuffer, UploadScratch, GetDownsize and MakePowerOfTwo).
#
# Reads Reference\doom3\neo (never copies anything into the repository). Cuts out of the source at build time (see the header of
# harness_subviews.cpp) the types of Image.h, Material.h and tr_local.h and the functions of tr_main.cpp, tr_backend.cpp,
# tr_render.cpp, tr_light.cpp, draw_common.cpp, tr_rendertools.cpp, Image_load.cpp and Image_init.cpp, and compiles them with
# bcc32c (no idlib). Every scenario Tests\Data\D3Backend\subviews\scenarios\<name>.scn gives
# Tests\Data\D3Backend\subviews\golden\<name>.golden.txt; -External <folder> runs the scenarios of a folder outside the
# repository (the one of mars_city1, written by the test SceneMarsCity with DD_D3SUBVIEWS_FOLDER) and writes the golden next
# to them.
#
# Usage: Tools\Verifica\255\Build-Harness-Subviews.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild] [-Only <scenario>]
#        [-External <folder>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255subviews'),
	[string]$Compiler = 'C:\Program Files (x86)\Embarcadero\Studio\22.0\bin\bcc32c.exe',
	[switch]$NoBuild,
	[string]$Only = '',
	[string]$External = ''
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3Backend\subviews'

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

$exe = Join-Path $Work 'harness_subviews.exe'
if (-not $NoBuild) {
	if (-not (Test-Path $Compiler)) { throw "bcc32c not found: $Compiler" }
	if (Test-Path $Work) { Remove-Item -Recurse -Force $Work }
	New-Item -ItemType Directory -Force $Work | Out-Null
	Copy-Item (Join-Path $neo 'renderer\glext.h') (Join-Path $Work 'glext.h')

	$image = Read-Text (Join-Path $neo 'renderer\Image.h')
	$imageTypes = (Get-Match $image '(?s)typedef enum \{\s*TT_DISABLED.*?\} textureType_t;' 'textureType_t') + "`n" +
		(Get-Match $image '(?s)typedef enum \{\s*TD_SPECULAR.*?\} textureDepth_t;' 'textureDepth_t')
	$material = Read-Text (Join-Path $neo 'renderer\Material.h')
	$materialTypes = (Get-Match $material '(?s)typedef enum \{\s*DI_STATIC.*?\} dynamicidImage_t;' 'dynamicidImage_t') + "`n" +
		(Get-Match $material '(?s)typedef struct \{\s*int\s+registers\[4\];.*?\} shaderStage_t;' 'colorStage_t .. shaderStage_t') + "`n" +
		(Get-Match $material '(?s)typedef enum \{\s*MC_BAD.*?\} materialSort_t;' 'materialCoverage_t, materialSort_t') + "`n" +
		(Get-Match $material '(?s)typedef enum \{\s*CT_FRONT_SIDED.*?\} cullType_t;' 'cullType_t') + "`n" +
		(Get-Match $material '(?s)typedef enum \{\s*MF_DEFAULTED.*?\} materialFlags_t;' 'materialFlags_t')
	$local = Read-Text (Join-Path $neo 'renderer\tr_local.h')
	$localTypes = (Get-Match $local '(?s)class idScreenRect \{.*?\n\};' 'idScreenRect') + "`n" +
		(Get-Match $local '(?s)typedef enum \{\s*RC_NOP.*?\} copyRenderCommand_t;' 'renderCommand_t .. copyRenderCommand_t') + "`n" +
		(Get-Match $local '(?s)typedef struct \{\s*int\s+current2DMap;.*?\} backEndCounters_t;' 'tmu_t .. backEndCounters_t') + "`n" +
		(Get-Match $local '(?s)const int GLS_SRCBLEND_ZERO.*?const int GLS_DEFAULT[^\n]*' 'GLS_*') + "`n" +
		(Get-Match $local '(?s)typedef enum \{\s*BE_ARB,.*?\} backEndName_t;' 'backEndName_t') + "`n" +
		(Get-Match $local '(?s)typedef enum \{\s*PROG_INVALID,.*?\} program_t;' 'program_t') + "`n" +
		(Get-Match $local '(?s)const float\s+DEFAULT_FOG_DISTANCE.*?const float\s+FOG_ENTER[^\n]*' 'DEFAULT_FOG_DISTANCE, FOG_ENTER')
	$trMain = Get-Functions 'renderer\tr_main.cpp' @('idScreenRect::Equals', 'R_GlobalPlaneToLocal', 'R_GlobalPointToLocal',
		'myGlMultMatrix', 'R_TransposeGLMatrix')
	$trLight = Get-Functions 'renderer\tr_light.cpp' @('R_SkyboxTexGen')
	$images = (Get-Functions 'renderer\Image_load.cpp' @('MakePowerOfTwo', 'idImage::GetDownsize', 'idImage::Bind',
		'idImage::CopyFramebuffer', 'idImage::UploadScratch')) + (Get-Functions 'renderer\Image_init.cpp' @('idImageManager::BindNull'))
	$trBackend = Get-Functions 'renderer\tr_backend.cpp' @('RB_SetDefaultGLState', 'GL_SelectTexture', 'GL_Cull', 'GL_TexEnv',
		'GL_ClearStateDelta', 'GL_State', 'RB_SetGL2D', 'RB_SetBuffer', 'RB_SwapBuffers', 'RB_CopyRender', 'RB_ExecuteBackEndCommands')
	$trRender = Get-Functions 'renderer\tr_render.cpp' @('RB_DrawElementsWithCounters', 'RB_EnterWeaponDepthHack',
		'RB_EnterModelDepthHack', 'RB_LeaveDepthHack', 'RB_RenderDrawSurfListWithFunction', 'RB_GetShaderTextureMatrix',
		'RB_LoadShaderTextureMatrix', 'RB_DetermineLightScale', 'RB_BeginDrawingView', 'RB_DrawView',
		'RB_RenderTriangleSurface', 'RB_T_RenderTriangleSurface', 'RB_RenderDrawSurfChainWithFunction',
		'RB_BindVariableStageImage')
	$drawCommon = Get-Functions 'renderer\draw_common.cpp' @('RB_PrepareStageTexturing', 'RB_FinishStageTexturing',
		'RB_T_FillDepthBuffer', 'RB_STD_FillDepthBuffer', 'RB_SetProgramEnvironment', 'RB_SetProgramEnvironmentSpace',
		'RB_STD_T_RenderShaderPasses', 'RB_STD_DrawShaderPasses', 'RB_T_BlendLight', 'RB_BlendLight', 'RB_T_BasicFog',
		'RB_FogPass', 'RB_STD_FogAllLights', 'RB_STD_LightScale', 'RB_STD_DrawView')
	$renderTools = Get-Functions 'renderer\tr_rendertools.cpp' @('RB_RenderDebugTools')

	$driver = Read-Text (Join-Path $here 'harness_subviews.cpp')
	$driver = $driver.Replace('@@IMAGE_TYPES@@', $imageTypes).Replace('@@MATERIAL_TYPES@@', $materialTypes)
	$driver = $driver.Replace('@@TRLOCAL_TYPES@@', $localTypes).Replace('@@TRMAIN@@', $trMain).Replace('@@TRLIGHT@@', $trLight).Replace('@@IMAGES@@', $images)
	$driver = $driver.Replace('@@TRBACKEND@@', $trBackend).Replace('@@TRRENDER@@', $trRender)
	$driver = $driver.Replace('@@DRAWCOMMON@@', $drawCommon).Replace('@@RENDERTOOLS@@', $renderTools)
	Write-Text (Join-Path $Work 'main_subviews.cpp') $driver

	Push-Location $Work
	try {
		# NDEBUG: the asserts of the original are not in its release build
		$out = & $Compiler -w -DNDEBUG -I. main_subviews.cpp -o harness_subviews.exe 2>&1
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
