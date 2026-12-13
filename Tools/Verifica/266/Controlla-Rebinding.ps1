# Uso (dalla radice): powershell -NoProfile -ExecutionPolicy Bypass -File Tools\Verifica\266\Controlla-Rebinding.ps1 -Base <commit> [-Unita a.pas,b.pas] [-Testa <commit>]
# Cerca i nomi non qualificati che, portate le routine libere dentro una classe, si legano ora a un'altra cosa. Sola lettura.
#
# Senza -Unita controlla le unit cambiate tra -Base e l'albero di lavoro (o -Testa). Uscita: 0 niente, 1 segnalazioni A o B.
#   A  un corpo spostato nella classe nomina un membro che la classe aveva gia' (prima il nome arrivava dalla unit o
#      dalle uses): es. Length(Result) dentro TIdStrings.TrimFloatText diventa TIdStrings.Length.
#   B  il nome di una routine spostata era usato nell'implementazione prima della sua dichiarazione (quindi chiamava
#      un omonimo di un'altra unit) e ora lega al metodo.
#   C  (solo avviso) la classe ha un antenato proprio: i suoi membri non si vedono da qui, controllare a mano.
# Non vede: membri ereditati, class helper, blocchi `with`, nomi legati dentro i file {$I}, rami {$IF} diversi, DFM,
# RTTI, omonimi introdotti nella uses di interfaccia da una unit spostata li' (li segnala solo il compilatore o i test),
# e le routine spostate in una classe di un'altra unit.
param(
  [Parameter(Mandatory = $true)][string]$Base,
  [string[]]$Unita = @(),
  [string]$Testa = ''
)
$ErrorActionPreference = 'Stop'
$radice = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$lessico = [regex]'(?s)//[^\r\n]*|\{.*?\}|\(\*.*?\*\)|''(?:[^''\r\n]|'''')*'''

function Get-Righe([string]$Testo) {
  # commenti e stringhe mascherati: i numeri di riga restano
  $pulito = $lessico.Replace($Testo, { param($m) $m.Value -replace '[^\r\n]', ' ' })
  , ($pulito -split "\r?\n")
}

function Get-Git([string]$Commit, [string]$File) {
  $prima = $ErrorActionPreference
  $ErrorActionPreference = 'SilentlyContinue'
  $righe = git -C $radice show "${Commit}:$File" 2>$null
  $ok = ($LASTEXITCODE -eq 0)
  $ErrorActionPreference = $prima
  if ($ok) { $righe -join "`n" } else { $null }
}

function Get-Implementazione($Righe) {
  for ($i = 0; $i -lt $Righe.Count; $i++) { if ($Righe[$i] -match '^\s*implementation\b') { return $i } }
  -1
}

# la dichiarazione della classe: nomi dei membri di primo livello e antenato
function Get-Classe($Righe, [string]$Nome) {
  for ($i = 0; $i -lt $Righe.Count; $i++) {
    if ($Righe[$i] -notmatch "^\s+$Nome(<[^>]*>)?\s*=\s*(packed\s+)?(class|record)\b(\s+(sealed|abstract|helper))?\s*(\(([^)]*)\))?") { continue }
    $antenato = $Matches[7]
    if ($Righe[$i] -match '=\s*class\s+of\b' -or $Righe[$i] -match '=\s*class\s*(\([^)]*\))?\s*;') { continue }
    $membri = @()
    $livello = 1
    for ($j = $i + 1; $j -lt $Righe.Count -and $livello -gt 0; $j++) {
      $riga = $Righe[$j]
      if ($riga -match '=\s*(packed\s+)?(class|record)\b' -and $riga -notmatch '=\s*class\s+of\b' -and
        $riga -notmatch '=\s*class\s*(\([^)]*\))?\s*;') { $livello++; continue }
      if ($riga -match '^\s*end\s*;') { $livello--; continue }
      if ($livello -ne 1) { continue }
      if ($riga -match '^\s*(?:class\s+)?(?:procedure|function|property)\s+(\w+)') { $membri += $Matches[1] }
      elseif ($riga -match '^\s+(\w+(?:\s*,\s*\w+)*)\s*:\s*[^;()]+;\s*$') { $membri += ($Matches[1] -split '\s*,\s*') }
      elseif ($riga -match '^\s+(\w+)\s*=') { $membri += $Matches[1] }
    }
    return @{ Membri = @($membri | Sort-Object -Unique); Antenato = $antenato }
  }
  $null
}

