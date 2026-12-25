# Issue #251: builds the real Model_lwo.cpp of Doom 3 with bcc32c (32 bit, like the game: sizeof( lwGradKey ) is 28)
# and writes Tests\Data\Models\static\lwo_channels.golden.txt from channels.lwo and channels.lwob (Make-LwoSamples.ps1).
# The stubs of idlib are those of Tests\Data\Models\static\harness. Everything is built in -Work.
param([string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
      [string]$Work = (Join-Path $env:TEMP 'harness251lwo'))
$ErrorActionPreference = 'Continue'   # bcc32c writes a warning on stderr at every call: the exit codes are checked
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$data = Join-Path $repo 'Tests\Data\Models\static'
$B = 'C:\Program Files (x86)\Embarcadero\Studio\22.0\bin\bcc32c.exe'
New-Item -ItemType Directory -Force "$Work\renderer" | Out-Null
if (-not (Test-Path "$Work\idlib")) { Copy-Item "$Reference\doom3\neo\idlib" "$Work\idlib" -Recurse }
Copy-Item "$data\harness\precompiled.h.txt" "$Work\idlib\precompiled.h" -Force
Copy-Item "$PSScriptRoot\harness_lwo.cpp" "$Work\renderer\driver.cpp" -Force
foreach ($n in 'Model_lwo.cpp', 'Model_lwo.h') { Copy-Item "$Reference\doom3\neo\renderer\$n" "$Work\renderer\$n" -Force }
Remove-Item "$Work\drv.exe" -ErrorAction SilentlyContinue

Push-Location "$Work\renderer"
$out = & $B -w -I. -I..\idlib -o "$Work\drv.exe" driver.cpp Model_lwo.cpp ..\idlib\math\Math.cpp 2>&1
Pop-Location
if (-not (Test-Path "$Work\drv.exe")) { $out | Select-Object -First 30; throw 'build failed' }

$lines = New-Object System.Collections.Generic.List[string]
foreach ($name in 'channels.lwo', 'channels.lwob') {
  $lines.Add("file $name")
  $result = & "$Work\drv.exe" "$data\$name"
  if ($LASTEXITCODE -ne 0) { throw "$name : $result (exit $LASTEXITCODE)" }
  foreach ($line in $result) { $lines.Add($line) }
}
[IO.File]::WriteAllLines("$data\lwo_channels.golden.txt", $lines)
"$($lines.Count) lines"
