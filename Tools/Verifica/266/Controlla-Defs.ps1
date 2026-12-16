# Uso (dalla radice): powershell -NoProfile -ExecutionPolicy Bypass -File Tools\Verifica\266\Controlla-Defs.ps1 -Map bin\Win32\Release\Doom\Doom32.map[,...]
# Controlla che ogni variabile della tabella delle opzioni (IdTech1\Base\m_defs.pas, e le righe 'location: nil' date da
# DelphiDoom.Engine.Configuration.Locations e dalle unit delle opzioni dei due renderer) sia grande quanto il tipo con cui la tabella la
# legge e la scrive: tInteger 4 byte (PInteger), tBoolean 1, tString un puntatore. Sola lettura.
#
# Perche': la tabella guarda la variabile con un puntatore senza tipo, quindi il compilatore non vede un 'byte' scritto
# come Integer. Finche' dopo la variabile c'era un buco di allineamento la scrittura cadeva li'; spostate le globali
# (issue #266, ondata 11: usegamma: byte seguito da TVideoRoutines.gammatable) la scrittura cancella la variabile dopo.
# La dimensione si legge dal file .map (distanza dal simbolo seguente dello stesso segmento): serve una build con il
# .map dettagliato, come quelle di Tools\build.bat. Uscita: 0 niente, 1 almeno una variabile troppo piccola.
# Non vede: variabili per le quali il .map non dice un simbolo seguente (ultima del segmento), nomi non trovati
# (scritti come NONTROVATO: di solito righe sotto {$IFDEF} di un altro gioco).
param(
  [Parameter(Mandatory = $true)][string[]]$Map
)
$ErrorActionPreference = 'Stop'
$radice = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$dimensioni = @{ tInteger = 4; tBoolean = 1; tString = 4 }

# le righe della tabella: nome, campo, variabile (o nil), tipo
$testo = [IO.File]::ReadAllText((Join-Path $radice 'IdTech1\Base\m_defs.pas'))
# issue #273: la variabile sta nel campo del suo tipo (integerlocation, cardinallocation, booleanlocation,
# stringlocation); una riga senza campo prende la variabile dal renderer (come la vecchia 'location: nil')
$campoTipo = @{ integer = 'tInteger'; cardinal = 'tInteger'; boolean = 'tBoolean'; string = 'tString' }
$righe = foreach ($m in [regex]::Matches($testo, "\(name:\s*'([^']*)';(?:\s*(\w+)location:\s*@?([\w\.\[\]]+);)?[^)]*?_type:\s*(t\w+)")) {
  $variabile = if ($m.Groups[3].Success) { $m.Groups[3].Value } else { 'nil' }
  [pscustomobject]@{ Nome = $m.Groups[1].Value; Campo = $m.Groups[2].Value; Variabile = $variabile; Tipo = $m.Groups[4].Value }
}
$esito = 0
# il campo deve essere quello del tipo della riga (lo controlla anche TEngineConfigurationRows all'avvio)
foreach ($r in $righe) {
  if ($r.Campo -and $campoTipo[$r.Campo] -ne $r.Tipo) {
    Write-Output "CAMPO $($r.Tipo) '$($r.Nome)': variabile in $($r.Campo)location"
    $esito = 1
  }
}
# le variabili delle righe 'location: nil', date dal composition root (issue #252, fetta 2): la tabella unica
# (Configuration.Locations: Add('riga', A<Gruppo>.<Campo>)) dice il campo di ogni riga, le quattro unit dei renderer
# (Result.<Campo> := @variabile nella funzione che da' il record del gruppo) dicono la variabile del campo
$campi = @{}
$t = [IO.File]::ReadAllText((Join-Path $radice 'IdTech1\Base\DelphiDoom.Engine.Configuration.Locations.pas'))
foreach ($m in [regex]::Matches($t, "Add\('([^']*)',\s*A(Software|OpenGl|Shared)\.(\w+)\)")) {
  $chiave = "$($m.Groups[2].Value).$($m.Groups[3].Value)"
  if (-not $campi.ContainsKey($chiave)) { $campi[$chiave] = @() }
  $campi[$chiave] += $m.Groups[1].Value
}
if ($campi.Count -eq 0) { throw 'Controlla-Defs: nessuna riga letta da DelphiDoom.Engine.Configuration.Locations.pas' }
$gruppi = @{ Software = 'Software'; Gl = 'OpenGl'; Shared = 'Shared' }
$luoghi = @{}
foreach ($file in 'IdTech1\Base\DelphiDoom.Engine.Configuration.SoftwareOptions.pas',
  'IdTech1\Base\DelphiDoom.Engine.Configuration.GlOptionReserve.pas',
  'IdTech1\OpenGl\Legacy\DelphiDoom.Engine.GlConfiguration.Options.pas',
  'IdTech1\OpenGl\Legacy\DelphiDoom.Engine.GlConfiguration.SoftwareOptionReserve.pas') {
  $gruppo = $null
  foreach ($riga in [IO.File]::ReadAllLines((Join-Path $radice $file))) {
    if ($riga -match '^class function \S+:\s*TEngine(Software|Gl|Shared)OptionLocations;') { $gruppo = $gruppi[$Matches[1]] }
    elseif ($gruppo -and $riga -match '^\s*Result\.(\w+)\s*:=\s*@([\w\.\[\]]+);') {
      foreach ($nome in $campi["$gruppo.$($Matches[1])"]) {
        if (-not $luoghi.ContainsKey($nome)) { $luoghi[$nome] = @() }
        $luoghi[$nome] += $Matches[2]
      }
    }
  }
}

