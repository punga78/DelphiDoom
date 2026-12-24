# Issue #255 (Doom 3, the combat: the missiles of idAI): builds and runs the parity harness against the REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 (the real idlib,
# patched in the scratch COPY as that script says; here also idMath::SinCos as sinl/cosl rounded to float, as in
# Build-Harness-World.ps1, and idMath::Sin, idMath::Cos and the atan2 and cos of Ballistics as the long double functions rounded to
# float: the x87 instructions fsin, fcos and fpatan, which the original compiler emits for them) and adds, cut out of the source at build time (see the header of harness_missile.cpp): jointHandle_t of
# Model.h, the projectile block of idAI::Spawn, idAI::CreateProjectileClipModel, GetAimDir, CreateProjectile, LaunchProjectile,
# GetMuzzle, TriggerWeaponEffects, Event_LaunchMissile, Event_CanHitEnemyFromJoint, Event_CanHitEnemy,
# Event_CanHitEnemyFromAnim, idActor::GetAIAimTargets (renamed
# RealAIAimTargets), ballistics_t, Ballistics, HeightForTrajectory, idAI::TestTrajectory,
# idAI::PredictTrajectory, idProjectile::GetVelocity and GetGravity. Every scenario Tests\Data\D3Game\missile\scenarios\<name>.scn
# gives Tests\Data\D3Game\missile\golden\<name>.golden.txt.
#
# Usage: Tools\Verifica\255\Build-Harness-Missile.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild] [-Only <scenario>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255missile'),
	[switch]$NoBuild,
	[string]$Only = ''
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3Game\missile'
$src = Join-Path $env:TEMP 'dd255missilesrc'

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

	$ai = Read-Text (Join-Path $neo 'game\ai\AI.cpp')
	$events = Read-Text (Join-Path $neo 'game\ai\AI_events.cpp')
	$pathing = Read-Text (Join-Path $neo 'game\ai\AI_pathing.cpp')
	$projectile = Read-Text (Join-Path $neo 'game\Projectile.cpp')
	$actor = Read-Text (Join-Path $neo 'game\Actor.cpp')
	$spawnBlock = Get-Match $ai '(?s)\tprojectile\t\t= NULL;\n\tprojectileDef\t= NULL;\n.*?\n\t\tprojectile = NULL;\n\t\}\n' 'projectile block of idAI::Spawn'
	$bodies = "void idAI::SpawnProjectile( void ) {`n" + $spawnBlock + "}`n`n" +
		(Get-Function $ai 'idAI::CreateProjectileClipModel') + "`n" +
		(Get-Function $ai 'idAI::GetAimDir') + "`n" +
		(Get-Function $ai 'idAI::CreateProjectile') + "`n" +
		(Get-Function $ai 'idAI::LaunchProjectile') + "`n" +
		(Get-Function $ai 'idAI::GetMuzzle') + "`n" +
		(Get-Function $ai 'idAI::TriggerWeaponEffects') + "`n" +
		(Get-Function $events 'idAI::Event_LaunchMissile') + "`n" +
		(Get-Function $events 'idAI::Event_CanHitEnemyFromJoint') + "`n" +
		(Get-Function $events 'idAI::Event_CanHitEnemy') + "`n" +
		(Get-Function $events 'idAI::Event_CanHitEnemyFromAnim') + "`n" +
		(Get-Function $actor 'idActor::GetAIAimTargets').Replace('idActor::GetAIAimTargets', 'idActor::RealAIAimTargets') + "`n" +
		(Get-Match $pathing '(?s)typedef struct ballistics_s \{.*?\} ballistics_t;' 'ballistics_t') + "`n" +
		(Get-Function $pathing 'Ballistics').Replace('atan2( ', '(float)atan2l( ').Replace('cos( bal', '(float)cosl( bal') + "`n" +
		(Get-Function $pathing 'HeightForTrajectory') + "`n" +
		(Get-Function $pathing 'idAI::TestTrajectory') + "`n" +
		(Get-Function $pathing 'idAI::PredictTrajectory') + "`n" +
		(Get-Function $projectile 'idProjectile::GetVelocity') + "`n" +
		(Get-Function $projectile 'idProjectile::GetGravity') + "`n" +
		(Get-Function $ai 'idAI::DamageFeedback') + "`n" +
		(Get-Function $ai 'idAI::DirectDamage') + "`n" +
		(Get-Function $ai 'idAI::TestMelee') + "`n" +
		(Get-Function $ai 'idAI::AttackMelee') + "`n" +
		(Get-Function $ai 'idAI::EndAttack') + "`n" +
		(Get-Function $events 'idAI::Event_AttackMelee') + "`n" +
		(Get-Function $events 'idAI::Event_DirectDamage') + "`n" +
		(Get-Function $events 'idAI::Event_MeleeAttackToJoint') + "`n" +
		(Get-Function $events 'idAI::Event_TestMeleeAttack')

	$gameLocalH = Read-Text (Join-Path $neo 'game\Game_local.h')
	$channels = Get-Match $gameLocalH '(?s)typedef enum \{\s*SND_CHANNEL_ANY.*?\} gameSoundChannel_t;' 'gameSoundChannel_t'
	$playerH = Read-Text (Join-Path $neo 'game\Player.h')
	$savingThrow = Get-Match $playerH 'const int SAVING_THROW_TIME = \d+;' 'SAVING_THROW_TIME'

	$driver = Read-Text (Join-Path $here 'harness_missile.cpp')
	$driver = $driver.Replace('@@MODEL_ENUMS@@', $modelEnums).Replace('@@BODIES@@', $bodies)
	$driver = $driver.Replace('@@SOUND_CHANNELS@@', $channels).Replace('@@SAVING_THROW@@', $savingThrow)
	Write-Text (Join-Path $src 'main_missile_full.cpp') $driver

	# the options of the decal harness: the C++ library headers of bcc32c need the define; SinCos as the world harness
	$b = [IO.File]::ReadAllText((Join-Path $src 'Build-Harness.ps1'), [Text.Encoding]::GetEncoding(1252))
	$b = $b.Replace('-c -w -std=c++11 -I. "harness\$Main"', '-c -w -D_HAS_NOEXCEPT_FUNCTION_TYPE=0 -I. "harness\$Main"')
	$patch = @'
$math = Read-Text (Join-Path $Work 'idlib\math\Math.h')
$math = [regex]::Replace($math, "\ts = sinf\( a \);(\r?\n)\tc = cosf\( a \);", "`ts = (float)sinl( (long double)a );`$1`tc = (float)cosl( (long double)a );")
if ($math.IndexOf('(float)sinl( (long double)a )') -lt 0) { throw 'SinCos not patched' }
$math = [regex]::Replace($math, "(idMath::Sin\( float a \) \{\r?\n\treturn )sinf\( a \);", "`$1(float)sinl( (long double)a );")
$math = [regex]::Replace($math, "(idMath::Cos\( float a \) \{\r?\n\treturn )cosf\( a \);", "`$1(float)cosl( (long double)a );")
if ($math.IndexOf('return (float)cosl( (long double)a );') -lt 0) { throw 'Sin and Cos not patched' }
Write-Text (Join-Path $Work 'idlib\math\Math.h') $math
$fc = Read-Text (Join-Path $Work 'framework\File.cpp')
'@
	$b = $b.Replace("`$fc = Read-Text (Join-Path `$Work 'framework\File.cpp')", $patch)
	[IO.File]::WriteAllText((Join-Path $src 'Build-Harness.ps1'), $b, [Text.Encoding]::GetEncoding(1252))
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_missile_full.cpp'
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
