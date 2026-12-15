# Uso (dalla radice): powershell -NoProfile -ExecutionPolicy Bypass -File Tools\Verifica\252\Omonimi-Renderer.ps1 [-Gioco Doom|Heretic|Hexen|Strife]
# Nomi dichiarati nella sezione interface di due unit diverse, una che entra solo nell'eseguibile software e una che
# entra solo in quello OpenGL (issue #252). Sola lettura.
#
# Perche': oggi un nome come I_SetPalette e' risolto dalla clausola uses ({$IFDEF OPENGL} gl_main {$ELSE} i_video):
# in un eseguibile unico le due unit sono collegate insieme e una unit che le nomina tutte e due lega, senza errore
# ne' avviso, quella che viene per ultima nella sua uses (oppure non compila se ne nomina una sola e il ramo che la
# nominava sparisce). Ogni riga e' una fetta da fare
# prima di unire i due .dpr. Le unit si leggono dai due .dpr del gioco; i nomi sono quelli di primo livello
# (routine libere, variabili, costanti, tipi), non i membri delle classi (che si chiamano qualificati).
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

function Get-InterfaceNames([string]$APath) {
  $testo = [IO.File]::ReadAllText($APath)
  $testo = [regex]::Replace($testo, '\{[^$][^}]*\}|\(\*.*?\*\)', ' ', 'Singleline')
  $testo = [regex]::Replace($testo, '//[^\r\n]*', ' ')
  $testo = [regex]::Replace($testo, "'[^']*'", "''")
  $inizio = [regex]::Match($testo, '(?im)^\s*interface\s*$')
  $fine = [regex]::Match($testo, '(?im)^\s*implementation\s*$')
  $nomi = New-Object System.Collections.Generic.HashSet[string]
  if (-not $inizio.Success -or -not $fine.Success) { return , $nomi }
  $sezione = ''
  $profondita = 0
  foreach ($riga in ($testo.Substring($inizio.Index, $fine.Index - $inizio.Index) -split "`r?`n")) {
    $l = $riga.TrimEnd()
    if ($l -match '^\{\$' -or $l.Trim().ToLower() -eq 'interface') { continue }
    $t = $l.Trim().ToLower()
    if ($t -match '^(var|const|type|threadvar|resourcestring)\b') {
      if ($profondita -eq 0) { $sezione = $Matches[1] }
      $t = $t.Substring($Matches[1].Length).Trim()
      if ($t -eq '') { continue }
    }
    if ($t -match '^uses\b') { $sezione = 'uses'; continue }
    if ($sezione -eq 'uses') { if ($t -match ';') { $sezione = '' }; continue }
    if ($profondita -eq 0 -and $l -match '^(procedure|function)\s+(\w+)') { [void]$nomi.Add($Matches[2]); continue }
    $originale = $l.Trim()
    if ($profondita -eq 0 -and $sezione -in 'var', 'const', 'threadvar', 'resourcestring' -and $originale -match '^([\w\s,]+?)\s*[:=]') {
      foreach ($n in $Matches[1] -split ',') { $n = $n.Trim(); if ($n -match '^\w+$') { [void]$nomi.Add($n) } }
    }
    if ($profondita -eq 0 -and $sezione -eq 'type' -and $originale -match '^(\w+)\s*=') { [void]$nomi.Add($Matches[1]) }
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
  $soloSoftware = @($software.Keys | Where-Object { -not $opengl.ContainsKey($_) })
  $soloOpenGl = @($opengl.Keys | Where-Object { -not $software.ContainsKey($_) })
  $indiceSoftware = @{}
  foreach ($u in $soloSoftware) {
    foreach ($n in (Get-InterfaceNames $software[$u])) { $k = $n.ToLower(); if (-not $indiceSoftware[$k]) { $indiceSoftware[$k] = @() }; $indiceSoftware[$k] += $u }
  }
  $indiceOpenGl = @{}
  foreach ($u in $soloOpenGl) {
    foreach ($n in (Get-InterfaceNames $opengl[$u])) { $k = $n.ToLower(); if (-not $indiceOpenGl[$k]) { $indiceOpenGl[$k] = @() }; $indiceOpenGl[$k] += $u }
  }
  $omonimi = @($indiceSoftware.Keys | Where-Object { $indiceOpenGl.ContainsKey($_) } | Sort-Object)
  $trovati += $omonimi.Count
  "=== $g : unit solo software $($soloSoftware.Count), solo OpenGL $($soloOpenGl.Count), omonimi $($omonimi.Count)"
  foreach ($n in $omonimi) { "  {0,-30} software: {1,-24} OpenGL: {2}" -f $n, ($indiceSoftware[$n] -join ','), ($indiceOpenGl[$n] -join ',') }
}
if ($trovati -gt 0) { exit 1 }
exit 0
