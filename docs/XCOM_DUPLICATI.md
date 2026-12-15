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
| Identiche: una delega pura da' gli stessi byte | 7 (5 lette, 2 da verificare) |
| Identiche con un adattatore (formato dei dati, una funzione da aggiungere) | 7 |
| Simili ma diverse (la delega cambierebbe il risultato) | 13 |
| Solo il nome in comune | 12 |
| Gia' deleganti (non duplicati) | 18 |
| Duplicati interni a Xcom (non rispetto al Framework) | 10 |

Nessun hash (FNV, CRC, SHA-1) fuori dai test: l'FNV-1a compare solo negli strumenti di prova.

## 1. Identiche (delega pura)

| # | Xcom | Framework (strato) | Cosa fanno, differenze | Verificato | Rischio, oracolo |
|---|---|---|---|---|---|
| I1 | `TXcomSdl.FindColor`, `Games\Xcom\Surface\DelphiDoom.XcomSurface.Sdl.pas:66` (usata da `BlitKeyed` per `SDL_Map1to1`, `TXcomGfx.MapColor`, tabella 3-3-2 di `DrawString`) | `TNearestColor.Find`, `Framework\Palette\DelphiDoom.Palette.NearestColor.pas:40` (L1) | `SDL_FindColor` / `V_FindAproxColorIndex`: distanza euclidea al quadrato, vince il primo indice con distanza strettamente minore, uscita a distanza 0. Xcom tiene la distanza in `Int64` e parte da `High(Cardinal)`, il Framework in `Cardinal` da `$FFFFFFFF`: il massimo e' 3*255^2 = 195075, nessun troncamento. `TXcomColor` e' `packed record Red, Green, Blue, Alpha`: letto come `Cardinal` il rosso e' il byte basso, come vuole `TNearestColor` (l'alfa, byte alto, e' ignorato). Palette vuota: 0 in entrambi. `TXcomPalette.Colors` e' un array fisso di 256 voci, `Count` <= 256 | letto | quasi nullo. Oracolo: `surface.golden.txt` (Map1to1 tra palette diverse), `gfx.golden.txt`, piu' un test di uguaglianza sui byte. **Sostituita** |
| I2 | ricerca del colore in `TXcomTransparencyTable.Build`, `Games\Xcom\Battlescape\DelphiDoom.XcomBattlescape.TransparencyTable.pas:107` | `TNearestColor.Find(palette, colore, 1, 255)` (L1) | Ricerca da 1 a 255, distanza al quadrato, vince il minore stretto. Xcom parte da `MaxInt` senza uscita a 0 (l'uscita non cambia il risultato: nulla e' sotto 0). Il salto per opacita' 0 o colore 0 resta al chiamante | letto | basso: la tabella e' costruita una volta per palette (fuori dal percorso per pixel). Oracolo: `XcomBattle`/`XcomTour`, `Compare-XcomBattle.ps1`. Serve `..\Framework\Palette` nei progetti di Battlescape |
| I3 | `TXcomScreen.Zoom`, `Games\Xcom\Engine\DelphiDoom.XcomEngine.Screen.pas:183` (e il gemello `TXcomTrueColorComposer.SourceIndexes`, `DelphiDoom.XcomEngine.TrueColorComposer.pas:206`) | `TVideoStretch.StretchRow8`, `Framework\Video\DelphiDoom.Video.Stretch.pas:59` (L2) | `Zoom::_zoomSurfaceY` con contatore d'errore: la colonna sorgente della colonna x e' `floor(x * S / D)`, come `AWidth * (i - AStart) div (AStop - AStart + 1)` di `StretchRow8` (il suo limite non scatta). La riga sorgente si calcola uguale. **Non** uguali: `TVideoStretch.ScaleNearest8` e `TVideoRectCopy.StretchRows8` (passo 16.16 troncato: 320 -> 960, x = 3 da' 0 invece di 1) | `Zoom` letto, `SourceIndexes` da verificare | basso, ma `Zoom` e' per fotogramma: un ciclo con una chiamata per riga invece di un indice precalcolato va misurato. Oracolo: `XcomEngine`, `Compare-XcomScreens.ps1` a scala non intera |
| I4 | `TXcomSurfaceEnlarger.Overlay`, `Games\Xcom\Surface\DelphiDoom.XcomSurface.Enlarger.pas:122` | `TVideoScreenOps.CopyTransparent8`, `Framework\Video\DelphiDoom.Video.ScreenOps.pas:50` (L2) | Copia i byte diversi da 0 tra due buffer della stessa misura, saltando quattro zeri alla volta (solo velocita'). Il controllo della misura resta a Xcom | letto | quasi nullo; costo: `..\Framework\Video` (con `DelphiDoom.Video.inc` e `Video.Stretch`) nei progetti di `XcomSurface` e `XcomBattle` che oggi non l'hanno. Oracolo: `TTestXcomSurfaceEnlarger` |
| I5 | somma finale di `TXcomAdlibTrack.Render`, `Games\Xcom\Audio\DelphiDoom.XcomAudio.AdlibTrack.pas:103` | `TPcmSaturation.AddSaturated`, `Framework\AudioMix\DelphiDoom.AudioMix.Saturation.pas:40` (L2) | `Dest := Clamp(Dest + Src)` a 16 bit con segno, -32768..32767, campione per campione | letto | quasi nullo, nessun percorso nuovo nei progetti (`Audio` usa gia' `AudioMix`). Oracolo: `XcomEngine` (`MixerParity`, test sull'Adlib) e un test di uguaglianza sui byte. **Sostituita** |
| I6 | letture little endian scritte a mano: `TXcomCatArchive.ReadCardinal` (`Games\Xcom\Formats\DelphiDoom.Xcom.CatArchive.pas:63`), `TXcomPckDecoder.FrameCount` (`PckDecoder.pas:49`), `TXcomWordTableReader.Read` (`WordTableReader.pas:33`) | `TByteReader.ReadCardinal`/`ReadWord`, `Framework\Bytes\DelphiDoom.Bytes.Reader.pas:126-144` (L0) | Stessa espressione. Il Framework controlla i limiti (`Need`) e Xcom no, ma i chiamanti garantiscono i byte (lunghezze controllate prima): il controllo in piu' non scatta mai | da verificare | basso. Oracolo: `xcom_golden.txt` (300 file casuali per 12 formati, compresi i troncati) |
| I7 | `TXcomDiskSaveCatalog.DeleteSave`/`SaveExists`, `Games\Xcom\Engine\DelphiDoom.XcomEngine.DiskSaveCatalog.pas:74,79` | `TFileStore.Delete`/`Exists`, `Framework\Platform\DelphiDoom.Platform.FileStore.pas:108` (L0) | `DeleteFile`/`FileExists` con lo stesso risultato booleano | da verificare | basso, guadagno minimo (una riga ciascuna) |

## 2. Identiche con un adattatore

| # | Xcom | Framework (strato) | Differenza da colmare | Verificato |
|---|---|---|---|---|
| W1 | ciclo di copia di `TXcomSdl.BlitKeyed`, `Sdl.pas:206` (ritaglio `ClipBlit` a `:136`) | `TVideoRectCopy.CopyRowsTransparent8`, `Framework\Video\DelphiDoom.Video.RectCopy.pas:513` (L2) | Uguale solo dopo il ritaglio e solo se le palette sono identiche; il ritaglio di `SDL_UpperBlit` (destinazione `SmallInt`, rettangolo nil = tutto) e la rimappatura `Map1to1` sono di SDL e restano | da verificare |
| W2 | `TXcomGlowLayer.AddSaturated`, `Games\Xcom\Battlescape\DelphiDoom.XcomBattlescape.GlowLayer.pas:146` | `$FF000000 or TImagingColorMath.Add`, `Framework\Imaging\DelphiDoom.Imaging.ColorMath.pas:48` (L1) | Il Framework satura i tre byte bassi e azzera l'alfa: serve l'`or` dell'alfa. `TPixelBatch.AddSaturated` (GameMath) **non** va: satura anche l'alfa | da verificare |
| W3 | palette -> `$FFRRGGBB` in tre copie: `TrueColorComposer.pas:1088`, `TXcomScreen.Snapshot` (`Screen.pas:446`), `TXcomBlendOverlay.SetPalette` (`Games\Xcom\Surface\DelphiDoom.XcomSurface.BlendOverlay.pas:137`) | `TScreenPalette.Convert(rgb, gamma, dest, $FF000000)`, `Framework\Palette\DelphiDoom.Palette.ScreenPalette.pas:49` (L1) | Il Framework vuole terne RGB impacchettate e una tabella di gamma (identita'); `TXcomPalette.ToRgbBytes` copia solo `Count` colori, il compositore legge sempre 256 voci, `BlendOverlay` ne scrive `Min(255, High)`: l'adattatore deve dare 256 terne | da verificare |
| W4 | `TXcomTerminalFont.Create` (BMP a 1 bit incorporato), `Games\Xcom\Engine\DelphiDoom.XcomEngine.TerminalFont.pas:48` | `TTextureBmpDecoder.Decode`, `Framework\Texture\DelphiDoom.Texture.Decoder.Bmp.pas:147` (L1) | Stessi indici per quel dato (288x48, 1 bit, righe dal basso); Xcom legge l'intestazione a 16 bit e ignora la palette del file (colori fissi); il Framework da' un `TTextureImage` da copiare in una `TXcomSurface` | da verificare |
| W5 | `TXcomLegacyRandom.Next` (`rand()` di MSVC), `Games\Xcom\Battle\DelphiDoom.XcomBattle.LegacyRandom.pas:43` | `TOplMsvcrtNoise`, `Framework\Opl\DelphiDoom.Opl.Noise.pas:44` (L1) | Stesso generatore (`* 214013 + 2531011`, 32 bit che avvolgono, `shr 16 and $7FFF`), ma il Framework da' solo il bit basso e non ha `Seed`: servirebbe un `Next: Integer` (o una classe del generatore in uno strato basso, usata da Opl e da Xcom) | da verificare |
| W6 | taglio a 16 bit in `DigitalTrack.pas:127`, `TrackerTrack.pas:149`, `MidiTrack.pas:210` (`Games\Xcom\Audio`) | `TPcmSaturation.Clamp`, `Saturation.pas:30` (L2) | Il taglio e' identico; il guadagno `Trunc(campione * volume)` in `Single` prima della somma non ha un equivalente nel Framework | da verificare |
| W7 | cursore big endian `TLbmCursor` di `TXcomLbmReader`, `Games\Xcom\Formats\DelphiDoom.Xcom.LbmReader.pas:56` | `TByteReader.ReadWordBE`/`ReadCardinalBE` con `RaiseOverrun` ridefinito, `Reader.pas:151` (L0) | Valori uguali; su un file troncato Xcom avanza byte per byte prima di fallire, il Framework no: cambia solo la posizione nel messaggio di `EXcomDataException` | da verificare |

## 3. Simili ma diverse (una delega cambierebbe il risultato)

| # | Xcom | Framework | Differenza |
|---|---|---|---|
| D1 | `TXcomSurfaceEnlarger.BlitEnlarged` (`Enlarger.pas:79`) | `TVideoRectCopy.StretchRowsTransparent8`, `ExpandRows8` (`RectCopy.pas:481`, `:106`) | Il Framework ha il passo 16.16 (deriva se la scala non e' potenza di 2), vuole un rettangolo gia' ritagliato; `ExpandRows8` e' opaco e solo per 2/4/6/8/12 |
| D2 | `TXcomMath.Clamp` (`Games\Xcom\Ui\DelphiDoom.XcomUi.Math.pas:45`, `std::min(std::max)`: con Min > Max da' Max) | `TIdMath.ClampInt` (`Framework\IdLib\Math\DelphiDoom.IdLib.Math.Math.pas:921`), `Clamp` privata di `TImagingThumbnailBuilder` | Con Min > Max il Framework da' Min; ordine degli argomenti diverso. La RTL `EnsureRange` ha l'ordine di Xcom |
| D3 | `TXcomTrueColorComposer.Mix` (alfa 0..255, /255 arrotondato), `TXcomBlendOverlay.Mix` (0..256, `shr 8`) | `TImagingColorMath.Average` (`ColorMath.pas:93`, fattore 16.16) | Formule diverse |
| D4 | bande nere di `TXcomScreen.ResetDisplay` (`Screen.pas:388`: `Floor`, rapporto 1.2, pixel dispari a destra/in basso) | `TGameHostPictureLayout.PictureRect` (`Framework\GameHost\DelphiDoom.GameHost.PictureLayout.pas:42`, `MulDiv` arrotonda, nessun rapporto dei pixel) | Arrotondamento e rapporto |
| D5 | `TXcomSdl.FindColor` | `TColorMatcher.BestColor` (`Framework\Palette\DelphiDoom.Palette.ColorMatcher.pas:31`) | Parte da `2*|c|^2` (regola "ultimo ripiego 0"): puo' dare 0 dove SDL trova un colore. Da **non** usare: il giusto e' `TNearestColor` (I1) |
| D6 | VLQ e ordine dei byte di `TXcomGmConverter` (`Games\Xcom\Audio\DelphiDoom.XcomAudio.GmConverter.pas:163`, lettura `:227`) | `TXmiMidiWriter.WriteNumber` (`Framework\Xmi\DelphiDoom.Xmi.Writer.Midi.pas:72`), `TMidiReader.ReadVariableLength` (`Framework\M2m\DelphiDoom.M2m.MidiReader.pas:159`) | Xcom maschera a 28 bit e scrive su `TList<Byte>`; il Framework su `TStream`, senza limite di gruppi, con eccezione invece di `False` |
| D7 | riconoscimento del formato (`XcomAudio.SndfileDecoder.pas:58`, `Mp3Decoder.pas:45`) | formula ID3 in `Framework\Sound\DelphiDoom.Sound.Engine.pas:96`, `TMp3FrameLocator.TryGetFrameSize` | Xcom segue l'ordine di SDL_mixer; il Framework non espone un "accetta" ed e' piu' severo sui frame MP3 |
| D8 | mappe ordinate `TXcomStringMap<V>` (`Games\Xcom\Mod\DelphiDoom.XcomMod.Types.pas:84`), `TXcomIntStringMap` | `TIdBinSearch<T>.GreaterEqual`, `TIdStrings.Cmp` (`Framework\IdLib`) | API (array aperto e `IComparer`), `Cmp` su `AnsiString` che si ferma a #0 e da' solo il segno |
| D9 | `TXcomFileMap` (`Games\Xcom\Engine\DelphiDoom.XcomEngine.FileMap.pas:56`) | `TFolderFiles.Find` (`Framework\Platform\DelphiDoom.Platform.FolderFiles.pas:55`) | Ordine delle radici opposto (Xcom prova l'ultima aggiunta per prima), unione dei percorsi (`TPath.Combine` contro concatenazione), accesso al disco iniettato in Xcom, `Folders()` solo in Xcom |
| D10 | `TXcomDiskFileSystem` (`DiskFileSystem.pas:68-101`) | `TFileStore` (`Platform`), `TGameDisk.ListFiles` (`Framework\Wad\DelphiDoom.Wad.Fs.Disk.pas:45`) | File mancante: eccezione propria contro errore di flusso; `Write` del Framework non crea le cartelle e da' `False` per 0 byte; l'elenco del Framework non toglie l'estensione, non ordina, confronta per suffisso |
| D11 | `TXcomSoundConverter` (`Games\Xcom\Engine\DelphiDoom.XcomEngine.SoundConverter.pas`) | `TAudioWaveHeader`, `Sound.Format.Wav`, `TPcmFixedPointResampler` | Xcom scrive un'intestazione RIFF fissa di 44 byte (nel Framework nessuno scrive RIFF), legge a offset fissi, ricampiona 8000 -> 11025 col campione piu' vicino; il Framework segue i chunk e interpola linearmente |
| D12 | `TXcomYamlFields` (`Games\Xcom\Engine\DelphiDoom.XcomEngine.YamlFields.pas:35-77`) | `IYamlNode.Find(...).AsX(default)` (`Framework\Yaml\DelphiDoom.Yaml.Node.pas`) | Su un valore nullo Xcom da' il predefinito e `AsString` da' `'null'`; un genitore assente in Xcom da' nil, nel Framework `Find` su un nodo "zombie" solleva |
| D13 | YAML scritto a mano: `TXcomOptions.YamlScalar` (`Options.pas:632`), `TXcomFontSettingsWriter.Quoted`, `TXcomFileOptionsStore.ValueOfBlock` | `TYamlEmitterUtils.WriteDoubleQuotedString`/`WriteSingleQuotedString` (`Framework\Yaml\DelphiDoom.Yaml.EmitterUtils.pas:268-358`) | Xcom esegue solo `\` e `"`, lascia i caratteri di controllo grezzi; l'emettitore li scrive come sequenze. **Difetto probabile in Xcom**: `ValueOfBlock` toglie prima `\"` e poi `\\`, quindi `\\"` torna sbagliato (da provare con un test prima di correggere) |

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
| `TXcomErrorLog`, `TXcomOptionsAuditLog` | `ILog`/`ILogSink` (`Framework\Logging`) | File riscritto in modo atomico, mai un'eccezione; il Framework non ha un sink su file (il ponte inverso esiste gia': `TXcomHostLog`) |
| `TXcomKeyNames` (codici SDL 1.2, minuscole) | `TInputKeyNames.NameOf` (codici `KEY_` di Doom) | Tabelle diverse |
| `TXcomFileOptionsStore`, `TXcomOptionTable` (`options.cfg` YAML) | `Framework\Configuration` (`.ini`) | Formato diverso |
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
di `GM.CAT` in SMF; i lettori YAML di liste e vettori di `TXcomNodeReader` (`Framework\Yaml` non ne ha).

## 6. Gia' deleganti (non duplicati)

`TXcomPckDecoder`/`SpkDecoder`/`BdyDecoder` su `TByteStreamReader`; `IXcomCatArchive = ICatArchive` e
`TXcomCatEntry = TCatEntry` (`Framework\Bytes`); `TXcomFolderFiles` su `IFolderFiles`; `TXcomPngEncoder` su
`IPngIndexedEncoder`; `TXcomFontGridGenerator` su `TPngPaletteEncoder`; `TXcomPngSurfaceLoader`, `GameRules`,
`ModResources` su `TPngClient`; `TXcomFlcDecoder` su `TFlicFrameDecoder`; `TXcomTicks`, `TXcomTimer`,
`TXcomHoldRepeater`, `TXcomListArrowTimers` su `IClock`; `TXcomImageExporter` su `IFileStore`; `TYamlFields.Field` e
le conversioni di testo su `YamlStringToText`/`YamlTextToString`; base64 di `SavedBattleGame` e `SerializeDouble` su
`TYamlConvert`; i lettori scalari di `TXcomNodeReader` su `IYamlNode.As*`; `TXcomResampler` su
`TPcmFramePositionResampler`; i 16 canali di `TXcomMixer` su `TPcmStereoChannelVoice`, `TPcmSaturation` e
`TPcmLevelMeter`; il sintetizzatore (`TPcmMidiSynth`); `TXcomMidiTrack` su `TMidiSequenceLoader`; i brani Adlib,
tracker, Sndfile e Mp3 su `Framework\Opl`, `Mikmod`, `Sound`, `Mp3`; `TXcomCatSongs` su `ICatArchive`.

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
  suite `XcomSurface` 190 -> 196 a Win32 e Win64; `TXcomBlitClip` spostato in `XcomSurface.Types`; `..\Framework\Palette`
  nel percorso di `DelphiDoom.Tests.XcomSurface` e `DelphiDoom.Tests.XcomBattle`.

## Issue da aprire (una per libreria)

| Libreria | Contenuto proposto |
|---|---|
| `XcomBattlescape` | I2 (tabella di trasparenza su `TNearestColor`), W2 (bagliore su `TImagingColorMath.Add`) |
| `XcomSurface` | I4 (`Overlay` su `CopyTransparent8`), W1 (ciclo di `BlitKeyed`, solo se resta leggibile), W3 per `BlendOverlay` |
| `XcomEngine` | I3 (`Zoom` e `SourceIndexes` su `StretchRow8`, con misura), W3 (palette a 32 bit), W4 (font del terminale), I7; D13 (probabile difetto di `ValueOfBlock`) |
| `XcomFormats` | I6 (letture LE su `TByteReader`), W7 (cursore LBM) |
| `XcomAudio` | W6 (taglio dei tre brani su `TPcmSaturation.Clamp`), mono/stereo dei due decoder |
| `XcomBattle`, `XcomGeoscape` | W5 (`rand()` di MSVC in un solo posto), duplicati interni della sezione 7 |
