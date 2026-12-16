<#
  Issue #275: qualifica con la classe le chiamate nude di printf, sprintf e fprintf di IdTech1\Common\d_delphi.pas.

  Per ogni file tracciato (.pas, .inc, .dpr) delle cartelle date:
    - maschera commenti e stringhe (stesse lunghezze), cerca le chiamate `printf(`, `sprintf(`, `fprintf(` non precedute da
      un punto, da `@` o da una lettera (mai membri di altre classi, mai `unit.printf`);
    - il file resta com'e' (e si segnala) se dichiara per conto suo un membro, una routine o una variabile con quel nome
      (OMONIMO), se nomina una unit che dichiara lo stesso nome (OMONIMO-USES), se non nomina d_delphi (SENZA-DELPHI:
      un .inc o una unit che prende il nome da altrove) o se prende l'indirizzo del nome (INDIRIZZO);
    - altrimenti `printf(` diventa `TDelphiRoutines.printf(` (stessa scrittura delle maiuscole).
  Lettura e scrittura byte per byte (latin1): BOM e CRLF restano.

  Uso: powershell -NoProfile -ExecutionPolicy Bypass -File Tools\Verifica\275\Qualifica-Printf.ps1 -Cartelle IdTech1\Doom [-Scrivi]
  Senza -Scrivi non scrive nulla (conta e segnala).
#>
param(
  [Parameter(Mandatory = $true)][string[]]$Cartelle,
  [switch]$Scrivi
)
$ErrorActionPreference = 'Stop'
$Cartelle = @($Cartelle | ForEach-Object { $_ -split "," } | Where-Object { $_ -ne "" })
$radice = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
Set-Location $radice
$latin1 = [Text.Encoding]::GetEncoding(28591)
$lessico = [regex]'(?s)//[^\r\n]*|\{.*?\}|\(\*.*?\*\)|''(?:[^''\r\n]|'''')*'''
$nomi = 'printf|sprintf|fprintf'
$chiamata = [regex]"(?<![\w.@&])($nomi)(?=\s*\()"
$indirizzo = [regex]"@\s*($nomi)\b"
$propria = [regex]"(?i)\b(procedure|function|property)\s+(\w+\.)?($nomi)\b|(?<![\w.])($nomi)\s*[:,][^=]"
# le unit (diverse da d_delphi) che dichiarano uno di questi nomi
$dichiaranti = @(git grep -l -i -E "(procedure|function)\s+([A-Za-z_]\w*\.)?($nomi)\b" -- '*.pas' ':!Reference') |
  Where-Object { $_ -notmatch 'd_delphi\.pas$' } | ForEach-Object { [IO.Path]::GetFileNameWithoutExtension($_) }
$dichiarantiRx = if ($dichiaranti.Count) { [regex]('(?i)\b(' + (($dichiaranti | ForEach-Object { [regex]::Escape($_) }) -join '|') + ')\b') } else { $null }

$tot = 0; $fileTot = 0
foreach ($cartella in $Cartelle) {
  $elenco = @(git ls-files -- "$cartella" | Where-Object { $_ -match '\.(pas|inc|dpr)$' -and $_ -notmatch '^Reference' -and $_ -notmatch 'IdTech1/Common/d_delphi\.pas$' })
  $cTot = 0; $cFile = 0
  foreach ($rel in $elenco) {
    $path = Join-Path $radice $rel
    $bytes = [IO.File]::ReadAllBytes($path)
    $testo = $latin1.GetString($bytes)
    if ($testo -notmatch "(?i)\b($nomi)\b") { continue }
    $mask = $lessico.Replace($testo, { param($m) $m.Value -replace '[^\r\n]', ' ' })
    $mm = $chiamata.Matches($mask)
    if ($mm.Count -eq 0) { continue }
    $motivo = ''
    if ($indirizzo.IsMatch($mask)) { $motivo = 'INDIRIZZO' }
    elseif ($propria.IsMatch($mask)) { $motivo = 'OMONIMO' }
    elseif ($dichiarantiRx -and $dichiarantiRx.IsMatch($mask)) { $motivo = 'OMONIMO-USES' }
    elseif ($mask -notmatch '(?i)\bd_delphi\b') { $motivo = 'SENZA-DELPHI' }
    if ($motivo -ne '') { Write-Output ("SALTATO {0} {1} ({2} chiamate)" -f $motivo, $rel, $mm.Count); continue }
    $sb = New-Object Text.StringBuilder
    $ultimo = 0
    foreach ($m in $mm) {
      [void]$sb.Append($testo.Substring($ultimo, $m.Index - $ultimo))
      [void]$sb.Append('TDelphiRoutines.')
      $ultimo = $m.Index
    }
    [void]$sb.Append($testo.Substring($ultimo))
    $cTot += $mm.Count; $cFile++
    if ($Scrivi) { [IO.File]::WriteAllBytes($path, $latin1.GetBytes($sb.ToString())) }
  }
  Write-Output ("{0}: {1} file, {2} chiamate" -f $cartella, $cFile, $cTot)
  $tot += $cTot; $fileTot += $cFile
}
Write-Output ("TOTALE: {0} file, {1} chiamate{2}" -f $fileTot, $tot, $(if ($Scrivi) { ' (scritte)' } else { ' (prova)' }))
