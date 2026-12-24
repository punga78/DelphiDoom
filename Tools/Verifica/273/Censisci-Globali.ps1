<#
  Censimento delle variabili globali (issue #273): nomi dei blocchi `var`/`threadvar` a livello di unit
  (interface e implementation) nei sorgenti del repository, divisi per motivo e per cartella.
  SOLA LETTURA: non modifica nulla.

  Criterio (come il par. 1.1 di docs\PIANO_RESIDUO_A_CLASSI.md):
    - git ls-files dei .pas; esclusi Tests, Tools, Reference, Framework\Scripting\PascalScript, dglOpenGL, SynEdit;
    - commenti e stringhe tolti prima di contare;
    - non si contano class var, campi, costanti tipizzate scrivibili ne' i var locali delle routine;
    - i .inc sono esclusi (i loro var sono locali di routine);
    - si contano i nomi distinti per file (le varianti in rami {$IF} valgono una).

  Motivo (priorita' in quest'ordine, un nome ha un solo motivo):
    deh        unit dei testi modificabili da DeHackEd
    indirizzo  il nome compare come @nome nelle tabelle delle impostazioni (m_defs, Locations, Configuration)
    iniziale   inizializzata a un valore (`= ...`)
    tabella    array a dimensione fissa
    gestito    string, interfaccia, array dinamico, lista, variante
    oggetto    istanza di classe o record con tipo T...
    puntatore  tipo P... o ^...
    scalare    tutto il resto (stato semplice: integer, boolean, fixed_t...)  <- le piu' "aperte"

  Uso:  powershell -File Tools\Verifica\273\Censisci-Globali.ps1 [-Csv percorso.csv]
#>
param([string]$Csv = '')

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
Set-Location $root

$escludi = '^(Tests/|Tools/|Reference/|Framework/Scripting/PascalScript/|Strumenti/DD_IDE/SynEdit)|dglOpenGL\.pas$'
$files = git ls-files '*.pas' | Where-Object { $_ -notmatch $escludi }

$dehUnits = @('d_englsh', 'h_strings', 'xn_strings', 'dstrings', 'd_englsh_h', 'd_englsh_x')

# nomi legati per indirizzo: @nome nelle tabelle delle impostazioni
$addressFiles = $files | Where-Object { $_ -match '(^|/)m_defs\.pas$|Locations|Configuration\.(Defaults|GlOptionReserve|SoftwareOptions|Global|Rows|Table)' }
$address = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
foreach ($f in $addressFiles) {
  $t = [IO.File]::ReadAllText((Join-Path $root $f))
  foreach ($m in [regex]::Matches($t, '@\s*([A-Za-z_]\w*)')) { [void]$address.Add($m.Groups[1].Value) }
}

$reBlock = [regex]'\{[^}]*\}'
$reParen = [regex]'\(\*.*?\*\)'
$reLine = [regex]'//[^\r\n]*'
$reStr = [regex]"'(?:[^'\r\n]|'')*'"
$reDecl = [regex]'^\s*([A-Za-z_]\w*(?:\s*,\s*[A-Za-z_]\w*)*)\s*:(?!=)\s*(.*)$'

function Get-Reason([string]$name, [string]$unit, [string]$type) {
  if ($dehUnits -contains $unit) { return 'deh' }
  if ($address.Contains($name)) { return 'indirizzo' }
  if ($type -match '=\s*\S') { return 'iniziale' }
  if ($type -match 'array\s*\[') { return 'tabella' }
  if ($type -match '\b(string|AnsiString|WideString|UnicodeString|Variant|TArray|TStrings|TStringList|TList|TObjectList|TDictionary|TStack|TQueue)\b|array\s+of\b|\bI[A-Z]\w+') { return 'gestito' }
  if ($type -match '^\s*\^|^\s*P[A-Z_a-z]\w*\s*[;=]|^\s*P[A-Z]') { return 'puntatore' }
  if ($type -match '^\s*T[A-Z]\w+') { return 'oggetto' }
  return 'scalare'
}

$rows = New-Object System.Collections.Generic.List[object]
foreach ($f in $files) {
  $text = [IO.File]::ReadAllText((Join-Path $root $f))
  $text = $reBlock.Replace($text, ' ')
  $text = $reParen.Replace($text, ' ')
  $text = $reLine.Replace($text, '')
  $text = $reStr.Replace($text, "''")
  $lines = $text -split "`r?`n"
  $unit = [IO.Path]::GetFileNameWithoutExtension($f)
  $section = 'pre'; $inRoutine = $false; $inVar = $false
  $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
  # un blocco var e' provvisorio finche' non si vede cosa lo segue: se e' un `begin`/`asm` a colonna 0 era
  # locale a una routine (anche quando la routine ha due corpi alternativi in {$IFDEF}/{$ELSE}), altrimenti e' globale
  $pending = New-Object System.Collections.Generic.List[object]
  $commit = {
    foreach ($p in $pending) {
      if ($seen.Add($p.Name)) {
        $rows.Add([pscustomobject]@{
            File = $f; Unit = $unit; Area = ($f -split '/')[0]; Sub = (($f -split '/')[0..1] -join '/')
            Name = $p.Name; Reason = (Get-Reason $p.Name $unit $p.Type) })
      }
    }
    $pending.Clear()
  }
  # una dichiarazione puo' stare su piu' righe (`a, b,` e a capo): la riga di soli nomi che finisce con la
  # virgola si unisce alle successive, altrimenti si contavano solo i nomi dell'ultima
  $carry = ''
  foreach ($line in $lines) {
    if ($carry) { $line = "$carry $($line.TrimStart())"; $carry = '' }
    if ($line -match '^\s*((var|threadvar)\s+)?([A-Za-z_]\w*\s*,\s*)+$') { $carry = $line.TrimEnd(); continue }
    if ($line -match '^\s*interface\s*$') { & $commit; $section = 'intf'; $inVar = $false; continue }
    if ($line -match '^\s*implementation\s*$') { & $commit; $section = 'impl'; $inVar = $false; continue }
    if ($line -match '^(initialization|finalization)\b') { break }
    if ($section -eq 'pre') { continue }
    if ($inVar -and $line -match '^(begin|asm)\b') { $pending.Clear(); $inVar = $false; $inRoutine = $true; continue }
    if ($line -match '^(class\s+)?(function|procedure|constructor|destructor)\b') {
      & $commit
      if ($section -eq 'impl' -and $line -notmatch '\b(forward|external)\b') { $inRoutine = $true }
      $inVar = $false; continue
    }
    if ($inRoutine) { if ($line -match '^end\s*[;.]') { $inRoutine = $false }; continue }
    if ($line -match '^(var|threadvar)\b\s*(.*)$') {
      $inVar = $true
      $rest = $Matches[2]
      if ($rest) { $m = $reDecl.Match($rest); if ($m.Success) { $line = $rest } else { continue } } else { continue }
    }
    elseif ($line -match '^(const|type|resourcestring|uses|label|exports)\b') { & $commit; $inVar = $false; continue }
    if ($inVar) {
      $m = $reDecl.Match($line)
      if (-not $m.Success) { continue }
      $type = $m.Groups[2].Value
      foreach ($n in ($m.Groups[1].Value -split '\s*,\s*')) {
        $n = $n.Trim()
        if ($n) { $pending.Add([pscustomobject]@{ Name = $n; Type = $type }) }
      }
    }
  }
  & $commit
}

"Globali (var/threadvar a livello di unit) nei .pas del repository: {0} in {1} unit" -f $rows.Count, @($rows | Select-Object -ExpandProperty File -Unique).Count
""
"--- per motivo (tutto il repository)"
$rows | Group-Object Reason | Sort-Object Count -Descending | ForEach-Object { '{0,-10} {1,6}' -f $_.Name, $_.Count }
""
"--- per area"
$rows | Group-Object Area | Sort-Object Count -Descending | ForEach-Object { '{0,-12} {1,6}' -f $_.Name, $_.Count }
""
"--- IdTech1: per motivo"
$id1 = $rows | Where-Object { $_.Area -eq 'IdTech1' }
$id1 | Group-Object Reason | Sort-Object Count -Descending | ForEach-Object { '{0,-10} {1,6}' -f $_.Name, $_.Count }
"IdTech1 totale: $($id1.Count)"
""
"--- IdTech1: per sottocartella"
$id1 | Group-Object Sub | Sort-Object Count -Descending | ForEach-Object { '{0,-28} {1,6}' -f $_.Name, $_.Count }
""
"--- le 30 unit con piu' globali"
$rows | Group-Object File | Sort-Object Count -Descending | Select-Object -First 30 | ForEach-Object { '{0,5}  {1}' -f $_.Count, $_.Name }
""
"--- scalari e oggetti (le piu' 'aperte'): le 20 unit"
$rows | Where-Object { $_.Reason -in 'scalare', 'oggetto', 'puntatore' } | Group-Object File | Sort-Object Count -Descending | Select-Object -First 20 | ForEach-Object { '{0,5}  {1}' -f $_.Count, $_.Name }
if ($Csv) { $rows | Export-Csv -Path $Csv -NoTypeInformation -Encoding UTF8; "CSV: $Csv" }
