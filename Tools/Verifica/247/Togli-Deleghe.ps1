<#
  Issue #266 (ondata 7 del piano del residuo): toglie le deleghe lasciate da Converti-Renderer.ps1 -Delega, quando i file
  che chiamano la routine sono pochi (docs\PIANO_RESIDUO_A_CLASSI.md, par. 0.1: al massimo 5).

  Per ogni delega della unit (una routine dell'implementazione il cui corpo e' solo la chiamata al metodo con lo stesso
  nome della classe):
    - si contano i file che citano il nome e la unit (i .inc senza il secondo controllo);
    - oltre -MaxCallers la delega resta (RESTA ...);
    - resta anche se il nome e' dichiarato altrove (una routine libera o un metodo con lo stesso nome): la qualifica
      automatica sbaglierebbe (OMONIMO ...), si decide a mano;
    - altrimenti: nei chiamanti e nella unit `Nome`, `unit.Nome` e `@Nome` diventano `Classe.Nome` (mai in commenti e
      stringhe), e spariscono la dichiarazione dell'interfaccia (con il suo riquadro di commento) e la delega.

  Le copie per gioco della stessa unit si passano tutte insieme in -Unit (la classe ha lo stesso nome).

  Uso:
    powershell -NoProfile -File Tools\Verifica\247\Togli-Deleghe.ps1 -Unit IdTech1\Base\p_map.pas -Class TMapRoutines
      [-Names a,b] [-MaxCallers 5] [-CallerDirs IdTech1,Games,Tests] [-Root <radice>] [-Isolated <regex>] [-WhatIf]

  -Isolated (issue #273): regex sul percorso relativo dei file da ignorare del tutto (copie del vecchio codice nei
  test o in programmi a parte che dichiarano il nome per conto loro); chi lo usa controlla prima che quei file non
  chiamino la routine della unit con il nome nudo.
#>
param(
  [Parameter(Mandatory = $true)][string[]]$Unit,
  [Parameter(Mandatory = $true)][string]$Class,
  [string[]]$Names = @(),
  [int]$MaxCallers = 5,
  [string[]]$CallerDirs = @('IdTech1', 'Framework', 'Games', 'Strumenti', 'IdTech4', 'Tests'),
  [string]$Root = '',
  [string]$Isolated = '',
  [switch]$WhatIf
)
$ErrorActionPreference = 'Stop'
if ($Root -eq '') { $Root = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path }
$Unit = @($Unit | ForEach-Object { $_ -split ',' } | Where-Object { $_ -ne '' })
$Names = @($Names | ForEach-Object { $_ -split ',' } | Where-Object { $_ -ne '' })
$CallerDirs = @($CallerDirs | ForEach-Object { $_ -split ',' } | Where-Object { $_ -ne '' })

function Read-Source([string]$Path) {
  $bytes = [IO.File]::ReadAllBytes($Path)
  $bom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
  $skip = $(if ($bom) { 3 } else { 0 })
  # latin-1: ogni byte resta se stesso, anche nei sorgenti che non sono ne' ASCII ne' UTF-8
  @{ Text = [Text.Encoding]::GetEncoding(28591).GetString($bytes, $skip, $bytes.Length - $skip); Bom = $bom }
}
function Write-Source([string]$Path, [string]$Text, [bool]$Bom) {
  $preamble = if ($Bom) { [byte[]](0xEF, 0xBB, 0xBF) } else { [byte[]]@() }
  [IO.File]::WriteAllBytes($Path, [byte[]]($preamble + [Text.Encoding]::GetEncoding(28591).GetBytes($Text)))
}
# il testo con commenti, direttive e stringhe sostituiti da spazi: stessa lunghezza, stesse posizioni
$script:NotCode = New-Object Text.RegularExpressions.Regex("//[^\r\n]*|\{[^}]*\}|\(\*[\s\S]*?\*\)|'(?:[^'\r\n]|'')*'")
function Get-Mask([string]$Text) {
  $chars = $Text.ToCharArray()
  foreach ($m in $script:NotCode.Matches($Text)) {
    for ($i = $m.Index; $i -lt $m.Index + $m.Length; $i++) { if ($chars[$i] -ne "`r" -and $chars[$i] -ne "`n") { $chars[$i] = ' ' } }
  }
  New-Object string (, $chars)
}
function Get-Implementation([string]$Mask, [string]$Path) {
  $m = [regex]::Match($Mask, '(?m)^implementation\b')
  if (-not $m.Success) { throw "implementation non trovata in $Path" }
  $m.Index
}
# inizio della riga che contiene la posizione; fine della riga (compreso il fine riga)
function Get-LineStart([string]$Text, [int]$Index) { if ($Index -le 0) { return 0 }; $Text.LastIndexOf("`n", $Index - 1) + 1 }
function Get-LineEnd([string]$Text, [int]$Index) { $p = $Text.IndexOf("`n", $Index); if ($p -lt 0) { $Text.Length } else { $p + 1 } }

