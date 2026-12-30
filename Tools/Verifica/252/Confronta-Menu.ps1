<#
  Issue #252: prova dei menu del renderer software (pagine e voci che dipendono dal renderer in m_menu dei quattro giochi).
  Un copione (-autoscript, Tests\Data\Parity\Menu\<Gioco>.script) apre con i tasti le pagine di Options/Display (Detail,
  Video mode, Automap, Appearance, Advanced con Aspect ratio, Camera, Lightmap e Uncapped, 32 bit), cambia ogni voce che
  dipende dal renderer e torna indietro; -framehash scrive l'impronta di ogni fotogramma, anche a menu aperto (i menu
  fermano i tic, non i fotogrammi), e -statehash quella dello stato. Senza finestra (-nowindow). Per Speed (m_menu di
  Doom con i punti di estensione) il copione e' Tests\Data\Parity\Speed\menu.script.

  Usi:
    -RefExe      rilancia anche l'eseguibile di partenza nella stessa cartella e confronta nuovo e vecchio: la prova
                 principale (la stessa cartella toglie la dipendenza dalla lunghezza del percorso)
    -Record      registra i golden da -Exe (solo da un eseguibile di partenza): <Gioco>.f<modo>.gz e .s<modo>.gz
    (predefinito) rilancia -Exe e confronta con i golden (valgono nella cartella di lavoro con cui sono stati
                 registrati se un pixel dipende dalla memoria: PARITA_MOTORE.md)
    -Noise       rilancia due volte -Exe e li confronta (rumore zero)
    -Keep        lascia le foto del copione (<Gioco>\menu.script.<n>.bmp; contengono immagini dei WAD: mai nel repository)
    -ExtraIni    righe chiave=valore in piu' solo per -Exe: prova che il confronto vede una differenza

  Uso:
    powershell -NoProfile -File Tools\Verifica\252\Confronta-Menu.ps1 [-Game Doom,Strife] [-Modes 8] [-Exe 'Doom=percorso']
      [-RefExe 'Doom=percorso;Hexen=percorso'] [-Record] [-Noise] [-WorkRoot <cartella>] [-DataRoot <bin con i WAD>]
  Esce con 0 se tutto e' uguale. DD_PARITY_TIMEOUT: secondi per esecuzione (600).
#>
param(
  [string[]]$Game = @(),
  [int[]]$Modes = @(8, 32),
  [string]$WorkRoot = '',
  [string]$DataRoot = '',
  [object]$Exe = @{},
  [object]$RefExe = @{},
  [string[]]$ExtraIni = @(),
  [switch]$Record,
  [switch]$Noise,
  [switch]$Keep
)
. (Join-Path $PSScriptRoot '..\185\Parity-Common.ps1')
$Exe = ConvertTo-ParityMap $Exe
$RefExe = ConvertTo-ParityMap $RefExe
$Game = @($Game | ForEach-Object { $_ -split ',' } | Where-Object { $_ -ne '' })
$root = Get-ParityRoot
$games = Get-ParityGames
$tool = Get-ParityTool
if ($WorkRoot -eq '') { $WorkRoot = Join-Path $root 'bin\Menu252' }
$goldenDir = Join-Path $root 'Tests\Data\Parity\Menu'
$setup = [ordered]@{
  Doom    = '-iwad DOOM1.WAD -warp 1 1 -skill 3'
  Heretic = '-iwad HERETIC1.WAD -warp 1 1 -skill 3'
  Hexen   = '-iwad HEXEN.WAD -warp 1 -skill 3 -class 0'
  Strife  = '-iwad STRIFE0.WAD -warp 32 -skill 3'
  Speed   = '-warp 1 1'
}
$timeout = 600
if ($env:DD_PARITY_TIMEOUT) { $timeout = [int]$env:DD_PARITY_TIMEOUT }
$different = 0
$equal = 0

