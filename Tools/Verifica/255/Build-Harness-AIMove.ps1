# Issue #255 (Doom 3, the AI that fights, T4): builds and runs the parity harness of the moves of idAI toward the enemy on
# the REAL navigation of Doom 3, with bcc32c (the 32 bit clang of Delphi 11).
#
# The recipe of Tools\Verifica\109\Build-AvoidHarness.ps1: the real idlib and the real idAASLocal (AAS.cpp,
# AAS_routing.cpp, AAS_pathing.cpp, AASFile*.cpp) copied from Reference\doom3\neo into $Dir (outside the repository) and
# compiled with the head of Tests\Data\MapFile\harness\aas_driver.cpp.txt; then harness_aimove.cpp with, cut out of the
# source at build time (see its header): the enums of AI.h, the class idAASFindAttackPosition, idAASFindAttackPosition
# (constructor, destructor, TestArea), idAI::ReachedPos, PointReachableAreaNum, PathToGoal, StopMove, MoveToEnemy,
# MoveToAttackPosition, ClearEnemy, EnemyDead, SetEnemyPosition, SetEnemy, GetMovePos, Event_MoveToEnemy,
# Event_MoveToAttackPosition, Event_CanReachEnemy, Event_CanReachEntity, Event_GetReachableEntityPosition and
# idActor::GetAASLocation. Nothing of Doom 3 is stored in the
# repository. Every scenario Tests\Data\D3Game\aimove\scenarios\<name>.scn gives
# Tests\Data\D3Game\aimove\golden\<name>.golden.txt, on the .aas files of Tests\Data\AasD3.
#
# Usage: Tools\Verifica\255\Build-Harness-AIMove.ps1 [-Reference <neo>] [-Dir <scratch>] [-NoBuild] [-Only <scenario>]
param(
  [string]$Repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path,
  [string]$Reference = 'C:\Progetti\DelphiDoom\Reference\doom3\neo',
  [string]$Dir = (Join-Path $env:TEMP 'dd255aimove'),
  [switch]$NoBuild,
  [string]$Only = ''
)
$ErrorActionPreference = 'Continue'
$B = 'C:\Program Files (x86)\Embarcadero\Studio\22.0\bin\bcc32c.exe'
$harness = Join-Path $Repo 'Tests\Data\MapFile\harness'
$aasData = Join-Path $Repo 'Tests\Data\AasD3'
$data = Join-Path $Repo 'Tests\Data\D3Game\aimove'
$exe = Join-Path $Dir 'aimove.exe'

function Read-Text($path) { [IO.File]::ReadAllText($path, [Text.Encoding]::GetEncoding(1252)).Replace("`r`n", "`n") }
function Get-Match($text, $pattern, $what) {
  $m = [regex]::Match($text, $pattern)
  if (-not $m.Success) { throw "not found: $what" }
  return $m.Value
}
# a function definition: its first line starts at column 0, the parameters reach '{' without ';', the body ends at the
# first '}' at column 0
function Get-Function($text, $name) {
  return (Get-Match $text ("(?ms)^[A-Za-z_][^\n(;]*\b" + [regex]::Escape($name) + "\([^;{]*?\{[ \t]*\n.*?^\}[ \t]*\n") $name)
}
function Get-Member($text, $name) {
  return (Get-Match $text ("(?ms)^" + [regex]::Escape($name) + "\([^;{]*?\{[ \t]*\n.*?^\}[ \t]*\n") $name)
}

