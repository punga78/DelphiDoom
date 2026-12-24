# Issue #255 (Doom 3, the bodies that idPush moves): builds and runs the parity harness of the push parts of idPhysics_RigidBody,
# idPhysics_Monster and idPhysics_AF against the REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 (the real
# idlib, patched in the scratch COPY as that script says; here also idMath::SinCos, Sin, Cos and ACos as the long double functions
# rounded to float, the x87 instructions of the original compiler, as in Build-Harness-Push.ps1) and adds, cut out of the source
# at build time (see the header of harness_pushbody.cpp): the state records of Physics_RigidBody.h and Physics_Monster.h and the
# bodies of the functions of Physics_RigidBody.cpp, Physics_Monster.cpp and Physics_Actor.cpp the push uses. Every scenario
# Tests\Data\D3Game\pushbody\scenarios\<name>.scn gives Tests\Data\D3Game\pushbody\golden\<name>.golden.txt (CRLF).
#
# Usage: Tools\Verifica\255\Build-Harness-PushBody.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild] [-Only <scenario>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255pushbody'),
	[switch]$NoBuild,
	[string]$Only = ''
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3Game\pushbody'
$src = Join-Path $env:TEMP 'dd255pushbodysrc'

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

$exe = Join-Path $Work 'harness.exe'
if (-not $NoBuild) {
	if (Test-Path $src) { Remove-Item -Recurse -Force $src }
	New-Item -ItemType Directory -Force $src | Out-Null
	Copy-Item (Join-Path $root 'Tools\Verifica\108\*') $src -Recurse -Force

	$rigidH = Read-Text (Join-Path $neo 'game\physics\Physics_RigidBody.h')
	$monsterH = Read-Text (Join-Path $neo 'game\physics\Physics_Monster.h')
	$declarations = (Get-Match $rigidH '(?s)typedef struct rididBodyIState_s \{.*?\} rigidBodyIState_t;' 'rigidBodyIState_t') + "`n" +
		(Get-Match $rigidH '(?s)typedef struct rigidBodyPState_s \{.*?\} rigidBodyPState_t;' 'rigidBodyPState_t') + "`n" +
		(Get-Match $monsterH '(?s)typedef struct monsterPState_s \{.*?\} monsterPState_t;' 'monsterPState_t') + "`n"
	$afH = Read-Text (Join-Path $neo 'game\physics\Physics_AF.h')
	$declarations += (Get-Match $afH '(?s)typedef struct AFBodyPState_s \{.*?\} AFBodyPState_t;' 'AFBodyPState_t') + "`n" +
		(Get-Match $afH '(?s)typedef struct AFPState_s \{.*?\} AFPState_t;' 'AFPState_t') + "`n"

	$rigid = Read-Text (Join-Path $neo 'game\physics\Physics_RigidBody.cpp')
	$bodies = ''
	foreach ($f in 'IsPushable', 'Activate', 'SaveState', 'RestoreState', 'SetOrigin', 'SetAxis', 'Translate', 'Rotate', 'SetPushed',
		'GetPushedLinearVelocity', 'GetPushedAngularVelocity', 'SetMaster') {
		$bodies += (Get-Function $rigid "idPhysics_RigidBody::$f") + "`n"
	}
	$monster = Read-Text (Join-Path $neo 'game\physics\Physics_Monster.cpp')
	foreach ($f in 'Activate', 'SaveState', 'RestoreState', 'SetOrigin', 'SetAxis', 'Translate', 'Rotate', 'SetPushed',
		'GetPushedLinearVelocity', 'SetMaster', 'ApplyImpulse', 'EnableImpact', 'DisableImpact') {
		$bodies += (Get-Function $monster "idPhysics_Monster::$f") + "`n"
	}
	$actor = Read-Text (Join-Path $neo 'game\physics\Physics_Actor.cpp')
	foreach ($f in 'IsPushable', 'SetMass', 'GetMass') {
		$bodies += (Get-Function $actor "idPhysics_Actor::$f").Replace('idPhysics_Actor::', 'idPhysics_Monster::') + "`n"
	}
	$af = Read-Text (Join-Path $neo 'game\physics\Physics_AF.cpp')
	foreach ($f in 'SetAnchor', 'GetAnchor', 'Translate', 'Rotate') {
		$bodies += (Get-Function $af "idAFConstraint_BallAndSocketJoint::$f") + "`n"
	}
	foreach ($f in 'AddGravity', 'Rest', 'Activate', 'PutToRest', 'UpdateClipModels', 'AddPushVelocity', 'IsPushable', 'SaveState',
		'RestoreState', 'SetOrigin', 'SetAxis', 'Translate', 'Rotate', 'SetLinearVelocity', 'SetAngularVelocity', 'ClipTranslation',
		'ClipRotation', 'SetPushed', 'GetPushedLinearVelocity', 'GetPushedAngularVelocity') {
		$bodies += (Get-Function $af "idPhysics_AF::$f") + "`n"
	}

	$driver = Read-Text (Join-Path $here 'harness_pushbody.cpp')
	$driver = $driver.Replace('@@DECLARATIONS@@', $declarations).Replace('@@BODIES@@', $bodies)
	Write-Text (Join-Path $src 'main_pushbody_full.cpp') $driver
	# the options of the view harness: the C++ library headers of bcc32c need the define; SinCos, Sin, Cos, ACos as x87, FtoiFast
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
# idMath::ACos of idMat3::ToRotation (SetPushed of the rigid body): acosf of bcc32c is not the x87 of the original compiler
$math = $math.Replace("`treturn acosf( a );", "`treturn (float)acosl( (long double)a );")
if ($math.IndexOf('return (float)acosl( (long double)a );') -lt 0) { throw 'ACos not patched' }
Write-Text (Join-Path $Work 'idlib\math\Math.h') $math
$fc = Read-Text (Join-Path $Work 'framework\File.cpp')
'@
	$b = $b.Replace("`$fc = Read-Text (Join-Path `$Work 'framework\File.cpp')", $patch)
	[IO.File]::WriteAllText((Join-Path $src 'Build-Harness.ps1'), $b, [Text.Encoding]::GetEncoding(1252))
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_pushbody_full.cpp'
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
