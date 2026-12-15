# Uso (dalla radice): powershell -NoProfile -ExecutionPolicy Bypass -File Tools\Verifica\252\Censisci-OpenGl.ps1 [-Csv <file>]
# Censimento delle direttive che nominano il define OPENGL (issue #252, un solo eseguibile per gioco). Sola lettura.
#
# Regola di conteggio (docs\EXE_UNICO.md, par. 1.1):
# - file .pas, .inc e .dpr del repository, esclusi Reference, .claude, bin, dcu, __history, Tests e Tools;
# - "apertura" = una riga {$IFDEF ..}, {$IFNDEF ..} o {$IF ..} la cui condizione nomina OPENGL; le {$ELSE}/{$ELSEIF}
#   che le appartengono contano come "rami" a parte, le {$ENDIF}/{$IFEND} non contano;
# - una direttiva scritta in mezzo a una riga di codice non e' vista (nel repository non ce ne sono a OPENGL);
# - "righe nei rami" = righe non vuote dentro almeno un ramo che nomina OPENGL.
# Ogni apertura e' classificata dal punto in cui sta: uses (clausola uses), tipo (dentro un record o una classe:
# campi, class var, dichiarazioni di metodi), corpo (dentro begin..end di una routine), decl-intf / decl-impl
# (dichiarazioni a livello di unit nella sezione interface / implementation). La classificazione e' lessicale
# (begin/case/try/asm/record/class/interface/end), non un compilatore: va bene per contare, non per riscrivere.
param(
  [string]$Csv
)
$ErrorActionPreference = 'Stop'
$radice = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$file = Get-ChildItem -Path $radice -Recurse -Include *.pas, *.inc, *.dpr -File |
  Where-Object { $_.FullName.Substring($radice.Length) -notmatch '\\(Reference|\.claude|bin|dcu|__history|Tests|Tools)\\' }

$aperture = New-Object System.Collections.Generic.List[object]
$perFile = New-Object System.Collections.Generic.List[object]
foreach ($f in $file) {
  $righe = [IO.File]::ReadAllLines($f.FullName)
  $relativo = $f.FullName.Substring($radice.Length).TrimStart('\')
  $condizioni = New-Object System.Collections.Stack
  $blocchi = New-Object System.Collections.Generic.List[string]
  $inImplementazione = $f.Extension -eq '.inc'
  $inUses = $false
  $inCommento = $false
  $nAperture = 0; $nRami = 0; $nRigheRamo = 0
  for ($i = 0; $i -lt $righe.Length; $i++) {
    $t = $righe[$i].TrimStart()
    if ($t -match '^\{\$(IFDEF|IFNDEF|IF)\s+(.*)$') {
      $opengl = $Matches[2] -match '\bOPENGL\b'
      $condizioni.Push($opengl)
      if ($opengl) {
        $nAperture++
        $categoria = if ($inUses) { 'uses' } elseif ($blocchi.Contains('codice')) { 'corpo' } elseif ($blocchi.Count -gt 0) { 'tipo' } elseif ($inImplementazione) { 'decl-impl' } else { 'decl-intf' }
        $aperture.Add([pscustomobject]@{ File = $relativo; Riga = $i + 1; Categoria = $categoria; Direttiva = $t })
      }
      continue
    }
    if ($t -match '^\{\$(ELSE|ELSEIF)') { if ($condizioni.Count -gt 0 -and $condizioni.Peek()) { $nRami++ }; continue }
    if ($t -match '^\{\$(ENDIF|IFEND)') { if ($condizioni.Count -gt 0) { [void]$condizioni.Pop() }; continue }
    if ($t -match '^\{\$') { continue }
    $dentro = $false
    foreach ($c in $condizioni) { if ($c) { $dentro = $true; break } }
    if ($dentro -and $t -ne '') { $nRigheRamo++ }

    # testo senza commenti e stringhe, per riconoscere uses e blocchi
    $s = $righe[$i]
    if ($inCommento) { $k = $s.IndexOf('}'); if ($k -ge 0) { $s = $s.Substring($k + 1); $inCommento = $false } else { continue } }
    $s = [regex]::Replace($s, "'[^']*'", "''")
    $s = [regex]::Replace($s, '\{[^}]*\}', ' ')
    $s = [regex]::Replace($s, '\(\*.*?\*\)', ' ')
    $k = $s.IndexOf('//'); if ($k -ge 0) { $s = $s.Substring(0, $k) }
    $k = $s.IndexOf('{'); if ($k -ge 0) { $s = $s.Substring(0, $k); $inCommento = $true }
    $s = $s.ToLower()
    if ($s.Trim() -eq 'interface') { continue }
    if ($s -match '^\s*implementation\b') { $inImplementazione = $true; $blocchi.Clear(); continue }
    if ($s -match '^\s*uses\b') { $inUses = $true }
    if ($inUses) { if ($s -match ';') { $inUses = $false }; continue }
    foreach ($m in [regex]::Matches($s, '\b(begin|case|try|asm|record|class|interface|end)\b')) {
      $w = $m.Value
      if ($w -eq 'end') { if ($blocchi.Count -gt 0) { $blocchi.RemoveAt($blocchi.Count - 1) } }
      elseif ($w -in 'begin', 'try', 'asm') { $blocchi.Add('codice') }
      elseif ($w -eq 'case') { if ($blocchi.Contains('codice')) { $blocchi.Add('codice') } }
      elseif ($s -match "\b$w\s*(\(|$|\s)" -and $s -notmatch "\b$w\s*(of|function|procedure|var)\b" -and $s -notmatch "$w\s*;") { $blocchi.Add('tipo') }
    }
  }
  if ($nAperture -gt 0) {
    $perFile.Add([pscustomobject]@{ File = $relativo; Aperture = $nAperture; Rami = $nRami; RigheNeiRami = $nRigheRamo; Righe = $righe.Length })
  }
}

if ($Csv) { $aperture | Export-Csv -Path $Csv -NoTypeInformation -Delimiter ';' -Encoding UTF8 }
"Totale: {0} file, {1} aperture, {2} rami ELSE, {3} righe nei rami" -f $perFile.Count, $aperture.Count,
  ($perFile | Measure-Object Rami -Sum).Sum, ($perFile | Measure-Object RigheNeiRami -Sum).Sum
''
'Per cartella (aperture per categoria):'
$aperture | Group-Object { ($_.File -split '\\')[0..1] -join '\' } | Sort-Object Name | ForEach-Object {
  $categorie = ($_.Group | Group-Object Categoria | Sort-Object Name | ForEach-Object { "$($_.Name)=$($_.Count)" }) -join ' '
  "  {0,-24} file={1,3} aperture={2,4}  {3}" -f $_.Name, @($_.Group | Select-Object -Unique File).Count, $_.Count, $categorie
}
''
'Per file:'
$perFile | Sort-Object Aperture -Descending | ForEach-Object {
  "  {0,-64} aperture={1,3} rami={2,3} righe nei rami={3,5} righe={4,5}" -f $_.File, $_.Aperture, $_.Rami, $_.RigheNeiRami, $_.Righe
}