# le deleghe di una unit: nome, posizione e lunghezza
function Find-Delegates([string]$Mask, [int]$Implementation) {
  $pattern = '(?im)^(?:procedure|function)[ \t]+(\w+)\b[^\r\n]*(?:\r?\n[ \t]+[^\r\n]*)?\r?\nbegin[ \t]*\r?\n[ \t]+(?:Result[ \t]*:=[ \t]*)?' +
    [regex]::Escape($Class) + '\.\1\b[^\r\n]*;[ \t]*\r?\nend;[ \t]*(?:\r?\n|$)'
  foreach ($m in [regex]::Matches($Mask, $pattern)) {
    if ($m.Index -gt $Implementation) { @{ Name = $m.Groups[1].Value; Index = $m.Index; Length = $m.Length } }
  }
}
# le dichiarazioni dell'interfaccia di un nome, con il riquadro di commento sopra
function Find-Declarations([string]$Text, [string]$Mask, [int]$Implementation, [string]$Name) {
  foreach ($m in [regex]::Matches($Mask.Substring(0, $Implementation), "(?im)^(?:procedure|function)[ \t]+$Name\b")) {
    $depth = 0
    $end = -1
    for ($i = $m.Index; $i -lt $Implementation; $i++) {
      $c = $Mask[$i]
      if ($c -eq '(' -or $c -eq '[') { $depth++ }
      elseif ($c -eq ')' -or $c -eq ']') { $depth-- }
      elseif ($c -eq ';' -and $depth -eq 0) { $end = $i; break }
    }
    if ($end -lt 0) { throw "Dichiarazione di $Name senza fine" }
    while ($true) {
      $more = [regex]::Match($Mask.Substring($end + 1, $Implementation - $end - 1), '^\s*(overload|inline|stdcall|cdecl|register|pascal|safecall|static|deprecated)\b\s*;')
      if (-not $more.Success) { break }
      $end += $more.Length
    }
    $start = $m.Index
    # il riquadro: le righe // subito sopra, solo se sono un riquadro (//====)
    $top = $start
    $banner = $false
    while ($top -gt 0) {
      $previous = Get-LineStart $Text ($top - 1)
      $line = $Text.Substring($previous, $top - $previous)
      if ($line -notmatch '^//') { break }
      if ($line -match '^//={4}') { $banner = $true }
      $top = $previous
    }
    if ($banner) { $start = $top }
    $stop = Get-LineEnd $Text $end
    # la riga vuota che segue, se c'e'
    if ($stop -lt $Text.Length -and ($Text.Substring($stop) -match '^\r?\n')) { $stop += $Matches[0].Length }
    @{ Index = $start; Length = $stop - $start }
  }
}

$units = @{}
foreach ($u in $Unit) {
  $path = (Resolve-Path (Join-Path $Root $u)).Path
  $src = Read-Source $path
  $mask = Get-Mask $src.Text
  $implementation = Get-Implementation $mask $path
  $units[$path] = @{ Source = $src; Mask = $mask; Name = [IO.Path]::GetFileNameWithoutExtension($path); Delegates = @(Find-Delegates $mask $implementation) }
}
$unitName = @($units.Values)[0].Name
$all = @($units.Values | ForEach-Object { $_.Delegates } | ForEach-Object { $_.Name } | Sort-Object -Unique)
if ($Names.Count -gt 0) { $all = @($all | Where-Object { $Names -contains $_ }) }
if ($all.Count -eq 0) { Write-Output "Nessuna delega di $Class in $unitName"; return }

