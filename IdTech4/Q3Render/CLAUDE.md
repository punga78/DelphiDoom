# IdTech4\Q3Render — note per Claude

Issue #254 (Quake III: dalle librerie a un eseguibile), fase 5, **R0: il renderer senza OpenGL** (ondata 12a, 2026-11-18). Descrizione, mappa C -> Pascal, differenze volute e difetti conservati: [README.md](README.md); censimento del renderer e fasi R0/R1/R2: `docs\Q3RENDER_CENSIMENTO.md`; numeri sui `.qvm` di OpenArena: `docs\QUAKE3_CENSIMENTO.md` par. 9. L'unico chiamante e' `Quake3Server -cgame` (`IdTech4\Quake3`: l'adattatore R1 sopra il registratore, i frame con `IQ3RenderFrames`, le chiamate GL contate da `Frame.GlCallCounter` = `IQ3GlCallCounter`); il renderer registratore di `IdTech4\Q3Host` non e' toccato. Perche' su OpenArena tante shader sono difettose (immagini che non esistono, non un limite del port): `docs\QUAKE3_CENSIMENTO.md` par. 14.

## Unit (una classe per unit, `DelphiDoom.Q3Render.*`)

`Types` (`TQ3RenderImage` RGBA, `TQ3RenderVec3`, `EQ3RenderException`), `Intf` (`IQ3RenderFiles`, `IQ3ImageLoader`, `IQ3ImageCatalog`, `IQ3ShaderRegistry`, `IQ3RenderWorld`, `IQ3WorldLoader`, `IQ3ModelRegistry`, `IQ3RenderSystem`), `Files.GameFs`, `Image.TgaReader`, `Image.JpegReader`, `Image.Loader`, `Image.Catalog`, `Shader.Registry`, `Model.Registry`, `World.Data`, `World.Loader`, `System`, `Host.Adapter` (`TQ3HostRendererAdapter`: implementa `IQ3HostRenderer`), `Factory` (`TQ3RenderFactory`, composition root).

**Riuso, non duplicato**: parser delle shader e `FinishShader` (`IdTech4\Decl`, `TDeclFactory.CreateQuake3ShaderManager...`), caricatori del BSP (`IdTech4\MapFile`, `TBspFactory`), lettore md3 e `R_LerpTag` (`Framework\Formati\Models`: `TStaticModelFactory.CreateMd3Reader`, `TQ3PlayerFactory.CreateTagLerper`), decodifica JPEG (`Framework\Formati\Jpeg`, `TJpegDecoder.Decode` con `FastInverseDct` e `RgbOrder`), file system (`Framework\Formati\Wad`), registratore di `Q3Host` come renderer interno dell'adattatore. Nuovo: lettura TGA come `LoadTGA` di Quake III (il `TTgaIdReader` di `Framework\Formati\Texture` e' quello di Doom 3, che capovolge col bit di origine: non lo stesso), `R_LoadImage` e la ricerca di ioquake3, tabelle per nome, composizione del mondo.

## Come si rifanno i dati (`Tools\Verifica\254`, gcc di `Reference\_dati\_strumenti\w64devkit`, 32 bit con x87)

```
powershell Tools\Verifica\254\Make-Q3Tga.ps1                 # i TGA di Tests\Data\Q3Render\tga (deterministico)
powershell Tools\Verifica\254\Make-Image-Golden.ps1          # Tests\Data\Q3Render\image.golden.txt (build-image.sh + imagegen.c)
$env:DELPHIDOOM_Q3RENDER_REACH_OUT='<file>'; <exe dei test>  # riscrive reach.golden.txt (e <file>.details con i nomi)
$env:DELPHIDOOM_Q3RENDER_DUMP='<cartella>'; <exe dei test>   # i pixel dei JPEG che differiscono, da confrontare con IMAGEGEN_DUMP del C
```

- `imagegen.c` taglia `LoadTGA` e `LoadJPG` da `tr_image.c` per funzione (awk) e collega il `jpeg-6` vero di Quake III con un `tr_local.h` finto (la `ri`); `build-image.sh` lo copia in una cartella di lavoro (i file di jpeg includono `../renderer/tr_local.h`). Un JPEG in **scala di grigi** manda il C in un ciclo (il buffer e' da 1 byte per pixel, l'alfa lo scrive a 4): fuori dal corpus. Un TGA troncato legge oltre il buffer: fuori (`t2_trunc.tga`).
- **Il C non e' stabile sull'IDCT float**: `-O0` (variabili in memoria), `-O1/-O2` e Delphi (Extended a Win32, Double a Win64) danno risultati diversi di 1-2 livelli su pochi pixel di `bloodscreenmult.jpg`. Il golden e' di `-O0`; la tolleranza e' nel test (`SameWithinFloatDct`).
- **Dati di OpenArena**: il golden delle immagini e' dei file di `baseoa\pak0.pk3`; i pak successivi ne sostituiscono alcuni (il file system li prende per ultimi): il test legge `pak0.pk3` con `System.Zip`, non il file system.

