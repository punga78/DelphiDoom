# TEMPORARY HARNESS (issue #177): runs <Game>_GL_OLD.exe twice and <Game>_GL_NEW.exe once (Compila.ps1) on a
# list of maps and compares the GL calls they recorded (glrecord_<MAP>.txt):
#   old against old  = the noise: it has to be identical, otherwise the comparison with the new one means nothing
#   old against new  = the result
#
#   .\Tools\Verifica\opengl\Confronta.ps1 -Game GLDoom|GLHeretic|GLHexen|GLStrife [-BinDir <cartella>]
#                                          [-Tics 70] [-StartTic 35] [-Seconds 120] [-SkipNoise]
#
# Copies the executables into bin\<Gioco>, runs them one at a time with Tools\Esegui-gioco.ps1 -StopWhenExited
# (the game ends with Halt(0) after the last recorded tic), prints UGUALE or DIVERSO for each comparison with
# the first lines that differ, and removes the copied executables and the files it made.
# Files of the runs stay in <this tree>\harness_out\glrecord\<Game>\ for a closer look.
param(
  [Parameter(Mandatory = $true)][ValidateSet('GLDoom', 'GLHeretic', 'GLHexen', 'GLStrife')][string]$Game,
  [string]$BinDir = '',
  [int]$Tics = 70,
  [int]$StartTic = 35,
  [int]$Seconds = 120,
  [int]$ShowLines = 8,
  [switch]$SkipNoise,
  [switch]$StrictOverlay,
  # other runs than the default ones of the game, e.g. -Scenario "-iwad DOOM1.WAD -timedemo demo1" (with -WithMonsters)
  [string[]]$Scenario = @(),
  # more arguments for every run, e.g. -More "-glautomap" (the automap open: textured, grid, one mark)
  [string]$More = "",
  [switch]$WithMonsters,
  # the PK3 of Tests\Data\ModelsGl (Make-ModelPk3.ps1) of the game: every state of the game is the MD2 cube, so the
  # draw of the models (gld_DrawModels) is in the flow. Adds -devparm (external files are refused by the shareware
  # versions otherwise) and, if -Seconds is not given, 300 seconds (the MODELDEF has up to 2845 states)
  [switch]$Models,
  # the PK3 of Tests\Data\LightsGl (Make-LightPk3.ps1) of the game: a GLDEFS that gives a dynamic light (point, flicker,
  # pulse) to three sprites out of four, so the lights (gld_SortDlights, gld_DrawDLights) are in the flow. Adds -devparm
  [switch]$Lights,
  # the PK3 of Tests\Data\VoxelsGl (Make-VoxelPk3.ps1) of the game: every state of the game is a voxel (VOXELDEF), so the
  # draw of the voxels (gld_DrawVoxels) is in the flow. Adds -devparm. -Variant p: the Doom pack with spin and angle offset.
  # Can be given with -Lights (the lightmap of the voxels, gld_CalculateLightmapSTD, needs both)
  [switch]$Voxels,
  [string]$VoxelVariant = '',
  # a folder without a dot in the path where the PK3 of the voxels is copied: the engine takes the extension of -file from the first
  # dot of the path, so a tree under a folder like .claude\worktrees is refused as an invalid WAD
  [string]$PackDir = '',
  # a recorded demo (Tests\Data\Parity\<Game>\*.lmp, made by Registra-Demo.ps1) played with -timedemo instead of the default
  # run: the monsters and items of the level come into view, the default run of Strife shows none (issue #249). The file is
  # copied into the data folder with a short name (-timedemo takes a lump name, 8 characters at most) and deleted at the end;
  # the IWAD is the one of the default run. Use it with -StartTic and -Tics after the first tics (-Seconds: about 1 s per 5 tics)
  [string]$Demo = ''
)
$ErrorActionPreference = 'Stop'
$here = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$common = 'C:\Progetti\DelphiDoom'
$runner = Join-Path $common 'Tools\Esegui-gioco.ps1'
if (-not (Test-Path $runner)) { $runner = Join-Path $here 'Tools\Esegui-gioco.ps1' }
$folder = $Game.Substring(2)
if ($BinDir -eq '') { $BinDir = Join-Path $common "bin\$folder" }
if (-not (Test-Path $BinDir)) { throw "Cartella non trovata: $BinDir" }
$exeName = "${Game}32"

