<#
  Issue #252: writes a PWAD that puts the colormaps of BOOM (linedef special 242) in some maps of a free IWAD,
  because no map of the parity corpus has them. The PWAD is made at run time from the IWAD and never committed.

  MAP07 is the last map of the PWAD: the lump after its BLOCKMAP is the first lump of the next file (the demo of
  -timedemo). Before issue #287 the engine cached that lump as the BEHAVIOR of the map and freed the demo at the
  reload after the death of the player: two runs of one executable gave a different state from tic 1098 of
  a_f2_map07 (Tools\Verifica\287\Ripeti-Colormap.ps1).

  In each map about three sectors out of four (those with tag 0) get a heightsec: a new control sector, one for
  each floor height and kind, with a new linedef of special 242 whose side names three colormaps of the game
  .swd. The control heights put the eye of a player standing on that floor below (bottom map), above (top map)
  or between (mid map), so walking through the map changes colormap and goes back to the default one.

    .\Nuovo-PwadColormap.ps1 -Iwad <FREEDOOM2.WAD> -Out <cm.wad> [-Map MAP01,MAP02]
#>
param(
  [Parameter(Mandatory = $true)][string]$Iwad,
  [Parameter(Mandatory = $true)][string]$Out,
  [string[]]$Map = @('MAP01', 'MAP02', 'MAP05', 'MAP07')
)
$ErrorActionPreference = 'Stop'
$colormaps = 'BLUMAP', 'REDMAP', 'GRNMAP', 'GRYMAP', 'YELMAP', 'VIOMAP', 'CYAMAP', 'BLOODMAP', 'FOGMAP'
$mapLumps = 'THINGS', 'LINEDEFS', 'SIDEDEFS', 'VERTEXES', 'SEGS', 'SSECTORS', 'NODES', 'SECTORS', 'REJECT', 'BLOCKMAP'

$data = [IO.File]::ReadAllBytes($Iwad)
$count = [BitConverter]::ToInt32($data, 4)
$directory = [BitConverter]::ToInt32($data, 8)
$lumps = for ($i = 0; $i -lt $count; $i++) {
  $entry = $directory + 16 * $i
  [pscustomobject]@{
    Name = [Text.Encoding]::ASCII.GetString($data, $entry + 8, 8).TrimEnd([char]0).ToUpper()
    Position = [BitConverter]::ToInt32($data, $entry)
    Size = [BitConverter]::ToInt32($data, $entry + 4)
  }
}

function Get-LumpName([byte[]]$Bytes, [int]$Offset) {
  [Text.Encoding]::ASCII.GetString($Bytes, $Offset, 8).TrimEnd([char]0)
}

function Write-Name([IO.BinaryWriter]$Writer, [string]$Name) {
  $bytes = New-Object byte[] 8
  [void][Text.Encoding]::ASCII.GetBytes($Name, 0, $Name.Length, $bytes, 0)
  $Writer.Write($bytes)
}

$output = New-Object IO.MemoryStream
$writer = New-Object IO.BinaryWriter($output)
$writer.Write([Text.Encoding]::ASCII.GetBytes('PWAD'))
$writer.Write([int]0)
$writer.Write([int]0)
$entries = New-Object System.Collections.ArrayList

foreach ($mapName in $Map) {
  $marker = -1
  for ($i = 0; $i -lt $count; $i++) { if ($lumps[$i].Name -eq $mapName) { $marker = $i; break } }
  if ($marker -lt 0) { throw "Mappa $mapName assente in $Iwad" }

  $content = @{}
  for ($i = 0; $i -lt $mapLumps.Count; $i++) {
    $lump = $lumps[$marker + 1 + $i]
    if ($lump.Name -ne $mapLumps[$i]) { throw "$mapName : lump $($mapLumps[$i]) atteso, trovato $($lump.Name)" }
    $bytes = New-Object byte[] $lump.Size
    [Array]::Copy($data, $lump.Position, $bytes, 0, $lump.Size)
    $content[$lump.Name] = $bytes
  }

  $sectors = $content['SECTORS']
  $sectorCount = [int]($sectors.Length / 26)
  $sideCount = [int]($content['SIDEDEFS'].Length / 30)
  $newSectors = New-Object IO.MemoryStream
  $newSides = New-Object IO.MemoryStream
  $newLines = New-Object IO.MemoryStream
  $sectorWriter = New-Object IO.BinaryWriter($newSectors)
  $sideWriter = New-Object IO.BinaryWriter($newSides)
  $lineWriter = New-Object IO.BinaryWriter($newLines)
  $controls = @{}

  for ($sector = 0; $sector -lt $sectorCount; $sector++) {
    $kind = $sector % 4
    $base = 26 * $sector
    if ($kind -eq 0 -or [BitConverter]::ToInt16($sectors, $base + 24) -ne 0) { continue }
    $floor = [BitConverter]::ToInt16($sectors, $base)
    $key = "$floor/$kind"
    if (-not $controls.ContainsKey($key)) {
      $index = $controls.Count
      $tag = 9000 + $index
      $controls[$key] = $tag
      # the eye is 41 units above the floor
      switch ($kind) {
        1 { $low = $floor + 64; $high = $floor + 256 }
        2 { $low = $floor + 8; $high = $floor + 16 }
        default { $low = $floor; $high = $floor + 128 }
      }
      $sectorWriter.Write([int16]$low)
      $sectorWriter.Write([int16]$high)
      $sectorWriter.Write($sectors, $base + 4, 16)
      $sectorWriter.Write([BitConverter]::ToInt16($sectors, $base + 20))
      $sectorWriter.Write([int16]0)
      $sectorWriter.Write([int16]0)

      $sideWriter.Write([int]0)
      # top, bottom, mid
      foreach ($offset in 0, 1, 2) { Write-Name $sideWriter $colormaps[($index + 3 * $offset) % $colormaps.Count] }
      $sideWriter.Write([int16]($sectorCount + $index))

      # vertexes 0 and 1, impassable, special 242, one side
      foreach ($value in 0, 1, 1, 242, $tag, ($sideCount + $index), -1) { $lineWriter.Write([int16]$value) }
    }
    [BitConverter]::GetBytes([int16]$controls[$key]).CopyTo($sectors, $base + 24)
  }

  $content['SECTORS'] = [byte[]]($sectors + $newSectors.ToArray())
  $content['SIDEDEFS'] = [byte[]]($content['SIDEDEFS'] + $newSides.ToArray())
  $content['LINEDEFS'] = [byte[]]($content['LINEDEFS'] + $newLines.ToArray())
  # an empty reject of the new size: monsters see as without it, the same for both executables
  $total = $sectorCount + $controls.Count
  $content['REJECT'] = New-Object byte[] ([int][Math]::Ceiling($total * $total / 8.0))

  [void]$entries.Add(@($mapName, [int]$output.Position, 0))
  foreach ($name in $mapLumps) {
    [void]$entries.Add(@($name, [int]$output.Position, $content[$name].Length))
    $writer.Write([byte[]]$content[$name])
  }
  Write-Output "$mapName : $($controls.Count) settori di controllo"
}

$start = [int]$output.Position
foreach ($entry in $entries) {
  $writer.Write([int]$entry[1])
  $writer.Write([int]$entry[2])
  Write-Name $writer $entry[0]
}
$writer.Flush()
$result = $output.ToArray()
[BitConverter]::GetBytes([int]$entries.Count).CopyTo($result, 4)
[BitConverter]::GetBytes($start).CopyTo($result, 8)
[IO.File]::WriteAllBytes($Out, $result)
