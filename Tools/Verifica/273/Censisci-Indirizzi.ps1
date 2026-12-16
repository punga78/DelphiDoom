<#
  Issue #273 (parte 3): censimento delle deleghe storiche il cui indirizzo viene preso (`@Nome`). Sola lettura.

  Una delega e' una routine dell'implementazione il cui corpo e' solo la chiamata al metodo con lo stesso nome della
  classe (lo stesso schema di Tools\Verifica\247\Togli-Deleghe.ps1). Per ogni delega con almeno un `@Nome` fuori dalla
  sua unit si scrive una riga con:
    - Unit, Classe, Nome, numero di siti `@Nome` e di file;
    - Tabella: dove va l'indirizzo (script = ATable.Add/Result[..] := , azione = DEH_AddAction, console = C_AddCmd,
      variabile = assegnazione a una variabile procedurale, confronto = `=`/`<>` con l'indirizzo, altro);
    - Statico: il metodo della classe e' `static` (senza, `@TClasse.Metodo` passerebbe un Self nascosto);
    - Firma: la lista dei parametri e il risultato della delega e del metodo sono uguali (spazi e maiuscole esclusi);
    - Vincolo: PROTETTA se un sito sta in una unit che questo lavoro non tocca (-Protected), CONFRONTO se l'indirizzo
      e' confrontato, STATICO/FIRMA se il metodo non va bene, altrimenti libera.

  Uso (dalla radice): powershell -NoProfile -File Tools\Verifica\273\Censisci-Indirizzi.ps1 [-Csv file]
