# Issue #255 (Doom 3, the combat: the fire of idWeapon): builds and runs the parity harness against the REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 (the real idlib,
# patched in the scratch COPY as that script says; here also idMath::SinCos, Sin and Cos as the long double functions rounded to
# float, the x87 instructions fsincos, fsin and fcos that the original compiler emits, as in Build-Harness-Missile.ps1, and
# idMath::FtoiFast as rintf, as in Build-Harness-Decal.ps1) and adds, cut out of the source at build time (see the header of
# harness_weapon.cpp): jointHandle_t of Model.h, ammo_t of Weapon.h, idInventory::HasAmmo( ammo_t, int ) and UseAmmo of Player.cpp,
# idWeapon::GetGlobalJointTransform, AmmoInClip, ClipSize, Event_UseAmmo, Event_AddToClip, Event_AmmoAvailable,
# Event_TotalAmmoCount and Event_LaunchProjectiles of Weapon.cpp. Every scenario Tests\Data\D3Game\weapon\scenarios\<name>.scn
# gives Tests\Data\D3Game\weapon\golden\<name>.golden.txt.
#
# Usage: Tools\Verifica\255\Build-Harness-Weapon.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild] [-Only <scenario>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255weapon'),
	[switch]$NoBuild,
	[string]$Only = ''
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3Game\weapon'
$src = Join-Path $env:TEMP 'dd255weaponsrc'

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
	$weaponH = Read-Text (Join-Path $neo 'game\Weapon.h')
	$ammoT = Get-Match $weaponH 'typedef int ammo_t;' 'ammo_t'

	$player = Read-Text (Join-Path $neo 'game\Player.cpp')
	$weapon = Read-Text (Join-Path $neo 'game\Weapon.cpp')
	$bodies = (Get-Function $player 'idInventory::HasAmmo') + "`n" +
		(Get-Function $player 'idInventory::UseAmmo') + "`n" +
		(Get-Function $weapon 'idWeapon::GetGlobalJointTransform') + "`n" +
		(Get-Function $weapon 'idWeapon::AmmoInClip') + "`n" +
		(Get-Function $weapon 'idWeapon::ClipSize') + "`n" +
		(Get-Function $weapon 'idWeapon::Event_UseAmmo') + "`n" +
		(Get-Function $weapon 'idWeapon::Event_AddToClip') + "`n" +
		(Get-Function $weapon 'idWeapon::Event_AmmoAvailable') + "`n" +
		(Get-Function $weapon 'idWeapon::Event_TotalAmmoCount') + "`n" +
		(Get-Function $weapon 'idWeapon::Event_LaunchProjectiles')
	if (-not $bodies.Contains('int idInventory::HasAmmo( ammo_t type, int amount )')) { throw 'the wrong idInventory::HasAmmo was cut' }

	$driver = Read-Text (Join-Path $here 'harness_weapon.cpp')
	$driver = $driver.Replace('@@MODEL_ENUMS@@', $modelEnums).Replace('@@AMMO_T@@', $ammoT).Replace('@@BODIES@@', $bodies)
	Write-Text (Join-Path $src 'main_weapon_full.cpp') $driver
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
$math = $math.Replace("FtoiFast( float f ) {`r`n#ifdef _WIN32", "FtoiFast( float f ) {`r`n#if 1`r`n`treturn (int)rintf( f );`r`n#elif 0")
if ($math.IndexOf('return (int)rintf( f );') -lt 0) { throw 'FtoiFast not patched' }
Write-Text (Join-Path $Work 'idlib\math\Math.h') $math
$fc = Read-Text (Join-Path $Work 'framework\File.cpp')
'@
	$b = $b.Replace("`$fc = Read-Text (Join-Path `$Work 'framework\File.cpp')", $patch)
	[IO.File]::WriteAllText((Join-Path $src 'Build-Harness.ps1'), $b, [Text.Encoding]::GetEncoding(1252))
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_weapon_full.cpp'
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
