<#
  Issue #266, area F02: prova a runtime delle funzioni delle unit di IdTech1\ScriptEngine, da eseguire con
  l'eseguibile di prima e con quello di dopo e poi confrontare.

  Costruisce un PWAD con un lump ACTORDEF (F02\main.ddscript come script della mappa, F02\actor.ddscript per
  A_RunScript, F02\marker.actordef con i codepointer A_Overlay*), avvia il gioco con il pilota automatico e scrive in
  <WorkRoot>\<Tag>:
    script.txt   le righe dello script ('PS: ') e le righe [NOME]=valore dei comandi getmapvar/getworldvar
    state.txt    l'impronta dello stato per tic (-statehash)
    frames.txt   l'impronta dei fotogrammi (-framehash): l'overlay si vede solo qui
    f02out.bin   lo script compilato dal comando compilescript (ps_main)
    stdout.txt   l'uscita completa del gioco

  Uso:
    powershell -NoProfile -File Tools\Verifica\266\Prova-ScriptF02.ps1 -Exe <Doom32.exe> -Tag prima
    powershell -NoProfile -File Tools\Verifica\266\Prova-ScriptF02.ps1 -Exe <Doom32.exe> -Tag dopo
    powershell -NoProfile -File Tools\Verifica\266\Prova-ScriptF02.ps1 -Compare prima,dopo
  Per Hexen: -Game Hexen -Iwad HEXEN.WAD -Exe <Hexen32.exe>
#>
param(
  [string]$Exe = '',
  [string]$Tag = '',
  [string[]]$Compare = @(),
  [string]$WorkRoot = 'C:\ddparity_266_f02',
  [string]$DataRoot = '',
  [ValidateSet('Doom', 'Hexen', 'Heretic', 'Strife')][string]$Game = 'Doom',
  [string]$Iwad = 'DOOM1.WAD',
  [int]$Tics = 2300
)
$ErrorActionPreference = 'Stop'
$Compare = @($Compare | ForEach-Object { $_ -split ',' } | Where-Object { $_ -ne '' })

if ($Compare.Count -eq 2) {
  $different = 0
  foreach ($name in 'script.txt', 'state.txt', 'frames.txt', 'f02out.bin') {
    $a = Join-Path $WorkRoot (Join-Path "$($Compare[0])-$Game" $name)
    $b = Join-Path $WorkRoot (Join-Path "$($Compare[1])-$Game" $name)
    if (-not (Test-Path $a) -or -not (Test-Path $b)) { Write-Output "$name : MANCA ($a o $b)"; $different++; continue }
    if ((Get-FileHash $a).Hash -eq (Get-FileHash $b).Hash) { Write-Output "$name : uguale" }
    else { Write-Output "$name : DIVERSO"; $different++ }
  }
  exit $different
}
if ($Exe -eq '' -or $Tag -eq '') { throw 'Servono -Exe e -Tag (oppure -Compare prima,dopo)' }

. (Join-Path $PSScriptRoot '..\185\Parity-Common.ps1')

$map = if ($Game -eq 'Hexen' -or $Iwad -match 'DOOM2') { 'MAP01' } else { 'E1M1' }
$warp = if ($map -eq 'MAP01') { '-warp 1' } else { '-warp 1 1' }
$sources = Join-Path $PSScriptRoot 'F02'
$main = [IO.File]::ReadAllText((Join-Path $sources 'main.ddscript'))
$actorScript = [IO.File]::ReadAllText((Join-Path $sources 'actor.ddscript'))
$marker = [IO.File]::ReadAllText((Join-Path $sources 'marker.actordef'))
$patch = @{ Doom = 'STBAR'; Heretic = 'BARBACK'; Hexen = 'H2BAR'; Strife = 'INVBACK' }[$Game]
$lump = "SCRIPT $map`r`n$main`r`nENDSCRIPT`r`nSCRIPT F02ACTOR`r`n$actorScript`r`nENDSCRIPT`r`n$marker".Replace('%PATCH%', $patch)

function New-TestWad([string]$Path, [string]$Text) {
  $data = [Text.Encoding]::ASCII.GetBytes($Text)
  $ms = New-Object IO.MemoryStream
  $w = New-Object IO.BinaryWriter($ms)
  $w.Write([Text.Encoding]::ASCII.GetBytes('PWAD'))
  $w.Write([int32]1)
  $w.Write([int32](12 + $data.Length))
  $w.Write($data)
  $w.Write([int32]12)
  $w.Write([int32]$data.Length)
  $w.Write([Text.Encoding]::ASCII.GetBytes('ACTORDEF'))
  $w.Flush()
  [IO.File]::WriteAllBytes($Path, $ms.ToArray())
}

$dir = Initialize-ParityRunDir -Game $Game -WorkRoot (Join-Path $WorkRoot 'run') -DataRoot $DataRoot -Executables @{ 'script_f02.exe' = $Exe }
New-TestWad (Join-Path $dir 'f02test.wad') $lump
[IO.File]::WriteAllText((Join-Path $dir 'f02src.txt'), $actorScript, [Text.Encoding]::ASCII)
$out = Join-Path $WorkRoot "$Tag-$Game"
New-Item -ItemType Directory -Force $out | Out-Null
foreach ($name in 'f02state.txt', 'f02frames.txt', 'f02out.bin') { Remove-Item (Join-Path $dir $name) -ErrorAction SilentlyContinue }
Get-ChildItem $out -File | Remove-Item -Force
Get-ChildItem (Join-Path $dir 'DATA\LOGS') -File -ErrorAction SilentlyContinue | Remove-Item -Force

$arguments = "-iwad $Iwad -file f02test.wad -config p8.ini -dontsavedefaults -nomusic -nosound -noblit -devparm " +
  "$warp -skill 3 -autodemo 11 $Tics -statehash f02state.txt -framehash f02frames.txt"
$run = Invoke-ParityGame -Exe (Join-Path $dir 'script_f02.exe') -Arguments $arguments -WorkDir $dir -TimeoutSeconds 600
Write-Output "exe=$Exe exit=$($run.ExitCode) crash=$($run.Crash) secondi=$($run.Seconds)"

foreach ($pair in @(@('f02state.txt', 'state.txt'), @('f02frames.txt', 'frames.txt'), @('f02out.bin', 'f02out.bin'))) {
  Copy-Item (Join-Path $dir $pair[0]) (Join-Path $out $pair[1]) -Force -ErrorAction SilentlyContinue
}
$stdout = Get-ChildItem (Join-Path $dir 'DATA\LOGS') -Filter '*_stdout.txt' -ErrorAction SilentlyContinue | Select-Object -First 1
if ($stdout) {
  Copy-Item $stdout.FullName (Join-Path $out 'stdout.txt') -Force
  Get-Content $stdout.FullName | Where-Object { $_.StartsWith('PS: ') -or $_ -cmatch '^\[[A-Z0-9_]+\](=| -)' } | ForEach-Object { $_.TrimEnd() } |
    Set-Content (Join-Path $out 'script.txt')
}
$lines = @(Get-Content (Join-Path $out 'script.txt') -ErrorAction SilentlyContinue)
Write-Output "righe dello script: $($lines.Count) (in $out)"
# errori di compilazione o di esecuzione degli script: la prova non vale finche' ce ne sono
if ($stdout) { Get-Content $stdout.FullName | Where-Object { $_ -match 'Compiler:|Can not compile|Runtime error|failed' } | Select-Object -First 20 }
exit 0
