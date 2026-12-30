<#
  Issue #252: le tabelle dei menu dello schermo come le scriveva m_menu quando aveva i rami OPENGL. Legge M_InitMenus e
  M_Init di IdTech1\<Gioco>\m_menu.pas in un commit (predefinito la base della fetta), risolve OPENGL e DEBUG e scrive
  Tests\Data\RendererMenu\<Gioco>.<soft|gl>.<release|debug>.txt, con cui DelphiDoom.Tests.RendererMenu confronta le voci
  delle classi del renderer. Un commit dopo la fetta non ha piu' le voci del renderer in m_menu: non rilanciarlo su HEAD.

  Righe (campi separati da '|'):
    PAGE|pagina|numero di voci|prev|left|right|x|y|itemheight|texturebk|routine di disegno
    ITEM|pagina|indice|status|name|cmd|routine|variabile|alphaKey
    COMMAND|nomi del comando di console|routine

  Uso: powershell -NoProfile -File Tools\Verifica\252\Estrai-Menu.ps1 [-Commit 3d1b1d9ac] [-Out <cartella>]
#>
param([string]$Commit = '3d1b1d9ac', [string]$Out = '')
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
if ($Out -eq '') { $Out = Join-Path $root 'Tests\Data\RendererMenu' }
New-Item -ItemType Directory -Force $Out | Out-Null

# Le righe che il compilatore vede con questi define
function Select-Lines {
  param([string[]]$Lines, [string[]]$Defines)
  $text = ($Lines -join "`n") -replace '(\{\$\w+[^}]*\})', "`n`$1`n"
  $stack = New-Object System.Collections.Stack
  $active = $true
  foreach ($line in $text -split "`n") {
    if ($line -match '^\s*\{\$IF(N?)DEF\s+(\w+)\}') {
      $stack.Push($active)
      $defined = $Defines -contains $Matches[2]
      if ($Matches[1] -ne '') { $defined = -not $defined }
      $stack.Push($defined)
      $active = $active -and $defined
    }
    elseif ($line -match '^\s*\{\$IF\b') { throw "Direttiva non prevista: $line" }
    elseif ($line -match '^\s*\{\$ELSE') { $condition = $stack.Pop(); $outer = $stack.Peek(); $stack.Push(-not $condition); $active = $outer -and -not $condition }
    elseif ($line -match '^\s*\{\$ENDIF') { [void]$stack.Pop(); $active = $stack.Pop() }
    elseif ($active) { $line }
  }
}

# Il nome senza la classe che tiene le tabelle e le routine di m_menu
function Get-ShortName { param([string]$Value) $Value.Trim() -replace '^@', '' -replace '^(TMenuData|TMenuDefinitions|TMenuLocalRoutines)\.', '' }

function Get-Text { param([string]$Value) $Value.Trim() -replace "^'(.*)'$", '$1' }

foreach ($game in 'Doom', 'Heretic', 'Hexen', 'Strife') {
  $source = & git -C $root show "${Commit}:IdTech1/$game/m_menu.pas"
  if ($LASTEXITCODE -ne 0) { throw "git show $Commit $game" }
  foreach ($renderer in 'soft', 'gl') {
    foreach ($config in 'release', 'debug') {
      $defines = @(); if ($renderer -eq 'gl') { $defines += 'OPENGL' }; if ($config -eq 'debug') { $defines += 'DEBUG' }
      $lines = @(Select-Lines $source $defines | ForEach-Object { $_ -replace '//.*$', '' })
      # i numeri di voci: la posizione del nome ..._end nel suo elenco
      $ordinals = @{}
      $joined = $lines -join "`n"
      foreach ($enum in [regex]::Matches($joined, '(?s)\w+_e = \(([^)]*)\)')) {
        $position = 0
        foreach ($name in $enum.Groups[1].Value -split ',') { $ordinals[$name.Trim()] = $position; $position++ }
      }
      # le istruzioni, una per riga
      $flat = [regex]::Replace($joined, ':=\s*\n\s*', ':= ')
      $flat = [regex]::Replace($flat, '\n\s*;', ';')
      $pages = [ordered]@{}; $items = [ordered]@{}; $commands = @()
      $table = ''; $item = $null
      foreach ($line in $flat -split "`n") {
        if ($line -match '^\s*LPmi := @(?:\w+\.)?(\w+)\[0\];') { $table = $Matches[1]; $items[$table] = New-Object System.Collections.ArrayList; $item = @{}; [void]$items[$table].Add($item) }
        elseif ($line -match '^\s*inc\(LPmi\);') { $item = @{}; [void]$items[$table].Add($item) }
        elseif ($line -match '^\s*LPmi\.(\w+) := (.*);\s*$') { $item[$Matches[1]] = $Matches[2] }
        elseif ($line -match '^\s*(?:TMenuData|TMenuDefinitions)\.(\w+Def\d?)\.(\w+) := (.*);\s*$') {
          if (-not $pages.Contains($Matches[1])) { $pages[$Matches[1]] = @{} }
          if (-not $pages[$Matches[1]].ContainsKey($Matches[2])) { $pages[$Matches[1]][$Matches[2]] = $Matches[3] }
        }
        elseif ($line -match "C_AddCmd\('(menu_options?display[^']*)', @?(.*)\);") { $commands += 'COMMAND|' + $Matches[1] + '|' + (Get-ShortName $Matches[2]) }
      }
      $rows = New-Object System.Collections.ArrayList
      foreach ($page in $pages.Keys) {
        if ($page -notmatch '^Options(Display|Lightmap|Uncapped)') { continue }
        $def = $pages[$page]
        $count = $ordinals[($def.numitems -replace '^Ord\((\w+)\)$', '$1')]
        $table = ($def.menuitems -replace '^.*@\w+\.(\w+)\)$', '$1')
        if ($items[$table].Count -ne $count) { throw "$game $renderer $page : $count voci dichiarate, $($items[$table].Count) scritte" }
        $links = foreach ($link in 'prevMenu', 'leftMenu', 'rightMenu') { if ($def[$link]) { Get-ShortName $def[$link] } else { '' } }
        [void]$rows.Add((@('PAGE', $page, $count) + $links + @($def.x, $def.y, $def.itemheight, $def.texturebk, (Get-ShortName $def.drawproc))) -join '|')
        $index = 0
        foreach ($entry in $items[$table]) {
          $flag = $entry.pBoolVal.Trim() -replace '^@', ''; if ($flag -eq 'nil') { $flag = '' }
          $routine = Get-ShortName $entry.routine; if ($routine -eq 'nil') { $routine = '' }
          $key = Get-Text $entry.alphaKey; if ($key -eq '#0') { $key = '' }
          [void]$rows.Add((@('ITEM', $page, $index, $entry.status, (Get-Text $entry.name), (Get-Text $entry.cmd), $routine, $flag, $key)) -join '|')
          $index++
        }
      }
      foreach ($command in $commands) { [void]$rows.Add($command) }
      [IO.File]::WriteAllText((Join-Path $Out "$game.$renderer.$config.txt"), ($rows -join "`r`n") + "`r`n")
      Write-Output "$game.$renderer.$config : $($rows.Count) righe"
    }
  }
}
