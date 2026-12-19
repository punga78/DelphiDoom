# Issue #255 (Doom 3, the combat model of the actors: the trace against the triangles of a render model): builds and runs the parity
# harness against the REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 (the real idlib,
# patched in the scratch COPY as that script says) and adds, cut out of the source at build time: R_DeriveFacePlanes
# (renderer\tr_trisurf.cpp), R_LocalTrace (renderer\tr_trace.cpp) and idMD5Mesh::NearestJoint (renderer\Model_md5.cpp), compiled with
# harness_trace.cpp (srfTriangles_t and idMD5Mesh are fakes with the members the real code uses; the SIMD processor is the generic one).
# Scenarios Tests\Data\D3Game\trace\scenarios\<name>.scn give Tests\Data\D3Game\trace\golden\<name>.golden.txt.
#
# Usage: Tools\Verifica\255\Build-Harness-Trace.ps1 [-Reference <path>] [-Work <scratch>] [-Only <scenario>] [-NoBuild]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255trace'),
	[string]$Only = '',
	[switch]$NoBuild
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3Game\trace'
$src = Join-Path $env:TEMP 'dd255tracesrc'

function Read-Text($path) { [IO.File]::ReadAllText($path, [Text.Encoding]::GetEncoding(1252)).Replace("`r`n", "`n") }
function Write-Text($path, $text) { [IO.File]::WriteAllText($path, $text, [Text.Encoding]::GetEncoding(1252)) }
# a function definition: its first line starts at column 0, the parameters reach '{' without ';', the body ends at the first '}' at column 0
function Get-Function($text, $name) {
	$m = [regex]::Match($text, "(?ms)^[A-Za-z_][^\n(;]*\b" + [regex]::Escape($name) + "\([^;{]*?\{[ \t]*\n.*?^\}[ \t]*\n")
	if (-not $m.Success) { throw "not found: $name" }
	return $m.Value
}

$exe = Join-Path $Work 'harness.exe'
if (-not $NoBuild) {
	if (Test-Path $src) { Remove-Item -Recurse -Force $src }
	New-Item -ItemType Directory -Force $src | Out-Null
	Copy-Item (Join-Path $root 'Tools\Verifica\108\*') $src -Recurse -Force

	$bodies = (Get-Function (Read-Text (Join-Path $neo 'renderer\tr_trisurf.cpp')) 'R_DeriveFacePlanes') + "`n" +
		(Get-Function (Read-Text (Join-Path $neo 'renderer\tr_trace.cpp')) 'R_LocalTrace') + "`n" +
		(Get-Function (Read-Text (Join-Path $neo 'renderer\Model_md5.cpp')) 'idMD5Mesh::NearestJoint')

	$main = Read-Text (Join-Path $here 'harness_trace.cpp')
	$main = $main.Replace('@@BODIES@@', $bodies)
	Write-Text (Join-Path $src 'main_trace_full.cpp') $main

	# the C++ library headers of bcc32c need this define with the options of the 108 build
	$b = Read-Text (Join-Path $src 'Build-Harness.ps1')
	Write-Text (Join-Path $src 'Build-Harness.ps1') $b.Replace('-c -w -std=c++11 -I. "harness\$Main"', '-c -w -D_HAS_NOEXCEPT_FUNCTION_TYPE=0 -I. "harness\$Main"')
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_trace_full.cpp'
	if (-not (Test-Path $exe)) { throw 'harness not built' }
}

New-Item -ItemType Directory -Force (Join-Path $data 'golden') | Out-Null
$total = 0
foreach ($scn in Get-ChildItem (Join-Path $data 'scenarios\*.scn') | Sort-Object Name) {
	$name = [IO.Path]::GetFileNameWithoutExtension($scn.Name)
	if ($Only -and ($name -ne $Only)) { continue }
	$golden = Join-Path $data "golden\$name.golden.txt"
	& $exe $scn.FullName $golden
	if ($LASTEXITCODE -ne 0) { Write-Host "FAILED $name (exit $LASTEXITCODE)"; continue }
	$n = (Get-Content $golden | Measure-Object -Line).Lines
	$total += $n
	Write-Host ("{0,-28} {1,6} lines" -f $name, $n)
}
Write-Host "Total golden lines: $total"