## Trappole viste

- `numImageAnimations` di uno stage di una shader resta 0 per una `map` semplice (solo `animMap` lo imposta): i nomi delle immagini sono `ImageNames[0..max(n,1)-1]`. Un primo giro caricava zero immagini per ogni shader.
- Le immagini che il renderer fa da se' hanno nome `$whiteimage`, `$lightmap` e `*white`, `*default` ...: non sono file.
- OpenArena scrive `clampmap menu/art/skill1` (senza estensione) e `gfx/2d/crosshair00` e' chiesto senza estensione: il `R_LoadImage` di 1.32 non li troverebbe, quello di ioquake3 si' (opzione `AExtensionSearch`).
- Il visibility lump del BSP di prova ha righe senza il bit del proprio cluster: un punto non vede se' stesso (e' coerente col C): i test pongono le righe a mano.
- Win64: `Assert.AreEqual(n, Length(x))` non compila (`AreEqual<Integer>`); la libreria non ha altro che sia diverso a 64 bit.

## R1 (ondata 13, 2026-11-19, tag `ondata13-254-1`..`-4`): lista di disegno e backend sul registratore

Cosa e' fatto e cosa no, per funzione C: README, sezione "R1". **Unit nuove** (`DelphiDoom.Q3Render.*`): `Scene.Types` (record, costanti, `TQ3RenderSettings` con i default delle cvar), `Scene.Reader`, `Scene.Buffers`, `Scene.FrontEnd` (`TQ3FrontEnd`: il fronte, con `OnDrawSurfs` = `R_AddDrawSurfCmd`), `View.Setup`, `View.Culler`, `Draw.Sorter`, `Draw.List`, `World.Surfaces`, `Shader.Table` (`IQ3ShaderTable`: R_FindShader per nome e indice di lightmap, ordine per `sort`), `Frame.Commands`, `Frame.Renderer` (`TQ3Renderer`: fronte + comandi + backend + frame del registratore), `Backend.Gl` (`IQ3GlSink`, `TQ3GlRecordingSink`), `Backend.State` (`GL_State` & c.), `Backend.Executor` (`TQ3Backend`). Cambiati: `IQ3RenderWorld` (tabella `msurface_t`, griglie, fog, numero di lightmap), `IQ3ModelRegistry.BrushIndex`, l'adattatore (`AttachRenderer`, `BeginFrame`, `EndFrame`, `HostShaderEntry`), `TQ3RenderFactory.CreateRenderingHostRenderer`. Il progetto di test cerca anche `Framework\Sistema\OpenGlBinding\Recorder` (riga nel `.dproj`).

**Come si rifanno i dati (R1)**

```
# front.golden.txt (il C vero: tr_main.c e tr_world.c di Quake III + q_math.c, gcc 32 bit SSE)
# serve maps/oa_dm1.bsp estratto da Reference\openarena\...\baseoa\pak1-maps.pk3 (percorso con "/" o cygpath -m)
sh Tools/Verifica/254/build-front.sh <cartella di lavoro> <oa_dm1.bsp> <Tests/Data/Q3Render/front.views.txt, assoluto> > front.golden.txt
$env:DELPHIDOOM_Q3RENDER_FRONT_OUT='<file>';   <exe dei test>   # scrive la versione Delphi (confronto riga per riga)
$env:DELPHIDOOM_Q3RENDER_BACKEND_OUT='<file>'; <exe dei test>   # scrive il flusso intero e <file>.golden (= backend.golden.txt)
$env:DELPHIDOOM_Q3RENDER_RENDER_OUT='<file>';  <exe dei test>   # scrive reach.render.golden.txt
```

**Trappole viste in R1**: (1) **`M_PI` e' un `double` col math.h di mingw** (che ridefinisce la macro dopo `q_shared.h`) e un `float` in MSVC: senza `-D__STRICT_ANSI__` il frustum e la proiezione del "C vero" cambiano di un bit (`2 * zNear / height` dava `3faaaaac` invece di `3faaaaab`) e il confronto con Delphi non torna; il porting segue MSVC (float). (2) `sin`, `cos`, `tan` e `sqrt` del C lavorano in `double` e il risultato torna in `float`: in Pascal passano da una variabile `Double` (`TQ3ViewSetup.RoundedSin` & c.), altrimenti l'x87 arrotonda una volta sola. Ogni somma di prodotti passa da variabili `Single` (come `TQ3Math`). (3) `build-front.sh` va chiamato con percorsi assoluti (fa `cd` nella cartella di lavoro). (4) La shell del sandbox rifiuta i comandi con "Source" e "MapFile" nel percorso e i here-document: per quelle cartelle usare gli strumenti `Read`/`Edit`. (5) `Assert.AreEqual(n, Length(x))` non compila a 64 bit: `AreEqual<Integer>`. (6) `SetLength(a, n)` tiene i valori vecchi di un array che cresce: azzerare prima nei test. (7) Un `TQ3Orientation` e un `TQ3ViewParms` esistono anche in `IdTech4\Decl` (`Q3Shader.Calc.Types`): i tipi del fronte si chiamano `TQ3ViewOrientation` e `TQ3FrontViewParms`.

