# Writes the MD4 models of the tests of the Quake III renderer (issue #251): Tests\Data\Q3Render\md4. The files are
# built here from a linear congruential generator, so they are the same at every run and contain no data of any game.
# Layout: md4Header_t, frames (bounds, origin, radius, bones of 3 x 4 floats), levels of detail, surfaces (header,
# triangles, vertexes with their weights); ofsHeader of a surface is negative, relative to the surface, as the C wants.
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path (Split-Path $PSScriptRoot))
$folder = Join-Path $root 'Tests\Data\Q3Render\md4'
New-Item -ItemType Directory -Force $folder | Out-Null

$script:seed = [long]20261224

function Get-Next([int]$count) {
    $script:seed = ($script:seed * 1103515245 + 12345) % 2147483648
    return [int](($script:seed -shr 8) % $count)
}

# a value in [-limit, limit] with a mantissa that does not end in zeros
function Get-Float([double]$limit) {
    return [single](((Get-Next 20001) - 10000) / 10007.0 * $limit)
}

function Write-Name($writer, [string]$text) {
    $bytes = New-Object byte[] 64
    [System.Text.Encoding]::ASCII.GetBytes($text).CopyTo($bytes, 0)
    $writer.Write($bytes)
}

function New-Surface($writer, [string]$name, [string]$shader, [int]$bones, [int]$verts, [int]$triangles) {
    $start = $writer.BaseStream.Position
    $writer.Write([int]0)
    Write-Name $writer $name
    Write-Name $writer $shader
    $writer.Write([int]0)
    $writer.Write([int](-$start))
    $writer.Write([int]$verts)
    $vertexOffset = 168 + $triangles * 12
    $writer.Write([int]$vertexOffset)
    $writer.Write([int]$triangles)
    $writer.Write([int]168)
    $writer.Write([int]0)
    $writer.Write([int]0)
    $endPosition = $writer.BaseStream.Position
    $writer.Write([int]0)
    for ($i = 0; $i -lt $triangles * 3; $i++) { $writer.Write([int](Get-Next $verts)) }
    for ($i = 0; $i -lt $verts; $i++) {
        foreach ($k in 0..2) { $writer.Write((Get-Float 1)) }
        foreach ($k in 0..1) { $writer.Write((Get-Float 2)) }
        $weights = 1 + (Get-Next 4)
        $writer.Write([int]$weights)
        for ($w = 0; $w -lt $weights; $w++) {
            $writer.Write([int](Get-Next $bones))
            $writer.Write([single]((1 + (Get-Next 997)) / 997.0))
            foreach ($k in 0..2) { $writer.Write((Get-Float 40)) }
        }
    }
    $end = $writer.BaseStream.Position
    $writer.BaseStream.Position = $endPosition
    $writer.Write([int]($end - $start))
    $writer.BaseStream.Position = $end
}

# $lods: one array of surfaces (name, shader, vertexes, triangles) for every level of detail
function New-Model([string]$file, [int]$version, [int]$frames, [int]$bones, $lods) {
    $stream = New-Object System.IO.MemoryStream
    $writer = New-Object System.IO.BinaryWriter($stream)
    $writer.Write([int]0x34504449)
    $writer.Write([int]$version)
    Write-Name $writer $file
    $writer.Write([int]$frames)
    $writer.Write([int]$bones)
    $writer.Write([int]0)
    $writer.Write([int]100)
    $writer.Write([int]$lods.Count)
    $writer.Write([int](100 + $frames * (40 + $bones * 48)))
    $writer.Write([int]0)
    for ($f = 0; $f -lt $frames; $f++) {
        foreach ($k in 0..5) { $writer.Write((Get-Float 64)) }
        foreach ($k in 0..2) { $writer.Write((Get-Float 8)) }
        $writer.Write([single](10 + $f))
        for ($i = 0; $i -lt $bones * 12; $i++) {
            $limit = 1.5
            if ($i % 4 -eq 3) { $limit = 30 }
            $writer.Write((Get-Float $limit))
        }
    }
    foreach ($lod in $lods) {
        $start = $stream.Position
        $writer.Write([int]$lod.Count)
        $writer.Write([int]12)
        $writer.Write([int]0)
        foreach ($surface in $lod) { New-Surface $writer $surface[0] $surface[1] $bones $surface[2] $surface[3] }
        $end = $stream.Position
        $stream.Position = $start + 8
        $writer.Write([int]($end - $start))
        $stream.Position = $end
    }
    $length = [int]$stream.Position
    $stream.Position = 96
    $writer.Write($length)
    [System.IO.File]::WriteAllBytes((Join-Path $folder $file), $stream.ToArray())
}

New-Model 'small.md4' 1 4 3 @(
    , @(@('Torso_A', 'models/md4/torso', 7, 4), @('head', 'models/md4/head', 5, 3))
    , @(, @('low', 'models/md4/low', 3, 1))
)
New-Model 'big.md4' 1 3 128 @( , @(@('body', 'models/md4/body', 300, 400), @('cape', 'models/md4/body', 40, 30)) )
New-Model 'version.md4' 2 1 1 @( , @(, @('a', 'models/md4/a', 3, 1)) )
New-Model 'noframes.md4' 1 0 1 @( , @(, @('a', 'models/md4/a', 3, 1)) )
Get-ChildItem $folder | ForEach-Object { '{0} {1}' -f $_.Name, $_.Length }
