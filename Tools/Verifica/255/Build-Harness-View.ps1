# Issue #255 (Doom 3, the view of the player): builds and runs the parity harness against the REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 (the real idlib,
# patched in the scratch COPY as that script says; here also idMath::SinCos, Sin and Cos as the long double functions rounded to
# float, the x87 instructions of the original compiler, and idMath::FtoiFast as rintf, as in Build-Harness-Weapon.ps1) and adds,
# cut out of the source at build time (see the header of harness_view.cpp): the bodies of the view of idPlayer (BobCycle, the view
# angles, the gun offsets, CalculateViewWeaponPos, GetViewPos, CalculateFirstPersonView, CalcFov), the blocks of idPlayer::Think
# and idPlayer::Move that the view uses, the kick of idPlayerView, idActor::GetEyePosition, idWeapon::MuzzleRise and the gravity
# axis of idPhysics_Actor. Every scenario Tests\Data\D3Game\view\scenarios\<name>.scn gives
# Tests\Data\D3Game\view\golden\<name>.golden.txt.
#
# Usage: Tools\Verifica\255\Build-Harness-View.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild] [-Only <scenario>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255view'),
	[switch]$NoBuild,
	[string]$Only = ''
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3Game\view'
$src = Join-Path $env:TEMP 'dd255viewsrc'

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

	$model = Read-Text (Join-Path $neo 'renderer\Model.h')
	$modelEnums = Get-Match $model '(?s)typedef enum \{\s*INVALID_JOINT.*?\} jointHandle_t;' 'jointHandle_t'
	$usercmd = Read-Text (Join-Path $neo 'framework\UsercmdGen.h')
	$buttons = (Get-Match $usercmd '(?m)^const int BUTTON_ZOOM[^\n]*' 'BUTTON_ZOOM') + "`n" +
		(Get-Match $usercmd '(?m)^const int BUTTON_MLOOK[^\n]*' 'BUTTON_MLOOK')

	$playerH = Read-Text (Join-Path $neo 'game\Player.h')
	$playerView = Read-Text (Join-Path $neo 'game\PlayerView.h')
	$player = Read-Text (Join-Path $neo 'game\Player.cpp')
	$playerViewCpp = Read-Text (Join-Path $neo 'game\PlayerView.cpp')
	$declarations = (Get-Match $playerH '(?m)^const int\s+LAND_DEFLECT_TIME[^\n]*' 'LAND_DEFLECT_TIME') + "`n" +
		(Get-Match $playerH '(?m)^const int\s+LAND_RETURN_TIME[^\n]*' 'LAND_RETURN_TIME') + "`n" +
		(Get-Match $playerH '(?s)enum \{\s*INFLUENCE_NONE.*?\};' 'influence levels') + "`n" +
		(Get-Match $playerH '(?s)typedef struct \{\s*int\s+time;\s*idVec3\s+dir;[^}]*\} loggedAccel_t;' 'loggedAccel_t') + "`n" +
		(Get-Match $playerView '(?s)typedef struct \{\s*const idMaterial \*\s*material;.*?\} screenBlob_t;' 'screenBlob_t') + "`n" +
		(Get-Match $playerView '(?m)^#define\s+MAX_SCREEN_BLOBS[^\n]*' 'MAX_SCREEN_BLOBS') + "`n" +
		(Get-Match $player '(?m)^const float MIN_BOB_SPEED[^\n]*' 'MIN_BOB_SPEED') + "`n" +
		(Get-Match $player '(?m)^const int STEPUP_TIME[^\n]*' 'STEPUP_TIME') + "`n" +
		(Get-Match $playerViewCpp '(?m)^const int IMPULSE_DELAY[^\n]*' 'IMPULSE_DELAY')

	$weapon = Read-Text (Join-Path $neo 'game\Weapon.cpp')
	$actor = Read-Text (Join-Path $neo 'game\Actor.cpp')
	$physicsBase = Read-Text (Join-Path $neo 'game\physics\Physics_Base.cpp')
	$physicsActor = Read-Text (Join-Path $neo 'game\physics\Physics_Actor.cpp')
	$bodies = (Get-Function $physicsBase 'idPhysics_Base::SetGravity') + "`n" +
		(Get-Function $physicsActor 'idPhysics_Actor::SetClipModelAxis') + "`n" +
		(Get-Function $physicsActor 'idPhysics_Actor::GetGravityAxis') + "`n" +
		(Get-Function $actor 'idActor::GetEyePosition') + "`n" +
		(Get-Function $weapon 'idWeapon::MuzzleRise') + "`n" +
		(Get-Function $weapon 'idWeapon::GetWeaponAngleOffsets') + "`n" +
		(Get-Function $weapon 'idWeapon::GetWeaponTimeOffsets') + "`n" +
		(Get-Function $weapon 'idWeapon::GetZoomFov') + "`n" +
		(Get-Function $playerViewCpp 'idPlayerView::GetScreenBlob') + "`n" +
		(Get-Function $playerViewCpp 'idPlayerView::DamageImpulse') + "`n" +
		(Get-Function $playerViewCpp 'idPlayerView::WeaponFireFeedback') + "`n" +
		(Get-Function $playerViewCpp 'idPlayerView::AngleOffset') + "`n" +
		(Get-Function $player 'idPlayer::BobCycle') + "`n" +
		(Get-Function $player 'idPlayer::UpdateDeltaViewAngles') + "`n" +
		(Get-Function $player 'idPlayer::SetViewAngles') + "`n" +
		(Get-Function $player 'idPlayer::UpdateViewAngles') + "`n" +
		(Get-Function $player 'idPlayer::DefaultFov') + "`n" +
		(Get-Function $player 'idPlayer::CalcFov') + "`n" +
		(Get-Function $player 'idPlayer::GunTurningOffset') + "`n" +
		(Get-Function $player 'idPlayer::GunAcceleratingOffset') + "`n" +
		(Get-Function $player 'idPlayer::CalculateViewWeaponPos') + "`n" +
		(Get-Function $player 'idPlayer::GetViewPos') + "`n" +
		(Get-Function $player 'idPlayer::CalculateFirstPersonView')
	$think = Get-Match $player '(?s)\t// log movement changes for weapon bobbing effects.*?(?=\t// if we have an active gui)' 'the block of Think'
	$move = Get-Match $player '(?s)\tif \( spectating \) \{\n\t\tnewEyeOffset = 0\.0f;.*?smooth out duck height changes\n[^\n]*\n\t\t\}\n\t\}\n' 'the block of Move'

	$driver = Read-Text (Join-Path $here 'harness_view.cpp')
	$driver = $driver.Replace('@@MODEL_ENUMS@@', $modelEnums).Replace('@@BUTTONS@@', $buttons).Replace('@@PLAYER_H@@', $declarations)
	$driver = $driver.Replace('@@BODIES@@', $bodies).Replace('@@THINK_BLOCK@@', $think).Replace('@@MOVE_BLOCK@@', $move)
	Write-Text (Join-Path $src 'main_view_full.cpp') $driver
	# the options of the weapon harness: the C++ library headers of bcc32c need the define; SinCos, Sin, Cos as x87, FtoiFast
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
Write-Text (Join-Path $Work 'idlib\math\Math.h') $math
$fc = Read-Text (Join-Path $Work 'framework\File.cpp')
'@
	$b = $b.Replace("`$fc = Read-Text (Join-Path `$Work 'framework\File.cpp')", $patch)
	[IO.File]::WriteAllText((Join-Path $src 'Build-Harness.ps1'), $b, [Text.Encoding]::GetEncoding(1252))
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_view_full.cpp'
	if (-not (Test-Path $exe)) { throw 'harness not built' }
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