## R1b (ondata 14, 2026-11-19, tag `ondata14-254r-1`..`-7`): superfici, cielo e passi, con il C vero

Mappa C -> Delphi, parita' e differenze: README, sezione "R1b"; censimento: `docs\Q3RENDER_CENSIMENTO.md` par. 4b. **Unit nuove**: `Backend.Surfaces` (`TQ3SurfaceTessellator`: griglia, poligono, sprite, raggi, mesh md3, striscia del raggio), `Backend.Sky` (`TQ3SkyBox`: cielo e sole), `Backend.Passes` (`TQ3ShadingPasses`: dlight e nebbia come draw). Cambiati: `Backend.Executor` (collega tutto, `BuildFogs`, `SetSettings`, il cielo come iteratore, le maschere dei dlight, `TransformDlights`, maschera della FPU in `Execute`), `Scene.Types` (`TQ3SurfaceRef.DlightMask` e `.Lod`, nuove cvar in `TQ3RenderSettings`), `Frame.Commands` (poligoni e luci nel comando), `Scene.FrontEnd` (`ComputeLod`, `ProjectRadius`, i frame validi scritti nell'entita'), `Model.Registry` (i livelli di detail), `IdTech4\Collision\DelphiDoom.Collision.Q3.VectorMath` (`Dot`, `ProjectPointOnPlane`, `PerpendicularVector`, `RotatePointAroundVector`, `MakeNormalVectors` come `q_math.c`, in float: `TVectorMath` di `GameMath` ha le somme in precisione estesa e da' differenze di qualche ULP).

**Come si rifanno i dati (R1b)**

```
# surf.golden.txt e surf.map.golden.txt (il C vero, gcc 32 bit SSE: tr_surface.c, tr_curve.c, tr_shade_calc.c, tr_noise.c + tr_bsp.c, tr_sky.c, tr_shade.c inclusi)
# serve maps/oa_ctf2.bsp estratto da pak1-maps.pk3 (NON da pak6-patch088, che ne ha un'altra versione)
sh Tools/Verifica/254/build-surf.sh <cartella di lavoro> <Tests/Data/Q3Render/surf.cases.txt, assoluto> > surf.golden.txt
sh Tools/Verifica/254/build-surf.sh <cartella di lavoro> <Tests/Data/Q3Render/surf.map.cases.txt, assoluto> <oa_ctf2.bsp> > surf.map.golden.txt
$env:DELPHIDOOM_Q3RENDER_SURF_OUT='<file>'; <exe dei test>   # scrive le righe della libreria (e <file>.map)
$env:SURFGEN_DUMP='<n>'   # C e test: i vertici della griglia della superficie n (stderr del C, righe "v" nel file .map della libreria)
```

**Trappole viste in R1b**: (1) la shell del sandbox rifiuta i here-document e i comandi composti: i `.c` e i dati si scrivono con `Write`/`Edit`, i comandi sono semplici; `sed -i` con `\n` nel testo li trasforma in a-capo (usare `Edit`). (2) `pak6-patch088.pk3` ha un'altra `oa_ctf2.bsp`: il file system prende l'ultimo pak, quindi il test legge `pak1-maps.pk3` con `System.Zip`. (3) Il payload di un NaN dipende dall'istruzione (x87 contro SSE): i NaN delle coordinate della lightmap di alcune patch di `oa_ctf2` sono lo stesso valore nel confronto (`7fc00000`). (4) Una eccezione `Invalid floating point operation` nel caricamento di una mappa o nel disegno: il C non si ferma, la libreria maschera la FPU (`TQ3FloatMask`) in `Execute` e nel test. (5) `AS` e' una parola riservata di Delphi: non e' un nome di parametro valido. (6) `RotatePointAroundVector` di `TVectorMath` non e' esatta al bit con il C (somme senza temporanee): usare `TQ3VectorMath`. (7) `RB_DrawSun` e `RB_SurfaceFlare` nel C non fanno nulla di raggiungibile (`#if 0`).

## R2, primo passo (2026-12-11): il sink di un contesto GL

