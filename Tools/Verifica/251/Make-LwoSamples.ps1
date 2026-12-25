# Issue #251: writes Tests\Data\Models\static\channels.lwo (LWO2) and channels.lwob (LWOB), two synthetic LightWave
# objects with every surface channel, envelope, clip, texture and shader that Model_lwo.cpp of Doom 3 reads.
param([string]$Out = (Join-Path $PSScriptRoot '..\..\..\Tests\Data\Models\static'))
$ErrorActionPreference = 'Stop'

Remove-Item alias:cat -Force -ErrorAction SilentlyContinue   # "Cat" below is the concatenation of byte arrays
function Cat { $all = New-Object System.Collections.Generic.List[byte]; foreach ($a in $args) { $all.AddRange([byte[]]$a) }; return ,$all.ToArray() }
function U1([int]$v) { return ,[byte[]]@($v -band 255) }
function U2([int]$v) { return ,[byte[]]@((($v -shr 8) -band 255), ($v -band 255)) }
function U4([long]$v) { return ,[byte[]]@((($v -shr 24) -band 255), (($v -shr 16) -band 255), (($v -shr 8) -band 255), ($v -band 255)) }
function F4([double]$v) { $b = [BitConverter]::GetBytes([single]$v); [Array]::Reverse($b); return ,$b }
function Tag([string]$s) { return ,[Text.Encoding]::ASCII.GetBytes($s) }
function S0([string]$s) {
  if ($s.Length -eq 0) { return ,[byte[]]@(0, 0) }
  $n = $s.Length + 1; $n += $n % 2
  $b = New-Object byte[] $n
  [void][Text.Encoding]::ASCII.GetBytes($s, 0, $s.Length, $b, 0)
  return ,$b
}
function Pad([byte[]]$b) { if ($b.Length % 2) { return ,(Cat $b ([byte[]]@(0))) }; return ,$b }
# sub chunk: id, 2 byte size, data padded to even
function Sub2([string]$id, [byte[]]$data) { return ,(Cat (Tag $id) (U2 $data.Length) (Pad $data)) }
# chunk: id, 4 byte size, data
function Chunk([string]$id, [byte[]]$data) { return ,(Cat (Tag $id) (U4 $data.Length) (Pad $data)) }
function Form([string]$type, [byte[]]$body) { return ,(Cat (Tag 'FORM') (U4 ($body.Length + 4)) (Tag $type) $body) }

# ---------------- LWO2
$points = Cat (F4 0) (F4 0) (F4 0) (F4 1) (F4 0) (F4 0) (F4 0) (F4 1) (F4 0)
$envelope1 = Cat (U2 1) (Sub2 'TYPE' (U2 0x0400)) (Sub2 'PRE ' (U2 1)) (Sub2 'POST' (U2 5)) (Sub2 'NAME' (S0 'Position.X')) `
  (Sub2 'KEY ' (Cat (F4 2) (F4 10))) (Sub2 'SPAN' (Cat (Tag 'TCB ') (F4 0.1) (F4 0.2) (F4 0.3))) `
  (Sub2 'KEY ' (Cat (F4 1) (F4 20))) (Sub2 'SPAN' (Cat (Tag 'BEZ2') (F4 1) (F4 2) (F4 3) (F4 4))) `
  (Sub2 'KEY ' (Cat (F4 2) (F4 30))) (Sub2 'SPAN' (Cat (Tag 'HERM') (F4 5) (F4 6))) `
  (Sub2 'KEY ' (Cat (F4 0) (F4 40))) (Sub2 'SPAN' (Tag 'LINE')) `
  (Sub2 'CHAN' (Cat (S0 'noise') (U2 3) ([byte[]]@(1, 2, 3, 4))))
$envelope2 = Cat (U2 2) (Sub2 'KEY ' (Cat (F4 0.5) (F4 -1))) (Sub2 'XXXX' (U4 7))

$attributes = Cat (Sub2 'TIME' (Cat (F4 0) (F4 2) (F4 30))) (Sub2 'CONT' (Cat (F4 0.5) (U2 1))) (Sub2 'BRIT' (Cat (F4 0.25) (U2 0))) `
  (Sub2 'SATR' (Cat (F4 0.75) (U2 2))) (Sub2 'HUE ' (Cat (F4 0.125) (U2 0))) (Sub2 'GAMM' (Cat (F4 2.2) (U2 0))) `
  (Sub2 'NEGA' (U2 1)) (Sub2 'IFLT' (Cat (S0 'blur') (U2 5) ([byte[]]@(9, 8)))) (Sub2 'PFLT' (Cat (S0 'sharp') (U2 6) ([byte[]]@(7, 6))))
$clips = Cat (Chunk 'CLIP' (Cat (U4 1) (Sub2 'STIL' (S0 'textures/a.tga')) $attributes)) `
  (Chunk 'CLIP' (Cat (U4 2) (Sub2 'ISEQ' (Cat (U1 3) (U1 1) (U2 65535) (U2 1) (U2 20) (S0 'seq') (S0 '.tga'))))) `
  (Chunk 'CLIP' (Cat (U4 3) (Sub2 'ANIM' (Cat (S0 'movie') (S0 'player') ([byte[]]@(1, 2)))))) `
  (Chunk 'CLIP' (Cat (U4 4) (Sub2 'XREF' (Cat (U4 1) (S0 'copy'))))) `
  (Chunk 'CLIP' (Cat (U4 5) (Sub2 'STCC' (Cat (U2 2) (U2 9) (S0 'cycle'))))) `
  (Chunk 'CLIP' (Cat (U4 6) (Sub2 'ZZZZ' (U4 1))))

