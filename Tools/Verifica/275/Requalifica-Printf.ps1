<#
  Issue #275 (S8): le chiamate TDelphiRoutines.printf, sprintf e fprintf (qualificate dalla #275 parte 4) passano alle classi
  TConsolePrinter.Printf, TTextFormatter.Sprintf e TTextFileWriter.Fprintf (IdTech1\Common\DelphiDoom.Text.*, viste dalle unit
  che usano d_delphi). Cambia solo il testo `TDelphiRoutines.nome` sulla riga della chiamata: nessun'altra riga. Lettura e
  scrittura byte per byte (latin1): BOM e CRLF restano. Con -Scrivi scrive, senza solo conta.
  Uso: powershell -NoProfile -ExecutionPolicy Bypass -File Tools\Verifica\275\Requalifica-Printf.ps1 [-Scrivi]
#>
param([switch]$Scrivi)
$ErrorActionPreference = 'Stop'
$radice = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
Set-Location $radice
$latin1 = [Text.Encoding]::GetEncoding(28591)
$esclusi = @('IdTech1/Common/d_delphi.pas', 'Tests/Shim/OpenGlGame/d_delphi.pas')
$regola = [regex]'TDelphiRoutines\.(printf|sprintf|fprintf)\b'
$nuovo = @{ 'printf' = 'TConsolePrinter.Printf'; 'sprintf' = 'TTextFormatter.Sprintf'; 'fprintf' = 'TTextFileWriter.Fprintf' }
$file = 0; $chiamate = 0
foreach ($rel in @(git ls-files -- '*.pas' '*.inc' '*.dpr' | Where-Object { $_ -notmatch '^Reference' -and $esclusi -notcontains $_ })) {
  $path = Join-Path $radice $rel
  $testo = $latin1.GetString([IO.File]::ReadAllBytes($path))
  $mm = $regola.Matches($testo)
  if ($mm.Count -eq 0) { continue }
  $nt = $regola.Replace($testo, { param($m) $nuovo[$m.Groups[1].Value] })
  $file++; $chiamate += $mm.Count
  if ($Scrivi) { [IO.File]::WriteAllBytes($path, $latin1.GetBytes($nt)) }
}
Write-Output ("{0} file, {1} occorrenze{2}" -f $file, $chiamate, $(if ($Scrivi) { ' (scritte)' } else { ' (prova)' }))
