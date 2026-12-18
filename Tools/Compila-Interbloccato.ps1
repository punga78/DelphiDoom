<#
  Build interbloccata: chiama Tools\build.bat per un progetto alla volta tenendo un mutex globale della macchina,
  cosi' piu' agenti (ognuno nel suo worktree) non compilano insieme. Il mutex si lascia tra un progetto e
  l'altro, quindi le build degli agenti si alternano invece di aspettare l'intero elenco di uno.

  Uso (dalla radice del repository o del worktree):
    powershell -NoProfile -ExecutionPolicy Bypass -File Tools\Compila-Interbloccato.ps1 -Progetti Doom32,Heretic32
      [-Configurazione Release|Debug] [-Piattaforma Win32|Win64|both] [-AttesaMinuti 120]
      [-Define DD_PASCAL_FIXED -Etichetta pascal]

  L'attesa del turno puo' essere lunga: con molti progetti va lanciata in background. Esce con il numero di
  progetti falliti (o non compilati per attesa scaduta).

  Varianti (issue #276): -Define aggiunge simboli ai define del progetto (variabile d'ambiente DCC_Define, che il
  .dproj completa con i suoi: DOOM, RELEASE...; un /p:DCC_Define li sostituirebbe) e chiede -Etichetta, che sposta
  eseguibile e dcu in bin\<Piattaforma>\<Configurazione>-<etichetta>\... e dcu\<Piattaforma>\<Configurazione>-<etichetta>\...
  (es. bin\Win32\Release-pascal\Doom\Doom32.exe) e i log in logs\<etichetta>. La cartella dei dcu separata non e' un
  dettaglio: dcc ricompila guardando le date dei file, non i define, e con i dcu della build normale la variante
  riuserebbe in silenzio le unit compilate senza il simbolo. Interruttori noti: DD_PASCAL_FIXED (m_fixed e r_softlights
  in Pascal anche a Win32, solo per misurarne il costo: docs\PIANO_RESIDUO_A_CLASSI.md).
#>
param(
  [Parameter(Mandatory = $true)][string[]]$Progetti,
  [ValidateSet('Release', 'Debug')][string]$Configurazione = 'Release',
  [ValidateSet('Win32', 'Win64', 'both')][string]$Piattaforma = 'Win32',
  [int]$AttesaMinuti = 120,
  [string[]]$Define = @(),
  [string]$Etichetta = ''
)