$tmap = Cat (Sub2 'SIZE' (Cat (F4 2) (F4 3) (F4 4) (U2 1))) (Sub2 'CNTR' (Cat (F4 5) (F4 6) (F4 7) (U2 0))) `
  (Sub2 'ROTA' (Cat (F4 0.1) (F4 0.2) (F4 0.3) (U2 2))) (Sub2 'FALL' (Cat (U2 1) (F4 8) (F4 9) (F4 10) (U2 0))) `
  (Sub2 'OREF' (S0 'null')) (Sub2 'CSYS' (U2 1))
# BLOK = type, header size, ordinal, header sub chunks, body
function Blok([string]$type, [string]$ordinal, [byte[]]$header, [byte[]]$body) {
  $h = Cat (S0 $ordinal) $header
  return ,(Sub2 'BLOK' (Cat (Tag $type) (U2 $h.Length) $h $body))
}
function Header([string]$channel, [int]$axis) {
  return ,(Cat (Sub2 'CHAN' (Tag $channel)) (Sub2 'OPAC' (Cat (U2 2) (F4 0.5) (U2 1))) (Sub2 'ENAB' (U2 0)) (Sub2 'NEGA' (U2 1)) (Sub2 'AXIS' (U2 $axis)))
}
$imap = Cat (Sub2 'TMAP' $tmap) (Sub2 'PROJ' (U2 5)) (Sub2 'AXIS' (U2 2)) (Sub2 'IMAG' (U2 1)) (Sub2 'WRAP' (Cat (U2 1) (U2 2))) `
  (Sub2 'WRPW' (Cat (F4 1.5) (U2 0))) (Sub2 'WRPH' (Cat (F4 2.5) (U2 1))) (Sub2 'VMAP' (S0 'uv')) (Sub2 'AAST' (Cat (U2 1) (F4 0.75))) `
  (Sub2 'PIXB' (U2 1)) (Sub2 'STCK' (Cat (F4 3.5) (U2 0))) (Sub2 'TAMP' (Cat (F4 4.5) (U2 2)))
