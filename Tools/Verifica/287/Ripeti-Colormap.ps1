<#
  Issue #287: the demo a_f2_map07 with the PWAD of Nuovo-PwadColormap.ps1, run -Runs times by one executable,
  must give the same state at every run and reach the end of the demo.

  The cause that was found: MAP07 is the last map of the PWAD, so the lump after its BLOCKMAP is the first lump of
  the next file, the demo of -timedemo. P_LoadACScripts cached it at PU_LEVEL as if it were the BEHAVIOR of the map:
  the tag of the demo went from PU_STATIC to PU_LEVEL and the reload of the level after the death of the player (tic
  1098) freed it. The demo then read memory reused by other blocks: zero commands, and an end of the demo at a tic
  that changed from run to run (1101, 1649...).

    .\Ripeti-Colormap.ps1 [-Exe <Doom32.exe>] [-Runs 20] [-Mode 8] [-WorkRoot <folder>] [-DataRoot <bin>]
      [-AutoQuit 1200] [-PauseSeconds 20]

  Everything is written in -WorkRoot (default: harness_out\287 of this tree; never a data folder). Exit code 1 if a
  run fails, stops before the end of the demo or gives a state different from the first run.
#>
param(
  [string]$Exe = '',
  [int]$Runs = 20,
  [int]$Mode = 8,
  [string]$WorkRoot = '',
  [string]$DataRoot = '',
  [int]$TimeoutSeconds = 2400,
  # 0: the whole demo; otherwise the run stops after that tic (1200 covers the reload at tic 1098 and the early end
  # of the demo at tic 1101 that the defect gave)
  [int]$AutoQuit = 0,
  # seconds between two runs, to leave the lock of the games to the others
  [int]$PauseSeconds = 0
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\185\Parity-Common.ps1')
$root = Get-ParityRoot
if ($Exe -eq '') { $Exe = Join-Path (Get-ParityBin 'Doom') 'Doom32.exe' }
if ($WorkRoot -eq '') { $WorkRoot = Join-Path $root 'harness_out\287' }
$data = Get-ParityDataRoot $DataRoot
$run = Initialize-ParityRunDir -Game Doom -WorkRoot $WorkRoot -DataRoot $data
$pwad = Join-Path $run 'cm.wad'
& (Join-Path $PSScriptRoot '..\252\Nuovo-PwadColormap.ps1') -Iwad (Join-Path $data 'Doom\FREEDOOM2.WAD') -Out $pwad
Copy-Item $Exe (Join-Path $run 'cm.exe') -Force
$entry = Get-ParityCorpus -Game Doom -Name 'a_f2_map07'
Copy-Item (Join-Path $root 'Tests\Data\Parity\Doom\a_f2_map07.lmp') (Join-Path $run ($entry.Short + '.lmp')) -Force
$tool = Get-ParityTool
# the tics of the demo without the PWAD: the demo has the same commands, so it lasts as long
$expected = [int](Import-Csv (Join-Path $root 'Tests\Data\Parity\Doom\golden.csv') -Delimiter ';' |
  Where-Object { $_.name -eq 'a_f2_map07' }).tics
$quit = ''
if ($AutoQuit -gt 0) {
  $quit = " -autoquit $AutoQuit"
  $expected = [Math]::Min($expected, $AutoQuit)
}

$failed = $false
$first = ''
for ($index = 1; $index -le $Runs; $index++) {
  # names of the same length at every run: the command line is part of the memory layout
  $state = 's{0:d3}.txt' -f $index
  $frame = 'f{0:d3}.txt' -f $index
  Remove-Item (Join-Path $run $state), (Join-Path $run $frame) -ErrorAction SilentlyContinue
  $arguments = "-iwad FREEDOOM2.WAD -config p$Mode.ini -dontsavedefaults -nomusic -nosound -noblit " +
    "-timedemo $($entry.Short) -statehash $state -framehash $frame -file cm.wad$quit"
  if (($index -gt 1) -and ($PauseSeconds -gt 0)) { Start-Sleep -Seconds $PauseSeconds }
  $result = Invoke-ParityGame -Exe (Join-Path $run 'cm.exe') -Arguments $arguments -WorkDir $run -TimeoutSeconds $TimeoutSeconds
  $path = Join-Path $run $state
  $verdict = 'UGUALE'
  if ($result.Alive -or $result.Crash -or -not (Test-Path $path)) {
    $verdict = "ESECUZIONE FALLITA ($($result.Text))"
  }
  else {
    $tics = Get-ParityLineCount $tool $path
    if ($tics -lt $expected) { $verdict = "DEMO FINITA AL TIC $tics (attesi $expected)" }
    elseif ($first -eq '') { $first = $path; $verdict = "RIFERIMENTO ($tics tic)" }
    else {
      $compare = (& $tool compare $first $path) | Out-String
      if ($compare -notmatch 'EQUAL') { $verdict = "DIVERSO $($compare.Trim())" }
    }
  }
  if ($verdict -notmatch '^(UGUALE|RIFERIMENTO)') { $failed = $true }
  Write-Output ('{0,3} : {1}' -f $index, $verdict)
}
if ($failed) { exit 1 }