switch ($Game) {
  'GLDoom'    { $runs = @('-iwad FREEDOOM2.WAD -warp 1', '-iwad DOOM1.WAD -warp 1 1') }
  'GLHeretic' { $runs = @('-iwad HERETIC1.WAD -warp 1 1') }
  'GLHexen'   { $runs = @('-iwad HEXEN.WAD -warp 1') }
  'GLStrife'  { $runs = @('-iwad STRIFE0.WAD -warp 2') }
}
# fixed state: no monsters, no sound, no interpolation, no mouse (the view would follow the cursor), a window;\r\n# the program clock is a virtual one (HarnessGl_Clock): one tic per frame, so the speed of the machine does not matter
if ($Scenario.Count -gt 0) { $runs = $Scenario }
$demoCopy = ''
if ($Demo -ne '') {
  if (-not (Test-Path $Demo)) { throw "Demo non trovata: $Demo" }
  if ($runs[0] -notmatch '-iwad\s+(\S+)') { throw "Nessun -iwad nella prova predefinita: $($runs[0])" }
  $demoCopy = Join-Path $BinDir 'zldemo.lmp'
  Copy-Item $Demo $demoCopy -Force
  $runs = @("-iwad $($Matches[1]) -timedemo zldemo")
}
if ($Models) {
  $letter = @{ GLDoom = 'd'; GLHeretic = 'h'; GLHexen = 'x'; GLStrife = 's' }[$Game]
  $modelPack = Join-Path $here "Tests\Data\ModelsGl\zmdl_$letter.pk3"
  if (-not (Test-Path $modelPack)) { throw "Pacchetto dei modelli non trovato: $modelPack (Make-ModelPk3.ps1)" }
  $More = "$More -devparm -file $modelPack"
  if (-not $PSBoundParameters.ContainsKey('Seconds')) { $Seconds = 300 }
}
if ($Voxels) {
  $letter = @{ GLDoom = 'd'; GLHeretic = 'h'; GLHexen = 'x'; GLStrife = 's' }[$Game]
  if ($VoxelVariant -ne '') { $letter = $VoxelVariant }
  $voxelPack = Join-Path $here "Tests\Data\VoxelsGl\zvox_$letter.pk3"
  if (-not (Test-Path $voxelPack)) { throw "Pacchetto dei voxel non trovato: $voxelPack (Make-VoxelPk3.ps1)" }
  if ($PackDir -ne '') {
    New-Item -ItemType Directory -Force $PackDir | Out-Null
    Copy-Item $voxelPack $PackDir -Force
    $voxelPack = Join-Path $PackDir (Split-Path -Leaf $voxelPack)
  }
  $More = "$More -devparm -file $voxelPack"
  if (-not $PSBoundParameters.ContainsKey('Seconds')) { $Seconds = 300 }
}
if ($Lights) {
  $letter = @{ GLDoom = 'd'; GLHeretic = 'h'; GLHexen = 'x'; GLStrife = 's' }[$Game]
  $lightPack = Join-Path $here "Tests\Data\LightsGl\zlgt_$letter.pk3"
  if (-not (Test-Path $lightPack)) { throw "Pacchetto delle luci non trovato: $lightPack (Make-LightPk3.ps1)" }
  # the lights are drawn only with uselightboost=1 (0 in the .ini of the games): a copy of the .ini of the game with it
  # on, and gl_drawshadows=1 (the sprites without a light get the shadow, the other kind of item of the same buffer)
  $iniSource = Join-Path $BinDir "${folder}32.ini"
  if (-not (Test-Path $iniSource)) { throw "File .ini non trovato: $iniSource" }
  New-Item -ItemType Directory -Force (Join-Path $here 'harness_out') | Out-Null
  $lightIni = Join-Path $here "harness_out\lights_$Game.ini"
  $iniText = [System.IO.File]::ReadAllText($iniSource)
  $iniText = $iniText -replace '(?m)^uselightboost=\d', 'uselightboost=1' -replace '(?m)^gl_drawshadows=\d', 'gl_drawshadows=1'
  [System.IO.File]::WriteAllText($lightIni, $iniText)
  # with -Voxels too, the two packs are the arguments of one -file
  if ($Voxels) { $More = "$More $lightPack -config $lightIni" } else { $More = "$More -devparm -file $lightPack -config $lightIni" }
}
$monsters = if ($WithMonsters) { "" } else { "-nomonsters " }
$extra = "$More ${monsters}-nomusic -nosound -nointerpolate -nomouse -nojoystick -windowed -glrecord $Tics -glrecordstart $StartTic"

