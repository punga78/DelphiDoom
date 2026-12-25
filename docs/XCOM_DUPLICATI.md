# Xcom: duplicati rispetto al Framework (issue #259)

Audit del 2026-12-15 sulle 16 librerie `Games\Xcom\*` (circa 120 000 righe, 632 unit) contro le librerie di `Framework\`.
Ricerca per nome e per contenuto: rasterizzatori, blit, palette e colore piu' vicino, ingrandimenti, lettori di byte,
archivi CAT/PCK, IFF/LBM, RIFF/WAV, MIDI/OPL, ricampionamento e somma saturata, generatori casuali, hash,
YAML, file e cartelle, log, orologi, nomi dei tasti, utilita' di stringa e di numeri.

**Oracolo della parita'** (per ogni sostituzione): pixel identici a 8 bit e campioni identici byte per byte.
Suite `Tests\DelphiDoom.Tests.Xcom*` (golden `surface.golden.txt`, `gfx.golden.txt`, `xcom_golden.txt`, `lbm.golden.txt`,
impronte FNV-1a dei suoni) e i confronti col vero OpenXcom di `Tools\Verifica\176` (`Compare-XcomScreens.ps1`,
`Compare-XcomBattle.ps1`, `Compare-XcomPopups.ps1`, ...). **Strati**: tutte le `Xcom*` stanno nel modulo `Games`,
che puo' usare ogni strato (`docs\STRATI.md`): nessuna sostituzione qui sotto viola la regola degli strati; lo strato
indicato e' quello dell'area del Framework (`docs\Strati.psd1`).

Legenda della colonna "verificato": **letto** = i due testi sono stati confrontati riga per riga in questo audit;
**da verificare** = segnalato dalla ricerca, non riletto (le affermazioni sul comportamento della RTL, come
`TPath.Combine` o il modo di condivisione di `TFile.ReadAllBytes`, non sono state controllate). I numeri di riga
sono quelli di `master` al 2026-12-15 (`4def7a44a`: `Screen`, `TrueColorComposer` e `Globe` vi erano cambiati
durante l'audit; i corpi citati no).

## Numeri

Riferimenti alle unit `DelphiDoom.*` del Framework (occorrenze nei sorgenti, prima di questo lavoro):

| Libreria | Riferimenti al Framework |
|---|---|
| Audio | AudioMix 8, Midi 2, Mikmod 6, Mp3 3, Opl 6, Sndfile 1, Sound 1 |
| Basescape | Clock 3, Yaml 2 |
| Battle | Yaml 10 |
| BattleStates, Ui | Clock 3 |
| Engine | Clock 4, Png 6, Yaml 26 |
| Formats | Bytes 6, Flic 2, Platform 3, Png 2 |
| Geoscape | Yaml 4 |
| Menu | Yaml 7 |
| Mod | Yaml 66 |
| Save | Yaml 48 |
| Battlescape, Debriefing, Strategy, Surface, Ufopaedia | **0** |

Coppie trovate (Xcom, Framework), per esito:

| Esito | Coppie |
|---|---|
| Identiche: una delega pura da' gli stessi byte | 7 (tutte lette; I1, I4, I5 e parte di I6 sostituite) |
| Identiche con un adattatore (formato dei dati, una funzione da aggiungere) | 7 |
| Simili ma diverse (la delega cambierebbe il risultato) | 13 |
| Solo il nome in comune | 12 |
| Gia' deleganti (non duplicati) | 18 |
| Duplicati interni a Xcom (non rispetto al Framework) | 14 (10 nella sezione 7, 4 nella 10) |

Nessun hash (FNV, CRC, SHA-1) fuori dai test: l'FNV-1a compare solo negli strumenti di prova.

## 1. Identiche (delega pura)

| # | Xcom | Framework (strato) | Cosa fanno, differenze | Verificato | Rischio, oracolo |
|---|---|---|---|---|---|
| I1 | `TXcomSdl.FindColor`, `Games\Xcom\Surface\DelphiDoom.XcomSurface.Sdl.pas:66` (usata da `BlitKeyed` per `SDL_Map1to1`, `TXcomGfx.MapColor`, tabella 3-3-2 di `DrawString`) | `TNearestColor.Find`, `Framework\Formati\Palette\DelphiDoom.Palette.NearestColor.pas:40` (L1) | `SDL_FindColor` / `V_FindAproxColorIndex`: distanza euclidea al quadrato, vince il primo indice con distanza strettamente minore, uscita a distanza 0. Xcom tiene la distanza in `Int64` e parte da `High(Cardinal)`, il Framework in `Cardinal` da `$FFFFFFFF`: il massimo e' 3*255^2 = 195075, nessun troncamento. `TXcomColor` e' `packed record Red, Green, Blue, Alpha`: letto come `Cardinal` il rosso e' il byte basso, come vuole `TNearestColor` (l'alfa, byte alto, e' ignorato). Palette vuota: 0 in entrambi. `TXcomPalette.Colors` e' un array fisso di 256 voci, `Count` <= 256 | letto | quasi nullo. Oracolo: `surface.golden.txt` (Map1to1 tra palette diverse), `gfx.golden.txt`, piu' un test di uguaglianza sui byte. **Sostituita** |
| I2 | ricerca del colore in `TXcomTransparencyTable.Build`, `Games\Xcom\Battlescape\DelphiDoom.XcomBattlescape.TransparencyTable.pas:107` | `TNearestColor.Find(palette, colore, 1, 255)` (L1) | Ricerca da 1 a 255, distanza al quadrato, vince il minore stretto. Xcom parte da `MaxInt` senza uscita a 0 (l'uscita non cambia il risultato: nulla e' sotto 0). Il salto per opacita' 0 o colore 0 resta al chiamante | letto | basso: la tabella e' costruita una volta per palette (fuori dal percorso per pixel). Oracolo: `XcomBattle`/`XcomTour`, `Compare-XcomBattle.ps1`. Serve `..\Framework\Formati\Palette` nei progetti di Battlescape. **Sostituita (secondo passo)** |
| I3 | `TXcomScreen.Zoom`, `Games\Xcom\Engine\DelphiDoom.XcomEngine.Screen.pas:183` (e il gemello `TXcomTrueColorComposer.SourceIndexes`, `DelphiDoom.XcomEngine.TrueColorComposer.pas:206`) | `TVideoStretch.StretchRow8`, `Framework\Sistema\Video\DelphiDoom.Video.Stretch.pas:59` (L2) | `Zoom::_zoomSurfaceY` con contatore d'errore: la colonna sorgente della colonna x e' `floor(x * S / D)`, come `AWidth * (i - AStart) div (AStop - AStart + 1)` di `StretchRow8` (il suo limite non scatta). La riga sorgente si calcola uguale. **Non** uguali: `TVideoStretch.ScaleNearest8` e `TVideoRectCopy.StretchRows8` (passo 16.16 troncato: 320 -> 960, x = 3 da' 0 invece di 1) | `Zoom` letto, `SourceIndexes` da verificare | basso, ma `Zoom` e' per fotogramma: un ciclo con una chiamata per riga invece di un indice precalcolato va misurato. Oracolo: `XcomEngine`, `Compare-XcomScreens.ps1` a scala non intera |
| I4 | `TXcomSurfaceEnlarger.Overlay`, `Games\Xcom\Surface\DelphiDoom.XcomSurface.Enlarger.pas:122` | `TVideoScreenOps.CopyTransparent8`, `Framework\Sistema\Video\DelphiDoom.Video.ScreenOps.pas:50` (L2) | Copia i byte diversi da 0 tra due buffer della stessa misura, saltando quattro zeri alla volta (solo velocita'; Xcom salta quando restano almeno 4 byte, il Framework quando ne restano piu' di 4: il risultato e' lo stesso). Il controllo della misura resta a Xcom | letto | quasi nullo; costo: `..\Framework\Sistema\Video` (con `DelphiDoom.Video.inc` e `Video.Stretch`) nei progetti di `XcomSurface` e `XcomBattle` che oggi non l'hanno. Oracolo: `TTestXcomSurfaceEnlarger`. **Sostituita** |
| I5 | somma finale di `TXcomAdlibTrack.Render`, `Games\Xcom\Audio\DelphiDoom.XcomAudio.AdlibTrack.pas:103` | `TPcmSaturation.AddSaturated`, `Framework\AudioMix\DelphiDoom.AudioMix.Saturation.pas:40` (L2) | `Dest := Clamp(Dest + Src)` a 16 bit con segno, -32768..32767, campione per campione | letto | quasi nullo, nessun percorso nuovo nei progetti (`Audio` usa gia' `AudioMix`). Oracolo: `XcomEngine` (`MixerParity`, test sull'Adlib) e un test di uguaglianza sui byte. **Sostituita** |
| I6 | letture little endian scritte a mano: `TXcomCatArchive.ReadCardinal` (`Games\Xcom\Formats\DelphiDoom.Xcom.CatArchive.pas:63`), `TXcomPckDecoder.FrameCount` (`PckDecoder.pas:49`), `TXcomWordTableReader.Read` (`WordTableReader.pas:33`) | `TByteReader.ReadCardinal`/`ReadWord`, `Framework\Base\Bytes\DelphiDoom.Bytes.Reader.pas:126-144` (L0) | Stessa espressione. Il Framework controlla i limiti (`Need`) e Xcom no, ma i chiamanti garantiscono i byte (lunghezze controllate prima): il controllo in piu' non scatta mai | letto | basso. Oracolo: `xcom_golden.txt` (300 file casuali per 12 formati, compresi i troncati). **Sostituite** `CatArchive` e `WordTableReader`; `FrameCount` no (una sola lettura di 4 byte: un cursore allocato e liberato aggiunge codice senza togliere nulla) |
| I7 | `TXcomDiskSaveCatalog.DeleteSave`/`SaveExists`, `Games\Xcom\Engine\DelphiDoom.XcomEngine.DiskSaveCatalog.pas:74,79` | `TFileStore.Delete`/`Exists`, `Framework\Sistema\Platform\DelphiDoom.Platform.FileStore.pas:108` (L0) | `DeleteFile`/`FileExists` con lo stesso risultato booleano | letto | basso, guadagno minimo (una riga ciascuna). **Rinviata**: `TXcomDiskSaveCatalog` non riceve un `IFileStore`; delegare vuol dire una dipendenza nuova dal costruttore (o un `TFileStore` creato dentro, contro la DI) per togliere due righe |

## 2. Identiche con un adattatore

| # | Xcom | Framework (strato) | Differenza da colmare | Verificato |
|---|---|---|---|---|
| W1 | ciclo di copia di `TXcomSdl.BlitKeyed`, `Sdl.pas:206` (ritaglio `ClipBlit` a `:136`) | `TVideoRectCopy.CopyRowsTransparent8`, `Framework\Sistema\Video\DelphiDoom.Video.RectCopy.pas:513` (L2) | Uguale solo dopo il ritaglio e solo se le palette sono identiche; il ritaglio di `SDL_UpperBlit` (destinazione `SmallInt`, rettangolo nil = tutto) e la rimappatura `Map1to1` sono di SDL e restano | da verificare |
| W2 | `TXcomGlowLayer.AddSaturated`, `Games\Xcom\Battlescape\DelphiDoom.XcomBattlescape.GlowLayer.pas:146` | `$FF000000 or TImagingColorMath.Add`, `Framework\Formati\Imaging\DelphiDoom.Imaging.ColorMath.pas:48` (L1) | Il Framework satura i tre byte bassi e azzera l'alfa: serve l'`or` dell'alfa. `TPixelBatch.AddSaturated` (GameMath) **non** va: satura anche l'alfa | letto. **Sostituita (secondo passo)** |
| W3 | palette -> `$FFRRGGBB` in tre copie: `TrueColorComposer.pas:1088`, `TXcomScreen.Snapshot` (`Screen.pas:446`), `TXcomBlendOverlay.SetPalette` (`Games\Xcom\Surface\DelphiDoom.XcomSurface.BlendOverlay.pas:137`) | `TScreenPalette.Convert(rgb, gamma, dest, $FF000000)`, `Framework\Formati\Palette\DelphiDoom.Palette.ScreenPalette.pas:49` (L1) | Il Framework vuole terne RGB impacchettate e una tabella di gamma (identita'); `TXcomPalette.ToRgbBytes` copia solo `Count` colori, il compositore legge sempre 256 voci, `BlendOverlay` ne scrive `Min(255, High)`: l'adattatore deve dare 256 terne | da verificare |
| W4 | `TXcomTerminalFont.Create` (BMP a 1 bit incorporato), `Games\Xcom\Engine\DelphiDoom.XcomEngine.TerminalFont.pas:48` | `TTextureBmpDecoder.Decode`, `Framework\Formati\Texture\DelphiDoom.Texture.Decoder.Bmp.pas:147` (L1) | Stessi indici per quel dato (288x48, 1 bit, righe dal basso); Xcom legge l'intestazione a 16 bit e ignora la palette del file (colori fissi); il Framework da' un `TTextureImage` da copiare in una `TXcomSurface` | da verificare |
| W5 | `TXcomLegacyRandom.Next` (`rand()` di MSVC), `Games\Xcom\Battle\DelphiDoom.XcomBattle.LegacyRandom.pas:43` | `TOplMsvcrtNoise`, `Framework\Audio\Midi\Opl\DelphiDoom.Opl.Noise.pas:44` (L1) | Stesso generatore (`* 214013 + 2531011`, 32 bit che avvolgono, `shr 16 and $7FFF`), ma il Framework da' solo il bit basso e non ha `Seed`: servirebbe un `Next: Integer` (o una classe del generatore in uno strato basso, usata da Opl e da Xcom) | da verificare |
| W6 | taglio a 16 bit in `DigitalTrack.pas:127`, `TrackerTrack.pas:149`, `MidiTrack.pas:210` (`Games\Xcom\Audio`) | `TPcmSaturation.Clamp`, `Saturation.pas:30` (L2) | Il taglio e' identico; il guadagno `Trunc(campione * volume)` in `Single` prima della somma non ha un equivalente nel Framework e resta a Xcom | letto; **sostituito il solo taglio** |
| W7 | cursore big endian `TLbmCursor` di `TXcomLbmReader`, `Games\Xcom\Formats\DelphiDoom.Xcom.LbmReader.pas:56` | `TByteReader.ReadWordBE`/`ReadCardinalBE` con `RaiseOverrun` ridefinito, `Reader.pas:151` (L0) | Valori uguali; su un file troncato Xcom avanza byte per byte prima di fallire, il Framework no: cambia solo la posizione nel messaggio di `EXcomDataException` | da verificare |

## 3. Simili ma diverse (una delega cambierebbe il risultato)

| # | Xcom | Framework | Differenza |
|---|---|---|---|
| D1 | `TXcomSurfaceEnlarger.BlitEnlarged` (`Enlarger.pas:79`) | `TVideoRectCopy.StretchRowsTransparent8`, `ExpandRows8` (`RectCopy.pas:481`, `:106`) | Il Framework ha il passo 16.16 (deriva se la scala non e' potenza di 2), vuole un rettangolo gia' ritagliato; `ExpandRows8` e' opaco e solo per 2/4/6/8/12 |
| D2 | `TXcomMath.Clamp` (`Games\Xcom\Ui\DelphiDoom.XcomUi.Math.pas:45`, `std::min(std::max)`: con Min > Max da' Max) | `TIdMath.ClampInt` (`Framework\Matematica\IdLib\Math\DelphiDoom.IdLib.Math.Math.pas:921`), `Clamp` privata di `TImagingThumbnailBuilder` | Con Min > Max il Framework da' Min; ordine degli argomenti diverso. La RTL `EnsureRange` ha l'ordine di Xcom |
| D3 | `TXcomTrueColorComposer.Mix` (alfa 0..255, /255 arrotondato), `TXcomBlendOverlay.Mix` (0..256, `shr 8`) | `TImagingColorMath.Average` (`ColorMath.pas:93`, fattore 16.16) | Formule diverse |
| D4 | bande nere di `TXcomScreen.ResetDisplay` (`Screen.pas:388`: `Floor`, rapporto 1.2, pixel dispari a destra/in basso) | `TGameHostPictureLayout.PictureRect` (`Framework\Sistema\GameHost\DelphiDoom.GameHost.PictureLayout.pas:42`, `MulDiv` arrotonda, nessun rapporto dei pixel) | Arrotondamento e rapporto |
| D5 | `TXcomSdl.FindColor` | `TColorMatcher.BestColor` (`Framework\Formati\Palette\DelphiDoom.Palette.ColorMatcher.pas:31`) | Parte da `2*|c|^2` (regola "ultimo ripiego 0"): puo' dare 0 dove SDL trova un colore. Da **non** usare: il giusto e' `TNearestColor` (I1) |
| D6 | VLQ e ordine dei byte di `TXcomGmConverter` (`Games\Xcom\Audio\DelphiDoom.XcomAudio.GmConverter.pas:163`, lettura `:227`) | `TXmiMidiWriter.WriteNumber` (`Framework\Audio\Midi\Xmi\DelphiDoom.Xmi.Writer.Midi.pas:72`), `TMidiReader.ReadVariableLength` (`Framework\Audio\Midi\M2m\DelphiDoom.M2m.MidiReader.pas:159`) | Xcom maschera a 28 bit e scrive su `TList<Byte>`; il Framework su `TStream`, senza limite di gruppi, con eccezione invece di `False` |
| D7 | riconoscimento del formato (`XcomAudio.SndfileDecoder.pas:58`, `Mp3Decoder.pas:45`) | formula ID3 in `Framework\Audio\Formati\Sound\DelphiDoom.Sound.Engine.pas:96`, `TMp3FrameLocator.TryGetFrameSize` | Xcom segue l'ordine di SDL_mixer; il Framework non espone un "accetta" ed e' piu' severo sui frame MP3 |
| D8 | mappe ordinate `TXcomStringMap<V>` (`Games\Xcom\Mod\DelphiDoom.XcomMod.Types.pas:84`), `TXcomIntStringMap` | `TIdBinSearch<T>.GreaterEqual`, `TIdStrings.Cmp` (`Framework\Matematica\IdLib`) | API (array aperto e `IComparer`), `Cmp` su `AnsiString` che si ferma a #0 e da' solo il segno |
| D9 | `TXcomFileMap` (`Games\Xcom\Engine\DelphiDoom.XcomEngine.FileMap.pas:56`) | `TFolderFiles.Find` (`Framework\Sistema\Platform\DelphiDoom.Platform.FolderFiles.pas:55`) | Ordine delle radici opposto (Xcom prova l'ultima aggiunta per prima), unione dei percorsi (`TPath.Combine` contro concatenazione), accesso al disco iniettato in Xcom, `Folders()` solo in Xcom |
| D10 | `TXcomDiskFileSystem` (`DiskFileSystem.pas:68-101`) | `TFileStore` (`Platform`), `TGameDisk.ListFiles` (`Framework\Formati\Wad\Fs\DelphiDoom.Wad.Fs.Disk.pas:45`) | File mancante: eccezione propria contro errore di flusso; `Write` del Framework non crea le cartelle e da' `False` per 0 byte; l'elenco del Framework non toglie l'estensione, non ordina, confronta per suffisso |
| D11 | `TXcomSoundConverter` (`Games\Xcom\Engine\DelphiDoom.XcomEngine.SoundConverter.pas`) | `TAudioWaveHeader`, `Sound.Format.Wav`, `TPcmFixedPointResampler` | Xcom scrive un'intestazione RIFF fissa di 44 byte (nel Framework nessuno scrive RIFF), legge a offset fissi, ricampiona 8000 -> 11025 col campione piu' vicino; il Framework segue i chunk e interpola linearmente |
| D12 | `TXcomYamlFields` (`Games\Xcom\Engine\DelphiDoom.XcomEngine.YamlFields.pas:35-77`) | `IYamlNode.Find(...).AsX(default)` (`Framework\Base\Yaml\DelphiDoom.Yaml.Node.pas`) | Su un valore nullo Xcom da' il predefinito e `AsString` da' `'null'`; un genitore assente in Xcom da' nil, nel Framework `Find` su un nodo "zombie" solleva |
| D13 | YAML scritto a mano: `TXcomOptions.YamlScalar` (`Options.pas:632`), `TXcomFontSettingsWriter.Quoted`, `TXcomFileOptionsStore.ValueOfBlock` | `TYamlEmitterUtils.WriteDoubleQuotedString`/`WriteSingleQuotedString` (`Framework\Base\Yaml\DelphiDoom.Yaml.EmitterUtils.pas:268-358`) | Xcom esegue solo `\` e `"`, lascia i caratteri di controllo grezzi; l'emettitore li scrive come sequenze. Il "difetto probabile" di `ValueOfBlock` (toglie `\"` prima di `\\`) **non e' confermato**: vedi sotto |