#>
param(
  [string]$Csv = '',
  [string]$Protected = '(?i)\\(p_saveg|sv_save|d_delphi)\.pas$',
  [string[]]$CallerDirs = @('IdTech1', 'Framework', 'Games', 'Strumenti', 'IdTech4', 'Tests', 'Tools')
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$notCode = New-Object Text.RegularExpressions.Regex("//[^\r\n]*|\{[^}]*\}|\(\*[\s\S]*?\*\)|'(?:[^'\r\n]|'')*'")
function Get-Mask([string]$Text) {
  $chars = $Text.ToCharArray()
  foreach ($m in $notCode.Matches($Text)) {
    for ($i = $m.Index; $i -lt $m.Index + $m.Length; $i++) { if ($chars[$i] -ne "`r" -and $chars[$i] -ne "`n") { $chars[$i] = ' ' } }
  }
  New-Object string (, $chars)
}
function Get-Normal([string]$Text) { ($Text -replace '\s+', '').ToLowerInvariant() }

$files = foreach ($dir in $CallerDirs) {
  $folder = Join-Path $root $dir
  if (Test-Path $folder) {
    Get-ChildItem $folder -Recurse -Include *.pas, *.inc, *.dpr -File |
      Where-Object { $_.FullName.Substring($root.Length) -notmatch '(?i)^\\?Tests\\Data\\' }
  }
}
$masks = @{}
foreach ($f in $files) { $masks[$f.FullName] = Get-Mask ([IO.File]::ReadAllText($f.FullName, [Text.Encoding]::GetEncoding(28591))) }

# le deleghe di IdTech1: nome, classe, intestazione
$delegates = New-Object System.Collections.Generic.List[object]
$pattern = '(?im)^(procedure|function)[ \t]+(\w+)\b([^\r\n]*(?:\r?\n[ \t]+[^\r\n]*)?)\r?\nbegin[ \t]*\r?\n[ \t]+(?:Result[ \t]*:=[ \t]*)?(T\w+)\.\2\b[^\r\n]*;[ \t]*\r?\nend;'
foreach ($path in $masks.Keys) {
  if ($path.Substring($root.Length) -notmatch '(?i)^\\?IdTech1\\' -or $path -notmatch '\.pas$') { continue }
  $mask = $masks[$path]
  $impl = [regex]::Match($mask, '(?m)^implementation\b')
  if (-not $impl.Success) { continue }
  foreach ($m in [regex]::Matches($mask, $pattern)) {
    if ($m.Index -lt $impl.Index) { continue }
    $class = $m.Groups[4].Value
    $name = $m.Groups[2].Value
    # il metodo nella dichiarazione della classe (stessa unit)
    $decl = [regex]::Match($mask, "(?is)\bclass[ \t]+(procedure|function)[ \t]+$name\b\s*((?:\([^)]*\))?\s*(?::\s*[\w.]+)?)\s*;((?:\s*(?:static|overload|inline|stdcall|cdecl|register|deprecated)\s*;)*)")
    $static = $decl.Success -and $decl.Groups[3].Value -match '(?i)static'
    $same = $false
    if ($decl.Success) {
      $delegateHeader = Get-Normal ([regex]::Match($m.Groups[3].Value, '^\s*((?:\([^)]*\))?\s*(?::\s*[\w.]+)?)\s*;').Groups[1].Value)
      $methodHeader = Get-Normal $decl.Groups[2].Value
      $same = ($delegateHeader.TrimEnd(';') -eq $methodHeader.TrimEnd(';'))
    }
    $delegates.Add([pscustomobject]@{ Unit = $path.Substring($root.Length + 1); Class = $class; Name = $name; Static = $static; Same = $same })
  }
}

$rows = foreach ($d in $delegates) {
  $sites = 0
  $siteFiles = New-Object System.Collections.Generic.HashSet[string]
  $kinds = New-Object System.Collections.Generic.HashSet[string]
  $guarded = New-Object System.Collections.Generic.HashSet[string]
  $probe = New-Object Text.RegularExpressions.Regex("(?i)@(?:\w+\.)?$($d.Name)\b(?!\s*\.)")
  foreach ($path in $masks.Keys) {
    $mask = $masks[$path]
    if ($mask.IndexOf($d.Name, [StringComparison]::OrdinalIgnoreCase) -lt 0) { continue }
    foreach ($m in $probe.Matches($mask)) {
      # `@TAltraClasse.Nome` non e' la delega
      if ($m.Value -match '\.' -and $m.Value -notmatch "(?i)^@\w+\.$($d.Name)$") { continue }
      if ($m.Value -match '(?i)^@(T\w+)\.' -and $Matches[1] -ne $d.Class) { continue }
      if ($m.Value -match '(?i)^@(T\w+)\.') { continue }
      $sites++
      [void]$siteFiles.Add($path)
      if ($path -match $Protected) { [void]$guarded.Add([IO.Path]::GetFileName($path)) }
      $lineStart = $mask.LastIndexOf("`n", [Math]::Max(0, $m.Index - 1)) + 1
      $lineEnd = $mask.IndexOf("`n", $m.Index); if ($lineEnd -lt 0) { $lineEnd = $mask.Length }
      $line = $mask.Substring($lineStart, $lineEnd - $lineStart)
      $before = $mask.Substring($lineStart, $m.Index - $lineStart)
      $after = $mask.Substring($m.Index + $m.Length, $lineEnd - $m.Index - $m.Length)
      if ($before -match '(=|<>)\s*$' -and $before -notmatch ':=\s*$' -or $after -match '^\s*(=|<>)') { [void]$kinds.Add('confronto') }
      elseif ($line -match '(?i)\.Add\(|Result\[') { [void]$kinds.Add('script') }
      elseif ($line -match '(?i)DEH_AddAction') { [void]$kinds.Add('azione') }
      elseif ($line -match '(?i)C_AddCmd') { [void]$kinds.Add('console') }
      elseif ($before -match ':=\s*$') { [void]$kinds.Add('variabile') }
      else { [void]$kinds.Add('altro') }
    }
  }
  if ($sites -eq 0) { continue }
  $constraint = if ($guarded.Count) { 'PROTETTA ' + (@($guarded) -join ',') }
    elseif ($kinds.Contains('confronto')) { 'CONFRONTO' }
    elseif (-not $d.Static) { 'STATICO' }
    elseif (-not $d.Same) { 'FIRMA' }
    else { '' }
  [pscustomobject]@{
    Unit = $d.Unit; Class = $d.Class; Name = $d.Name; Sites = $sites; Files = $siteFiles.Count
    Kind = (@($kinds) | Sort-Object) -join ','; Static = $d.Static; Same = $d.Same; Constraint = $constraint
  }
}
$rows = @($rows | Sort-Object Unit, Name)
if ($Csv) { $rows | Export-Csv -NoTypeInformation -Encoding UTF8 $Csv }
$rows | Format-Table -AutoSize | Out-String -Width 250
Write-Output ('Deleghe prese per indirizzo (per unit): {0}; nomi: {1}' -f $rows.Count, (@($rows.Name | Sort-Object -Unique)).Count)
$rows | Group-Object Constraint | ForEach-Object { Write-Output ('  vincolo "{0}": {1}' -f $_.Name, $_.Count) }
$rows | ForEach-Object { $_.Kind -split ',' } | Group-Object | ForEach-Object { Write-Output ('  tabella {0}: {1}' -f $_.Name, $_.Count) }