$proc = Cat (Sub2 'TMAP' $tmap) (Sub2 'AXIS' (U2 1)) (Sub2 'VALU' (Cat (F4 1) (F4 2) (F4 3))) (Sub2 'FUNC' (Cat (S0 'Turbulence') ([byte[]]@(5, 6, 7, 8))))
$fkey = New-Object System.Collections.Generic.List[byte]
foreach ($i in 0..1) { foreach ($j in 0..4) { $fkey.AddRange((F4 ($i * 10 + $j))) } }
$grad = Cat (Sub2 'PNAM' (S0 'Slope')) (Sub2 'INAM' (S0 'item')) (Sub2 'GRST' (F4 -1)) (Sub2 'GREN' (F4 1)) (Sub2 'GRPT' (U2 2)) `
  (Sub2 'FKEY' $fkey.ToArray()) (Sub2 'IKEY' (Cat (U2 1) (U2 2) (U2 65535))) (Sub2 'TMAP' $tmap)

$shaderHeader = Cat (Sub2 'ENAB' (U2 1))
function Shader([string]$ordinal, [string]$name) {
  $h = Cat (S0 $ordinal) $shaderHeader
  return ,(Sub2 'BLOK' (Cat (Tag 'SHDR') (U2 $h.Length) $h (Sub2 'FUNC' (Cat (S0 $name) ([byte[]]@(1, 2, 3, 4))))))
}

$surfaceAll = Cat (S0 'alpha') (S0 'source') `
  (Sub2 'COLR' (Cat (F4 0.1) (F4 0.2) (F4 0.3) (U2 1))) (Sub2 'LUMI' (Cat (F4 0.4) (U2 2))) (Sub2 'DIFF' (Cat (F4 0.5) (U2 0))) `
  (Sub2 'SPEC' (Cat (F4 0.6) (U2 0))) (Sub2 'GLOS' (Cat (F4 0.7) (U2 0))) (Sub2 'REFL' (Cat (F4 0.8) (U2 1))) (Sub2 'RFOP' (U2 3)) `
  (Sub2 'RIMG' (U2 1)) (Sub2 'RSAN' (F4 0.9)) (Sub2 'TRAN' (Cat (F4 0.15) (U2 0))) (Sub2 'TROP' (U2 2)) (Sub2 'TIMG' (U2 2)) `
  (Sub2 'RIND' (Cat (F4 1.33) (U2 0))) (Sub2 'TRNL' (Cat (F4 0.25) (U2 0))) (Sub2 'BUMP' (Cat (F4 0.35) (U2 0))) `
  (Sub2 'SMAN' (F4 1.5)) (Sub2 'SIDE' (U2 3)) (Sub2 'CLRH' (Cat (F4 0.11) (U2 1))) (Sub2 'CLRF' (Cat (F4 0.22) (U2 0))) `
  (Sub2 'ADTR' (Cat (F4 0.33) (U2 0))) (Sub2 'SHRP' (Cat (F4 0.44) (U2 0))) (Sub2 'GVAL' (Cat (F4 0.55) (U2 0))) `
  (Sub2 'LINE' (Cat (U2 1) (F4 2) (U2 1))) (Sub2 'ALPH' (Cat (U2 2) (F4 0.66))) (Sub2 'AVAL' (F4 0.77)) `
  (Blok 'IMAP' 'b' (Header 'COLR' 1) $imap) (Blok 'IMAP' 'a' (Header 'COLR' 2) $imap) (Blok 'IMAP' 'b' (Header 'COLR' 0) $imap) `
  (Blok 'PROC' 'p' (Header 'DIFF' 0) $proc) (Blok 'GRAD' 'g' (Header 'BUMP' 1) $grad) `
  (Blok 'PROC' 'x' (Header 'ZZZZ' 0) $proc) `
  (Blok 'PROC' 'l' (Header 'LUMI' 0) $proc) (Blok 'PROC' 's' (Header 'SPEC' 0) $proc) (Blok 'PROC' 'g' (Header 'GLOS' 0) $proc) `
  (Blok 'PROC' 'r' (Header 'REFL' 0) $proc) (Blok 'PROC' 't' (Header 'TRAN' 0) $proc) (Blok 'PROC' 'i' (Header 'RIND' 0) $proc) `
  (Blok 'PROC' 'n' (Header 'TRNL' 0) $proc) `
  (Shader 'c' 'second') (Shader 'a' 'first') `
  (Sub2 'BLOK' (Cat (Tag 'ABCD') (U4 0))) (Sub2 'WXYZ' (U4 0))
$surfaceLine = Cat (S0 'beta') (S0 '') (Sub2 'LINE' (U2 4)) (Sub2 'SMAN' (F4 0))

