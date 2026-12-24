# Generates DelphiDoom.OpenGl.Recorder.Thunks.pas: one recording thunk for every gl*/glu* function that the
# OpenGL renderer (IdTech1\OpenGl\Legacy) uses and that dglOpenGL.pas declares as a procedure variable.
#
#   .\Framework\Sistema\OpenGlBinding\Recorder\Genera-Thunks.ps1
#
# The list of functions is not written by hand: it is every identifier gl[A-Z]... / glu[A-Z]... found in the
# unit of IdTech1\OpenGl\Legacy that has BOTH a type  TglXxx = procedure|function(...)  and a variable
#   glXxx: TglXxx;   in Framework\Sistema\OpenGlBinding\dglOpenGL.pas. wgl* (context) functions are not recorded.
# Run it again after a function is added to (or taken away from) the renderer, and commit the result.
#
# Issue #255 (backend ARB2 of Doom 3, slice 0): the functions of $backendNames below, which the ARB2 backend calls
# (docs\DOOM3_BACKEND_ARB2.md, section 2; glClearStencil, glDepthRange and glDrawBuffer from slice 2, glGetError and glTexParameterfv from slice 4, glReadBuffer and glCopyTexImage2D from slice 8) and the legacy
# renderer does not, are added AFTER the functions of the legacy
# renderer: the thunks of those keep their index and their text, so the streams of the legacy renderer do not change.
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..\..')).Path
$binding = Get-Content -Raw -Encoding UTF8 (Join-Path $root 'Framework\Sistema\OpenGlBinding\dglOpenGL.pas')
$legacy = ''
Get-ChildItem (Join-Path $root 'IdTech1\OpenGl\Legacy') -Filter *.pas | ForEach-Object { $legacy += (Get-Content -Raw $_.FullName) + "`n" }

$names = [regex]::Matches($legacy, '\b(glu?[A-Z][A-Za-z0-9]*)\b') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique
$backendNames = @(
  'glActiveStencilFaceEXT', 'glBindProgramARB', 'glClientActiveTextureARB', 'glColorPointer', 'glCompressedTexImage2DARB',
  'glCullFace', 'glClearStencil', 'glDepthRange', 'glDrawBuffer',
  'glCopyTexSubImage2D', 'glDeleteProgramsARB', 'glDepthBoundsEXT', 'glDisableVertexAttribArrayARB', 'glDrawElements',
  'glEnableVertexAttribArrayARB', 'glGenProgramsARB', 'glGetError', 'glLoadMatrixf', 'glNormalPointer', 'glPolygonOffset',
  'glProgramEnvParameter4fvARB', 'glProgramLocalParameter4fvARB', 'glProgramStringARB', 'glStencilMask', 'glTexParameterfv',
  'glVertexAttribPointerARB', 'glColor3fv', 'glTexEnvfv', 'glReadBuffer', 'glCopyTexImage2D')
$legacyFound = @($names | Where-Object { $binding -match "(?m)^\s*$_\s*:\s*T$_\s*;" })
$extra = @($backendNames | Sort-Object -Unique | Where-Object { $legacyFound -notcontains $_ })
$names = @($names) + $extra

$typeRx = '(?m)^\s*Tgl_NAME_\s*=\s*(procedure|function)\s*(\((?<p>[^)]*)\))?\s*(:\s*(?<r>\w+))?\s*;'
$functions = @()
$unsupported = @()
foreach ($name in $names) {
  $varRx = "(?m)^\s*$name\s*:\s*T$name\s*;"
  if ($binding -notmatch $varRx) { continue }
  $rx = $typeRx.Replace('gl_NAME_', $name)
  $m = [regex]::Match($binding, $rx)
  if (-not $m.Success) { $unsupported += $name; continue }
  $params = @()
  $text = $m.Groups['p'].Value
  if ($text.Trim() -ne '') {
    foreach ($group in ($text -split ';')) {
      $g = $group.Trim()
      if ($g -eq '') { continue }
      $mode = ''
      if ($g -match '^(const|var|out)\s+') { $mode = $Matches[1]; $g = $g.Substring($Matches[0].Length) }
      $parts = $g -split ':'
      if ($parts.Count -ne 2) { $unsupported += "$name($g)"; continue }
      $type = $parts[1].Trim()
      foreach ($pn in ($parts[0] -split ',')) {
        # the parameters of a thunk take the prefix A of the style of the repository (docs\STILE.md, S08)
        $bare = $pn.Trim().TrimStart('_')
        $pname = 'A' + $bare.Substring(0, 1).ToUpper() + $bare.Substring(1)
        # a one letter parameter can make a reserved word (s -> AS)
        if (@('as', 'and', 'array', 'asm') -contains $pname.ToLower()) { $pname += 'Value' }
        $params += [pscustomobject]@{ Name = $pname; Type = $type; Mode = $mode }
      }
    }
  }
  $functions += [pscustomobject]@{ Name = $name; Kind = $m.Groups[1].Value; Params = $params; Result = $m.Groups['r'].Value }
}

function Get-ValueKind([string]$type, [string]$mode) {
  if ($mode -eq 'var' -or $mode -eq 'out') { return 'Pointer' }
  switch -Regex ($type) {
    '^GLenum$' { return 'Enum' }
    '^(GLfloat|GLclampf|Single)$' { return 'Single' }
    '^(GLdouble|GLclampd|Double)$' { return 'Double' }
    '^(GLint|GLuint|GLsizei|GLbitfield|GLboolean|GLubyte|GLbyte|GLshort|GLushort|Integer|Cardinal|Boolean|Byte|GLintptr|GLsizeiptr|GLint64|GLuint64)$' { return 'Integer' }
    '^(P\w+|Pointer|PAnsiChar|PChar)$' { return 'Pointer' }
    default { return $null }
  }
}

