<#
  Issue #211, #217, #207 e #208: costo per fotogramma delle opzioni grafiche di Xcom32 (luce continua, pacchetto HD,
  sprite lisci, camera e passo fluidi), ricostruito dal metodo di
  docs\XCOM_32BIT.md par. 12 e 14 (il programma di allora non era nel repository).

  Metodo: Xcom32 -script con -truecolor carica la battaglia TFTD g03_2 (Tests\Data\XcomBattle\bg\g03_2\start.sav.gz) a
  scala 2x e 4x, poi lascia passare il tempo con l'orologio manuale (il programma disegna i fotogrammi piu' in fretta
  che puo'): si misurano i SECONDI DI CPU del processo. Tre corse per ogni caso:
    base       caricamento + wait:1200
    ferma      caricamento + wait:7200   (6 s di orologio = 360 fotogrammi a 60 al secondo in piu' della base)
    movimento  caricamento + wait:1200 + 6 s di tasti freccia, uno ogni 50 ms, sinistra e destra alternate
  Costo della scena = CPU(scena) - CPU(base) (il caricamento si toglie); ms per fotogramma = costo / 360.
  Opzioni (options.cfg): spente; smoothLight; luce completa (smoothLight, battleGlows, softShadows, vaporColors); hd
  (hdSprites con un pacchetto sintetico: 574 PNG 128x160, uno per fotogramma dei sei terreni di g03_2, a righe oblique
  opache, trasparenti e a meta'; generato qui, sempre uguale byte per byte: PNG con blocchi deflate non compressi);
  sprite (smoothSprites, #207); fluida (smoothCamera e smoothMovement, #208: la scena scorre con le frecce ma nessuna
  unita' cammina, quindi il costo del passo fluido e quello di smoothGlobe e smoothFlights non sono misurati).
  Riferimento e variante si alternano (ordine invertito a ogni ripetizione); per ogni caso: mediana e minimo-massimo
  sulle ripetizioni. Non rifiuta la misura rumorosa: la etichetta (dispersione delle corse base oltre -MaxDispersione,
  altri processi pesanti).

  Dati: -DataRoot e' la cartella bin con OpenXcom\common, OpenXcom\standard, OpenXcom\TFTD (come bin\OpenXcom del
  repository), oppure la cartella di quei tre, oppure quella di Reference\_dati\xcom_tftd (openxcom\ e TFTD\).
  La cartella utente del gioco e' una cartella di lavoro (mai quella dell'utente); options.cfg e' scritto qui.

  Uso:
    powershell -NoProfile -ExecutionPolicy Bypass -File Tools\Verifica\211\Misura-Xcom.ps1 -Riferimento <Xcom32.exe>
      -Variante <Xcom32.exe> -DataRoot <bin> [-WorkRoot <cartella>] [-Ripetizioni 3] [-Scale 2,4]
      [-Scene ferma,movimento] [-Opzioni spente,smoothLight,luce,hd,sprite,fluida] [-MaxDispersione 5] [-Uscita <file .txt>] [-Prova]
  -Prova: una corsa per eseguibile e opzione (solo base, 2x) e le scene ferma e movimento a 4x con il pacchetto HD, per
  vedere che il programma parte e finisce; nessuna tabella.
  Esce con 0 se tutte le corse sono finite con codice 0, 1 altrimenti.
#>
param(
  [Parameter(Mandatory = $true)][string]$Riferimento,
  [Parameter(Mandatory = $true)][string]$Variante,
  [Parameter(Mandatory = $true)][string]$DataRoot,
  [string]$WorkRoot = '',
  [int]$Ripetizioni = 3,
  [string[]]$Scale = @('2', '4'),
  [string[]]$Scene = @('ferma', 'movimento'),
  [string[]]$Opzioni = @('spente', 'smoothLight', 'luce', 'hd', 'sprite', 'fluida'),
  [double]$MaxDispersione = 5,
  [string]$Uscita = '',
  [string]$EtichettaRiferimento = 'vecchio',
  [string]$EtichettaVariante = 'nuovo',
  [int]$TimeoutSecondi = 900,
  [switch]$Prova
)
$ErrorActionPreference = 'Stop'
# Convert-Path: su una cartella di rete Resolve-Path da' il percorso col prefisso del provider, che .NET non legge
$root = Convert-Path (Join-Path $PSScriptRoot '..\..\..')
if ($WorkRoot -eq '') { $WorkRoot = Join-Path $root 'lavoro\xcom' }
$Scale = @($Scale | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$Scene = @($Scene | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$Opzioni = @($Opzioni | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
if ($Prova) { $Ripetizioni = 1; $Scale = @('2'); $Scene = @() }
New-Item -ItemType Directory -Force $WorkRoot | Out-Null
$WorkRoot = Convert-Path $WorkRoot

# --- dati del gioco -----------------------------------------------------------------------------------------------
$DataRoot = Convert-Path $DataRoot
if (Test-Path (Join-Path $DataRoot 'OpenXcom\common')) { $dataDir = Join-Path $DataRoot 'OpenXcom'; $gameDir = Join-Path $dataDir 'TFTD' }
elseif (Test-Path (Join-Path $DataRoot 'common')) { $dataDir = $DataRoot; $gameDir = Join-Path $DataRoot 'TFTD' }
elseif (Test-Path (Join-Path $DataRoot 'openxcom\common')) { $dataDir = Join-Path $DataRoot 'openxcom'; $gameDir = Join-Path $DataRoot 'TFTD' }
else { throw "Dati di OpenXcom non trovati in $DataRoot (servono common, standard e TFTD)" }
if (-not (Test-Path (Join-Path $gameDir 'TERRAIN'))) { throw "TFTD non trovato: $gameDir\TERRAIN" }

# --- salvataggio della battaglia (le stesse correzioni di Tools\Verifica\176\Run-XcomBattleScene.ps1) -------------
$saveSource = Join-Path $root 'Tests\Data\XcomBattle\bg\g03_2\start.sav.gz'
$gzip = New-Object IO.Compression.GZipStream([IO.File]::OpenRead($saveSource), [IO.Compression.CompressionMode]::Decompress)
$reader = New-Object IO.StreamReader($gzip)
$saveText = $reader.ReadToEnd().Replace("`r`n", "`n")
$reader.Close()
$saveText = [regex]::Replace($saveText, '(?m)^name: .*$', 'name: "Battle"', 1)
$saveText = $saveText.Replace('  - "xcom2 ver: 1.0"', '  - xcom2')

# --- pacchetto HD sintetico ---------------------------------------------------------------------------------------
# Il pacchetto si scrive in C# (in PowerShell i 47 milioni di byte di CRC e Adler-32 costerebbero minuti). Un PNG RGBA
# senza compressione (blocchi deflate "stored"): stessi byte su ogni macchina e con ogni versione di .NET
if (-not ('XcomHdPackWriter' -as [type])) { Add-Type -TypeDefinition @"
using System;
using System.IO;
public static class XcomHdPackWriter {
  static uint[] table;
  static uint Crc(byte[] data, int offset, int count, uint crc) {
    if (table == null) {
      table = new uint[256];
      for (uint n = 0; n < 256; n++) { uint c = n; for (int k = 0; k < 8; k++) c = (c & 1) != 0 ? 0xEDB88320u ^ (c >> 1) : c >> 1; table[n] = c; }
    }
    for (int i = 0; i < count; i++) crc = table[(crc ^ data[offset + i]) & 0xFF] ^ (crc >> 8);
    return crc;
  }
  static void BigEndian(Stream s, uint v) { s.WriteByte((byte)(v >> 24)); s.WriteByte((byte)(v >> 16)); s.WriteByte((byte)(v >> 8)); s.WriteByte((byte)v); }
  static void Chunk(Stream s, string type, byte[] data) {
    byte[] t = System.Text.Encoding.ASCII.GetBytes(type);
    BigEndian(s, (uint)data.Length); s.Write(t, 0, 4); s.Write(data, 0, data.Length);
    BigEndian(s, Crc(data, 0, data.Length, Crc(t, 0, 4, 0xFFFFFFFFu)) ^ 0xFFFFFFFFu);
  }
  // diagonal stripes 8 pixels wide: opaque, transparent, half transparent; the colour and the phase from the index
  public static void Write(string path, int width, int height, int index) {
    byte[] raw = new byte[(width * 4 + 1) * height];
    byte r = (byte)((37 * index + 60) % 256), g = (byte)((91 * index + 120) % 256), b = (byte)((53 * index + 200) % 256);
    int p = 0;
    for (int y = 0; y < height; y++) {
      raw[p++] = 0;
      for (int x = 0; x < width; x++) {
        int stripe = ((x + y + 7 * index) / 8) % 3;
        if (stripe != 1) { raw[p] = r; raw[p + 1] = g; raw[p + 2] = b; raw[p + 3] = (byte)(stripe == 0 ? 255 : 128); }
        p += 4;
      }
    }
    MemoryStream z = new MemoryStream();
    z.WriteByte(0x78); z.WriteByte(0x01);
    for (int offset = 0; offset < raw.Length; ) {
      int size = Math.Min(65535, raw.Length - offset);
      z.WriteByte((byte)(offset + size >= raw.Length ? 1 : 0));
      z.WriteByte((byte)size); z.WriteByte((byte)(size >> 8)); z.WriteByte((byte)~size); z.WriteByte((byte)(~size >> 8));
      z.Write(raw, offset, size);
      offset += size;
    }
    uint a = 1, c2 = 0;
    foreach (byte v in raw) { a = (a + v) % 65521; c2 = (c2 + a) % 65521; }
    BigEndian(z, (c2 << 16) | a);
    using (FileStream f = File.Create(path)) {
      f.Write(new byte[] { 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A }, 0, 8);
      MemoryStream h = new MemoryStream();
      BigEndian(h, (uint)width); BigEndian(h, (uint)height);
      h.WriteByte(8); h.WriteByte(6); h.WriteByte(0); h.WriteByte(0); h.WriteByte(0);
      Chunk(f, "IHDR", h.ToArray());
      Chunk(f, "IDAT", z.ToArray());
      Chunk(f, "IEND", new byte[0]);
    }
  }
}
"@ }
function New-HdPack([string]$Folder) {
  $marker = Join-Path $Folder 'pacchetto-completo.txt'
  if (Test-Path $marker) { return }
  if (Test-Path $Folder) { Remove-Item -Recurse -Force $Folder }
  $width = 128; $height = 160
  $count = 0
  foreach ($set in 'XBASES01', 'XBASES02', 'XBASES03', 'XBASES04', 'XBASES05', 'XBITS') {
    # un PNG per fotogramma del PCK (32x40, il PNG e' 4 volte piu' grande): il TAB di un terreno ha 2 byte per fotogramma
    $frames = [int]((Get-Item (Join-Path $gameDir "TERRAIN\$set.TAB")).Length / 2)
    New-Item -ItemType Directory -Force (Join-Path $Folder $set) | Out-Null
    for ($index = 0; $index -lt $frames; $index++) {
      [XcomHdPackWriter]::Write((Join-Path $Folder "$set\$index.png"), $width, $height, $index)
      $count++
    }
  }
  Set-Content -Path $marker -Value "$count PNG $width x $height" -Encoding ASCII
}

# --- una corsa ----------------------------------------------------------------------------------------------------
function Get-OptionLines([string]$Opzione, [int]$Scala) {
  $lines = @("  displayWidth: $(320 * $Scala)", "  displayHeight: $(200 * $Scala)")
  switch ($Opzione) {
    'spente' { }
    'smoothLight' { $lines += '  smoothLight: true' }
    'luce' { $lines += @('  smoothLight: true', '  battleGlows: true', '  softShadows: true', '  vaporColors: true') }
    'hd' { $lines += '  hdSprites: true' }
    'sprite' { $lines += '  smoothSprites: true' }
    'fluida' { $lines += @('  smoothCamera: true', '  smoothMovement: true') }
    default { throw "Opzione sconosciuta: $Opzione" }
  }
  $lines
}
function Get-ScaledSteps([string]$Steps, [int]$Scala) {
  # click:x,y move:x,y rclick drag:x1,y1,x2,y2,button con le coordinate di una finestra 640x400
  $result = foreach ($step in $Steps.Split(';')) {
    $parts = $step.Split(':', 2)
    if ($parts[0] -in 'click', 'move', 'rclick', 'drag') {
      $values = $parts[1].Split(',')
      $scaled = for ($i = 0; $i -lt $values.Count; $i++) {
        if ($parts[0] -eq 'drag' -and $i -eq 4) { $values[$i] } else { [int]([int]$values[$i] * $Scala / 2) }
      }
      $parts[0] + ':' + ($scaled -join ',')
    }
    else { $step }
  }
  $result -join ';'
}
$load = 'wait:5000;move:220,256;click:220,256;wait:2000;move:80,92;click:80,92;wait:1000'
$arrows = (1..60 | ForEach-Object { 'key:276;wait:10;key:275;wait:10' }) -join ';'
$kinds = @{ base = 'wait:1200'; ferma = 'wait:7200'; movimento = 'wait:1200;' + $arrows }

$mutex = New-Object System.Threading.Mutex($false, 'Global\DelphiDoomEsecuzioneGioco')
function Invoke-Xcom([string]$Exe, [string]$Kind, [string]$Opzione, [int]$Scala) {
  $dir = Join-Path $WorkRoot 'corsa'
  if (Test-Path $dir) { Remove-Item -Recurse -Force $dir }
  New-Item -ItemType Directory -Force (Join-Path $dir 'user\xcom2') | Out-Null
  [IO.File]::WriteAllText((Join-Path $dir 'user\xcom2\battle.sav'), $saveText, (New-Object Text.UTF8Encoding($false)))
  # options.base.cfg e' l'options.cfg delle misure di allora (Reference\_dati\xcom_tftd\openxcom_user: niente intro,
  # volumi a zero, xcom2 attivo); le righe dell'opzione sostituiscono quelle che ci sono o si aggiungono
  $cfg = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'options.base.cfg'))
  foreach ($line in (Get-OptionLines $Opzione $Scala)) {
    $key = $line.Trim().Split(':')[0]
    if ($cfg -match ('(?m)^  ' + [regex]::Escape($key) + ': ')) { $cfg = $cfg -replace ('(?m)^  ' + [regex]::Escape($key) + ': .*$'), $line }
    else { $cfg = $cfg -replace '(?m)^options:\r?$', ("options:`n" + $line) }
  }
  [IO.File]::WriteAllText((Join-Path $dir 'user\options.cfg'), $cfg, (New-Object Text.ASCIIEncoding))
  $script = Get-ScaledSteps ($load + ';' + $kinds[$Kind]) $Scala
  $arguments = "-truecolor -data `"$dataDir`" -game `"$gameDir`" -mod xcom2 -user `"$dir\user`" -script $script"
  if ($Opzione -eq 'hd') { $arguments += " -hd `"$(Join-Path $WorkRoot 'hd')`"" }
  $acquired = $false
  try {
    try { $acquired = $mutex.WaitOne([TimeSpan]::FromHours(2)) } catch [System.Threading.AbandonedMutexException] { $acquired = $true }
    if (-not $acquired) { throw 'lock dei giochi non ottenuto' }
    $process = Start-Process $Exe -ArgumentList $arguments -WorkingDirectory $dir -PassThru `
      -RedirectStandardError (Join-Path $dir 'stderr.txt') -RedirectStandardOutput (Join-Path $dir 'stdout.txt')
    # senza leggere l'handle subito, ExitCode di un processo con l'uscita rediretta resta vuoto
    $null = $process.Handle
    $priority = if ($env:DD_GAME_PRIORITY) { $env:DD_GAME_PRIORITY } else { 'Normal' }
    try { $process.PriorityClass = $priority } catch { }
    if (-not $process.WaitForExit($TimeoutSecondi * 1000)) {
      Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue
      return [pscustomobject]@{ Ok = $false; Cpu = 0.0; Text = "non finito in $TimeoutSecondi s" }
    }
    $process.WaitForExit()
    $cpu = $process.TotalProcessorTime.TotalSeconds
    $code = $process.ExitCode
  }
  finally { if ($acquired) { $mutex.ReleaseMutex() } }
  $errors = @(Get-Content (Join-Path $dir 'stderr.txt') -ErrorAction SilentlyContinue | Where-Object { $_ -match 'error|exception|fatal' })
  [pscustomobject]@{ Ok = ($code -eq 0); Cpu = $cpu; Text = "uscita $code $($errors -join ' | ')".Trim() }
}

function Get-Stats([double[]]$Values) {
  $sorted = @($Values | Sort-Object)
  $n = $sorted.Count
  $median = if ($n % 2 -eq 1) { $sorted[($n - 1) / 2] } else { ($sorted[$n / 2 - 1] + $sorted[$n / 2]) / 2 }
  $min = $sorted[0]
  [pscustomobject]@{ Median = $median; Min = $min; Max = $sorted[$n - 1]; Dispersion = $(if ($min -gt 0) { ($sorted[$n - 1] - $min) / $min * 100 } else { 0 }) }
}

$lines = New-Object System.Collections.Generic.List[string]
# ogni riga va subito anche nel file: un errore a meta' di una corsa lunga non perde le righe gia' scritte
if ($Uscita -ne '') {
  New-Item -ItemType Directory -Force (Split-Path -Parent $Uscita) | Out-Null
  [IO.File]::WriteAllText($Uscita, '', (New-Object Text.UTF8Encoding($true)))
}
function Write-Line([string]$Text) {
  Write-Output $Text
  $lines.Add($Text)
  if ($Uscita -ne '') { [IO.File]::AppendAllText($Uscita, $Text + "`r`n", (New-Object Text.UTF8Encoding($false))) }
}
$inv = [Globalization.CultureInfo]::InvariantCulture

if ($Opzioni -contains 'hd') {
  New-HdPack (Join-Path $WorkRoot 'hd')
  Write-Line ("Pacchetto HD: " + (Get-Content (Join-Path $WorkRoot 'hd\pacchetto-completo.txt')))
}
$heavy = 'dcc32', 'dcc64', 'msbuild', 'bds', 'Doom32', 'Heretic32', 'Hexen32', 'Strife32', 'Xcom32'
$busyBefore = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $heavy -contains $_.ProcessName } | ForEach-Object { $_.ProcessName })
Write-Line ("Misura Xcom32 (#211, #217, #207, #208): {0} = {1}; {2} = {3}; {4} ripetizioni; {5}" -f $EtichettaRiferimento, $Riferimento,
  $EtichettaVariante, $Variante, $Ripetizioni, (Get-Date -Format 'yyyy-MM-dd HH:mm'))
Write-Line ("Dati: {0} e {1}; priorita' {2}" -f $dataDir, $gameDir, $(if ($env:DD_GAME_PRIORITY) { $env:DD_GAME_PRIORITY } else { 'Normal' }))

$exes = [ordered]@{ $EtichettaRiferimento = $Riferimento; $EtichettaVariante = $Variante }
$results = @{}
$failed = 0
for ($rep = 1; $rep -le $Ripetizioni; $rep++) {
  $order = @($exes.Keys)
  if ($rep % 2 -eq 0) { [array]::Reverse($order) }
  foreach ($scala in $Scale) {
    foreach ($opzione in $Opzioni) {
      foreach ($label in $order) {
        foreach ($kind in @('base') + $Scene) {
          $run = Invoke-Xcom $exes[$label] $kind $opzione ([int]$scala)
          $key = "$label|$scala|$opzione|$kind"
          if (-not $results.ContainsKey($key)) { $results[$key] = New-Object System.Collections.Generic.List[double] }
          if ($run.Ok) { $results[$key].Add($run.Cpu) } else { $failed++ }
          Write-Line ("ripetizione {0} {1,-8} {2}x {3,-11} {4,-9} cpu {5} s {6}" -f $rep, $label, $scala, $opzione, $kind,
            $run.Cpu.ToString('0.000', $inv), $(if ($run.Ok) { '' } else { 'FALLITA: ' + $run.Text }))
        }
      }
    }
  }
}
if ($Prova) {
  # anche le scene vere, una volta: ferma e in movimento (le 120 frecce) a 4x con il pacchetto HD, per ogni eseguibile
  foreach ($label in $exes.Keys) {
    foreach ($kind in 'ferma', 'movimento') {
      $run = Invoke-Xcom $exes[$label] $kind 'hd' 4
      if (-not $run.Ok) { $failed++ }
      Write-Line ("prova {0,-8} 4x hd          {1,-9} {2}" -f $label, $kind, $(if ($run.Ok) { 'finita' } else { 'FALLITA: ' + $run.Text }))
    }
  }
}$busyAfter = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $heavy -contains $_.ProcessName } | ForEach-Object { $_.ProcessName })

