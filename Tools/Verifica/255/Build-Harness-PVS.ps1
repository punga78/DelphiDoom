# Issue #255 (Doom 3, phase 8: idPVS): builds and runs the sixth parity harness against the REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 (the real idlib, patched in
# the scratch COPY as that script says) and adds, cut out of the source at build time, the REAL game\Pvs.h and the REAL game\Pvs.cpp without
# the debug drawing (DrawPVS, DrawCurrentPVS and the network functions need the renderer and the bit messages). The render world is a stub that
# answers from a dump of the portals (harness_pvs.cpp). Every file <dump>.dump.txt of -Data (default Tests\Data\D3PVS\scenarios) gives
# <name>.golden.txt in Tests\Data\D3PVS\golden; a dump of data that is not in the repository (mars_city1) is passed with -Dump and gives -Result.
#
# Usage: Tools\Verifica\255\Build-Harness-PVS.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild] [-Dump <file> -Result <file>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255pvs'),
	[switch]$NoBuild,
	[string]$Dump = '',
	[string]$Result = ''
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3PVS'
$src = Join-Path $env:TEMP 'dd255pvssrc'

function Read-Text($path) { [IO.File]::ReadAllText($path, [Text.Encoding]::GetEncoding(1252)).Replace("`r`n", "`n") }
function Write-Text($path, $text) { [IO.File]::WriteAllText($path, $text, [Text.Encoding]::GetEncoding(1252)) }

$exe = Join-Path $Work 'harness.exe'
if (-not $NoBuild) {
	if (Test-Path $src) { Remove-Item -Recurse -Force $src }
	New-Item -ItemType Directory -Force $src | Out-Null
	Copy-Item (Join-Path $root 'Tools\Verifica\108\*') $src -Recurse -Force

	$pvsH = Read-Text (Join-Path $neo 'game\Pvs.h')
	$pvs = Read-Text (Join-Path $neo 'game\Pvs.cpp')
	$pvs = $pvs.Replace('#include "../idlib/precompiled.h"', '').Replace('#pragma hdrstop', '').Replace('#include "Game_local.h"', '')
	# the debug drawing and the network functions come after InCurrentPVS: cut from the comment above the first DrawPVS
	$draw = $pvs.IndexOf('void idPVS::DrawPVS')
	if ($draw -lt 0) { throw 'DrawPVS not found: Pvs.cpp changed' }
	$cut = $pvs.LastIndexOf('/*', $draw)
	$pvs = $pvs.Substring(0, $cut)

	$main = Read-Text (Join-Path $here 'harness_pvs.cpp')
	$main = $main.Replace('@@PVS_H@@', $pvsH).Replace('@@PVS_REAL@@', $pvs)
	Write-Text (Join-Path $src 'main_pvs_full.cpp') $main

	# the C++ library headers of bcc32c need this define with the options of the 108 build
	$b = Read-Text (Join-Path $src 'Build-Harness.ps1')
	Write-Text (Join-Path $src 'Build-Harness.ps1') $b.Replace('-c -w -std=c++11 -I. "harness\$Main"', '-c -w -D_HAS_NOEXCEPT_FUNCTION_TYPE=0 -I. "harness\$Main"')
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_pvs_full.cpp'
	if (-not (Test-Path $exe)) { throw 'harness not built' }
}

if ($Dump) {
	& $exe $Dump $Result
	if ($LASTEXITCODE -ne 0) { Write-Host "FAILED (exit $LASTEXITCODE)" }
	exit
}

New-Item -ItemType Directory -Force (Join-Path $data 'golden') | Out-Null
foreach ($d in Get-ChildItem (Join-Path $data 'scenarios\*.dump.txt') | Sort-Object Name) {
	$name = $d.Name -replace '\.dump\.txt$', ''
	$golden = Join-Path $data "golden\$name.golden.txt"
	& $exe $d.FullName $golden
	if ($LASTEXITCODE -ne 0) { Write-Host "FAILED $name (exit $LASTEXITCODE)"; continue }
	Write-Host ("{0,-28} {1,6} lines" -f $name, (Get-Content $golden | Measure-Object -Line).Lines)
}