Unit `Backend.Gl.Api` (`IQ3GlApi`), `.DispatchSink`, `.DefaultState`, `.OpenGlApi`; README, sezione "R2, primo passo". **Secondo passo**: `Context.Intf`, `.Platform.Intf`, `.Wgl`, `.WglPlatform`, `.Factory`, `.PresentingFrames`, `Backend.Gl.CountingSink` (README, "R2, secondo passo"); le usa `Quake3Server -glwindow`. Anche `Context.WglPlatform` usa `dglOpenGL` (stessa class constructor che rimette la maschera): sta fuori da `TQ3RenderFactory`. Non eseguito con un contesto vero. **Regole**: (1) una chiamata nuova del backend va aggiunta al `DispatchSink` con la sua firma (una lettera per argomento), altrimenti solleva sul contesto vero e il golden non lo vede; (2) `OpenGlApi` e `Context.WglPlatform` sono le sole unit che usano `dglOpenGL`: la sua `initialization` maschera le eccezioni della FPU di tutto il programma, la class constructor le rimette (non togliere); le costanti `GL_*` di `Backend.Gl` e di `dglOpenGL` hanno gli stessi nomi, non usarle insieme; (3) i test non creano mai un contesto. +11 test (`TTestQ3GlDispatch`) e +1 in `TTestQ3Entities`: compilati a Win32 e Win64, non eseguiti.

## R2, terzo passo (2026-12-11): le texture

Unit `Texture.Types`, `.Intf`, `.Processor` (puro), `.Builtins`, `.Store`; README, sezione "R2, terzo passo". **Regole**: (1) il deposito e' chiamato da `TQ3Backend.TextureNumber` solo per un numero nuovo, prima del `State.Bind`: non deve cambiare unita' ne' legare 0 (`TQ3GlState` e `DispatchSink` tengono una cache); (2) con `nil` il flusso del registratore non cambia (golden del backend); (3) un filtro con mipmap vuole la catena completa, altrimenti la texture e' incompleta e disegna bianco. +17 test (8+1 del processore, 3 delle immagini interne, 4 del deposito, 1 del backend), compilati a Win32 e Win64 e non eseguiti.

## R2, quarto passo: overbright, clampmap, texture al cambio di mondo (2026-12-11)

README, sezione "R2, quarto passo". **Regole**: (1) la luce di identita' non e' piu' una costante: viene da `TQ3RenderSettings.OverBrightBits` (default 1, quello dei golden); chi crea il sistema deve passare lo shift di colore corrispondente (`TQ3RenderSettings.ColorShiftOf`), `Quake3Server` con la finestra usa 0 e shift 2; (2) `IdentityLightByte` si tronca (`Trunc`), mai `Round`; (3) al cambio di mondo il backend chiama `IQ3TextureStore.DeleteAll`; i numeri di texture non si ridanno mai (le cache di `TQ3GlState` e del `DispatchSink` ci contano). +4 test (3 in `TTestQ3Entities`, 1 del deposito) e due asserzioni in `Tests.Decl`, compilati a Win32 e Win64 e non eseguiti.

## Numeri (2026-11-19)

`Tests\DelphiDoom.Tests.Q3Render` (`Tools\build.bat Tests\DelphiDoom.Tests.Q3Render Release [Win64]`): **79 test**, tutti verdi a Win32 e a Win64 (44 della R0, 28 della R1: `TTestQ3Front` col C vero, `TTestQ3Backend` e `TTestQ3GlState`, `TTestQ3RenderReach` con la modalita' di disegno, e i pezzi in `FrontPieces`; 7 della R1b: `TTestQ3Surfaces` 3 (2 col C vero, 1 sulle eccezioni), `TTestQ3Entities` 4); i test su OpenArena sono saltati senza `Reference\openarena`. `Tests.Q3Host` 210 su 210 a Win32; Doom32 Release Win32 compila; `Tools\build.bat strati`: 0 violazioni nuove. Primo fotogramma di cgame su `oa_dm1`: **57 drawSurf** (una scena, solo mondo), 37 batch, 53 `StretchPic`; i 6 fotogrammi del golden del backend (con le luci delle viste): 230 batch, 18 draw dei dlight, 6 della nebbia, 48 texture. **2026-12-11**: +3 test di `TTestQ3GlCallCounter` (82), compilati a Win32 e Win64 e non eseguiti.

## Illuminazione dei modelli (2026-12-12)

`Scene.EntityLighting` (`TQ3EntityLighting`, `tr_light.c`), chiamata da `TQ3Backend` al cambio di entita': README, sezione "L'illuminazione dei modelli". Regola: i campi di luce di `TQ3EntityShading` a zero rendono neri i modelli (`rgbGen lightingDiffuse`, la shader implicita delle skin). +8 test (`TTestQ3EntityLighting`), compilati a Win32 e Win64 e non eseguiti.

## r_gamma e r_intensity (2026-12-13)

`TQ3TextureProcessor.LightScale` e' il percorso del C senza rampa gamma: con i valori predefiniti (1) non cambia nulla, e l'immagine senza mipmap gia' alla sua misura (lightmap comprese) non si scala mai (il `goto done` di `Upload32`: non "correggerlo"). La rampa dello schermo non si tocca.

## RE_StretchRaw (2026-12-15)

`IQ3RenderRawImage` (`Intf`) dell'adattatore -> `TQ3Renderer.StretchRaw` (controlli: potenze di due, client 0..15, pixel sufficienti: `EQ3RenderException`) -> comando `rcStretchRaw` (`Frame.Commands`) -> `TQ3Backend.StretchRaw`: chiude il tess in sospeso, numero di texture per client (mai ridato; azzerato da `ForgetTextures` al cambio di mondo), `SelectTexture(0)`, caricamento con `IQ3RawTextureUpload` (`Texture.Intf`, implementata da `TQ3GlTextureStore`: `TexImage2D` quando la texture e' nuova, cambia misura o l'immagine e' cambiata (`dirty`, che `Quake3Server` mette quando cambia il fotogramma), `GL_RGB8` lineare e fermato ai bordi) e poi `State.Bind` (il deposito lega dietro la cache), `SetGL2D`, `glColor3f` della luce di identita', quad `GL_QUADS` con mezzo texel di margine (`glTexCoord2fv`/`glVertex3f`, gia' nel `DispatchSink`). **Differenza dal C**: il C disegna subito (`R_SyncRenderThread`), qui il comando tiene il suo posto fra quelli 2D del frame (sopra cio' che e' venuto prima, sotto la console); non c'e' `qglTexSubImage2D`. Senza deposito (golden) il flusso registra il quad e nessun caricamento. Test `Tests.Q3Render.StretchRaw` (7). Lo usa `IdTech4\Quake3` per i filmati.