if (-not $Prova) {
  Write-Line ''
  Write-Line '| scena | scala | opzioni | eseguibile | CPU base, s | costo della scena, s (min-max) | ms per fotogramma | in piu'' delle opzioni spente | etichetta |'
  Write-Line '|---|---|---|---|---:|---:|---:|---:|---|'
  foreach ($kind in $Scene) {
    foreach ($scala in $Scale) {
      foreach ($opzione in $Opzioni) {
        foreach ($label in $exes.Keys) {
          $base = $results["$label|$scala|$opzione|base"]
          $sceneRuns = $results["$label|$scala|$opzione|$kind"]
          if ($null -eq $base -or $null -eq $sceneRuns -or $base.Count -eq 0 -or $sceneRuns.Count -eq 0) {
            Write-Line ("| {0} | {1}x | {2} | {3} | - | - | - | - | fallita |" -f $kind, $scala, $opzione, $label)
            continue
          }
          $sb = Get-Stats $base.ToArray()
          $ss = Get-Stats $sceneRuns.ToArray()
          $cost = $ss.Median - $sb.Median
          $extra = ''
          $off = $results["$label|$scala|spente|$kind"]; $offBase = $results["$label|$scala|spente|base"]
          if ($opzione -ne 'spente' -and $off -and $offBase -and $off.Count -gt 0 -and $offBase.Count -gt 0) {
            $offCost = (Get-Stats $off.ToArray()).Median - (Get-Stats $offBase.ToArray()).Median
            $extra = ('{0} ms ({1}%)' -f (($cost - $offCost) / 360 * 1000).ToString('+0.0;-0.0', $inv),
              $(if ($offCost -ne 0) { (($cost - $offCost) / $offCost * 100).ToString('+0;-0', $inv) } else { '-' }))
          }
          $tag = 'affidabile'
          $why = @()
          if ($sb.Dispersion -gt $MaxDispersione) { $why += ('dispersione della base {0}%' -f $sb.Dispersion.ToString('0.0', $inv)) }
          if ($ss.Dispersion -gt $MaxDispersione) { $why += ('dispersione della scena {0}%' -f $ss.Dispersion.ToString('0.0', $inv)) }
          if ($busyBefore.Count -gt 0 -or $busyAfter.Count -gt 0) { $why += 'altri processi pesanti' }
          if ($base.Count -lt 2) { $why += 'una sola corsa' }
          if ($why.Count -gt 0) { $tag = 'rumorosa: ' + ($why -join '; ') }
          Write-Line ("| {0} | {1}x | {2} | {3} | {4} | {5} ({6}-{7}) | {8} | {9} | {10} |" -f $kind, $scala, $opzione, $label,
            $sb.Median.ToString('0.00', $inv), $cost.ToString('0.00', $inv), ($ss.Min - $sb.Median).ToString('0.00', $inv),
            ($ss.Max - $sb.Median).ToString('0.00', $inv), ($cost / 360 * 1000).ToString('0.0', $inv), $extra, $tag)
        }
      }
    }
  }
}
Write-Line ("Corse fallite: {0}" -f $failed)
$mutex.Dispose()
if ($failed -gt 0) { exit 1 }
exit 0
