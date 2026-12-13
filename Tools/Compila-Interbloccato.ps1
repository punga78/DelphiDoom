<#
  Build interbloccata: chiama Tools\build.bat per un progetto alla volta tenendo un mutex globale della macchina,
  cosi' piu' agenti (ognuno nel suo worktree) non compilano insieme. Il mutex si lascia tra un progetto e
  l'altro, quindi le build degli agenti si alternano invece di aspettare l'intero elenco di uno.

  Uso (dalla radice del repository o del worktree):
    powershell -NoProfile -ExecutionPolicy Bypass -File Tools\Compila-Interbloccato.ps1 -Progetti Doom32,Heretic32
      [-Configurazione Release|Debug] [-Piattaforma Win32|Win64|both] [-AttesaMinuti 120]

  L'attesa del turno puo' essere lunga: con molti progetti va lanciata in background. Esce con il numero di
  progetti falliti (o non compilati per attesa scaduta).
#>
param(
  [Parameter(Mandatory = $true)][string[]]$Progetti,
  [ValidateSet('Release', 'Debug')][string]$Configurazione = 'Release',
  [ValidateSet('Win32', 'Win64', 'both')][string]$Piattaforma = 'Win32',
  [int]$AttesaMinuti = 120
)

$ErrorActionPreference = 'Stop'
# lanciato da Git Bash, build.bat troverebbe il sort e il findstr di msys prima di quelli di Windows
$env:PATH = "$env:SystemRoot\System32;$env:PATH"
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$build = Join-Path $root 'Tools\build.bat'
# powershell -File passa "a,b,c" come una stringa sola
$elenco = @($Progetti | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$falliti = New-Object System.Collections.ArrayList
$mutex = New-Object System.Threading.Mutex($false, 'Global\DelphiDoom.Build')

try {
  foreach ($progetto in $elenco) {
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
      & cmd.exe /c "`"$build`" $progetto $Configurazione $Piattaforma"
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
finally {
  $mutex.Dispose()
}

if ($falliti.Count -gt 0) { Write-Output "[interblocco] falliti: $($falliti -join ', ')" }
exit $falliti.Count