# gli altri file
$others = @{}
$probe = '\b(' + ($all -join '|') + ')\b'
foreach ($dir in $CallerDirs) {
  $folder = Join-Path $Root $dir
  if (-not (Test-Path $folder)) { continue }
  foreach ($file in (Get-ChildItem $folder -Recurse -Include *.pas, *.inc, *.dpr -File)) {
    if ($units.ContainsKey($file.FullName) -or $others.ContainsKey($file.FullName)) { continue }
    # i dati di prova sono .pas finti con i testi attesi: non sono chiamanti (salvo quando sono la radice stessa)
    if ($file.FullName.Substring($Root.Length) -match '(?i)^\\?Tests\\Data\\') { continue }
    # copie isolate (vecchio codice nei test, programmi a parte): dichiarano il nome per conto loro e non lo chiamano
    # dalla unit, quindi non sono ne' omonimi ne' chiamanti (issue #273)
    if ($Isolated -ne '' -and $file.FullName.Substring($Root.Length).TrimStart('\') -match $Isolated) { continue }
    $src = Read-Source $file.FullName
    if ($src.Text -notmatch $probe) { continue }
    $others[$file.FullName] = @{ Source = $src; Mask = (Get-Mask $src.Text); Include = ($file.Extension -eq '.inc') }
  }
}

$remove = New-Object System.Collections.Generic.List[string]
$callers = @{}
foreach ($name in $all) {
  $homonym = $null
  $found = New-Object System.Collections.Generic.List[string]
  foreach ($path in $others.Keys) {
    $other = $others[$path]
    if ([regex]::IsMatch($other.Mask, "(?im)^[ \t]*(?:class[ \t]+)?(?:procedure|function)[ \t]+(?:\w+\.)*$name\b[ \t]*[\(:;]")) {
      $homonym = $path
      break
    }
    if (-not [regex]::IsMatch($other.Mask, "(?i)(?<![\w.])(?:$unitName\.)?$name\b")) { continue }
    if (-not $other.Include -and -not [regex]::IsMatch($other.Mask, "(?i)(?<![\w.])$unitName\b")) { continue }
    $found.Add($path)
  }
  if ($homonym) { Write-Output ("OMONIMO {0}: dichiarato anche in {1}, la delega resta" -f $name, $homonym.Substring($Root.Length).TrimStart('\')); continue }
  if ($found.Count -gt $MaxCallers) { Write-Output ('RESTA   {0}: {1} file chiamanti (limite {2})' -f $name, $found.Count, $MaxCallers); continue }
  Write-Output ('TOLTA   {0}: {1} file chiamanti' -f $name, $found.Count)
  $remove.Add($name)
  foreach ($path in $found) { $callers[$path] = $true }
}
if ($remove.Count -eq 0 -or $WhatIf) { return }

# posizioni da sostituire: il nome (anche con la unit davanti) che non sia una dichiarazione
function Get-Qualifications([string]$Mask) {
  $pattern = "(?i)(?<![\w.])(?:$unitName\.)?(" + ($remove -join '|') + ')\b'
  # nei corpi dei metodi della classe il nome semplice e' gia' il metodo: il testo non si tocca
  $headers = @([regex]::Matches($Mask, '(?im)^(?:class[ \t]+)?(?:procedure|function|constructor|destructor)[ \t]+[\w.]+|^(?:initialization|finalization|begin)\b'))
  foreach ($m in [regex]::Matches($Mask, $pattern)) {
    $lineStart = Get-LineStart $Mask $m.Index
    if ($Mask.Substring($lineStart, $m.Index - $lineStart) -match '(?i)\b(procedure|function)[ \t]+$') { continue }
    $owner = ''
    foreach ($header in $headers) {
      if ($header.Index -gt $m.Index) { break }
      # il `begin` a colonna 0 di una routine appartiene alla sua intestazione
      if ($header.Value -ne 'begin') { $owner = $header.Value }
    }
    if ($owner -match "(?i)[ \t]$([regex]::Escape($Class))\.\w+$" -and $m.Value -notmatch '\.') { continue }
    @{ Index = $m.Index; Length = $m.Length; Text = "$Class." + $m.Groups[1].Value }
  }
}
function Edit-Text([string]$Text, $Edits) {
  $sb = New-Object Text.StringBuilder($Text)
  foreach ($e in @($Edits | Sort-Object { $_.Index } -Descending)) {
    [void]$sb.Remove($e.Index, $e.Length)
    [void]$sb.Insert($e.Index, [string]$e.Text)
  }
  $sb.ToString()
}

foreach ($path in $units.Keys) {
  $unitData = $units[$path]
  $text = $unitData.Source.Text
  $mask = $unitData.Mask
  $implementation = Get-Implementation $mask $path
  $edits = New-Object System.Collections.Generic.List[object]
  $gone = New-Object System.Collections.Generic.List[object]
  foreach ($delegate in $unitData.Delegates) {
    if ($remove -notcontains $delegate.Name) { continue }
    $start = $delegate.Index
    $stop = $start + $delegate.Length
    if ($stop -lt $text.Length -and ($text.Substring($stop) -match '^\r?\n')) { $stop += $Matches[0].Length }
    $gone.Add(@{ Index = $start; Length = $stop - $start; Text = '' })
  }
  foreach ($name in $remove) {
    foreach ($d in @(Find-Declarations $text $mask $implementation $name)) { $gone.Add(@{ Index = $d.Index; Length = $d.Length; Text = '' }) }
  }
  foreach ($q in @(Get-Qualifications $mask)) {
    $inside = $false
    foreach ($g in $gone) { if ($q.Index -ge $g.Index -and $q.Index -lt $g.Index + $g.Length) { $inside = $true; break } }
    if (-not $inside) { $edits.Add($q) }
  }
  foreach ($g in $gone) { $edits.Add($g) }
  Write-Source $path (Edit-Text $text $edits) $unitData.Source.Bom
}
foreach ($path in $callers.Keys) {
  $other = $others[$path]
  Write-Source $path (Edit-Text $other.Source.Text @(Get-Qualifications $other.Mask)) $other.Source.Bom
  Write-Output ('usi: ' + $path.Substring($Root.Length).TrimStart('\'))
}
Write-Output ('{0}: {1} deleghe tolte' -f $unitName, $remove.Count)
