# Issue #255 (Doom 3, phase 8, ARB2 backend, slice 4: the ARB programs): builds and runs the parity harness against the REAL
# Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). Cuts out of the source at build time (see the header of
# harness_programs.cpp): program_t of tr_local.h, progDef_t, MAX_GLPROGS, progs[], R_LoadARBProgram, R_FindARBProgram,
# R_ReloadARBPrograms_f and R_ARB2_Init of draw_arb2.cpp, idStr::StripFileExtension and idStr::Icmp of idlib\Str.cpp. Every
# scenario Tests\Data\D3Backend\programs\scenarios\<name>.scn gives Tests\Data\D3Backend\programs\golden\<name>.golden.txt (the
# programs of those scenarios are written for the test, in Tests\Data\D3Backend\programs\glprogs).
#
# -External <folder> (commercial data, never in the repository): extracts glprogs/* of <Data>\base\pak000.pk4 into
# <folder>\glprogs, runs Tests\Data\D3Backend\programs\real\real.scn on it and writes <folder>\real.golden.txt, which
# TTestD3BackendArbProgramsRealData (Tests.D3BackendScene, with DD_D3PROGRAMS_FOLDER=<folder>) compares with the programs that
# the Delphi side reads from the pk4 through its own file system. Delete the folder after.
#
# Usage: Tools\Verifica\255\Build-Harness-Programs.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild] [-Only <scenario>]
#        [-External <folder>] [-Data <doom3 folder>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255programs'),
	[string]$Compiler = 'C:\Program Files (x86)\Embarcadero\Studio\22.0\bin\bcc32c.exe',
	[switch]$NoBuild,
	[string]$Only = '',
	[string]$External = '',
	[string]$Data = 'C:\Progetti\DelphiDoom\Reference\_dati\doom3'
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$dataArea = Join-Path $root 'Tests\Data\D3Backend\programs'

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

$exe = Join-Path $Work 'harness_programs.exe'
if (-not $NoBuild) {
	if (-not (Test-Path $Compiler)) { throw "bcc32c not found: $Compiler" }
	if (Test-Path $Work) { Remove-Item -Recurse -Force $Work }
	New-Item -ItemType Directory -Force $Work | Out-Null
	Copy-Item (Join-Path $neo 'renderer\glext.h') (Join-Path $Work 'glext.h')

	$local = Read-Text (Join-Path $neo 'renderer\tr_local.h')
	$programType = Get-Match $local '(?s)typedef enum \{\s*PROG_INVALID.*?\} program_t;' 'program_t'
	$arb2 = Read-Text (Join-Path $neo 'renderer\draw_arb2.cpp')
	$drawArb2 = (Get-Match $arb2 '(?s)typedef struct \{\s*GLenum\s+target;.*?\} progDef_t;' 'progDef_t') + "`n" +
		(Get-Match $arb2 'static\s+const\s+int\s+MAX_GLPROGS\s*=\s*\d+;' 'MAX_GLPROGS') + "`n" +
		(Get-Match $arb2 '(?ms)^// a single file can have both.*?^\};' 'progs[]') + "`n"
	foreach ($name in 'R_LoadARBProgram', 'R_FindARBProgram', 'R_ReloadARBPrograms_f', 'R_ARB2_Init') {
		$drawArb2 += (Get-Function $arb2 $name) + "`n"
	}
	$str = Read-Text (Join-Path $neo 'idlib\Str.cpp')
	$strFunctions = (Get-Function $str 'idStr::StripFileExtension') + "`n" + (Get-Function $str 'idStr::Icmp') + "`n"

	$driver = Read-Text (Join-Path $here 'harness_programs.cpp')
	$driver = $driver.Replace('@@PROGRAM_T@@', $programType).Replace('@@DRAW_ARB2@@', $drawArb2)
	$driver = $driver.Replace('@@STR_FUNCTIONS@@', $strFunctions)
	Write-Text (Join-Path $Work 'main_programs.cpp') $driver

	Push-Location $Work
	try {
		$out = & $Compiler -w -DNDEBUG -I. main_programs.cpp -o harness_programs.exe 2>&1
		if ($LASTEXITCODE -ne 0) { $out | Where-Object { "$_" -match 'error' } | Select-Object -First 30 | ForEach-Object { Write-Host $_ }; throw 'compilation failed' }
	} finally {
		Pop-Location
	}
	if (-not (Test-Path $exe)) { throw 'harness not built' }
}

if ($External -ne '') {
	Add-Type -AssemblyName System.IO.Compression.FileSystem
	$target = Join-Path $External 'glprogs'
	New-Item -ItemType Directory -Force $target | Out-Null
	$zip = [IO.Compression.ZipFile]::OpenRead((Join-Path $Data 'base\pak000.pk4'))
	try {
		foreach ($entry in $zip.Entries) {
			if ($entry.FullName -like 'glprogs/*' -and $entry.Name -ne '') {
				[IO.Compression.ZipFileExtensions]::ExtractToFile($entry, (Join-Path $target $entry.Name), $true)
			}
		}
	} finally {
		$zip.Dispose()
	}
	$golden = Join-Path $External 'real.golden.txt'
	& $exe (Join-Path $dataArea 'real\real.scn') $golden $External
	if ($LASTEXITCODE -ne 0) { throw "real.scn failed (exit $LASTEXITCODE)" }
	Write-Host ("{0,-28} {1,6} lines" -f 'real (external)', (Get-Content $golden | Measure-Object -Line).Lines)
	return
}

New-Item -ItemType Directory -Force (Join-Path $dataArea 'golden') | Out-Null
foreach ($scn in Get-ChildItem (Join-Path $dataArea 'scenarios\*.scn') | Sort-Object Name) {
	$name = [IO.Path]::GetFileNameWithoutExtension($scn.Name)
	if ($Only -and ($name -ne $Only)) { continue }
	$golden = Join-Path $dataArea "golden\$name.golden.txt"
	& $exe $scn.FullName $golden
	if ($LASTEXITCODE -ne 0) { Write-Host "FAILED $name (exit $LASTEXITCODE)"; continue }
	Write-Host ("{0,-28} {1,6} lines" -f $name, (Get-Content $golden | Measure-Object -Line).Lines)
}
