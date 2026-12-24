# Issue #251 (pure mode restart): builds and runs the parity harness against the REAL Doom 3 sources.
#
# Cuts out of Reference\doom3\neo\framework\FileSystem.cpp (read only) the block of idFileSystemLocal::Startup that
# orders the search list with restartChecksums, compiles it with bcc32c inside harness_restart.cpp and writes
# Tests\Data\Wad\GameFs\restartorder.golden.txt from restartorder.cases.txt.
#
# Usage: Tools\Verifica\251\Build-Harness-Restart.ps1 [-Reference <path>] [-Work <scratch>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd251restart'),
	[string]$Compiler = 'C:\Program Files (x86)\Embarcadero\Studio\22.0\bin\bcc32c.exe'
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$data = Join-Path $root 'Tests\Data\Wad\GameFs'
if (-not (Test-Path $Compiler)) { throw "bcc32c not found: $Compiler" }
New-Item -ItemType Directory -Force $Work | Out-Null

$source = [IO.File]::ReadAllText((Join-Path $Reference 'doom3\neo\framework\FileSystem.cpp'), [Text.Encoding]::GetEncoding(1252)).Replace("`r`n", "`n")
$m = [regex]::Match($source, '(?s)\n\tif \( restartChecksums\.Num\(\) \) \{\n\t\tsearch = &searchPaths;.*?(?=\n\t// add our commands)')
if (-not $m.Success) { throw 'restart block not found in FileSystem.cpp' }
[IO.File]::WriteAllText((Join-Path $Work 'restart_extract.inc'), $m.Value, [Text.Encoding]::GetEncoding(1252))
Copy-Item (Join-Path $here 'harness_restart.cpp') $Work -Force

Push-Location $Work
try {
	$log = & $Compiler -w- harness_restart.cpp -o harness.exe 2>&1
	if ($LASTEXITCODE -ne 0) { $log | Select-Object -First 30 | ForEach-Object { Write-Host $_ }; throw 'compilation failed' }
} finally {
	Pop-Location
}

$golden = Join-Path $data 'restartorder.golden.txt'
& (Join-Path $Work 'harness.exe') (Join-Path $data 'restartorder.cases.txt') $golden
if ($LASTEXITCODE -ne 0) { throw "harness failed (exit $LASTEXITCODE)" }
Write-Host ("golden: {0} lines" -f (Get-Content $golden | Measure-Object -Line).Lines)
