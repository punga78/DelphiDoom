# TEMPORARY HARNESS (issue #177): builds the OpenGL games with the GL call recorder and the hooks of
# hook-gl.patch, and copies the executables to <this tree>\harness_out\<Game>_GL_OLD.exe / _GL_NEW.exe.
# Never starts a game. The executables are built with the environment variable DCC_Define=GLRECORD
# (the dproj of every game has  $(DCC_Define)  in its defines): the recorder exists only in them.
#
#   .\Tools\Verifica\opengl\Compila.ps1 -Which New [-Game GLDoom,GLHeretic,GLHexen,GLStrife]
#   .\Tools\Verifica\opengl\Compila.ps1 -Which Old -OldTree C:\Progetti\DelphiDoom\.claude\worktrees\gl-old
#
# New: this tree. Old: a tree of the commit to compare with (for issue #177: 33b284eb, made with
#   git worktree add <folder> 33b284eb ); the script copies the recorder and the harness into it.
# The patch is applied before the build and taken away after.
param(
  [Parameter(Mandatory = $true)][ValidateSet('Old', 'New')][string]$Which,
  [string]$OldTree = '',
  [string[]]$Game = @('GLDoom', 'GLHeretic', 'GLHexen', 'GLStrife')
)
$ErrorActionPreference = 'Stop'
$here = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$patch = Join-Path $PSScriptRoot 'hook-gl.patch'
$out = Join-Path $here 'harness_out'
New-Item -ItemType Directory -Force $out | Out-Null

if ($Which -eq 'Old') {
  if ($OldTree -eq '') { throw 'Serve -OldTree per il vecchio' }
  $tree = (Resolve-Path $OldTree).Path
  # un albero di prima della #226 ha le cartelle di Libs\ (e la patch con quei percorsi); uno di dopo, di Framework\
  $recorderFolder = 'Framework\Sistema\OpenGlBinding\Recorder'
  if (Test-Path (Join-Path $tree 'Libs\OpenGlBinding')) {
    $recorderFolder = 'Libs\OpenGlBinding\Recorder'
    $patch = Join-Path $PSScriptRoot 'hook-gl.pre226.patch'
    # prima della fetta 7 della #177 (unit GlContext) i ganci stavano in gl_main.pas: patch del 2026-11-15 (f1865b58a), che applica a 4282c434d
    if (-not (Test-Path (Join-Path $tree 'Libs\OpenGl\Legacy\DelphiDoom.Engine.GlContext.pas'))) {
      $patch = Join-Path $PSScriptRoot 'hook-gl.pre-glcontext.patch'
    }
  }
  New-Item -ItemType Directory -Force (Join-Path $tree $recorderFolder) | Out-Null
  New-Item -ItemType Directory -Force (Join-Path $tree 'Tools\Verifica\opengl') | Out-Null
  Copy-Item (Join-Path $here 'Framework\Sistema\OpenGlBinding\Recorder\*.pas') (Join-Path $tree $recorderFolder) -Force
  # prima di F06 del #266 (renderer OpenGL a classi) il contesto della patch nel preprocessore del livello era un altro
  $render = Join-Path $tree 'IdTech1\OpenGl\Legacy\gl_render.pas'
  if ((Test-Path $render) -and -not (Select-String -Path $render -Pattern 'TGlRenderRoutines' -Quiet)) {
    $patch = Join-Path $PSScriptRoot 'hook-gl.pre266.patch'
  }
  # prima dell'ondata 11 della #266 (stato della logica e del renderer OpenGL come class var) il contesto era un altro
  $setup = Join-Path $tree 'IdTech1\Base\p_setup.pas'
  if ($patch -eq (Join-Path $PSScriptRoot 'hook-gl.patch') -and (Test-Path $setup) -and -not (Select-String -Path $setup -Pattern 'class var' -Quiet)) {
    $patch = Join-Path $PSScriptRoot 'hook-gl.pre266w11.patch'
  }
  # prima dell'ondata 11 della #185 (w_wad e g_game in metodi statici: TWadRoutines, TGameSession) l'harness usa le routine libere
  $harness = 'HarnessGl.pas'
  $wadUnit = @('IdTech1\Base\w_wad.pas', 'Base\w_wad.pas') | ForEach-Object { Join-Path $tree $_ } | Where-Object { Test-Path $_ } | Select-Object -First 1
  if ($wadUnit -and -not (Select-String -Path $wadUnit -Pattern 'TWadRoutines' -Quiet)) { $harness = 'HarnessGl.pre185w11.pas' }
  Copy-Item (Join-Path $PSScriptRoot $harness) (Join-Path $tree 'Tools\Verifica\opengl\HarnessGl.pas') -Force
} else {
  $tree = $here
}
Set-Location $tree
New-Item -ItemType Directory -Force logs | Out-Null

git apply $patch
if ($LASTEXITCODE -ne 0) { throw "git apply $patch fallito in $tree" }
$savedDefine = $env:DCC_Define
$env:DCC_Define = 'GLRECORD'
try {
  foreach ($g in $Game) {
    $project = "${g}32"
    $folder = $g.Substring(2)
    & .\Tools\build.bat $project Release
    $log = "logs\$project.log"
    $errors = @(Select-String -Path $log -Pattern '\berror\b|\[Fatal Error\]|Fatal:' -CaseSensitive:$false)
    Write-Host "== $Which $project : $($errors.Count) error lines (see $tree\$log)"
    $errors | Select-Object -First 15 | ForEach-Object { Write-Host $_.Line }
    $exe = "bin\Win32\Release\$folder\$project.exe"
    if ($errors.Count -eq 0 -and (Test-Path $exe)) {
      $target = Join-Path $out "${g}_GL_$($Which.ToUpper()).exe"
      Copy-Item $exe $target -Force
      Write-Host "   -> $target"
    }
  }
}
finally {
  $env:DCC_Define = $savedDefine
  git apply -R $patch
}