## 4. Solo il nome in comune

| Xcom | Framework | Perche' non e' un duplicato |
|---|---|---|
| `TXcomMemoryVideoDevice` (Engine) | `IGameHostVideoDevice` | Dispositivo in memoria per i test; il Framework non ne ha uno |
| `TXcomRandom` (xorshift64*, `Games\Xcom\Mod\DelphiDoom.XcomMod.Random.pas:65`) | `TIdRandom`, `TIdRandom2`, `TGameRandom` | Generatori diversi; nel Framework non ci sono xorshift ne' mt19937 |
| `XcomDegToRad`/`XcomRadToDeg` (`XcomMod.Areas.pas:52`, `Double`) | `TGeoMath.Deg2Rad` (`Single`, rapporto piegato in `Extended`) | Precisione e ordine delle operazioni |
| distanza sul globo (`XcomSave.Target.pas:195`), punto nel poligono (`XcomStrategy.PolygonLandMap.pas:44`) | `TGeoWinding2D.PointInside` | Sferico contro semipiani convessi in `Single` con epsilon |
| `TXcomMidiTrack` (eventi in campioni del mixer) | `TMidiStreamSequencer` (blocchi `MIDIEVENT` di Windows) | Uscita diversa; il file passa gia' da `TMidiSequenceLoader` |
| `TXcomFunding.FormatNumber` (NBSP, `Int64`) | `TIdStrings.FormatNumber` (virgole, 11 caratteri) | Formato diverso |
| `TXcomSerialization.UnserializeInt`/`SerializeInt` (Save) | `TByteReader`, `TSerializerFieldCodec` | Lettura e scrittura per offset di 1/2/4 byte con controllo del valore; il Framework legge con un cursore o serializza record interi |
| `TXcomTileEngine.Distance` (`Ceil(Sqrt(Single))`) | `TGeoMath.Sqrt` (tabella di idMath + Newton) | Risultato diverso |
| `TXcomErrorLog`, `TXcomOptionsAuditLog` | `ILog`/`ILogSink` (`Framework\Base\Logging`) | File riscritto in modo atomico, mai un'eccezione; il Framework non ha un sink su file (il ponte inverso esiste gia': `TXcomHostLog`) |
| `TXcomKeyNames` (codici SDL 1.2, minuscole) | `TInputKeyNames.NameOf` (codici `KEY_` di Doom) | Tabelle diverse |
| `TXcomFileOptionsStore`, `TXcomOptionTable` (`options.cfg` YAML) | `Framework\Base\Configuration` (`.ini`) | Formato diverso |
| seni del globo (`Double`, `Sin`/`Cos`) | `TImagingFixedSineTable`, `TableFineSine` | Tabelle a virgola fissa di Doom |

