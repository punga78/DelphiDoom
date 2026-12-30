# TEMPORARY HARNESS (issue #177): makes hook-gl.patch, the patch that hooks HarnessGl and the recorder
# into the four OpenGL games. It edits the files of this tree, writes the diff with `git diff` and puts the
# files back (git checkout). Run it from a clean tree; the patch is committed, the edits are not.
#
#   .\Tools\Verifica\opengl\Genera-Patch.ps1
#
# The patch touches only:
#   IdTech1\Doom\GLDoom32.dpr, IdTech1\Heretic\GLHeretic32.dpr, IdTech1\Hexen\GLHexen32.dpr, IdTech1\Strife\GLStrife32.dpr  (the harness units)
#   IdTech1\OpenGl\Legacy\gl_main.pas     one call after ReadImplementationProperties (installs the thunks)
#   IdTech1\OpenGl\Legacy\DelphiDoom.Engine.GlLevel.Preprocessor.pas   one call after the walls of the level are prepared
#   IdTech1\Base\DelphiDoom.Engine.Level.Loader.pas   one call at the end of SetupLevel (the level is loaded)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
Set-Location $root
$crlf = "`r`n"
$utf8 = New-Object System.Text.UTF8Encoding($false)

# the harness itself (ToolsVerifica) may be being edited: only the files the patch touches have to be clean
$dirty = git -c core.safecrlf=false status --porcelain --untracked-files=no -- IdTech1 Framework\Sistema\OpenGlBinding
if ($dirty) { throw "L'albero non e' pulito: $dirty" }

function Edit-File([string]$relative, [scriptblock]$edit) {
  $path = Join-Path $root $relative
  $bytes = [System.IO.File]::ReadAllBytes($path)
  $hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
  $text = [System.IO.File]::ReadAllText($path)
  # the trees have files with CRLF and files with LF: the anchors follow the file
  $script:crlf = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
  $text = & $edit $text
  $enc = New-Object System.Text.UTF8Encoding($hasBom)
  [System.IO.File]::WriteAllText($path, $text, $enc)
}

function Replace-Once([string]$text, [string]$old, [string]$new) {
  $index = $text.IndexOf($old)
  if ($index -lt 0) { throw "Testo non trovato: $old" }
  if ($text.IndexOf($old, $index + 1) -ge 0) { throw "Testo non unico: $old" }
  return $text.Substring(0, $index) + $new + $text.Substring($index + $old.Length)
}

$units = @(
  'Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.Types',
  'Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.Intf',
  'Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.Fnv',
  'Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.PixelFormats',
  'Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.ClientArrays',
  'Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.Encoder',
  'Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.CallRecorder',
  'Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.HookTable',
  'Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.Installer',
  'Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.Session',
  'Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.Thunks',
  'Framework\Sistema\OpenGlBinding\Recorder\DelphiDoom.OpenGl.Recorder.Hook'
)
$unitLines = ''
foreach ($u in $units) {
  $name = Split-Path $u -Leaf
  $unitLines += "  $name in '..\..\$u.pas',$crlf"
}
$unitLines += "  HarnessGl in '..\..\Tools\Verifica\opengl\HarnessGl.pas',$crlf"

foreach ($dpr in @('IdTech1\Doom\GLDoom32.dpr', 'IdTech1\Heretic\GLHeretic32.dpr', 'IdTech1\Hexen\GLHexen32.dpr', 'IdTech1\Strife\GLStrife32.dpr')) {
  Edit-File $dpr {
    param($t)
    Replace-Once $t "  gl_main in '..\OpenGl\Legacy\gl_main.pas'," ($unitLines + "  gl_main in '..\OpenGl\Legacy\gl_main.pas',")
  }
}

# the context of the window (it was in gl_main.pas before the fetta 7 of the issue 177): extensions read and frame shown
Edit-File 'IdTech1\OpenGl\Legacy\DelphiDoom.Engine.GlContext.pas' {
  param($t)
  $t = Replace-Once $t "implementation$crlf${crlf}uses$crlf" "implementation$crlf${crlf}uses$crlf  HarnessGl,$crlf"
  $t = Replace-Once $t "  ReadImplementationProperties;$crlf" "  ReadImplementationProperties;$crlf  HarnessGl_AfterExtensions;$crlf"
  Replace-Once $t "  Winapi.Windows.SwapBuffers(FDeviceContext);$crlf" "  Winapi.Windows.SwapBuffers(FDeviceContext);$crlf  HarnessGl_FrameEnd;$crlf"
}

# since #177 (ondata 3) the level is prepared by TEngineGlLevelPreprocessor: the hook follows the old point (after the walls)
Edit-File 'IdTech1\OpenGl\Legacy\DelphiDoom.Engine.GlLevel.Preprocessor.pas' {
  param($t)
  $t = Replace-Once $t "implementation$crlf${crlf}uses$crlf" "implementation$crlf${crlf}uses$crlf  HarnessGl,$crlf"
  Replace-Once $t "  FWalls.BeginLevel(TSetupBaseRoutines.numsegs);$crlf" ("  FWalls.BeginLevel(TSetupBaseRoutines.numsegs);$crlf" + "  HarnessGl_AfterPreprocess(TGlRenderRoutines.gld_vertexes, TGlRenderRoutines.gld_texcoords, FNumVertexes, TGlRenderRoutines.sectorloops);$crlf")
}

Edit-File 'IdTech1\Base\DelphiDoom.Engine.Composition.pas' {
  param($t)
  $t = Replace-Once $t "implementation$crlf${crlf}uses$crlf" "implementation$crlf${crlf}uses$crlf  HarnessGl,$crlf"
  # issue #273: the composition root calls TSystemRoutines.I_ConfigureClock (no delegate any more)
  $t = Replace-Once $t "  TSystemRoutines.I_ConfigureClock(LClock);$crlf" "  LClock := HarnessGl_Clock(LClock);$crlf  TSystemRoutines.I_ConfigureClock(LClock);$crlf"
  Replace-Once $t "    TEngineParityInputGate.Create(TEngineInputGate.Create, AParity), TEngineScreenSize.Create," "    HarnessGl_InputGate(TEngineParityInputGate.Create(TEngineInputGate.Create, AParity)), TEngineScreenSize.Create,"
}

Edit-File 'IdTech1\Base\DelphiDoom.Engine.Level.Loader.pas' {  param($t)
  $t = Replace-Once $t "implementation$crlf${crlf}uses$crlf" "implementation$crlf${crlf}uses$crlf  HarnessGl,$crlf"
  Replace-Once $t "  FinishLevel;$crlf" "  FinishLevel;$crlf  HarnessGl_AfterLevel(LMapName, Self, AEpisode, AMap, APlayerMask, Ord(ASkill));$crlf"
}

$patch = Join-Path $PSScriptRoot 'hook-gl.patch'
git -c core.safecrlf=false diff --output=$patch -- IdTech1 Framework\Sistema\OpenGlBinding
git -c core.safecrlf=false checkout -- IdTech1
Write-Host "Scritto $patch"
