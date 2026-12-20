# Issue #255 (Doom 3, phase 8, ARB2 backend, slice 4: the uploads of the images): builds and runs the parity harness against the
# REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). Cuts out of the source at build time (see the header of
# harness_images.cpp): the enums of Material.h and Image.h, tmu_t/glstate_t and two sizes of tr_local.h, GL_SelectTexture of
# tr_backend.cpp, mipBlendColors, MakePowerOfTwo and eight members of idImage of Image_load.cpp, the generator functions of
# Image_init.cpp (R_RampImage .. R_QuadraticImage), R_SetBorderTexels, R_MipMap and R_BlendOverTexture of Image_process.cpp,
# GL_CheckErrors of RenderSystem_init.cpp, the lookup table and idMath::Init, InvSqrt, Sqrt, Fabs of idlib\math. Every scenario
# Tests\Data\D3Backend\images\scenarios\<name>.scn gives Tests\Data\D3Backend\images\golden\<name>.golden.txt.
#
# Usage: Tools\Verifica\255\Build-Harness-Images.ps1 [-Reference <path>] [-Work <scratch>] [-NoBuild] [-Only <scenario>]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255images'),
	[string]$Compiler = 'C:\Program Files (x86)\Embarcadero\Studio\22.0\bin\bcc32c.exe',
	[switch]$NoBuild,
	[string]$Only = ''
)

$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3Backend\images'

function Read-Text($path) { [IO.File]::ReadAllText($path, [Text.Encoding]::GetEncoding(1252)).Replace("`r`n", "`n") }
function Write-Text($path, $text) { [IO.File]::WriteAllText($path, $text, [Text.Encoding]::GetEncoding(1252)) }
function Get-Match($text, $pattern, $what) {
	$m = [regex]::Match($text, $pattern)
	if (-not $m.Success) { throw "not found: $what" }
	return $m.Value
}
# a function definition: its first line starts at column 0, the parameters reach '{' without ';', the body ends at the first '}' at column 0
function Get-Function($text, $name) {
	return (Get-Match $text ("(?ms)^[A-Za-z_][^\n(;]*\b" + [regex]::Escape($name) + "\([^;{]*?\{[ \t]*\n.*?^\}[ \t]*\n") $name)
}

