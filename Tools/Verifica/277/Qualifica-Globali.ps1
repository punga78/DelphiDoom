<#
  Issue #277: qualifica i lettori di globali portate in una classe (`nome` -> `Classe.nome`, `unit.nome` ->
  `unit.Classe.nome`) nei sorgenti che vedono la unit che le dichiara. Le dichiarazioni si spostano a mano prima.

  Regole (commenti e stringhe esclusi, i byte del file restano quelli: BOM, CRLF e codifica conservati):
    - un file vede la unit se e' la unit stessa o se la nomina nella `uses`; un .inc si qualifica solo con -Forza
      (puo' essere incluso anche in una routine con una locale omonima);
    - non si qualifica un nome preceduto da `.` (campo, gia' qualificato) salvo `unit.nome`, ne' un nome seguito da
      `:` che non sia `:=` (dichiarazione, parametro, etichetta di un inizializzatore);
    - un file che dichiara lo stesso nome (locale, parametro, campo: `nome:` o `nome,` in una lista) non si tocca e
      viene elencato come DA VEDERE, salvo la unit che dichiara la globale (lista -Esclusi per i falsi allarmi);
    - con -Prova non scrive nulla.
  Uscita: elenco dei file con il numero di sostituzioni per nome; il compilatore trova i lettori mancati.
  Uso: Qualifica-Globali.ps1 -Unit r_span -Classe TRendererSpanDrawers -Nomi ds_xfrac,ds_yfrac [-Prova] [-Forza file,...]
#>
param(
  [Parameter(Mandatory = $true)][string]$Unit,
  [Parameter(Mandatory = $true)][string]$Classe,
  [Parameter(Mandatory = $true)][string[]]$Nomi,
  [switch]$Prova,
  [string[]]$Forza = @()
)
$ErrorActionPreference = 'Stop'
$radice = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
Set-Location $radice
$Nomi = @($Nomi | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$Forza = @($Forza | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$latin1 = [Text.Encoding]::GetEncoding(28591)
$lessico = [regex]'(?s)//[^\r\n]*|\{.*?\}|\(\*.*?\*\)|''(?:[^''\r\n]|'''')*'''
$files = git ls-files '*.pas' '*.inc' '*.dpr' | Where-Object { $_ -notmatch '^(Reference/|Tools/|Framework/Scripting/PascalScript/)' }
$totale = 0
foreach ($f in $files) {
  $bytes = [IO.File]::ReadAllBytes((Join-Path $radice $f))
  $testo = $latin1.GetString($bytes)
  $hit = $false
  foreach ($n in $Nomi) { if ($testo -match ('(?i)\b' + $n + '\b')) { $hit = $true; break } }
  if (-not $hit) { continue }
  $pulito = $lessico.Replace($testo, { param($m) $m.Value -replace '[^\r\n]', ' ' })
  $nomeFile = [IO.Path]::GetFileNameWithoutExtension($f)
  $isInc = $f.EndsWith('.inc')
  # un .inc puo' essere incluso sia dove il nome e' la globale sia in una routine che ha una locale omonima (le
  # versioni a thread di r_flat8, r_flat32, r_wall32): qualificarlo cambierebbe il significato senza errori
  if ($isInc -and ($Forza -notcontains $nomeFile)) {
    Write-Output ('DA VEDERE    {0}  .inc: controllare chi lo include' -f $f)
    continue
  }
  $vede = $isInc -or ($nomeFile -ieq $Unit)
  if (-not $vede) {
    foreach ($m in [regex]::Matches($pulito, '(?is)\buses\b(.*?);')) {
      if ($m.Groups[1].Value -match ('(?i)(^|[\s,])' + [regex]::Escape($Unit) + '($|[\s,])')) { $vede = $true; break }
    }
  }
  # unit.nome anche dove la uses non e' stata riconosciuta (sempre una qualifica esplicita)
  $edits = New-Object System.Collections.Generic.List[object]
  $conteggio = @{}
  foreach ($n in $Nomi) {
    $re = [regex]('(?i)\b' + $n + '\b')
    $decl = $false
    foreach ($m in $re.Matches($pulito)) {
      $dopo = $pulito.Substring($m.Index + $m.Length)
      $prima = $pulito.Substring(0, $m.Index)
      if ($prima -match '\.\s*$') { continue }
      if ($dopo -match '^\s*:(?!=)' -or ($dopo -match '^\s*(,\s*[A-Za-z_]\w*\s*)+:(?!=)')) { $decl = $true }
    }
    if ($decl -and $nomeFile -ine $Unit -and ($Forza -notcontains $nomeFile)) {
      Write-Output ('DA VEDERE    {0}  dichiara {1}' -f $f, $n)
      continue
    }
    foreach ($m in $re.Matches($pulito)) {
      $dopo = $pulito.Substring($m.Index + $m.Length)
      $prima = $pulito.Substring(0, $m.Index)
      if ($dopo -match '^\s*:(?!=)') { continue }
      if ($prima -match ('(?i)(?<![\w.])' + [regex]::Escape($Unit) + '\s*\.\s*$')) {
        $edits.Add([pscustomobject]@{ Pos = $m.Index; Len = 0; Text = $Classe + '.' }); $conteggio[$n] = 1 + [int]$conteggio[$n]; continue
      }
      if ($prima -match '\.\s*$') { continue }
      if ($prima -match '(?i)\b(function|procedure|constructor|destructor|property)\s+$') { continue }
      if (-not $vede) { continue }
      if ($dopo -match '^\s*(,\s*[A-Za-z_]\w*\s*)+:(?!=)') { continue }
      $edits.Add([pscustomobject]@{ Pos = $m.Index; Len = 0; Text = $Classe + '.' }); $conteggio[$n] = 1 + [int]$conteggio[$n]
    }
  }
  if ($edits.Count -eq 0) { continue }
  $sb = New-Object Text.StringBuilder $testo
  foreach ($e in ($edits | Sort-Object Pos -Descending)) { [void]$sb.Insert($e.Pos, $e.Text) }
  $totale += $edits.Count
  Write-Output ('{0,4}  {1}  {2}' -f $edits.Count, $f, (($conteggio.Keys | Sort-Object | ForEach-Object { $_ + '=' + $conteggio[$_] }) -join ' '))
  if (-not $Prova) { [IO.File]::WriteAllBytes((Join-Path $radice $f), $latin1.GetBytes($sb.ToString())) }
}
Write-Output ('Sostituzioni: {0}' -f $totale)
