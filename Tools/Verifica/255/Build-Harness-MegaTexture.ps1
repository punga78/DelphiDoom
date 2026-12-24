# Issue #255 (Doom 3, phase 8, ARB2 backend): builds and runs the parity check of the mega textures (idMegaTexture and
# idTextureLevel of renderer\MegaTexture.cpp) against the REAL Doom 3 sources, and writes the golden files of
# Tests\Data\D3Backend\megatexture\golden from the scenarios of Tests\Data\D3Backend\megatexture\scenarios.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 (the real
# idlib, patched in the scratch COPY as that script says) and adds, cut out of the source at build time (see the header of
# harness_megatexture.cpp): the enums of Material.h and Image.h, MegaTexture.h, and MegaTexture.cpp from its cvars to the
# line before TargaHeader. Patches to the copy (none touches the logic): the idCVar stub of precompiled.h keeps an integer
# value and the modified flag; "private:" of MegaTexture.h is "public:"; the _alloca of R_EmptyLevelImage is a malloc; the
# two ints of the label colour of UpdateTile have a (byte) cast (C++11 refuses the narrowing).
# The files of the scenarios are synthetic (written by the harness into the scratch folder); no data of Doom 3 is read.
#
# Usage: Tools\Verifica\255\Build-Harness-MegaTexture.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255megatexture'),
	[switch]$NoBuild
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$src = Join-Path $env:TEMP 'dd255megatexturesrc'
$data = Join-Path $root 'Tests\Data\D3Backend\megatexture'

function Read-Text($path) { [IO.File]::ReadAllText($path, [Text.Encoding]::GetEncoding(1252)).Replace("`r`n", "`n") }
function Write-Text($path, $text) { [IO.File]::WriteAllText($path, $text, [Text.Encoding]::GetEncoding(1252)) }
function Get-Match($text, $pattern, $what) {
	$m = [regex]::Match($text, $pattern)
	if (-not $m.Success) { throw "not found: $what" }
	return $m.Value
}
function Replace-Once($text, $old, $new, $what) {
	$i = $text.IndexOf($old)
	if ($i -lt 0) { throw "not found: $what" }
	return $text.Substring(0, $i) + $new + $text.Substring($i + $old.Length)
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
		(Get-Match $image '(?s)typedef enum \{\s*TD_SPECULAR.*?\} textureDepth_t;' 'textureDepth_t') + "`n"

	$headerText = Read-Text (Join-Path $neo 'renderer\MegaTexture.h')
	$start = $headerText.IndexOf('class idTextureTile {')
	if ($start -lt 0) { throw 'MegaTexture.h layout changed' }
	$header = $headerText.Substring($start).Replace('private:', 'public:')

	$cppText = Read-Text (Join-Path $neo 'renderer\MegaTexture.cpp')
	$start = $cppText.IndexOf('idCVar idMegaTexture::r_megaTextureLevel')
	$end = $cppText.IndexOf('typedef struct _TargaHeader')
	if ($start -lt 0 -or $end -lt 0) { throw 'MegaTexture.cpp layout changed' }
	$end = $cppText.LastIndexOf('//====', $end)
	$code = Replace-Once $cppText.Substring($start, $end - $start) 'byte	*data = (byte *)_alloca( c*4 );' 'byte	*data = (byte *)malloc( c*4 );' '_alloca of R_EmptyLevelImage'
	# the colour of the labels of UpdateTile is an int in a byte initializer list: an error of C++11 (bcc32c has no option
	# to make it a warning), accepted by the compiler of the original; the casts keep the same low byte
	$code = Replace-Once $code '{ 255 * localX / TILE_PER_LEVEL, 255 * localY / TILE_PER_LEVEL, 0, 0 }' '{ (byte)( 255 * localX / TILE_PER_LEVEL ), (byte)( 255 * localY / TILE_PER_LEVEL ), 0, 0 }' 'colour of the labels'

	$driver = Read-Text (Join-Path $here 'harness_megatexture.cpp')
	$driver = $driver.Replace('@@TYPES@@', $types).Replace('@@HEADER@@', $header).Replace('@@CODE@@', $code)
	Write-Text (Join-Path $src 'main_megatexture_full.cpp') $driver

	# the idCVar stub: an integer value and the modified flag, made modified as CVarSystem.cpp does; the same text is not a change
	$pre = Read-Text (Join-Path $src 'precompiled.h')
	$old = (Get-Match $pre '(?m)^class idCVar \{[^\n]*' 'idCVar stub')
	$new = 'class idCVar { public: idCVar(const char *n, const char *v, int, const char *, float = 0, float = 0) : cvName(n), intValue(atoi(v)), modified(true) { if (count < 64) { list[count++] = this; } } ' +
		'bool GetBool(void) const { return intValue != 0; } int GetInteger(void) const { return intValue; } float GetFloat(void) const { return (float)intValue; } ' +
		'bool IsModified(void) const { return modified; } void ClearModified(void) { modified = false; } void SetInteger(int v) { if (v != intValue) { intValue = v; modified = true; } } ' +
		'const char *cvName; int intValue; bool modified; static idCVar *list[64]; static int count; };'
	Write-Text (Join-Path $src 'precompiled.h') ($pre.Replace($old, $new))

	# the C++ library headers of bcc32c need this define with the options of the 108 build
	$b = Read-Text (Join-Path $src 'Build-Harness.ps1')
	Write-Text (Join-Path $src 'Build-Harness.ps1') $b.Replace('-c -w -std=c++11 -I. "harness\$Main"', '-c -w -D_HAS_NOEXCEPT_FUNCTION_TYPE=0 -I. "harness\$Main"')
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_megatexture_full.cpp'
	if (-not (Test-Path $exe)) { throw 'harness not built' }
}

$golden = Join-Path $data 'golden'
New-Item -ItemType Directory -Force $golden | Out-Null
foreach ($scn in Get-ChildItem (Join-Path $data 'scenarios\*.scn') | Sort-Object Name) {
	$name = [IO.Path]::GetFileNameWithoutExtension($scn.Name)
	$files = Join-Path $Work ('files_' + $name)
	if (Test-Path $files) { Remove-Item -Recurse -Force $files }
	$target = Join-Path $golden ($name + '.golden.txt')
	& $exe $scn.FullName $target $files
	if ($LASTEXITCODE -ne 0) { throw "harness failed on $name (exit $LASTEXITCODE)" }
	Remove-Item -Recurse -Force $files
	Write-Host ("{0,-24} {1,8} lines" -f $name, (Get-Content $target | Measure-Object -Line).Lines)
}