# Una esecuzione del copione: stessa riga di comando per ogni eseguibile; i salvataggi della volta prima si tolgono
# (le pagine di carica e salva ne mostrano i nomi)
function Invoke-MenuRun {
  param([string]$Dir, [string]$ExeName, [string]$GameName, [int]$Mode, [string]$Prefix)
  Get-ChildItem $Dir -Recurse -File | Where-Object { $_.Name -match 'sav\d\.\w+' -or $_.Name -like 'menu.script.*' } |
    Remove-Item -Force
  foreach ($name in @($games[$GameName].Volatile | Where-Object { $_ })) {
    Get-ChildItem $Dir -Recurse -File -Filter $name | Remove-Item -Force
  }
  Remove-Item (Join-Path $Dir 'ps.txt'), (Join-Path $Dir 'pf.txt'), "$Prefix.s.txt", "$Prefix.f.txt" -ErrorAction SilentlyContinue
  $config = "p$Mode.ini"
  if ($Prefix.EndsWith('new') -and $ExtraIni.Count -gt 0) { $config = "x$Mode.ini" }
  $arguments = "-nowindow $($setup[$GameName]) -config $config -dontsavedefaults -nomusic -nosound -noblit " +
    '-autoscript menu.script -statehash ps.txt -framehash pf.txt'
  $run = Invoke-ParityGame -Exe (Join-Path $Dir $ExeName) -Arguments $arguments -WorkDir $Dir -TimeoutSeconds $timeout
  if (Test-Path (Join-Path $Dir 'ps.txt')) { Move-Item (Join-Path $Dir 'ps.txt') "$Prefix.s.txt" -Force }
  if (Test-Path (Join-Path $Dir 'pf.txt')) { Move-Item (Join-Path $Dir 'pf.txt') "$Prefix.f.txt" -Force }
  # a fine copione il gioco esce da solo: ancora vivo allo scadere del tempo o copione non finito = esecuzione fallita
  $log = Join-Path $Dir 'menu.script.log'
  $done = (Test-Path $log) -and ((Get-Content $log -Raw) -match 'script complete')
  $ok = -not $run.Alive -and -not $run.Crash -and $done -and (Test-Path "$Prefix.s.txt") -and (Test-Path "$Prefix.f.txt")
  if (-not $ok) { Write-Host "$GameName modo $Mode $ExeName : ESECUZIONE FALLITA, copione finito $done ($($run.Text))" }
  if (-not $Keep) { Get-ChildItem $Dir -File -Filter 'menu.script.*.bmp' | Remove-Item -Force }
  $ok
}

foreach ($gameName in $setup.Keys) {
  if ($Game.Count -gt 0 -and $Game -notcontains $gameName) { continue }
  $source = $Exe[$gameName]
  if (-not $source) { $source = Join-Path (Get-ParityBin $games[$gameName].Folder) $games[$gameName].Exe }
  $exeName = 'menu_' + $games[$gameName].Exe
  $refName = 'menr_' + $games[$gameName].Exe
  $executables = @{ $exeName = $source }
  if ($RefExe[$gameName]) { $executables[$refName] = $RefExe[$gameName] }
  $dir = Initialize-ParityRunDir -Game $gameName -WorkRoot $WorkRoot -DataRoot $DataRoot -Executables $executables -ExtraIni $ExtraIni
  foreach ($mode in 8, 32) { Copy-Item (Join-Path $dir "p$mode.ini") (Join-Path $dir "x$mode.ini") -Force }
  if ($ExtraIni.Count -gt 0) { [void](Initialize-ParityRunDir -Game $gameName -WorkRoot $WorkRoot -DataRoot $DataRoot) }
  $script = Join-Path $goldenDir "$gameName.script"
  if ($gameName -eq 'Speed') { $script = Join-Path $root 'Tests\Data\Parity\Speed\menu.script' }
  Copy-Item $script (Join-Path $dir 'menu.script') -Force
  foreach ($mode in $Modes) {
    $label = '{0,-8} menu modo {1,2}' -f $gameName, $mode
    $new = Join-Path $dir "$mode.new"
    if (-not (Invoke-MenuRun $dir $exeName $gameName $mode $new)) { $different++; continue }
    $frames = Get-ParityLineCount $tool "$new.f.txt"
    $goldenState = Join-Path $goldenDir "$gameName.s$mode.gz"
    $goldenFrame = Join-Path $goldenDir "$gameName.f$mode.gz"
    if ($Record) {
      & $tool pack "$new.s.txt" $goldenState | Out-Null
      & $tool pack "$new.f.txt" $goldenFrame | Out-Null
      Write-Output "$label : REGISTRATO ($frames righe di fotogrammi)"
      continue
    }
    $refState = $goldenState
    $refFrame = $goldenFrame
    if ($Noise -or $RefExe[$gameName]) {
      $second = $exeName
      if (-not $Noise) { $second = $refName }
      $ref = Join-Path $dir "$mode.ref"
      if (-not (Invoke-MenuRun $dir $second $gameName $mode $ref)) { $different++; continue }
      $refState = "$ref.s.txt"
      $refFrame = "$ref.f.txt"
    }
    elseif (-not (Test-Path $goldenFrame)) { Write-Output "$label : NESSUN GOLDEN (usare -RefExe)"; $different++; continue }
    $problem = $false
    $result = (& $tool compare $refState "$new.s.txt") | Out-String
    if ($result -notmatch 'EQUAL') { $problem = $true; Write-Output "$label : STATO $($result.Trim())" }
    $result = (& $tool compare $refFrame "$new.f.txt") | Out-String
    if ($result -notmatch 'EQUAL') { $problem = $true; Write-Output "$label : FOTOGRAMMA $($result.Trim())" }
    if ($problem) { $different++ } else { $equal++; Write-Output "$label : UGUALE ($frames righe di fotogrammi)" }
  }
}
Write-Output "Confronti uguali: $equal, diversi o falliti: $different"
if ($different -gt 0) { exit 1 }
exit 0
