# Issue #255 (Doom 3, the player as a target): builds and runs the parity harness of the damage and of the death of the player
# (idPlayer::CalcDamagePoints, Damage, Killed, LookAtKiller, idActor::Pain, the dynamic protection of Think, the respawn of
# EvaluateControls, the skill block of Spawn) against the REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 with the
# patches of Build-Harness-View.ps1 (idMath::SinCos, Sin and Cos as the long double functions rounded to float, idMath::FtoiFast
# as rintf) and adds what is cut out of the source at build time (see the header of harness_playerdamage.cpp). Every scenario
# Tests\Data\D3Game\playerdamage\scenarios\<name>.scn gives Tests\Data\D3Game\playerdamage\golden\<name>.golden.txt.
#
# Usage: Tools\Verifica\255\Build-Harness-PlayerDamage.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild] [-Only <scenario>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255playerdamage'),
	[switch]$NoBuild,
	[string]$Only = ''
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3Game\playerdamage'
$src = Join-Path $env:TEMP 'dd255playerdamagesrc'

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
# the text between two anchors (both included) inside a text
function Get-Between($text, $first, $last, $what) {
	$start = $text.IndexOf($first)
	if ($start -lt 0) { throw "not found: $what (start)" }
	$end = $text.IndexOf($last, $start)
	if ($end -lt 0) { throw "not found: $what (end)" }
	return $text.Substring($start, $end + $last.Length - $start)
}

$exe = Join-Path $Work 'harness.exe'
if (-not $NoBuild) {
	if (Test-Path $src) { Remove-Item -Recurse -Force $src }
	New-Item -ItemType Directory -Force $src | Out-Null
	Copy-Item (Join-Path $root 'Tools\Verifica\108\*') $src -Recurse -Force

	$usercmd = Read-Text (Join-Path $neo 'framework\UsercmdGen.h')
	$buttons = Get-Match $usercmd '(?m)^const int BUTTON_ATTACK[^\n]*' 'BUTTON_ATTACK'
	$gameLocal = Read-Text (Join-Path $neo 'game\Game_local.h')
	$channels = Get-Match $gameLocal '(?s)typedef enum \{\s*\n\tSND_CHANNEL_ANY.*?\} gameSoundChannel_t;' 'gameSoundChannel_t'
	$mp = Read-Text (Join-Path $neo 'game\MultiplayerGame.h')
	$gameType = Get-Match $mp '(?s)typedef enum \{\s*\n\tGAME_SP.*?\} gameType_t;' 'gameType_t'
	$anim = Read-Text (Join-Path $neo 'game\anim\Anim.h')
	$animChannels = (Get-Match $anim '(?s)const int ANIMCHANNEL_ALL.*?const int ANIMCHANNEL_EYELIDS[^\n]*' 'ANIMCHANNEL')
	$pp = Read-Text (Join-Path $neo 'game\physics\Physics_Player.h')
	$pmType = Get-Match $pp '(?s)typedef enum \{\s*\n\tPM_NORMAL.*?\} pmtype_t;' 'pmtype_t'
	$playerH = Read-Text (Join-Path $neo 'game\Player.h')
	$playerHText = (Get-Match $playerH '(?m)^const int DEAD_HEARTRATE[^\n]*' 'DEAD_HEARTRATE') + "`n" +
		(Get-Match $playerH '(?m)^const int BASE_HEARTRATE[^\n]*' 'BASE_HEARTRATE') + "`n" +
		(Get-Match $playerH '(?s)enum \{\s*\n\tBERSERK = 0.*?\};' 'powerups')
	$player = Read-Text (Join-Path $neo 'game\Player.cpp')
	$consts = (Get-Match $player '(?m)^const int MAX_RESPAWN_TIME[^\n]*' 'MAX_RESPAWN_TIME') + "`n" +
		(Get-Match $player '(?m)^const int RAGDOLL_DEATH_TIME[^\n]*' 'RAGDOLL_DEATH_TIME')
	$actor = Read-Text (Join-Path $neo 'game\Actor.cpp')
	$bodies = (Get-Function $player 'idPlayer::CalcDamagePoints') + "`n" + (Get-Function $player 'idPlayer::Damage') + "`n" +
		(Get-Function $player 'idPlayer::Killed') + "`n" + (Get-Function $player 'idPlayer::LookAtKiller') + "`n" +
		(Get-Function $actor 'idActor::Pain')
	$think = Get-Function $player 'idPlayer::Think'
	$thinkBlock = Get-Between $think "float scale = g_damageScale.GetFloat();" "g_damageScale.SetFloat( scale );`n`t`t`t}" 'Think'
	$evaluate = Get-Function $player 'idPlayer::EvaluateControls'
	$respawnBlock = Get-Between $evaluate "// check for respawning" "gameLocal.sessionCommand = ""died"";`n`t}" 'EvaluateControls'
	$spawn = Get-Function $player 'idPlayer::Spawn'
	$spawnStart = "`tif ( !gameLocal.isMultiplayer ) {`n`t`tif ( g_skill.GetInteger() < 2 ) {"
	$at = $spawn.LastIndexOf($spawnStart)
	if ($at -lt 0) { throw 'not found: the skill block of Spawn' }
	# up to the closing brace of the function (excluded)
	$spawnBlock = $spawn.Substring($at, $spawn.LastIndexOf("`n}") + 1 - $at)

	$driver = Read-Text (Join-Path $here 'harness_playerdamage.cpp')
	$driver = $driver.Replace('@@BUTTONS@@', $buttons).Replace('@@CHANNELS@@', $channels)
	$driver = $driver.Replace('@@GAMETYPE@@', $gameType).Replace('@@ANIMCHANNELS@@', $animChannels).Replace('@@PMTYPE@@', $pmType)
	$driver = $driver.Replace('@@PLAYER_H@@', $playerHText).Replace('@@PLAYER_CONSTS@@', $consts).Replace('@@BODIES@@', $bodies)
	$driver = $driver.Replace('@@THINK_BLOCK@@', $thinkBlock).Replace('@@RESPAWN_BLOCK@@', $respawnBlock)
	$driver = $driver.Replace('@@SPAWN_BLOCK@@', $spawnBlock)
	Write-Text (Join-Path $src 'main_playerdamage_full.cpp') $driver
	# the options and the patches of the view harness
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
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_playerdamage_full.cpp'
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
