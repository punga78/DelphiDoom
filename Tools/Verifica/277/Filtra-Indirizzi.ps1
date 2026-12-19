<#
  Issue #277: filtro veloce prima di Tools\Verifica\247\Confronta-Routine.ps1 (cdb e' lento, circa 7 secondi a routine).
  Per ogni routine con lo stesso nome nei due .map confronta i byte: se la dimensione e' uguale e ogni byte diverso
  sta in una parola di 4 byte che nei due eseguibili differisce di uno degli spostamenti dei simboli tra i due .map
  (un indirizzo di codice o di dato spostato) o della differenza di due spostamenti (l'offset di una call o di un
  salto verso una routine spostata), oppure e' un indirizzo assoluto dentro l'immagine in tutti e due gli eseguibili
  (anche di un dato senza simbolo nel .map), la routine e' INDIRIZZI; altrimenti e' DA CONFRONTARE (va data a
  Confronta-Routine.ps1) o DIMENSIONE. Sola lettura.
  Non vede: un'istruzione cambiata che per caso lascia una parola vicina (raro: va comunque visto il codice delle
  routine calde con Confronta-Routine). Con -Nomi solo quelle routine.
  Uso: Filtra-Indirizzi.ps1 -BaseExe a.exe -BaseMap a.map -NewExe b.exe -NewMap b.map [-Nomi a,b]
