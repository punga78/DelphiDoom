# Issue #255 (Doom 3, phase 8: the particle systems): builds and runs the parity harness of idRenderModelPrt against the REAL Doom 3
# sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 (the real idlib,
# patched in the scratch COPY as that script says, and here also idMath::FtoiFast: the MSVC inline assembler (fld, fistp: round to
# nearest) is not accepted by bcc32c, it becomes rintf, as for the decals) and adds, cut out of the source at build time: the whole
# framework\DeclTable.h, DeclTable.cpp, DeclParticle.h, DeclParticle.cpp and, of renderer\Model_prt.cpp,
# parametricParticle_SnapshotName and idRenderModelPrt::InstantiateDynamicModel. Every scenario
# Tests\Data\D3Render\particle\scenarios\<name>.scn gives Tests\Data\D3Render\particle\golden\<name>.golden.txt.
# With -External <folder> the scenarios of that folder (written by the test DelphiDoom.Tests.D3Render.ParticleParity with
# DD_D3RENDER_PARTICLE_FOLDER: the particles of mars_city1, commercial data, never in the repository) get their golden beside them.
#
# Usage: Tools\Verifica\255\Build-Harness-Particle.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild] [-Only <scenario>]
#        [-External <folder>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255particle'),
	[switch]$NoBuild,
	[string]$Only = '',
	[string]$External = ''
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3Render\particle'
$src = Join-Path $env:TEMP 'dd255particlesrc'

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

	$tableH = Read-Text (Join-Path $neo 'framework\DeclTable.h')
	$tableCpp = Remove-Includes (Read-Text (Join-Path $neo 'framework\DeclTable.cpp'))
	$particleH = Read-Text (Join-Path $neo 'framework\DeclParticle.h')
	$particleCpp = Remove-Includes (Read-Text (Join-Path $neo 'framework\DeclParticle.cpp'))

	$prt = Read-Text (Join-Path $neo 'renderer\Model_prt.cpp')
	$prtName = Get-Match $prt 'static const char \*parametricParticle_SnapshotName = "[^"]*";' 'parametricParticle_SnapshotName'
	$prtInstantiate = Get-Function $prt 'idRenderModelPrt::InstantiateDynamicModel'

	$driver = Read-Text (Join-Path $here 'harness_particle.cpp')
	$driver = $driver.Replace('@@TABLE_H@@', $tableH).Replace('@@TABLE_CPP@@', $tableCpp)
	$driver = $driver.Replace('@@PARTICLE_H@@', $particleH).Replace('@@PARTICLE_CPP@@', $particleCpp)
	$driver = $driver.Replace('@@PRT_NAME@@', $prtName).Replace('@@PRT_INSTANTIATE@@', $prtInstantiate)
	Write-Text (Join-Path $src 'main_particle_full.cpp') $driver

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
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_particle_full.cpp'
	if (-not (Test-Path $exe)) { throw 'harness not built' }
}

if ($External) {
	foreach ($scn in Get-ChildItem (Join-Path $External '*.scn') | Sort-Object Name) {
		$name = [IO.Path]::GetFileNameWithoutExtension($scn.Name)
		$golden = Join-Path $External "$name.golden.txt"
		& $exe $scn.FullName $golden
		if ($LASTEXITCODE -ne 0) { Write-Host "FAILED $name (exit $LASTEXITCODE)"; continue }
		Write-Host ("{0,-28} {1,8} lines" -f $name, (Get-Content $golden | Measure-Object -Line).Lines)
	}
	return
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
