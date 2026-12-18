<#
  Issue #272, fette 2 e 3 (docs\TABELLE_INFO.md): prova delle tabelle incorporate dei quattro giochi: sprite, stati,
  cose (con mbf21bits), suoni (S_sfx), musiche (S_music) e giro nome -> gestore -> nome delle azioni.
  Un riferimento senza le sezioni SOUNDS e MUSIC (scritto da un eseguibile della fetta 2) non vale: e' un errore.

  - senza -Registra: per ogni gioco lancia l'eseguibile con -checktables sul riferimento
    Tests\Data\InfoTables\<Gioco>.ddtables (il motore confronta campo per campo le sue tabelle e finisce con un
    errore fatale che dice la prima differenza) e con -exporttables su un file nuovo, poi confronta i due testi byte
    per byte (prova che la scrittura e' ripetibile); esce con il numero di giochi che non passano.
  - con -Registra: scrive il riferimento con l'eseguibile indicato (solo con un eseguibile del codice di partenza,
    prima di cambiare le tabelle).

  Il comando del motore e' inerte se le opzioni non ci sono; le opzioni vanno usate senza -deh, patch o -nothinkers
  (le tabelle sono quelle incorporate, lette al primo avvio di Info_Init).

  Uso:
    powershell -NoProfile -File Tools\Verifica\272\Confronta-Tabelle.ps1 [-Game Doom,Heretic] [-Registra]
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
$referenceDir = Join-Path $root 'Tests\Data\InfoTables'
New-Item -ItemType Directory -Force $referenceDir | Out-Null
$bad = 0

foreach ($gameName in $games.Keys) {
  if ($games[$gameName].OptIn -and ($Game -notcontains $gameName)) { continue }
  if ($Game.Count -gt 0 -and ($Game -notcontains $gameName)) { continue }
  $source = $Exe[$gameName]
  if (-not $source) { $source = Join-Path (Get-ParityBin $games[$gameName].Folder) $games[$gameName].Exe }
  $exeName = 'tables_' + $games[$gameName].Exe
  $dir = Initialize-ParityRunDir -Game $gameName -WorkRoot $WorkRoot -DataRoot $DataRoot -Executables @{ $exeName = $source }
  $reference = Join-Path $referenceDir ($gameName + '.ddtables')
  $common = '-config p8.ini -dontsavedefaults -nomusic -nosound -noblit'
  $fresh = Join-Path $dir 'tn.ddtables'
  Remove-Item $fresh -ErrorAction SilentlyContinue

  $run = Invoke-ParityGame -Exe (Join-Path $dir $exeName) -Arguments "$common -exporttables tn.ddtables" -WorkDir $dir -TimeoutSeconds 120
  if ((-not (Test-Path $fresh)) -or $run.Crash -or ($run.ExitCode -ne '0')) {
    Write-Output ("{0,-8} SCRITTURA FALLITA (uscita {1}): {2}" -f $gameName, $run.ExitCode, $run.Text)
    $bad++
    continue
  }
  if ($Registra) {
    Copy-Item $fresh $reference -Force
    Write-Output ("{0,-8} registrato {1} ({2} byte)" -f $gameName, $reference, (Get-Item $reference).Length)
    continue
  }
  $sections = @(Get-Content $reference -ErrorAction SilentlyContinue | Where-Object { $_ -match '^(SOUNDS|MUSIC)\t' })
  if ((Test-Path $reference) -and ($sections.Count -ne 2)) {
    Write-Output ("{0,-8} riferimento senza le sezioni SOUNDS e MUSIC (fetta 2): {1}; rifarlo con -Registra" -f $gameName, $reference)
    $bad++
    continue
  }
  if (-not (Test-Path $reference)) {
    Write-Output ("{0,-8} riferimento mancante: {1} (-Registra con l'eseguibile di partenza)" -f $gameName, $reference)
    $bad++
    continue
  }
  $same = (Get-FileHash $fresh).Hash -eq (Get-FileHash $reference).Hash
  Copy-Item $reference (Join-Path $dir 'tg.ddtables') -Force
  $check = Invoke-ParityGame -Exe (Join-Path $dir $exeName) -Arguments "$common -checktables tg.ddtables" -WorkDir $dir -TimeoutSeconds 120
  $checked = (-not $check.Crash) -and ($check.ExitCode -eq '0')
  if ($same -and $checked) {
    Write-Output ("{0,-8} UGUALI (scrittura identica al riferimento, confronto del motore senza differenze)" -f $gameName)
  }
  else {
    $bad++
    Write-Output ("{0,-8} DIVERSE: scrittura identica={1}, confronto del motore ok={2} (uscita {3}); vedere DATA\LOGS\*_stderr.txt in {4}" -f $gameName, $same, $checked, $check.ExitCode, $dir)
  }
}
Write-Output ("giochi che non passano: {0}" -f $bad)
exit $bad
