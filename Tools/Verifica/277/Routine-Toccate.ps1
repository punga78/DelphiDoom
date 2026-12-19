<#
  Issue #277: le routine che contengono una riga cambiata tra -Base e l'albero di lavoro, con il nome che hanno nel
  file .map (`unit.Classe.Metodo` o `unit.Routine`), per darle a Tools\Verifica\247\Confronta-Routine.ps1. Sola lettura.
  Si guardano solo i .pas (le righe dei .inc appartengono a chi li include: vanno aggiunte a mano). Una riga fuori da
  ogni routine (dichiarazioni, inizializzatori) non da' nessun nome.
  Uso: Routine-Toccate.ps1 -Base <commit> [-Cartella IdTech1/Base] [-Coppie]
    -Coppie scrive `nome=nome` (il nome non cambia: cambia il testo della routine).
#>
param(
  [Parameter(Mandatory = $true)][string]$Base,
  [string[]]$Cartella = @('IdTech1'),
  [switch]$Coppie
)
$ErrorActionPreference = 'Stop'
$radice = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
Set-Location $radice
$Cartella = @($Cartella | ForEach-Object { $_ -split ',' } | Where-Object { $_ })
$nomi = New-Object 'System.Collections.Generic.SortedSet[string]'
$file = git diff --name-only $Base -- $Cartella | Where-Object { $_ -like '*.pas' }
foreach ($f in $file) {
  if (-not (Test-Path $f)) { continue }
  $unit = [IO.Path]::GetFileNameWithoutExtension($f)
  $righe = [IO.File]::ReadAllLines((Join-Path $radice $f), [Text.Encoding]::GetEncoding(28591))
  # testata delle routine dell'implementazione, a colonna 0
  $testate = New-Object System.Collections.Generic.List[object]
  $impl = $false
  for ($i = 0; $i -lt $righe.Length; $i++) {
    if ($righe[$i] -match '^implementation\b') { $impl = $true; continue }
    if (-not $impl) { continue }
    if ($righe[$i] -match '^(class\s+)?(procedure|function|constructor|destructor)\s+([A-Za-z_][\w\.]*)') {
      $testate.Add([pscustomobject]@{ Riga = $i + 1; Nome = $Matches[3] })
    }
    elseif ($righe[$i] -match '^(initialization|finalization)\b') {
      $testate.Add([pscustomobject]@{ Riga = $i + 1; Nome = $(if ($Matches[1] -eq 'initialization') { 'Initialization' } else { 'Finalization' }) })
    }
  }
  $hunk = git diff -U0 $Base -- $f | Where-Object { $_ -match '^@@' }
  foreach ($h in $hunk) {
    if ($h -notmatch '\+(\d+)(?:,(\d+))?') { continue }
    $inizio = [int]$Matches[1]; $quante = if ($Matches[2]) { [int]$Matches[2] } else { 1 }
    for ($r = $inizio; $r -lt $inizio + [Math]::Max($quante, 1); $r++) {
      $t = $null
      foreach ($x in $testate) { if ($x.Riga -le $r) { $t = $x } else { break } }
      if ($t) { [void]$nomi.Add($unit + '.' + $t.Nome) }
    }
  }
}
foreach ($n in $nomi) { if ($Coppie) { $n + '=' + $n } else { $n } }
