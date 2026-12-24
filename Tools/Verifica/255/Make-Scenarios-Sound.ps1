# Issue #255 (Doom 3, the sound down to the device): writes the scenarios of the parity harness of the mixing of a channel
# (Build-Harness-Sound.ps1) into Tests\Data\D3Sound\mix\scenarios. The scenarios are data of the repository: this script only says
# how they were made (System.Random with a fixed seed; floats as the hexadecimal of their 32 bits).
#
# Usage: Tools\Verifica\255\Make-Scenarios-Sound.ps1
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = (Resolve-Path (Join-Path $here '..\..\..')).Path
$out = Join-Path $root 'Tests\Data\D3Sound\mix\scenarios'
New-Item -ItemType Directory -Force $out | Out-Null

function FloatHex([double]$v) { [BitConverter]::ToUInt32([BitConverter]::GetBytes([single]$v), 0).ToString('X8') }
$rng = New-Object System.Random 255
function RandReal([double]$a, [double]$b) { $a + ($b - $a) * $rng.NextDouble() }
function RandInt([int]$a, [int]$b) { $rng.Next($a, $b + 1) }
function Save($name, $lines) { [IO.File]::WriteAllText((Join-Path $out "$name.scn"), (($lines -join "`n") + "`n"), [Text.Encoding]::ASCII) }
# the defaults of snd_system.cpp: s_volume_dB 0, quadratic 1, occlusion 1, dotbias6 0.8, minVolume6 0, dotbias2 1.1, minVolume2 0.025,
# spatializationDecay 2, subFraction 0.75, globalFraction 0.8, clipVolumes 1, playDefaultSound 1
$defaults = "cvars $(FloatHex 0) 1 1 $(FloatHex 0.8) $(FloatHex 0) $(FloatHex 1.1) $(FloatHex 0.025) $(FloatHex 2) $(FloatHex 0.75) $(FloatHex 0.8) 1 1"
$identity = "$(FloatHex 1) $(FloatHex 0) $(FloatHex 0) $(FloatHex 0) $(FloatHex 1) $(FloatHex 0) $(FloatHex 0) $(FloatHex 0) $(FloatHex 1)"

# dB2Scale: the cut offs, the table, the powf above 60 dB
$db = @('# dB2Scale over the whole range')
foreach ($v in @(0, -60, 60, -59.95, 59.95, -60.0001, 60.0001, 0.05, -0.05, 0.1, -0.1, 6, -6, 12, -12, 65, 100, -100, 0.0000001)) { $db += "db $(FloatHex $v)" }
for ($i = 0; $i -lt 300; $i++) { $db += "db $(FloatHex (RandReal -75 75))" }
Save 'db' $db

# hand-made edges of AddChannelContribution
$e = @('# the edges of AddChannelContribution', $defaults, "listener 7 $(FloatHex 1) $(FloatHex 2) $(FloatHex 0.5) $identity")
function Case($flags, $vol, $mind, $maxd, $mask, $leadin, $ch, $def, $len, $trigger, $speakers, $emitterLine, $current) {
	$script:e += $emitterLine
	$script:e += "channel $flags $(FloatHex $vol) $(FloatHex $mind) $(FloatHex $maxd) $mask $(FloatHex $leadin) $ch $def $len $trigger 3 0"
	$script:e += "clear $speakers"
	$script:e += "block $current $speakers"
	$script:e += "block $($current + 4096) $speakers"
	$script:e += "flush $speakers"
}
$near = "emitter 1 $(FloatHex 60) $(FloatHex 70) $(FloatHex 20) $(FloatHex 50) $(FloatHex 60) $(FloatHex 20) $(FloatHex 2) $(FloatHex 3)"
$far = "emitter 1 $(FloatHex 600) $(FloatHex 0) $(FloatHex 0) $(FloatHex 500) $(FloatHex 0) $(FloatHex 0) $(FloatHex 15) $(FloatHex 20)"
$onListener = "emitter 1 $(FloatHex (1 / 0.0254)) $(FloatHex (2 / 0.0254)) $(FloatHex (0.5 / 0.0254)) $(FloatHex (1 / 0.0254)) $(FloatHex (2 / 0.0254)) $(FloatHex (0.5 / 0.0254)) $(FloatHex 0) $(FloatHex 0)"
$self = "emitter 7 $(FloatHex 60) $(FloatHex 70) $(FloatHex 20) $(FloatHex 50) $(FloatHex 60) $(FloatHex 20) $(FloatHex 2) $(FloatHex 3)"
foreach ($speakers in 2, 6) {
	Case 0 0 1 10 0 0 1 0 100000 0 $speakers $near 0
	Case 0 0 1 10 0 0 1 0 100000 0 $speakers $far 0
	Case 0 0 1 20 0 0 1 0 100000 0 $speakers $far 0
	Case 0 0 2 3 0 0 1 0 100000 0 $speakers $near 0
	Case 0 0 3 10 0 0 1 0 100000 0 $speakers $near 0
	Case 0 0 0 10 0 0 1 0 100000 0 $speakers $near 0
	Case 0 0 1 10 0 0 1 0 100000 0 $speakers $onListener 0
	Case 4 0 1 10 0 0 1 0 100000 0 $speakers $near 0
	Case 8 0 1 10 0 0 1 0 100000 0 $speakers $far 0
	Case 16 0 1 10 0 0 1 0 100000 0 $speakers $near 0
	Case 0 0 1 10 0 0 2 0 100000 0 $speakers $near 0
	Case 1 0 1 10 0 0 1 0 100000 0 $speakers $near 0
	Case 1 0 1 10 0 0 1 0 100000 0 $speakers $self 0
	Case 2 0 1 10 0 0 1 0 100000 0 $speakers $self 0
	Case 2 0 1 10 0 0 1 0 100000 0 $speakers $near 0
	Case 8 12 1 10 0 0 1 0 100000 0 $speakers $near 0
	Case 136 12 1 10 0 0 1 0 100000 0 $speakers $near 0
	Case 0 0 1 10 5 0 1 0 100000 0 $speakers $near 0
	Case 8 0 1 10 40 0 1 0 100000 0 $speakers $near 0
	Case 0 -10 1 10 0 6 1 0 5000 0 $speakers $near 0
	Case 0 -10 1 10 0 6 1 0 3000 0 $speakers $near 4096
	Case 0 0 1 10 0 0 1 1 8192 0 $speakers $near 0
	Case 0 -70 1 10 0 0 1 0 100000 0 $speakers $near 0
	Case 0 0 1 10 0 0 1 0 100000 8192 $speakers $near 0
}
$e += "cvars $(FloatHex 0) 1 1 $(FloatHex 0.8) $(FloatHex 0) $(FloatHex 1.1) $(FloatHex 0.025) $(FloatHex 2) $(FloatHex 0.75) $(FloatHex 0.8) 1 0"
Case 0 0 1 10 0 0 1 1 8192 0 2 $near 0
$e += "cvars $(FloatHex -6) 0 0 $(FloatHex 0.5) $(FloatHex 0.1) $(FloatHex 0.9) $(FloatHex 0.2) $(FloatHex 1.5) $(FloatHex 0.5) $(FloatHex 0.6) 0 1"
foreach ($speakers in 2, 6) {
	Case 8 12 1 10 0 0 1 0 100000 0 $speakers $near 0
	Case 0 0 1 10 0 0 1 0 100000 0 $speakers $near 0
	Case 0 0 0.5 10 0 0 1 0 100000 0 $speakers $near 0
}
Save 'edges' $e

