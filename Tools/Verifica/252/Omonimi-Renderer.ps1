# Uso (dalla radice): powershell -NoProfile -ExecutionPolicy Bypass -File Tools\Verifica\252\Omonimi-Renderer.ps1 [-Gioco Doom|Heretic|Hexen|Strife]
# Nomi dichiarati nella sezione interface di due unit diverse, una che entra solo nell'eseguibile software e una che
# entra solo in quello OpenGL (issue #252). Sola lettura.
#
# Perche': oggi un nome come I_SetPalette e' risolto dalla clausola uses ({$IFDEF OPENGL} gl_main {$ELSE} i_video):
# in un eseguibile unico le due unit sono collegate insieme e una unit che le nomina tutte e due lega, senza errore
# ne' avviso, quella che viene per ultima nella sua uses (oppure non compila se ne nomina una sola e il ramo che la
# nominava sparisce). Ogni riga e' una fetta da fare
# prima di unire i due .dpr. Le unit si leggono dai due .dpr del gioco; i nomi sono quelli di primo livello
# (routine libere, variabili, costanti, tipi), non i membri delle classi (che si chiamano qualificati). Delle unit comuni ai
# due programmi contano i nomi dichiarati in un ramo {$IFDEF OPENGL} o {$IFNDEF OPENGL} (segnati [ramo]); un nome
# dichiarato nei due rami della stessa unit (per esempio fullscreen: boolean o integer) e' elencato a parte.
# Uscita: 0 nessun omonimo, 1 almeno uno.
param(
  [ValidateSet('Doom', 'Heretic', 'Hexen', 'Strife')][string[]]$Gioco = @('Doom', 'Heretic', 'Hexen', 'Strife')
)
$ErrorActionPreference = 'Stop'
$radice = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path

function Get-DprUnits([string]$APath) {
  $cartella = Split-Path $APath
  $unit = @{}
  foreach ($m in [regex]::Matches([IO.File]::ReadAllText($APath), "(?m)^\s+([\w\.]+)\s+in\s+'([^']+)'")) {
    $unit[$m.Groups[1].Value] = [IO.Path]::GetFullPath((Join-Path $cartella $m.Groups[2].Value))
  }
  $unit
}

function Add-Name($ANames, [string]$AName, [string]$ABranch) {
  $chiave = $AName.ToLower()
  if (-not $ANames.ContainsKey($chiave)) { $ANames[$chiave] = New-Object System.Collections.Generic.HashSet[string] }
  [void]$ANames[$chiave].Add($ABranch)
}

function Get-InterfaceNames([string]$APath) {
  $testo = [IO.File]::ReadAllText($APath)
  $testo = [regex]::Replace($testo, '\{[^$][^}]*\}|\(\*.*?\*\)', ' ', 'Singleline')
  $testo = [regex]::Replace($testo, '//[^\r\n]*', ' ')
  $testo = [regex]::Replace($testo, "'[^']*'", "''")
  $inizio = [regex]::Match($testo, '(?im)^\s*interface\s*$')
  $fine = [regex]::Match($testo, '(?im)^\s*implementation\s*$')
  # nome -> elenco dei rami in cui e' dichiarato: 'comune' (fuori da ogni ramo OPENGL), 'software', 'opengl'
  $nomi = @{}
  if (-not $inizio.Success -or -not $fine.Success) { return , $nomi }
  $sezione = ''
  $profondita = 0
  $condizioni = New-Object System.Collections.Generic.List[string]
  foreach ($riga in ($testo.Substring($inizio.Index, $fine.Index - $inizio.Index) -split "`r?`n")) {
    $l = $riga.TrimEnd()
    $d = $l.TrimStart()
    if ($d -match '^\{\$(IFDEF|IFNDEF|IF)\s+([^}]*)\}') {
      $tipo = $Matches[1].ToUpper(); $espressione = $Matches[2]
      if ($espressione -notmatch '\bOPENGL\b') { $condizioni.Add('altro') }
      elseif ($tipo -eq 'IFDEF' -or ($tipo -eq 'IF' -and $espressione -notmatch 'NOT\s+DEFINED\s*\(\s*OPENGL')) { $condizioni.Add('opengl') }
      else { $condizioni.Add('software') }
      $l = $d.Substring($d.IndexOf('}') + 1)
      if ($l.Trim() -eq '') { continue }
    }
    elseif ($d -match '^\{\$(ELSE|ELSEIF)') {
      if ($condizioni.Count -gt 0) {
        $ultimo = $condizioni[$condizioni.Count - 1]
        if ($ultimo -eq 'opengl') { $condizioni[$condizioni.Count - 1] = 'software' }
        elseif ($ultimo -eq 'software') { $condizioni[$condizioni.Count - 1] = 'opengl' }
      }
      $l = $d.Substring($d.IndexOf('}') + 1)
      if ($l.Trim() -eq '') { continue }
    }
    elseif ($d -match '^\{\$(ENDIF|IFEND)') { if ($condizioni.Count -gt 0) { $condizioni.RemoveAt($condizioni.Count - 1) }; continue }
    elseif ($d -match '^\{\$') { continue }
    if ($l.Trim().ToLower() -eq 'interface') { continue }
    $ramo = 'comune'
    for ($i = $condizioni.Count - 1; $i -ge 0; $i--) { if ($condizioni[$i] -ne 'altro') { $ramo = $condizioni[$i]; break } }
    $t = $l.Trim().ToLower()
    if ($t -match '^(var|const|type|threadvar|resourcestring)\b') {
      if ($profondita -eq 0) { $sezione = $Matches[1] }
      $t = $t.Substring($Matches[1].Length).Trim()
      if ($t -eq '') { continue }
    }
    if ($t -match '^uses\b') { $sezione = 'uses'; continue }
    if ($sezione -eq 'uses') { if ($t -match ';') { $sezione = '' }; continue }
    if ($profondita -eq 0 -and $l -match '^(procedure|function)\s+(\w+)') { Add-Name $nomi $Matches[2] $ramo; continue }
    $originale = $l.Trim()
    if ($profondita -eq 0 -and $sezione -in 'var', 'const', 'threadvar', 'resourcestring' -and $originale -match '^([\w\s,]+?)\s*[:=]') {
      foreach ($n in $Matches[1] -split ',') { $n = $n.Trim(); if ($n -match '^\w+$') { Add-Name $nomi $n $ramo } }
    }
    if ($profondita -eq 0 -and $sezione -eq 'type' -and $originale -match '^(\w+)\s*=') { Add-Name $nomi $Matches[1] $ramo }
    foreach ($m in [regex]::Matches($t, '\b(record|class|interface|end)\b')) {
      $w = $m.Value
      if ($w -eq 'end') { if ($profondita -gt 0) { $profondita-- } }
      elseif ($t -notmatch "\b$w\s*(of|function|procedure|;)" -and $t -notmatch "\b$w\s*\([^)]*\)\s*;") { $profondita++ }
    }
  }
  , $nomi
}

