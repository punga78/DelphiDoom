<#
  Prepara il pacchetto delle misure di tempo da eseguire su un computer quieto (l'ospite fisico della VM: le misure
  nella VM non sono affidabili). Issue #284, che raccoglie i residui di #276 (Pascal al posto dell'assembler), #266,
  #275, #277 e #279 (vecchio contro nuovo), #211, #217, #207 e #208 (opzioni grafiche di Xcom32), #269 (lavori paralleli del renderer software: lo stesso eseguibile
  nuovo con e senza -renderparallel N, nessun eseguibile in piu').

  Uso (dalla VM, nel repository o in un worktree):
    powershell -NoProfile -ExecutionPolicy Bypass -File Tools\Verifica\Prepara-Pacchetto-Misure.ps1 -Destinazione <cartella>
      [-Vecchio 824b95887] [-VecchioXcom 5aec7f9aa] [-DataRoot <bin con i WAD, per la prova>] [-SenzaProva]

  Cosa fa:
    1. compila (Win32 Release, tutto ricompilato: build.bat passa -B a dcc) Doom32, Heretic32, Hexen32, Strife32 e Xcom32
       dell'albero corrente (nuovo) e i quattro giochi con DD_PASCAL_FIXED (Compila-Interbloccato.ps1 -Define, uscite in
       bin\Win32\Release-pascal);
    2. in un worktree temporaneo compila i quattro giochi di -Vecchio e Xcom32 di -VecchioXcom, poi lo cancella;
    3. copia in <Destinazione>: exe\vecchio|nuovo|pascal\<Gioco>\<Gioco>32.exe, exe\xcom-vecchio|xcom-nuovo\Xcom32.exe,
       gli script di misura presi da questo albero (stessa struttura Tools\..., perche' Parity-Common.ps1 trova la radice
       tre cartelle sopra di se'), le demo registrate e il salvataggio g03_2 che usano, Esegui-Misure.ps1, LEGGIMI.md e
       pacchetto.txt (commit, data, SHA-256 degli eseguibili). I WAD e i dati di OpenXcom non si copiano: sull'ospite
       Esegui-Misure.ps1 li legge da -DataRoot (predefinito D:\Progetti\DelphiDoom\bin);
    4. (senza -SenzaProva) prova dal pacchetto che ogni eseguibile parte e finisce: la demo di misura di ogni gioco una
       volta per variante nel modo a 8 bit, piu' il nuovo con -renderparallel 2 (e i gametic devono coincidere tra le
       quattro corse), Xcom32 con
       Misura-Xcom.ps1 -Prova. Nessuna misura di tempo.
  Esce con 0 se tutto e' pronto e le prove sono passate.