if (-not $NoBuild) {
  if (Test-Path "$Dir\idlib") { Remove-Item -Recurse -Force "$Dir\idlib" }
  New-Item -ItemType Directory -Force $Dir | Out-Null
  robocopy "$Reference\idlib" "$Dir\idlib" /E /NFL /NDL /NJH /NJS | Out-Null
  $aas = "$Reference\tools\compilers\aas"
  foreach ($f in 'AASFile.cpp', 'AASFile.h', 'AASFile_local.h', 'AASFile_sample.cpp', 'AASFileManager.cpp', 'AASFileManager.h') { Copy-Item "$aas\$f" "$Dir\idlib\$f" }
  foreach ($f in 'AAS.cpp', 'AAS.h', 'AAS_local.h', 'AAS_routing.cpp', 'AAS_pathing.cpp') { Copy-Item "$Reference\game\ai\$f" "$Dir\idlib\$f" }
  Copy-Item "$harness\aas_precompiled.h.txt" "$Dir\idlib\precompiled.h"
  Get-Content "$Reference\framework\File.cpp" | Select-Object -Skip 35 -First 111 | Set-Content "$Dir\idlib\fsw.inc" -Encoding ascii

  function Patch($file, $pairs) {
    $t = [System.IO.File]::ReadAllText("$Dir\idlib\$file")
    foreach ($p in $pairs) { $t = $t.Replace($p[0], $p[1]) }
    [System.IO.File]::WriteAllText("$Dir\idlib\$file", $t, (New-Object System.Text.UTF8Encoding($false)))
  }
  $pre = @(, @('#include "../../../idlib/precompiled.h"', '#include "precompiled.h"'))
  $pre += , @('#include "../../idlib/precompiled.h"', '#include "precompiled.h"')
  foreach ($f in 'AASFile.cpp', 'AASFile_sample.cpp', 'AASFileManager.cpp', 'AAS.cpp', 'AAS_routing.cpp', 'AAS_pathing.cpp') { Patch $f $pre }
  Patch 'AAS_local.h' @(, @('#include "../Pvs.h"', ''))
  Patch 'AAS_local.h' @(, @('private:', 'public:'))
  Patch 'AASFile_local.h' @(, @('private:', 'public:'))
  $t = [System.IO.File]::ReadAllText("$Dir\idlib\AAS_routing.cpp")
  $t = [regex]::Replace($t, '#include "\.\./Game_local\.h".*', '')
  [System.IO.File]::WriteAllText("$Dir\idlib\AAS_routing.cpp", $t, (New-Object System.Text.UTF8Encoding($false)))
  Patch 'math\Simd_Generic.cpp' @(, @('register ', ''))
  # precompiled.h: the AAS headers, the game of the stubs
  $stub = [System.IO.File]::ReadAllText("$PSScriptRoot\harness_aimove_stub.h")
  Patch 'precompiled.h' @(, @('#include "AASFile_local.h"', ("#include `"AASFile_local.h`"`n#include `"AASFileManager.h`"`n#include `"AAS.h`"`n#include `"AAS_local.h`"`n" + $stub)))

  # the real game code
  $aiH = Read-Text "$Reference\game\ai\AI.h"
  $ai = Read-Text "$Reference\game\ai\AI.cpp"
  $events = Read-Text "$Reference\game\ai\AI_events.cpp"
  $actor = Read-Text "$Reference\game\Actor.cpp"
  $enums = Get-Match $aiH '(?s)typedef enum \{\s*MOVETYPE_DEAD.*?\} moveStatus_t;' 'the enums of AI.h'
  $class = Get-Match $aiH '(?s)class idAASFindAttackPosition : public idAASCallback \{.*?\n\};' 'idAASFindAttackPosition'
  $bodies = (Get-Member $ai 'idAASFindAttackPosition::idAASFindAttackPosition') + "`n" +
    (Get-Member $ai 'idAASFindAttackPosition::~idAASFindAttackPosition') + "`n" +
    (Get-Function $ai 'idAASFindAttackPosition::TestArea') + "`n" +
    (Get-Function $ai 'idAI::ReachedPos') + "`n" +
    (Get-Function $ai 'idAI::PointReachableAreaNum') + "`n" +
    (Get-Function $ai 'idAI::PathToGoal') + "`n" +
    (Get-Function $ai 'idAI::StopMove') + "`n" +
    (Get-Function $ai 'idAI::MoveToEnemy') + "`n" +
    (Get-Function $ai 'idAI::MoveToAttackPosition') + "`n" +
    (Get-Function $ai 'idAI::ClearEnemy') + "`n" +
    (Get-Function $ai 'idAI::EnemyDead') + "`n" +
    (Get-Function $ai 'idAI::SetEnemyPosition') + "`n" +
    (Get-Function $ai 'idAI::SetEnemy') + "`n" +
    (Get-Function $ai 'idAI::GetMovePos') + "`n" +
    (Get-Function $events 'idAI::Event_MoveToEnemy') + "`n" +
    (Get-Function $events 'idAI::Event_MoveToAttackPosition') + "`n" +
    (Get-Function $events 'idAI::Event_CanReachEnemy') + "`n" +
    (Get-Function $events 'idAI::Event_CanReachEntity') + "`n" +
    (Get-Function $events 'idAI::Event_GetReachableEntityPosition') + "`n" +
    (Get-Function $actor 'idActor::GetAASLocation')
  # the default arguments of the declarations are not repeated in the definitions
  $driver = Read-Text (Join-Path $PSScriptRoot 'harness_aimove.cpp')
  $driver = $driver.Replace('@@ENUMS@@', $enums).Replace('@@ATTACKCLASS@@', $class).Replace('@@BODIES@@', $bodies)
  $head = Get-Content "$harness\aas_driver.cpp.txt" -Raw
  $head = $head.Substring(0, $head.IndexOf('int main('))
  [IO.File]::WriteAllText("$Dir\idlib\driver.cpp", ($head + "`n" + $driver), [Text.Encoding]::GetEncoding(1252))

  $files = 'driver', 'Str', 'Token', 'Lexer', 'Dict', 'Heap', 'math\Math', 'math\Vector', 'math\Matrix', 'math\Angles', 'math\Quat', 'math\Rotation', 'math\Plane', 'math\Pluecker', 'math\Polynomial', 'math\Complex', 'math\Simd_Generic', 'hashing\CRC32', 'containers\HashIndex', 'geometry\JointTransform', 'geometry\DrawVert', 'geometry\Winding2D', 'bv\Bounds', 'bv\Box', 'AASFile', 'AASFile_sample', 'AASFileManager', 'AAS', 'AAS_routing', 'AAS_pathing'
  $obj = "$Dir\obj"
  if (Test-Path $obj) { Remove-Item -Recurse -Force $obj }
  New-Item -ItemType Directory -Force $obj | Out-Null
  Push-Location "$Dir\idlib"
  $failed = $false
  foreach ($f in $files) {
    $o = "$obj\" + ($f -replace '\\', '_') + '.o'
    $out = & $B -c -w- '-D_XKEYCHECK_H' -I. "-o$o" "$f.cpp" 2>&1
    if ($LASTEXITCODE -ne 0) { $failed = $true; Write-Host "== $f exit $LASTEXITCODE"; $out | Select-String 'error' | Select-Object -First 12 | ForEach-Object { $_.Line } }
  }
  if ($failed) { Pop-Location; throw 'compile failed' }
  $all = Get-ChildItem "$obj\*.o" | ForEach-Object { $_.FullName }
  & $B -o $exe @all
  Pop-Location
  if (-not (Test-Path $exe)) { throw 'harness not built' }
}

New-Item -ItemType Directory -Force (Join-Path $data 'golden') | Out-Null
foreach ($scn in Get-ChildItem (Join-Path $data 'scenarios\*.scn') | Sort-Object Name) {
  $name = [IO.Path]::GetFileNameWithoutExtension($scn.Name)
  if ($Only -and ($name -ne $Only)) { continue }
  $golden = Join-Path $data "golden\$name.golden.txt"
  & $exe $aasData $scn.FullName $golden
  # exit 3: the scenario ends with an error of the game (gameLocal.Error), its last line is ERROR
  if ($LASTEXITCODE -eq 3) { Write-Host ("{0,-28} ends with gameLocal.Error" -f $name) }
  elseif ($LASTEXITCODE -ne 0) { Write-Host "FAILED $name (exit $LASTEXITCODE)"; continue }
  Write-Host ("{0,-28} {1,6} lines" -f $name, (Get-Content $golden | Measure-Object -Line).Lines)
}