## RE_Shutdown e R_Init sul posto (2026-12-18, notte)

`Texture.ColorMappings` (`TQ3ColorMappings`, `R_SetColorMappings` con oracolo: `sh Tools/Verifica/254/build-colormap.sh <cartella di lavoro, Windows> > Tests\Data\Q3Render\colormap.golden.txt`, bcc32c `-Od`), `IQ3RenderRestart` (`Intf`), `TQ3RenderTables`/`TQ3RenderTablesMaker` (`Host.Tables`), `TQ3ColorTable`/`TQ3ColorMappingsResult`, `TQ3Renderer.Shutdown`/`Restart`, `TQ3Backend.DeleteTextures`/`Restart`, `TQ3RenderStartup`/`TQ3ColorMappingsInput` (`Texture.Types`), `TQ3RenderFactory.CreateRestartingHostRenderer`; README, sezione "RE_Shutdown e R_Init". **Regole**: (1) le tabelle si rifanno dal creatore dato dalla factory, l'adattatore, il `TQ3Renderer` e il backend **non** si ricreano (tengono riferimenti altrui e lo stato del contesto); (2) `TQ3Backend.Restart` tiene `FLastTexture`: un numero non si ridà; (3) le cvar non le legge la libreria: arrivano da una `TFunc<TQ3RenderStartup>` del chiamante, chiamata a ogni avvio; (4) `IntensityTable` moltiplica in `Double`, non in `Single` (vedi il difetto nel README); (5) le shader esterne di `RegisterExternalShaders` sono difettose senza script: nei test si confronta con un renderer nuovo, non con 0. +9 test (`TTestQ3ColorMappings` 4, `TTestQ3RenderRestart` 5): **176 test, verdi a Win32 e Win64** (con i dati di OpenArena).

## Modelli MD4 (issue #251, 2026-12-24)

`Model.Registry.GetMd4`, `skMd4`, `Scene.FrontEnd.AddMd4Surfaces`, `Backend.Surfaces.SkinnedMesh`; lettore e skinning in `Framework\Formati\Models` (`Models.Md4.*`). README, sezione "I modelli MD4". Dati: `powershell Tools\Verifica\254\Make-Q3Md4.ps1`, `sh Tools/Verifica/254/build-md4.sh <cartella> > Tests/Data/Q3Render/md4.golden.txt`. **Non correggere** gli indici di `SkinnedMesh` per tornare al C (difetto del C corretto) e non aggiungere culling o skin: il C non ne ha. **272 test, verdi a Win32 e Win64**.

## Modelli MDR di ioquake3 (issue #288, 2026-12-27)

