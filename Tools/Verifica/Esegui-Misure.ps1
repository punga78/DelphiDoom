<#
  Esegue in sequenza le misure di tempo del pacchetto preparato da Tools\Verifica\Prepara-Pacchetto-Misure.ps1
  (issue #276, #266, #211). Si lancia dalla cartella del pacchetto, sul computer su cui si misura (non nella VM):

    powershell -NoProfile -ExecutionPolicy Bypass -File .\Esegui-Misure.ps1 [-DataRoot D:\Progetti\DelphiDoom\bin]
      [-Coppie 5] [-Ripetizioni 3] [-Salta assembler,vecchionuovo,parallelo,xcom] [-ThreadParalleli 2,4]

  Misure (ognuna scrive un file in risultati\<data>\):
    assembler.txt     #276: nuovo con l'assembler contro nuovo con DD_PASCAL_FIXED, quattro giochi, modi 8 e 32
    vecchionuovo.txt  #266: vecchio (prima delle ultime conversioni) contro nuovo, quattro giochi, modi 8 e 32
    paralleloN.txt    #269: nuovo contro nuovo con -renderparallel N (lavori paralleli del renderer software), un file
                      per ogni N di -ThreadParalleli, quattro giochi, modi 8 e 32
    xcom.txt          #211/#217: Xcom32 vecchio contro nuovo, g03_2, 2x e 4x, ferma e in movimento, quattro opzioni
  e riepilogo.md con le tabelle e i dati della macchina. Le misure rumorose non si rifiutano: sono etichettate.
  I giochi girano a priorita' Normal (DD_GAME_PRIORITY), uno per volta.
#>
param(
  [string]$DataRoot = 'D:\Progetti\DelphiDoom\bin',
  [int]$Coppie = 5,
  [int]$Ripetizioni = 3,
  [string[]]$Salta = @(),
  [string[]]$ThreadParalleli = @('2', '4')
)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
# powershell -File passa "2,4" come una stringa sola
$ThreadParalleli = @($ThreadParalleli | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$Salta = @($Salta | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim().ToLowerInvariant() } | Where-Object { $_ })
foreach ($file in 'Doom\DOOM1.WAD', 'Doom\Doom32.ini', 'Doom\Doom32.swd', 'Heretic\HERETIC1.WAD', 'Heretic\Heretic32.ini',
  'Heretic\Heretic32.swd', 'Hexen\HEXEN.WAD', 'Hexen\Hexen32.ini', 'Hexen\Hexen32.swd', 'Strife\STRIFE0.WAD', 'Strife\Strife32.ini',
  'Strife\Strife32.swd', 'OpenXcom\common', 'OpenXcom\standard\xcom2', 'OpenXcom\TFTD\TERRAIN') {
  if (-not (Test-Path (Join-Path $DataRoot $file))) { throw "Dati non trovati: $(Join-Path $DataRoot $file) (passare -DataRoot)" }
}
$out = Join-Path $root ('risultati\' + (Get-Date -Format 'yyyy-MM-dd_HHmm'))
New-Item -ItemType Directory -Force $out | Out-Null
# tutto cio' che passa sulla console, anche se lo script si ferma a meta' di una corsa di ore
Start-Transcript -Path (Join-Path $out 'console.txt') | Out-Null
$env:DD_GAME_PRIORITY = 'Normal'
$exe = Join-Path $root 'exe'
$started = Get-Date

function Invoke-Misura([string]$Nome, [string]$Script, [string[]]$Argomenti) {
  Write-Output "===== $Nome ($(Get-Date -Format 'HH:mm')) ====="
  $file = Join-Path $out "$Nome.txt"
  $ErrorActionPreference = 'Continue'
  & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root $Script) @Argomenti -Uscita $file 2>&1 |
    ForEach-Object { Write-Output "  $_" }
  Write-Output "  uscita $LASTEXITCODE, risultati in $file"
}

if ($Salta -notcontains 'assembler') {
  Invoke-Misura 'assembler' 'Tools\Verifica\276\Misura-Assembler.ps1' @('-Riferimento', "$exe\nuovo", '-Variante', "$exe\pascal",
    '-DataRoot', $DataRoot, '-Coppie', "$Coppie", '-EtichettaRiferimento', 'asm', '-EtichettaVariante', 'pascal')
}
if ($Salta -notcontains 'vecchionuovo') {
  Invoke-Misura 'vecchionuovo' 'Tools\Verifica\276\Misura-Assembler.ps1' @('-Riferimento', "$exe\vecchio", '-Variante', "$exe\nuovo",
    '-DataRoot', $DataRoot, '-Coppie', "$Coppie", '-EtichettaRiferimento', 'vecchio', '-EtichettaVariante', 'nuovo')
}
if ($Salta -notcontains 'parallelo') {
  # lo stesso eseguibile due volte: senza l'opzione (il renderer di sempre) e con i lavori paralleli
  foreach ($threads in $ThreadParalleli) {
    Invoke-Misura "parallelo$threads" 'Tools\Verifica\276\Misura-Assembler.ps1' @('-Riferimento', "$exe\nuovo", '-Variante', "$exe\nuovo",
      '-DataRoot', $DataRoot, '-Coppie', "$Coppie", '-EtichettaRiferimento', 'un-filo', '-EtichettaVariante', "parallelo-$threads",
      '-ArgomentiVariante', "-renderparallel $threads")
  }
}
if ($Salta -notcontains 'xcom') {
  Invoke-Misura 'xcom' 'Tools\Verifica\211\Misura-Xcom.ps1' @('-Riferimento', "$exe\xcom-vecchio\Xcom32.exe",
    '-Variante', "$exe\xcom-nuovo\Xcom32.exe", '-DataRoot', $DataRoot, '-Ripetizioni', "$Ripetizioni")
}

# --- riepilogo ----------------------------------------------------------------------------------------------------
$cpu = (Get-CimInstance Win32_Processor | Select-Object -First 1)
$os = Get-CimInstance Win32_OperatingSystem
$md = New-Object System.Collections.Generic.List[string]
$md.Add("# Misure del $(Get-Date -Format 'yyyy-MM-dd')")
$md.Add('')
$md.Add("- Macchina: $($cpu.Name.Trim()), $($cpu.NumberOfCores) core / $($cpu.NumberOfLogicalProcessors) thread, " +
  "$([Math]::Round($os.TotalVisibleMemorySize / 1MB, 1)) GB, $($os.Caption) $($os.Version)")
$md.Add("- Durata: $([int]((Get-Date) - $started).TotalMinutes) minuti; giochi a priorita' Normal, uno per volta")
$md.Add("- Dati: $DataRoot")
$info = Join-Path $root 'pacchetto.txt'
if (Test-Path $info) { foreach ($line in (Get-Content $info)) { $md.Add("- $line") } }
$titles = [ordered]@{
  assembler = '## #276: assembler contro Pascal (DD_PASCAL_FIXED), tic reali di -timedemo'
  vecchionuovo = '## #266: vecchio contro nuovo, tic reali di -timedemo'
  xcom = '## #211, #217: Xcom32, secondi di CPU (costo della scena = scena - base; 360 fotogrammi)'
}
foreach ($threads in $ThreadParalleli) { $titles["parallelo$threads"] = "## #269: renderer in un filo contro -renderparallel $threads, tic reali di -timedemo (negativo = il parallelo e' piu' veloce)" }
foreach ($name in $titles.Keys) {
  $file = Join-Path $out "$name.txt"
  if (-not (Test-Path $file)) { continue }
  $md.Add('')
  $md.Add($titles[$name])
  $md.Add('')
  foreach ($line in (Get-Content $file)) { if ($line.StartsWith('|')) { $md.Add($line) } }
  $first = (Get-Content $file | Select-Object -First 1)
  $md.Add('')
  $md.Add("Dettaglio: ``$name.txt`` ($first)")
}
$md.Add('')
$md.Add('Rallentamento positivo = la seconda colonna (variante) e'' piu'' lenta. "rumorosa" = la misura c''e'' ma la macchina non era quieta o le corse variano piu'' della soglia: va ripetuta prima di decidere.')
[IO.File]::WriteAllLines((Join-Path $out 'riepilogo.md'), $md, (New-Object Text.UTF8Encoding($true)))
Write-Output "Riepilogo: $(Join-Path $out 'riepilogo.md')"
Stop-Transcript | Out-Null