#>
param(
  [Parameter(Mandatory = $true)][string]$BaseExe, [Parameter(Mandatory = $true)][string]$BaseMap,
  [Parameter(Mandatory = $true)][string]$NewExe, [Parameter(Mandatory = $true)][string]$NewMap,
  [string[]]$Nomi = @()
)
$Nomi = @($Nomi | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
function Get-CodeBase([byte[]]$Bytes) {
  $pe = [BitConverter]::ToInt32($Bytes, 0x3C)
  $optSize = [BitConverter]::ToUInt16($Bytes, $pe + 20)
  $sec = $pe + 24 + $optSize
  @{ Raw = [BitConverter]::ToUInt32($Bytes, $sec + 20); Base = [long][BitConverter]::ToUInt32($Bytes, $pe + 0x34); Size = [long][BitConverter]::ToUInt32($Bytes, $pe + 0x50) }
}
function Read-Routines([string]$Exe, [string]$Map) {
  $bytes = [IO.File]::ReadAllBytes($Exe)
  $cb = Get-CodeBase $bytes
  $rows = New-Object System.Collections.Generic.List[object]
  $in = $false
  foreach ($line in [IO.File]::ReadLines($Map)) {
    if ($line -match 'Publics by Value') { $in = $true; continue }
    if (-not $in) { continue }
    if ($line -match '^\s*0001:([0-9A-F]{8})\s+(\S+)') { $rows.Add([pscustomobject]@{ A = [Convert]::ToInt64($Matches[1], 16); N = $Matches[2] }) }
  }
  $res = @{}
  for ($i = 0; $i -lt $rows.Count - 1; $i++) {
    $size = $rows[$i + 1].A - $rows[$i].A
    if ($size -le 0) { continue }
    $res[$rows[$i].N] = @{ Size = $size; Off = $cb.Raw + $rows[$i].A; Bytes = $bytes; Lo = $cb.Base; Hi = $cb.Base + $cb.Size }
  }
  $res
}
# spostamenti dei simboli (stesso nome, stesso segmento) e loro differenze
function Read-Symbols([string]$Map) {
  $h = @{}
  foreach ($line in [IO.File]::ReadLines($Map)) {
    if ($line -match '^\s*(000[1-9]):([0-9A-F]{8})\s+(\S+)\s*$') { $h[$Matches[3]] = @($Matches[1], [Convert]::ToInt64($Matches[2], 16)) }
  }
  $h
}
$symBase = Read-Symbols $BaseMap
$symNew = Read-Symbols $NewMap
$shifts = New-Object 'System.Collections.Generic.HashSet[long]'
foreach ($k in $symBase.Keys) {
  if ($symNew.ContainsKey($k) -and $symNew[$k][0] -eq $symBase[$k][0]) { [void]$shifts.Add($symNew[$k][1] - $symBase[$k][1]) }
}
# le globali portate in una classe cambiano nome (unit.nome -> unit.Classe.nome): anche il loro spostamento
foreach ($k in $symNew.Keys) {
  $parti = $k.Split('.')
  if ($parti.Length -lt 3) { continue }
  $vecchio = (($parti[0..($parti.Length - 3)]) -join '.') + '.' + $parti[$parti.Length - 1]
  if ($symBase.ContainsKey($vecchio) -and -not $symNew.ContainsKey($vecchio) -and $symNew[$k][0] -eq $symBase[$vecchio][0]) { [void]$shifts.Add($symNew[$k][1] - $symBase[$vecchio][1]) }
}
$deltas = New-Object 'System.Collections.Generic.HashSet[long]'
foreach ($x in $shifts) { [void]$deltas.Add($x); foreach ($y in $shifts) { [void]$deltas.Add($x - $y) } }
[void]$deltas.Remove(0)
$base = Read-Routines $BaseExe $BaseMap
$new = Read-Routines $NewExe $NewMap
$keys = if ($Nomi.Count -gt 0) { $Nomi } else { $new.Keys | Sort-Object }
$conta = @{ UGUALE = 0; INDIRIZZI = 0; 'DA CONFRONTARE' = 0; DIMENSIONE = 0; ASSENTE = 0 }
foreach ($k in $keys) {
  if (-not $base.ContainsKey($k) -or -not $new.ContainsKey($k)) { $conta.ASSENTE++; if ($Nomi.Count -gt 0) { Write-Output "ASSENTE        $k" }; continue }
  $b = $base[$k]; $n = $new[$k]
  if ($b.Size -ne $n.Size) { $conta.DIMENSIONE++; Write-Output ('DIMENSIONE     {0}  {1} -> {2}' -f $k, $b.Size, $n.Size); continue }
  $ob = $b.Bytes; $nb = $n.Bytes; $o0 = $b.Off; $n0 = $n.Off; $size = $b.Size
  $diff = $false; $ok = $true
  $j = 0
  while ($j -lt $size) {
    if ($ob[$o0 + $j] -eq $nb[$n0 + $j]) { $j++; continue }
    $diff = $true
    $preso = $false
    for ($s = [Math]::Max(0, $j - 3); $s -le $j; $s++) {
      if ($s + 4 -gt $size) { break }
      $vo = [BitConverter]::ToInt32($ob, $o0 + $s); $vn = [BitConverter]::ToInt32($nb, $n0 + $s)
      $delta = [long]$vn - [long]$vo
      # un indirizzo assoluto nell'immagine in tutti e due (anche di un dato senza simbolo nel .map)
      $inImage = (([long]$vo -band [long]4294967295) -ge $b.Lo -and ([long]$vo -band [long]4294967295) -lt $b.Hi -and ([long]$vn -band [long]4294967295) -ge $n.Lo -and ([long]$vn -band [long]4294967295) -lt $n.Hi)
      if ($deltas.Contains($delta) -or $inImage) { $j = $s + 4; $preso = $true; break }
    }
    if (-not $preso) {
      $ok = $false
      if ($Nomi.Count -gt 0) { $w0 = [Math]::Max(0, $j - 3); Write-Output ('  primo byte non spiegato a +{0:X}: {1:X8} -> {2:X8}' -f $j, [BitConverter]::ToUInt32($ob, $o0 + $w0), [BitConverter]::ToUInt32($nb, $n0 + $w0)) }
      break
    }
  }
  if (-not $diff) { $conta.UGUALE++; if ($Nomi.Count -gt 0) { Write-Output "UGUALE         $k" } }
  elseif ($ok) { $conta.INDIRIZZI++; if ($Nomi.Count -gt 0) { Write-Output "INDIRIZZI      $k" } }
  else { $conta['DA CONFRONTARE']++; Write-Output "DA CONFRONTARE $k" }
}
Write-Output ('Uguali {0}, solo indirizzi {1}, da confrontare {2}, dimensione diversa {3}, assenti {4}' -f $conta.UGUALE, $conta.INDIRIZZI, $conta['DA CONFRONTARE'], $conta.DIMENSIONE, $conta.ASSENTE)
