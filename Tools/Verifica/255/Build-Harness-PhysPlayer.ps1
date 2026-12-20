# Issue #255 (Doom 3, the physics of the player): builds and runs the parity harness of idPhysics_Player against the REAL Doom 3
# sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 (the real idlib,
# patched in the scratch COPY as that script says; here also idMath::SinCos, Sin and Cos as the long double functions rounded to
# float, the x87 instructions of the original compiler, as in Build-Harness-View.ps1) and adds, cut out of the source at build time
# (see the header of harness_physplayer.cpp): the bodies of idPhysics_Player, the parts of idPhysics_Base and idPhysics_Actor it
# calls, idPlayer::CrashLand, idPlayer::AdjustSpeed and the block of idPlayer::Move that sets up the physics. The world is a fake of
# planes written in the driver. Every scenario Tests\Data\D3Game\physplayer\scenarios\<name>.scn gives
# Tests\Data\D3Game\physplayer\golden\<name>.golden.txt.
#
# Usage: Tools\Verifica\255\Build-Harness-PhysPlayer.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild] [-Only <scenario>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255physplayer'),
	[switch]$NoBuild,
	[string]$Only = ''
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3Game\physplayer'
$src = Join-Path $env:TEMP 'dd255physplayersrc'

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

	$material = Read-Text (Join-Path $neo 'renderer\Material.h')
	$cm = Read-Text (Join-Path $neo 'cm\CollisionModel.h')
	$gameLocalH = Read-Text (Join-Path $neo 'game\Game_local.h')
	$physicsH = Read-Text (Join-Path $neo 'game\physics\Physics.h')
	$physicsPlayerH = Read-Text (Join-Path $neo 'game\physics\Physics_Player.h')
	$usercmdH = Read-Text (Join-Path $neo 'framework\UsercmdGen.h')
	$playerH = Read-Text (Join-Path $neo 'game\Player.h')
	$push = Read-Text (Join-Path $neo 'game\physics\Push.h')
	# the contents flags and SURF_COLLISION are already in the engine.h of Tools\Verifica\108: only the surface flags the physics reads
	$surface = 'enum {' + "`n" + (Get-Match $material '(?m)^\tSURF_NODAMAGE[^\n]*' 'SURF_NODAMAGE') + "`n" +
		(Get-Match $material '(?m)^\tSURF_SLICK[^\n]*' 'SURF_SLICK') + "`n" +
		(Get-Match $material '(?m)^\tSURF_LADDER[^\n]*' 'SURF_LADDER') + "`n" + '};'
	$declarations = $surface + "`n" +
		(Get-Match $cm '(?s)typedef enum \{\s*CONTACT_NONE.*?\} contactType_t;' 'contactType_t') + "`n" +
		(Get-Match $gameLocalH '(?s)#define\s+MAX_CLIENTS.*?#define\s+ENTITYNUM_MAX_NORMAL[^\n]*' 'ENTITYNUM') + "`n" +
		(Get-Match $gameLocalH '(?s)#define\s+MASK_ALL.*?#define\s+MASK_SHOT_BOUNDINGBOX[^\n]*' 'content masks') + "`n" +
		(Get-Match $push '(?s)#define PUSHFL_ONLYMOVEABLE.*?#define PUSHFL_APPLYIMPULSE[^\n]*' 'PUSHFL') + "`n" +
		(Get-Match $physicsH '(?m)^#define CONTACT_EPSILON[^\n]*' 'CONTACT_EPSILON') + "`n" +
		(Get-Match $physicsPlayerH '(?s)typedef enum \{\s*PM_NORMAL.*?\} pmtype_t;' 'pmtype_t') + "`n" +
		(Get-Match $physicsPlayerH '(?s)typedef enum \{\s*WATERLEVEL_NONE.*?\} waterLevel_t;' 'waterLevel_t') + "`n" +
		(Get-Match $physicsPlayerH '(?s)typedef struct playerPState_s \{.*?\} playerPState_t;' 'playerPState_t') + "`n" +
		(Get-Match $usercmdH '(?m)^const int BUTTON_RUN[^\n]*' 'BUTTON_RUN') + "`n" +
		(Get-Match $usercmdH '(?s)class usercmd_t \{.*?\};' 'usercmd_t') + "`n" +
		(Get-Match $playerH '(?s)enum \{\s*INFLUENCE_NONE.*?\};' 'influence levels') + "`n" +
		(Get-Match $playerH '(?s)enum \{\s*BERSERK = 0.*?\};' 'powerups') + "`n" +
		(Get-Match $playerH '(?s)enum \{\s*SPEED = 0.*?\};' 'powerup modifiers')
	# SND_CHANNEL_ANY of gameSoundChannel_t is SCHANNEL_ANY of the sound system, 0
	$declarations = "enum { SND_CHANNEL_ANY = 0 };`n" + $declarations

	$pp = Read-Text (Join-Path $neo 'game\physics\Physics_Player.cpp')
	$chunk = Get-Match $pp '(?s)// movement parameters.*?(?=/\*\n=+\nidPhysics_Player::idPhysics_Player\n)' 'the movement of Physics_Player.cpp'
	$bodies = $chunk + "`n"
	foreach ($f in 'SetPlayerInput', 'SetSpeed', 'SetMaxStepHeight', 'GetMaxStepHeight', 'SetMaxJumpHeight', 'SetMovementType',
		'SetKnockBack', 'SetDebugLevel', 'Evaluate', 'SetOrigin', 'PlayerGetOrigin', 'SetLinearVelocity', 'GetLinearVelocity',
		'GetPushedLinearVelocity') {
		$bodies += (Get-Function $pp "idPhysics_Player::$f") + "`n"
	}
	$base = Read-Text (Join-Path $neo 'game\physics\Physics_Base.cpp')
	foreach ($f in 'SetGravity', 'ClearContacts', 'AddGroundContacts', 'AddContactEntitiesForContacts', 'ActivateContactEntities',
		'HasGroundContacts', 'IsOutsideWorld') {
		$bodies += (Get-Function $base "idPhysics_Base::$f").Replace('idPhysics_Base::', 'idPhysics_Player::') + "`n"
	}
	$actor = Read-Text (Join-Path $neo 'game\physics\Physics_Actor.cpp')
	foreach ($f in 'SetClipModelAxis', 'EvaluateContacts', 'SetMass', 'GetOrigin', 'GetAxis') {
		$bodies += (Get-Function $actor "idPhysics_Actor::$f").Replace('idPhysics_Actor::', 'idPhysics_Player::') + "`n"
	}
	$player = Read-Text (Join-Path $neo 'game\Player.cpp')
	$playerBodies = (Get-Function $player 'idPlayer::CrashLand') + "`n" + (Get-Function $player 'idPlayer::AdjustSpeed')
	$move = Get-Match $player '(?s)\t// set physics variables\n.*?physicsObj\.SetPlayerInput\( usercmd, viewAngles \);\n' 'the block of Move'

	$driver = Read-Text (Join-Path $here 'harness_physplayer.cpp')
	$driver = $driver.Replace('@@DECLARATIONS@@', $declarations).Replace('@@BODIES@@', $bodies)
	$driver = $driver.Replace('@@PLAYER_BODIES@@', $playerBodies).Replace('@@MOVE_BLOCK@@', $move)
	Write-Text (Join-Path $src 'main_physplayer_full.cpp') $driver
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
Write-Text (Join-Path $Work 'idlib\math\Math.h') $math
$fc = Read-Text (Join-Path $Work 'framework\File.cpp')
'@
	$b = $b.Replace("`$fc = Read-Text (Join-Path `$Work 'framework\File.cpp')", $patch)
	[IO.File]::WriteAllText((Join-Path $src 'Build-Harness.ps1'), $b, [Text.Encoding]::GetEncoding(1252))
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_physplayer_full.cpp'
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
