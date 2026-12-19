<#
  Issue #277: dice se le globali portate in una classe hanno lo stesso segmento e lo stesso indirizzo di prima.
  Legge i due .map (Publics by Name): `unit.nome` nella base, `unit.Classe.nome` nel nuovo. Sola lettura.
  Uso: Confronta-Indirizzi.ps1 -BaseMap a.map -NewMap b.map -Voci 'r_segs.TRendererSegs.r_fakecontrast',...
  Uscita: il numero dei nomi con indirizzo diverso o non trovati.
#>
param(
  [Parameter(Mandatory = $true)][string]$BaseMap,
  [Parameter(Mandatory = $true)][string]$NewMap,
  [Parameter(Mandatory = $true)][string[]]$Voci
)
$Voci = @($Voci | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
function Read-Symbols([string]$Map) {
  $res = @{}
  foreach ($line in [IO.File]::ReadLines($Map)) {
    if ($line -match '^\s*(000[1-9]):([0-9A-F]{8})\s+(\S+)\s*$') { $res[$Matches[3]] = $Matches[1] + ':' + $Matches[2] }
  }
  $res
}
$base = Read-Symbols $BaseMap
$new = Read-Symbols $NewMap
$diverse = 0
foreach ($v in $Voci) {
  $parti = $v.Split('.')
  $vecchio = (($parti[0..($parti.Length - 3)]) -join '.') + '.' + $parti[$parti.Length - 1]
  $a = $base[$vecchio]; $b = $new[$v]
  if (-not $a -or -not $b) { Write-Output ('NON TROVATO  {0}  base {1}  nuovo {2}' -f $v, $a, $b); $diverse++; continue }
  if ($a -ne $b) { Write-Output ('DIVERSO      {0}  {1} -> {2}' -f $v, $a, $b); $diverse++ } else { Write-Output ('UGUALE       {0}  {1}' -f $v, $a) }
}
exit $diverse