$exe = Join-Path $Work 'harness_images.exe'
if (-not $NoBuild) {
	if (-not (Test-Path $Compiler)) { throw "bcc32c not found: $Compiler" }
	if (Test-Path $Work) { Remove-Item -Recurse -Force $Work }
	New-Item -ItemType Directory -Force $Work | Out-Null
	Copy-Item (Join-Path $neo 'renderer\glext.h') (Join-Path $Work 'glext.h')

	$material = Read-Text (Join-Path $neo 'renderer\Material.h')
	$materialTypes = (Get-Match $material '(?s)typedef enum \{\s*TF_LINEAR.*?\} textureFilter_t;' 'textureFilter_t') + "`n" +
		(Get-Match $material '(?s)typedef enum \{\s*TR_REPEAT.*?\} textureRepeat_t;' 'textureRepeat_t')
	$image = Read-Text (Join-Path $neo 'renderer\Image.h')
	$imageTypes = (Get-Match $image '(?s)typedef enum \{\s*TD_SPECULAR.*?\} textureDepth_t;' 'textureDepth_t') + "`n" +
		(Get-Match $image '(?s)typedef enum \{\s*TT_DISABLED.*?\} textureType_t;' 'textureType_t')
	$local = Read-Text (Join-Path $neo 'renderer\tr_local.h')
	$localTypes = (Get-Match $local '(?s)typedef struct \{\s*int\s+current2DMap;.*?\} glstate_t;' 'tmu_t, glstate_t') + "`n" +
		(Get-Match $local 'const int FALLOFF_TEXTURE_SIZE\s*=\s*\d+;' 'FALLOFF_TEXTURE_SIZE') + "`n" +
		(Get-Match $local 'const int FOG_ENTER_SIZE\s*=\s*\d+;' 'FOG_ENTER_SIZE')
	$backend = Get-Function (Read-Text (Join-Path $neo 'renderer\tr_backend.cpp')) 'GL_SelectTexture'

	$process = Read-Text (Join-Path $neo 'renderer\Image_process.cpp')
	$processCode = ''
	foreach ($name in 'R_SetBorderTexels', 'R_MipMap', 'R_BlendOverTexture') { $processCode += (Get-Function $process $name) + "`n" }
	$checkErrors = Get-Function (Read-Text (Join-Path $neo 'renderer\RenderSystem_init.cpp')) 'GL_CheckErrors'

	$load = Read-Text (Join-Path $neo 'renderer\Image_load.cpp')
	$imageLoad = (Get-Match $load '(?s)static byte\s+mipBlendColors\[16\]\[4\] = \{.*?\};' 'mipBlendColors') + "`n"
	foreach ($name in 'MakePowerOfTwo', 'idImage::SelectInternalFormat', 'idImage::SetImageFilterAndRepeat', 'idImage::GetDownsize',
		'idImage::GenerateImage', 'idImage::GenerateCubeImage', 'idImage::PurgeImage', 'idImage::Bind',
		'idImage::CopyFramebuffer', 'idImage::UploadScratch') {
		$imageLoad += (Get-Function $load $name) + "`n"
	}
	$init = Read-Text (Join-Path $neo 'renderer\Image_init.cpp')
	# from the comment of R_RampImage to the separator after R_QuadraticImage
	$start = $init.IndexOf("R_RampImage")
	$start = $init.LastIndexOf("`n/*", $start) + 1
	$end = $init.IndexOf("`n//=====", $init.IndexOf("void R_QuadraticImage"))
	$imageInit = $init.Substring($start, $end - $start + 1)

	$mathHeader = Read-Text (Join-Path $neo 'idlib\math\Math.h')
	$mathPrivate = (Get-Match $mathHeader '(?s)enum \{\s*LOOKUP_BITS.*?\};' 'idMath enum') + "`n" +
		(Get-Match $mathHeader '(?s)union _flint \{.*?\};' '_flint') + "`n" +
		"	static dword iSqrt[SQRT_TABLE_SIZE];`n	static bool initialized;`n"
	$mathCode = "dword idMath::iSqrt[idMath::SQRT_TABLE_SIZE];`nbool idMath::initialized;`n" +
		(Get-Function (Read-Text (Join-Path $neo 'idlib\math\Math.cpp')) 'idMath::Init') + "`n"
	foreach ($name in 'idMath::InvSqrt', 'idMath::Sqrt', 'idMath::Fabs') { $mathCode += (Get-Function $mathHeader $name) + "`n" }

	$driver = Read-Text (Join-Path $here 'harness_images.cpp')
	$driver = $driver.Replace('@@MATH_PRIVATE@@', $mathPrivate).Replace('@@MATH_FUNCTIONS@@', $mathCode)
	$driver = $driver.Replace('@@MATERIAL_TYPES@@', $materialTypes).Replace('@@IMAGE_TYPES@@', $imageTypes)
	$driver = $driver.Replace('@@TRLOCAL_TYPES@@', $localTypes).Replace('@@BACKEND@@', $backend)
	$driver = $driver.Replace('@@PROCESS@@', $processCode).Replace('@@CHECK_ERRORS@@', $checkErrors)
	$driver = $driver.Replace('@@IMAGE_LOAD@@', $imageLoad).Replace('@@IMAGE_INIT@@', $imageInit)
	Write-Text (Join-Path $Work 'main_images.cpp') $driver

	Push-Location $Work
	try {
		# NDEBUG: the asserts of idMath do nothing, as in the release build of the game
		$out = & $Compiler -w -DNDEBUG -I. main_images.cpp -o harness_images.exe 2>&1
		if ($LASTEXITCODE -ne 0) { $out | Where-Object { "$_" -match 'error' } | Select-Object -First 30 | ForEach-Object { Write-Host $_ }; throw 'compilation failed' }
	} finally {
		Pop-Location
	}
	if (-not (Test-Path $exe)) { throw 'harness not built' }
}

New-Item -ItemType Directory -Force (Join-Path $data 'golden') | Out-Null
foreach ($scn in Get-ChildItem (Join-Path $data 'scenarios\*.scn') | Sort-Object Name) {
	$name = [IO.Path]::GetFileNameWithoutExtension($scn.Name)
	if ($Only -and ($name -ne $Only)) { continue }
	$golden = Join-Path $data "golden\$name.golden.txt"
	& $exe $scn.FullName $golden
	if ($LASTEXITCODE -ne 0) { Write-Host "FAILED $name (exit $LASTEXITCODE)"; continue }
	Write-Host ("{0,-28} {1,6} lines" -f $name, (Get-Content $golden | Measure-Object -Line).Lines)
}