# random channels: two to six blocks each, fades, class fades, more channels in one mix
$m = @('# random channels mixed block after block')
for ($group = 0; $group -lt 60; $group++) {
	$m += "cvars $(FloatHex (RandReal -12 6)) $(RandInt 0 1) $(RandInt 0 1) $(FloatHex (RandReal 0 1.5)) $(FloatHex (RandReal 0 0.3)) $(FloatHex (RandReal 0.5 1.5)) $(FloatHex (RandReal 0 0.3)) $(FloatHex (RandReal 0.5 3)) $(FloatHex (RandReal 0 1)) $(FloatHex (RandReal 0.3 1)) $(RandInt 0 1) 1"
	$axis = (1..9 | ForEach-Object { FloatHex (RandReal -1 1) }) -join ' '
	$m += "listener $(RandInt 0 3) $(FloatHex (RandReal -5 5)) $(FloatHex (RandReal -5 5)) $(FloatHex (RandReal -2 2)) $axis"
	$speakers = @(2, 6)[$rng.Next(0, 2)]
	$m += "clear $speakers"
	$channels = RandInt 1 3
	for ($c = 0; $c -lt $channels; $c++) {
		$m += "emitter $(RandInt 0 3) $(FloatHex (RandReal -400 400)) $(FloatHex (RandReal -400 400)) $(FloatHex (RandReal -100 100)) $(FloatHex (RandReal -400 400)) $(FloatHex (RandReal -400 400)) $(FloatHex (RandReal -100 100)) $(FloatHex (RandReal 0 18)) $(FloatHex (RandReal 0 22))"
		$flags = 0
		foreach ($bit in 1, 2, 4, 8, 16, 32, 128) { if ($rng.NextDouble() -lt 0.2) { $flags = $flags -bor $bit } }
		$mind = RandReal 0 4
		$trigger = 4096 * (RandInt 0 3)
		$classId = RandInt 0 3
		$m += "channel $flags $(FloatHex (RandReal -20 10)) $(FloatHex $mind) $(FloatHex ($mind + (RandReal 0.5 16))) $(@(0, 0, 0, 3, 5, 63, 12)[$rng.Next(0, 7)]) $(FloatHex (@(0, 0, 0, -3, 6)[$rng.Next(0, 5)])) $(RandInt 1 2) $(if ($rng.NextDouble() -lt 0.1) { 1 } else { 0 }) $(RandInt 1000 40000) $trigger $(RandInt 0 100000) $classId"
		if ($rng.NextDouble() -lt 0.5) { $m += "fade $($trigger + (RandInt -4000 8000)) $($trigger + (RandInt 8000 20000)) $(FloatHex (RandReal -20 5)) $(FloatHex (RandReal -60 5))" }
		if ($rng.NextDouble() -lt 0.3) { $m += "classfade $classId $(RandInt 0 8000) $(RandInt 8000 30000) $(FloatHex (RandReal -10 0)) $(FloatHex (RandReal -40 0))" }
		$blocks = RandInt 2 6
		for ($b = 0; $b -lt $blocks; $b++) { $m += "block $($trigger + 4096 * $b) $speakers" }
	}
	$m += "flush $speakers"
}
Save 'mix' $m
Write-Host "scenarios written to $out"
