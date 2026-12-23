# Issue #255 (Doom 3, the geometric push): builds and runs the parity harness of idPush against the REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 (the real
# idlib, patched in the scratch COPY as that script says; here also idMath::SinCos, Sin and Cos as the long double functions
# rounded to float, the x87 instructions of the original compiler, as in Build-Harness-PhysPlayer.ps1, and ACos the same way)
# and adds, cut out of
# the source at build time (see the header of harness_push.cpp): the PUSHFL_ defines and the class idPush of Push.h, the whole
# Push.cpp without the NEW_PUSH part (as the game is built), CLIPMODEL_ID_TO_JOINT_HANDLE of Clip.h and GENTITYNUM_BITS,
# MAX_GENTITIES of Game_local.h. The entities, the physics, the clip models and the clip are fakes made of queues written in
# the driver. Every scenario Tests\Data\D3Game\push\scenarios\<name>.scn gives Tests\Data\D3Game\push\golden\<name>.golden.txt
# (CRLF).
#
# Usage: Tools\Verifica\255\Build-Harness-Push.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild] [-Only <scenario>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255push'),
	[switch]$NoBuild,
	[string]$Only = ''
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3Game\push'
$src = Join-Path $env:TEMP 'dd255pushsrc'

function Read-Text($path) { [IO.File]::ReadAllText($path, [Text.Encoding]::GetEncoding(1252)).Replace("`r`n", "`n") }
function Write-Text($path, $text) { [IO.File]::WriteAllText($path, $text, [Text.Encoding]::GetEncoding(1252)) }
function Get-Match($text, $pattern, $what) {
	$m = [regex]::Match($text, $pattern)
	if (-not $m.Success) { throw "not found: $what" }
	return $m.Value
}

$exe = Join-Path $Work 'harness.exe'
if (-not $NoBuild) {
	if (Test-Path $src) { Remove-Item -Recurse -Force $src }
	New-Item -ItemType Directory -Force $src | Out-Null
	Copy-Item (Join-Path $root 'Tools\Verifica\108\*') $src -Recurse -Force

	$pushH = Read-Text (Join-Path $neo 'game\physics\Push.h')
	$pushCpp = Read-Text (Join-Path $neo 'game\physics\Push.cpp')
	$clipH = Read-Text (Join-Path $neo 'game\physics\Clip.h')
	$gameLocalH = Read-Text (Join-Path $neo 'game\Game_local.h')
	$declarations = (Get-Match $gameLocalH '#define\s+GENTITYNUM_BITS[^\n]*\n' 'GENTITYNUM_BITS') +
		(Get-Match $gameLocalH '#define\s+MAX_GENTITIES[^\n]*\n' 'MAX_GENTITIES') +
		(Get-Match $clipH '#define CLIPMODEL_ID_TO_JOINT_HANDLE[^\n]*\n' 'CLIPMODEL_ID_TO_JOINT_HANDLE') +
		(Get-Match $pushH '(?s)#define PUSHFL_ONLYMOVEABLE.*?\n\};\n' 'the class idPush')
	# the whole file after the includes; the NEW_PUSH part goes with the preprocessor (Push.h leaves NEW_PUSH commented out)
	$start = $pushCpp.IndexOf('#include "../Game_local.h"')
	if ($start -lt 0) { throw 'not found: the includes of Push.cpp' }
	$bodies = $pushCpp.Substring($start + '#include "../Game_local.h"'.Length)
	if ($bodies.IndexOf('idPush::ClipPush') -lt 0) { throw 'not found: idPush::ClipPush' }

	$driver = Read-Text (Join-Path $here 'harness_push.cpp')
	$driver = $driver.Replace('@@DECLARATIONS@@', $declarations).Replace('@@BODIES@@', $bodies)
	Write-Text (Join-Path $src 'main_push_full.cpp') $driver
	# the options of the view harness: the C++ library headers of bcc32c need the define; SinCos, Sin, Cos as x87, FtoiFast
	$b = [IO.File]::ReadAllText((Join-Path $src 'Build-Harness.ps1'), [Text.Encoding]::GetEncoding(1252))
	$b = $b.Replace('-c -w -std=c++11 -I. "harness\$Main"', '-c -w -D_HAS_NOEXCEPT_FUNCTION_TYPE=0 -I. "harness\$Main"')
	$patch = @'
$math = Read-Text (Join-Path $Work 'idlib\math\Math.h')
$math = [regex]::Replace($math, "\ts = sinf\( a \);(\r?\n)\tc = cosf\( a \);", "`ts = (float)sinl( (long double)a );`$1`tc = (float)cosl( (long double)a );")
if ($math.IndexOf('(float)sinl( (long double)a )') -lt 0) { throw 'SinCos not patched' }
$math = [regex]::Replace($math, "(idMath::Sin\( float a \) \{\r?\n\treturn )sinf\( a \);", "`$1(float)sinl( (long double)a );")
$math = [regex]::Replace($math, "(idMath::Cos\( float a \) \{\r?\n\treturn )cosf\( a \);", "`$1(float)cosl( (long double)a );")
if ($math.IndexOf('return (float)cosl( (long double)a );') -lt 0) { throw 'Sin and Cos not patched' }
$math = $math.Replace("FtoiFast( float f ) {`r`n#ifdef _WIN32", "FtoiFast( float f ) {`r`n#if 1`r`n`treturn (int)rintf( f );`r`n#elif 0")
if ($math.IndexOf('return (int)rintf( f );') -lt 0) { throw 'FtoiFast not patched' }
# idMath::ACos of idMat3::ToRotation (RotateEntityToAxial, ClipPush): acosf of bcc32c is not the x87 of the original compiler
$math = $math.Replace("`treturn acosf( a );", "`treturn (float)acosl( (long double)a );")
if ($math.IndexOf('return (float)acosl( (long double)a );') -lt 0) { throw 'ACos not patched' }
Write-Text (Join-Path $Work 'idlib\math\Math.h') $math
$fc = Read-Text (Join-Path $Work 'framework\File.cpp')
'@
	$b = $b.Replace("`$fc = Read-Text (Join-Path `$Work 'framework\File.cpp')", $patch)
	[IO.File]::WriteAllText((Join-Path $src 'Build-Harness.ps1'), $b, [Text.Encoding]::GetEncoding(1252))
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_push_full.cpp'
	if (-not (Test-Path $exe)) { throw 'harness not built' }
}

New-Item -ItemType Directory -Force (Join-Path $data 'golden') | Out-Null
foreach ($scn in Get-ChildItem (Join-Path $data 'scenarios\*.scn') | Sort-Object Name) {
	$name = [IO.Path]::GetFileNameWithoutExtension($scn.Name)
	if ($Only -and ($name -ne $Only)) { continue }
	$golden = Join-Path $data "golden\$name.golden.txt"
	& $exe $scn.FullName $golden
	if ($LASTEXITCODE -ne 0) { Write-Host "FAILED $name (exit $LASTEXITCODE)"; continue }
	# the repository keeps the golden files with CRLF
	$text = [IO.File]::ReadAllText($golden).Replace("`r`n", "`n").Replace("`n", "`r`n")
	[IO.File]::WriteAllText($golden, $text, (New-Object Text.UTF8Encoding($false)))
	Write-Host ("{0,-28} {1,6} lines" -f $name, (Get-Content $golden | Measure-Object -Line).Lines)
}