function Clear-Files {
  Get-ChildItem $BinDir -Filter 'glrecord_*.txt' -ErrorAction SilentlyContinue | Remove-Item -Force
}

function Invoke-One([string]$Label, [string]$Version, [string]$Arguments, [string]$Dest) {
  $exe = Join-Path $here "harness_out\${Game}_GL_$($Version.ToUpper()).exe"
  if (-not (Test-Path $exe)) { throw "Eseguibile non trovato: $exe (Compila.ps1)" }
  $copy = Join-Path $BinDir "${exeName}_G$($Version.ToUpper()).exe"
  Copy-Item $exe $copy -Force
  Clear-Files
  try {
    Write-Host "--- $Label : $Arguments"
    & powershell -NoProfile -File $runner -Exe $copy -Arguments "$Arguments $extra" -WorkDir $BinDir -Seconds $Seconds -StopWhenExited
  }
  finally {
    Remove-Item $copy -Force -ErrorAction SilentlyContinue
  }
  New-Item -ItemType Directory -Force $Dest | Out-Null
  Get-ChildItem $BinDir -Filter 'glrecord_*.txt' -ErrorAction SilentlyContinue | Move-Item -Destination $Dest -Force
}

# Compares two files; writes UGUALE/DIVERSO and the first differences. Returns $true if they are the same.
# The 2D overlay of the engine (screen32: HUD, status bar, console) is uploaded as a 1024x1024 BGRA texture at every
# frame; its PIXELS are made by the software drawing of the engine and are not stable between two runs of the same
# executable (they change with the heap or the HUD timers, nothing in the GL calls changes). Unless -StrictOverlay, the
# hash of that upload and the sum of the frame that contains it are not compared (the calls are, all of them).
function Read-Normalized([string]$Path) {
  $lines = [System.IO.File]::ReadAllLines($Path)
  if ($StrictOverlay) { return $lines }
  $prefix = 'glTexImage2D($0DE1,0,4,1024,1024,0,$80E1,$1401,h:'
  for ($i = 0; $i -lt $lines.Length; $i++) {
    $l = $lines[$i]
    if ($l.StartsWith($prefix)) { $lines[$i] = $prefix + '*' }
    elseif ($l.StartsWith('FRAME ')) { $lines[$i] = $l -replace ' sum=[0-9a-f]+$', '' }
  }
  return $lines
}

function Compare-Records([string]$Title, [string]$A, [string]$B, [string]$NameA, [string]$NameB) {
  $linesA = Read-Normalized $A
  $linesB = Read-Normalized $B
  if ([System.Linq.Enumerable]::SequenceEqual([string[]]$linesA, [string[]]$linesB)) {
    Write-Host "$Title : UGUALE ($($linesA.Count) righe)"
    return $true
  }
  Write-Host "$Title : DIVERSO ($NameA $($linesA.Count) righe, $NameB $($linesB.Count))"
  $limit = [Math]::Min($linesA.Count, $linesB.Count)
  $first = -1
  for ($i = 0; $i -lt $limit; $i++) { if ($linesA[$i] -cne $linesB[$i]) { $first = $i; break } }
  if ($first -lt 0) { $first = $limit }
  # the frame the first difference is in (its label is in the FRAME line that closes it)
  $label = '?'
  for ($i = $first; $i -lt $linesA.Count; $i++) { if ($linesA[$i].StartsWith('FRAME ')) { $label = $linesA[$i]; break } }
  Write-Host "    prima differenza alla riga $($first + 1), nel fotogramma chiuso da: $label"
  for ($k = 0; $k -lt $ShowLines; $k++) {
    $ia = $first + $k
    $va = if ($ia -lt $linesA.Count) { $linesA[$ia] } else { '<fine>' }
    $vb = if ($ia -lt $linesB.Count) { $linesB[$ia] } else { '<fine>' }
    if ($va -cne $vb) { Write-Host "    $NameA : $va"; Write-Host "    $NameB : $vb" }
  }
  # which frames differ (compare the FRAME lines in order)
  $framesA = @($linesA | Where-Object { $_.StartsWith('FRAME ') })
  $framesB = @($linesB | Where-Object { $_.StartsWith('FRAME ') })
  $differing = 0
  $count = [Math]::Min($framesA.Count, $framesB.Count)
  for ($i = 0; $i -lt $count; $i++) { if ($framesA[$i] -cne $framesB[$i]) { $differing++ } }
  Write-Host "    fotogrammi: $NameA $($framesA.Count), $NameB $($framesB.Count), con somma diversa: $differing"
  return $false
}