`Model.Registry.GetMdr` (lettore e tag facoltativi nel costruttore), `skMdr`, `Scene.FrontEnd.AddMdrSurfaces` (con `CullModel`, `ModelFogNumber` e `ComputeLod` comuni a md3 e mdr sul record `TFrameVolume`), `Backend.Surfaces.MdrMesh`, `TQ3Backend.SurfaceMdr`; lettore, ossa compresse, skinning e tag in `Framework\Formati\Models` (`Models.Mdr.*`). README, sezione "I modelli MDR di ioquake3". Dati: `sh Tools/Verifica/288/build-mdr.sh <cartella> > Tests/Data/Q3Render/mdr.golden.txt` (ioquake3 da `DELPHIDOOM_REFERENCE`, default `/c/Progetti/DelphiDoom/Reference`; modelli sintetici di `mdr.cases.txt`: nessun MDR vero esiste). **Regole**: (1) il percorso dei nomi di 1.32 non cambia: l'mdr si prova per i nomi `.mdr` e come ultimo tentativo degli altri; (2) `TMdrSampleBuilder` dei test e `build()` di `mdrgen.c` devono dare gli stessi byte (righe `model` del golden); (3) **trappola trovata**: una funzione che rende un record con array dinamici puo' ricevere come `Result` la variabile della chiamata prima (gli array sono condivisi, scriverci corrompe la superficie precedente): `TMdrReader.ReadSurface` comincia con `Result := Default(TMdrSurface)`. +8 test (`TTestQ3Mdr`): **316 test, verdi a Win32 e Win64**.

## RE_MarkFragments (2026-12-20)

Unit `Mark.Types` (`TQ3MarkFragment`, `TQ3MarkSurfaceFlags`, `TQ3MarkResult`, i limiti di `tr_marks.c`) e `Mark.Fragments` (`TQ3MarkFragments`); l'adattatore la crea alla prima `MarkFragments` dopo `LoadWorld` (solo con R1: i flag vengono dalla tabella) e la libera a `LoadWorld`, `Startup`, `AttachRenderer`. README, sezione "RE_MarkFragments". **Come si rifanno i dati** (serve `maps/oa_dm1.bsp` e `maps/oa_ctf2.bsp` estratti da `pak1-maps.pk3`, non da `pak6-patch088`):

```
sh Tools/Verifica/254/build-marks.sh <cartella di lavoro> <oa_dm1.bsp> gen > Tests/Data/Q3Render/marks.oa_dm1.cases.txt
sh Tools/Verifica/254/build-marks.sh <cartella di lavoro> <oa_dm1.bsp> run <i casi> > Tests/Data/Q3Render/marks.oa_dm1.golden.txt
(lo stesso con oa_ctf2)
$env:DELPHIDOOM_Q3RENDER_MARKS_OUT='<file>'; <exe dei test>   # scrive <file>.oa_dm1 e <file>.oa_ctf2 (le righe di Delphi)
```

**Regole e trappole**: (1) l'oracolo gira sull'x87 con `_control87(PC_24, MCW_PC)`: ogni operazione a 24 bit, cioe' quello che fanno SSE e i `Single` del port; l'x87 normale (64 bit) da' centinaia di righe diverse; non usare `-march=pentium3/4` per i golden (bcc32c presume uno stack allineato a 16 e un `movaps` ferma il programma a seconda del codice; `-Xclang -mstackrealign` aiuta solo in parte); (2) i limiti del C con un letterale `double` (`-0.5`, `-0.1`, `-0.05`) sono costanti tipizzate `Double`: un letterale nudo sarebbe `Extended` a Win32; (3) `VectorMA` con `MARKER_OFFSET` 0 resta una somma (un -0 diventa +0); (4) l'ordine dei punti di `CG_ImpactMark` per la normale (0, 0, 1) e' orario visto dall'alto (asse 1 = y, asse 2 = x): con l'ordine opposto i piani dei lati tengono l'esterno e non c'e' nessun frammento (nei test: `FloorSquare`); (5) i triangoli di una griglia guardano dalla parte opposta delle normali dei vertici: un segno lungo la normale non prende la griglia, `marksgen.c` mette anche il caso dall'altra parte; (6) la regola inventata dei flag colpiva per caso tutte le 42 griglie di `oa_ctf2` (shader 23, `k mod 5 = 3`): con `NOMARKS` su `k mod 5 = 4` le griglie entrano (controprova: senza griglie `oa_ctf2` fallisce); (7) `SurfaceFlagsOf` crea un `TQ3WorldSurfaceAdder` sulla tabella del renderer: le chiavi ci sono gia' (`FindShader` le ricorda, anche quelle difettose), quindi nessuna voce nuova e `sortedIndex` non cambia; non chiamare `FindShader` con chiavi diverse da quelle del fronte. +14 test (`TTestQ3MarkFragments` 10, 2 sui dati di OpenArena; `TTestQ3AdapterMarks` 4): **234 test, verdi a Win32 e Win64** (con i dati di OpenArena).

## Specchi e portali (2026-12-19)