foreach ($fileMap in ($Map | ForEach-Object { $_ -split ',' } | Where-Object { $_ })) {
  Write-Output "=== $fileMap"
  # una string e' un puntatore: 8 byte negli eseguibili a 64 bit (bin\Win64\...)
  $dimensioni['tString'] = if ($fileMap -match 'Win64') { 8 } else { 4 }
  # i simboli pubblici: indirizzo -> nomi, poi in ordine di indirizzo per segmento
  $perIndirizzo = @{}
  foreach ($riga in [IO.File]::ReadLines((Resolve-Path $fileMap).Path)) {
    if ($riga -match '^\s([0-9A-F]{4}):([0-9A-F]{8})\s{7}(\S+)$') {
      $chiave = "$($Matches[1]):$($Matches[2])"
      if (-not $perIndirizzo.ContainsKey($chiave)) { $perIndirizzo[$chiave] = New-Object System.Collections.Generic.HashSet[string] }
      [void]$perIndirizzo[$chiave].Add($Matches[3])
    }
  }
  $ordinati = $perIndirizzo.Keys | Sort-Object
  # nome corto (l'ultima parte) -> simboli con spazio e simbolo seguente
  $perNome = @{}
  for ($i = 0; $i -lt $ordinati.Count; $i++) {
    $spazio = -1
    $seguente = ''
    if ($i + 1 -lt $ordinati.Count -and $ordinati[$i + 1].Substring(0, 4) -eq $ordinati[$i].Substring(0, 4)) {
      $spazio = [Convert]::ToInt64($ordinati[$i + 1].Substring(5), 16) - [Convert]::ToInt64($ordinati[$i].Substring(5), 16)
      $seguente = @($perIndirizzo[$ordinati[$i + 1]])[0]
    }
    foreach ($nome in $perIndirizzo[$ordinati[$i]]) {
      $corto = ($nome -split '\.')[-1]
      if (-not $perNome.ContainsKey($corto)) { $perNome[$corto] = @() }
      $perNome[$corto] += [pscustomobject]@{ Nome = $nome; Spazio = $spazio; Seguente = $seguente }
    }
  }
  $visti = @{}
  foreach ($r in $righe) {
    if (-not $dimensioni.ContainsKey($r.Tipo)) { continue }
    $variabili = if ($r.Variabile -eq 'nil') { $luoghi[$r.Nome] } else { @($r.Variabile) }
    foreach ($variabile in $variabili) {
      if (-not $variabile -or $variabile -match '\[') { continue }
      $parti = $variabile -split '\.'
      $simboli = @($perNome[$parti[-1]] | Where-Object { $_ })
      # 'unit.nome' o 'TClasse.nome': solo i simboli che finiscono cosi'
      if ($parti.Count -gt 1) { $simboli = @($simboli | Where-Object { $_.Nome -like "*$variabile" -or $_.Nome -like "$($parti[0]).*.$($parti[-1])" }) }
      if (-not $simboli) {
        Write-Output "NONTROVATO $($r.Tipo) $($r.Nome) $variabile"
        continue
      }
      foreach ($s in $simboli) {
        if ($s.Spazio -ge 0 -and $s.Spazio -lt $dimensioni[$r.Tipo] -and -not $visti.ContainsKey($s.Nome)) {
          $visti[$s.Nome] = $true
          Write-Output "PICCOLA $($r.Tipo) '$($r.Nome)' $($s.Nome): $($s.Spazio) byte prima di $($s.Seguente)"
          $esito = 1
        }
      }
    }
  }
}
exit $esito