## 5. Nulla di equivalente nel Framework

Primitive di SDL_gfx (`TXcomGfx`: linea, cerchio, poligono, poligono con texture, font 8x8 con la tabella 3-3-2),
`TXcomStroke`, `TXcomSdl.FillRect`/`IntersectRect`/`ClipBlit`, `TXcomEdgeScaler` (famiglia Scale2x/EPX),
le ombre a gruppi di 16 colori (`Shade`, `Offset`, `OffsetBlock`, `Invert`, `TXcomPaletteShift`), la costruzione
della tabella di trasparenza (a parte I2), i livelli del compositore a 32 bit, veli e luci della battaglia
(`BlendOverlay`, `GlowLayer.Strongest`, `LightPainter`, `TileLight`), i glifi ad alta risoluzione (`InkPainter`,
`DetailGlyphBuilder`, `GlyphLevels`, `FontOverlayBuilder`), l'ombra notturna del globo; `RoundHalfAway` di
`TXcomMath`; ByteRun1 di LBM e PackBits di BDY (diversi tra loro: il byte di controllo 128 e' un nulla in LBM e una
copia di 129 byte in BDY); `TXcomMemoryFiles`; la scrittura atomica (`TXcomAtomicFileWriter`, `MoveFileEx` con
`MOVEFILE_WRITE_THROUGH`); `TXcomTimer` (salto dei fotogrammi); `TXcomFloatMode` (precisione x87 e maschera delle
eccezioni; Opl chiama `SetPrecisionMode` in linea); lo heap di libstdc++ di `TXcomPathfindingOpenSet`; la conversione
di `GM.CAT` in SMF; i lettori YAML di liste e vettori di `TXcomNodeReader` (`Framework\Base\Yaml` non ne ha).

