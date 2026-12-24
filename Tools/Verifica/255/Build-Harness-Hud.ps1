# Issue #255 (Doom 3, the hud of the player): builds and runs the parity harness of the hud part of idPlayer (idInventory::AddPickupName,
# idPlayer::UpdateHudAmmo, UpdateHudStats, UpdateHudWeapon, DrawHUD, UpdateHud, GiveInventoryItem, GiveObjective, CompleteObjective,
# GiveVideo, ShowTip, HideTip, ShowObjective, HideObjective) against the REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 with the patch of
# idMath::FtoiFast as rintf (the rounding of fistp) and adds what is cut out of the source at build time (see the header of
# harness_hud.cpp). Every scenario Tests\Data\D3Game\hud\scenarios\<name>.scn gives Tests\Data\D3Game\hud\golden\<name>.golden.txt.
#
# Usage: Tools\Verifica\255\Build-Harness-Hud.ps1 [-Reference <path>] [-Work <scratch>] [-Source <scratch>] [-NoBuild] [-Only <scenario>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255hud'),
	[string]$Source = (Join-Path $env:TEMP 'dd255hudsrc'),
	[switch]$NoBuild,
	[string]$Only = ''
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3Game\hud'
$src = $Source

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

	$commonH = Read-Text (Join-Path $neo 'framework\Common.h')
	$strtable = (Get-Match $commonH '(?m)^#define STRTABLE_ID\b[^\n]*' 'STRTABLE_ID') + "`n" +
		(Get-Match $commonH '(?m)^#define STRTABLE_ID_LENGTH[^\n]*' 'STRTABLE_ID_LENGTH')
	$playerH = Read-Text (Join-Path $neo 'game\Player.h')
	$playerHText = (Get-Match $playerH '(?m)^const int MAX_WEAPONS[^\n]*' 'MAX_WEAPONS') + "`n" +
		(Get-Match $playerH '(?s)struct idItemInfo \{.*?\};' 'idItemInfo') + "`n" +
		(Get-Match $playerH '(?s)struct idObjectiveInfo \{.*?\};' 'idObjectiveInfo')
	$player = Read-Text (Join-Path $neo 'game\Player.cpp')
	$names = 'idInventory::AddPickupName', 'idPlayer::UpdateHudAmmo', 'idPlayer::UpdateHudStats', 'idPlayer::UpdateHudWeapon',
		'idPlayer::DrawHUD', 'idPlayer::UpdateHud', 'idPlayer::GiveInventoryItem', 'idPlayer::GiveObjective',
		'idPlayer::CompleteObjective', 'idPlayer::GiveVideo', 'idPlayer::ShowTip', 'idPlayer::HideTip', 'idPlayer::ShowObjective',
		'idPlayer::HideObjective'
	$bodies = ($names | ForEach-Object { Get-Function $player $_ }) -join "`n"

	$driver = Read-Text (Join-Path $here 'harness_hud.cpp')
	$driver = $driver.Replace('@@STRTABLE@@', $strtable).Replace('@@PLAYER_H@@', $playerHText).Replace('@@BODIES@@', $bodies)
	Write-Text (Join-Path $src 'main_hud_full.cpp') $driver
	$b = [IO.File]::ReadAllText((Join-Path $src 'Build-Harness.ps1'), [Text.Encoding]::GetEncoding(1252))
	$b = $b.Replace('-c -w -std=c++11 -I. "harness\$Main"', '-c -w -D_HAS_NOEXCEPT_FUNCTION_TYPE=0 -I. "harness\$Main"')
	$patch = @'
$math = Read-Text (Join-Path $Work 'idlib\math\Math.h')
$math = $math.Replace("FtoiFast( float f ) {`r`n#ifdef _WIN32", "FtoiFast( float f ) {`r`n#if 1`r`n`treturn (int)rintf( f );`r`n#elif 0")
if ($math.IndexOf('return (int)rintf( f );') -lt 0) { throw 'FtoiFast not patched' }
Write-Text (Join-Path $Work 'idlib\math\Math.h') $math
$fc = Read-Text (Join-Path $Work 'framework\File.cpp')
'@
	$b = $b.Replace("`$fc = Read-Text (Join-Path `$Work 'framework\File.cpp')", $patch)
	[IO.File]::WriteAllText((Join-Path $src 'Build-Harness.ps1'), $b, [Text.Encoding]::GetEncoding(1252))
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_hud_full.cpp'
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