Unit `View.Portal` (`TQ3PortalView`: `R_PlaneForSurface`, `R_GetPortalOrientations`, `IsMirror`, `SurfIsOffscreen`, `R_MirrorPoint/Vector`, `R_MirrorViewBySurface`, il piano di `glClipPlane`); `TQ3FrontEnd.SortDrawSurfs` rende la vista nel portale (un livello) prima di quella che la vede, `SceneViews`, `Stats.PortalViews`, `Portal.Stats`; `TQ3FrontViewParms.PortalPlane`; `TQ3RenderSettings.NoPortals`/`PortalOnly`; `Q3FlipMatrix` pubblica in `View.Setup`; backend: piano di taglio in `BeginDrawingView` e `glPolygonMode` in `DrawMultitextured` solo per le viste nel portale (i golden del backend non cambiano); `glClipPlane` in `IQ3GlApi`, `TQ3OpenGlApi`, `DispatchSink` (firma `eb`, 32 byte) e nel finto dei test. README, sezione "Specchi e portali". **Come si rifanno i dati** (le mappe da `pak1-maps.pk3`, percorsi assoluti):

```
sh Tools/Verifica/254/build-portal.sh <cartella> <oa_dm1.bsp> info <Tests/Data/Q3Render/portal.oa_dm1.spec.txt>   # le facce portale
sh Tools/Verifica/254/build-portal.sh <cartella> <oa_dm1.bsp> gen <spec> > Tests/Data/Q3Render/portal.oa_dm1.cases.txt
sh Tools/Verifica/254/build-portal.sh <cartella> <oa_dm1.bsp> run <spec> <i casi> > Tests/Data/Q3Render/portal.oa_dm1.golden.txt
(lo stesso con oa_dm3; per oa_dm2 i casi sono i fotogrammi del client: DELPHIDOOM_Q3_NETPORTAL_OUT=<file> sul test
 Tests.Quake3.NetPortal, poi "run" con portal.oa_dm2.spec.txt -> portal.oa_dm2.live.golden.txt)
<cartella>/portalgen.exe point <mappa> <spec> <x> <y> <z> <yaw> <pitch> <tempo>   # un caso da un punto di vista
$env:DELPHIDOOM_Q3RENDER_PORTAL_OUT='<file>'; <exe dei test>   # scrive <file>.<casi> (le righe di Delphi)
```