## 6. Gia' deleganti (non duplicati)

`TXcomPckDecoder`/`SpkDecoder`/`BdyDecoder` su `TByteStreamReader`; `IXcomCatArchive = ICatArchive` e
`TXcomCatEntry = TCatEntry` (`Framework\Base\Bytes`); `TXcomFolderFiles` su `IFolderFiles`; `TXcomPngEncoder` su
`IPngIndexedEncoder`; `TXcomFontGridGenerator` su `TPngPaletteEncoder`; `TXcomPngSurfaceLoader`, `GameRules`,
`ModResources` su `TPngClient`; `TXcomFlcDecoder` su `TFlicFrameDecoder`; `TXcomTicks`, `TXcomTimer`,
`TXcomHoldRepeater`, `TXcomListArrowTimers` su `IClock`; `TXcomImageExporter` su `IFileStore`; `TYamlFields.Field` e
le conversioni di testo su `YamlStringToText`/`YamlTextToString`; base64 di `SavedBattleGame` e `SerializeDouble` su
`TYamlConvert`; i lettori scalari di `TXcomNodeReader` su `IYamlNode.As*`; `TXcomResampler` su
`TPcmFramePositionResampler`; i 16 canali di `TXcomMixer` su `TPcmStereoChannelVoice`, `TPcmSaturation` e
`TPcmLevelMeter`; il sintetizzatore (`TPcmMidiSynth`); `TXcomMidiTrack` su `TMidiSequenceLoader`; i brani Adlib,
tracker, Sndfile e Mp3 su `Framework\Audio\Midi\Opl`, `Mikmod`, `Sound`, `Mp3`; `TXcomCatSongs` su `ICatArchive`.

## 7. Duplicati interni a Xcom

| Duplicato | Dove | Nota |
|---|---|---|
| punto nel poligono, riga per riga | `XcomStrategy.PolygonLandMap.pas:44`, `XcomGeoscape.Globe.pas:567` | Strategy e' sotto Geoscape: il globo puo' delegare |
| `rand()` di MSVC | `XcomBattle.LegacyRandom.pas:43`, `TXcomCRandom` in `XcomGeoscape.Globe.pas:277` (e W5 nel Framework) | Un solo generatore in uno strato basso |
| `AreSame` | `XcomSave.Target.pas:82` (passi arrotondati a `Double`), `XcomGeoscape.Globe.pas:342` (una espressione, epsilon `Extended` a 32 bit) | Possono differire vicino alla soglia: da provare prima di unire |
| conversione nautica | `XcomStrategy.Geography.pas:54`, `XcomSave.Craft.pas:654` (letterali piegati in `Extended`), `XcomSave.MovingTarget.pas:139` (`XCOM_PI` `Double` diviso a runtime) | L'ultimo bit puo' differire |
| `RNG::percent` | `XcomStrategy.DogfightEngine.pas:205`, `XcomBattle.Types.pas:142`, circa 15 `Generate(0, 99) < x` in linea | `IXcomRandom` non ha `Percent` |
| mono/stereo dei decoder | `XcomAudio.SndfileDecoder.pas:98`, `XcomAudio.Mp3Decoder.pas:89` | |
| pi greco | `PI_VALUE` in `XcomBattle.Projectile.pas:118` e `XcomBattle.TileEngine.pas:181`, `XCOM_PI` in `XcomMod.Areas.pas:19` | |
| arrotondamento lontano da zero | `RoundFloat` privata di `TransparencyTable.pas:81` (`Single`), `TXcomMath.RoundHalfAway` (Ui) | |
| elenco dei file di una cartella | `XcomEngine.GameRules.pas:105` (`*.rul`, `CompareStr`), `DiskSaveCatalog.pas:237` | |
| scrittura non atomica accanto a quella atomica | `XcomEngine.FontGridGenerator.pas:178,186`, `XcomMenu.DiskNewBattleStore.pas:63` | Aggirano `TXcomAtomicFileWriter` |

## Sostituzioni fatte con questa issue

La issue chiedeva solo l'elenco; su richiesta sono fatte le sostituzioni a rischio quasi nullo, ognuna in un commit
separato e annullabile, con un test di uguaglianza contro una copia del testo di prima (elenco qui sotto).

- **I5**: la somma di `TXcomAdlibTrack.Render` chiama `TPcmSaturation.AddSaturated`; test
  `DelphiDoom.Tests.XcomEngine.AdlibSaturation` (2), suite `XcomEngine` 1178 -> 1180 a Win32 e Win64.
- **I1**: `TXcomSdl.FindColor` chiama `TNearestColor.Find`; test `DelphiDoom.Tests.XcomSurface.FindColorParity` (6),
  suite `XcomSurface` 190 -> 196 a Win32 e Win64; `TXcomBlitClip` spostato in `XcomSurface.Types`; `..\Framework\Formati\Palette`
  nel percorso di `DelphiDoom.Tests.XcomSurface` e `DelphiDoom.Tests.XcomBattle`.
- **I4**: `TXcomSurfaceEnlarger.Overlay` chiama `TVideoScreenOps.CopyTransparent8`; test
  `DelphiDoom.Tests.XcomSurface.OverlayParity` (2: ogni misura da 1x1 a 9x9 con 20 riempimenti, tre schermi quasi
  vuoti), suite `XcomSurface` 196 -> 198 a Win32 e Win64; `..\Framework\Sistema\Video` nel percorso di
  `DelphiDoom.Tests.XcomSurface` e `DelphiDoom.Tests.XcomBattle` (gli altri progetti che compilano la libreria lo
  avevano).
- **I6** (in parte): l'indice di `TXcomCatArchive` e `TXcomWordTableReader` leggono con `TByteReader`; test
  `DelphiDoom.Tests.Xcom.ByteReaderParity` (3), suite `Xcom` 237 -> 240 a Win32 e Win64, `Opl` (compila
  `CatArchive`) 44 invariata.
- **W6** (solo il taglio): `TXcomDigitalTrack`, `TXcomTrackerTrack`, `TXcomMidiTrack` chiamano `TPcmSaturation.Clamp`;
  test `DelphiDoom.Tests.XcomEngine.TrackClampParity` (2: ogni somma da -200000 a 200000 e gli estremi di
  `Integer` contro il taglio con `if` e quello con `EnsureRange`), suite `XcomEngine` 1205 -> 1207 a Win32 e Win64.

