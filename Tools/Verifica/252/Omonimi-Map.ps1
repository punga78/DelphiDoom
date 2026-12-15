# Uso (dalla radice): powershell -NoProfile -ExecutionPolicy Bypass -File Tools\Verifica\252\Omonimi-Map.ps1 -Software <Doom32.map> -OpenGl <GLDoom32.map>
# Omonimi tra i simboli dei due programmi di un gioco, letti dai .map (issue #252). Sola lettura.
#
# Completa Omonimi-Renderer.ps1 (che guarda il sorgente delle sole unit di un programma): qui si leggono i simboli
# pubblici di primo livello (unit.nome: routine libere e variabili; non tipi e costanti, che il .map non elenca) dei
# due .map e si cerca ogni nome che nell'unione dei due programmi sta in due o piu' unit, ma che in nessuno dei due
# programmi sta oggi in quelle unit insieme. Copre anche i nomi dichiarati in un ramo {$IFDEF OPENGL} o {$IFNDEF OPENGL}
# di una unit comune ai due programmi (v_video, r_main...): il .map dice che cosa il compilatore ha davvero compilato.
# Uscita: 0 nessun omonimo nuovo che una unit possa legare, 1 almeno uno.
param(
  [Parameter(Mandatory = $true)][string]$Software,
  [Parameter(Mandatory = $true)][string]$OpenGl
)
$ErrorActionPreference = 'Stop'

function Get-MapNames([string]$APath) {
  $righe = [IO.File]::ReadAllLines($APath)
  $unit = New-Object System.Collections.Generic.HashSet[string]
  foreach ($l in $righe) { if ($l -match '\sM=(\S+)') { [void]$unit.Add($Matches[1]) } }
  $inizio = [Array]::FindIndex($righe, [Predicate[string]] { param($r) $r -match 'Publics by Name' })
  $fine = [Array]::FindIndex($righe, [Predicate[string]] { param($r) $r -match 'Publics by Value' })
  # nome (minuscolo) -> elenco di unit che lo dichiarano a primo livello
  $nomi = @{}
  for ($i = $inizio + 1; $i -lt $fine; $i++) {
    if ($righe[$i] -notmatch '^\s*\w{4}:\w{8}\s+(\S+)\s*$') { continue }
    $simbolo = $Matches[1]
    # la unit e' il prefisso piu' lungo che e' una unit del programma (i nomi delle unit hanno anche loro i punti)
    $parti = $simbolo.Split('.')
    $trovata = $null
    for ($k = $parti.Length - 1; $k -ge 1; $k--) {
      $candidata = ($parti[0..($k - 1)] -join '.')
      if ($unit.Contains($candidata)) { $trovata = $candidata; $resto = ($parti[$k..($parti.Length - 1)] -join '.'); break }
    }
    if (-not $trovata -or $resto -match '\.' -or $resto -eq '' -or $resto -match '^\d') { continue }
    if ($resto -in 'Finalization', 'Initialization') { continue }
    $chiave = $resto.ToLower()
    if (-not $nomi.ContainsKey($chiave)) { $nomi[$chiave] = New-Object System.Collections.Generic.HashSet[string] }
    [void]$nomi[$chiave].Add($trovata)
  }
  $nomi
}

$nomiSoftware = Get-MapNames $Software
$nomiOpenGl = Get-MapNames $OpenGl
$trovati = 0
$privati = 0
# unit le cui variabili del .map sono di implementazione per costruzione: le copie di riserva delle opzioni dell'altro
# renderer (le due Locations fino alla fetta 1, le due riserve dalla fetta 2) e il programma; non sono visibili da
# altre unit, quindi non legano nulla
$senzaLegame = '^(DelphiDoom\.Engine\.(Gl)?Configuration\.(Locations|GlOptionReserve|SoftwareOptionReserve)|(GL)?(Doom|Heretic|Hexen|Strife)32)$'
$tutti = New-Object 'System.Collections.Generic.SortedSet[string]'
foreach ($k in $nomiSoftware.get_Keys()) { [void]$tutti.Add($k) }
foreach ($k in $nomiOpenGl.get_Keys()) { [void]$tutti.Add($k) }
foreach ($chiave in $tutti) {
  $unione = New-Object System.Collections.Generic.HashSet[string]
  if ($nomiSoftware.ContainsKey($chiave)) { $unione.UnionWith($nomiSoftware[$chiave]) }
  if ($nomiOpenGl.ContainsKey($chiave)) { $unione.UnionWith($nomiOpenGl[$chiave]) }
  if ($unione.Count -lt 2) { continue }
  # gia' omonimi in uno dei due programmi con le stesse unit: risolti oggi come domani
  $oggi = 0
  if ($nomiSoftware.ContainsKey($chiave)) { $oggi = [Math]::Max($oggi, $nomiSoftware[$chiave].Count) }
  if ($nomiOpenGl.ContainsKey($chiave)) { $oggi = [Math]::Max($oggi, $nomiOpenGl[$chiave].Count) }
  if ($oggi -ge $unione.Count) { continue }
  $nota = ''
  if (@($unione | Where-Object { $_ -match $senzaLegame }).Count -gt 0) { $nota = ' (privata: nessun legame)'; $privati++ }
  else { $trovati++ }
  $s = if ($nomiSoftware.ContainsKey($chiave)) { $nomiSoftware[$chiave] -join ',' } else { '-' }
  $g = if ($nomiOpenGl.ContainsKey($chiave)) { $nomiOpenGl[$chiave] -join ',' } else { '-' }
  "  {0,-34} software: {1,-34} OpenGL: {2}{3}" -f $chiave, $s, $g, $nota
}
"Omonimi nuovi nell'unione dei due programmi: $trovati da legare, $privati privati (Locations e programma)"
if ($trovati -gt 0) { exit 1 }
exit 0
