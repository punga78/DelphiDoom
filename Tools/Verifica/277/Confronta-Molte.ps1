<#
  Issue #277: come Tools\Verifica\247\Confronta-Routine.ps1 per molte routine insieme: una sola sessione di cdb per
  eseguibile (Confronta-Routine ne apre due per routine), stesse maschere degli indirizzi di Disassembla-Routine.ps1.
  Per ogni routine dice UGUALE (stesse istruzioni) o DIVERSO con la riga della prima differenza, l'istruzione prima e
  se prima della differenza c'e' gia' stato un `ret` (CODA: di solito sono i dati che seguono il codice, letterali o
  VMT, da guardare a mano). Sola lettura.
  Uso: Confronta-Molte.ps1 -OldExe a.exe -OldMap a.map -NewExe b.exe -NewMap b.map -Nomi a,b,c | -File elenco.txt [-Win64]
#>
param(
  [Parameter(Mandatory = $true)][string]$OldExe, [Parameter(Mandatory = $true)][string]$OldMap,
  [Parameter(Mandatory = $true)][string]$NewExe, [Parameter(Mandatory = $true)][string]$NewMap,
  [string[]]$Nomi = @(),
  [string]$File = '',
  [switch]$Win64
)
$ErrorActionPreference = 'Stop'
$Nomi = @($Nomi | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
if ($File -ne '') { $Nomi += @(Get-Content $File | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
$cdb = if ($Win64) { 'C:\Program Files (x86)\Windows Kits\10\Debuggers\x64\cdb.exe' } else { 'C:\Program Files (x86)\Windows Kits\10\Debuggers\x86\cdb.exe' }

function Get-Ranges([string]$Map) {
  $starts = New-Object System.Collections.Generic.List[object]
  $section = ''
  foreach ($line in [IO.File]::ReadLines($Map)) {
    if ($line -match 'Publics by Value') { $section = 'value'; continue }
    if ($section -eq 'value' -and $line -match '^\s*0001:([0-9A-F]{8})\s+(\S+)') { $starts.Add(@([Convert]::ToInt64($Matches[1], 16), $Matches[2])) }
  }
  $res = @{}
  for ($i = 0; $i -lt $starts.Count - 1; $i++) { if (-not $res.ContainsKey($starts[$i][1])) { $res[$starts[$i][1]] = @($starts[$i][0], $starts[$i + 1][0]) } }
  $res
}

function Get-Listings([string]$Exe, [string]$Map, [string[]]$Names) {
  $Exe = (Resolve-Path $Exe).Path
  $ranges = Get-Ranges $Map
  $module = [IO.Path]::GetFileNameWithoutExtension($Exe)
  $cmd = New-Object Text.StringBuilder
  $presenti = New-Object System.Collections.Generic.List[string]
  foreach ($n in $Names) {
    if (-not $ranges.ContainsKey($n)) { continue }
    $presenti.Add($n)
    # un comando per riga: cdb tronca le righe lunghe del file di comandi
    [void]$cmd.AppendFormat(".echo @@@ {0}`r`nu {1}+0x{2:X} {1}+0x{3:X}`r`n", $n, $module, (0x1000 + $ranges[$n][0]), (0x1000 + $ranges[$n][1]))
  }
  [void]$cmd.Append('q')
  $script = [IO.Path]::GetTempFileName()
  [IO.File]::WriteAllText($script, $cmd.ToString())
  $raw = & $cdb -cf $script $Exe 2>&1
  Remove-Item $script
  $res = @{}
  $current = $null
  foreach ($row in $raw) {
    $row = "$row"
    if ($row -match '^@@@ (\S+)') { $current = New-Object System.Collections.Generic.List[string]; $res[$Matches[1]] = $current; continue }
    if ($null -eq $current) { continue }
    if ($row -match '^[0-9a-f`]{8,17}\s+(?:[0-9a-f]{2,32})\s{2,}(\S.*)$') {
      $text = $Matches[1]
      $text = [regex]::Replace($text, '[A-Za-z0-9_]+![A-Za-z0-9_.+]+( \([0-9a-f`]+\))?', 'ADDR')
      $text = [regex]::Replace($text, 'offset [A-Za-z0-9_.]+( \([0-9a-f`]+\))?', 'ADDR')
      $text = [regex]::Replace($text, '\b[0-9A-F]{5,8}h\b', 'ADDR')
      $text = [regex]::Replace($text, '\b[0-9a-f]{6,16}\b', 'ADDR')
      $text = [regex]::Replace($text, '\[[A-Za-z0-9_]+(\+0x[0-9a-f]+)?\]', '[ADDR]')
      $text = [regex]::Replace($text, 'ADDR\[ADDR\]|\[ADDR\]ADDR', '[ADDR]')
      $current.Add(($text -replace '\s+', ' ').Trim())
    }
  }
  $res
}

# Come Compare-Instructions di Confronta-Routine.ps1: una differenza entro 8 righe da un `jmp dword ptr ADDR[...]`
# (tabella dei salti di un case: indirizzi letti come istruzioni) che si riallinea (16 righe uguali, scarto fino a 8)
# si salta e si conta
function Compare-Instructions($A, $B) {
  $i = 0
  $j = 0
  $gaps = 0
  while ($i -lt $A.Count -and $j -lt $B.Count) {
    if ($A[$i] -ceq $B[$j]) { $i++; $j++; continue }
    $nearTable = $false
    for ($k = [Math]::Max(0, $i - 8); $k -le $i; $k++) { if ($A[$k] -match '^jmp dword ptr ADDR\[') { $nearTable = $true; break } }
    for ($k = [Math]::Max(0, $j - 8); $k -le $j -and -not $nearTable; $k++) { if ($B[$k] -match '^jmp dword ptr ADDR\[') { $nearTable = $true; break } }
    if (-not $nearTable) { return @{ Same = $false; First = $i; Gaps = $gaps } }
    $resync = $false
    for ($k = 1; $k -le 120 -and -not $resync; $k++) {
      for ($d = -8; $d -le 8 -and -not $resync; $d++) {
        $ii = $i + $k
        $jj = $j + $k + $d
        if ($jj -lt 0 -or $ii + 16 -gt $A.Count -or $jj + 16 -gt $B.Count) { continue }
        $ok = $true
        for ($m = 0; $m -lt 16; $m++) { if ($A[$ii + $m] -cne $B[$jj + $m]) { $ok = $false; break } }
        if ($ok) { $i = $ii; $j = $jj; $resync = $true }
      }
    }
    if (-not $resync) { return @{ Same = $false; First = $i; Gaps = $gaps } }
    $gaps++
  }
  $rest = [Math]::Max($A.Count - $i, $B.Count - $j)
  if ($rest -gt 0) { return @{ Same = $false; First = $i; Gaps = $gaps } }
  @{ Same = $true; First = -1; Gaps = $gaps }
}
$old = Get-Listings $OldExe $OldMap $Nomi
$new = Get-Listings $NewExe $NewMap $Nomi
$diverse = 0
foreach ($n in $Nomi) {
  if (-not $old.ContainsKey($n) -or -not $new.ContainsKey($n)) { Write-Output ('ASSENTE  {0}' -f $n); continue }
  $a = $old[$n]; $b = $new[$n]
  while ($a.Count -gt 0 -and $a[$a.Count - 1] -match '^(int 3|nop|add byte ptr \[eax\],al)') { $a.RemoveAt($a.Count - 1) }
  while ($b.Count -gt 0 -and $b[$b.Count - 1] -match '^(int 3|nop|add byte ptr \[eax\],al)') { $b.RemoveAt($b.Count - 1) }
  $cmp = Compare-Instructions $a $b
  if ($cmp.Same) { Write-Output ('UGUALE   {0} ({1} istruzioni, {2} tabelle dei salti)' -f $n, $a.Count, $cmp.Gaps); continue }
  $d = $cmp.First
  $ret = $false
  for ($i = 0; $i -lt $d; $i++) { if ($a[$i] -match '^ret') { $ret = $true } }
  $diverse++
  $va = if ($d -lt $a.Count) { $a[$d] } else { '(fine)' }
  $vb = if ($d -lt $b.Count) { $b[$d] } else { '(fine)' }
  $prima = if ($d -gt 0) { $a[$d - 1] } else { '' }
  Write-Output ('{0} {1} ({2} -> {3} istruzioni), riga {4} dopo "{5}": "{6}" -> "{7}"' -f $(if ($ret) { 'CODA    ' } else { 'DIVERSO ' }), $n, $a.Count, $b.Count, $d, $prima, $va, $vb)
}
exit $diverse