# parametri e variabili della routine che comincia alla riga data, e la riga del suo `end;`
function Get-Routine($Righe, [int]$Inizio) {
  $fine = $Inizio
  while ($fine + 1 -lt $Righe.Count -and $Righe[$fine] -notmatch '^end;') { $fine++ }
  $locali = @()
  $testo = $Righe[$Inizio..$fine] -join "`n"
  foreach ($m in [regex]::Matches($testo, '(?<=[(;]\s*(?:const\s+|var\s+|out\s+)?)(\w+(?:\s*,\s*\w+)*)\s*:(?!=)')) {
    $locali += ($m.Groups[1].Value -split '\s*,\s*')
  }
  foreach ($m in [regex]::Matches($testo, '(?m)^\s*(?:var\s+)?(\w+(?:\s*,\s*\w+)*)\s*:(?!=)')) {
    $locali += ($m.Groups[1].Value -split '\s*,\s*')
  }
  foreach ($m in [regex]::Matches($testo, '\bvar\s+(\w+)')) { $locali += $m.Groups[1].Value }
  @{ Fine = $fine; Locali = $locali }
}

$Unita = @($Unita | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim().Replace('\', '/') } | Where-Object { $_ })
if ($Unita.Count -eq 0) {
  $intervallo = @($Base)
  if ($Testa) { $intervallo += $Testa }
  $Unita = @(git -C $radice diff --name-only $intervallo -- '*.pas')
}

$segnalazioni = 0
foreach ($file in $Unita) {
  $vecchio = Get-Git $Base $file
  if ($null -eq $vecchio) { continue }
  if ($Testa) { $nuovo = Get-Git $Testa $file }
  else {
    $percorso = Join-Path $radice $file
    $nuovo = if (Test-Path $percorso) { [IO.File]::ReadAllText($percorso) } else { $null }
  }
  if ($null -eq $nuovo) { continue }
  $prima = Get-Righe $vecchio
  $dopo = Get-Righe $nuovo
  $implPrima = Get-Implementazione $prima
  $implDopo = Get-Implementazione $dopo
  if ($implPrima -lt 0 -or $implDopo -lt 0) { continue }

  # routine libere di prima, con la riga della prima intestazione che non sia un forward
  $libere = @{}
  for ($i = $implPrima; $i -lt $prima.Count; $i++) {
    if ($prima[$i] -match '^(?:procedure|function)\s+(\w+)\b(?!\.)' -and $prima[$i] -notmatch '\bforward\b') {
      if (-not $libere.ContainsKey($Matches[1])) { $libere[$Matches[1]] = $i }
    }
  }
  if ($libere.Count -eq 0) { continue }

  # quelle diventate metodi
  $spostate = @()
  for ($i = $implDopo; $i -lt $dopo.Count; $i++) {
    if ($dopo[$i] -match '^class\s+(?:procedure|function)\s+(?:\w+\.)*?(\w+)\.(\w+)\b' -and $libere.ContainsKey($Matches[2])) {
      $spostate += [pscustomobject]@{ Classe = $Matches[1]; Nome = $Matches[2]; Riga = $i }
    }
  }
  if ($spostate.Count -eq 0) { continue }
  $nomiSpostati = @($spostate | ForEach-Object { $_.Nome })

  foreach ($gruppo in ($spostate | Group-Object Classe)) {
    $classe = Get-Classe $dopo $gruppo.Name
    if ($null -eq $classe) { "?  $file classe $($gruppo.Name) non trovata"; continue }
    if ($classe.Antenato -and $classe.Antenato -notmatch '^\s*(TObject|TInterfacedObject|I\w+)\s*(,|$)') {
      "C  $file $($gruppo.Name)($($classe.Antenato)): controllare i membri ereditati per " +
      (($gruppo.Group | ForEach-Object { $_.Nome } | Sort-Object -Unique) -join ', ')
    }
    $gia = Get-Classe $prima $gruppo.Name
    if ($null -eq $gia) { continue }
    $membri = @($gia.Membri | Where-Object { $nomiSpostati -notcontains $_ })
    if ($membri.Count -eq 0) { continue }
    $cerca = '(?i)(?<![\w.&])(' + ($membri -join '|') + ')\b'
    foreach ($s in $gruppo.Group) {
      $routine = Get-Routine $dopo $s.Riga
      for ($j = $s.Riga + 1; $j -le $routine.Fine; $j++) {
        foreach ($m in [regex]::Matches($dopo[$j], $cerca)) {
          if ($routine.Locali -contains $m.Value) { continue }
          "A  $file($($j + 1)) $($s.Classe).$($s.Nome): '$($m.Value)' ora e' il membro di $($s.Classe)"
          $segnalazioni++
        }
      }
    }
  }

  foreach ($nome in ($nomiSpostati | Sort-Object -Unique)) {
    $cerca = "(?i)(?<![\w.&])$nome\b"
    for ($i = $implPrima; $i -lt $libere[$nome]; $i++) {
      if ($prima[$i] -notmatch $cerca) { continue }
      if ($prima[$i] -match "^\s*(class\s+)?(procedure|function|constructor|destructor)\s+[\w\.]*\b$nome\b") { continue }
      "B  $file($($i + 1) di $Base) '$nome' usato prima della dichiarazione: $($prima[$i].Trim())"
      $segnalazioni++
    }
  }
}
"segnalazioni A/B: $segnalazioni in $($Unita.Count) unit"
if ($segnalazioni -gt 0) { exit 1 }
exit 0
