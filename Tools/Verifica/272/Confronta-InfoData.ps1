<#
  Issue #272, fetta 4 (docs\TABELLE_INFO.md): prova delle tabelle generate dei quattro giochi.

  Per ogni gioco lancia l'eseguibile con
    -exportbuiltin  b.ddtables    le tabelle compilate nel programma (DO_states, DO_mobjinfo, DO_sprnames, S_sfx, S_music)
    -exportgenerated g.ddtables   le costanti dell'unit generata (DG_states, DG_mobjinfo, ...)
  e confronta i due file byte per byte, poi confronta il primo con la sorgente dei dati
  IdTech1\<Gioco>\<Gioco>.ddtables (da cui GeneraInfoData ha scritto l'unit). Esce con il numero di giochi che non passano.

  - con -Registra: scrive la sorgente dei dati IdTech1\<Gioco>\<Gioco>.ddtables con -exportbuiltin (solo con un
    eseguibile del codice di partenza, cioe' con le tabelle scritte a mano: e' il punto in cui il file di dati nasce).

  Dalla fetta 5 info.pas copia le costanti generate: -exportbuiltin scrive gli stati, le cose e gli sprite di
  DG_states/DG_mobjinfo/DG_sprnames (per questi il confronto con -exportgenerated e' uguale per costruzione) e i suoni
  e le musiche di S_sfx/S_music (dalla fetta 7 copiati anch'essi da DG_sfx/DG_music all'inizializzazione di info). La
  prova che conta e' "compilate = sorgente dei dati": la sorgente fu scritta dalle tabelle a mano (stati e cose prima
  della fetta 5; suoni, musiche e sezioni NAMES con i nomi degli enum prima del cambio di sounddata della fetta 7,
  provata uguale alla precedente a meno delle sezioni NAMES). Dalla fetta 7 nessun eseguibile ha piu' le tabelle a
  mano: -Registra riscrive il file di dati da se stesso e serve solo ad aggiungergli cio' che il motore scrive di
  nuovo; il file nuovo va provato uguale al vecchio a meno delle parti nuove (come si e' fatto per NAMES). Entrambe le opzioni
  scrivono anche le sezioni NAMES (i nomi degli enum dal motore, che GeneraInfoData trasforma nei controlli di
  compilazione dell'ordine degli enum).

  Uso:
    powershell -NoProfile -File Tools\Verifica\272\Confronta-InfoData.ps1 [-Game Doom,Heretic] [-Registra]
      [-Exe @{ Doom = 'percorso\Doom32.exe' }] [-WorkRoot <cartella>] [-DataRoot <bin con i WAD>]
#>
param(
  [string[]]$Game = @(),
  [switch]$Registra,
  [string]$WorkRoot = 'C:\ddparity',
  [string]$DataRoot = '',
  [object]$Exe = @{}
)
. (Join-Path $PSScriptRoot '..\185\Parity-Common.ps1')
$Exe = ConvertTo-ParityMap $Exe
$Game = @($Game | ForEach-Object { $_ -split ',' } | Where-Object { $_ -ne '' })
$root = Get-ParityRoot
$games = Get-ParityGames
$bad = 0

foreach ($gameName in $games.Keys) {
  if ($games[$gameName].OptIn -and ($Game -notcontains $gameName)) { continue }
  if ($Game.Count -gt 0 -and ($Game -notcontains $gameName)) { continue }
  $source = $Exe[$gameName]
  if (-not $source) { $source = Join-Path (Get-ParityBin $games[$gameName].Folder) $games[$gameName].Exe }
  $exeName = 'idata_' + $games[$gameName].Exe
  $dir = Initialize-ParityRunDir -Game $gameName -WorkRoot $WorkRoot -DataRoot $DataRoot -Executables @{ $exeName = $source }
  $dataFile = Join-Path $root ('IdTech1\' + $gameName + '\' + $gameName + '.ddtables')
  $common = '-config p8.ini -dontsavedefaults -nomusic -nosound -noblit'
  $builtIn = Join-Path $dir 'idb.ddtables'
  $generated = Join-Path $dir 'idg.ddtables'
  Remove-Item $builtIn, $generated -ErrorAction SilentlyContinue

  $run = Invoke-ParityGame -Exe (Join-Path $dir $exeName) -Arguments "$common -exportbuiltin idb.ddtables -exportgenerated idg.ddtables" -WorkDir $dir -TimeoutSeconds 120
  if ((-not (Test-Path $builtIn)) -or (-not (Test-Path $generated)) -or $run.Crash -or ($run.ExitCode -ne '0')) {
    Write-Output ("{0,-8} SCRITTURA FALLITA (uscita {1}): {2}" -f $gameName, $run.ExitCode, $run.Text)
    $bad++
    continue
  }
  if ($Registra) {
    Copy-Item $builtIn $dataFile -Force
    Write-Output ("{0,-8} registrata la sorgente dei dati {1} ({2} byte)" -f $gameName, $dataFile, (Get-Item $dataFile).Length)
    continue
  }
  $sameGenerated = (Get-FileHash $builtIn).Hash -eq (Get-FileHash $generated).Hash
  $sameSource = (Test-Path $dataFile) -and ((Get-FileHash $builtIn).Hash -eq (Get-FileHash $dataFile).Hash)
  if ($sameGenerated -and $sameSource) {
    Write-Output ("{0,-8} UGUALI (costanti generate = tabelle compilate = sorgente dei dati, {1} byte)" -f $gameName, (Get-Item $builtIn).Length)
  }
  else {
    $bad++
    Write-Output ("{0,-8} DIVERSE: generate uguali alle compilate={1}, compilate uguali alla sorgente dei dati={2}; file in {3}" -f $gameName, $sameGenerated, $sameSource, $dir)
  }
}
Write-Output ("giochi che non passano: {0}" -f $bad)
exit $bad
