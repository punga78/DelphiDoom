<#
  Issue #266: prova di Converti-Renderer.ps1 -Delega e di Togli-Deleghe.ps1 sui file sintetici di Tests\Data\Delega.
  I file si copiano in una cartella temporanea; dopo ogni passo si confrontano con Tests\Data\Delega\Atteso\<passo> (a
  meno dei fine riga) e si compilano con dcc32 (solo compilazione: l'eseguibile non si avvia).
  -Aggiorna riscrive gli attesi (poi si controllano a mano con git diff).

  Uso: powershell -NoProfile -File Tools\Verifica\247\Prova-Delega.ps1 [-Aggiorna] [-Dcc <dcc32.exe>]
#>
param(
  [switch]$Aggiorna,
  [string]$Dcc = 'C:\Program Files (x86)\Embarcadero\Studio\22.0\bin\dcc32.exe'
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$data = Join-Path $root 'Tests\Data\Delega'
$work = Join-Path ([IO.Path]::GetTempPath()) ('prova_delega_' + [guid]::NewGuid().ToString('N'))
$script:failures = 0

function Copy-Input([string]$Name) {
  $dir = Join-Path $work $Name
  New-Item -ItemType Directory -Force (Join-Path $dir 'dcu') | Out-Null
  Get-ChildItem $data -File | Copy-Item -Destination $dir
  $dir
}
function Test-Expected([string]$Dir, [string]$Step) {
  $expected = Join-Path $data "Atteso\$Step"
  if ($Aggiorna) { New-Item -ItemType Directory -Force $expected | Out-Null }
  foreach ($file in (Get-ChildItem $Dir -File -Filter *.pas)) {
    $target = Join-Path $expected $file.Name
    if ($Aggiorna) { Copy-Item $file.FullName $target -Force; continue }
    $a = if (Test-Path $target) { [IO.File]::ReadAllText($target) -replace "`r`n", "`n" } else { '' }
    $b = [IO.File]::ReadAllText($file.FullName) -replace "`r`n", "`n"
    if ($a -cne $b) { Write-Host "DIVERSO $Step\$($file.Name)" -ForegroundColor Red; $script:failures++ }
  }
}
function Test-Build([string]$Dir, [string]$Step) {
  Push-Location $Dir
  try {
    $output = & $Dcc -B -Q -NSSystem '-N0dcu' '-Edcu' SintProva.dpr 2>&1
    if ($LASTEXITCODE -ne 0) {
      Write-Host "NON COMPILA $Step" -ForegroundColor Red
      $output | Select-Object -Last 10 | ForEach-Object { Write-Host "  $_" }
      $script:failures++
    }
  }
  finally { Pop-Location }
}
function Test-Line([string]$Dir, [string]$File, [string]$Pattern, [string]$What) {
  if (-not (Select-String -Path (Join-Path $Dir $File) -Pattern $Pattern -SimpleMatch -Quiet)) {
    Write-Host "MANCA ($What): $Pattern in $File" -ForegroundColor Red
    $script:failures++
  }
}

$convert = Join-Path $PSScriptRoot 'Converti-Renderer.ps1'
$remove = Join-Path $PSScriptRoot 'Togli-Deleghe.ps1'
try {
  $dir = Copy-Input 'partenza'
  Test-Build $dir 'partenza'

  & $convert -Unit SintDelega.pas -Mode Interface -Class TSintRoutines -Delega -Root $dir | Out-Null
  Test-Expected $dir '1-delega'
  Test-Build $dir '1-delega'
  Test-Line $dir 'SintDelega.pas' 'Result := TSintRoutines.S_Add(a, b, bias);' 'delega con default'
  Test-Line $dir 'SintDelega.pas' 'TSintRoutines.S_Swap(a, b);' 'delega con var'
  Test-Line $dir 'SintChiamante.pas' "text := 'S_Add(1, 2)';" 'chiamante non toccato'

  # al massimo un file chiamante: S_Popular e S_Count (due chiamanti) restano, S_Reset ha un omonimo
  $report = @(& $remove -Unit SintDelega.pas -Class TSintRoutines -MaxCallers 1 -CallerDirs '.' -Root $dir)
  Test-Expected $dir '2-tolta'
  Test-Build $dir '2-tolta'
  Test-Line $dir 'SintChiamante.pas' 'swap := @TSintRoutines.S_Swap;' 'indirizzo'
  Test-Line $dir 'SintChiamante.pas' 'TSintRoutines.S_Add(3, 4, Length(text))' 'nome con la unit davanti'
  Test-Line $dir 'SintChiamante.pas' "text := 'S_Add(1, 2)';" 'stringa'
  foreach ($line in @('RESTA   S_Popular', 'RESTA   S_Count', 'OMONIMO S_Reset')) {
    if (-not ($report -match [regex]::Escape($line))) { Write-Host "MANCA nel resoconto: $line" -ForegroundColor Red; $script:failures++ }
  }

  # le copie per gioco prendono la stessa classe; la stessa classe in una unit di un altro nome e' un errore
  $root2 = Join-Path $work 'copie'
  foreach ($game in 'Uno', 'Due') {
    New-Item -ItemType Directory -Force (Join-Path $root2 "IdTech1\$game") | Out-Null
    Copy-Item (Join-Path $data 'SintDelega.pas') (Join-Path $root2 "IdTech1\$game")
  }
  foreach ($game in 'Uno', 'Due') {
    try { & $convert -Unit "IdTech1\$game\SintDelega.pas" -Mode Interface -Class TSintRoutines -Delega -Root $root2 | Out-Null }
    catch { Write-Host "La copia di $game e' rifiutata: $_" -ForegroundColor Red; $script:failures++ }
  }
  Copy-Item (Join-Path $data 'SintDelega.pas') (Join-Path $root2 'IdTech1\Uno\SintAltra.pas')
  $rejected = $false
  try { & $convert -Unit 'IdTech1\Uno\SintAltra.pas' -Mode Interface -Class TSintRoutines -Delega -Root $root2 | Out-Null }
  catch { $rejected = $true }
  if (-not $rejected) { Write-Host 'La classe doppia in un''altra unit non e'' rifiutata' -ForegroundColor Red; $script:failures++ }

  $dir = Copy-Input 'inline'
  & $convert -Unit SintDelega.pas -Mode Interface -Class TSintRoutines -Delega -Inline -Root $dir | Out-Null
  Test-Build $dir 'inline'
  Test-Line $dir 'SintDelega.pas' 'function S_Add(const a, b: integer; const bias: integer = 0): integer; inline;' 'inline'
}
finally {
  Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
}
if ($script:failures -gt 0) { Write-Host "$($script:failures) errori" -ForegroundColor Red; exit 1 }
Write-Host 'Prova delle deleghe: tutto come atteso' -ForegroundColor Green