$ErrorActionPreference = 'Stop'
# lanciato da Git Bash, build.bat troverebbe il sort e il findstr di msys prima di quelli di Windows
$env:PATH = "$env:SystemRoot\System32;$env:PATH"
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$build = Join-Path $root 'Tools\build.bat'
# powershell -File passa "a,b,c" come una stringa sola
$elenco = @($Progetti | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$simboli = @($Define | ForEach-Object { $_ -split '[,;]' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
if ($simboli.Count -gt 0 -and $Etichetta -eq '') {
  throw '-Define chiede -Etichetta: con le cartelle della build normale la variante riuserebbe i dcu senza il simbolo'
}
if ($Etichetta -ne '' -and $Etichetta -notmatch '^[A-Za-z0-9_]+$') { throw "-Etichetta: solo lettere, cifre e _ ($Etichetta)" }

# Il percorso del .dproj di un progetto dato per nome: le stesse liste nome -> percorso di build.bat
function Resolve-Dproj([string]$Nome) {
  $candidato = Join-Path $root ($Nome + '.dproj')
  if (Test-Path $candidato) { return $candidato }
  foreach ($riga in (Get-Content $build)) {
    if ($riga -match '^set "(GIOCHI|STRUMENTI|LIBRERIE|TESTS|QUAKE3|DOOM3)=(.*)"$') {
      foreach ($percorso in ($Matches[2] -split ' ')) {
        if ((Split-Path -Leaf $percorso) -ieq $Nome) { return (Join-Path $root ($percorso + '.dproj')) }
      }
    }
  }
  throw "Progetto sconosciuto: $Nome"
}

# Gli argomenti di msbuild che spostano le uscite della variante: le cartelle del .dproj con <Configurazione>-<etichetta>
# al posto di $(Config), rese assolute (una proprieta' globale di msbuild non espande le macro)
function Get-UsciteVariante([string]$Dproj, [string]$Piattaforma) {
  $testo = [IO.File]::ReadAllText($Dproj)
  $argomenti = @()
  foreach ($nome in 'DCC_ExeOutput', 'DCC_DcuOutput') {
    $trovato = [regex]::Match($testo, "<$nome>([^<]*)</$nome>")
    if (-not $trovato.Success) { throw "$nome non trovato in $Dproj" }
    $valore = $trovato.Groups[1].Value.Replace('$(Platform)', $Piattaforma).Replace('$(Config)', "$Configurazione-$Etichetta")
    if ($valore -match '\$\(') { throw "$nome di $Dproj usa una macro che lo script non conosce: $valore" }
    $assoluto = [IO.Path]::GetFullPath((Join-Path (Split-Path -Parent $Dproj) $valore))
    $argomenti += "/p:$nome=`"$assoluto`""
  }
  $argomenti -join ' '
}

$falliti = New-Object System.Collections.ArrayList
$mutex = New-Object System.Threading.Mutex($false, 'Global\DelphiDoom.Build')
# con una variante le uscite dipendono dalla piattaforma: una chiamata di build.bat per piattaforma
$piattaforme = @($Piattaforma)
if ($Etichetta -ne '' -and $Piattaforma -eq 'both') { $piattaforme = @('Win32', 'Win64') }
if ($simboli.Count -gt 0) { $env:DCC_Define = $simboli -join ';' } else { Remove-Item Env:\DCC_Define -ErrorAction SilentlyContinue }
if ($Etichetta -ne '') { $env:DD_BUILD_ETICHETTA = $Etichetta } else { Remove-Item Env:\DD_BUILD_ETICHETTA -ErrorAction SilentlyContinue }

try {
  foreach ($progetto in $elenco) {
    foreach ($piattaformaBuild in $piattaforme) {
      $env:DD_MSBUILD_ARGS = ''
      if ($Etichetta -ne '') { $env:DD_MSBUILD_ARGS = Get-UsciteVariante (Resolve-Dproj $progetto) $piattaformaBuild }
      $orologio = [System.Diagnostics.Stopwatch]::StartNew()
      $mio = $false
      try {
        try { $mio = $mutex.WaitOne([TimeSpan]::FromMinutes($AttesaMinuti)) }
        # chi lo teneva e' terminato senza lasciarlo: il mutex e' comunque nostro
        catch [System.Threading.AbandonedMutexException] { $mio = $true }
        if (-not $mio) {
          Write-Output "[interblocco] $progetto : attesa scaduta dopo $AttesaMinuti minuti, non compilato"
          [void]$falliti.Add($progetto)
          continue
        }
        $attesa = [int]$orologio.Elapsed.TotalSeconds
        & cmd.exe /c "`"$build`" $progetto $Configurazione $piattaformaBuild"
        $esito = $LASTEXITCODE
        $durata = [int]$orologio.Elapsed.TotalSeconds - $attesa
        Write-Output "[interblocco] $progetto : uscita $esito, attesa $attesa s, build $durata s"
        if ($esito -ne 0) { [void]$falliti.Add($progetto) }
      }
      finally {
        if ($mio) { $mutex.ReleaseMutex() }
      }
    }
  }
}
finally {
  $mutex.Dispose()
  Remove-Item Env:\DCC_Define, Env:\DD_MSBUILD_ARGS, Env:\DD_BUILD_ETICHETTA -ErrorAction SilentlyContinue
}

if ($falliti.Count -gt 0) { Write-Output "[interblocco] falliti: $($falliti -join ', ')" }
exit $falliti.Count
