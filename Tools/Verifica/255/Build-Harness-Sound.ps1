# Issue #255 (Doom 3, the sound down to the device): builds and runs the parity harness of the software mixing of a channel against
# the REAL Doom 3 sources.
#
# Reads Reference\doom3\neo (never copies anything into the repository). It reuses the build of Tools\Verifica\108 (the real idlib
# with the real Simd_Generic.cpp, patched in the scratch COPY as that script says) and adds, cut out of the source at build time:
#   sound\snd_world.cpp    the REAL idSoundWorldLocal::CalcEars and idSoundWorldLocal::AddChannelContribution; of the second the
#                          branch "if ( idSoundSystemLocal::useOpenAL && ... ) { ... } else" is cut out (it names the OpenAL API and
#                          is never taken by the software mixing: useOpenAL is false), the software branch is left as it is
#   sound\snd_system.cpp   the REAL idSoundSystemLocal::dB2Scale and the loop of idSoundSystemLocal::Init that fills volumesDB
#   sound\snd_emitter.cpp  the REAL idSoundFade::FadeDbAt44kHz
# and compiles them with harness_sound.cpp (fakes of the classes of snd_local.h; the samples of a channel come from a formula).
# Scenarios Tests\Data\D3Sound\mix\scenarios\<name>.scn give Tests\Data\D3Sound\mix\golden\<name>.golden.txt.
#
# Usage: Tools\Verifica\255\Build-Harness-Sound.ps1 [-Reference <path>] [-Work <scratch>] [-Only <scenario>] [-NoBuild]
param(
	[string]$Reference = 'C:\Progetti\DelphiDoom\Reference',
	[string]$Work = (Join-Path $env:TEMP 'dd255sound'),
	[string]$Only = '',
	[switch]$NoBuild
)

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$neo = Join-Path $Reference 'doom3\neo'
$data = Join-Path $root 'Tests\Data\D3Sound\mix'
$src = Join-Path $env:TEMP 'dd255soundsrc'

function Read-Text($path) { [IO.File]::ReadAllText($path, [Text.Encoding]::GetEncoding(1252)).Replace("`r`n", "`n") }
function Write-Text($path, $text) { [IO.File]::WriteAllText($path, $text, [Text.Encoding]::GetEncoding(1252)) }
# a member function: its first line starts at column 0, the body ends at the first '}' at column 0
function Get-Member($text, $class, $name) {
	$m = [regex]::Match($text, "(?ms)^(?:[A-Za-z_][^\n]*?)?$([regex]::Escape($class))::$([regex]::Escape($name))\([^;{]*?\{[ \t]*\n.*?^\}[ \t]*\n")
	if (-not $m.Success) { throw "function not found: ${class}::${name}" }
	return $m.Value
}
# the text from the start of the if to the end of its else keyword: the block of the if, matched brace by brace
function Remove-IfBranch($text, $head) {
	$start = $text.IndexOf($head)
	if ($start -lt 0) { throw "branch not found: $head" }
	$open = $text.IndexOf('{', $start)
	$depth = 0
	for ($i = $open; $i -lt $text.Length; $i++) {
		if ($text[$i] -eq '{') { $depth++ }
		elseif ($text[$i] -eq '}') { $depth--; if ($depth -eq 0) { break } }
	}
	$m = [regex]::Match($text.Substring($i + 1), '^\s*else\s*')
	if (-not $m.Success) { throw 'the if has no else' }
	return $text.Remove($start, $i + 1 + $m.Length - $start)
}

$exe = Join-Path $Work 'harness.exe'
if (-not $NoBuild) {
	if (Test-Path $src) { Remove-Item -Recurse -Force $src }
	New-Item -ItemType Directory -Force $src | Out-Null
	Copy-Item (Join-Path $root 'Tools\Verifica\108\*') $src -Recurse -Force

	$world = Read-Text (Join-Path $neo 'sound\snd_world.cpp')
	$system = Read-Text (Join-Path $neo 'sound\snd_system.cpp')
	$emitter = Read-Text (Join-Path $neo 'sound\snd_emitter.cpp')
	$sb = New-Object System.Text.StringBuilder
	[void]$sb.Append((Get-Member $emitter 'idSoundFade' 'FadeDbAt44kHz')).Append("`n")
	[void]$sb.Append((Get-Member $system 'idSoundSystemLocal' 'dB2Scale')).Append("`n")
	[void]$sb.Append((Get-Member $world 'idSoundWorldLocal' 'CalcEars')).Append("`n")
	$add = Get-Member $world 'idSoundWorldLocal' 'AddChannelContribution'
	$add = Remove-IfBranch $add 'if ( idSoundSystemLocal::useOpenAL && sound->removeStatus < REMOVE_STATUS_SAMPLEFINISHED ) {'
	[void]$sb.Append($add).Append("`n")
	$volumes = [regex]::Match($system, "(?ms)^\tfor\( int i = -600; i < 600; i\+\+ \) \{.*?^\t\}")
	if (-not $volumes.Success) { throw 'the loop of volumesDB was not found' }

	$main = Read-Text (Join-Path $here 'harness_sound.cpp')
	$main = $main.Replace('@@VOLUMES@@', $volumes.Value).Replace('@@BODIES@@', $sb.ToString())
	Write-Text (Join-Path $src 'main_sound_full.cpp') $main

	$b = Read-Text (Join-Path $src 'Build-Harness.ps1')
	Write-Text (Join-Path $src 'Build-Harness.ps1') $b.Replace('-c -w -std=c++11 -I. "harness\$Main"', '-c -w -D_HAS_NOEXCEPT_FUNCTION_TYPE=0 -I. "harness\$Main"')
	$ErrorActionPreference = 'Continue'
	& (Join-Path $src 'Build-Harness.ps1') -Reference $Reference -Work $Work -Main 'main_sound_full.cpp'
	$ErrorActionPreference = 'Stop'
	if (-not (Test-Path $exe)) { throw 'harness not built' }
}

New-Item -ItemType Directory -Force (Join-Path $data 'golden') | Out-Null
$total = 0
foreach ($scn in Get-ChildItem (Join-Path $data 'scenarios\*.scn') | Sort-Object Name) {
	$name = [IO.Path]::GetFileNameWithoutExtension($scn.Name)
	if ($Only -and ($name -ne $Only)) { continue }
	$golden = Join-Path $data "golden\$name.golden.txt"
	& $exe $scn.FullName $golden
	if ($LASTEXITCODE -ne 0) { Write-Host "FAILED $name (exit $LASTEXITCODE)"; continue }
	$n = (Get-Content $golden | Measure-Object -Line).Lines
	$total += $n
	Write-Host ("{0,-28} {1,6} lines" -f $name, $n)
}
Write-Host "Total golden lines: $total"