**Regole e trappole**: (1) il fronte prende il numero di superfici della vista **prima** di `SortDrawSurfs`: la vista nel portale aggiunge le sue dopo, nella stessa lista; `LastResult` e' sempre la vista principale; (2) `0 - x` (`VectorSubtract(vec3_origin, ...)`) e non `-x` (`Negate`): per uno zero il segno cambia; (3) il tempo del `refdef` si porta a `Single` prima di dividere o moltiplicare (il C fa la conversione intera -> float); (4) l'oracolo vuole `sin`/`cos`/`tan` a 53 bit e `M_PI` float, provato: senza i 53 bit 21 righe di `front.golden.txt` cambiano, col `M_PI` double di `math.h` 6; la verifica e' `front.golden.txt` rifatto da `frontgen.c` nella stessa unita' (byte per byte); (5) un finto della tabella delle shader deve rispondere a `GetSortedEntry` con la shader vera di quella posizione (quello di `TTestQ3Front` da' sempre la 0, opaca: nessun portale); (6) nel programma il client nasce dove lo specchio di `oa_dm1` non si vede: il test dei due programmi usa `oa_dm2`. +12 test (`TTestQ3PortalParity` 3, `TTestQ3PortalView` 9): **246 test, verdi a Win32 e Win64** (con i dati di OpenArena); `Tests.Quake3` +1 (`TTestQ3NetPortal`).

## Ombre con lo stencil (2026-12-20)

Unit `Backend.Shadows` (`TQ3StencilShadows`: `R_AddEdgeDef`, `R_RenderShadowEdges`, `RB_ShadowTessEnd`, `RB_ShadowFinish`); il backend la chiama in `EndSurface` (shader 1), mette il bit dello stencil nel `glClear` e chiama `Finish` alla fine di ogni vista; `TQ3RenderSettings.StencilBits` (8); `cg_shadows` letta a ogni `RenderScene` (fronte) e `EndFrame` (backend) da `TQ3Renderer.ShadowsOf` (`TQ3RenderStartup.ShadowsOf` -> `TQ3RenderTables.ShadowsOf`, dato da `TQ3RendererCvars.Read` di `IdTech4\Quake3`); `glColorMask`, `glStencilFunc`, `glStencilOp`, `glColor4f` in `IQ3GlApi`, `TQ3OpenGlApi`, `DispatchSink` e nel finto. README, sezione "Ombre con lo stencil". **Come si rifanno i dati**:

```
$env:DELPHIDOOM_Q3RENDER_SHADOW_OUT='<cartella>'; <exe di Tests.Q3Render>   # shadow.<nome>.cases.txt (e .delphi.txt delle repliche)
$env:DELPHIDOOM_Q3_NETSHADOW_OUT='<file>'; <exe di Tests.Quake3>            # i casi di una partita (shadow.oa_dm1.live.cases.txt) e <file>.summary
sh Tools/Verifica/254/build-shadow.sh <cartella di lavoro> <casi, assoluto> > Tests/Data/Q3Render/shadow.<nome>.golden.txt
```

**Regole e trappole**: (1) le chiamate di `tr_shadows.c` che toccano il culling vanno al sink, mai a `TQ3GlState.Cull` (il C scavalca `GL_Cull`); (2) dopo un batch d'ombra tess tiene i suoi indici (il C non li azzera): non "correggerlo", e' il motivo di `TessEnds` 2 nel test del backend; (3) i casi sintetici e le direzioni della luce sono frazioni binarie, altrimenti i casi fatti a 32 e a 64 bit differiscono; (4) **il `cgame` di OpenArena riporta `cg_shadows` a 1** a ogni fotogramma, dopo la sua scena: un test che vuole le ombre deve dare 2 a `TQ3Renderer.ShadowsOf`, non alla cvar; (5) il modello di `TTestSupport.Md3Bytes` ha un triangolo degenere (punti allineati): nessuno spigolo di silhouette, le strisce si provano sui modelli veri; (6) una shader registrata la prima volta durante la scena sposta i `sortedIndex`: dal 2026-12-23 il renderer sistema le chiavi (`FixRenderCommandList`, sezione sotto), non serve piu' registrarle prima. +21 test (`TTestQ3StencilShadows` 8, `TTestQ3ShadowParity` 8, `TTestQ3BackendShadows` 5): **267 test, verdi a Win32 e Win64** (con i dati di OpenArena); `Tests.Quake3` +2 (`TTestQ3NetShadow`).

## FixRenderCommandList, R_RemapShader, R_LightForPoint, RE_RegisterFont (2026-12-23)

Unit `Shader.Catalog` (`TQ3ShaderTableCatalog`: `IQ3ShaderCatalog` di `IdTech4\Decl` sulla tabella), `Font.Assets` (`TQ3FontAssets`, `TQ3FontShaderRegistration`), `Font.Registrar` (`TQ3FontRegistrar`); `IQ3ShaderSortNotice` in `Intf`, `IQ3RenderSystem.Files`; README, sezione omonima. **Regole**: (1) chi tiene chiavi di ordinamento (`sortedIndex` dentro) si iscrive a `IQ3ShaderSortNotice` e si stacca prima di morire: la tabella vive piu' del renderer nei test (e lo staccarsi c'e' gia' in `TQ3Renderer.Destroy` e `Restart`); (2) la chiave spostata rimette l'entita' **spostata** (il C no, differenza voluta); (3) il remapper e' del renderer, il backend lo legge e non lo possiede (`TQ3Backend.Remapper`); il `timeOffset` e' della shader disegnata (quella nuova); (4) gli handle dei glifi vengono da `RegisterShaderNoMip` dell'adattatore: una shader difettosa da' 0, come nel C; (5) `IdTech4\Gui` e' nel percorso dei progetti che usano `Q3Render` (`Tests.Q3Render`, `Tests.Quake3`, `Quake3Server`); (6) **trappola del compilatore**: un metodo o un metodo anonimo `function(const AName: AnsiString): Integer` non si assegna a `TFunc<AnsiString, Integer>` (E2010 "Procedure"/"Procedure of object"): serve un tipo `reference to function` dichiarato a mano (`TQ3FontShaderRegistration`); (7) i test che caricano `oa_ctf2` mascherano la FPU (`TQ3FloatMask.Enter`). Oracolo della luce: `Tools\Verifica\254\build-light.sh` (README). +30 test: **297 test, verdi a Win32 e Win64** (con i dati di OpenArena).

## I flare (2026-12-24)

`Backend.Flares` (`TQ3Flares`, `tr_flares.c`); README, sezione "I flare". **Regole**: (1) come nel C nessuno aggiunge flare (`RB_SurfaceFlare` vuota, `RB_AddDlightFlares` commentata): con `r_flares 1` non si disegna nulla, non "correggerlo" senza una decisione; (2) `IQ3GlSink.ReadDepth` e' la sola chiamata del backend che rende un valore: ogni sink (anche i finti dei test) la implementa; (3) `R_ClearFlares` e' in `SetWorld` (mondo diverso) e `Restart`; (4) z del quadrato non si scrive (resta quella di tess); (5) l'oracolo e' `Tools\Verifica\254\flaresgen.c` (`build-flares.sh`, casi generati dal C). +6 test (`TTestQ3Flares`): **303 test, verdi a Win32 e Win64** (con i dati di OpenArena).