$trovati = 0
foreach ($g in $Gioco) {
  $software = Get-DprUnits (Join-Path $radice "IdTech1\$g\${g}32.dpr")
  $opengl = Get-DprUnits (Join-Path $radice "IdTech1\$g\GL${g}32.dpr")
  $soloSoftware = @($software.get_Keys() | Where-Object { -not $opengl.ContainsKey($_) })
  $soloOpenGl = @($opengl.get_Keys() | Where-Object { -not $software.ContainsKey($_) })
  $comuni = @($software.get_Keys() | Where-Object { $opengl.ContainsKey($_) })
  # nome -> unit che lo dichiarano in cio' che compila solo il programma software / solo quello OpenGL
  $indiceSoftware = @{}
  $indiceOpenGl = @{}
  $tipoDiverso = New-Object System.Collections.Generic.List[string]
  foreach ($u in $soloSoftware) {
    $nomi = Get-InterfaceNames $software[$u]
    foreach ($k in $nomi.get_Keys()) { if ($nomi[$k].Contains('comune') -or $nomi[$k].Contains('software')) { if (-not $indiceSoftware[$k]) { $indiceSoftware[$k] = @() }; $indiceSoftware[$k] += $u } }
  }
  foreach ($u in $soloOpenGl) {
    $nomi = Get-InterfaceNames $opengl[$u]
    foreach ($k in $nomi.get_Keys()) { if ($nomi[$k].Contains('comune') -or $nomi[$k].Contains('opengl')) { if (-not $indiceOpenGl[$k]) { $indiceOpenGl[$k] = @() }; $indiceOpenGl[$k] += $u } }
  }
  # unit comuni: i nomi dei soli rami OPENGL; un nome nei due rami della stessa unit ha un tipo o un valore diverso
  foreach ($u in $comuni) {
    $nomi = Get-InterfaceNames $software[$u]
    foreach ($k in $nomi.get_Keys()) {
      $rami = $nomi[$k]
      if ($rami.Contains('comune')) { continue }
      if ($rami.Contains('software') -and $rami.Contains('opengl')) { $tipoDiverso.Add("$k ($u)"); continue }
      if ($rami.Contains('software')) { if (-not $indiceSoftware[$k]) { $indiceSoftware[$k] = @() }; $indiceSoftware[$k] += "$u[ramo]" }
      if ($rami.Contains('opengl')) { if (-not $indiceOpenGl[$k]) { $indiceOpenGl[$k] = @() }; $indiceOpenGl[$k] += "$u[ramo]" }
    }
  }
  $omonimi = @($indiceSoftware.get_Keys() | Where-Object { $indiceOpenGl.ContainsKey($_) } | Sort-Object)
  $trovati += $omonimi.Count
  "=== $g : unit solo software $($soloSoftware.Count), solo OpenGL $($soloOpenGl.Count), comuni $($comuni.Count), omonimi $($omonimi.Count)"
  foreach ($n in $omonimi) { "  {0,-30} software: {1,-24} OpenGL: {2}" -f $n, ($indiceSoftware[$n] -join ','), ($indiceOpenGl[$n] -join ',') }
  "  dichiarati nei due rami della stessa unit (tipo o valore diverso): $($tipoDiverso.Count)"
  foreach ($n in ($tipoDiverso | Sort-Object)) { "    $n" }
}
if ($trovati -gt 0) { exit 1 }
exit 0