Ogni sostituzione e' un commit a parte con il suo test. Build: `Xcom32` e le suite `Xcom`, `Opl`, `XcomSurface`,
`XcomBattle`, `XcomEngine`, `XcomBattleStates`, `XcomDebriefing`, `XcomTour`, `XcomGeoscape`, `XcomUfopaedia` a Win32
e Win64 senza errori ne' avvisi nuovi (a Win64 resta l'H2164 di `XcomBattle.UnitDeployer.pas(417)`, che c'era gia').

### Secondo passo (2026-12-18): le voci rinviate che erano sicure

Due sostituzioni, in commit separati, ognuna con un test di uguaglianza contro una copia del testo di prima (nessun
dato vero: palette e colori sintetici):

- **I2**: `TXcomTransparencyTable.Build` cerca il colore con `TNearestColor.Find(palette, colore, 1, 255)`; test
  `DelphiDoom.Tests.XcomBattlescape.TransparencyTableParity` (2: 6 palette a caso a pochi livelli, cosi' ci sono
  pareggi e colori esatti, con 5 tinte tra cui opacita' 0 e piena, e una palette tutta nera in cui vince l'indice 1).
- **W2**: `TXcomGlowLayer.AddSaturated` tolta, `Apply` usa `$FF000000 or TImagingColorMath.Add`; test
  `DelphiDoom.Tests.XcomBattlescape.GlowLayerParity` (2: ogni coppia di valori per ciascun canale e 200000 coppie a
  caso con alfa qualsiasi nel pixel sotto). `..\Framework\Formati\Imaging` aggiunto al percorso di `Xcom32` e delle
  suite `XcomBattle`, `XcomBattleStates`, `XcomDebriefing`, `XcomTour`.

Oracolo a 8 bit: `TTestXcomRealBattlescape` (pixel contro il vero `Map::draw()`, tabelle di trasparenza identiche alle
vere) resta verde; il bagliore e' solo a 32 bit e non tocca i PNG a 8 bit. Suite a Win32 e Win64: `XcomBattle` 411 -> 413 (410 riuscite, 3 saltate), `XcomTour` 186/186, `XcomBattleStates` 226/230, `XcomDebriefing` 52/52, nessuna fallita; `Xcom32` compila a Win32 e Win64.

### D13: il difetto di `ValueOfBlock` non e' confermato

