# Issue #255 (Doom 3, phase 8, ARB2 backend, slice 9: the images of the files): builds and runs the parity check of the table
# of the images (idImageManager::ImageFromFile) and of the loading of their files (R_LoadImageProgram, R_LoadImage, LoadTGA,
# R_LoadCubeImages) against the REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 (the real
# idlib, patched in the scratch COPY as that script says) and adds, cut out of the source at build time (see the header of
# harness_imagefiles.cpp): the enums of Material.h and Image.h, the whole Image_process.cpp and Image_program.cpp, the loaders
# of Image_files.cpp (LoadJPG replaced by a stub) and four functions of idImageManager of Image_init.cpp.
# The data are commercial: the Delphi test TTestD3BackendImageFilesMarsCity writes them into the folder of
# DD_D3IMAGEFILES_FOLDER (outside the repository: refs.txt and the files it read under files\) and this script writes the
# answer of the C++ next to them (imagefiles.cpp.txt); the test compares it at its next run. Delete the folder after.
#
# Usage: Tools\Verifica\255\Build-Harness-ImageFiles.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild] [-External <folder>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255imagefiles'),
	[switch]$NoBuild,
	[string]$External = $env:DD_D3IMAGEFILES_FOLDER
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$src = Join-Path $env:TEMP 'dd255imagefilessrc'

function Read-Text($path) { [IO.File]::ReadAllText($path, [Text.Encoding]::GetEncoding(1252)).Replace("`r`n", "`n") }
function Write-Text($path, $text) { [IO.File]::WriteAllText($path, $text, [Text.Encoding]::GetEncoding(1252)) }
function Get-Match($text, $pattern, $what) {
	$m = [regex]::Match($text, $pattern)
	if (-not $m.Success) { throw "not found: $what" }
	return $m.Value
}
# a function definition: its first line starts at column 0, the parameters reach '{' without ';', the body ends at the first '}' at column 0
function Get-Function($text, $name) {
	return (Get-Match $text ("(?ms)^[A-Za-z_][^\n(;]*\b" + [regex]::Escape($name) + "\s*\([^;{]*?\{[ \t]*\n.*?^\}[ \t]*\n") $name)
}
# the text of a source after its last #include line
function Get-AfterIncludes($text, $what) {
	$m = [regex]::Matches($text, '(?m)^#include[^\n]*\n')
	if ($m.Count -eq 0) { throw "no include: $what" }
	$last = $m[$m.Count - 1]
	return $text.Substring($last.Index + $last.Length)
}

$exe = Join-Path $Work 'harness.exe'
if (-not $NoBuild) {
	if (Test-Path $src) { Remove-Item -Recurse -Force $src }
	New-Item -ItemType Directory -Force $src | Out-Null
	Copy-Item (Join-Path $root 'Tools\Verifica\108\*') $src -Recurse -Force

	$material = Read-Text (Join-Path $neo 'renderer\Material.h')
	$image = Read-Text (Join-Path $neo 'renderer\Image.h')
	$types = (Get-Match $material '(?s)typedef enum \{\s*TF_LINEAR.*?\} textureFilter_t;' 'textureFilter_t') + "`n" +
		(Get-Match $material '(?s)typedef enum \{\s*TR_REPEAT.*?\} textureRepeat_t;' 'textureRepeat_t') + "`n" +
		(Get-Match $image '(?s)typedef enum \{\s*TD_SPECULAR.*?\} textureDepth_t;' 'textureDepth_t') + "`n" +
		(Get-Match $image '(?s)typedef enum \{\s*TT_DISABLED.*?\} textureType_t;' 'textureType_t') + "`n" +
		(Get-Match $image '(?s)typedef enum \{\s*CF_2D.*?\} cubeFiles_t;' 'cubeFiles_t') + "`n" +
		(Get-Match $image '(?m)^#define\s+MAX_IMAGE_NAME[^\n]*' 'MAX_IMAGE_NAME') + "`n"

	$process = Get-AfterIncludes (Read-Text (Join-Path $neo 'renderer\Image_process.cpp')) 'Image_process.cpp'
	$program = Get-AfterIncludes (Read-Text (Join-Path $neo 'renderer\Image_program.cpp')) 'Image_program.cpp'

	$filesText = Read-Text (Join-Path $neo 'renderer\Image_files.cpp')
	$start = $filesText.IndexOf('static void LoadBMP( const char *name, byte **pic, int *width, int *height, ID_TIME_T *timestamp );')
	if ($start -lt 0) { throw 'Image_files.cpp layout changed' }
	$files = $filesText.Substring($start)
	$jpg = Get-Function $files 'LoadJPG'
	# libjpeg is not built: the stub asks the file (its timestamp) and loads nothing; the packs of Doom 3 have no .jpg
	$files = $files.Replace($jpg, "static void LoadJPG( const char *filename, unsigned char **pic, int *width, int *height, ID_TIME_T *timestamp ) {`n" +
		"`tif ( pic ) { *pic = NULL; }`n`tfileSystem->ReadFile( filename, NULL, timestamp );`n}`n")

	$init = Read-Text (Join-Path $neo 'renderer\Image_init.cpp')
	$initCode = (Get-Function $init 'idImageManager::AllocImage') + "`n" + (Get-Function $init 'idImageManager::ImageFromFunction') +
		"`n" + (Get-Function $init 'idImageManager::ImageFromFile') + "`n" + (Get-Function $init 'idImageManager::GetImage')

	$driver = Read-Text (Join-Path $here 'harness_imagefiles.cpp')
	$driver = $driver.Replace('@@TYPES@@', $types).Replace('@@PROCESS@@', $process).Replace('@@FILES@@', $files).Replace('@@PROGRAM@@', $program).Replace('@@INIT@@', $initCode)
	Write-Text (Join-Path $src 'main_imagefiles_full.cpp') $driver

	# the C++ library headers of bcc32c need this define with the options of the 108 build
	$b = Read-Text (Join-Path $src 'Build-Harness.ps1')
	Write-Text (Join-Path $src 'Build-Harness.ps1') $b.Replace('-c -w -std=c++11 -I. "harness\$Main"', '-c -w -D_HAS_NOEXCEPT_FUNCTION_TYPE=0 -I. "harness\$Main"')
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_imagefiles_full.cpp'
	if (-not (Test-Path $exe)) { throw 'harness not built' }
}

if (-not $External) {
	Write-Host 'no folder: set DD_D3IMAGEFILES_FOLDER (or -External) to the folder the Delphi test wrote'
	exit 0
}
& $exe $External
if ($LASTEXITCODE -ne 0) { throw "harness failed (exit $LASTEXITCODE)" }
Write-Host ("{0,-24} {1,8} lines" -f 'imagefiles.cpp.txt', (Get-Content (Join-Path $External 'imagefiles.cpp.txt') | Measure-Object -Line).Lines)