#>
param(
  [Parameter(Mandatory = $true)][string]$Destinazione,
  # 824b95887: l'ultimo commit prima di printf (#275) e delle globali a classi (#277, #279)
  [string]$Vecchio = '824b95887',
  [string]$VecchioXcom = '5aec7f9aa',
  [string]$DataRoot = '',
  [switch]$SenzaProva
)
$ErrorActionPreference = 'Stop'
$root = (& git -C $PSScriptRoot rev-parse --show-toplevel).Replace('/', '\')
$compila = Join-Path $root 'Tools\Compila-Interbloccato.ps1'
$giochi = [ordered]@{ Doom = 'Doom32'; Heretic = 'Heretic32'; Hexen = 'Hexen32'; Strife = 'Strife32' }
$progettiGiochi = ($giochi.Values -join ',')
New-Item -ItemType Directory -Force $Destinazione | Out-Null
# Convert-Path: con una cartella di rete Resolve-Path da' il percorso con il prefisso del provider, che .NET non legge

function Invoke-Build([string]$Script, [string[]]$Argomenti) {
  & powershell -NoProfile -ExecutionPolicy Bypass -File $Script @Argomenti | ForEach-Object { if ($_ -match '\[interblocco\]') { Write-Output "  $_" } }
  if ($LASTEXITCODE -ne 0) { throw "build fallita: $Script $($Argomenti -join ' ')" }
}
# git scrive su stderr anche quando riesce: con $ErrorActionPreference = 'Stop' PowerShell 5.1 lo prende per un errore
function Invoke-Git([string[]]$Argomenti) {
  $ErrorActionPreference = 'Continue'
  & git @Argomenti 2>&1 | Out-Null
  $LASTEXITCODE
}
function Copy-Exe([string]$Source, [string]$Target) {
  if (-not (Test-Path $Source)) { throw "eseguibile non trovato: $Source" }
  New-Item -ItemType Directory -Force (Split-Path -Parent $Target) | Out-Null
  Copy-Item $Source $Target -Force
}

$nuovo = (& git -C $root rev-parse --short HEAD)
$sporco = @(& git -C $root status --porcelain --untracked-files=no)
Write-Output "Nuovo: $nuovo$(if ($sporco.Count -gt 0) { " con $($sporco.Count) file modificati non committati" }) ($root)"

# --- 1. nuovo e nuovo con DD_PASCAL_FIXED -------------------------------------------------------------------------
Write-Output 'Build del nuovo'
Invoke-Build $compila @('-Progetti', "$progettiGiochi,Xcom32")
Write-Output 'Build del nuovo con DD_PASCAL_FIXED'
Invoke-Build $compila @('-Progetti', $progettiGiochi, '-Define', 'DD_PASCAL_FIXED', '-Etichetta', 'pascal')
foreach ($gioco in $giochi.Keys) {
  $exe = $giochi[$gioco] + '.exe'
  Copy-Exe (Join-Path $root "bin\Win32\Release\$gioco\$exe") (Join-Path $Destinazione "exe\nuovo\$gioco\$exe")
  Copy-Exe (Join-Path $root "bin\Win32\Release-pascal\$gioco\$exe") (Join-Path $Destinazione "exe\pascal\$gioco\$exe")
}
Copy-Exe (Join-Path $root 'bin\Win32\Release\OpenXcom\Xcom32.exe') (Join-Path $Destinazione 'exe\xcom-nuovo\Xcom32.exe')

# --- 2. vecchio, in un worktree temporaneo --------------------------------------------------------------------------
$temporaneo = Join-Path ([IO.Path]::GetTempPath()) ('dd-pacchetto-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
Write-Output "Worktree temporaneo: $temporaneo"
if ((Invoke-Git @('-C', $root, 'worktree', 'add', '--detach', $temporaneo, $Vecchio)) -ne 0) { throw "git worktree add $Vecchio fallito" }
try {
  $vecchioCompleto = (& git -C $temporaneo rev-parse --short HEAD)
  Write-Output "Build del vecchio ($vecchioCompleto)"
  Invoke-Build (Join-Path $temporaneo 'Tools\Compila-Interbloccato.ps1') @('-Progetti', $progettiGiochi)
  foreach ($gioco in $giochi.Keys) {
    $exe = $giochi[$gioco] + '.exe'
    Copy-Exe (Join-Path $temporaneo "bin\Win32\Release\$gioco\$exe") (Join-Path $Destinazione "exe\vecchio\$gioco\$exe")
  }
  if ((Invoke-Git @('-C', $temporaneo, 'checkout', '--detach', $VecchioXcom)) -ne 0) { throw "git checkout $VecchioXcom fallito" }
  $vecchioXcomCompleto = (& git -C $temporaneo rev-parse --short HEAD)
  Write-Output "Build di Xcom32 vecchio ($vecchioXcomCompleto)"
  Invoke-Build (Join-Path $temporaneo 'Tools\Compila-Interbloccato.ps1') @('-Progetti', 'Xcom32')
  Copy-Exe (Join-Path $temporaneo 'bin\Win32\Release\OpenXcom\Xcom32.exe') (Join-Path $Destinazione 'exe\xcom-vecchio\Xcom32.exe')
}
finally {
  $null = Invoke-Git @('-C', $root, 'worktree', 'remove', '--force', $temporaneo)
  if (Test-Path $temporaneo) { Remove-Item -Recurse -Force $temporaneo -ErrorAction SilentlyContinue }
  $null = Invoke-Git @('-C', $root, 'worktree', 'prune')
}

# --- 3. script, dati delle misure e istruzioni ----------------------------------------------------------------------
$files = @(
  'Tools\Misura-Coppie.ps1', 'Tools\Esegui-gioco.ps1', 'Tools\Verifica\185\Parity-Common.ps1', 'Tools\Verifica\185\Corpus.psd1',
  'Tools\Verifica\276\Misura-Assembler.ps1', 'Tools\Verifica\211\Misura-Xcom.ps1', 'Tools\Verifica\211\options.base.cfg',
  'Tests\Data\Parity\Heretic\a_h_e1m1.lmp', 'Tests\Data\Parity\Hexen\a_x_map01_m.lmp', 'Tests\Data\Parity\Strife\a_s_map32.lmp',
  'Tests\Data\XcomBattle\bg\g03_2\start.sav.gz'
)
foreach ($file in $files) {
  $target = Join-Path $Destinazione $file
  New-Item -ItemType Directory -Force (Split-Path -Parent $target) | Out-Null
  Copy-Item (Join-Path $root $file) $target -Force
}
Copy-Item (Join-Path $root 'Tools\Verifica\Esegui-Misure.ps1') (Join-Path $Destinazione 'Esegui-Misure.ps1') -Force

$info = New-Object System.Collections.Generic.List[string]
$info.Add("Pacchetto preparato il $(Get-Date -Format 'yyyy-MM-dd HH:mm') da $nuovo$(if ($sporco.Count -gt 0) { ' (con modifiche non committate)' })")
$info.Add("vecchio = $vecchioCompleto, nuovo = $nuovo, pascal = $nuovo con DD_PASCAL_FIXED, xcom-vecchio = $vecchioXcomCompleto, xcom-nuovo = $nuovo (Win32 Release)")
foreach ($exe in (Get-ChildItem (Join-Path $Destinazione 'exe') -Recurse -Filter *.exe | Sort-Object FullName)) {
  $hash = (Get-FileHash $exe.FullName -Algorithm SHA256).Hash.Substring(0, 16)
  $info.Add("$($exe.FullName.Substring($Destinazione.Length + 1)) SHA-256 $hash...")
}
[IO.File]::WriteAllLines((Join-Path $Destinazione 'pacchetto.txt'), $info, (New-Object Text.UTF8Encoding($true)))

$leggimi = @"
# Misure di tempo (issue #284)

Pacchetto preparato il $(Get-Date -Format 'yyyy-MM-dd') da ``$nuovo`` (vedi ``pacchetto.txt``). Si esegue su questo computer, non nella VM.

## Comando

Chiudere gli altri programmi (browser, IDE, VM ferma o sospesa), poi da questa cartella:

``````
powershell -NoProfile -ExecutionPolicy Bypass -File .\Esegui-Misure.ps1
``````

I dati dei giochi si leggono da ``D:\Progetti\DelphiDoom\bin`` (``Doom``, ``Heretic``, ``Hexen``, ``Strife``, ``OpenXcom``); se stanno altrove: ``-DataRoot <cartella bin>``.
Opzioni: ``-Coppie 5`` (coppie per gioco e modo), ``-Ripetizioni 3`` (Xcom32), ``-ThreadParalleli 2,4`` (i numeri di thread di ``parallelo``), ``-Salta assembler,vecchionuovo,parallelo,xcom``, ``-Giochi``, ``-Modi``, ``-Scale``.
Prova breve: ``-Coppie 1 -Ripetizioni 1 -Giochi Doom -Modi 8 -ThreadParalleli 2 -Scale 2``. Pagina completa nel repository: ``docs\MISURE_OSPITE.md``.

## Cosa misura

- ``assembler``: nuovo con l'assembler contro nuovo con ``DD_PASCAL_FIXED`` (Pascal al posto dell'asm in ``m_fixed`` e ``r_softlights``), Doom, Heretic, Hexen e Strife, modi a 8 e 32 bit, ``-timedemo``.
- ``vecchionuovo`` (#266, #275, #277, #279): vecchio contro nuovo, stessi giochi e modi. La differenza e' cumulata su tutte le modifiche tra i due commit.
- ``parallelo`` (#269): il nuovo senza opzioni contro lo stesso nuovo con ``-renderparallel N`` (pavimenti e soffitti del renderer software disegnati da N thread di lavoro; i muri in parallelo non ci sono ancora), per ogni N di ``-ThreadParalleli``, stessi giochi e modi. Serve a decidere se accendere i lavori paralleli, che oggi sono spenti se non si passa l'opzione. Un rallentamento negativo vuol dire che il parallelo e' piu' veloce; i core della macchina sono nel riepilogo.
- ``xcom`` (#211, #217, #207, #208): Xcom32 vecchio contro nuovo, battaglia ``g03_2``, 2x e 4x, ferma e in movimento, opzioni spente, ``smoothLight``, luce completa, pacchetto HD sintetico (generato nella cartella ``lavoro``), ``smoothSprites``, ``smoothCamera`` + ``smoothMovement``. Non misurati: il passo delle unita' (nessuna cammina nella scena), ``smoothGlobe`` e ``smoothFlights``.

Durata: vedi ``docs\MISURE_OSPITE.md`` (diverse ore; sull'ospite non e' ancora stata misurata). Un gioco per volta, a priorita' Normal; le finestre dei giochi si aprono e si chiudono da sole.

## Risultati

Restituire l'intera cartella ``risultati\<data>``: ``riepilogo.md`` (esito, tabelle e dati della macchina), un ``.txt`` per misura con ogni corsa e ``console.txt``. Una misura "rumorosa" non e' scartata: e' etichettata (macchina non quieta o corse troppo diverse) e va ripetuta prima di decidere. La cartella ``lavoro`` si puo' cancellare alla fine.
"@
[IO.File]::WriteAllText((Join-Path $Destinazione 'LEGGIMI.md'), $leggimi, (New-Object Text.UTF8Encoding($true)))
Write-Output "Pacchetto pronto in $Destinazione"

# --- 4. prova: parte e finisce ------------------------------------------------------------------------------------
if ($SenzaProva) { exit 0 }
# a priorita' BelowNormal (quella di Esegui-gioco.ps1) su una macchina satura un gioco non riceve CPU e va in timeout
$env:DD_GAME_PRIORITY = 'Normal'
if ($DataRoot -eq '') {
  # la cartella bin del repository principale, quella con i WAD (un worktree non li ha)
  $DataRoot = Join-Path (Split-Path -Parent ((& git -C $root rev-parse --path-format=absolute --git-common-dir).Replace('/', '\'))) 'bin'
}
$lavoro = Join-Path ([IO.Path]::GetTempPath()) ('dd-prova-pacchetto-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
# la prova gira su una copia locale del pacchetto, come sull'ospite (la destinazione puo' essere una cartella di rete)
$locale = Join-Path $lavoro 'pacchetto'
New-Item -ItemType Directory -Force $locale | Out-Null
Copy-Item -Recurse -Force (Join-Path $Destinazione '*') $locale
. (Join-Path $locale 'Tools\Verifica\185\Parity-Common.ps1')
$demo = @{
  Doom = @('DOOM1.WAD', 'demo1', '', ''); Heretic = @('HERETIC1.WAD', 'pdmisura', 'a_h_e1m1', '')
  Hexen = @('HEXEN.WAD', 'pdmisura', 'a_x_map01_m', '-devparm'); Strife = @('STRIFE0.WAD', 'pdmisura', 'a_s_map32', '')
}
$falliti = 0
try {
  foreach ($gioco in $giochi.Keys) {
    $exe = $giochi[$gioco] + '.exe'
    $tabella = @{}
    foreach ($variante in 'vecchio', 'nuovo', 'pascal') { $tabella["prova_${variante}_$exe"] = Join-Path $locale "exe\$variante\$gioco\$exe" }
    $dir = Initialize-ParityRunDir -Game $gioco -WorkRoot $lavoro -DataRoot $DataRoot -Executables $tabella
    $d = $demo[$gioco]
    if ($d[2] -ne '') { Copy-Item (Join-Path $locale "Tests\Data\Parity\$gioco\$($d[2]).lmp") (Join-Path $dir ($d[1] + '.lmp')) -Force }
    $gametic = @{}
    foreach ($variante in 'vecchio', 'nuovo', 'pascal', 'parallelo') {
      $log = Join-Path $dir ("DATA\LOGS\{0}32_stdout.txt" -f $gioco)
      Remove-Item $log -ErrorAction SilentlyContinue
      # parallelo: l'eseguibile nuovo con i lavori paralleli del renderer software (#269)
      $quale = if ($variante -eq 'parallelo') { 'nuovo' } else { $variante }
      $opzione = if ($variante -eq 'parallelo') { ' -renderparallel 2' } else { '' }
      $run = Invoke-ParityGame -Exe (Join-Path $dir "prova_${quale}_$exe") -WorkDir $dir -TimeoutSeconds 900 `
        -Arguments "-iwad $($d[0]) -config p8.ini -dontsavedefaults -nomusic -nosound -noblit -timedemo $($d[1]) $($d[3])$opzione"
      $hit = Select-String -Path $log -Pattern 'timed (\d+) gametics' -ErrorAction SilentlyContinue | Select-Object -Last 1
      if ($run.Alive -or $run.Crash -or -not $hit) { $falliti++; Write-Output "  $gioco $variante FALLITO: $($run.Text)"; continue }
      $gametic[$variante] = $hit.Matches[0].Groups[1].Value
      Write-Output "  $gioco $variante parte e finisce la demo ($($gametic[$variante]) gametic)"
    }
    if (@($gametic.Values | Sort-Object -Unique).Count -gt 1) { $falliti++; Write-Output "  $gioco ATTENZIONE: gametic diversi tra le varianti" }
  }
  & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $locale 'Tools\Verifica\211\Misura-Xcom.ps1') `
    -Riferimento (Join-Path $locale 'exe\xcom-vecchio\Xcom32.exe') -Variante (Join-Path $locale 'exe\xcom-nuovo\Xcom32.exe') `
    -DataRoot $DataRoot -WorkRoot (Join-Path $lavoro 'xcom') -Prova | Where-Object { $_ -match 'ripetizione|^prova|fallite|FALLITA' } |
    ForEach-Object { Write-Output ('  ' + ($_ -replace 'cpu \S+ s', '').Trim()) }
  if ($LASTEXITCODE -ne 0) { $falliti++ }
}
finally {
  Remove-Item -Recurse -Force $lavoro -ErrorAction SilentlyContinue
}
Write-Output "Prova del pacchetto: $(if ($falliti -eq 0) { 'tutti gli eseguibili partono e finiscono' } else { "$falliti problemi" })"
exit $falliti
