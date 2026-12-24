# Issue #255 (Doom 3, the perception of the AIs): builds and runs the parity harness of the sight and of the enemy of idAI
# against the REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 (the real
# idlib, patched in the scratch COPY as that script says) and adds, cut out of the source at build time (see the header of
# harness_sight.cpp): the ATTACK_* defines, moveType_t, moveCommand_t, moveStatus_t, stopEvent_t and predictedPath_t of
# AI.h, idEntity::GetFloorPos, idActor::EyeOffset, GetEyePosition, CheckFOV, CanSee, GetAASLocation, idAI::ReactionTo,
# EnemyDead, ClearEnemy, EnemyPositionValid, SetEnemyPosition, UpdateEnemyPosition, SetEnemy, PointReachableAreaNum,
# Event_FindEnemy, Event_FindEnemyAI, Event_CanSeeEntity, Event_EnemyRange and Event_EnemyRange2D; since 2026-12-23 the enemy
# list (idActor::HasEnemies, ClosestEnemyToPoint, Event_HasEnemies, Event_NextEnemy, Event_ClosestEnemyToPoint, idAI::PathToGoal,
# DormantBegin, DormantEnd, Event_ClosestReachableEnemyOfEntity) with a navigation made of queues. Every scenario
# Tests\Data\D3Game\sight\scenarios\<name>.scn gives Tests\Data\D3Game\sight\golden\<name>.golden.txt (CRLF).
#
# Usage: Tools\Verifica\255\Build-Harness-Sight.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild] [-Only <scenario>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255sight'),
	[switch]$NoBuild,
	[string]$Only = ''
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3Game\sight'
$src = Join-Path $env:TEMP 'dd255sightsrc'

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

	$aiH = Read-Text (Join-Path $neo 'game\ai\AI.h')
	$types = (Get-Match $aiH '(?s)#define ATTACK_IGNORE.*?#define ATTACK_ON_SIGHT[^\n]*\n' 'ATTACK_*') + "`n" +
		(Get-Match $aiH '(?s)typedef enum \{\s*MOVETYPE_DEAD.*?\} moveType_t;' 'moveType_t') + "`n" +
		(Get-Match $aiH '(?s)typedef enum \{\s*MOVE_NONE.*?\} moveCommand_t;' 'moveCommand_t') + "`n" +
		(Get-Match $aiH '(?s)typedef enum \{\s*MOVE_STATUS_DONE.*?\} moveStatus_t;' 'moveStatus_t') + "`n" +
		(Get-Match $aiH '(?s)typedef enum \{\s*SE_BLOCKED.*?\} stopEvent_t;' 'stopEvent_t') + "`n" +
		(Get-Match $aiH '(?s)typedef struct predictedPath_s \{.*?\} predictedPath_t;' 'predictedPath_t') + "`n"

	$aasH = Read-Text (Join-Path $neo 'tools\compilers\aas\AASFile.h')
	$aasFlags = (Get-Match $aasH '#define AREA_REACHABLE_WALK[^\n]*\n' 'AREA_REACHABLE_WALK') +
		(Get-Match $aasH '#define AREA_REACHABLE_FLY[^\n]*\n' 'AREA_REACHABLE_FLY') +
		(Get-Match $aasH '#define TFL_WALK\s[^\n]*\n' 'TFL_WALK') +
		(Get-Match $aasH '#define TFL_FLY\s[^\n]*\n' 'TFL_FLY') +
		(Get-Match $aasH '#define TFL_AIR\s[^\n]*\n' 'TFL_AIR')

	$entity = Read-Text (Join-Path $neo 'game\Entity.cpp')
	$actor = Read-Text (Join-Path $neo 'game\Actor.cpp')
	$ai = Read-Text (Join-Path $neo 'game\ai\AI.cpp')
	$events = Read-Text (Join-Path $neo 'game\ai\AI_events.cpp')
	$gl = Read-Text (Join-Path $neo 'game\Game_local.cpp')
	$bodies = (Get-Function $entity 'idEntity::GetFloorPos') + "`n" +
		(Get-Function $actor 'idActor::EyeOffset') + "`n" +
		(Get-Function $actor 'idActor::GetEyePosition') + "`n" +
		(Get-Function $actor 'idActor::CheckFOV') + "`n" +
		(Get-Function $actor 'idActor::CanSee') + "`n" +
		(Get-Function $actor 'idActor::GetAASLocation') + "`n" +
		(Get-Function $ai 'idAI::PointReachableAreaNum') + "`n" +
		(Get-Function $ai 'idAI::ReactionTo') + "`n" +
		(Get-Function $ai 'idAI::EnemyDead') + "`n" +
		(Get-Function $ai 'idAI::ClearEnemy') + "`n" +
		(Get-Function $ai 'idAI::EnemyPositionValid') + "`n" +
		(Get-Function $ai 'idAI::SetEnemyPosition') + "`n" +
		(Get-Function $ai 'idAI::UpdateEnemyPosition') + "`n" +
		(Get-Function $ai 'idAI::SetEnemy') + "`n" +
		(Get-Function $events 'idAI::Event_FindEnemy') + "`n" +
		(Get-Function $events 'idAI::Event_FindEnemyAI') + "`n" +
		(Get-Function $events 'idAI::Event_CanSeeEntity') + "`n" +
		(Get-Function $events 'idAI::Event_EnemyRange') + "`n" +
		(Get-Function $events 'idAI::Event_EnemyRange2D') + "`n" +
		(Get-Function $events 'idAI::Event_HeardSound') + "`n" +
		(Get-Function $gl 'idGameLocal::AlertAI') + "`n" +
		(Get-Function $gl 'idGameLocal::GetAlertEntity') + "`n" +
		(Get-Function $actor 'idActor::HasEnemies') + "`n" +
		(Get-Function $actor 'idActor::ClosestEnemyToPoint') + "`n" +
		(Get-Function $actor 'idActor::Event_HasEnemies') + "`n" +
		(Get-Function $actor 'idActor::Event_NextEnemy') + "`n" +
		(Get-Function $actor 'idActor::Event_ClosestEnemyToPoint') + "`n" +
		(Get-Function $ai 'idAI::PathToGoal') + "`n" +
		(Get-Function $ai 'idAI::DormantBegin') + "`n" +
		(Get-Function $ai 'idAI::DormantEnd') + "`n" +
		(Get-Function $events 'idAI::Event_ClosestReachableEnemyOfEntity')
	$pain = Get-Function $ai 'idAI::Pain'
	$painStart = $pain.IndexOf("		if ( enemy.GetEntity() != attacker && attacker->IsType( idActor::Type ) ) {")
	if ($painStart -lt 0) { throw 'not found: the enemy block of idAI::Pain' }
	$painEnd = $pain.IndexOf("SetEnemy( actor );`n			}`n		}`n", $painStart)
	if ($painEnd -lt 0) { throw 'not found: the end of the enemy block of idAI::Pain' }
	$painBlock = $pain.Substring($painStart, $painEnd + "SetEnemy( actor );`n			}`n		}`n".Length - $painStart)

	$driver = Read-Text (Join-Path $here 'harness_sight.cpp')
	$driver = $driver.Replace('@@AI_TYPES@@', $types).Replace('@@BODIES@@', $bodies).Replace('@@PAIN_BLOCK@@', $painBlock)
	$driver = $driver.Replace('@@AAS_FLAGS@@', $aasFlags)
	Write-Text (Join-Path $src 'main_sight_full.cpp') $driver

	# the options of the missile harness: the C++ library headers of bcc32c need the define
	$b = [IO.File]::ReadAllText((Join-Path $src 'Build-Harness.ps1'), [Text.Encoding]::GetEncoding(1252))
	$b = $b.Replace('-c -w -std=c++11 -I. "harness\$Main"', '-c -w -D_HAS_NOEXCEPT_FUNCTION_TYPE=0 -I. "harness\$Main"')
	[IO.File]::WriteAllText((Join-Path $src 'Build-Harness.ps1'), $b, [Text.Encoding]::GetEncoding(1252))
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_sight_full.cpp'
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
