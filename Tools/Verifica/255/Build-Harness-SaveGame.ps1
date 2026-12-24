# Issue #255 (Doom 3, the save games, T16 slice 1): builds and runs the parity harness of idSaveGame and idRestoreGame against the
# REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 (the real idlib and
# framework\File.cpp with idFile_Memory, patched in the scratch COPY as that script says) and adds, cut out of the source at build time:
# the bodies of game\gamesys\SaveGame.cpp listed in $saveBodies and $restoreBodies (everything but the render entities and lights, the
# sound references, the render views, the user interfaces, the clip models and the declarations other than the materials) and the
# class usercmd_t of framework\UsercmdGen.h, compiled with harness_savegame.cpp (fake idClass, idTypeInfo, gameLocal and sound world;
# the real SaveGame.h). Scenarios Tests\Data\D3Game\savegame\scenarios\<name>.scn give
# Tests\Data\D3Game\savegame\golden\<name>.golden.txt.
#
# Usage: Tools\Verifica\255\Build-Harness-SaveGame.ps1 [-Reference <path>] [-Work <scratch>] [-Only <scenario>] [-NoBuild]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255savegame'),
	[string]$Only = '',
	[switch]$NoBuild
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3Game\savegame'
$src = Join-Path $env:TEMP 'dd255savegamesrc'

function Read-Text($path) { [IO.File]::ReadAllText($path, [Text.Encoding]::GetEncoding(1252)).Replace("`r`n", "`n") }
function Write-Text($path, $text) { [IO.File]::WriteAllText($path, $text, [Text.Encoding]::GetEncoding(1252)) }
# a function definition: its first line starts at column 0 (a constructor has no return type), the parameters reach '{' without ';',
# the body ends at the first '}' at column 0
function Get-Function($text, $name) {
	# the parameters stay on the line of the name and the '{' ends it or the next line (WriteWinding): the comment above a function
	# has the same name and is not matched
	$m = [regex]::Match($text, "(?ms)^(?:[A-Za-z_][^\n(;]*\s)?" + [regex]::Escape($name) + "\s*\([^;{\n]*\)[ \t]*\n?\{[ \t]*\n.*?^\}[ \t]*\n")
	if (-not $m.Success) { throw "not found: $name" }
	return $m.Value
}

$saveBodies = @('idSaveGame', '~idSaveGame', 'Close', 'WriteObjectList', 'CallSave_r', 'AddObject', 'Write', 'WriteInt', 'WriteJoint',
	'WriteShort', 'WriteByte', 'WriteSignedChar', 'WriteFloat', 'WriteBool', 'WriteString', 'WriteVec2', 'WriteVec3', 'WriteVec4',
	'WriteVec6', 'WriteBounds', 'WriteWinding', 'WriteMat3', 'WriteAngles', 'WriteObject', 'WriteStaticObject', 'WriteDict',
	'WriteMaterial', 'WriteUsercmd', 'WriteContactInfo', 'WriteTrace', 'WriteTraceModel', 'WriteSoundCommands', 'WriteBuildNumber')
$restoreBodies = @('idRestoreGame', '~idRestoreGame', 'CreateObjects', 'RestoreObjects', 'DeleteObjects', 'Error', 'CallRestore_r',
	'Read', 'ReadInt', 'ReadJoint', 'ReadShort', 'ReadByte', 'ReadSignedChar', 'ReadFloat', 'ReadBool', 'ReadString', 'ReadVec2',
	'ReadVec3', 'ReadVec4', 'ReadVec6', 'ReadBounds', 'ReadWinding', 'ReadMat3', 'ReadAngles', 'ReadObject', 'ReadStaticObject',
	'ReadDict', 'ReadMaterial', 'ReadUsercmd', 'ReadContactInfo', 'ReadTrace', 'ReadTraceModel', 'ReadSoundCommands',
	'ReadBuildNumber', 'GetBuildNumber')

$exe = Join-Path $Work 'harness.exe'
if (-not $NoBuild) {
	if (Test-Path $src) { Remove-Item -Recurse -Force $src }
	New-Item -ItemType Directory -Force $src | Out-Null
	Copy-Item (Join-Path $root 'Tools\Verifica\108\*') $src -Recurse -Force

	$text = Read-Text (Join-Path $neo 'game\gamesys\SaveGame.cpp')
	$bodies = ''
	foreach ($b in $saveBodies) { $bodies += (Get-Function $text ('idSaveGame::' + $b)) + "`n" }
	foreach ($b in $restoreBodies) { $bodies += (Get-Function $text ('idRestoreGame::' + $b)) + "`n" }
	$usercmd = [regex]::Match((Read-Text (Join-Path $neo 'framework\UsercmdGen.h')), '(?ms)^class usercmd_t \{.*?^\};')
	if (-not $usercmd.Success) { throw 'usercmd_t not found' }

	$main = Read-Text (Join-Path $here 'harness_savegame.cpp')
	$build = [regex]::Match((Read-Text (Join-Path $neo 'framework\BuildVersion.h')), '(?m)^const int BUILD_NUMBER = \d+;')
	if (-not $build.Success) { throw 'BUILD_NUMBER not found' }
	$main = $main.Replace('@@BODIES@@', $bodies).Replace('@@USERCMD@@', $usercmd.Value).Replace('@@BUILDVERSION@@', $build.Value)
	# the real SaveGame.h is included from the scratch copy of the game folder
	New-Item -ItemType Directory -Force (Join-Path $src 'game\gamesys') | Out-Null
	Write-Text (Join-Path $src 'main_savegame_full.cpp') $main

	$b = Read-Text (Join-Path $src 'Build-Harness.ps1')
	$b = $b.Replace('-c -w -std=c++11 -I. "harness\$Main"', '-c -w -D_HAS_NOEXCEPT_FUNCTION_TYPE=0 -I. "harness\$Main"')
	# the scratch work folder gets the game header next to idlib (the build deletes and recreates it)
	$b = $b.Replace("Copy-Item -Recurse (Join-Path `$neo 'cm') (Join-Path `$Work 'cm')",
		"Copy-Item -Recurse (Join-Path `$neo 'cm') (Join-Path `$Work 'cm')`nNew-Item -ItemType Directory -Force (Join-Path `$Work 'game\gamesys') | Out-Null`nCopy-Item (Join-Path `$neo 'game\gamesys\SaveGame.h') (Join-Path `$Work 'game\gamesys\SaveGame.h')")
	if ($b -notmatch 'SaveGame\.h') { throw 'Build-Harness.ps1 of 108 changed' }
	Write-Text (Join-Path $src 'Build-Harness.ps1') $b
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_savegame_full.cpp'
	if (-not (Test-Path $exe)) { throw 'harness not built' }
}

New-Item -ItemType Directory -Force (Join-Path $data 'golden') | Out-Null
$total = 0
foreach ($scn in Get-ChildItem (Join-Path $data 'scenarios\*.scn') | Sort-Object Name) {
	$name = [IO.Path]::GetFileNameWithoutExtension($scn.Name)
	if ($Only -and ($name -ne $Only)) { continue }
	$golden = Join-Path $data "golden\$name.golden.txt"
	& $exe $scn.FullName $golden
	if ($LASTEXITCODE -ne 0) { Write-Host "FAILED $name (exit $LASTEXITCODE)"; continue }
	$n = (Get-Content $golden | Measure-Object -Line).Lines
	$total += $n
	Write-Host ("{0,-28} {1,6} lines" -f $name, $n)
}
Write-Host "Total golden lines: $total"