`TXcomFileOptionsStore.ValueOfBlock` (e `SameValue`) tolgono gli apici esterni e poi fanno `Replace('\"', '"')` e
`Replace('\\', '\')`. In un testo YAML valido tra doppi apici un `"` compare solo come secondo carattere di `\"`, e una
fila di barre davanti a un `"` e' dispari (davanti a ogni altro carattere pari): il primo `Replace`, che cerca da
sinistra senza sovrapposizioni, prende sempre l'ultima barra della fila e il secondo trova solo coppie. Il caso
`\\"` citato sopra come difetto e' un testo che YAML non ammette (l'apice chiude la stringa). Prova: test
`LaTracciaLeggeIlValoreVecchioConBarreEApici` e `LaTracciaLeggeOgniValoreDiBarreEApiciFinoAQuattroCaratteri` in
`DelphiDoom.Tests.XcomEngine.OptionsEscapes` (120 valori di `a`, `\`, `"` fino a quattro caratteri, scritti come
`TXcomOptions` li scrive e letti dal parser vero: la traccia dice il valore vecchio giusto e una chiave non cambiata
non e' segnalata), verdi senza correzione; nessun commit di correzione. Il valore vecchio serve solo alla traccia
(`-optionslog`) e a dire "cambiata da altri": i byte scritti dipendono dalla base contro le voci in memoria.
**Differenze vere dal C++, non corrette (rischio medio, solo traccia o formato)**: (1) yaml-cpp 0.7.0
(`WriteDoubleQuotedString` di `emitterutils.cpp`) scrive anche `\n`, `\t`, `\xNN`, `\uNNNN`: un `options.cfg` del vero
OpenXcom con quei caratteri in una chiave non cambiata finirebbe nella traccia come "cambiata da altri"; (2)
`IsValidPlainScalar` di yaml-cpp lascia senza apici un testo con `\`, con `"` in mezzo o con `:` non seguito da uno
spazio, mentre `TXcomOptions.YamlScalar` li mette tra doppi apici: il file e' YAML equivalente ma non uguale byte per
byte a quello del C++.

### Terzo passo (2026-12-19): le voci ancora aperte

Due sostituzioni, in commit separati, ognuna con un test di uguaglianza contro una copia del testo di prima (nel
progetto `XcomTour`, che compila Battle e Geoscape insieme):

- **W5 e `rand()` della sezione 7**: i due generatori di `rand()` di MSVC (`TXcomLegacyRandom` in Battle, `TXcomCRandom` in
  Geoscape) sono ora uno solo, `TMsvcRandom` (`Framework\Matematica\MathCore\DelphiDoom.MathCore.MsvcRandom.pas`, L0,
  `{$Q-}{$R-}` per il wraparound voluto). `TXcomLegacyRandom` resta (e' una classe usata per riferimento dal
  generatore) e delega; `TXcomCRandom` e la sua unit sono tolte, `TXcomGlobe` usa `TMsvcRandom`. Test
  `DelphiDoom.Tests.XcomTour.MsvcRandomParity` (3): 200001 numeri con seme 1 contro la copia di `TXcomCRandom`, i tre
  valori noti di msvcrt dopo `srand(1)` (41, 18467, 6334), 310 semi (compresi 0, `$FFFFFFFF`, `$80000000`) per 1000
  numeri contro la copia di `TXcomLegacyRandom.Next`, e `Seed` a meta' sequenza. `..\Framework\Matematica\MathCore`
  nel percorso di `Xcom32` e delle suite `XcomBattle`, `XcomBattleStates`, `XcomDebriefing`, `XcomGeoscape`,
  `XcomStrategy`, `XcomTour`, `XcomUfopaedia`. `TOplMsvcrtNoise` (Opl) e' passato alla stessa classe nel quarto passo.
- **Poligono del globo (sezione 7, "punto nel poligono")**: `TXcomGlobe.GetPolygonFromLonLat` (Geoscape) era il testo
  di `TXcomPolygonLandMap.PolygonAt` (Strategy) con altri nomi di variabile; ora chiama
  `TXcomPolygonLandMap.FindPolygon` (nuova funzione di classe: `PolygonAt` la chiama a sua volta, le due logiche non sono
  piu' due). Test `DelphiDoom.Tests.XcomTour.PolygonLookupParity` (3): 20 insiemi di 5..44 poligoni di 3..8 punti
  (piccoli e grandi, sovrapposti) e 60000 punti a caso, **lo stesso oggetto poligono** (non solo lo stesso si/no) della
  copia della vecchia funzione del globo, con almeno 1000 trovati e 1000 non trovati; senza poligoni nil; `InsideLand`
  uguale su 5000 punti.

### Quinto passo (2026-12-24): i duplicati interni della rilettura

Tre sostituzioni (int. 11, 12, 13), in commit separati, ognuna con un test di uguaglianza contro una copia del testo
di prima, su dati sintetici; int. 14 resta (tabella della sezione 10).

- **int. 11**: `TXcomInventoryState.OverlapItems` e' tolta, la schermata chiama `TXcomInventoryRules.OverlapItems`; test
  `DelphiDoom.Tests.XcomBattle.OverlapItemsParity` (1: 3000 giri con oggetti a caso nell'inventario e a terra, slot del
  corpo, della mano e del terreno, unita' con e senza casella).
- **int. 12**: i tre corpi sono `TXcomInterfaceColors.ColorOf(risorse, interfaccia, elemento)`
  (`Games\Xcom\Debriefing\DelphiDoom.XcomDebriefing.InterfaceColors.pas`); test
  `DelphiDoom.Tests.XcomDebriefing.InterfaceColorsParity` (2).
- **int. 13**: i due cicli sono `TXcomPlayerAreas.Count` (`Games\Xcom\Battle\DelphiDoom.XcomBattle.PlayerAreas.pas`);
  test `DelphiDoom.Tests.XcomBattle.PlayerAreasParity` (1: 2000 giri con unita' di stato e fazione diversi, pavimenti a
  caso, caselle senza pavimento e unita' fuori mappa, contro le copie di `CountUnits` e `UnitsInExit`).

Commit: `8da4b28cd` (int. 11), `bf23b3dee` (int. 12), `a22a8be78` (int. 13). Suite a Win32 e Win64, stessi numeri: `XcomBattle`
528 (525 riuscite, 3 saltate), `XcomDebriefing` 57/57, `XcomBattleStates` 230 (226 riuscite, 4 saltate), `XcomTour`
194/194; `Xcom32` compila. Le schermate non sono state provate a mano.

## Esito finale di ogni voce (quarto passo, 2026-12-24)

Fatte in questo passo, ognuna con un test di uguaglianza contro una copia del testo di prima:

- **W7**: il cursore `TLbmCursor` di `TXcomLbmReader` e' `TXcomLbmByteReader` (sottoclasse di `TByteReader` con
  `RaiseOverrun` che solleva `EXcomDataException`, lo schema di `Framework\Base\Bytes`). La differenza annotata prima
  (posizione nel messaggio su un file troncato) non c'e': il vecchio cursore avanzava byte per byte e falliva sempre
  in fondo ai dati, quindi l'adattatore mette nel messaggio la lunghezza dei dati. Test
  `DelphiDoom.Tests.Xcom.LbmCursorParity` (3): tutto il corpus `lbm.corpus.txt`, ogni troncamento di un file su sei,
  20000 file con byte alterati o tagliati (seme fisso); uguali immagine, palette, classe e messaggio dell'eccezione.
- **`TOplMsvcrtNoise`** (Opl) usa `TMsvcRandom`; `..\Framework\Matematica\MathCore` aggiunto ai tre progetti dei sei
  che compilano Opl e non l'avevano (`Keen32`, `Tests.Opl`, `Tests.XcomEngine`). Test
  `DelphiDoom.Tests.Opl.NoiseParity` (2): 300 semi per 2000 bit e 100000 bit dal seme 1.
- **pi greco**: le due costanti private `PI_VALUE` di `Projectile` e `TileEngine` sono tolte; usano `XCOM_PI` di
  `XcomMod.Areas` (stesso tipo `Double`, stesso letterale: stesso valore bit per bit, per costruzione; nessun test
  di uguaglianza a parte, restano le suite `XcomBattle` e i golden di battaglia).

| Voce | Cosa | Esito | Motivo se resta |
|---|---|---|---|
| I1 | `FindColor` -> `TNearestColor` | sostituito | |
| I2 | ricerca della tabella di trasparenza -> `TNearestColor` | sostituito | |
| I3 | `Zoom` e `SourceIndexes` -> `StretchRow8` | resta | L'uscita sarebbe la stessa (`floor(x * S / D)`), ma `StretchRow8` fa per ogni pixel un prodotto, una divisione e due confronti dove `Zoom` somma un passo gia' calcolato, a ogni fotogramma e fino alla misura della finestra; il Framework non ha un nucleo a passi precalcolati. `SourceIndexes` produce indici, non righe: nel Framework non c'e' |
| I4 | `Overlay` -> `CopyTransparent8` | sostituito | |
| I5 | somma Adlib -> `AddSaturated` | sostituito | |
| I6 | letture little endian di `CatArchive` e `WordTableReader` -> `TByteReader` | sostituito | |
| I6 | `TXcomPckDecoder.FrameCount` | resta | Una lettura di 4 byte: creare e liberare un cursore aggiunge codice senza toglierne |
| I7 | `DeleteSave`/`SaveExists` -> `TFileStore` | resta | Sono chiamate di una riga alla RTL, come quelle dentro `TFileStore`: non c'e' logica duplicata; servirebbe una dipendenza nuova nel costruttore |
| W1 | ciclo di `BlitKeyed` -> `CopyRowsTransparent8` | resta | Il nucleo copre solo il ramo a palette identiche; il ciclo con la mappa dei colori resta, quindi si aggiungerebbe una chiamata senza togliere il ciclo |
| W2 | bagliore -> `TImagingColorMath.Add` | sostituito | |
| W3 | palette -> `$FFRRGGBB` -> `TScreenPalette.Convert` | resta | Il Framework legge terne RGB (passo 3) e una tabella di gamma; Xcom ha record di 4 byte: servirebbe copiare 768 byte e una gamma identita', piu' codice delle tre righe che toglie (e `Snapshot` non converte una palette) |
| W4 | font del terminale -> `TTextureBmpDecoder` | resta | Non equivalente: il font vuole gli **indici** 0/1 del BMP con colori fissi, il decodificatore da' i **colori** della palette del file |
| W5 | `rand()` di MSVC di Battle e Geoscape -> `TMsvcRandom` | sostituito | |
| W5 | `TOplMsvcrtNoise` -> `TMsvcRandom` | sostituito | |
| W6 | taglio a 16 bit -> `TPcmSaturation.Clamp` | sostituito | Il guadagno in `Single` prima della somma resta a Xcom |
| W7 | cursore LBM -> `TByteReader` | sostituito | |
| D1 | `BlitEnlarged` / `StretchRowsTransparent8`, `ExpandRows8` | resta | Passo 16.16 (deriva se la scala non e' una potenza di 2), niente ritaglio; `ExpandRows8` opaco e a fattori fissi |
| D2 | `TXcomMath.Clamp` / `TIdMath.ClampInt` | resta | Con Min > Max Xcom da' Max (come `std::min(std::max)`), il Framework Min |
| D3 | miscele del compositore e dei veli / `TImagingColorMath.Average` | resta | Formule e arrotondamenti diversi: i pixel cambiano |
| D4 | bande nere / `TGameHostPictureLayout` | resta | Arrotondamento e rapporto dei pixel diversi |
| D5 | `FindColor` / `TColorMatcher.BestColor` | resta | Altra regola di partenza; il giusto e' `TNearestColor` (I1, fatto) |
| D6 | VLQ di `TXcomGmConverter` / `Xmi`, `M2m` | resta | Maschera a 28 bit e `TList<Byte>` contro `TStream` ed eccezione |
| D7 | riconoscimento del formato audio | resta | Ordine di SDL_mixer; il Framework non espone un "accetta" ed e' piu' severo sugli MP3 |
| D8 | `TXcomStringMap` / `TIdBinSearch`, `TIdStrings.Cmp` | resta | API diversa; `Cmp` si ferma a `#0` e lavora su `AnsiString` |
| D9 | `TXcomFileMap` / `TFolderFiles` | resta | Priorita' delle cartelle opposta, unione dei percorsi e accesso al disco diversi |
| D10 | `TXcomDiskFileSystem` / `TFileStore`, `TGameDisk` | resta | Eccezioni, creazione delle cartelle, file di 0 byte ed elenco diversi |
| D11 | `TXcomSoundConverter` / lettori WAV e ricampionatore | resta | Intestazione fissa di 44 byte e campione piu' vicino (parita' con il vero OpenXcom) contro chunk e interpolazione lineare |
| D12 | `TXcomYamlFields` / `IYamlNode.AsX` | resta | Nullo e genitore assente si comportano in modo diverso |
| D13 | YAML scritto a mano / `TYamlEmitterUtils` | resta | L'emettitore scrive altre sequenze di escape: i file cambierebbero |
| nome 1 | `TXcomMemoryVideoDevice` | resta | Non e' un duplicato: dispositivo dei test |
| nome 2 | `TXcomRandom` | resta | Non e' un duplicato: generatore diverso (xorshift64*) |
| nome 3 | gradi e radianti | resta | `Double` contro `Single`/`Extended` |
| nome 4 | distanza sul globo, punto nel poligono | resta | Geometria sferica contro semipiani convessi |
| nome 5 | `TXcomMidiTrack` | resta | Uscita diversa; il caricamento e' gia' quello del Framework |
| nome 6 | `FormatNumber` | resta | Formato diverso |
| nome 7 | `SerializeInt`/`UnserializeInt` | resta | Accesso per offset con controllo del valore |
| nome 8 | `TXcomTileEngine.Distance` | resta | Risultato diverso da `TGeoMath.Sqrt` |
| nome 9 | log degli errori e delle opzioni | resta | File riscritto in modo atomico, mai un'eccezione; il Framework non ha un sink su file |
| nome 10 | `TXcomKeyNames` | resta | Tabella di codici diversa |
| nome 11 | `options.cfg` | resta | YAML contro `.ini` |
| nome 12 | seni del globo | resta | `Double` contro tabelle a virgola fissa di Doom |
| sez. 5 | primitive di SDL_gfx, ombre, compositore, LBM/BDY RLE, scrittura atomica, timer, ... | resta | Nel Framework non c'e' un equivalente |
| sez. 6 | 18 coppie | gia' deleganti | |
| int. 1 | punto nel poligono (Strategy e Globe) | sostituito | |
| int. 2 | `rand()` di MSVC | sostituito | |
| int. 3 | `AreSame` (Save.Target e Geoscape.Globe) | resta | **Non equivalenti** a Win32 con la precisione estesa dell'x87: per `2^-52` e `-2^-106` Save dice uguali e Globe no (contro lo zero coincidono; con `TXcomFloatMode` attivo, a 53 bit, e a Win64 non c'e' differenza). Unirle cambia il globo dove gira in precisione estesa. Test `DelphiDoom.Tests.XcomTour.AreSameEdge` (2) |
| int. 4 | conversione nautica (4 posti) | resta | Tre forme di pi greco diverse (letterale piegato, `XCOM_PI` diviso a runtime, `System.PI`): l'ultimo bit puo' differire; le due uguali (`Geography`, `Craft`) sono due righe in librerie di livello diverso |
| int. 5 | `RNG::percent` | resta | `Generate(0, 99) < x` e' una riga, scritta come nel C++; `TXcomBattleTypes`/`Percent` privati la nominano dove serve: un aiuto comune non toglie codice |
| int. 6 | mono/stereo dei due decoder | resta | Duplicato solo interno: due cicli di 6 righe. Per 1 e 2 canali coincidono; differiscono nel rifiuto (`Mp3Decoder` scarta oltre 2 canali, `SndfileDecoder` tiene i primi due). Nel Framework non c'e' un equivalente e una unit per una funzione costa quanto toglie |
| int. 7 | pi greco | sostituito | |
| int. 8 | `RoundFloat` / `TXcomMath.RoundHalfAway` | resta | Il parametro `Single` di `RoundFloat` e' il passo di arrotondamento del C++ (`float`): con il `Double` di `RoundToInt` servirebbero tre variabili `Single` in piu' per togliere cinque righe |
| int. 9 | elenco dei file di una cartella | resta | Filtri e ordinamenti diversi (`CompareStr` sui `.rul`, `.sav`/`.asav` per estensione esatta) |
| int. 10 | scritture non atomiche (`FontGridGenerator`, `DiskNewBattleStore`) | resta | Non e' un duplicato del Framework; renderle atomiche cambia il comportamento (file di prova rigenerabili; `battle.cfg` ignora l'errore come il C++) |

Con questa tabella le voci trovate dall'audit hanno tutte un esito: non restano sostituzioni verso il Framework da
aprire come issue. Le due differenze di formato dal C++ trovate con D13 (sopra) non sono duplicati e non sono
corrette. I widget sono nella sezione 8, i costi nella sezione 9, la rilettura delle tre librerie nella 10.

## 8. I widget di `XcomUi` contro `IdTech1\Hud` e il Framework (2026-12-24)

La issue chiede `XcomUi` contro `IdTech1\Hud` e i widget gia' presenti nel Framework.

- **`IdTech1\Hud` (e `IdTech4\Gui`) non sono usabili da Xcom**: `docs\Strati.psd1` da' al modulo `Games` un elenco
  `Ammessi` vuoto, quindi puo' usare solo gli strati e se stesso. Una sostituzione richiederebbe prima di portare la
  parte comune nel Framework.
- **Nel Framework non c'e' una libreria di widget disegnati** (finestre, pulsanti, liste, barre). Le cose piu' vicine
  sono la modifica di una riga di testo di `Framework\Base\Console` (`TQ3FieldEditor`, `TConsoleInputLine`) e l'area
  del cursore di sistema di `Framework\Sistema\GameHost` (`TGameHostWinCursorArea`: posizione e misura della finestra,
  non un cursore disegnato).

Le 24 unit di `Games\Xcom\Ui`. Per tutte l'esito e' **resta**: nessuna sostituzione, quindi nessun rischio ne' costo, e
la parita' col vero OpenXcom resta verificabile come oggi.

| Unit | Cosa fa | Candidato piu' vicino | Perche' resta |
|---|---|---|---|
| `Text` | testo con font a glifi, a capo per parole o lettere, allineamento, destra-sinistra | `THudTextLayout.Wrapped` (`IdTech1\Hud`) | modulo vietato; altre regole (ASCII maiuscolo, larghezze per codice, nessuna lingua). Nel Framework non c'e' |
| `TextEdit` | campo di testo: fuoco, cursore che lampeggia, vincoli numerici, limite in pixel, modo senza tastiera | `TQ3FieldEditor`, `TConsoleInputLine` (`Console`, L2); `THudInputText` (Hud) | `TQ3FieldEditor` lavora su un buffer `AnsiChar` di misura fissa con scorrimento, sovrascrittura, appunti e codici tasto di Quake III; `TConsoleInputLine` aggiunge e toglie solo in fondo e vuole interprete e cronologia. Coprirebbero al piu' inserimento e cancellazione (poche righe) cambiando il comportamento |
| `FpsCounter` | fotogrammi al secondo su un timer di 1 s, disegnati con `NumberText` | `THudFpsCounter` (Hud) | modulo vietato; conta in tic con due storie, non sul tempo di un timer. Il tempo passa gia' da `IClock` |
| `Cursor` | freccia disegnata con quattro coppie di linee | `TGameHostWinCursorArea` | non e' un cursore disegnato |
| `NumberText` | cifre 3x5 con bordo | nessuno | |
| `Window`, `Frame`, `Bar` | finestra a comparsa, cornice sfumata, barra a due valori | nessuno | |
| `TextButton`, `ToggleTextButton`, `ImageButton`, `BattlescapeButton` | pulsanti e gruppi | nessuno | |
| `ArrowButton`, `ScrollBar`, `Slider`, `ComboBox`, `ComboBoxLink`, `ScrollableList`, `TextList` | liste e controlli | nessuno | |
| `PaletteShift` | indice di palette = colore + pixel x moltiplicatore + inverso | nessuno | |
| `TextInk`, `WidgetInk` | inchiostro del testo per il disegno a 32 bit | nessuno | |
| `Math` | arrotondamento e `Clamp` | D2 | gia' in tabella |
| `Types` | tipi dei widget | nessuno | |

**Criterio "nessuna modifica al codice, sostituzioni come issue separate"**: non rispettato alla lettera, le
sostituzioni sicure sono state fatte dentro la #259 (su richiesta): `7b3308dd5` (I5), `143ba22da` (I1), `96c77d352`
(I4), `bc1f161eb` (I6), `5815e9d73` (W6), `549412706` (I2), `23a5821e5` (W2), `143547016` (W5 e int. 1), `75da56792`
(W7), `94bf136b8` (rumore di Opl), `eb6a99b67` (int. 7).

## 9. Costo

### Sostituzioni fatte (misura dai commit)

Righe aggiunte e tolte, test di uguaglianza compresi; il tempo non e' stato registrato. **S** fino a circa 250 righe
aggiunte e 10 file, **M** oltre.

| Commit | Voce | File | Righe | Costo |
|---|---|---|---|---|
| `7b3308dd5` | I5 | 6 | +261 -15 | S |
| `143ba22da` | I1 | 9 | +202 -30 | S |
| `96c77d352` | I4 | 6 | +155 -20 | S |
| `bc1f161eb` | I6 | 6 | +207 -21 | S |
| `5815e9d73` | W6 | 6 | +130 -16 | S |
| `549412706` | I2 | 3 | +171 -16 | S |
| `23a5821e5` | W2 | 8 | +100 -15 | S |
| `143547016` | W5, int. 1, int. 2 | 19 | +443 -109 | M |
| `75da56792` | W7 | 5 | +606 -162 | M |
| `94bf136b8` | W5 (Opl) | 7 | +124 -18 | S |
| `eb6a99b67` | int. 7 | 2 | +15 -13 | S |

### Voci che restano (stima, se si volesse farle comunque)

**S** una o poche righe in una unit e il suo test (circa 1h30); **M** piu' unit, o un adattatore o un'aggiunta al
Framework con test di parita' (circa 3h); **L** codice nuovo nel Framework o molte unit, con golden e confronti con
OpenXcom da rifare (1 giorno o piu'). Sono stime fatte a lettura, non misure.

| Voce | Costo | Perche' |
|---|---|---|
| I3 | M | nucleo a passi precalcolati nel Framework e misura di `Zoom` |
| I6 `FrameCount` | S | una riga in `PckDecoder` |
| I7 | S | un parametro in piu' nel costruttore e nei punti che creano il catalogo |
| W1 | M | solo il ramo a palette identiche, con i casi di ritaglio da provare |
| W3 | M | tre copie con formato e conteggio diversi, adattatore a 3 byte e gamma |
| W4 | M | il decodificatore dovrebbe saper dare gli indici |
| D1 | L | serve nel Framework un ingrandimento a passo esatto con ritaglio e trasparenza |
| D2 | S | una funzione con la semantica di `std` in uno strato basso |
| D3 | M | due formule di miscela da aggiungere e confrontare su tutti i valori |
| D4 | M | arrotondamento e rapporto dei pixel come parametri di `TGameHostPictureLayout` |
| D5 | S | nulla da scrivere: il candidato giusto e' quello di I1, gia' fatto |
| D6 | M | lettore e scrittore VLQ su buffer nel Framework |
| D7 | M | una funzione "accetta" con l'ordine di SDL_mixer |
| D8 | L | `TXcomStringMap` e `TXcomIntStringMap` sono nominate in 33 file |
| D9 | L | priorita' delle radici, unione dei percorsi e disco iniettato da aggiungere a `TFolderFiles` |
| D10 | M | adattatore per eccezioni, cartelle, file vuoti ed elenco |
| D11 | L | scrittore RIFF e ricampionatore al campione piu' vicino che il Framework non ha |
| D12 | M | la semantica del nullo starebbe in un adattatore grande quanto la classe (9 file la nominano) |
| D13 | M | modo di escape nell'emettitore e confronto byte per byte di `options.cfg` |
| nome 1 | M | un dispositivo in memoria in `GameHost` |
| nome 2 | M | spostare il generatore nel Framework senza cambiare la sequenza dei salvataggi |
| nome 3 | S | due funzioni di una riga; usare `TGeoMath` cambierebbe l'ultimo bit |
| nome 4 | L | geometria sferica che il Framework non ha |
| nome 5 | L | il sequencer dovrebbe produrre eventi in campioni |
| nome 6 | M | separatore e tipo come parametri |
| nome 7 | M | accesso per offset con controllo in `Bytes` |
| nome 8 | S | una riga; usare `TGeoMath.Sqrt` cambierebbe il risultato |
| nome 9 | M | un sink su file atomico in `Logging` |
| nome 10 | M | una seconda tabella di codici in `Input` |
| nome 11 | L | cambierebbe il formato di `options.cfg` |
| nome 12 | L | le tabelle di Doom non hanno la precisione del globo |
| sez. 5 | L | codice da portare nel Framework, non da sostituire |
| int. 3 | M | scegliere una precisione e rifare i confronti del globo |
| int. 4 | M | provare l'ultimo bit delle tre forme a Win32 e Win64 |
| int. 5 | S | un metodo e circa 15 chiamate |
| int. 6 | S | una funzione per due cicli |
| int. 8 | S | tre variabili e una chiamata |
| int. 9 | S | filtro e ordinamento come parametri |
| int. 10 | S | due chiamate, ma il comportamento cambia |
| sez. 8 `Text` | L | non c'e' un testo a glifi nel Framework: andrebbe estratto da Xcom o da Hud |
| sez. 8 `TextEdit` | M | un buffer di riga comune in `Console`, con il comportamento di Xcom |
| sez. 8 `FpsCounter` | M | un contatore a tempo nel Framework |
| sez. 8 `Cursor`, `NumberText`, finestre, pulsanti, liste, `PaletteShift`, inchiostri | L | servirebbe una libreria di widget nel Framework, che non esiste |
| sez. 8 `Math`, `Types` | S | `Math` e' D2; `Types` non ha nulla da sostituire |

## 10. Rilettura di `Debriefing`, `Ufopaedia` e `BattleStates`

Le 82 unit (18 + 27 + 37, circa 16 900 righe) sono state rilette una per una, da `interface` in poi, saltando righe
vuote, commenti `///` e i `begin`/`end` isolati. **Duplicati di Framework non ancora elencati: nessuno.**

| Libreria | Cosa e' stato guardato | Esito verso il Framework |
|---|---|---|
| `Debriefing` | punteggio, promozioni, recupero di oggetti e alieni, riarmo delle navi, rimozione delle strutture distrutte (riempimento con `TStack`), medaglie, schermate | nessuno: RTL (`Math`, `Generics`) e unit Xcom |
| `Ufopaedia` | catalogo, navigatore, schermate degli articoli, testi di percentuali, segni e potenza | nessuno: conversioni di una riga; `Clamp` e `FormatNumber` sono D2 e nome 6 |
| `BattleStates` | schermata della battaglia, mappa e minimappa (scorrimento col trascinamento e ai bordi), inventario, menu delle azioni, medikit, scanner, grafica, sessione, lanciatori, audio, finestre di messaggio | nessuno: gli unici riferimenti al Framework sono 3 a `DelphiDoom.Clock.Intf`; `TXcomBattleMixerAudio` passa da `IXcomChannelMixer`; nel Framework non c'e' un rilevatore di trascinamento ne' la traduzione di un indirizzo col `.map` (`TXcomMissionLauncher.Describe`) |

Nella rilettura sono usciti questi **duplicati interni a Xcom**, non elencati nella sezione 7 (esiti del quinto passo):

| Voce | Duplicato | Dove | Esito | Motivo se resta |
|---|---|---|---|---|
| int. 11 | `OverlapItems`, stessa logica riga per riga | `TXcomInventoryState` e `TXcomInventoryRules` (`Battle`, pubblica) | sostituito | |
| int. 12 | colore di un elemento dell'interfaccia (`InterfaceColor`, `ErrorElementColor`), stesso corpo con un nome di interfaccia diverso | `DebriefingState`, `FollowUp`, `ManageAlienContainmentState` | sostituito: `TXcomInterfaceColors.ColorOf` (`Debriefing`) | |
| int. 13 | unita' del giocatore sulle caselle di uscita | `TXcomStageLauncher.UnitsInExit`, `TXcomAbortMissionState.CountUnits` (che conta anche l'ingresso e il resto) | sostituito: `TXcomPlayerAreas.Count` (`Battle`) | |
| int. 14 | disegno delle caselle di una struttura da `BASEBITS.PCK` (parziale) | `ArticleStateBaseFacility`, `Basescape.BaseView` | resta | Non equivalenti: l'articolo disegna **una** struttura finita con uno scostamento, figura e interno nello stesso giro; `BaseView` disegna tutta la griglia a passate (terreno, figure con lo scostamento dei lavori in corso, corridoi, interni, navi, giorni). In comune ci sono quattro righe (`GetFrame`, `X`, `Y`, `Blit`), scritte cosi' anche altrove |
