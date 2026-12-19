# Issue #255 (Doom 3, phase 8, the guis drawn): builds and runs the parity harness of the gui model against the REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 (the real idlib,
# patched in the scratch COPY as that script says) and adds, cut out of the source at build time: the class idGuiModel of
# GuiModel.h, GuiModel.cpp without WriteToDemo, ReadFromDemo and EmitFullScreen, myGlMultMatrix of tr_main.cpp and
# R_SurfaceToTextureAxis and R_RenderGuiSurf of tr_guisurf.cpp. Every input gives a golden:
#   Tests\Data\D3Render\guimodel\scenarios\<name>.scn       -> Tests\Data\D3Render\guimodel\golden\<name>.golden.txt
#   Tests\Data\Gui\draw\<name>.golden.txt (the draw calls the REAL ui code made, Tools\Verifica\111)
#                                                           -> Tests\Data\D3Render\guimodel\golden\gui_<name>.golden.txt
#
# Usage: Tools\Verifica\255\Build-Harness-GuiModel.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild] [-Only <name>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255guimodel'),
	[switch]$NoBuild,
	[string]$Only = ''
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3Render\guimodel'
$src = Join-Path $env:TEMP 'dd255guimodelsrc'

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
	return $text.Replace('#include "../idlib/precompiled.h"', '').Replace('#pragma hdrstop', '').Replace('#include "tr_local.h"', '')
}

$exe = Join-Path $Work 'harness.exe'
if (-not $NoBuild) {
	if (Test-Path $src) { Remove-Item -Recurse -Force $src }
	New-Item -ItemType Directory -Force $src | Out-Null
	Copy-Item (Join-Path $root 'Tools\Verifica\108\*') $src -Recurse -Force

	$guiH = Read-Text (Join-Path $neo 'renderer\GuiModel.h')
	$guiTypes = Get-Match $guiH '(?s)typedef struct \{\s*const idMaterial\s*\*material;.*?\} guiModelSurface_t;' 'guiModelSurface_t'
	$guiClass = Get-Match $guiH '(?s)class idGuiModel \{.*?\n\};' 'idGuiModel'

	$guiCpp = Remove-Includes (Read-Text (Join-Path $neo 'renderer\GuiModel.cpp'))
	foreach ($name in 'idGuiModel::WriteToDemo', 'idGuiModel::ReadFromDemo', 'idGuiModel::EmitFullScreen') {
		$guiCpp = $guiCpp.Replace((Get-Function $guiCpp $name), '')
	}

	$main = Read-Text (Join-Path $neo 'renderer\tr_main.cpp')
	$trMain = Get-Function $main 'myGlMultMatrix'

	$surf = Read-Text (Join-Path $neo 'renderer\tr_guisurf.cpp')
	$guiSurf = (Get-Function $surf 'R_SurfaceToTextureAxis') + "`n" + (Get-Function $surf 'R_RenderGuiSurf')

	$driver = Read-Text (Join-Path $here 'harness_guimodel.cpp')
	$driver = $driver.Replace('@@TRMAIN@@', $trMain).Replace('@@GUIMODEL_H@@', $guiTypes + "`n" + $guiClass)
	$driver = $driver.Replace('@@GUIMODEL_CPP@@', $guiCpp).Replace('@@GUISURF@@', $guiSurf)
	Write-Text (Join-Path $src 'main_guimodel_full.cpp') $driver

	# the C++ library headers of bcc32c need this define with the options of the 108 build
	$b = Read-Text (Join-Path $src 'Build-Harness.ps1')
	$b = $b.Replace('-c -w -std=c++11 -I. "harness\$Main"', '-c -w -D_HAS_NOEXCEPT_FUNCTION_TYPE=0 -I. "harness\$Main"')
	Write-Text (Join-Path $src 'Build-Harness.ps1') $b
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_guimodel_full.cpp'
	if (-not (Test-Path $exe)) { throw 'harness not built' }
}

New-Item -ItemType Directory -Force (Join-Path $data 'golden') | Out-Null
$inputs = @()
foreach ($scn in Get-ChildItem (Join-Path $data 'scenarios\*.scn') | Sort-Object Name) {
	$inputs += [pscustomobject]@{ Name = [IO.Path]::GetFileNameWithoutExtension($scn.Name); Path = $scn.FullName }
}
foreach ($gui in Get-ChildItem (Join-Path $root 'Tests\Data\Gui\draw\*.golden.txt') | Sort-Object Name) {
	$inputs += [pscustomobject]@{ Name = 'gui_' + $gui.Name.Replace('.golden.txt', ''); Path = $gui.FullName }
}
foreach ($item in $inputs) {
	if ($Only -and ($item.Name -ne $Only)) { continue }
	$golden = Join-Path $data "golden\$($item.Name).golden.txt"
	& $exe $item.Path $golden
	if ($LASTEXITCODE -ne 0) { Write-Host "FAILED $($item.Name) (exit $LASTEXITCODE)"; continue }
	Write-Host ("{0,-28} {1,6} lines" -f $item.Name, (Get-Content $golden | Measure-Object -Line).Lines)
}