# The dynamic lights (gld_DrawDLights) are discs: glBegin(GL_TRIANGLE_FAN) ($0006) and a colour; the shadows of the
# sprites (gld_GetDynamicShadow) are the discs whose red and blue are 0
function Get-LightCounts([string]$Path) {
  $lines = [System.IO.File]::ReadAllLines($Path)
  $discs = 0; $shadows = 0; $lists = 0
  for ($i = 0; $i -lt $lines.Length - 1; $i++) {
    if ($lines[$i] -ceq 'glBegin($0006)') {
      $discs++
      if ($lines[$i + 1] -match '^glColor4f\(#00000000,#[0-9A-F]+,#00000000,') { $shadows++ }
    }
  }
  return "    dischi (glBegin GL_TRIANGLE_FAN): $discs, ombre $shadows, luci $($discs - $shadows)"
}

$work = Join-Path $here "harness_out\glrecord\$Game"
Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
$different = 0
$noisy = 0
$index = 0
try {
  foreach ($arguments in $runs) {
    $index++
    $old1 = Join-Path $work "run${index}_old1"
    $old2 = Join-Path $work "run${index}_old2"
    $new = Join-Path $work "run${index}_new"
    Invoke-One 'vecchio (1)' 'Old' $arguments $old1
    if (-not $SkipNoise) { Invoke-One 'vecchio (2, rumore)' 'Old' $arguments $old2 }
    Invoke-One 'nuovo' 'New' $arguments $new

    $names = @(Get-ChildItem $old1, $new -Filter 'glrecord_*.txt' -ErrorAction SilentlyContinue | ForEach-Object { $_.Name } | Sort-Object -Unique)
    if ($names.Count -eq 0) { Write-Host "[$Game] $arguments : NESSUN FILE (il gioco non e arrivato a registrare? vedi bin\<Gioco>\DATA\LOGS)"; $different++; continue }
    foreach ($name in $names) {
      $a = Join-Path $old1 $name
      $b = Join-Path $new $name
      if (-not (Test-Path $a) -or -not (Test-Path $b)) {
        Write-Host "[$Game] $arguments $name : DIVERSO (file presente solo in uno dei due)"
        $different++
        continue
      }
      if (-not $SkipNoise) {
        $c = Join-Path $old2 $name
        if (Test-Path $c) {
          if (-not (Compare-Records "[$Game] $arguments $name RUMORE (vecchio contro vecchio)" $a $c 'vecchio1' 'vecchio2')) {
            $noisy++
            Write-Host "    ATTENZIONE: due esecuzioni dello stesso eseguibile non danno lo stesso flusso: il confronto col nuovo non e' conclusivo"
          }
        }
      }
      if (-not (Compare-Records "[$Game] $arguments $name RISULTATO (vecchio contro nuovo)" $a $b 'vecchio' 'nuovo')) { $different++ }
      Write-Host (Get-LightCounts $b)
    }
  }
}
finally {
  if ($demoCopy -ne '') { Remove-Item $demoCopy -Force -ErrorAction SilentlyContinue }
  Clear-Files
  Get-ChildItem $BinDir -Filter "${exeName}_G*.exe" -ErrorAction SilentlyContinue | Remove-Item -Force
}
if ($noisy -gt 0) { Write-Host "== $Game : RUMORE in $noisy confronti vecchio-vecchio" }
if ($different -eq 0) { Write-Host "== $Game : UGUALE in tutte le prove" } else { Write-Host "== $Game : DIVERSO in $different confronti" }
