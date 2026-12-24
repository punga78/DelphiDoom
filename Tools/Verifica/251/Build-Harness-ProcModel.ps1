# Issue #251 (.proc models): builds and runs the parity harness against the REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository) and works in a scratch folder:
#   idlib\**                    the real idlib (patched as in Tools\Verifica\255\Build-Harness.ps1)
#   harness\parse_extract.inc   the REAL bodies of idRenderWorldLocal::ParseModel and ParseShadowModel, cut out of
#                               renderer\RenderWorld_load.cpp at build time
# and compiles them with bcc32c (32 bit) together with precompiled.h and harness_proc.cpp of this folder.
# The cases of Tests\Data\MapFile\proc_model_cases.txt give Tests\Data\MapFile\proc_model.golden.txt.
#
# Usage: Tools\Verifica\251\Build-Harness-ProcModel.ps1 [-Reference <path>] [-Work <scratch>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd251harness'),
	[string]$Compiler = 'C:\Program Files (x86)\Embarcadero\Studio\22.0\bin\bcc32c.exe'
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\MapFile'
if (-not (Test-Path $Compiler)) { throw "bcc32c not found: $Compiler" }

function Read-Text($path) { [IO.File]::ReadAllText($path, [Text.Encoding]::GetEncoding(1252)).Replace("`r`n", "`n") }
function Write-Text($path, $text) { [IO.File]::WriteAllText($path, $text, [Text.Encoding]::GetEncoding(1252)) }

if (-not (Test-Path (Join-Path $Work 'idlib\Str.cpp'))) {
	New-Item -ItemType Directory -Force $Work | Out-Null
	Copy-Item -Recurse (Join-Path $neo 'idlib') (Join-Path $Work 'idlib')
	New-Item -ItemType Directory -Force (Join-Path $Work 'harness'), (Join-Path $Work 'obj') | Out-Null
	$gen = Read-Text (Join-Path $Work 'idlib\math\Simd_Generic.cpp')
	Write-Text (Join-Path $Work 'idlib\math\Simd_Generic.cpp') ($gen -replace '\bregister ', '')
	$math = Read-Text (Join-Path $Work 'idlib\math\Math.h')
	Write-Text (Join-Path $Work 'idlib\math\Math.h') ([regex]::Replace($math, '#ifdef _WIN32(\n\t_asm \{)', '#if 0$1'))
	$str = Read-Text (Join-Path $Work 'idlib\Str.cpp')
	Write-Text (Join-Path $Work 'idlib\Str.cpp') $str.Replace("#define USE_STRING_DATA_ALLOCATOR", "// USE_STRING_DATA_ALLOCATOR off")
}
Copy-Item (Join-Path $here 'precompiled.h') (Join-Path $Work 'idlib\precompiled.h') -Force
Copy-Item (Join-Path $here 'harness_proc.cpp') (Join-Path $Work 'harness\harness_proc.cpp') -Force

$source = Read-Text (Join-Path $neo 'renderer\RenderWorld_load.cpp')
$inc = New-Object System.Text.StringBuilder
foreach ($name in 'ParseModel', 'ParseShadowModel') {
	$m = [regex]::Match($source, "(?m)^idRenderModel \*idRenderWorldLocal::$name\(.*?\n\}\n", 'Singleline')
	if (-not $m.Success) { throw "function not found in RenderWorld_load.cpp: $name" }
	[void]$inc.Append($m.Value).Append("`n")
}
Write-Text (Join-Path $Work 'harness\parse_extract.inc') $inc.ToString()

$sources = @(
	'idlib\Str', 'idlib\Token', 'idlib\Lexer', 'idlib\Heap',
	'idlib\math\Math', 'idlib\math\Vector', 'idlib\math\Matrix', 'idlib\math\Angles', 'idlib\math\Quat', 'idlib\math\Rotation',
	'idlib\math\Simd_Generic', 'idlib\math\Plane', 'idlib\math\Pluecker', 'idlib\math\Polynomial', 'idlib\math\Complex',
	'idlib\bv\Bounds', 'idlib\bv\Sphere', 'idlib\hashing\MD4', 'idlib\hashing\CRC32', 'idlib\containers\HashIndex',
	'idlib\geometry\JointTransform', 'harness\harness_proc')
Push-Location $Work
try {
	foreach ($s in $sources) {
		$o = 'obj\' + ($s -replace '\\', '_') + '.o'
		if ((Test-Path $o) -and ($s -notmatch '^harness\\')) { continue }
		$log = & $Compiler -c -w- -DNDEBUG -D_HAS_NOEXCEPT_FUNCTION_TYPE=0 -Iidlib "$s.cpp" -o $o 2>&1
		if ($LASTEXITCODE -ne 0) {
			$log | Select-String 'error' | Select-Object -First 15 | ForEach-Object { Write-Host $_.Line }
			throw "compilation failed: $s"
		}
	}
	$log = & $Compiler ($sources | ForEach-Object { 'obj\' + ($_ -replace '\\', '_') + '.o' }) -o harness.exe 2>&1
	if ($LASTEXITCODE -ne 0) { $log | Select-Object -First 40 | ForEach-Object { Write-Host $_ }; throw 'link failed' }
} finally {
	Pop-Location
}

$golden = Join-Path $data 'proc_model.golden.txt'
& (Join-Path $Work 'harness.exe') (Join-Path $data 'proc_model_cases.txt') $golden
if ($LASTEXITCODE -ne 0) { throw "harness failed (exit $LASTEXITCODE)" }
Write-Host ("golden: {0} lines" -f (Get-Content $golden | Measure-Object -Line).Lines)