$lwo2 = Cat (Chunk 'TAGS' (Cat (S0 'alpha') (S0 'beta') (S0 'gamma'))) `
  (Chunk 'LAYR' (Cat (U2 0) (U2 0) (F4 0) (F4 0) (F4 0) (S0 'layer'))) `
  (Chunk 'PNTS' $points) `
  (Chunk 'POLS' (Cat (Tag 'FACE') (U2 3) (U2 0) (U2 1) (U2 2) (U2 3) (U2 0) (U2 2) (U2 1) (U2 3) (U2 1) (U2 0) (U2 2))) `
  (Chunk 'PTAG' (Cat (Tag 'SURF') (U2 0) (U2 0) (U2 1) (U2 1) (U2 2) (U2 2))) `
  (Chunk 'ENVL' $envelope1) (Chunk 'ENVL' $envelope2) $clips (Chunk 'SURF' $surfaceAll) (Chunk 'SURF' $surfaceLine)
[IO.File]::WriteAllBytes((Join-Path $Out 'channels.lwo'), (Form 'LWO2' $lwo2))

# ---------------- LWOB
function Tx([string]$id, [string]$name) { return ,(Sub2 $id (S0 $name)) }
$common = Cat (Sub2 'TFLG' (U2 (2 + 8 + 16 + 32 + 64))) (Sub2 'TSIZ' (Cat (F4 2) (F4 3) (F4 4))) (Sub2 'TCTR' (Cat (F4 1) (F4 -2) (F4 0.5))) `
  (Sub2 'TFAL' (Cat (F4 5) (F4 6) (F4 7))) (Sub2 'TOPC' (F4 0.5))
$old = Cat (S0 'old') (Sub2 'COLR' ([byte[]]@(10, 128, 255, 0))) (Sub2 'FLAG' (U2 (4 + 8 + 16 + 128 + 256 + 512))) `
  (Sub2 'LUMI' (U2 128)) (Sub2 'DIFF' (U2 65280)) (Sub2 'SPEC' (U2 64)) (Sub2 'GLOS' (U2 64)) (Sub2 'REFL' (U2 32)) (Sub2 'RFLT' (U2 1)) `
  (Sub2 'RIMG' (S0 'env.tga')) (Sub2 'RSAN' (F4 0.5)) (Sub2 'TRAN' (U2 16)) (Sub2 'RIND' (F4 1.5)) `
  (Tx 'CTEX' 'Planar Image Map') $common (Sub2 'TIMG' (S0 'walk (sequence)')) (Sub2 'TAAS' (F4 0.25)) (Sub2 'TAMP' (F4 0.5)) `
  (Sub2 'TFP0' (F4 1.25)) (Sub2 'TFP1' (F4 2.25)) (Sub2 'TVEL' (Cat (F4 0.1) (F4 0.2) (F4 0.3))) (Sub2 'TREF' (S0 'ref')) `
  (Tx 'DTEX' 'Cylindrical Image Map') (Sub2 'TIMG' (S0 'plain.tga')) (Sub2 'TFLG' (U2 4)) `
  (Tx 'LTEX' 'Spherical Image Map') (Sub2 'TFLG' (U2 1)) `
  (Tx 'STEX' 'Cubic Image Map') (Tx 'RTEX' 'Front Image Map') (Tx 'TTEX' 'Fractal Noise') `
  (Sub2 'TCLR' ([byte[]]@(255, 127, 1, 0))) (Sub2 'TVAL' (U2 384)) (Sub2 'TAMP' (F4 9)) (Sub2 'TFP0' (F4 9)) (Sub2 'TFLG' (U2 2)) `
  (Tx 'BTEX' 'Ripples') (Sub2 'TVEL' (Cat (F4 1) (F4 0) (F4 -1))) `
  (Sub2 'SHDR' (S0 'shader one')) (Sub2 'SDAT' ([byte[]]@(1, 2, 3, 4))) (Sub2 'SHDR' (S0 'shader two')) (Sub2 'ZZZZ' (U4 0))
$values = Cat (S0 'floats') (Sub2 'VLUM' (F4 0.1)) (Sub2 'VDIF' (F4 0.2)) (Sub2 'VSPC' (F4 0.3)) (Sub2 'SMAN' (F4 0.4)) (Sub2 'GLOS' (U2 1024)) `
  (Tx 'CTEX' 'Planar Image Map') (Sub2 'TIMG' (S0 'second.tga'))
$lwob = Cat (Chunk 'PNTS' $points) (Chunk 'SRFS' (Cat (S0 'old') (S0 'floats'))) `
  (Chunk 'POLS' (Cat (U2 3) (U2 0) (U2 1) (U2 2) (U2 1) (U2 3) (U2 0) (U2 2) (U2 1) (U2 2))) `
  (Chunk 'SURF' $old) (Chunk 'SURF' $values)
[IO.File]::WriteAllBytes((Join-Path $Out 'channels.lwob'), (Form 'LWOB' $lwob))
