<#
  Issue #276: quanto costa togliere l'assembler (tolto il 2026-12-30 dopo la misura). Confronta a coppie (Tools\Misura-Coppie.ps1, -timedemo, ordine
  invertito a ogni coppia) l'eseguibile con l'asm e quello compilato in Pascal, sui quattro giochi e nei modi a
  8 e 32 bit, e scrive per ognuno il rallentamento in % (mediane e minimi dei tic reali; positivo = la variante e' piu'
  lenta). Serve per qualunque coppia di eseguibili (anche vecchio contro nuovo, issue #266): le etichette si cambiano
  con -EtichettaRiferimento e -EtichettaVariante.

  NON rifiuta la misura rumorosa: la ETICHETTA ("rumorosa: <motivo>", con i motivi di Misura-Coppie: dispersione del
  riferimento oltre -MaxDispersione, altri processi pesanti, CPU occupata) e la riporta comunque; "fallita" se un
  gioco non e' partito o non ha finito la demo.

  Demo (una per gioco, scelte perche' ogni variante le finisce): Doom demo1 di DOOM1.WAD; Heretic, Hexen e Strife una
  demo registrata del corpus di parita' (Tests\Data\Parity\<Gioco>\*.lmp, 3000 tic; Hexen shareware con -devparm).

  Uso (sull'ospite, di solito da Esegui-Misure.ps1 del pacchetto):
    powershell -NoProfile -ExecutionPolicy Bypass -File Tools\Verifica\276\Misura-Assembler.ps1
      -Riferimento <cartella con Doom\Doom32.exe, Heretic\Heretic32.exe...> -Variante <cartella come sopra>
      -DataRoot <bin con Doom\DOOM1.WAD...> [-WorkRoot <cartella>] [-Coppie 5] [-Giochi Doom,Heretic,Hexen,Strife]
      [-Modi 8,32] [-MaxDispersione 3] [-Uscita <file .txt>] [-EtichettaRiferimento asm] [-EtichettaVariante pascal]
      [-ArgomentiVariante '-renderparallel 4'] [-ExtraIni 'soft_screenwidth=1920;soft_screenheight=1080']
  -ArgomentiVariante (issue #269): argomenti in piu' solo per la variante, per misurare lo stesso eseguibile con e senza
  un'opzione (Riferimento e Variante possono essere la stessa cartella).
  Esce con 0 se tutte le misure sono state fatte (anche rumorose), 1 se almeno una e' fallita.
#>
param(
  [Parameter(Mandatory = $true)][string]$Riferimento,
  [Parameter(Mandatory = $true)][string]$Variante,
  [Parameter(Mandatory = $true)][string]$DataRoot,
  [string]$WorkRoot = '',
  [int]$Coppie = 5,
  [string[]]$Giochi = @('Doom', 'Heretic', 'Hexen', 'Strife'),
  [string[]]$Modi = @('8', '32'),
  [double]$MaxDispersione = 3,
  [string]$Uscita = '',
  [string]$EtichettaRiferimento = 'asm',
  [string]$EtichettaVariante = 'pascal',
  [string]$ArgomentiVariante = '',
  [string]$ExtraIni = ''
)
$ErrorActionPreference = 'Stop'
# Convert-Path: su una cartella di rete Resolve-Path da' il percorso col prefisso del provider
$root = Convert-Path (Join-Path $PSScriptRoot '..\..\..')
$coppieScript = Join-Path $root 'Tools\Misura-Coppie.ps1'
if ($WorkRoot -eq '') { $WorkRoot = Join-Path $root 'lavoro' }
# powershell -File passa "a,b" come una stringa sola
$Giochi = @($Giochi | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$Modi = @($Modi | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })

$demo = @{
  Doom    = @{ Exe = 'Doom32.exe';    Iwad = 'DOOM1.WAD';    Demo = 'demo1'; Lmp = '';            Extra = '' }
  Heretic = @{ Exe = 'Heretic32.exe'; Iwad = 'HERETIC1.WAD'; Demo = 'pdmisura'; Lmp = 'a_h_e1m1'; Extra = '' }
  Hexen   = @{ Exe = 'Hexen32.exe';   Iwad = 'HEXEN.WAD';    Demo = 'pdmisura'; Lmp = 'a_x_map01_m'; Extra = '-devparm' }
  Strife  = @{ Exe = 'Strife32.exe';  Iwad = 'STRIFE0.WAD';  Demo = 'pdmisura'; Lmp = 'a_s_map32'; Extra = '' }
}

$righe = New-Object System.Collections.Generic.List[string]
# ogni riga va subito anche nel file: un errore a meta' di una corsa lunga non perde le righe gia' scritte
if ($Uscita -ne '') {
  New-Item -ItemType Directory -Force (Split-Path -Parent $Uscita) | Out-Null
  [IO.File]::WriteAllText($Uscita, '', (New-Object Text.UTF8Encoding($true)))
}
function Write-Riga([string]$Testo) {
  Write-Output $Testo
  $righe.Add($Testo)
  if ($Uscita -ne '') { [IO.File]::AppendAllText($Uscita, $Testo + "`r`n", (New-Object Text.UTF8Encoding($false))) }
}

Write-Riga ("Misura a coppie: {0} contro {1}, {2} coppie per misura, {3}" -f $EtichettaRiferimento, $EtichettaVariante, $Coppie,
  (Get-Date -Format 'yyyy-MM-dd HH:mm'))
Write-Riga ("Riferimento: {0}" -f $Riferimento)
Write-Riga ("Variante:    {0}" -f $Variante)
if ($ExtraIni -ne '') { Write-Riga ("Configurazione cambiata: {0}" -f $ExtraIni) }
Write-Riga ("Priorita' dei giochi: {0}" -f $(if ($env:DD_GAME_PRIORITY) { $env:DD_GAME_PRIORITY } else { 'BelowNormal (predefinita di Esegui-gioco.ps1)' }))
Write-Riga ''
$tabella = New-Object System.Collections.Generic.List[string]
$tabella.Add('| gioco | modo | demo | mediana rif. | mediana var. | rallentamento mediane | rallentamento minimi | dispersione rif. | etichetta |')
$tabella.Add('|---|---|---|---:|---:|---:|---:|---:|---|')
$fallite = 0

foreach ($gioco in $Giochi) {
  $info = $demo[$gioco]
  if ($null -eq $info) { throw "Gioco sconosciuto: $gioco" }
  $exeRiferimento = Join-Path $Riferimento ("$gioco\" + $info.Exe)
  $exeVariante = Join-Path $Variante ("$gioco\" + $info.Exe)
  foreach ($modo in $Modi) {
    Write-Riga "===== $gioco, modo $modo bit ====="
    $argomenti = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $coppieScript, '-Vecchio', $exeRiferimento,
      '-Nuovo', $exeVariante, '-Game', $gioco, '-Iwad', $info.Iwad, '-Demo', $info.Demo, '-Modo', $modo,
      '-Coppie', "$Coppie", '-MaxDispersione', "$MaxDispersione", '-WorkRoot', $WorkRoot, '-DataRoot', $DataRoot)
    if ($info.Lmp -ne '') {
      $argomenti += @('-Lmp', (Join-Path $root ("Tests\Data\Parity\$gioco\" + $info.Lmp + '.lmp')))
    }
    if ($info.Extra -ne '') { $argomenti += @('-ExtraArgs', $info.Extra) }
    if ($ArgomentiVariante -ne '') { $argomenti += @('-NuovoExtraArgs', $ArgomentiVariante) }
    if ($ExtraIni -ne '') { $argomenti += @('-ExtraIni', $ExtraIni) }
    # gli errori del figlio (un gioco che non parte) sono righe del risultato, non la fine di questo script
    $ErrorActionPreference = 'Continue'
    $testo = @(& powershell @argomenti 2>&1 | ForEach-Object { "$_" })
    $ErrorActionPreference = 'Stop'
    foreach ($linea in $testo) { Write-Riga "  $linea" }
    $nomeDemo = if ($info.Lmp -ne '') { $info.Lmp } else { $info.Demo }
    $vecchio = $testo | Select-String 'vecchio: min (\S+)\s+mediana (\S+)\s+media \S+\s+dispersione (\S+)%' | Select-Object -Last 1
    $nuovo = $testo | Select-String 'nuovo:\s+min (\S+)\s+mediana (\S+)' | Select-Object -Last 1
    $differenza = $testo | Select-String 'differenza: mediane (\S+)%\s+minimi (\S+)%' | Select-Object -Last 1
    if (-not $vecchio -or -not $nuovo -or -not $differenza) {
      $fallite++
      $motivo = ($testo | Select-String 'esecuzione fallita|Exception|errore' | Select-Object -First 1)
      $tabella.Add(("| {0} | {1} | {2} | - | - | - | - | - | fallita: {3} |" -f $gioco, $modo, $nomeDemo, $(if ($motivo) { $motivo.Line.Trim() } else { 'nessun risultato' })))
      continue
    }
    $etichetta = 'affidabile'
    $rumore = $testo | Select-String 'misura non affidabile: (.*)$' | Select-Object -Last 1
    if ($rumore) { $etichetta = 'rumorosa: ' + $rumore.Matches[0].Groups[1].Value }
    if ($testo | Select-String 'ATTENZIONE: i gametic') { $etichetta += ' (gametic diversi)' }
    $tabella.Add(("| {0} | {1} | {2} | {3} | {4} | {5}% | {6}% | {7}% | {8} |" -f $gioco, $modo, $nomeDemo,
      $vecchio.Matches[0].Groups[2].Value, $nuovo.Matches[0].Groups[2].Value, $differenza.Matches[0].Groups[1].Value,
      $differenza.Matches[0].Groups[2].Value, $vecchio.Matches[0].Groups[3].Value, $etichetta))
  }
}

Write-Riga ''
Write-Riga ("Riepilogo ({0} contro {1}; tic reali di -timedemo, piu' bassi = piu' veloce):" -f $EtichettaRiferimento, $EtichettaVariante)
foreach ($riga in $tabella) { Write-Riga $riga }
if ($fallite -gt 0) { exit 1 }
exit 0