$bad = @()
foreach ($f in $functions) {
  foreach ($p in $f.Params) {
    if (-not (Get-ValueKind $p.Type $p.Mode)) { $bad += "$($f.Name): $($p.Name): $($p.Type)" }
  }
}
if ($bad.Count -gt 0 -or $unsupported.Count -gt 0) {
  $bad | ForEach-Object { Write-Host "TIPO NON GESTITO $_" }
  $unsupported | ForEach-Object { Write-Host "DICHIARAZIONE NON GESTITA $_" }
  throw 'Il generatore non conosce alcuni tipi: aggiungili a Get-ValueKind'
}

$sb = New-Object System.Text.StringBuilder
function Add([string]$line) { [void]$sb.Append($line).Append("`r`n") }

Add '{******************************************************************************}'
Add '{                                                                              }'
Add '{  DelphiDoom: OpenGL call recorder - the recording thunks (GENERATED)         }'
Add '{                                                                              }'
Add ('{  ' + 'Generated by Genera-Thunks.ps1 (Framework\Sistema\OpenGlBinding\Recorder):'.PadRight(76) + '}')
Add ('{  ' + 'do not edit by hand.'.PadRight(76) + '}')
Add '{  Licensed under the GNU General Public License, version 2 or later           }'
Add '{                                                                              }'
Add '{******************************************************************************}'
Add '// One thunk for every gl/glu function of dglOpenGL.pas that the renderer uses. A thunk has the'
Add '// signature of the function it replaces: it writes the call into the recording session and then'
Add '// calls the original. The unit is compiled only into a test executable (see Hook.pas).'
Add 'unit DelphiDoom.OpenGl.Recorder.Thunks;'
Add ''
Add '{$I DelphiDoom.OpenGl.Recorder.inc}'
Add ''
Add 'interface'
Add ''
Add 'uses'
Add '  DelphiDoom.OpenGl.Recorder.Intf;'
Add ''
Add '/// <summary>The table of the recorded functions: the variables of dglOpenGL and their thunks</summary>'
Add 'function CreateGlHookTable: IGlHookTable;'
Add ''
Add 'implementation'
Add ''
Add 'uses'
Add '  dglOpenGL,'
Add '  DelphiDoom.OpenGl.Recorder.Types,'
Add '  DelphiDoom.OpenGl.Recorder.Session,'
Add '  DelphiDoom.OpenGl.Recorder.HookTable;'
Add ''
Add 'const'
Add "  FUNCTION_COUNT = $($functions.Count);"
Add ''
Add 'type'
Add '  // the functions of the driver that the thunks call, by index'
Add '  TGlOriginals = class sealed'
Add '  public'
Add '    class var'
Add '      Functions: array[0..FUNCTION_COUNT - 1] of Pointer;'
Add '  end;'
Add ''

$index = 0
foreach ($f in $functions) {
  $sig = ($f.Params | ForEach-Object {
      $prefix = ''
      if ($_.Mode -ne '') { $prefix = $_.Mode + ' ' }
      "$prefix$($_.Name): $($_.Type)"
    }) -join '; '
  $values = ($f.Params | ForEach-Object {
      $kind = Get-ValueKind $_.Type $_.Mode
      $n = $_.Name
      if ($_.Mode -eq 'var' -or $_.Mode -eq 'out') { $n = "@$n" }
      switch ($kind) {
        'Enum' { "TGlValue.FromEnum($n)" }
        'Integer' { "TGlValue.FromInteger(Int64($n))" }
        'Single' { "TGlValue.FromSingle($n)" }
        'Double' { "TGlValue.FromDouble($n)" }
        'Pointer' { "TGlValue.FromPointer(Pointer($n))" }
      }
    }) -join ', '
  $args = ($f.Params | ForEach-Object { $_.Name }) -join ', '
  $head = "Hook_$($f.Name)"
  if ($sig -ne '') { $head += "($sig)" }
  if ($f.Kind -eq 'function') { $head = "function $head`: $($f.Result)" } else { $head = "procedure $head" }
  Add "$head; stdcall;"
  Add 'begin'
  Add "  GlSessionRecord('$($f.Name)', [$values]);"
  $call = "T$($f.Name)(TGlOriginals.Functions[$index])"
  if ($args -ne '') { $call += "($args)" } elseif ($f.Kind -eq 'function') { $call += '()' }  # glGetError: a call, not a cast
  if ($f.Kind -eq 'function') { Add "  Result := $call;" } else { Add "  $call;" }
  Add 'end;'
  Add ''
  $index++
}

Add 'function CreateGlHookTable: IGlHookTable;'
Add 'var'
Add '  LTable: TGlHookTable;'
Add 'begin'
Add '  LTable := TGlHookTable.Create(@TGlOriginals.Functions[0]);'
foreach ($f in $functions) {
  Add "  LTable.Add('$($f.Name)', @@$($f.Name), @Hook_$($f.Name));"
}
Add '  Result := LTable;'
Add 'end;'
Add ''
Add 'end.'

$out = Join-Path $PSScriptRoot 'DelphiDoom.OpenGl.Recorder.Thunks.pas'
[System.IO.File]::WriteAllText($out, $sb.ToString(), (New-Object System.Text.UTF8Encoding($true)))
Write-Host "Scritte $($functions.Count) funzioni in $out"
