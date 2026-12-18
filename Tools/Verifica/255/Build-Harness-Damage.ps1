# Issue #255 (Doom 3, phase 8, ninth slice: the damage effects that project the decals and the overlays): builds and runs the
# parity harness against the REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 (the real idlib,
# patched in the scratch COPY as that script says, and here also idMath::FtoiFast as in Build-Harness-Decal.ps1) and adds, cut out
# of the source at build time (see the header of harness_damage.cpp): the surface types and flags of Material.h, dynamicModel_t and
# jointHandle_t of Model.h, damageEffect_t of Entity.h, the joint macros of physics\Clip.h, idGameLocal::sufaceTypeNames,
# ProjectDecal and BloodSplat, idEntity::AddDamageEffect and ProjectOverlay, idAnimatedEntity::AddDamageEffect (without the
# message of the server) and AddLocalDamageEffect, idActor::GetDefaultSurfaceType, idProjectile::DefaultDamageEffect. Every
# scenario Tests\Data\D3Game\damage\scenarios\<name>.scn gives Tests\Data\D3Game\damage\golden\<name>.golden.txt.
#
# Usage: Tools\Verifica\255\Build-Harness-Damage.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild] [-Only <scenario>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255damage'),
	[switch]$NoBuild,
	[string]$Only = ''
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3Game\damage'
$src = Join-Path $env:TEMP 'dd255damagesrc'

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
	$surfTypes = Get-Match $material '(?s)// surface types\n.*?\} surfaceFlags_t;' 'surface types'

	$model = Read-Text (Join-Path $neo 'renderer\Model.h')
	$modelEnums = (Get-Match $model '(?s)typedef enum \{\s*DM_STATIC.*?\} dynamicModel_t;' 'dynamicModel_t') + "`n" +
		(Get-Match $model '(?s)typedef enum \{\s*INVALID_JOINT.*?\} jointHandle_t;' 'jointHandle_t')

	$entityH = Read-Text (Join-Path $neo 'game\Entity.h')
	$damageEffect = Get-Match $entityH '(?s)typedef struct damageEffect_s \{.*?\} damageEffect_t;' 'damageEffect_t'

	$clipH = Read-Text (Join-Path $neo 'game\physics\Clip.h')
	$clipMacros = (Get-Match $clipH '#define CLIPMODEL_ID_TO_JOINT_HANDLE[^\n]*' 'CLIPMODEL_ID_TO_JOINT_HANDLE') + "`n" +
		(Get-Match $clipH '#define JOINT_HANDLE_TO_CLIPMODEL_ID[^\n]*' 'JOINT_HANDLE_TO_CLIPMODEL_ID')

	$gameLocal = Read-Text (Join-Path $neo 'game\Game_local.cpp')
	$names = Get-Match $gameLocal '(?s)const char \*idGameLocal::sufaceTypeNames\[ MAX_SURFACE_TYPES \] = \{.*?\};' 'sufaceTypeNames'

	$entity = Read-Text (Join-Path $neo 'game\Entity.cpp')
	$actor = Read-Text (Join-Path $neo 'game\Actor.cpp')
	$projectile = Read-Text (Join-Path $neo 'game\Projectile.cpp')
	$animatedEffect = Get-Function $entity 'idAnimatedEntity::AddDamageEffect'
	# the network message of the server: the harness is a single player game
	$animatedEffect = [regex]::Replace($animatedEffect, "(?s)\n\tif \( gameLocal\.isServer \) \{\n.*?\n\t\}\n", "`n")
	if ($animatedEffect.Contains('isServer')) { throw 'the server block of idAnimatedEntity::AddDamageEffect was not cut' }
	$bodies = (Get-Function $entity 'idEntity::AddDamageEffect') + "`n" +
		(Get-Function $entity 'idEntity::ProjectOverlay').Replace('idEntity::ProjectOverlay(', 'idEntity::RealProjectOverlay(') + "`n" +
		$animatedEffect + "`n" +
		(Get-Function $entity 'idAnimatedEntity::AddLocalDamageEffect') + "`n" +
		(Get-Function $actor 'idActor::GetDefaultSurfaceType') + "`n" +
		(Get-Function $gameLocal 'idGameLocal::ProjectDecal').Replace('idGameLocal::ProjectDecal(', 'idGameLocal::RealProjectDecal(') + "`n" +
		(Get-Function $gameLocal 'idGameLocal::BloodSplat') + "`n" +
		(Get-Function $projectile 'idProjectile::DefaultDamageEffect')

	$driver = Read-Text (Join-Path $here 'harness_damage.cpp')
	$driver = $driver.Replace('@@SURF_TYPES@@', $surfTypes).Replace('@@MODEL_ENUMS@@', $modelEnums)
	$driver = $driver.Replace('@@DAMAGE_EFFECT@@', $damageEffect).Replace('@@CLIP_MACROS@@', $clipMacros)
	$driver = $driver.Replace('@@SURFACE_NAMES@@', $names).Replace('@@BODIES@@', $bodies)
	Write-Text (Join-Path $src 'main_damage_full.cpp') $driver

	# the options of the decal harness: the C++ library headers of bcc32c need the define, FtoiFast becomes rintf
	$b = Read-Text (Join-Path $src 'Build-Harness.ps1')
	$b = $b.Replace('-c -w -std=c++11 -I. "harness\$Main"', '-c -w -D_HAS_NOEXCEPT_FUNCTION_TYPE=0 -I. "harness\$Main"')
	$patch = @'
$math = Read-Text (Join-Path $Work 'idlib\math\Math.h')
$math = $math.Replace("FtoiFast( float f ) {`r`n#ifdef _WIN32", "FtoiFast( float f ) {`r`n#if 1`r`n`treturn (int)rintf( f );`r`n#elif 0")
if ($math.IndexOf('return (int)rintf( f );') -lt 0) { throw 'FtoiFast not patched' }
Write-Text (Join-Path $Work 'idlib\math\Math.h') $math
$fc = Read-Text (Join-Path $Work 'framework\File.cpp')
'@
	$b = $b.Replace("`$fc = Read-Text (Join-Path `$Work 'framework\File.cpp')", $patch)
	Write-Text (Join-Path $src 'Build-Harness.ps1') $b
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_damage_full.cpp'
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
