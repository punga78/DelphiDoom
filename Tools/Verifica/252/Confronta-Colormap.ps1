<#
  Issue #252: proves at run time the custom colormaps of BOOM (special 242), old executables against new ones,
  on the maps of Freedoom 2 patched by Nuovo-PwadColormap.ps1 and the demos of the parity corpus.

    Software (Doom32): state and frame fingerprints at 8 and 32 bit, old and new under the same file name.
    OpenGL (GLDoom32, if -Gl): calls recorded by Tools\Verifica\opengl\Confronta.ps1; the two GL executables
    must already be in harness_out (Tools\Verifica\opengl\Compila.ps1 -Which Old and -Which New).

    .\Confronta-Colormap.ps1 -OldExe <old Doom32.exe> [-NewExe <Doom32.exe>] [-DataRoot <bin>] [-Gl]

  Everything is written in -WorkRoot (default: harness_out\colormap of this tree; it must not be a data folder).
  The old and new runs of the software renderer give the same frames only if the engine is the same: a
  difference is printed with its first tic.
#>
param(
  [Parameter(Mandatory = $true)][string]$OldExe,
  [string]$NewExe = '',
  [string]$DataRoot = '',
  [string]$WorkRoot = '',
  [string]$Name = '*f2_*',
  [switch]$Gl,
  [int]$StartTic = 35,
  [int]$Tics = 300,
  [string]$Demo = 'a_f2_map01'
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\185\Parity-Common.ps1')
$root = Get-ParityRoot
if ($NewExe -eq '') { $NewExe = Join-Path (Get-ParityBin 'Doom') 'Doom32.exe' }
if ($WorkRoot -eq '') { $WorkRoot = Join-Path $root 'harness_out\colormap' }
$data = Get-ParityDataRoot $DataRoot
$iwad = Join-Path $data 'Doom\FREEDOOM2.WAD'
$dir = Join-Path $WorkRoot 'Doom'
New-Item -ItemType Directory -Force $dir | Out-Null
$pwad = Join-Path $dir 'cm.wad'
& (Join-Path $PSScriptRoot 'Nuovo-PwadColormap.ps1') -Iwad $iwad -Out $pwad

$tool = Get-ParityTool
# both executables run under the same name, so that the command line is the same (it is part of the memory layout).
# The state that changed on MAP07 between two runs was the demo freed at the reload of the level (issue #287): an
# executable without that correction gives it again
$run = Initialize-ParityRunDir -Game Doom -WorkRoot $WorkRoot -DataRoot $data
$failed = $false
foreach ($entry in (Get-ParityCorpus -Game Doom -Name $Name)) {
  foreach ($mode in 8, 32) {
    $label = '{0,-12} modo {1,2}' -f $entry.Name, $mode
    $files = @{}
    foreach ($which in @(@('old', $OldExe), @('new', $NewExe))) {
      Copy-Item $which[1] (Join-Path $run 'cm.exe') -Force
      $state = Join-Path $run ("{0}.{1}.{2}.state.txt" -f $entry.Short, $mode, $which[0])
      $frame = Join-Path $run ("{0}.{1}.{2}.f.txt" -f $entry.Short, $mode, $which[0])
      # -file takes a relative name: the engine reads the extension from the first dot of the path
      $result = Invoke-ParityEntry -Entry $entry -Mode $mode -RunDir $run -ExeName 'cm.exe' -StateFile $state -FrameFile $frame `
        -Extra '-file cm.wad'
      if ($result.Alive -or $result.Crash -or -not (Test-Path $state) -or -not (Test-Path $frame)) {
        Write-Output "$label : ESECUZIONE FALLITA $($which[0]) ($($result.Text))"
        $failed = $true
      }
      $files[$which[0]] = @($state, $frame)
    }
    $verdict = 'UGUALE'
    foreach ($i in 0, 1) {
      $compare = (& $tool compare $files['old'][$i] $files['new'][$i]) | Out-String
      if ($compare -notmatch 'EQUAL') { $verdict = "DIVERSO $($compare.Trim())"; $failed = $true }
    }
    Write-Output "$label : $verdict"
  }
}

if ($Gl) {
  $glDir = Join-Path $WorkRoot 'gl'
  New-Item -ItemType Directory -Force $glDir | Out-Null
  foreach ($file in 'FREEDOOM2.WAD', 'Doom32.swd', 'Doom32.ini') {
    Copy-Item (Join-Path $data "Doom\$file") $glDir -Force
  }
  Copy-Item $pwad $glDir -Force
  # fog is off in the .ini of the games: with it the fog of the custom colormaps is in the recorded flow
  $ini = Join-Path $glDir 'Doom32.ini'
  [IO.File]::WriteAllText($ini, ([IO.File]::ReadAllText($ini) -replace '(?m)^use_fog=\d', 'use_fog=1'))
  Copy-Item (Join-Path $root "Tests\Data\Parity\Doom\$Demo.lmp") (Join-Path $glDir 'zldemo.lmp') -Force
  # Confronta.ps1 has no exit code: its verdict is in the text
  $report = & powershell -NoProfile -File (Join-Path $PSScriptRoot '..\opengl\Confronta.ps1') -Game GLDoom -BinDir $glDir `
    -Scenario '-iwad FREEDOOM2.WAD -file cm.wad -timedemo zldemo' -WithMonsters -StartTic $StartTic -Tics $Tics -Seconds 600
  $report
  if (@($report | Select-String -CaseSensitive 'DIVERSO|NESSUN FILE|RUMORE in').Count -gt 0) { $failed = $true }
}
if ($failed) { exit 1 }
