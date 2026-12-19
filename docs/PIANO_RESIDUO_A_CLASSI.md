# Piano del residuo: tutto a classi, per area (issue #266)

Decisione dell'utente del 2026-12-13: **va portato tutto a classi**; nessuna voce si chiude perche' non conviene. Si semplifica raggruppando. Questo e' **solo il piano**: nessun sorgente modificato, nessuna build, nessun programma del repository eseguito.

Riferimenti: [INVENTARIO_NON_MIGRATO.md](INVENTARIO_NON_MIGRATO.md) par. 0bis, [PIANO_TUTTO_A_CLASSI.md](PIANO_TUTTO_A_CLASSI.md) (regole del par. 2), [PARITA_MOTORE.md](PARITA_MOTORE.md), [STILE.md](STILE.md).

## 0. Forma adottata

- **Area** = famiglia di unit affini affidata a un agente. **Una classe `sealed` per unit**, che raccoglie tutte le sue routine come metodi statici: quelle solo di `implementation` sono `strict private` (la coppia `T<X>Routines`/`T<X>LocalRoutines` delle ondate passate non serve piu').
- La classe sta **nella stessa unit** (e' la forma a 0 byte gia' provata) e le routine tengono **nome e testo**. Non si spostano routine tra unit: costa un caricamento per ogni globale letta da fuori, cambia le `uses` e l'elenco delle unit nei 36 progetti.
- Per gioco: stessa classe con lo stesso nome nella copia di ogni gioco (schema di `TMainRoutines`, `TMenuRoutines`). **Nessuna copia diventa comune in questo lavoro**: in `g_game` sono uguali in tutti e quattro i giochi 9 dei 30 nomi condivisi (su 80), in `p_saveg` 3 dei 19 (su 29). Unificare e' un altro lavoro, con un altro rischio.
- Dove la unit ha gia' una classe adatta (per esempio `TRendererData` in `r_data`), le routine vanno in quella.

### 0.1 Le facciate storiche (proposta)

`P_SetupLevel`, `R_Init`, `Z_Malloc` e simili sono chiamate da molte unit. Proposta:

1. **Area fredda**: il corpo va nel metodo; il nome storico **resta come delega di 1-3 righe** nella stessa unit. L'agente tocca solo le unit della sua area, quindi le aree fredde sono **disgiunte per costruzione**, e callback presi per indirizzo e omonimi risolti dalla `uses` continuano a funzionare.
2. **Area calda**: niente delega (una chiamata in piu'); i chiamanti si qualificano sul posto. **Provato nell'ondata 0** (par. 4.2): una delega `inline` **non** vale 0 byte, quindi le calde non usano deleghe e le ondate 4 e 5 vanno in serie.
3. **Chiusura** (seriale, con script): la delega si toglie, qualificando i chiamanti, se i file chiamanti sono **al massimo 5**; altrimenti **resta per sempre**, elencata in `docs\FACCIATE.md`. Il conto "migrata" e' quello del par. 0bis (una routine che delega e' migrata).

### 0.2 Facciate volute (non si convertono)

| Gruppo | Dove | Routine |
|---|---|---:|
| Composition root `Compose*` | 5 unit `*Composition.pas` | 64 |
| Ganci del registratore GL (indirizzi installati nei puntatori OpenGL) | `Framework\Sistema\OpenGlBinding\Recorder` | 88 |
| Accessori `P_Configure*` e servizi (`LightRandom`, `DoorRunner`...) | `IdTech1\Base\DelphiDoom.Engine.*.Services` | circa 20 |
| Export delle DLL | `DD*.dpr` | 1 per DLL |
| Regole per gioco scelte dalla `uses` (`P_FindSectorFromTag`, `P_FindSectorFromTag2`, `P_FindLine`, `P_ExecuteLineSpecial`, `P_FindMobjFromTID`, `P_GiveArmor`, `P_SpawnDroppedMobj`, `A_NoBlocking`) | `Engine.World.SpecRules`, `MobjRules`, `PickupGivers`, `EnemyRules` | circa 14 |
| Procedure di thread e callback di Windows (`WorkerThreadProc`, `MidiProc`, `EnumerateFace`) | varie | poche |

## 1. Censimento

### 1.1 Come ho contato

Script PowerShell su `git ls-files` (`.pas`, `.inc`, `.dpr`) all'albero `c22681835`, esclusi `Tests\`, `Tools\`, `Reference\`, `Framework\Scripting\PascalScript`, `dglOpenGL.pas`, `Strumenti\DD_IDE\SynEdit` (gli script stanno nello scratchpad di sessione, non nel repository).

- Commenti e stringhe tolti prima di contare. **Routine libera**: intestazione `procedure`/`function` a colonna 0, senza punto nel nome, nell'`implementation` (nei `.inc` e nei `.dpr` ovunque), non `external` ne' `forward`. Si contano i **nomi distinti per file**: le varianti in rami `{$IF}` e gli `overload` valgono uno. Un `.inc` incluso piu' volte vale uno.
- **Delega**: routine di al piu' 8 righe il cui corpo chiama un membro di una classe `T*`.
- **Globali**: nomi nei blocchi `var`/`threadvar` di unit (`interface` e `implementation`). Non contati `class var`, campi e costanti tipizzate scrivibili. I `.inc` sono esclusi (i loro `var` sono locali di routine).
- **File chiamanti**: file che citano la unit **e** almeno un nome della sua `interface`, fuori dall'area.
- Conteggi per intestazione, non riga per riga: ordini di grandezza affidabili, non un appello.

### 1.2 Totali

| Insieme | Routine libere | Note |
|---|---:|---|
| **Motore, unit storiche** (`IdTech1`, comprese `ScriptEngine`, `Radix`, `Speed`, `OpenGl\Legacy`) | **2975** | 212 sono gia' deleghe, **2763 con corpo vero**; 85 di queste in `r_clipper`/`r_cliputils` (BSL) |
| Strumenti, programmi, `Framework` storico (`Ddc`, `ps_dll`, decoder MP3), `.dpr` | 91 | |
| Terze parti: `uPSC_dll`, `uPSR_dll`, `uPSDisassembly` (marcati "Pascal Script di terzi") | 22 | escluse |
| **Unit `DelphiDoom.*`** (gia' a classi) | **847** | 64 composizione, 88 registratore GL, **118 esportate** (41 unit), **577 aiuti privati** (267 unit: `Framework` 213, `IdTech1` 161, `IdTech4` 117, `Games` 73, `Strumenti` 13) |

Il par. 0bis contava circa 1500 routine "A39": guardava solo `Base`, `Common` e le quattro cartelle di gioco. Qui ci sono anche `ScriptEngine` (583 nomi, quasi tutti le funzioni registrate in Pascal Script per indirizzo), `Radix` (326), `OpenGl\Legacy` (228) e `Speed` (72).

- **`asm`**: 50 occorrenze in 5 unit (`d_delphi` 22, `m_fixed` 19, `r_mmx` 6, `p_local` 2, `r_softlights` 1). Nessun `{$L *.obj}`.
- **`{$IF}` di gioco** nel motore: 1125 direttive nelle unit storiche di `Base`, 268 nelle `DelphiDoom.Engine.*`.
- **Globali del motore** (`Base`, `Common`, giochi): 4010, di cui menu 524, testi modificabili da DEH 512, renderer 721, `g_game` 419, `d_main` 244, `hu_stuff` 163. Li leggono da fuori **551 file**.

### 1.3 Perche' i file in comune contano

I file che chiamano almeno un'area sono **608**; **335** chiamano due o piu' aree, **101** cinque o piu'. Se ogni conversione qualificasse i chiamanti, quattro agenti in parallelo si pesterebbero sempre: da qui le deleghe del par. 0.1.

## 2. Le aree

Routine = nomi distinti con corpo vero + deleghe gia' presenti. C = calda, T = tiepida, F = fredda. Taglie di `CLAUDE.md` (XS..XL), lavoro di un agente. Classe: `T` + area + `Routines` per unit (nomi indicativi: controllare le collisioni).

| Area | Unit (routine) | Routine (vere + deleghe) | Chiamanti | C/F | Classi | Taglia |
|---|---|---:|---:|---|---|---|
| **F01 salvataggi** | `Hexen\sv_save` 78; `p_saveg` Strife 25, Heretic 23, Doom 23; `p_serializer` 14; `sv_*` 4x3 | 171 + 4 | 13 | F | `TSaveGameRoutines` (per gioco), `THexenSaveRoutines`, `TSaveSerializerRoutines`, `TSaveHubRoutines` | XL |
| **F02 script** | `ScriptEngine\psi_game` 310, `psi_map` 79, `dd_compiler` 65, `psi_system` 38, `psi_globals` 35, `ps_main` 29, `psi_overlay` 18, `ps_import` 9 | 569 + 14 | 41 | F/T | `TScriptGameImports`, `TScriptMapImports`, `TScriptSystemImports`, `TScriptGlobalImports`, `TScriptOverlayImports`, `TScriptMainRoutines`, `TScriptImportRoutines`, `TScriptCompilerRoutines` | L |
| **F03 DeHackEd e info** | `deh_base` 51, `info_common` 34, `info_export` 11, `sounds` 8, `sc_states` 7, `info_rnd` 6, `sc_consts` 4, `info` x4, `sc_params`, `sc_tokens`, `info_fnd` | 122 + 10 | 67 | F | una per unit (`TDehBaseRoutines`, `TInfoCommonRoutines`...). Le **tabelle** `info`/`sounddata` restano dati | L |
| **F04 Radix** | 27 unit `radix_*` e `mn_font` (`actions` 60, `menu` 32, `weapons` 29, `codepointers` 26, `hud` 22...) | 296 + 30 | 17 | F/T | `TRadix<Nome>Routines` | XL |
| **F05 Speed** | `speed_race` 19, `menu` 16, `intermission` 14, `hud` 9, `text` 6, `saveg` 4, `statelog` 3, `controls` 1 | 69 + 3 | 2 | F/T | `TSpeed<Nome>Routines` | S |
| **F06 OpenGL legacy** | `mdl_script_functions` 50, `gl_render` 42, `gl_tex` 28, `gl_main` 21, `mdl_script_model` 18, altre 14 unit | 212 + 16 | 67 | C (scena) / F | `TGl<Nome>Routines`, `TModelScript<Nome>Routines` | L |
| **F07 sistema e avvio** | `i_system` 46, `z_zone` 20, `mt_utils` 19, `i_startup` 13, `i_midi` 12, `i_midi_legacy` 12, `i_mikplay` 9, `m_argv` 8, `d_check` x3, altre `i_*`/`c_*` | 184 + 4 | 283 | F (`z_zone`, `mt_utils` T) | `TSystemRoutines`, `TZoneRoutines`, `TWorkerRoutines`... una per unit | L |
| **F08 `g_game` e demo** | `g_game` Doom 64, Strife 61, Heretic 58, Hexen 41; `g_demo` 14. Comprende C4 (`G_DoCompleted`) e C13 | 185 + 53 | 110 | F (`G_Ticker`, `G_BuildTiccmd` per tic) | `TGameRoutines` (per gioco), `TGameDemoRoutines` | L |
| **F09 `d_delphi`** | `Common\d_delphi` 109, 22 `asm` | 100 + 9 | 320 | C/F | `TDelphiRoutines` (una sola, le classi della unit restano) | XL |
| **F10 video e automap** | `v_video` 82 (D1, D2), `am_map` 34, `i_video` 15 (D4), `f_wipe` 9, `v_displaymode` 4, `hu_lib`, `v_data` | 138 + 8 | 79 | T (per fotogramma) | `TVideoRoutines`, `TAutomapRoutines`, `TVideoOutputRoutines`, `TWipeRoutines`... | L |
| **F11 Hexen e Strife propri** | `p_acs` 17, `p_dialog` 17, `p_mapinfo` 15, `s_sndseq` 10, `p_things` 8, `p_anim` 7, `p_simpledialog` 5, `p_ambient`, `acs`, `p_animdefs`. Comprende il test di C16 | 79 + 5 | 53 | F/T | una per unit | M |
| **F12 oggetti e giocatore** | `p_mobj` 29, `p_enemy` 9, `p_user` 8, `p_pspr` 8, `p_inter` 6, `p_aaptr` 5, altre 12 | 74 + 17 | 129 | **C** (thinker) | una per unit (`TMobjBaseRoutines`...) | M |
| **F13 mappa e special** | `p_map` 34, `p_sounds` 15, `p_spec` 11, `p_easyslope` 11, `p_lights` 11, `p_genlin` 7, `w_sprite` 7, `p_ceilng` 6, altre 10 | 118 + 7 | 113 | **C** (`p_map`) / F | una per unit | L |
| **F14 flusso** | `vx_base` 11, `s_pk3sounds` 3, `D_DisplayHU` in `d_main` x4 (A31) | 18 | 5 | T/F | classi gia' presenti (`TMainRoutines`), `TVoxelRoutines` | XS |
| **R1 renderer dati e cache** | `r_data` 41, `r_fake3d` 14 (E7), `r_pk3textures` 8, `r_aspect` 7, `r_colormaps` 7, altre 16 (E10); E14 (70 direttive di gioco nel codice) | 116 + 10 | 90 | F, con `R_Get*` caldi | una per unit; in `r_data` si estende `TRendererData` | L |
| **R2 colonne e span** | `R_DrawColorColumnHi_bc.inc` 60 (in `r_colorcolumn`), `R_Wall8_BatchFuncs.inc` 32, `R_Wall32_BatchFuncs.inc` 32, `r_colorcolumn` 13, `r_trans8` 13, `r_flat32` 9, `r_flat8` 8, `r_batchsky` 6, `r_diher` 6, `r_mmx` 2, `r_col_fz` x3; A9 in `r_mmx` e `r_softlights` | 184 | 10 | **C** (colonna, span) | classi accanto a quelle esistenti (`TRendererColorColumns`, `TRendererWallBatch8/32`...) | L |
| **R3 clipper** | `r_clipper` 84, `r_cliputils` 1 (decisione 2) | 83 + 2 | 2 | **C** | `TClipper` | M |
| **C1 aritmetica** | `m_fixed` 33 (A8, A9), `m_rnd` 16, `tables` 6, `p_local` 5, `m_cheat` 3, `doomtype` 2 | 45 + 20 | 124 | **C** | `TEngineFixedRoutines`, `TEngineRandomRoutines`, `TEngineTables`... | M |
| **S strumenti** | `Xcom32.dpr` 10, Launcher circa 33, `Ddc` 13, `ParityTool` 6, `ps_dll` 5, MP3 5, `DD_IDE`/`DD_Tools`, altri `.dpr` | 91 | 5 | F | una per unit; gli export delle DLL restano | M |
| **P aiuti privati** | 267 unit `DelphiDoom.*`, divise per cartella: `Framework`+`Games`+`Strumenti` (P1) e `IdTech1`+`IdTech4` (P2) | 577 | 0 | come la unit | metodi `strict private static` della classe che c'e' | 2 x M |
| **A adattatori esportati** | `Engine.*.Thinker` (porte, soffitti, piattaforme, pavimenti), `World.SectorSearch`, `FrictionPushers`, `Player*`, `SpecialRespawn`, `Overlay.Commands` (le non volute delle 118) | circa 60 | - | **C** | la classe della unit | M (A1 con F12, A2 con F13, par. 3) |

### 2.0 Variabili globali del motore, per famiglia di unit

Non coincidono con le unit delle righe qui sopra: stanno in gran parte in unit senza routine libere (`r_main`, `r_segs`, menu, `hu_stuff`). Totale 4010 (`Base`, `Common`, giochi).

| Famiglia | Globali | Destino proposto |
|---|---:|---|
| Renderer `r_*` | 721 | `class var`, ondata 8 |
| `g_game` 419, `d_main`/`doomstat`/`doomdef` 311 | 730 | `class var`, ondata 9 |
| HUD, barre, finali, automap 598; menu 524 (di cui circa 300 `menuitem_t`/`menu_t`) | 1122 | stato a `class var`, ondata 10; le tabelle restano dati |
| Logica (`p_*`, `udmf_*`) 284; avvio, video, audio, wad, deh 551 | 835 | `class var`, ondata 11 |
| Testi modificabili da DEH | 512 | dati |
| Tabelle (`info`, `sounddata`, `tables`...) | 90 | dati |
### 2.1 Verifica e cosa nessun golden copre

La **prova primaria** e' meccanica e non dipende dalla copertura: stesso testo (`Confronta-Codice-Classi.ps1`), dimensione e byte per routine dai `.map` (`Prova-Costo.ps1`, build `clean`). Poi build di tutti i progetti, Win32 e Win64. I golden confermano.

| Area | Verifica oltre alla prova meccanica | **Non coperto** |
|---|---|---|
| F01 | corpus, `Tools\Verifica\40` (`-autosave`, `-savelayouts`), DUnitX sul layout | salvataggi vecchi (non ci sono), caricamento di hub in Hexen e Strife |
| F02 | `Tools\Verifica\221\Prova-Script.ps1`, `ddc_*` compilano gli stessi script | il corpus non esegue script: quasi tutte le 569 funzioni restano provate solo sul testo |
| F03 | corpus con `-deh`/ACTORDEF contro `-RefExe`, DUnitX `Dehacked`/`TableExport` | patch con codici non presenti nei dati di prova |
| F04 | DUnitX Radix (traduttore), copione `e1m1.script` con `-statehash` contro `-RefExe` | **nessun golden di stato o fotogramma** (solo copioni); menu e HUD a mano |
| F05 | copioni `e1m1`/`e1m2`, contro `-RefExe` | **nessun golden**; gara intera, menu |
| F06 | registratore GL | **nessun hash dei fotogrammi OpenGL**; finestra, contesto (#177, #248) |
| F07 | corpus (avvio), DUnitX `EngineSystem`/`Platform` | MIDI e moduli, avvio con finestra VCL, fili (`usemultithread=0` nei golden) |
| F08 | golden di stato, demo registrate e riprodotte | rete, deathmatch, `load`/`save` dai menu |
| F09 | tutti i golden, DUnitX (in buona parte da scrivere) | rami non usati dai giochi (servono ai tool) |
| F10 | golden 8/32, golden dell'automap (`Tests\Data\Parity\Automap`, da estendere: D8) | dettagli video oltre 2 e 3, risoluzioni diverse da 640x480 |
| F11 | golden Hexen/Strife | **dialoghi di Strife**, poliobj, ACS avviati da linee |
| F12, F13, A | golden di stato e fotogrammi, `Prova-Costo` | 3D floor, UDMF, poliobj; `P_DamageMobj` e affini senza DUnitX |
| R1 | golden fotogrammi; E14 con la build dei quattro giochi | PK3 (`Prova-Pk3.ps1`), colormap personalizzate, `TEXTURE1` del teaser di Strife (solo DUnitX), fili |
| R2, R3 | golden fotogrammi, `Prova-Costo`, misura a coppie | **varianti di dettaglio alto** (colonne a colori, lightmap) non esercitate da 640x480 `detaillevel` 2/3 |
| C1 | golden di stato, DUnitX a 32 e 64 bit, misura a coppie (A8) | - |
| S, P | suite DUnitX delle librerie, build | programmi interattivi |

### 2.2 Ostacoli da controllare caso per caso

- **Callback per indirizzo**: `@PS_*` e gli accessori di proprieta' `(Self: TRTL...; var T)` di F02; procedure di thread (`mt_utils`, batch dei renderer, `stdcall`); `LoadState`/`StoreState` di porte e piattaforme; `menuitem_t` e tabella di `m_defs`. Un metodo statico ha la stessa forma di una procedura, ma convenzione di chiamata e `of object` vanno controllati.
- **Metodi anonimi**: in `udmf_spec` hanno costato +1736 byte (par. 11.33, 11.37): non introdurne.
- **Omonimi risolti dalla `uses`**: con le deleghe restano come sono; in chiusura non si qualificano (sono facciate volute).
- **`inline` e `overload`** tra unit: `inline` richiede che il corpo sia visibile prima dell'uso; controllare con `Prova-Costo`.

## 3. Ordine delle ondate

Dentro un'ondata le unit toccate da agenti diversi sono **disgiunte**. I `.dpr` dei giochi, i `.dproj`, gli elenchi delle unit, `Composition` e `docs\FACCIATE.md` li tocca solo chi integra; fanno eccezione i `.dpr` dei programmi che hanno routine proprie (`Xcom32`, `ParityTool`, `Speed32`, `Ddc`), che sono di S.

Prima le aree fredde che i golden e le suite di oggi coprono gia'; quelle senza copertura (F02, F04, F05) aspettano i prodotti dell'ondata 0.

| Ondata | Agente 1 | Agente 2 | Agente 3 | Agente 4 | Perche' qui |
|---|---|---|---|---|---|
| **0 preparazione** | golden, sonda e script (un agente) | | | | senza, le altre non si provano |
| **1 fredde coperte** | F03 | F07 | F08 | F11 | corpus: tabelle, avvio, demo, Hexen/Strife |
| **2 fredde** | F01 | F10 | S + F14 | P1 | F01 con `Tools\Verifica\40`, F10 con i golden 8/32 |
| **3 fredde, dipendono dall'ondata 0** | F02 | F04 | F06 | F05 + P2 | script campione di F02, golden Radix e Speed; F06 dopo lo stato di #177 |
| **4 calde, logica** | F12 + A1 | F13 + A2 | C1 (con A8/A9) | - | chiamanti in comune: in serie se la sonda non da' 0 byte |
| **5 calde, renderer** | R1 | R2 (con A9) | R3 | - | una misura a coppie per ondata |
| **6 `d_delphi`** | F09 da solo | | | | 320 file chiamanti |
| **7 deleghe** | deleghe da togliere (soglia del par. 0.1) | | | | seriale, con script |
| **8-11 globali** | renderer (721) | `g_game` e `d_main`/`doomstat` (730) | HUD, menu, finali (circa 800) | logica e resto (835) | seriali, una ondata ciascuna; harness di C17 dopo |

La misura a coppie finale e i documenti chiudono l'ondata 11.

**A1** (con F12): `Engine.World.PlayerArtifacts`, `PlayerExtras`, `SpecialRespawn`, `MinotaurSlam`. **A2** (con F13): `Engine.Door.Thinker`, `Ceiling.Thinker`, `Plat.Thinker`, `Floor.Thinker`, `Engine.World.SectorSearch`, `FrictionPushers`, `SilentTeleport`, `Engine.Generalized.Rules`. `Engine.Script.Overlay.Commands` va con F02.

**Stima: l'ondata 0 piu' 13** (6 di aree, 1 di deleghe, 4 di globali, 2 perche' le ondate 4 e 5 vanno in serie: la sonda del par. 4.2 non ha dato 0 byte). Senza i globali (decisione 4) sono 0 + 7.

Protocollo di ogni agente: converte solo le sue unit; script di conversione con la modalita' "delega" (ondata 0); build; prova meccanica; un commit per unit, cosi' un'unit che non passa si annulla da sola. L'integratore esegue suite, corpus e golden dopo i merge.

## 4. Cosa serve prima (ondata 0)

1. **Sonda della delega `inline`** su una routine calda (`Prova-Costo`): decide la forma delle ondate 4-5.
2. **Sonda dei nomi**: rinominare parametri e locali di una unit convertita e provare che i byte del codice restano uguali (atteso; l'RTTI puo' cambiare solo i dati). Decide la decisione 5.
3. **Script**: `Converti-InClasse.ps1`/`Converti-Renderer.ps1` con la modalita' "delega" e uno per togliere le deleghe (`Qualifica-Incrociate.ps1` lavora dentro una sola unit).
4. **Golden mancanti**: stato e fotogrammi per `Radix32` e `Speed32` (oggi solo copioni); automap (D8); un confronto vecchio/nuovo con `detaillevel` alti (`-ExtraIni`, con `-RefExe`); una raccolta di patch DEH e uno script che chiami un campione largo delle funzioni di F02.
5. **C17, harness con i nomi vecchi**: `Tools\Verifica\149\light_parity.pas`, `154\plat_parity.pas`, `harness\harness_save_{Doom,Hexen,Strife}.inc`, `scripthost\HarnessScriptHost.pas` (e le patch `hook-*`). Riallinearli e compilarli, oppure cancellare quelli dei passi gia' chiusi se l'utente preferisce. Vanno **ripassati dopo le ondate dei globali**, che li rompono di nuovo.
6. **`R_InitTexturesOld`** (Strife; **fatto**, par. 4.3): girava solo con il `TEXTURE1` del teaser (riconosciuto per CRC), che non c'e'. Proposta: nessun WAD; portare il lettore nel metodo di `r_data` e provarlo con un DUnitX che confronta, su `PNAMES`/`TEXTURE1` sintetici, con la copia letterale del testo di oggi (schema gia' usato per `TTextureDefsPk3Writer`). Se l'utente ha il WAD del teaser, vale un golden in piu'.
7. **Eseguibili di riferimento** (Win32 e Win64, `.map` compresi) dell'albero di partenza, rifatti a ogni ondata.

### 4.1 `asm` (A8, A9): un passo per sito

Si toglie il ramo `{$IFDEF CPUX86}` e resta il Pascal che c'e' gia' (a Win64 e' gia' quello in uso). Ogni passo e' un commit a se' con **misura a coppie**: se supera il 5% si annulla. La misura di `m_fixed` (+3,4%) non e' confermata.

| Sito | Occorrenze di `asm` | Ondata |
|---|---:|---|
| `m_fixed` (patch `Fetta-1c-m_fixed-pascal.patch`) | 19 | 4, con C1 |
| `p_local` | 2 | 4, con C1 |
| `r_mmx` | 6 | 5, con R2 |
| `r_softlights` (`ASM_CalcFactor`, gia' metodo di `TRendererSoftLightsLocal`) | 1 | 5, con R2 |
| `d_delphi` | 22 | 6, con F09 |

### 4.2 Esito delle sonde (2026-12-13, `Doom32` Win32 Release, `build clean`, base `ae80cfab4`)

**Rumore di `Prova-Costo`**: due build dello stesso albero danno 0 routine di dimensione diversa e **circa 15 routine con 8-9 byte diversi** (`TList<>.Extract`, decoder audio, `R_TextureAsFlat`...). Sotto questa soglia una differenza di byte non dice nulla; la dimensione invece e' stabile.

**Delega** (punto 1): `P_CheckPosition`, `P_TryMove` e `P_AimLineAttack` (`p_map`, chiamate dirette da molte unit, con parametri e risultato) passate in `TMapMoveRoutines` con `Converti-Renderer.ps1 -Delega`. `TMapRoutines` esisteva gia' (regole per gioco): **il nome della classe va controllato**, lo script ora si ferma da solo.

| Variante | Dimensioni cambiate | Chiamate ancora alla delega | Avvisi H2443/H2445 |
|---|---|---|---|
| delega semplice | 0 routine su 30689 | tutte quelle di fuori (una chiamata e un `ret` in piu'; delega di 8 byte, 20 con un parametro sullo stack) | - |
| delega `inline` | 3 chiamanti di `p_map` +4 byte (`P_CheckMissileSpawn`, `P_RaiseActor`, `TPlayerThinker.Think`); in piu' `TActorDefFlagReader.TryAdd` +4, non spiegata | **restano** in 16 routine di 8 unit (`EnemyRules`, `MobjRules`, `PlayerMissileSpawner`, `PspriteRules`, `Respawner`, `p_bouncing`, `p_extra`, `po_man`) | **0: l'espansione salta in silenzio** |

L'`inline` salta nelle unit compilate prima che il corpo della delega sia visibile (le `uses` di `implementation` circolari). Criterio "0 byte" = dimensioni dei chiamanti uguali, byte diversi solo negli spostamenti delle `call`, **e nessuna chiamata rimasta alla delega**: non e' soddisfatto. **Forma delle aree calde: niente delega, chiamanti qualificati sul posto.** Non si usa nemmeno per le routine raggiunte da un puntatore a procedura (`colfunc` e simili): il puntatore cadrebbe sulla delega, una chiamata vera per colonna che `inline` non toglie.

**Nomi** (punto 2): parametri e locali di `P_PointOnLineSide` e `P_BoxOnLineSide` (`p_maputl`, gia' a classi) rinominati in `A*`/`L*`: **0 routine di dimensione diversa, tutte le routine di `p_maputl` identiche byte per byte**, stesso peso dell'eseguibile (13 routine di altre unit con byte diversi, entro il rumore). La decisione 6 si applica: conversione, poi rinomina, con la parita' provata dai byte.

**Script** (punto 3, pronti): `Tools\Verifica\247\Converti-Renderer.ps1 -Delega [-Inline]` (conversione delle unit fredde) e `Togli-Deleghe.ps1` (ondata 7, soglia 5 file, omonimi lasciati stare); `Prova-Delega.ps1` li prova sui file di `Tests\Data\Delega` (confronto del testo e compilazione). `-Inline` resta spento: vedi la tabella. La forma a una sola classe per unit con le routine `strict private` non la fa lo script (le solo-implementazione restano nella seconda classe di `-Mode Impl`).

`Prova-Costo.ps1`: con la delega il metodo e il nome storico coincidevano dopo aver tolto la classe; ora la delega compare a parte (`DELEGA`).

### 4.3 Golden mancanti (punti 4 e 6)

- **Radix32 e SpeedHaste32**: voci in `Corpus.psd1` (`r_e1m1`, `r_menu`, `r_briefing`, `s_e1m1`, `s_e1m2`; copioni eseguiti con `-autoscript`, senza demo) e due righe in `Parity-Common.ps1`. **Golden non ancora registrati**: si registrano con eseguibili dell'albero di partenza. `Speed32` e' il programma da console (nessun fotogramma): non e' nel corpus. `e1m1_save`/`e1m1_load` restano fuori (la seconda dipende dal salvataggio della prima).
- **Non fatti**: estensione del golden dell'automap (D8), la raccolta di patch DEH e lo script campione di F02. Il dettaglio alto si prova senza golden con `Confronta-Golden.ps1 -ExtraIni 'detaillevel=5' -RefExe`.
- **`R_InitTexturesOld`** (fatto): cancellata, il lettore e' quello di `IdTech1\TextureDefs` (`Tests.TextureDefs.OldStrife`, copia adattata del vecchio codice di lettura). **Nessuna prova a runtime**: `STRIFE0.WAD` ha un `TEXTURE1` di 8348 byte, il ramo del teaser ne chiede 11564.
- Radix e Speed nel corpus sono **solo su richiesta** (`-Game Radix,Speed`).

**Aggiornamento (issue #271, 2026-12-18)**: **golden di Radix32 e SpeedHaste32 registrati** il 2026-12-14 (`8b2076c32`, `Tests\Data\Parity\Radix` e `Speed`). **Automap (D8)**: terzo copione per gioco, `Tests\Data\Parity\Automap\<Gioco>.3.script` (Doom E1M3, Heretic E1M3, Hexen MAP03 col guerriero a difficolta' 1, Strife MAP33; i due copioni di prima piu' i tasti che non premevano: segui (`f`), zoom (`=`, `-`, `0`), le quattro frecce, segni (`m`), cancella (`c`), griglia (`g`)), con `Tools\Verifica\246\Confronta-Automap.ps1` (ora `-Script` predefinito `'', .2, .3`). **18 esecuzioni** in tutto (3 copioni x Doom 8/32 bit, Heretic 8, Hexen 8, Strife 8/32). Registrati con gli eseguibili Win32 Release di `master` `019cbd52f` (build pulite di `Doom32`, `Heretic32`, `Hexen32`, `Strife32`); **rumore zero** 6/6 (due esecuzioni dello stesso eseguibile), **uguali al worktree di riferimento** `DelphiDoom-ref` (`8b2076c32`, `-RefExe`) 6/6 per stato e fotogrammi, e uguali ai golden appena scritti 6/6; i golden dei due copioni di prima (12/12) si riproducono con gli eseguibili di `master` (provato su Doom). Cosa il terzo copione **non** raggiunge: il passaggio in un teletrasporto (serve il copione `goto` con le coordinate della pedana: non cercate), i colori degli altri giocatori (gioco in rete), `am_overlay` e `am_textured`; un `key` e' sempre un tic con giu' e su insieme, quindi pan e zoom spostano la vista di un passo solo (i fotogrammi 10-13 del copione sono diversi tra loro: provato con i BMP). `Verifica-Completa.sh` esegue ora anche i golden dell'automap (passo 4). **Salvataggi e demo**: nessun salvataggio binario aggiunto al repository (i byte dei file dipendono dall'eseguibile: nei puntatori e nei campi non scritti 32/64 bit e anche riferimento/nuovo differiscono di 8-470 byte, noto); la prova resta `Tools\Verifica\40\Prova-Salvataggi.ps1 -Picks 1 -AllLoads -RefExe` (un punto per scenario scelto dal tic con piu' thinker di settore attivi), rieseguita il 2026-12-18 con Win32 e Win64 di `master` `019cbd52f` contro `DelphiDoom-ref`: **14 stati su 14 con tutti i caricamenti uguali** (Doom 4 stati e 36 caricamenti, Heretic 3 e 27, Hexen 4 e 36, Strife 3 e 27; 126 in tutto), stato prima del salvataggio uguale in ogni scenario; `Prova-Salvataggi.ps1 -Game` va chiamato un gioco per volta (la virgola non separa con `-File`). Le demo del corpus (`a_*.lmp`) non sono state aumentate.

### 4.4 Harness di C17: non compilano, non riallineati

**Aggiornamento (issue #271, 2026-12-15)**: le unit dei banchi **compilano di nuovo** (provate con `dcc32` su un `.dpr` di prova che le aggiunge alle `uses` di `Doom32`, `Heretic32`, `Hexen32` e `Strife32`, Win32 Release): `149\light_parity`, `152\door_parity` (con `DoorFakes` e `OldDoors` di `Tests\Source`), `153\plane_parity`, `154\plat_parity`, `harness\harness_sweep` e `harness_exit`, `harness151\Harness151`, `scripthost\HarnessScriptHost` (e `ScriptHostDump`). I nomi spostati nelle classi stanno in `Tools\Verifica\HarnessCompat.inc` (funzioni con il nome vecchio, dietro `{$IF NOT DECLARED(nome)}`: compilano anche sul codice con le globali). I `harness_save_*.inc` e `Prepara-Patch.ps1` (variante S) usano i nomi delle classi, e le quattro `hook-<gioco>-save.patch` sono rigenerate: si applicano e `Doom32`, `Heretic32`, `Hexen32` e `Strife32` compilano con la patch (provato; nessun programma avviato). **Restano non riallineate** le patch `hook-*` di 149, 152, 153, 154, `harness\hook-*-all\|plane`, `harness151` e `scripthost`, e le varianti H e P di `Prepara-Patch.ps1`: il lato "vecchio" e il punto di aggancio (`T_FireFlicker`, `T_VerticalDoor`... oggi metodi di classi) non esistono piu' come erano; la proposta di cancellarle (sotto) resta valida.

Provati uno per uno in `Doom32` (aggiunti alle `uses` del `.dpr` e poi tolti): `149\light_parity.pas` (`Pstrobe_t`, `Pglow_t`...), `154\plat_parity.pas` (`Pplat_t`, `plattype_e`), `harness\harness_sweep.pas` e `harness_exit.pas` (`players`, `gameaction`, `P_UseSpecialLine`...), `scripthost\HarnessScriptHost.pas` (`thinkercap`, `players`). Gli `harness_save_*.inc` dipendono da `harness_sweep`. Delle patch `hook-*` di 149, 152, 153, 154, `harness`, `harness151` e `scripthost` **nessuna si applica** (percorsi di prima dello spostamento delle cartelle); si applica solo `opengl\hook-gl.patch` (non compilata). Riallineare vuol dire riscrivere le patch di confronti vecchio/nuovo di passi chiusi, il cui lato vecchio e' un commit di prima: **proposta, da decidere con l'utente: cancellarli** (restano nella storia di git).

**Stato dei banchi (issue #271, 2026-12-18)**: dopo la cancellazione di 149, 152, 153 e 154 (decisione dell'utente del 2026-12-15) restano: (1) `Tools\Verifica\harness` con le quattro `hook-<gioco>-save.patch` e `harness_sweep.pas`: **si applicano** (`git apply --check`) e compilano, sono il solo banco vivo (salvataggi, `Prova-Salvataggi.ps1`, passo 6 di `Verifica-Completa.sh`); (2) `Tools\Verifica\harness151` (livelli e lump di #151 e #156, vecchio contro nuovo): **`hook151.patch` non si applica** (percorsi `IdTech1\Base/...` scritti con la barra rovesciata e `.dpr` spostati) e il suo punto d'aggancio (`TLevelLoader.SetupLevel`, `W_ReadLump`) e' oggi una classe; riallineare vuol dire riscrivere il gancio contro un "vecchio" che e' un commit di prima. **Proposta: cancellarlo** (la lettura dei lump e la struttura del livello sono coperte dal corpus di 88 golden, che hasha ogni mobj, settore, lato e linea al primo tic); (3) `Tools\Verifica\scripthost` (#173): le **dieci patch** (`hook-scripthost*.patch` e `hook-save-<gioco>*.patch`) **non si applicano** (stessi percorsi), `HarnessScriptHost.pas` compila ma legge nomi che non esistono piu' come globali; resta di valore `Dump-L1.ps1` con i golden `Tests\Data\ScriptHost\*.registration.golden.txt` (non usa patch; **non rieseguito in questa tornata**) e lo `spike` a 32 e 64 bit. **Proposta: cancellare le dieci patch e gli script che le usano** (`Compila-ScriptHost`, `Confronta*.ps1`, `Genera-Patch`, `HarnessScriptHost.pas`), tenendo `Dump-L1.ps1`, `ScriptHostDump.pas` e `spike`: il livello L2 (ogni funzione `PS_*` chiamata nel motore) e' l'unico che si perde, e va rifatto come DUnitX su `ScriptHost` (476 test) se serve; i salvataggi con lo stato degli script sono coperti da `Prova-Salvataggi` solo in parte (nessun `mapvars`/`worldvars` con script globali). (4) `opengl\hook-gl.patch` si applica; le quattro `hook-gl.pre*.patch` no, ma sono le versioni di prima conservate di proposito. **Cancellati il 2026-12-18 (decisione dell'utente: "Si")**: `harness151` per intero e, di `scripthost`, le dieci patch con gli script che le usano (`Compila-ScriptHost`, `Confronta*.ps1`, `Genera-Patch`, `HarnessScriptHost.pas`); restano `Dump-L1.ps1`, `ScriptHostDump.pas`, `LEGGIMI.md` e `spike`. Restano nella storia di git.

## 5. Decisioni (prese dall'utente il 2026-12-13)

**Tutto e' tutto.** La decisione 2 e' **rifiutata**: `r_clipper` e `r_cliputils` entrano (R3, ondata 5; la unit conserva intestazione e licenza di origine). La decisione 3 e' **rifiutata**: B1, B2, C11, E15, E16 ed E17 sono **riaperte** (B1, B2, C11 con le ondate delle globali; E15-E17 in R2). Attenzione: B1, B2 e C11 sono gia' classi a indirizzo fisso, e spostare il loro stato nel mondo e' stato misurato a +55-60%, oltre il limite del 5%. Le decisioni 1 e 4-7 qui sotto sono accettate come raccomandate.

1. **Facciate storiche.** Raccomando il par. 0.1: nelle fredde il nome resta come delega; in chiusura si toglie se i file chiamanti sono al massimo 5, altrimenti resta, dichiarata. Alternativa "nessuna facciata": qualificare i 608 file chiamanti in passi seriali (piu' 3-4 ondate).
2. **`r_clipper`** (licenza BSL, codice di terzi nel sorgente, E2): non e' tra le esclusioni date. Raccomando di **lasciarlo fuori** (si confronta con l'originale). Il decoder MP3 per `docs\LICENZE.md` e' codice DelphiDoom GPL: **dentro** (in S).
3. **Voci chiuse in precedenza e non riaperte**: B1, B2 e C11 (stato nel mondo: e' gia' in classi a indirizzo fisso, nel mondo costa +55-60%), E15 ed E17 (rami e contesto di colonna nei cicli caldi), E16 (i `.inc` generano i corpi: le routine che contengono si convertono in R2, il generatore resta). Raccomando che **restino chiuse**. E18 (`OPENGL`) resta in #252; E19 (renderer in parallelo) e' una funzione nuova.
4. **E14 (riaperta, assegnata a R1)**: le direttive di gioco di `r_main`, `r_data`, `r_defs`, `r_sky`, `r_hires` sono 130. **70 sono nell'`implementation`** e diventano regole per gioco (forme del par. 10.4 del piano). **29 sono dentro dichiarazioni di tipo** (24 in `r_defs`: campi dei record che esistono per un solo gioco) e 31 in altre dichiarazioni dell'`interface`: non hanno una forma a classi senza cambiare il layout dei record. Raccomando di convertire le 70 e lasciare le 60 di dichiarazione.
5. **Globali.** Raccomando: quelle di **stato** (circa 3100 su 4010: tolte 512 dei testi DEH, 90 delle tabelle, circa 300 `menuitem_t`/`menu_t`) diventano `class var` della classe della stessa unit, nelle ondate 8-11; **testi DEH, tabelle legate per indirizzo (`m_defs`, menu) e `info`/`sounddata` restano dati**. Vanno qualificati i lettori (fino a 551 file).
6. **Stile.** La regola di `CLAUDE.md` vale: metodi delle classi nuove con parametri `A*` e locali `L*`, nomi storici pubblici conservati con `stile-ok`. Raccomando di **seguirla**: conversione, poi rinomina di parametri e locali con script (`Tools\Verifica\Correggi-Stile.ps1`, da verificare), con la parita' provata dai **byte** (`Prova-Costo`) invece che dal testo. Vale se la sonda 2 dell'ondata 0 passa; altrimenti si chiede una deroga e il resto va ai lotti della #260.
7. **Perimetro largo.** Raccomando di tenere dentro OpenGL legacy (F06, coordinata con #177/#248), gli aiuti privati delle `DelphiDoom.*` (P, meccanico) e gli strumenti (S).

## 6. Esito di F12 + A1 (oggetti e giocatore)

**Portate** (una classe `sealed` per unit, metodi statici, nessuna delega, chiamanti qualificati sul posto, parametri `A*` e locali `L*`): `p_mobj` (`TMobjBaseRoutines`), `p_enemy` (`TEnemyBaseRoutines`), `p_user` (`TPlayerThinkRoutines`), `p_pspr` (`TPspriteRoutines`), `p_inter` (`TInteractionRoutines`), `p_aaptr` (`TActorPointerRoutines`), `p_bouncing`, `p_friends`, `p_gravity`, `p_ladder`, `p_mobjlist` (in `TMobjList`), `p_musinfo`, `p_obituaries`, `p_params` (`TMobjParamRoutines`), `p_playertrace`, e le quattro A1 `Engine.World.MinotaurSlam`, `PlayerArtifacts`, `PlayerExtras`, `SpecialRespawn`. **Restano libere** le facciate `P_ConfigureMusInfo` (`p_musinfo`), `P_ConfigureConsole` e `P_Console` (`p_common`).

**Per chi converte dopo (F13, C1)**:
- `@TMobjBaseRoutines.P_MobjThinker` e i puntatori alle azioni (tabelle `info`, `DEH_AddAction`) sono qualificati, senza deleghe: un sito dimenticato non compila.
- **Ordine di inizializzazione**: spostare nella classe dell'interfaccia una routine solo-implementazione porta le unit dei tipi dei suoi parametri nelle `uses` di interfaccia, e questo puo' cambiare in silenzio l'ordine di inizializzazione (qui `tables`, `m_rnd`, `g_game`). Si controlla confrontando l'ordine delle unit nella sezione `.itext` del `.map`; la soluzione e' una classe locale nell'implementazione (`TEnemyLocalRoutines`, `TBouncingLocalRoutines`).
- `Converti-Renderer.ps1 -CallerDirs` riscrive anche le chiamate a un omonimo dichiarato in un'altra unit (qui il `P_MobjThinker` di `Tests.Thinkers.OldList` usato da `Tests.Thinkers.List`).

**Verifica** (Win32 Release, base `e0ccbbc64`, nessun programma eseguito): `Prova-Costo` su `Doom32` e `Heretic32` nessuna routine di dimensione diversa (l'unica voce e' l'informazione di tipo di `TMobjList`, +112 byte per i due metodi di classe, che sposta il codice seguente); istruzioni di nove routine per tic uguali (`Confronta-Routine.ps1`); ordine di inizializzazione invariato; avvisi uguali riga per riga sui progetti compilati.

## 7. Esito di C1 (aritmetica)

**Portate** (una classe `sealed` per unit, metodi statici, nessuna delega, chiamanti qualificati sul posto, parametri `A*` e locali `L*`): `m_fixed` (`TEngineFixedRoutines`, 33), `m_rnd` (`TEngineRandomRoutines`, 15), `tables` (`TEngineTableRoutines`, 6), `p_local` (`TEngineMapBlockRoutines`, 5), `m_cheat` (`TEngineCheatRoutines`, 3 nomi), `doomtype` (`TEngineSmallIntRoutines`, 2). **Resta libera** la facciata `M_ConfigureRandom`. Nessuna routine era `inline` e nessuna lo e' diventata.

**`asm` (A8, A9)**: tolto in due commit a se', dopo la conversione (si annullano da soli). A Win32 `Int64 * Integer` chiama `System.__llmul`: `FixedMul` da 8 a 32 byte, `FixedDiv2` e' ora una chiamata a `TFixedMath.DivideRaw` (un divisore zero da' `EMathCoreException` e non l'eccezione del processore; il vecchio `asm` di `FixedDiv2` e `FixedDiv_fast` sporcava `EBX`). **La misura a coppie non e' stata fatta.**

**Costo** (Win32 Release contro `b6f5943ca`, nessun programma eseguito): dopo la conversione `Doom32` e `Hexen32` nessuna routine di dimensione diversa, `Heretic32` solo `TActorDefFlagReader.TryAdd` (272 -> 268, unit non toccata, oscilla come nel par. 4.2); `Doom32` e `Hexen32` Win64 identici byte per byte; ordine di inizializzazione invariato. Dopo A8 e A9 su `Doom32` cambiano le routine di `m_fixed` e `p_local`.

**Nota per i chiamanti**: in `IdTech1` e `Tests` i nomi di queste unit si scrivono qualificati; le omonime di altre unit (Radix, `Framework`, `Games`, copie `Old*` dei test) non sono state toccate.

**Verifica sullo stato finale**: Win64 identico byte per byte a `b6f5943ca` per `Doom32`, `Heretic32`, `Hexen32`, `Strife32` e `Radix32` (conferma che ogni chiamata si lega alla stessa routine di prima); avvisi uguali per i 14 progetti di gioco compilati nella stessa cartella. **Stile**: le sei unit sono a norma (restavano i soli `S16` dell'`asm`, spariti con A8/A9); i chiamanti conservano le violazioni che avevano (righe minime durante le ondate in parallelo) e le righe lunghe (`S17`, informativa) aumentano.
## 7. Esito del residuo di R1 e R2 (E14, diher, fuzz, `r_hires`)

**Fatto** (2026-12-13): `r_diher` in `TRendererDiher`; `R_InitFuzzTable` (3 copie) in `TRendererColFzDrawers`; `r_hires` a norma con le palette nel profilo; E14 (parte fredda) con `IRendererGameRules` e una classe per gioco. Dettaglio in `IdTech1\Renderer\CLAUDE.md`.

**Resta**: nei corpi la sola direttiva di `R_GetColormap32` (`inversecolormap32` di Doom: calda, lo spostamento costava un caricamento per colonna ed e' stato annullato); intorno a dichiarazioni intere, comprese `R_PointOnSideVanilla` (Doom) e `R_ChangeColormap` (Hexen).

**Verifica**: build e `Prova-Costo`; golden, giochi, test e misura a coppie **non eseguiti**.

## 8. Esito di F13 + A2 (mappa e special)

**Portate** (una classe `sealed` per unit, metodi statici, nessuna delega, chiamanti qualificati sul posto, parametri `A*` e locali `L*`): `p_map` (`TMapBaseRoutines`), `p_sounds` (`TMobjSoundRoutines`), `p_spec` (`TSpecBaseRoutines`), `p_easyslope`, `p_lights` (`TLightRoutines`), `p_genlin` (`TGenLineRoutines`), `w_sprite` (`TSpriteTextureRoutines`), `p_ceilng` (`TCeilingRoutines`), `p_adjust`, `p_affectees`, `p_bridge`, `p_easyangle`, `p_easywind`, `p_levelinfo`, `p_scroll`, `p_secnodes`, `p_setup` (`TSetupBaseRoutines`), `p_switch` (`TButtonRoutines`) e gli adattatori A2 `Engine.Door|Ceiling|Plat|Floor.Thinker`, `World.SectorSearch`, `World.FrictionPushers`, `World.SilentTeleport`, `Generalized.Rules`. **Restano libere** le facciate `W_ConfigureSpriteTextures` e `W_ConfigureSpritePatches` (composition root).

Dove le firme delle routine solo-implementazione usano tipi che non sono nelle `uses` di interfaccia (`p_bridge`, `p_scroll`, `w_sprite`, `p_easyslope`) c'e' una seconda classe `T*Local` nell'implementazione.

**Verifica** (Win32 Release, nessun programma eseguito): `Prova-Costo` su `Doom32` e `Heretic32` fra la base `b6f5943ca` e il ramo dopo lo stile: tre dimensioni diverse in `Doom32` e due in `Heretic32`, che sono dati spostati dopo una routine (`w_sprite`, `r_camera`) e `TActorDefFlagReader.TryAdd` +4 (gia' vista nella sonda del par. 4.2); ordine di inizializzazione invariato; nessun avviso nuovo.

## Misura del 2026-12-14: A8 e le luci morbide di A9 annullati

Con `-timedemo` su Doom (coppie, eseguibile di `8b2076c32` contro `master`): con tutte le conversioni +7,8% a 32 bit e +9,2% a 8 bit; annullati `4f0d16d5e` (`ASM_CalcFactor` in `r_softlights`) e `048f107cc` (`m_fixed` in Pascal) si torna a **+0,0%** in entrambi. La conversione a classi non ha costo misurabile; `r_mmx` e `p_local` in Pascal restano. **A8 e la parte di A9 sulle luci morbide restano aperte**: il Pascal attuale e' troppo lento. Heretic, Hexen e Strife non sono misurati: l'eseguibile di riferimento non completa la demo.
### Ricerca di una forma Pascal alla pari (2026-12-14): nessuna; applicata la migliore ai prodotti, da misurare

Programma di misura a console fuori dal repository (dcc32 35.0, `{$O+,Q-,R-}`, i7-11800H, varianti alternate 400 volte, minimo; due giri di operandi). Parita' al bit con l'`asm` di `FixedMul`, `MulDiv8/16/256`, `Mul88`, `Mul8`, `IntMul`, `IntegerMul`, `IntegerOfMul` e `FixedInt` provata su 576 coppie limite e 40 milioni di coppie casuali (0 differenze).

**Cosa fa dcc32 con `Int64`**: `cdq`/`push`/`push`/`cdq`/`call System.__llmul`, poi `shrd`/`shr`; nessuna forma `Int64` o `UInt64` provata da' un `imul` solo. Con l'`asm` il chiamante fa `call` + `imul` + `shrd` + `ret`.

`FixedMul` (ns per chiamata; `somma` = chiamate indipendenti, `catena` = ogni prodotto usa il precedente, `ciclo` = ciclo da renderer con due prodotti e piu' valori vivi):

| Variante | somma | catena | ciclo | istruzioni del ciclo |
|---|---|---|---|---|
| `asm` | 0,66 | 1,84 | 1,62 | 56 |
| Pascal annullato (`__llmul`) | 2,21 | 3,33 | 5,02 | 56 + libreria |
| `Int64` `inline` | 2,17 | 3,45 | 4,58 | 71 + libreria |
| `UInt64` e correzione del segno | 2,50 | 3,82 | 5,53 | - |
| 3 `imul` a 32 bit, chiamata | 1,53 | 2,05 | 3,50 | - |
| 3 `imul` a 32 bit, `inline` | 1,38 | 2,06 | 2,41 | 86 |
| 3 `imul`, `inline` con `Word()` e un locale (la migliore) | 1,34 | 2,02 | 2,11 | 77 |
| meta' lette dalla memoria, `inline` | 1,33 | 3,06 | 2,64 | - |
| x87 con costante magica | non esatta (doppio arrotondamento) | | | |

Rapporto della migliore con l'`asm`: 2,0 volte (somma), 1,09 (catena), 1,30 (ciclo). La forma, per un'eventuale ripresa (`LLow := Word(ALeft)`):
`SmallInt(LongWord(ALeft) shr 16) * ARight + LLow * SmallInt(LongWord(ARight) shr 16) + Integer(LongWord(LLow) * Word(ARight) shr 16)`.

Divisioni (`FixedDiv2` e `ASM_CalcFactor`, ns per chiamata, divisore fino a 2^24; dividendo non maggiore del divisore):

| Variante | `FixedDiv2` | `ASM_CalcFactor` |
|---|---|---|
| `asm` (`idiv` 64/32) | 1,31 | 1,31 |
| Pascal annullato | 5,48 | 5,69 |
| `__lldiv` `inline` | 3,74 | 4,19 |
| `Trunc` dell'x87 | 5,03 | 5,47 |
| due `div` a 32 bit se il dividendo sta in 16 bit | 1,31 / 4,02 oltre | 1,33 / 4,32 oltre |
| x87 con costante magica e correzione col resto a 32 bit | 1,54 | 1,90-1,99 |

L'ultima e' esatta solo per dividendo e divisore positivi (`q := PInteger` di `a / b * 65536.0 + 6755399441055744.0`; se `(a shl 16) - q * b < 0` allora `Dec(q)`): sugli operandi misurati da' le stesse somme dell'`asm`, senza la prova sui limiti; `FixedDiv2` avrebbe in piu' la gestione del segno.

**Dominio di `ASM_CalcFactor`**: le due `div` a 32 bit sono alla pari solo con il dividendo sotto 2^16, e il motore va oltre. Il dividendo e' `|depth - scale|` e `depth` e' una scala 16.16 (`r_zbuffer`: `FRACUNIT / dc_iscale * FRACUNIT`; `DEPTHBUFFER_NEAR` = `$3FFF * FRACUNIT`): 2^16 e' la scala 1,0, e il limite (`dbdmin`, `dbdmax` = differenze di `projectiony / tz`) la supera per le luci vicine. Quanto spesso in una partita non e' misurato.

**Esito della ricerca**: nessuna variante e' alla pari dell'`asm` su tutto il dominio (vedi sotto per cio' che e' stato applicato dopo); `ASM_CalcFactor` resta com'e', A8 e le luci di A9 restano aperte. Non provato sul gioco: la forma a 3 `imul` costa da un quinto a un terzo del sovraccarico di `__llmul` nei cicli misurati e potrebbe stare sotto il 5% su `-timedemo`, ma ingrandisce i cicli dei circa 700 punti che chiamano `FixedMul`; provarla richiede di decidere che basta il limite del 5% invece della parita'. `FixedInt` (`SmallInt(LongWord(x) shr 16)`, `inline`) e' esatta ma non e' stata misurata da sola.

**Applicata la forma a 3 `imul` (2026-12-14, da misurare sul gioco)**: la soglia del progetto e' il 5% su `-timedemo`, non la parita' sul singolo calcolo. A Win32 `FixedMul`, `FixedMulShl3/4/5/8/10/14`, `FixedMul88`, `FixedMul8`, `FixedIntMul`, `IntFixedMul` e `FixedInt_FixedMul` sono Pascal `inline` in `m_fixed` (Win64 invariato); restano in `asm` `FixedMulDiv8/16/256` (servono 4 `imul`, non misurati), `FixedInt`, le divisioni e `ASM_CalcFactor`. Nei quattro giochi software non resta nessuna `call` a `FixedMul`. Commit a se': se la misura supera il 5% si annulla da solo. Parita': `Tests\DelphiDoom.Tests.AsmParity` (unit `EngineFixed`, stesse impronte di `asm.golden.txt`; compilata, **non eseguita**) e un programma di verifica fuori dal repository con la `m_fixed` del motore (0 differenze su 576 coppie limite e 40 milioni casuali, chiamante con `{$Q+}{$R+}`).

**Interruttore `DD_PASCAL_FIXED` (2026-12-18, #276: l'utente accetta un Pascal piu' lento, ma vuole sapere di quanto prima di decidere).** Le misure nella VM non valgono: si fanno sull'ospite fisico con il pacchetto di `Tools\Verifica\Prepara-Pacchetto-Misure.ps1` (sotto). Il simbolo, dato solo alla build di misura, mette a Win32 il Pascal al posto dei 7 blocchi `asm` di `m_fixed` e di quello di `r_softlights`; **senza il simbolo il testo preprocessato e' quello di prima** (`{$IF DEFINED(CPUX86) AND NOT DEFINED(DD_PASCAL_FIXED)}` davanti a ogni `asm`; Win64 invariato).

- Forme a Win32 (le migliori delle prove sopra, esatte su tutto il dominio): `FixedMulDiv8/16/256` con 4 moltiplicazioni a 32 bit `inline` (i due termini incrociati shiftati a parte, con `sar` scritto come `shr` del valore spostato di 2^31, piu' il riporto dei due resti); `FixedInt` `SmallInt(Cardinal(x) shr 16)` `inline`; `FixedDiv2`, `FixedDiv_fast` e `FixedDivLW` con un `idiv` a 32 bit se il dividendo sta in -32768..32767 (stesso quoziente e stesse eccezioni dell'`idiv` 64/32), altrimenti `TFixedMath.DivideRaw` (`__lldiv`; dove l'`idiv` sollevava solleva `EMathCoreException`, come a Win64); `ASM_CalcFactor` = `FRACUNIT - FixedDivLW` `inline`.
- Come si compila: `Tools\Compila-Interbloccato.ps1 -Progetti Doom32 -Define DD_PASCAL_FIXED -Etichetta pascal` (il simbolo va a `dcc` con la variabile d'ambiente `DCC_Define`, che il `.dproj` completa con `DOOM;RELEASE...`; eseguibile, `.map` e `.dcu` in `bin|dcu\Win32\Release-pascal\...`, log in `logs\pascal`). La cartella dei `.dcu` separata e' necessaria: `dcc` decide cosa ricompilare dalle date, non dai define.
- **Identita' senza il simbolo** (Win32 Release, `Prova-Costo.ps1` contro la build della base `019cbd52f`): Doom32, Heretic32, Hexen32 e Strife32 con **0 routine di dimensione diversa** e nessuna routine di `m_fixed` o `r_softlights` con byte diversi; restano 10-15 routine con 8-9 byte diversi in altre unit (il rumore del par. 4.2). Al primo confronto Hexen32 aveva `R_VisSlopeFromSubsector` +4 byte: una seconda build dello stesso albero torna a 3928 (oscillazione, come `TActorDefFlagReader.TryAdd`). Avvisi uguali riga per riga tra build normale e variante.
- **Parita' con il simbolo**: `Tests\DelphiDoom.Tests.AsmParity` (unit `EngineFixed`, 41 -> 48 test: le sette routine e il fattore della luce contro l'`asm` copiato negli oracoli, 1 milione di coppie per i prodotti e 100000 per le divisioni, stesse impronte di `asm.golden.txt`): 48 su 48 a Win32 con `DD_PASCAL_FIXED`, a Win32 normale e a Win64. Nella build normale `FixedDiv2` e `FixedDiv_fast` dell'`asm` del motore non si possono chiamare da un test (scrivono `EBX` senza salvarlo e il chiamante si guasta: visto, 2 test falliti prima della guardia), quindi li' i due test passano senza confronto. Golden del corpus con gli eseguibili della variante (`Confronta-Golden.ps1 -Exe`, Doom32, Heretic32, Hexen32 e Strife32, 44 voci, modi 8 e 32, stato e fotogrammi): **88 su 88 uguali**.
- **Misura**: da fare sull'ospite con `Tools\Verifica\276\Misura-Assembler.ps1` (dentro il pacchetto): coppie asm/Pascal sui quattro giochi, modi 8 e 32, rallentamento delle mediane e dei minimi; la misura rumorosa e' etichettata, non rifiutata. Se l'utente accetta il costo, il passo successivo e' togliere l'`asm` e il simbolo insieme.

## 9. Esito di F09 (`d_delphi`)

**Portate**: i 107 nomi delle routine libere di `IdTech1\Common\d_delphi.pas` sono metodi statici di `TDelphiRoutines` (classe `sealed`, stessa unit, parametri `A*` e locali `L*`, documentati; l'`asm` e' rimasto nei metodi, per la misura del par. 4.1). `fmask` e' un metodo `strict private` della stessa classe e `BufferUtf16ToAnsi` un metodo privato di `TDStrings`: in `d_delphi` non restano routine libere diverse dalle deleghe. I nomi storici restano tutti nell'interfaccia come deleghe di una riga (facciata).

**Deleghe `inline`: scartate.** Su `Doom32` Win32 cambiano il codice dei chiamanti (dimensione diversa: 434 routine con tutte `inline`, 253 con le sole calde; 217 con i soli shift, 33 con le sole copie di memoria), e le routine con array aperto non possono essere `inline` (E2439). Senza `inline` i chiamanti non cambiano di un byte di dimensione.

**Calde qualificate**: shift, `memcpy`/`memmove`/`memset*`, `ZeroMemory`, `FillDWord`, `pDiff`, `incp`, `IsIntegerInRange`, `GetIntegerInRange`, `ibetween`, `MinI`, `MaxI` e `intval` sono chiamate come `TDelphiRoutines.X` in `IdTech1` fuori da `OpenGl` (187 file, 1226 chiamate su 1162 righe). `OpenGl` (F06 in parallelo), `Framework` e `Tests` usano il nome storico: una chiamata in piu' per chiamata, mai nei cicli dei renderer software.

**Per chi chiude (ondata 7)**: le deleghe con al piu' 5 file chiamanti si possono togliere; le altre restano (`printf`, `itoa`, `strupper`, `memfree`...). La delega di una routine con array aperto (`sprintf`, `sfmt`, `printf`, `fprintf`) costa una chiamata in piu', come le altre.

**Verifica** (base `da498a63d`, nessun programma eseguito; confronto con build pulite di `Strife32`, `Radix32`, `SpeedHaste32` e dei quattro GL, piu' `Doom32` e `Hexen32` a Win64: nessuna chiamata passa da RTL/Windows a `d_delphi`; avvisi identici su sette programmi; in `Radix32` tre routine di unit che non usano `d_delphi` oscillano di 4 byte). `Controlla-Rebinding` segnala 48 voci B, false: i nomi erano gia' nell'interfaccia di `d_delphi` o sono i campi `FSize`. Le suite sono compilate (solo Win32), non eseguite. A Win32: `Prova-Costo` su `Doom32`, `Heretic32`, `Hexen32` nessuna routine di dimensione diversa dopo la qualifica (dopo lo stile la sola `TActorDefFlagReader.TryAdd` +4, gia' vista); confronto delle destinazioni di tutte le `call`/`jmp` rel32 per nome di routine: ogni chiamata va alla stessa routine di prima (le poche differenze sono byte di dati dentro i corpi di `r_wall32`, non chiamate). **Stile**: `d_delphi` ha solo `S16` (l'`asm` conservato) e righe lunghe; i chiamanti qualificati conservano le violazioni che avevano.

## 10. Esito di F06 (OpenGL legacy)

**Stato di #177**: le fette 1-13 sono fatte; `gl_setup` e `gl_slopes`, lasciate fuori li' per motivi di costo, sono entrate qui (la forma a metodi statici non aggiunge chiamate). Nessuna unit dell'area e' stata esclusa.

**Portate** (circa 200 metodi statici, una classe `sealed` per unit, chiamanti qualificati sul posto, parametri `A*` e locali `L*`): `gl_ambient`, `gl_automap`, `gl_clipper`, `gl_lightmaps`, `gl_lights`, `gl_main`, `gl_misc`, `gl_models`, `gl_render`, `gl_setup`, `gl_shadows`, `gl_sky`, `gl_slopes`, `gl_tex`, `gl_voxels`, `mdl_script`, `mdl_script_functions`, `mdl_script_model`, `mdl_script_proclist`. `gl_setup`, `gl_voxels` e `mdl_script` hanno una seconda classe `T*LocalRoutines` nell'implementazione.

**Restano libere**: `gld_Configure*`/`GL_Configure*` (composition root), i quattro accessori di `gl_render` usati solo da `Composition` (`gld_SceneItemSizes`, `gld_SceneDrawList`, `gld_LightTable`, `gld_FlatCollector`), le deleghe `I_ShutDownGraphics`, `I_SetPalette`, `I_FinishUpdate` e `I_ReadScreen32` di `gl_main` (gemello software in `i_video`, scelte dalla `uses`) e `DoomMain` (lo chiamano i `.dpr`).

**Verifica**: solo build e controlli statici; giochi, test, golden e flusso GL **non eseguiti**. Harness: la patch di prima e' `hook-gl.pre266.patch`.

## 11. Esito dell'ondata 7 (chiusura delle deleghe)

**Fatto**: delle deleghe di una riga rimaste in `IdTech1` sono state tolte quelle con al massimo 5 file chiamanti (**520** nomi per unit), con i chiamanti qualificati sulla classe in `IdTech1` e `Tests`; ne restano **553**, elencate con il motivo in [FACCIATE.md](FACCIATE.md) (indirizzo 200, stringa 155, omonimia 115, piu' di 5 chiamanti 35, callback 27, patch e harness di `Tools\` 21). Sette nomi degli script restano perche' gli harness di `Tools\Verifica\scripthost` li cercano con `{$IF DECLARED}`.

**Differenza dalle ondate di area**: sono state tolte anche le deleghe `*_Configure*` chiamate solo dal composition root (regola dei 5 file); le routine `*_Configure*` mai convertite (per esempio `gld_Configure*`, `W_Configure*`) restano facciate.

**Verifica** (base `cff644ad8`, nessun programma eseguito): 34 programmi e 53 suite a Win32, gli 8 giochi e `ddc_*` a Win64, `Doom32` in Debug, 0 errori e stesso numero di avvisi della base progetto per progetto. `Prova-Costo` con `-Classes TNessuna` su `Doom32` e `Radix32`: nessun chiamante cambia dimensione; restano `V_ShrinkFlatTo64x64` +4 byte (una coppia `push eax`/`pop eax` del compilatore intorno al caricamento di un RTTI, sorgente invariato) e l'oscillazione di un `TList<>.ExtractItem` in `Radix32`. Suite, giochi e golden **non eseguiti**. Lo stile non aumenta per nessuna regola e unit (solo S17, informativa: +33).

**Seguito (#273, 2026-12-15)**: tolte altre 91 deleghe (25 con piu' di 5 chiamanti, 50 omonimi in copie isolate o di un altro gioco, 16 citate da `Tools\`), ne restano **462**; dettaglio e nomi in [FACCIATE.md](FACCIATE.md). Cinque nomi (`G_InitNew`, `R_NameForSideTexture`, `R_InitMobjTranslation`, `S_StartSequence`, `Z_Malloc`) si tolgono dopo l'integrazione dei rami di `p_saveg`/`sv_save`. Verifica: build pulite dei 10 giochi, `ddc` e i quattro `ddc_*`, `Speed32`, `DD_IDE` a Win32 e Win64 e di 24 suite a Win32, 0 errori e avvisi uguali alla base progetto per progetto; `Prova-Costo -Classes TNessuna` su `Doom32`, `Heretic32` e `Radix32` (base e nuovo da build pulite): l'unica routine di dimensione diversa in `Doom32` e `Heretic32` e' `TScriptOverlayImports.OVR_Drawer` 24 -> 216, solo apparente (la dimensione e' la distanza dal simbolo seguente, che era la delega tolta; disassemblate, le 6 istruzioni del corpo sono uguali); in `Radix32` anche `RX_InitActors` +4 byte (fredda: un registro scelto diversamente dopo la chiamata diretta a `Info_GetMobjName`) e +4 in unit non toccate (`TNetTicSync.TryReceivePacket`, `TRadixSpritePart.Build`; nei giri intermedi `TList<>.Extract*`, `TryAdd`, `ShapeOf`, `TryReadFile`). `Controlla-Defs` sui 10 giochi: **`soft_fullscreen` PICCOLA in `GLDoom32`, `GLHeretic32`, `GLStrife32`** (la tabella scrive 4 byte nel `fullscreen` da 1 byte di `doomdef` e cancella `displayendscreen`): non viene da questo lavoro (`doomdef` e `m_defs` non toccati, i due simboli stanno nella stessa unit), resta aperto nella #273. `Controlla-Rebinding -Base 2f4d89600`: 159 A e 0 B, false per costruzione (nessuna routine e' stata spostata: erano gia' metodi, e' sparita solo la delega; un nome nudo nel corpo di un metodo legava gia' al membro della classe). Suite, giochi e golden **non eseguiti**.

**Seguito (#273, parte 2, 2026-12-15)**: censimento rifatto con il compilatore (deleghe marcate `deprecated`, build Win32 di 42 progetti, un `W1000` per sito, riga per riga chiamata / `@Nome` / valore procedurale): 457 deleghe per unit (397 nomi) piu' 11 a firma lunga, 468 in tutto; tolte **229** per unit (194 nomi: i cinque nomi dei salvataggi, 158 di `IdTech1`, 23 di `d_delphi`, le 8 a firma lunga non prese per indirizzo), restano **239** (214 nomi), tutte con un vincolo vero (indirizzo 200, callback 15, array aperto 8, omonimi della RTL 6, omonimi voluti scelti dalla `uses` 10); tabella in [FACCIATE.md](FACCIATE.md). Chiamanti qualificati sul posto: con `Togli-Deleghe.ps1` dove il nome e' unico, solo sui siti del compilatore per `d_delphi` e per i nomi con omonimi. Verifica (base `97111ffb5`, nessun programma eseguito): 44 progetti a Win32 (10 giochi, `ddc` e i quattro `ddc_*`, `Speed32`, `ParityTool`, Launcher, DD_IDE, DD_Tools, 24 suite) e gli 8 giochi, `Radix32`, `SpeedHaste32` e i quattro `ddc_*` a Win64: 0 errori e avvisi uguali alla base progetto per progetto (stesso insieme per file, codice e testo; base Win64 e delle suite `Thinkers` e `ScriptHost` costruita a parte da `97111ffb5`). Le patch di `Tools\Verifica` si applicano (`git apply --check`) esattamente come alla base (5 si', 16 no gia' prima). `Prova-Costo -Classes TNessuna` su `Doom32`, `Heretic32`, `Radix32` (base e nuovo da build pulite): in `Doom32` nessuna routine di dimensione diversa; in `Heretic32` solo `TAmbientSoundRoutines.P_AmbientSound` 452 -> 2100, apparente (il simbolo seguente era la delega tolta; disassemblate, le istruzioni fino ai due `ret` sono uguali, tolta la tabella di salto del `case` scritta in mezzo al codice, che ha 6 indirizzi assoluti diversi perche' la routine si e' spostata); in `Radix32` +4 in `TAcsTokenizer.DoInclude` e `TList<TActionEntry>.Extract`, unit non toccate (oscillazione gia' vista). `Controlla-Rebinding -Base 97111ffb5`: 363 A e 2 B, false (le B sono `P_StartACS` e `S_StartSequence` chiamati dentro metodi della propria classe). `Controlla-Defs` su `Doom32`, `Heretic32`, `Radix32`: nessuna variabile piccola. Stile (`-Completo` contro la base): 0 aumenti per unit e regola, 16 violazioni in meno. Suite, giochi e golden **non eseguiti**.

**Seguito (#273, parte 3, 2026-12-16)**: tolte **195** delle deleghe prese per indirizzo (tabelle degli script, console, `outproc`, azioni DeHackEd, armi di Radix, `SH_ScoreTable`): i siti prendono `@TClasse.Metodo` di metodi `static` con la firma della delega (censimento `Tools\Verifica\273\Censisci-Indirizzi.ps1`); restano 5 (`TH_InterpretACS`, confrontata in `p_saveg`; le quattro `Is*InRange` di `d_delphi`), 44 in tutto nel conteggio della parte 2. La tabella delle opzioni di `m_defs` ha ora variabili tipizzate, controllate dal compilatore (`{$TYPEDADDRESS ON}`) e da `TEngineConfigurationRows`. Dettaglio in [FACCIATE.md](FACCIATE.md). Verifica (base `e86abd60b`, nessun gioco eseguito): i 10 giochi e i quattro `ddc_*` a Win32 e Win64, 12 suite a Win32 (851 test verdi); avvisi di `Doom32` e `GLDoom32` uguali alla base; `Prova-Costo` su `Doom32` e `GLDoom32`: di dimensione diversa solo routine fredde della configurazione; `Controlla-Defs` 0; `Controlla-Rebinding` 0 B.

## 12. Esito dell'ondata 8 (variabili globali del renderer)

**Portate** 483 delle 619 dichiarazioni di unit in `IdTech1` `r_*.pas` (una riga per ramo condizionale): sono `class var` della classe che la unit aveva gia'; classi nuove solo dove mancava (`TRendererColormapsState`, `TRendererDefsState`, `TRendererFlatInfoState`, `TRendererLightsState`) e, per lo stato di sola implementazione senza classe locale, `TRenderer*Data` (`TRendererDataState` in `r_data`). Lettori qualificati in `IdTech1` (compresi i `.inc` e `OpenGl`), `Tests` e negli shim; le variabili `PProcedure` usate come istruzione si chiamano con `()`.

**Restano dati** 136:

| Motivo | N | Quali |
|---|---:|---|
| legate per indirizzo (`m_defs`, menu, `Configuration.Locations`, `GlConfiguration.Locations`) | 49 | impostazioni video, interpolazione, lightmap, voxel, luci, `screenblocks`, `detailLevel`, telecamera, `force_num*renderingthreads*` |
| interfacce, stringhe e array dinamici: una `class var` gestita aggiunge un class destructor e cambia l'ordine di rilascio | 47 | i riferimenti ai servizi iniettati con `R_Configure*`, `fl_text`, `sort_items` |
| inizializzate a un valore diverso da zero (una `class var` non ha inizializzatore) | 32 | `validcount`, `HEIGHTBITS`, `HEIGHTUNIT`, `WORLDBITS`, `WORLDUNIT`, `aprox_black`, `aprox_red`, `monitor_relative_aspect` e simili |
| nominate in un `.inc` incluso anche da routine che hanno una locale con lo stesso nome (qualificarle legherebbe la routine multithread alla variabile di unit) | 8 | `dc_source32`, `ds_source32`, `ds_size`, `ds_scale`, `ds_xfrac`, `ds_yfrac`, `ds_xstep`, `ds_ystep` |

Le inizializzate esplicitamente a zero (`= nil`, `= 0`) sono portate e passano da `.data` a `.bss`: gli indirizzi dei dati si spostano, quindi `Prova-Costo` segnala byte diversi quasi ovunque. La prova usata confronta routine per routine e accetta un operando diverso solo se punta allo stesso simbolo (o sempre alla stessa coppia di indirizzi per le variabili senza nome nel `.map`).

**Costo** (Win32 Release contro `e3e012dbd`, `build clean`, `Doom32`, `Heretic32`, `Hexen32`, `Strife32`, `GLDoom32`): da 1 a 7 routine di dimensione diversa, da -28 a +12 byte: `R_StoreWallRange` e `R_StoreWallRange_DBL` (l'`or` tra un booleano `class var` e un altro usa un salto invece di `or al,[mem]`), `R_DrawThingVoxel`, `R_DrawVisSpriteLight`, `R_FindPlane`, `R_SetupFrame`, `R_ChangeColormap` (registri e forma del ciclo). Colonne e span: dimensioni invariate. Misura a coppie **non eseguita**.

## 13. Esito dell'ondata 9 (variabili globali di `g_game`, `d_main`, `doomstat`, `doomdef`)

**Portate** 251 delle 594 dichiarazioni di unit (quattro giochi, `g_demo` di Hexen compreso, una riga per gioco e per ramo): stato dell'interfaccia in `TGameSession` (`g_game`), `TMainRoutines` (`d_main`), `TGameDemoRoutines` (`g_demo`), `TGameStatState` (`doomstat`) e `TGameDefState` (`doomdef`); stato di sola implementazione in `TGameSessionData` e `TGameDemoData`. Lettori qualificati in `IdTech1` (compresi `.inc` e `OpenGl`), `Tests` e shim. `NUMKEYS` ora e' dichiarata prima di `TGameSession`.

**Restano dati** 343. Un nome di interfaccia si porta solo se si puo' portare in tutti i giochi che lo dichiarano (i lettori comuni di `Base` hanno un testo solo).

| Motivo | N | Quali |
|---|---:|---|
| legate per indirizzo (`m_defs`, menu, `Configuration.Locations`, `GlConfiguration.Locations`, `Script.Keyboard`) | 266 | comandi di tastiera, mouse e joystick, `usemouse`/`usejoystick`, opzioni di ricerca e autoload, `SCREENWIDTH`, `SCREENHEIGHT`, `fullscreen`, `zaxisshift` e simili |
| stringhe e interfacce | 50 | `demoname`, `savename`, `savedescription`, `basedefault`, `EndLumpName`, i servizi dati con `*_Configure*` |
| inizializzate a un valore diverso da zero | 27 | `gamemode`, `gameversion`, `wipegamestate`, `p_initialbullets`, `usearti`, `MAX_MANA`, `forwardmove`, `sidemove`, `angleturn`, `weapon_order_table` |

**Costo** (Win32 Release, build pulite, contro `4f34e9f52`: `Doom32`, `Heretic32`, `Hexen32`, `Strife32`, `GLDoom32`, `Radix32`, `SpeedHaste32`; confronto del par. 12): di dimensione diversa solo `D_DoomMain` (da +4 a +8 byte), `IdentifyVersion` in Hexen (-4), `TEngineVoxelFileSource.TryReadFile` in Doom (+4), `TActorDefFlagReader.TryAdd` in Heretic (+4, oscillazione gia' vista) e `RX_InitActors` in Radix (-4). Nessuna routine per tic, colonna o span cambia dimensione. Ordine di inizializzazione delle unit (sezione `.itext` dei `.map`) invariato in tutti e sette.

Differenze di byte non spiegate dal confronto, controllate con `Disassembla-Routine.ps1`: `R_VisSlopeFromSubsector`, `R_3dVisplaneFromSubsector` (renderer, per fotogramma) e `RX_CollectState` hanno sorgente invariato, stesso numero di istruzioni e una sola istruzione scambiata con la vicina; `D_CheckCommonParams` e `D_DoomMain` mostrano la forma `setg al` + `mov` al posto di `setg [mem]` per i booleani `class var`. Le altre sono in decodificatori, `TList<>.Extract`, clipper e conversioni (rumore del par. 4.2). Il confronto si ferma alla prima differenza di ogni routine: il resto di quelle routine non e' verificato dagli indirizzi. Misura a coppie **non eseguita**.

## 14. Esito dell'ondata 10 (variabili globali di HUD, barre, finali, automap e menu)

**Portate** 486 delle 1072 dichiarazioni di unit (`am_map`, `am_textured`, `hu_stuff`, `f_wipe`, `mn_screenshot` e, per gioco, `m_menu`, `st_stuff`/`sb_bar`, `st_lib`, `in_stuff`/`wi_stuff`, `f_finale`, `f_fade`; una riga per gioco e per ramo): stato dell'interfaccia nella classe che la unit aveva gia' (`TScreenshotMenuState` per `mn_screenshot`), stato di sola implementazione nella classe locale quando e' dichiarata prima delle variabili, altrimenti in `T*Data` (`TAutomapData`, `TAutomapTexturedData`, `TWipeData`, `TStatusBarData`, `TFinaleData`...). Lettori qualificati in `IdTech1` (compresi `OpenGl`, `Radix` e `Speed`).

**Restano dati** 586. Un nome di interfaccia si porta solo se si porta in tutte le unit omonime che lo dichiarano.

| Motivo | N | Quali |
|---|---:|---|
| tabelle | 386 | `menu_t`, `menuitem_t`, `cheatseq_t`, forme dell'automap, `mapnames*`, `chat_macros`, `player_names`, `castorder`, `anims`, `epsd*animinfo`, `lnodes` |
| stringhe, interfacce, array gestiti | 81 | `messageString`, `savegamestrings`, i testi dei finali, `exitpic`/`enterpic`, i servizi dati con `*_Configure*` |
| legate per indirizzo | 64 | `m_defs` (mouse, automap, HUD), valori puntati dai widget della barra (`st_statusbaron`, `tallnum`, `faces`, `keys`, `keyboxes`, `curpos`, `inv_ptr`, `SB_state`), tasti `AM_*KEY`, `mn_screenshotbuffer` |
| inizializzate a un valore diverso da zero | 49 | `stopped`, `leveljuststarted`, `lastlevel`, `sspatch`, `st_palette`, `sb_gamma`, `intertime`, `fogdensities` e simili |
| classe diversa per gioco | 6 | `WIPESCREENWIDTH`, `WIPESCREENHEIGHT`, `w_screen32`: `gl_main` e `GlFrameEnder` li prendono da `f_wipe` o `f_fade` secondo la `uses` |

Il `@` passato a una routine e non conservato (``, ``, ``, i widget `w_*`) non e' un legame: quelle variabili sono portate. `LTarget` di `AM_drawFline`, dentro il ramo `{$ELSE}` di una routine, e' una locale ed e' rimasta tale.

**Costo** (Win32 Release, build pulite, contro `b6b236bc3`: `Doom32`, `Heretic32`, `Hexen32`, `Strife32`, `GLDoom32`, `Radix32`, `SpeedHaste32`; confronto del par. 12): di dimensione diversa solo `fillLeftFlatTriangle` e `fillRightFlatTriangle` di `am_textured` (-4: cornice sullo stack piu' piccola di 4 byte, stesso numero di istruzioni; per triangolo dell'automap con texture), `M_Responder` in Doom, Strife, Radix e Speed (+4; fra le istruzioni cambiate `sete al` + `mov` per i booleani `class var`, il resto del disassemblato non e' confrontabile per la tabella dei salti in mezzo al codice) e le oscillazioni di 4 byte in routine non toccate (`V_ShrinkFlatTo64x64` in Strife, `TNetTicSync.TryReceivePacket` e un `TList<>.Extract` in Radix). `GLDoom32` nessuna. Nessuna routine per tic, colonna o span cambia dimensione. Ordine delle unit in `.itext` invariato. Confronto degli operandi: restano 14-21 routine per programma non spiegate, delle quali nelle unit toccate solo `WI_UpdateShowNextLoc` (`setl al` + `mov`) e `M_Responder` in Heretic e Hexen (stessa forma, dimensione uguale per l'allineamento; voci della tabella dei salti del `case` spostate di un byte); le altre sono decodificatori, `TList<>.Extract` e conversioni (rumore del par. 4.2). Il confronto si ferma alla prima differenza di ogni routine; `M_Responder` e le due di `am_textured` sono escluse perche' di dimensione diversa. Misura a coppie **non eseguita**.

**Prova sul testo**: tolte le qualifiche di classe, le unit cambiate in `IdTech1` differiscono dalla base solo per le dichiarazioni spostate e per le sei chiamate a variabili procedurali, ora con `()`; nessun nome portato ha un omonimo in un'altra unit della `uses` dei lettori, ne' un `{$IF DECLARED}`.

## 15. Esito dell'ondata 11 (variabili globali di logica, avvio, video, audio, wad, deh, OpenGL, Radix, Speed e script)

**Portate** 672 delle 1254 dichiarazioni di unit dell'area (una riga per gioco e per ramo): `p_*`, `udmf_*`, `po_man`, le regole per gioco, `i_*`, `s_*`, `v_*`, `w_*`, `deh_main`, salvataggi, `d_delphi`, OpenGl `Legacy`, `Radix`, `Speed`, `ScriptEngine`. Stato dell'interfaccia nella classe che la unit aveva gia'; stato di sola implementazione nella classe locale quando e' dichiarata prima delle variabili e dei tipi che usano; altrimenti classe nuova `T*State` (interfaccia) o `T*Data` (implementazione). Lettori qualificati in `IdTech1`, `Tests` e negli shim delle suite `Rules` e `OpenGl`.

**Restano dati** 582 dell'area:

| Motivo | N |
|---|---:|
| stringhe, interfacce, array gestiti (una `class var` gestita cambia l'ordine di rilascio) | 192 |
| inizializzate a un valore diverso da zero | 165 |
| legate per indirizzo (`m_defs`, menu, `Configuration.Locations`, `RegisterExtraKey`, stringhe DEH) | 158 |
| tabelle (`tables`, `info`, `info_h`, `sounddata`, `sounds`, `d_items`, `p_pspr_h`, voci di menu) | 44 |
| ganci di sistema (`WindowsCrashLogger`, `Parity.MemoryZeroing`) | 10 |
| nome con piu' significati, classe diversa secondo la `uses` (`NATIVEWIDTH`, `NATIVEHEIGHT`, `fixstallhack`) o omonime con altro motivo | 8 |
| `threadvar` | 3 |
| `absolute` (`videopal`) | 1 |
| controllo di un `for` (`sndinit` di `radix_logic`) | 1 |

### 15.1 Quante globali restano in tutto

Conteggio su **tutto `IdTech1`** (compresi Radix, Speed, OpenGl e ScriptEngine; il 4010 del par. 1.2 contava solo `Base`, `Common` e i giochi), una riga per dichiarazione, gioco e ramo, fatto dopo l'ondata 11 con lo stesso criterio per le unit di tutte le ondate; dove uno script non riconosce i motivi delle ondate 8-10 (puntatori dei widget della barra, omonimi nei `.inc`, tabelle dell'automap) sono stati riportati a mano.

| Motivo | N |
|---|---:|
| legate per indirizzo | 572 |
| testi modificabili da DEH (`d_englsh`, `h_strings`, `xn_strings`, `dstrings`) | 512 |
| stringhe, interfacce, array gestiti | 419 |
| tabelle | 410 |
| inizializzate a un valore diverso da zero | 303 |
| **non contate dalle ondate 8-9 (aperte; portate nell'ondata 12, par. 16)** | **152** |
| classe diversa per gioco o variante | 24 |
| ganci di sistema | 10 |
| nominate in un `.inc` con locali omonime (`ds_*`, `dc_source32`, `ds_source32`) | 8 |
| `threadvar` | 3 |
| controllo di un `for` | 1 |
| `absolute` | 1 |
| **Totale** | **2415** |

**Le 152 aperte** sono variabili di stato senza nessuno dei motivi qui sopra, sfuggite al censimento delle ondate 8 e 9 (blocchi `var` in mezzo all'`implementation`, spesso dopo il commento di una routine): 68 in `d_main` dei quattro giochi (lo stato "statico" di `D_Display` e affini) e 84 in `r_*` (`r_segs2` 16, `r_depthbuffer` 8, `r_wall8` 7, `r_wall32` 7, `r_bsp` 6 con `solidsegs` e `ftempsec`, `r_softlights` 6, `r_defs` 5, `r_things` 5, `r_main` 4, `r_sprite` 4, altre 16). Non sono state convertite qui: stanno fuori dall'area e in buona parte sul percorso caldo del renderer, da fare con la misura a coppie.

### 15.2 Verifica

**Costo** (Win32 Release, build pulite, contro `8dd00da25`: `Doom32`, `Heretic32`, `Hexen32`, `Strife32`, `GLDoom32`, `Radix32`, `SpeedHaste32`). Nessuna routine nuova (nessun distruttore di classe aggiunto), ordine delle unit in `.itext` invariato. `Prova-Costo` segnala byte diversi in circa 17000 routine perche' i dati passano da `.data` a `.bss`; di dimensione diversa da 6 a 12 routine per programma (misura prima della correzione di `rtlinfo_t.Create`, rifatta poi su `Doom32`). Per tic: `P_PathTraverse64` +4, `P_DeathThink` +4, `TUserGameRules.SetOnGround` +8, `DeathThink` di Hexen +4, `D_ProcessEvents` -4, `ReleaseSectorList` -4: nelle routine disassemblate (`SetOnGround`, `P_DeathThink`, `P_PathTraverse32`) la differenza e' la forma `setcc al` + `mov` al posto di `setcc [mem]` per i booleani `class var`, con registri e allineamento. In `P_ArchiveWorld` (-24), `D_ProcessEvents` e `ReleaseSectorList` il controllo di ingresso di un `while` diventa un `jmp` alla condizione in fondo al ciclo (o al corpo, dove un `if` l'ha appena verificata) invece di una copia della condizione: stesso flusso. A freddo: `P_UnArchiveWorld*` da -20 a -24 e `ArchiveSounds` (non disassemblate), `InitExtensions` +4, `RX_StateLogOpen` +4 e le oscillazioni gia' viste (`V_ShrinkFlatTo64x64`, `TList<>.Extract`, `TryReceivePacket`). Nessuna routine per colonna, span o pixel cambia dimensione. Confronto degli operandi: 16-33 routine per programma non spiegate (decodificatori, `TList<>`, finalizzazioni, conversioni); `P_AdjustEasyWind` ha le stesse istruzioni, `R_VisSlopeFromSubsector` una sola istruzione scambiata (gia' vista nell'ondata 9). Misura a coppie **non eseguita**.

**Build**: gli 8 giochi, `Radix32`, `SpeedHaste32` e i quattro `ddc_*` a Win32 e Win64 senza errori e senza avvisi nuovi (uno in meno: H2164 su `emptycmd202`); `Speed32`, `ParityTool`, `ddc`, `DD_IDE`, `DD_Tools`, `Launcher` e le suite a Win32. Giochi, test e golden **non eseguiti**.

**Due errori della qualifica automatica, corretti** (un nome portato che e' anche un campo: la build non li segnala): `rtlinfo_t.Create` scriveva `TWadData.numlumps` al posto del proprio campo (ogni WAD caricato a runtime azzerava il numero dei lump) e la copia storica `TLegacyCpu` del test `EngineSystem` scriveva le variabili del motore.

**Terzo errore, trovato dai golden (fotogrammi tutti diversi dal tic 1, stato uguale)**: `usegamma` (`v_video`) era un `byte` ma `m_defs` lo legge e lo scrive come `tInteger` (con un puntatore senza tipo, il compilatore non lo vede). Prima i 3 byte in piu' cadevano nel buco di allineamento prima di `curpal`; portate le tabelle in `TVideoRoutines`, dopo `usegamma` viene `TVideoRoutines.gammatable` (indirizzo seguente nel `.map`) e il caricamento del `.ini` scriveva i 3 byte alti dell'intero in `gammatable[0][0..2]` (con gamma 0: le componenti di colore di valore 1 e 2 diventavano 0, quindi la tavolozza convertita cambiava). Correzione: `usegamma: integer`. **Controllo di tutta la tabella**: `Tools\Verifica\266\Controlla-Defs.ps1 -Map <file .map>` confronta ogni riga `tInteger`/`tBoolean`/`tString` di `m_defs` (e le righe date da `Configuration.Locations` e `GlConfiguration.Locations`) con lo spazio della variabile nel `.map`: sul codice di partenza 0, sull'ondata 11 solo `usegamma`, dopo la correzione 0 per `Doom32`, `Heretic32`, `Hexen32`, `Strife32`, `Radix32` e `SpeedHaste32` (Win32; gli eseguibili OpenGL e Win64 non controllati).

**Banchi di prova (ondata 11)**: `HarnessGl` compila con la nuova `hook-gl.patch` (provato su `GLDoom32` con `GLRECORD`); la patch di prima resta come `hook-gl.pre266w11.patch`. `HarnessScriptHost` legge le variabili spostate ma **continua a non compilare** per nomi spostati da passi precedenti (`thinkercap`, `players`, `char8tostring`, `R_GetLumpForFlat`, `W_GetNameForNum`), come detto nel par. 4.4.

## 16. Esito dell'ondata 12 (le 152 variabili aperte di `d_main` e `r_*`)

**Portate** tutte le 152 del par. 15.1, nessuna lasciata per costo dubbio. Stato di sola implementazione nella classe locale della unit, dichiarata prima delle variabili; lettori delle altre classi della unit qualificati. Stesse condizioni `{$IF}` delle dichiarazioni di prima.

| Unit | N | Classe | Quali |
|---|---:|---|---|
| `d_main` (quattro giochi) | 68 | `TMainLocalRoutines` | `viewactivestate`, `menuactivestate`, `viewfullscreen` (Doom, Strife), `inhelpscreensstate`, `popupactivestate` (Strife), `borderdrawcount`, `nodrawers`, `noblit`, `norender`, `hom`, `blancbeforerender`, `autoscreenshot`, `shotnumber`, `oldusemultithread`, `internalerrors`, `demosequence`, `pagetic`, `wadfiles`, `numwadmaps` (Hexen) |
| `r_segs2` | 16 | `TRendererSegs2Local` | liste dei drawseg per fetta |
| `r_depthbuffer` | 8 | `TRendererDepthBufferLocal` | cache degli span, `dbsize`, `depthbuffertmp`, `parms` |
| `r_wall8`, `r_wall32` | 14 | `TRendererWall8Local`, `TRendererWall32Local` | `wallcache*`, thread, `parms` |
| `r_bsp` | 6 | `TRendererBspLocal` | `newend`, `solidsegs`, `ftempsec`, `btempsec`, `tempsec_back`, `tempsec_front` |
| `r_softlights` | 6 | `TRendererSoftLightsLocal` | tessitura della luce, `lcolumns`, `drawcolumnlightmap`, `precalc32op1*` |
| `r_defs` | 5 | `TRendererDefsState` | `numspritelumps`, `texturewidth`, `texturecolumnlump`, `texturecolumnofs`, `texturecomposite` (lette da `r_data`) |
| `r_things` | 5 | `TRendererThingsLocal` | `negosize`, `funny_rotations`, `wrong_frames`, `spritefunc_mt`, `batchspritefunc_mt` |
| `r_main` | 4 | `TRendererMainLocal` | `framecount`, `pta_x`, `pta_y`, `pta_ret` |
| `r_sprite` | 4 | `TRendererSpriteLocal` | lavori dei thread degli sprite |
| altre | 16 | classe locale | `ffpoints`, `visslope`, `sspoints`, `vx_*`, `visplanehash`, `tempsource`, `lastheight`, `drawsegbuffers`, `interpolationcount`, `prevtic`, `frametime`, `export_zbuffer`, `diskpatch`, `hires_palette` |

Restano dati, nelle stesse unit, solo quelle gia' contate con un motivo nel par. 15.1 (interfacce, stringhe, inizializzate diverse da zero, tabelle). Dopo l'ondata le aperte del par. 15.1 sono 0.

**Prova sul testo**: tolte le qualifiche delle classi riceventi, le 24 unit differiscono dalla base solo per le dichiarazioni spostate. Nel `.map` nuovo (`Doom32`, `Hexen32`, `Strife32`, `GLDoom32`) nessuno dei nomi portati compare piu' come `unit.nome`. Nessun nome portato e' scritto per indirizzo da `m_defs` o dai `Locations`; `Controlla-Defs.ps1` su `Doom32`, `Heretic32`, `Hexen32`, `Strife32`, `GLDoom32`, `Radix32` e `SpeedHaste32`: nessuna variabile piccola (solo il falso positivo noto `soft_fullscreen` su `GLDoom32`, uguale sulla base).

**Costo** (Win32 Release, build pulite, contro `03168a736`, `Prova-Costo` sui sette programmi): nessuna routine nuova. Di dimensione diversa `D_CheckCommonParams` (+4, `setg al` + `mov` per i booleani `class var`, all'avvio), `r_bsp.crunch` (-4) e le oscillazioni gia' viste in routine non toccate (`V_ShrinkFlatTo64x64`, `TryReadFile`, `TList<>.Extract*`, `TryReceivePacket`, `RX_InitActors`). `crunch` (routine annidata di `R_ClipSolidWallSegment`, chiamata quando un tratto solido unisce piu' intervalli) e' l'unica routine calda cambiata: stesso corpo del ciclo, il controllo di ingresso del `while next <> newend` diventa un `jmp` alla condizione in fondo invece di una sua copia (la forma del par. 15.2); se la misura a coppie la vede, `newend` e `solidsegs` tornano dati annullando il solo commit delle variabili calde. `Confronta-Routine` sulle 109 routine che nominano le variabili in `Doom32`, 37 in `GLDoom32`, 5 in `Hexen32`: uguali tranne `crunch`, `D_CheckCommonParams` e `D_DisplayHU` (GL, `sete al`), `R_VisSlopeFromSubsector` (una istruzione scambiata, gia' vista nell'ondata 9), `D_DoomMain` e `R_Init` di `GLDoom32` (stesse istruzioni, un operando `imul` mascherato in modo diverso dal confronto) e routine con dati tra le istruzioni che il disassemblatore legge come codice, tutte di dimensione uguale per `Prova-Costo`: in `R_Interpolate` (per fotogramma) le prime 100 istruzioni sono uguali e la differenza comincia subito dopo `jmp dword ptr [tabella+eax*4]`, cioe' nella tabella dei salti di un `case` (indirizzi assoluti delle destinazioni); `R_WaitWallsCache8`, `R_GenerateCompositeInto` e `R_InitSpriteLumps` non disassemblate a mano (non spiegate, presumibilmente lo stesso caso). Misura a coppie **non eseguita**.

**Build**: gli 8 giochi, `Radix32`, `SpeedHaste32` e i quattro `ddc_*` a Win32 e Win64 senza errori, `Doom32` e `Strife32` anche in Debug (ramo `{$IFDEF DEBUG}` di `internalerrors`), le quattro suite `DelphiDoom.Tests.Rules*` (usano `r_defs` vera) a Win32; avvisi uguali per testo alla base sui sette programmi misurati (Win32), nessun avviso sulle variabili portate negli altri. Stile: nessuna regola peggiora per unit tranne S17 (informativa, +20 righe lunghe per le qualifiche). Strati: 0 violazioni nuove. Giochi, test e golden **non eseguiti**.
## 17. Residuo dopo la #273 (2026-12-16): quanto resta, misurato

La #273 e' chiusa e spezzata: restano la #275 (`printf`, `sprintf`, `fprintf` di `d_delphi`), la #276 (assembler, decisione dell'utente) e la #277 (globali) con le sotto-issue #278-#281. Misure del 2026-12-16 sul `master` `0ce6d2b59`.

- **Deleghe**: da 468 a circa 40, tutte con un vincolo vero (1 per indirizzo, 15 callback, 8 array aperto, 6 omonimi della RTL o di Windows, 10 omonimi voluti dalla `uses`): facciate volute, motivi in `docs\FACCIATE.md`.
- **Routine libere in `IdTech1\Base`**: 107 in 24 file, di cui 49 nel composition root (libere per scelta). Il conteggio con ricerca per colonna 0 dava 1464 perche' contava anche i metodi e le dichiarazioni dell'interfaccia.
- **Assembler**: 30 blocchi in 3 unit (`d_delphi` 22, `m_fixed` 7, `r_softlights` 1), nessuno nei 76 `.inc`; sono quasi tutti rami `{$IFDEF CPUX86}` di routine che hanno gia' la versione Pascal a 64 bit. Senza forma Pascal alla pari: 8 routine (`FixedDiv`, `FixedMulDiv8/16/256`, `FixedInt`, `ASM_CalcFactor`).
- **Globali**: `Tools\Verifica\273\Censisci-Globali.ps1` (sola lettura, nomi distinti dei blocchi `var`/`threadvar` a livello di unit nei `.pas`, esclusi `Tests`, `Tools`, `Reference`, Pascal Script, `dglOpenGL`, SynEdit; un blocco `var` seguito da un `begin` o un `asm` a colonna 0 e' locale a una routine e non conta, anche quando la routine ha due corpi alternativi in `{$IFDEF}`/`{$ELSE}`). La prima versione dello script contava per errore le variabili locali di quelle routine (2567 invece di 2369) e le righe `Result := ...`; corretta il 2026-12-16 dopo la segnalazione dell'agente della #281:

| Motivo | N | di cui `IdTech1` |
|---|---:|---:|
| inizializzate a un valore | 746 | 738 |
| testi modificabili da DEH | 512 | 512 |
| legate per indirizzo | 404 | 404 |
| scalari | 299 | 272 |
| tabelle | 217 | 209 |
| stringhe, interfacce, array dinamici, liste | 173 | 148 |
| oggetti e record | 14 | 6 |
| puntatori | 4 | 4 |
| **Totale** | **2369** | **2293** |

Per area: `IdTech1` 2293, `Framework` 39, `Strumenti` 33, `Games` 3, `IdTech4` 1.

Per cartella di `IdTech1`: `Doom` 467, `Strife` 430, `Base` 429, `Heretic` 426, `Hexen` 343, `OpenGl` 74, `Radix` 69. Il motivo e' uno solo per nome, assegnato con la priorita' DEH, indirizzo, inizializzata, tabella, gestita, oggetto, puntatore, scalare: i numeri non coincidono con quelli del par. 15.1 (ordine diverso) ma il totale e' lo stesso entro il 2%.
## 18. Testi modificabili da DeHackEd (#278): prototipo su Doom e piano per gli altri tre giochi

### 18.1 Forma scelta (Doom, `IdTech1\Doom\d_englsh.pas`)

Le 153 variabili `string` di `d_englsh` sono **costanti tipizzate rese scrivibili della classe `TDoomTexts`** (`{$WRITEABLECONST ON}` intorno alla sezione `const` della classe), con gli stessi nomi, lo stesso testo di dichiarazione (solo rientrato) e lo stesso ordine; le vere costanti (`HUSTR_E1M1`..., `CC_*`) restano costanti di unit. I lettori scrivono `TDoomTexts.GOTARMOR`.

**Perche' non `class var`**: una `class var` non ha inizializzatore, quindi servirebbe un costruttore di classe che assegna 153 valori all'avvio (codice nuovo in `.itext`, ordine di inizializzazione da dimostrare). Una costante tipizzata scrivibile resta nei dati inizializzati come le vecchie variabili: nessuna istruzione, nessuna dipendenza dall'ordine di inizializzazione (`dstrings` copia `QUITMSG` in `endmsg[0]` nella sua `initialization`: legge un dato statico). Provato sul `.map`: **i 153 testi hanno lo stesso indirizzo di prima** in `Doom32`, `GLDoom32`, `Radix32` e `SpeedHaste32` (Win32; stessa sezione `.data`, stesso ordine); le stringhe restano `string` (UTF-16) come prima: tutti i valori predefiniti sono ASCII (test) e `deh_main` li scrive con un `PString`. Il compilatore aggiunge un distruttore di classe implicito (`TDoomTexts.Destroy@`) che rilascia le stringhe al posto della `Finalization` della unit: stessa unit, stesso punto dell'ordine di rilascio. Il costruttore implicito `Create@` occupa gli stessi 8 byte di `.itext` che `d_englsh` aveva gia'.

**Tabella nome -> testo**: `TDoomTexts.Entry(i)` (`Name`, `Text: PString`, `Group`), 152 voci (148 testi piu' 4 alias: `DETAILHIGH`, `DETAILNORMAL`, `DETAILMEDIUM`, `DETAILLO`), costante compilata con `{$TYPEDADDRESS ON}`: una voce che non punta a una `string` non compila. `TDoomTexts.TryCheckEntries` (chiamata da `DEH_Init`, `I_Error` se falsa) controlla all'avvio nome non vuoto, al massimo 24 caratteri (`deh_string_t.name` e' `string[24]`), solo `A..Z`, `0..9`, `_`, nessun nome ripetuto, nessuna voce senza testo. `Group` dice **dove** stanno le voci nella tabella `deh_strings` di `deh_main`, perche' l'ordine e' comportamento (`ApplyText` cambia la prima voce con quel valore, poi `break`; `QUITMSG` precede `endmsg[0]`, che ha lo stesso valore): `QuitMessage` (dopo le macro della chat), `HudMessages` (prima di `HUSTR_KEY*`, che puntano a `destination_keys` di `hu_stuff`), `GameMessages` (prima di `SAVEGAMENAME`). `deh_main` chiama `DEH_AddDoomTexts(gruppo)` nei tre punti dove c'erano le 152 chiamate `DEH_AddString(@VARIABILE, 'NOME')`: la tabella finale ha gli stessi nomi nello stesso ordine. Restano fuori, come prima, `HUSTR_KEYGREEN`, `HUSTR_KEYINDIGO`, `HUSTR_KEYBROWN`, `HUSTR_KEYRED` (i loro nomi DEH cambiano `destination_keys`) e `STSTR_WLEV` (nessun nome DEH). Tutta la parte della tabella `deh_strings` di `DEH_Init` e' ora compilata con `{$TYPEDADDRESS ON}`: anche le altre voci (`mapnames*`, `castorder[].name`, `pg_*`, `bgflat*`, `EndLumpName`, `chat_macros`, `endmsg`, `startmsg`, `destination_keys`, `SAVEGAMENAME`) sono `string` (nessuna scoperta). `d_delphi` dichiara un suo `PString` (`^string`): `DEH_AddDoomTexts` lo converte.

**Lettori in `Base`** (`hu_stuff`, `am_map`, `DelphiDoom.Engine.Hud.Environment`: 22 letture) sono compilati anche da Heretic, Hexen e Strife (Strife ha una sua `d_englsh` con le variabili): per ora un ramo `{$IF DEFINED(DOOM)}` con le letture qualificate e il ramo `{$ELSE}` di prima. Va tolto quando tutti i giochi hanno la loro classe (18.3).

### 18.2 Verifica (2026-12-16, base `18543b073`)

- **Parita' per tutti i nomi** (`Tests\Source\DelphiDoom.Tests.Dehacked.DoomTexts.pas`, 7 test nella suite `Dehacked`, 131 in tutto): il vecchio meccanismo e' in `DelphiDoom.Tests.Dehacked.DoomTextsLegacy`, copiato **meccanicamente** dalla base (le dichiarazioni di `d_englsh` tali e quali e le 152 chiamate `DEH_AddString` di `deh_main` che puntavano a loro, con il numero del tratto). Per ognuno dei 153 testi: stesso valore unita' di codice per unita'; per ognuna delle 152 voci: stesso nome, stesso ordine, stesso tratto/gruppo, stessa variabile (alias compresi: due nomi condividono la variabile da una parte se e solo se dall'altra); sostituzione per nome (`[STRINGS]`, `CStringToString` di un testo sentinella) e per testo (`[Text]`, prima voce con lo stesso valore): stesse variabili cambiate, stesso valore. Prova del test: puntando `DETAILHIGH` a `DETAILNORM` falliscono 3 test.
- **Suite**: `Dehacked` 131/131, `Rules` 55, `Rules.Heretic` 47, `Rules.Hexen` 33, `Rules.Strife` 33, `OpenGl` 248, `OpenGl.Doom` 46, `OpenGl.Heretic` 46, `OpenGl.Hexen` 46, `OpenGl.Strife` 47, `EngineSystem` 132, `Configuration` 66, `Hud` 168: tutte verdi (Win32); `Dehacked` 131/131 anche a Win64.
- **`.map`** (Win32 Release, build pulite): ordine e dimensioni delle unit in `.itext` uguali in `Doom32` (180 unit), `GLDoom32` (174), `Radix32` (195), `SpeedHaste32` (183); nessun `d_englsh.<NOME>` resta, i 153 `d_englsh.TDoomTexts.<NOME>` hanno gli indirizzi di prima. `Controlla-Rebinding.ps1 -Base 18543b073`: 0 segnalazioni in 15 unit. `Controlla-Defs.ps1` sui quattro `.map`: 0. `Omonimi-Map.ps1` (`Doom32`/`GLDoom32`): 0 da legare, 39 private come sulla base; `Omonimi-Renderer.ps1`: 0 omonimi.
- **Costo** (`Prova-Costo.ps1 -Classes TDoomTexts` sui quattro programmi): routine nuove solo `TDoomTexts.Entry`, `EntryCount`, `TryCheckEntries`, il distruttore implicito e `DEH_AddDoomTexts`; di dimensione diversa `DEH_Init` (60016 -> 51696 byte, all'avvio), `TPakGameDirectories.Compose` (+184: e' l'ultima routine prima del blocco dei letterali di `d_englsh`, che non ha simboli; il segmento della sua unit e' 0x13C byte in tutti e due) e in `Radix32` `TDiskLayoutBuilder.ShapeOf` (-4, non toccata: oscillazione). I byte diversi nelle altre routine vengono dagli indirizzi dei dati dopo `d_englsh`, spostati dalla tabella nuova; le letture dei testi usano gli stessi indirizzi. Nessuna routine per tic, colonna o span cambia dimensione. Misura a coppie **non eseguita** (i testi sono freddi: messaggi e menu, nessuna lettura per fotogramma).
- **Build**: `Doom32`, `GLDoom32`, `Radix32`, `SpeedHaste32`, `ddc_doom` a Win32 e Win64; `Heretic32`, `Hexen32`, `Strife32`, `GLHeretic32`, `GLHexen32`, `GLStrife32` a Win32 (compilano `Base`); avvisi uguali alla base sui quattro programmi Doom (Win32: 154, 105, 159, 157), a Win64 non confrontati con la base. Stile: per unit nessuna regola peggiora tranne S17 (informativa, +2 in `m_menu`); `d_englsh` ora conforme. **Giochi, golden e salvataggi non eseguiti** (li esegue chi integra; i testi non entrano nei salvataggi).

### 18.3 Piano per Heretic, Hexen e Strife

Conteggi letti dal sorgente: variabili `string` dei blocchi `var` di unit (piu' gli array di `string`, che il censimento della #277 conta come un nome: Heretic 143 + 1 = 144, Hexen 84 + 5 = 89, Strife 119):

| Gioco | Unit | Testi | Voci DEH (`DEH_AddString`) | Lettori fuori da `deh_main` |
|---|---|---:|---:|---|
| Heretic | `IdTech1\Heretic\h_strings.pas` | 143 + `startmsg` | 162 | `m_menu` 39, `InterRules` 36, `sb_bar` 32, `d_main` 8, `f_finale` 5, `g_game` 4, `p_doors` 3, `SpecRules` 1, piu' `Base` |
| Hexen | `IdTech1\Hexen\xn_strings.pas` | 84 + 5 array | 171 | `m_menu` 35, `sb_bar` 8, `d_main` 8, `InterRules` 3, `g_game` 2, `SpecRules` 1, piu' `Base` |
| Strife | `IdTech1\Strife\d_englsh.pas` | 119 | 149 | `m_menu` 36, `st_stuff` 16, `d_main` 7, `SpecRules` 4, `g_game` 2, `dstrings` 1, piu' `Base` |

**Identico a Doom** (si rifa' con gli stessi script del prototipo, in un passaggio per gioco): estrazione meccanica della unit in una classe `T<Gioco>Texts` con le costanti tipizzate scrivibili; tabella `Entry`/`TryCheckEntries` generata dalle chiamate `DEH_AddString` della base, con i gruppi nei punti dove sono intercalate le voci di altre unit; `{$TYPEDADDRESS ON}` sulla parte `deh_strings` di `DEH_Init`; qualifica dei lettori con la sostituzione per parola intera e il conteggio per file uguale prima e dopo; copia legacy e test di parita' (la fixture di Doom si generalizza a una per gioco: stessi 7 controlli); confronto degli indirizzi nel `.map`, `.itext`, `Controlla-Rebinding`, `Prova-Costo`.

**Diverso per gioco**:
- **Heretic**: `h_strings` ha anche `startmsg: array of string` (non una costante tipizzata: resta dato o va in una `class var` a parte) e piu' blocchi `const` intercalati; `sb_bar` legge i testi dei trucchi.
- **Hexen**: `xn_strings` ha `uses doomdef` e una sezione `initialization` che riempie `TextKeyMessages`, `artifactMessages`, `fourthWeaponText`, `weaponPieceText` (e `startmsg`) copiando i testi `TXT_*`. Le voci DEH `TXT_GOTKEY_<n>`, `TXT_ARTI*`, `FOURTHWEAPONTEXT_<n>`, `WEAPONPIECETEXT_<n>` puntano agli elementi di quegli array (`deh_main` righe 861-931), non ai testi da cui sono copiati: una patch cambia la copia, e cambiare il testo d'origine dopo l'avvio non tocca la copia. Va conservato: gli array restano dati (o una `class var` riempita nello stesso punto della stessa `initialization`), le voci della tabella che puntano a loro restano in `deh_main` con `{$TYPEDADDRESS ON}`, e solo le variabili `TXT_*` passano nella classe.
- **Strife**: stessa unit `d_englsh` di Doom (nome uguale, contenuto diverso: i `.dpr` di Strife scelgono la loro); `deh_string_t` di Strife ha anche il testo originale (`original`) e `DEH_GetString` (`EnemyRules`, `InterRules`) cerca **per testo originale** in una tabella hash (`TDehMainData.stringhash`, numeri delle voci nell'ordine di inserimento) e prende la prima voce che corrisponde: l'ordine di `deh_strings` conta anche qui, e la registrazione per gruppi deve riempire `original` e l'hash come oggi `DEH_AddString`.
- **`Base`**: quando tutti e quattro i giochi hanno la classe, ogni unit dei testi dichiara lo stesso alias (`TGameTexts = T<Gioco>Texts`) e i 22 lettori di `hu_stuff`, `am_map` e `Hud.Environment` tornano a un ramo solo (`TGameTexts.AMSTR_FOLLOWON`), togliendo i `{$IF DEFINED(DOOM)}` di oggi. I nomi comuni (`AMSTR_*`, `HUSTR_TALKTOSELF*`, `HUSTR_MSGU`, `HUSTR_PLR*`) esistono gia' nelle quattro unit.

**Rischi**: (1) l'ordine della tabella `deh_strings` e' comportamento (`ApplyText`, `DEH_GetString` in Strife): la tabella generata va confrontata come lista ordinata; (2) un lettore non qualificato che compila lo stesso perche' un'altra unit della `uses` dichiara lo stesso nome (in Doom nessun nome aveva un omonimo; per gli altri giochi va ricontrollato prima, con la ricerca delle dichiarazioni omonime, `Controlla-Rebinding` e il conteggio delle letture per file); (3) le copie fatte in `initialization` (Hexen, `dstrings`, `hu_stuff`) leggono dati statici e non cambiano, ma una `class var` al posto della costante tipizzata le romperebbe: non usarla; (4) i salvataggi non contengono i testi (nessun effetto), ma i golden dei fotogrammi si' (messaggi a video): vanno rifatti i confronti dei quattro giochi.

**Stima**: un passaggio di agente per gioco (Heretic e Strife come Doom; Hexen un po' di piu' per gli array e l'`initialization`), piu' un passaggio finale breve per l'alias `TGameTexts` e i rami di `Base`: 4 passaggi, ognuno con la stessa verifica del 18.2 e i golden del gioco.

### 18.4 Strife fatto (2026-12-16, base `824b95887`)

**Forma**: come Doom. Le 119 variabili `string` di `IdTech1\Strife\d_englsh.pas` sono costanti tipizzate scrivibili di `TStrifeTexts` (stessi nomi, testo, ordine; `{$I Doom32.inc}` spostato dopo `unit`); le vere costanti (`HUSTR_1`..`HUSTR_34`, `HUSTR_CHATMACRO*`) restano costanti di unit. Tabella `TStrifeTexts.Entry` di 118 voci (114 testi piu' 4 alias `DETAILHIGH`, `DETAILNORMAL`, `DETAILMEDIUM`, `DETAILLO`) con `{$TYPEDADDRESS ON}`, `TryCheckEntries` in `DEH_Init`. Gruppi: `QuitMessage` (dopo le macro della chat, prima di `ENDMSG`), `HudMessages` (`HUSTR_TALKTOSELF1`..`HUSTR_PLAYER8`, prima di `key_multi_msgplayer` di `hu_stuff`), `GameMessages` (`AMSTR_FOLLOWON`..`GGSAVED`, prima di `SAVEGAMENAME`). Fuori dalla tabella, come prima: `HUSTR_KEYGREEN`, `HUSTR_KEYINDIGO`, `HUSTR_KEYBROWN`, `HUSTR_KEYRED`, `STSTR_WLEV`. Tutta la parte `deh_strings` di `DEH_Init` e' a indirizzi tipizzati (anche `key_multi_msgplayer` e' `array of string`: nessuna scoperta).

**Testo originale e hash (la differenza di Strife)**: `DEH_AddStrifeTexts(gruppo)` chiama per ogni voce lo stesso `DEH_AddString` di prima, che calcola `original := ShortString(pstr^)` e `stringhash[loselose(pstr^)].Add(numstrings)` nel momento della registrazione: stessi valori e stessa posizione nell'ordine danno le stesse coppie (hash, numero della voce) e lo stesso `original`, quindi `DEH_GetString` trova la stessa prima voce. Comportamento conservato: `MSG_MODIFIEDGAME` e `MSG_COMMERCIAL` superano i 255 caratteri, il loro `original` e' troncato e `DEH_GetString` non li trova mai (come prima).

**Lettori**: qualificati con la sostituzione per parola intera fuori da stringhe e commenti, conteggio per file uguale prima e dopo: `m_menu` 36, `st_stuff` 16, `d_main` 7, `SpecRules` 4, `g_game` 2, `dstrings` 1. In `Base` un ramo `{$ELSEIF DEFINED(STRIFE)}` accanto a quello di Doom in `am_map` (8 letture) e `DelphiDoom.Engine.Hud.Environment` (6); in `hu_stuff` il ramo di Strife esisteva gia' (8 letture qualificate). `m_defs` usa `d_englsh` ma non legge testi.

**Prova di parita'** (`Tests\DelphiDoom.Tests.Dehacked.Strife`, progetto a parte perche' la `d_englsh` di Doom e' gia' in `DelphiDoom.Tests.Dehacked` con lo stesso nome; 9 test, verdi a Win32 e Win64): `DelphiDoom.Tests.Dehacked.StrifeTextsLegacy` e' la copia meccanica (dichiarazioni, 118 chiamate `DEH_AddString` con il numero del tratto, `loselose` con `{$Q-}{$R-}`, `ShortString` dell'originale). Gli stessi 7 controlli di Doom piu' 2: stesso `original` byte per byte (byte di lunghezza compreso) e stesso hash per ogni voce (2 testi troncati); stesse voci sotto ogni hash nello stesso ordine e, simulando `DEH_GetString` per il valore di ogni voce, stessa voce trovata, stessa variabile e stesso valore dopo una sostituzione per nome. Prova del test: puntando `DETAILHIGH` a `DETAILNORM` falliscono 5 test su 9.

**Verifica**: indirizzi dei 119 testi uguali alla base in `Strife32` e `GLStrife32` (Win32 Release, build pulite); `.itext` uguale (ordine e dimensioni: 182 e 176 unit); `Controlla-Rebinding.ps1 -Base 824b95887` 0 in 13 unit; `Controlla-Defs.ps1` uguale alla base sulle due mappe; `Omonimi-Map.ps1` 0 da legare, 39 privati come sulla base; `Omonimi-Renderer.ps1 -Gioco Strife` 0 omonimi. `Prova-Costo.ps1 -Classes TStrifeTexts`: nuove solo `Entry`, `EntryCount`, `TryCheckEntries`, il distruttore implicito e `DEH_AddStrifeTexts`; di dimensione diversa `DEH_Init` (58904 -> 52272, all'avvio) e `TWadCheckRoutines.D_IdentifyTeaser` (+188: ultima routine prima dei letterali di `d_englsh`, senza simboli; il segmento di `d_check` e' 0x4DC in tutti e due); nessuna routine per tic, colonna o span cambia dimensione. Avvisi uguali alla base (Win32: 384 e 240). Build: `Strife32`, `GLStrife32`, `ddc_strife`, `Doom32`, `GLDoom32`, `Heretic32`, `GLHeretic32`, `Hexen32`, `GLHexen32` a Win32 e Win64. Suite: `Dehacked.Strife` 9, `Dehacked` 131, `Rules.Strife` 33, `OpenGl.Strife` 47, `Hud` 168, `EngineSystem` 132 (Win32). Stile: `d_englsh` ora conforme, nessuna regola peggiora tranne S17 (+2 in `m_menu`); `build.bat strati` 0 nuove. **Giochi, golden e salvataggi non eseguiti**.

### 18.5 Heretic (2026-12-16, base `824b95887`)

Fatto come Doom, con queste differenze (`IdTech1\Heretic\h_strings.pas`, classe `THereticTexts`):

- **144 nomi** (143 `string` piu' l'array `startmsg`), tabella di **149 voci**: 135 testi + 4 alias (`DETAILHIGH`, `DETAILNORMAL`, `DETAILMEDIUM`, `DETAILLO`) + i 10 nomi `STARTUP0`, `STARTUP00`, ..., `STARTUP4`, `STARTUP04` del ciclo su `startmsg` (due nomi per elemento, nell'ordine del ciclo vecchio). `startmsg` e' una costante tipizzata scrivibile di cinque stringhe vuote (`array[0..NUM_STARTUPMESSAGES - 1] of string = ('', ...)`): la vecchia `initialization` che le azzerava sparisce, quindi il `.itext` di `h_strings` passa da 0x68 a 0x08 byte (il costruttore implicito), l'ordine delle unit nel `.itext` e' invariato (178 unit in `Heretic32`, 172 in `GLHeretic32`). Restano costanti di unit `DEVMAPS`, `NUM_STARTUPMESSAGES`, `HUSTR_E1M1`..`HUSTR_E5M9`, `HUSTR_CHATMACRO0..9`.
- **Due gruppi** (`TGroup`): `QuitAndHudMessages` (`QUITMSG`, i `STARTUP*`, `HUSTR_TALKTOSELF1` .. `HUSTR_PLRRED`: dopo le macro della chat, prima di `HUSTR_KEYGREEN`) e `GameMessages` (`AMSTR_FOLLOWON` .. `SAVEGAMENAME`: dopo i quattro `destination_keys`). Restano fuori come prima `HUSTR_KEYGREEN`, `HUSTR_KEYINDIGO`, `HUSTR_KEYBROWN`, `HUSTR_KEYRED`, `STSTR_WLEV`, `TXT_NEEDBLUEKEY`, `TXT_NEEDGREENKEY`, `TXT_NEEDYELLOWKEY` (nessun nome DEH).
- **Lettori qualificati**: `sb_bar` 32, `m_menu` 39, `InterRules` 36, `d_main` 10, `f_finale` 5, `g_game` 4, `p_doors` 3, `SpecRules` 1 (conteggio per parola intera uguale prima e dopo). In `Base` un ramo `{$ELSEIF DEFINED(HERETIC)}` accanto a quello di Doom in `hu_stuff` (8 righe), `am_map` (5 blocchi) e `Hud.Environment` (2 metodi), da unificare nel passaggio finale.
- **Test** `DelphiDoom.Tests.Dehacked.HereticTexts` con la copia `HereticTextsLegacy` (base `824b95887`; il ciclo `STARTUP` rifatto come nel vecchio `deh_main`): 148 variabili (startmsg compreso) per valore e solo ASCII, 149 voci per nome, ordine, gruppo, variabile e alias, sostituzione per nome e per testo (anche `''` di `startmsg`), `TryCheckEntries`. **`Dehacked` 138/138** a Win32 e Win64; con `DETAILHIGH` puntato a `DETAILNORM` falliscono 3 test.
- **Verifica**: `Rules.Heretic` 47, `OpenGl.Heretic` 46, `Hud` 168, `EngineSystem` 132, tutte verdi. `Doom32`, `Heretic32`, `Hexen32`, `Strife32` e le quattro versioni GL compilano a Win32 e Win64 (Heretic32 143 avvisi, base 144; GLHeretic32 94, base 95). `Controlla-Rebinding.ps1 -Base 824b95887`: 0 in 13 unit; `Controlla-Defs.ps1` sui due `.map`: identico alla base; `Omonimi-Map.ps1` 0 da legare, 39 private come la base; `Omonimi-Renderer.ps1` 0. **Costo** (`Prova-Costo.ps1 -Classes THereticTexts`): routine nuove solo `THereticTexts.Entry`, `EntryCount`, `TryCheckEntries`, il distruttore implicito e `DEH_AddHereticTexts`; di dimensione diversa `DEH_Init` (58944 -> 50716, all'avvio) e due routine fredde non toccate che sono l'ultima del blocco prima dei letterali (`TActorDefFlagReader.TryAdd` -4, `TTerrainTables.KindForName` +184 in `Heretic32`; `TEngineGlVSync.Apply` +16, `m_rnd.Finalization` +184, `V_ShrinkFlatTo64x64` -4 in `GLHeretic32`: freddo, l'ultima routine prima di un blocco senza simboli); nessuna routine per tic, colonna o span cambia dimensione. Giochi, golden e salvataggi non eseguiti.

### 18.6 Hexen (2026-12-16, base `824b95887`)

**Forma**: come Doom. `IdTech1\Hexen\xn_strings.pas` dichiara la classe `THexenTexts` con **165** costanti tipizzate scrivibili, non 84: oltre alle 84 variabili, la unit aveva 81 costanti tipizzate `string` in blocchi `const` (`TXT_ARTI*`, puzzle, `TXT_ITEM*`, `TXT_ARMOR*`, `TXT_WEAPON_*`, `TXT_*_PIECE`, `TXT_CHEAT*`, `TXT_USEPUZZLEFAILED`, `MSGSECRETSECTOR`) gia' scrivibili per il `{$J+}` di `Doom32.inc` e scritte da DEH con gli stessi puntatori (il censimento della #277 contava solo i blocchi `var`). Stesso testo di dichiarazione e stesso ordine; restano costanti di unit le vere costanti (`DEVMAPS`, `NUM_STARTUPMESSAGES`, `HUSTR_CHATMACRO*`, spostate prima della classe: nessun dato). `{$I Doom32.inc}` ora dopo `unit` (stile). Tabella `Entry` di **116** voci (112 testi + 4 alias `DETAILHIGH`, `DETAILNORMAL`, `DETAILMEDIUM`, `DETAILLO`), `{$TYPEDADDRESS ON}`, `TryCheckEntries` chiamata da `DEH_Init`. **Quattro gruppi** (le voci dei testi sono interrotte da array e da voci di altre unit): `QuitMessage` (dopo le macro della chat, prima di `STARTUP<n>`), `HudMessages` (`HUSTR_TALKTOSELF1`..`HUSTR_PLRRED`, prima di `HUSTR_KEY*`), `AutomapMessages` (`AMSTR_*`..`STSTR_LGOFF`, prima di `TXT_GOTKEY_<n>`), `GameMessages` (`TXT_ARTIALL`..`GACCESSDENIEDDEMO`, dopo gli artefatti e prima di `SAVEGAMENAME`). Fuori dalla tabella come prima (53 testi): `TXT_MANA_*`, `TXT_KEY_*` e i 29 artefatti diversi da `TXT_ARTIALL`/`TXT_ARTIALLPUZZLE` (i loro nomi DEH `TXT_GOTKEY_<n>` e `TXT_ARTI*` puntano alle copie), `TXT_ARMOR*`, `TXT_USEPUZZLEFAILED`, `HUSTR_KEY*`, `STSTR_WLEV`. `TXT_WEAPON_F4/C4/M4` e i tre pezzi (`TXT_*_PIECE`) **sono** nella tabella con il loro nome, e le loro copie hanno i nomi `FOURTHWEAPONTEXT_<n>`/`WEAPONPIECETEXT_<n>`: il gioco legge solo le copie, quindi `[STRINGS] TXT_WEAPON_F4 = ...` cambia un testo che dopo l'avvio nessuno legge e un `[Text]` cambia la copia (registrata prima). Comportamento di prima, conservato. Lettori qualificati (`THexenTexts.X`, sostituzione per parola intera, conteggio per file uguale prima e dopo): `m_menu` 35, `sb_bar` 21, `InterRules` 14, `d_main` 8, `g_game` 2, `SpecRules` 2, `UserRules` 1, piu' la `initialization` di `xn_strings`; in `Base` un ramo `{$ELSEIF DEFINED(HEXEN)}` accanto a quello di Doom in `am_map` (5), `hu_stuff` (`initialization`), `DelphiDoom.Engine.Hud.Environment` (2). Nessun omonimo dei 165 nomi nelle unit compilate da Hexen.

**Array copiati (la differenza di Hexen)**: `TextKeyMessages`, `artifactMessages`, `fourthWeaponText`, `weaponPieceText` e `startmsg` **restano variabili della unit**, riempite dalla stessa `initialization` con le stesse istruzioni (che ora leggono `THexenTexts.<NOME>`: dati statici, stessi indirizzi). Le loro voci DEH (`FOURTHWEAPONTEXT_<n>`, `WEAPONPIECETEXT_<n>`, `STARTUP<n>`, `TXT_GOTKEY_<n>`, `TXT_ARTI*` -> `artifactMessages[i]`, con le quattro `TXT_ARTIPUZZGEAR`) sono le righe di prima di `deh_main`, ora sotto `{$TYPEDADDRESS ON}`: una patch cambia la copia, e il testo d'origine dopo l'avvio non tocca la copia, come prima. L'ordine copia -> DEH non cambia: la `initialization` di `xn_strings` gira all'avvio delle unit, `DEH_Init` molto dopo da `D_DoomMain`. **Cosa cambia nell'avvio**: la classe porta un costruttore di classe implicito (`THexenTexts.Create@`, 8 byte di `.itext` in piu' nella stessa unit, eseguito prima del corpo della `initialization`: imposta solo `$ClassInitFlag`, non tocca i testi) e `$ClassInitFlag` (4 byte di `.bss` prima degli array, che si spostano di 4 byte); `Finalization` della unit passa da 1812 a 156 byte perche' il rilascio dei testi va nel distruttore implicito `THexenTexts.Destroy@` (stesso punto dell'ordine di rilascio).

**Verifica** (Win32 Release, build pulite di `Hexen32` e `GLHexen32` sulla base e dopo):
- `.map`: i 165 `xn_strings.THexenTexts.<NOME>` hanno **gli stessi indirizzi** dei vecchi `xn_strings.<NOME>`; nessun `xn_strings.<NOME>` resta oltre agli array; `.data` di `xn_strings` 0x294 -> 0x804 (la tabella, 116 x 12 byte); `.itext`: stesse unit nello stesso ordine (176 in `Hexen32`, 170 in `GLHexen32`), una sola differenza, `xn_strings` 0x384 -> 0x38C (`Create@`).
- `Controlla-Rebinding.ps1 -Base 824b95887`: 0 segnalazioni in 12 unit. `Controlla-Defs.ps1` sui due `.map`: 0 (solo i `NONTROVATO` di sempre). `Omonimi-Map.ps1`: 0 da legare, 39 privati come sulla base; `Omonimi-Renderer.ps1 -Gioco Hexen`: 0 omonimi.
- **Costo** (`Prova-Costo.ps1 -Classes THexenTexts`): nuove `DEH_AddHexenTexts`, `Entry`, `EntryCount`, `TryCheckEntries`, `Destroy@`; di dimensione diversa `DEH_Init` (66348 -> 59280, all'avvio), `xn_strings.Finalization` (1812 -> 156), `ASSIGN_AAPTR` (12964 -> 13168: e' l'ultima routine prima del blocco dei letterali di `xn_strings`, che non ha simboli; il segmento di `p_aaptr` e' 0x2E8 byte in tutti e due) e in `GLHexen32` `TActorDefFlagReader.TryAdd` (268 -> 272, non toccata: oscillazione). Nessuna routine per tic, colonna o span cambia dimensione; i byte diversi altrove vengono dagli indirizzi dei dati dopo `xn_strings`.
- **Parita'** (`Tests\Source\DelphiDoom.Tests.Dehacked.HexenTexts.pas`, 9 test, nel progetto `DelphiDoom.Tests.Rules.Hexen`, che ha gia' `doomdef` di Hexen richiesto da `xn_strings`; non in `DelphiDoom.Tests.Dehacked`, dove `doomdef` e le unit dei testi degli altri giochi si scontrerebbero): copia meccanica della base in `DelphiDoom.Tests.Dehacked.HexenTextsLegacy` (dichiarazioni e `initialization` di `xn_strings`, le 175 voci di `DEH_Init` che puntavano a testi o array di `xn_strings`, cicli scritti per esteso). Per i 165 testi stesso valore unita' per unita'; per i 55 elementi degli array stesso valore; copie indipendenti dai testi da entrambe le parti; le 116 voci della tabella con stesso nome, ordine, gruppo e testo; la **sequenza completa** di 175 voci (testi e copie, nell'ordine di `DEH_Init`) con stessi nomi, tratti e variabili, alias compresi; sostituzione per nome (prima voce con il nome) e per testo (prima voce con il valore: per `QUIETUS ASSEMBLED` cambia la copia `fourthWeaponText[0]`, non `TXT_WEAPON_F4`) con le stesse variabili cambiate. Prova del test: puntando `DETAILHIGH` a `DETAILNORM` falliscono 4 test.
- **Build e test**: `Doom32`, `Heretic32`, `Hexen32`, `Strife32`, le quattro versioni GL e `ddc_hexen` a Win32 e Win64 (avvisi Win32 di `Hexen32` e `GLHexen32` 122 e 73 come sulla base); suite `Rules.Hexen` 42 (33 + 9), `OpenGl.Hexen` 46, `Dehacked` 131, `Hud` 168, `EngineSystem` 132 (129 a Win64) verdi a Win32 e Win64 (i 3 test in meno di `EngineSystem` a Win64 sono sotto `{$IFDEF CPUX86}`, preesistenti). `build.bat strati`: 0 violazioni nuove. Stile (`Controlla-Stile.ps1 -Completo` sulle 12 unit toccate, base contro nuovo; `-Diff master..HEAD` non era usabile perche' `master` era gia' avanzato con il merge di Heretic): `xn_strings` ora conforme, per unit nessuna regola peggiora tranne S17 (informativa, `m_menu` 62 -> 64). **Giochi, golden e salvataggi non eseguiti** (li esegue chi integra; i testi non entrano nei salvataggi, i golden dei fotogrammi di Hexen si').

### 18.7 Unificazione dei lettori di Base (2026-12-17, base `5aec7f9aa`)

**Forma**: la unit `IdTech1\Base\DelphiDoom.Engine.GameTexts.Types.pas` dichiara `TGameTexts = T<Gioco>Texts` (`THereticTexts` con `HERETIC`, `THexenTexts` con `HEXEN`, `TStrifeTexts` con `STRIFE`, `TDoomTexts` altrimenti, quindi anche Radix e Speed che definiscono `DOOM`); `uses` di `h_strings`, `xn_strings` o `d_englsh` sotto le stesse direttive. E' un alias di tipo: nessun codice generato.

**Rami diventati uno** (i nomi sono in tutte e quattro le classi, controllati uno per uno): `DelphiDoom.Engine.Hud.Environment` (`HUSTR_MSGU`, `HUSTR_TALKTOSELF1..5`: da cinque rami a uno in due metodi), `am_map` (`AMSTR_FOLLOWON/OFF`, `GRIDON/OFF`, `ROTATEON/OFF`, `MARKEDSPOT`, `MARKSCLEARED`: cinque blocchi da cinque rami a uno), `hu_stuff` (`HUSTR_PLRGREEN..PLRRED` e `HUSTR_KEYGREEN..KEYRED` per Doom, Heretic e Hexen: tre rami a uno). **Resta** in `hu_stuff` il ramo di Strife (`HUSTR_PLAYER1..8`, nessuna chiave di destinazione: la struttura e' diversa). Tolti i rami `{$ELSE}` che leggevano i vecchi nomi senza classe (non esistono piu' in nessun gioco) e i commenti 'gli altri giochi hanno ancora le variabili'.

**Verifica**: i 14 programmi (`Doom32`, `Heretic32`, `Hexen32`, `Strife32`, le quattro GL, `Radix32`, `SpeedHaste32`, i quattro `ddc_*`) compilano a Win32 e Win64. Nei `.map` di `Doom32`, `Heretic32`, `Hexen32` e `Strife32` (Win32 Release, base costruita dal commit di partenza) gli indirizzi di tutti i simboli `T*Texts.*` sono uguali (306, 288, 330, 238) e le unit di `.itext` hanno gli stessi nomi e le stesse dimensioni nello stesso ordine; l'unica differenza e' `.text` +0x2C/0x30 nell'unit del programma (il nome della unit nuova nella tabella delle unit). `Controlla-Rebinding.ps1 -Base 5aec7f9aa` 0 in 4 unit; `Controlla-Defs.ps1` uguale alla base; `Omonimi-Map.ps1` 0 da legare e 39 privati per gioco, come prima. Giochi e golden non eseguiti.

### 18.8 Stato finale e cosa resta (2026-12-17, base `e0c16099d`)

**Le cinque variabili di Hexen non sono state portate** (`TextKeyMessages`, `artifactMessages`, `fourthWeaponText`, `weaponPieceText`, `startmsg` di `xn_strings`; restano variabili di unit riempite dalla `initialization`, come in 18.6). Motivi, uno per uno:
- **Forma `class var` + `class constructor`**: i valori delle quattro copie sono costanti scrivibili della classe (`THexenTexts.TXT_KEY_STEEL`...), non espressioni costanti, quindi non esiste un inizializzatore dichiarativo: serve codice eseguito. Spostarlo in un costruttore di classe cambia la forma dell'avvio (una routine in piu' e la sua chiamata in `.itext`, il `$ClassInitFlag` oggi impostato dal costruttore implicito deve passare dal costruttore esplicito) e l'ordine dentro la unit non e' piu' quello del blocco `initialization` ma quello dei costruttori di classe: non e' dimostrabilmente uguale e la richiesta era `.itext` uguale per unita'.
- **Forma `class var` riempita dalla stessa `initialization`**: codice identico, ma i simboli cambiano nome e indirizzo (`xn_strings.TextKeyMessages` diventa `xn_strings.THexenTexts.TextKeyMessages`) e, soprattutto, il lettore condiviso non si puo' qualificare: `TextKeyMessages` e' letto non qualificato da `Base\p_acs.pas` e `Base\udmf_spec.pas`, che compilano anche per Doom, Heretic e Strife, dove l'array e' una costante di `doomdef` (non di `TDoomTexts`, `THereticTexts` ne' `TStrifeTexts`, fuori da questa area). Con `TGameTexts.TextKeyMessages` servirebbe prima portare anche quei tre array, altrimenti un ramo per gioco in `Base`, cioe' il contrario dello scopo. Gli altri quattro array hanno lettori solo in Hexen (`InterRules`, `SpecRules`, `sb_bar`, `d_main`, `deh_main`) ma da soli non cambiano la sostanza: una variabile di unit al posto di una `class var`, nessun vantaggio funzionale.
- **`startmsg` come in Heretic** (costante tipizzata scrivibile di cinque stringhe vuote, tolte le cinque assegnazioni della `initialization`): e' fattibile e giusto, ma accorcia il `.itext` di `xn_strings` (in Heretic da 0x68 a 0x08), quindi fuori dal vincolo di questa fetta; se un giorno il vincolo cade, e' una modifica di cinque righe piu' l'aggiornamento del test `HexenTexts`.
- Il rischio (3) del par. 18.3 resta valido: una `class var` al posto della costante tipizzata puo' rompere le copie che leggono dati statici.

**Rami `{$IF DEFINED(GIOCO)}` di `Base` rivisti** (`git grep -n "T\(Doom\|Heretic\|Hexen\|Strife\)Texts" IdTech1/Base` dice solo `GameTexts.Types`; nessun ramo di lettura per gioco e' rimasto in `am_map`, `hu_stuff`, `Hud.Environment`). Tolto un ramo identico: la `uses` di `DelphiDoom.Engine.Hud.Environment` (`h_strings` / `xn_strings` / `d_englsh`), che non legge piu' nulla dalle tre unit (solo `TGameTexts`) e le riceve gia' dalla unit dell'alias, che sta subito prima nella stessa `uses` (ordine di inizializzazione invariato). **Restano** perche' differiscono davvero: `hu_stuff` ramo di Strife (`HUSTR_PLAYER1..8`, nessuna chiave di destinazione) e la sua `uses` (le costanti di unit `HUSTR_E1M1`... e le macro della chat non stanno nelle classi); `am_map` (`uses` di `h_strings`/`xn_strings` nell'interfaccia e `d_englsh` nell'implementazione) e `m_defs` (`uses` delle stesse unit): non verificato se leggono ancora simboli non di classe; toglierle cambia l'ordine di inizializzazione, da provare con il `.itext`.

**Cosa resta e perche'**:
1. Le cinque variabili di Hexen (sopra): richiedono di accettare un `.itext` diverso (solo `startmsg`) o di portare anche `TextKeyMessages` di Doom e Heretic (altra area).
2. `TextKeyMessages` di `doomdef` (Doom, Heretic, Strife) e `startmsg` di `TStringsState` (Doom): non sono nelle classi dei testi.
3. `uses` di `am_map`, `hu_stuff`, `m_defs` verso le unit dei testi: tolte solo con una build pulita e il confronto del `.itext` per tutti e quattro i giochi.
4. Golden dei fotogrammi, giochi e salvataggi dei quattro giochi: non eseguiti qui (i testi non entrano nei salvataggi, i fotogrammi con messaggi si').

**Verifica**: `Hexen32`, `GLHexen32`, `ddc_hexen` a Win32 e Win64; `Doom32`, `GLDoom32`, `Heretic32`, `GLHeretic32`, `Strife32`, `GLStrife32`, `ddc_doom`, `ddc_heretic`, `ddc_strife`, `Radix32`, `SpeedHaste32` a Win32. `.itext` di `Hexen32` (176 unit) e `GLHexen32` (170) uguale per unita' (nome, dimensione, ordine) alla base `e0c16099d`. `Controlla-Rebinding.ps1 -Base e0c16099d`: 0; `Controlla-Defs.ps1` su tutti i `.map` Win32 Release: nessuna segnalazione oltre ai `NONTROVATO` di sempre.

## 19. Globali delle cartelle condivise di `IdTech1` (#279, #280, #281; 2026-12-17, base `dc068bbed`)

**Metodo**: senza valore -> `class var`, con valore (anche `= nil`) -> costante tipizzata scrivibile della classe (`{$J+}` di `Doom32.inc`; `{$WRITEABLECONST ON/OFF}` intorno alla sezione nelle unit e negli shim che non lo includono). Interfaccia nella classe che la unit aveva gia'; implementazione nella `T*Data`/`T*Local` (salita al posto del primo blocco `var` dove era piu' in basso e i tipi lo permettevano), altrimenti in una classe nuova `T*Data`. Lettori qualificati per parola intera fuori da stringhe, commenti, dichiarazioni (anche di routine omonime, come `FineTangent` di `Script.Environment`) e metodi della classe stessa; i riferimenti `unit.nome` diventano `unit.Classe.nome`; le tabelle delle opzioni prendono `@Classe.nome` (righe comuni di `m_defs`, `Locations` delle due riserve, `Configuration.SoftwareOptions`, `GlConfiguration.Options`, `RegisterExtraKey` di Radix e Speed).

**Censimento** (`Censisci-Globali.ps1`) nelle cartelle `Base`, `OpenGl`, `Radix`, `ScriptEngine`, `Speed`, `EngineSystem`, `Renderer`, `Parity`: da 627 a 157. Portate 463 (370 costanti scrivibili, 89 `class var`, 4 entrambe secondo il gioco: `GLDRAW*` di `v_data`), di cui 38 legate per indirizzo; 7 nomi del censimento (`start`, `stop`, `depth`, `seg`, `mo`, `pass`, `planeheightz` di `r_zbuffer`) erano le etichette dell'inizializzatore di `stubzitem`, non variabili.

**Restano** 157: 149 lette dai giochi (`IdTech1\Doom|Heretic|Hexen|Strife`: opzioni dei menu, `d_main`, `g_game`, salvataggi, `validcount`, `screenblocks`, `finesine`, `finecosine`, `screens`, `pg_*`, `mapvars`, `worldvars`, `videopal` che e' anche `absolute`, ...: le portano gli agenti dei giochi o un passaggio con i quattro giochi insieme), `parity_hooks` (letta nella `finalization`: il distruttore di classe cambierebbe l'ordine), `WIPESCREENWIDTH`, `WIPESCREENHEIGHT`, `w_screen32` (classe diversa secondo la `uses` in Strife), `sndinit` di `radix_logic` (controllo di un `for`), `SineCache*` di `DelphiDoom.Renderer.X87` (`threadvar`).

**Prova** (Win32 Release, build pulite, contro la base): `.itext` stesso ordine in `Doom32`, `GLDoom32`, `Radix32`, `SpeedHaste32` (+8 byte dove una classe ha ora membri gestiti; `radix_logic` e `radix_menu` piu' piccole: sparito il try/finally del corpo dell'initialization); le costanti portate hanno gli stessi byte della base (254, 225, 307, 270; i tre puntatori di `tables` puntano alle stesse tabelle), molte a indirizzi spostati nella `.data`; `Controlla-Defs.ps1` 0 su 21 `.map` (Win32 e Win64); `Omonimi-Map.ps1` 0 da legare (privati da 39 a 1: le riserve delle opzioni sono in classi); `Omonimi-Renderer.ps1` 0 omonimi in tutti e quattro i giochi; `Prova-Costo.ps1`: cambiano dimensione solo l'ultima routine prima della RTTI/VMT di una classe nuova o di un blocco di dati (codice uguale istruzione per istruzione, provato su `R_DrawPlayer`, `I_GetTickCount`, `R_AdjustTeleportZoom`, `TranspoAngle`, `TouchDamage`, `R_GetDrawsegsForRange`, `wipe_Ticker`) e le `Finalization`; disassemblato uguale per `R_PointToAngle`, `R_ScaleFromGlobalAngle*`, 10 delle 256 varianti `R_RenderSegLoop8/32*` (le sole che includono gli `.inc` toccati) e i disegnatori di `r_depthbuffer`; `TH_InterpretACS` e `P_ExecuteActorSpecial` (per tic) hanno lo stesso codice fino al `ret` (cresce solo il blocco di dati che segue). Misura a coppie **non eseguita**. `Controlla-Rebinding.ps1 -Base dc068bbed`: 19 segnalazioni A (`speed_race` 11, `radix_saveg` 4, `deh_base` 2, `i_system` 1, `p_acs` 1), le stesse, riga per riga, della base confrontata con se stessa sulle stesse 184 unit (falsi positivi preesistenti: routine gia' metodi nella base).

**Build e test**: gli 8 giochi, `Radix32`, `SpeedHaste32` e i quattro `ddc_*` a Win32 e Win64; suite Win32 verdi: `Rules` 55, `Rules.Heretic` 47, `Rules.Hexen` 42, `Rules.Strife` 33, `OpenGl` 248, `OpenGl.Doom/Heretic/Hexen` 46, `OpenGl.Strife` 47, `Hud` 168, `EngineSystem` 132, `Configuration` 66, `Dehacked` 138, `Dehacked.Strife` 9, `Script` 131, `ScriptHost` 476. Stile: per file e regola nessun peggioramento tranne S17 (informativa); strati 0 nuove. **Giochi, golden e salvataggi non eseguiti**.

### 19.1 Unione con i rami dei giochi e armonizzazione dei quattro giochi (2026-12-17)

**Situazione di partenza**: sul `master` (`0801f2b11`) i rami dei quattro giochi erano uniti, ma solo Heretic aveva portato nelle proprie classi i nomi che `Base` legge per tutti i giochi, e `Base` li leggeva qualificati (`TGameDefState.SCREENWIDTH`, `TGameSession.key_right`, `TInfoRoutines.states`, ...): `Doom32`, `Hexen32` e `Strife32` non compilavano (`i_main.pas(102): Undeclared identifier 'soft_fullscreen'`). Il ramo del par. 19 (`worktree-agent-aaca9b9e46df9dbb0`) era in conflitto con 17 file.

**Unione** (`5e634d1d5`): i 17 conflitti erano tutti righe uguali a meno della qualifica: il ramo dei giochi aveva qualificato i nomi dei giochi (`SCREENWIDTH`, `SCREENHEIGHT`, `soft_fullscreen`, `gl_fullscreen`, `showfullhdlogo`) con `TGameDefState`/`TMainRoutines`, il ramo del par. 19 i nomi di `Base` con le classi di `Base` (`TAutomapData`, `TRendererDepthBufferLocal`, `TRendererMainLocal`, `TRendererColormapsData`, `TVideoDataRoutines`, `TVideoOutputData`, `TGameWindowRoutines`, `TEntryPointData`, `TWipeData`, `TMiscState`, `TGlMainData`, `TEngineGlOptionReserveData`, ...). Ogni riga e' l'unione delle due qualifiche; dove un lato aveva `doomdef.nome` o `d_main.nome` e l'altro `TGameDefState.nome`/`TMainRoutines.nome` vale la classe, che dopo l'armonizzazione esiste in tutti e quattro i giochi. Nessuna riga aveva due classi diverse per lo stesso nome (controllato rifacendo i conflitti con `git merge-file`: 30 blocchi in conflitto letti, 0 con due classi); nessun marcatore rimasto.

**Schema scelto per i nomi condivisi**: quello di Heretic. Ogni nome che `Base` legge senza `{$IF}` per gioco e' membro della **stessa classe con lo stesso nome** nei quattro giochi; senza valore `class var`, con valore costante tipizzata scrivibile (dove la unit ha gia' un `{$WRITEABLECONST OFF}` prima della classe, `g_game` e `st_stuff` di Strife, la sezione sta tra `{$WRITEABLECONST ON}` e `{$WRITEABLECONST OFF}` come quella vicina):

| Classe (unit) | Nomi | Portati in |
|---|---|---|
| `TGameDefState` (`doomdef`) | `SCREENWIDTH`, `SCREENHEIGHT`, `soft_fullscreen`, `gl_fullscreen`, `zaxisshift`, `EndLumpName`, `displayendscreen` (Hexen senza gli ultimi due: non ha ENDOOM) | Doom, Hexen, Strife |
| `TSoundDataState` (`sounddata`, classe nuova come in Heretic) | `numsfx`, `nummusic` | Doom, Hexen, Strife |
| `TInfoRoutines` (`info`) | `states`, `numstates`, `numrealstates`, `sprnames`, `numsprites`, `mobjinfo`, `pDO_mobjinfo`, `nummobjtypes`, `numrealmobjtypes` | Doom, Hexen, Strife |
| `TGameSession` (`g_game`) | i `key_*` (movimento, sguardo, volo, salto, accovacciarsi, armi, inventario dove c'e'), `usemouse`, `invertmouseturn`, `invertmouselook`, `mouseb*`, `usejoystick`, `joyb*`, `autorunmode`, `keepcheatsinplayerreborn`, `allowplayerjumps`, `allowplayercrouch`; `forwardmove`, `sidemove`, `angleturn` di Strife; `showdemoplaybackprogress` (Doom, Strife) | Doom, Hexen, Strife |
| `TMainRoutines` (`d_main`) | `wipegamestate`, `defaultskill`, `basedefault`, `autoloadgwafiles`, `searchdoomwaddir`, `searchdoomwadpath`, `searchsteampaths`, `additionalwadpaths`, `wads_autoload`, `paks_autoload`, `showmessageboxonmodified`, `showfullhdlogo` | Doom, Hexen, Strife |
| `TMenuRoutines` (`m_menu`) | `mouseSensitivity`, `mouseSensitivityX`, `mouseSensitivityY`, `showMessages`, `shademenubackground`, `keepsavegamename`, `menubackgroundflat` | Doom, Hexen, Strife |
| `TStatusBarRoutines` (`sb_bar` di Hexen, `st_stuff` di Doom e Strife) | `curpos`, `inv_ptr` (letti da `PlayerArtifacts`); `st_palette` (letto da `v_video` accanto a `lu_palette`) | Hexen; Doom, Strife |
| `TGameStatState` (`doomstat`) | `gamemode` | Hexen |
| `TItemsState` (`d_items`, classe nuova) | `weaponinfo` (righe `DOOM_OR_STRIFE` di `p_common` e `TableExport.Weapons`, Radix) | Doom, Strife |

Lettori qualificati per parola intera nelle cartelle dei giochi (per Doom anche `Radix` e `Speed`, che compilano le unit di Doom) e, per i nomi che esistono solo in Doom e Strife, nelle righe di `Base` sotto `DOOM_OR_STRIFE`/`DOOM` o `STRIFE`. Per ogni famiglia il numero delle occorrenze di ogni nome per file e' uguale prima e dopo: la prova ha trovato due righe di una dichiarazione su piu' righe (`key_invleft,`/`key_invright,` di Hexen) cancellate dallo strumento e rimesse prima del commit. **Rami `{$IF}` di `Base`**: nessuno da togliere: il merge di Heretic non ne aveva aggiunti (aveva qualificato le righe comuni) e i gruppi di rami di `Base`, `OpenGl`, `ScriptEngine`, `Radix`, `Speed` uguali a meno della qualifica sono quattro, tutti con classi diverse per gioco (`T*RendererRules`, `G_CmdPlayDemo` di `g_demo` in Hexen, `P_ForceLightning`, `A_NoBlocking`): restano.

**Censimento** (`Censisci-Globali.ps1`, nomi distinti): `master` `0801f2b11` 957 (`IdTech1` 917: Doom 101, Heretic 0, Hexen 88, Strife 101, Base 429, OpenGl 74, Radix 69, Speed 18, ScriptEngine 25); dopo l'unione 487 (Base 130, OpenGl 21, Radix 1, Speed 0, ScriptEngine 2); dopo l'armonizzazione 216 (`IdTech1` 176: Doom 11, Heretic 0, Hexen 5, Strife 3, Base 130, OpenGl 21, Radix 1, Speed 0, ScriptEngine 2). **Restano** nei giochi: in Doom `st_statusbaron` e `st_notdeathmatch` (lasciate di proposito dall'agente di Doom: lette in un `and` per tic e per fotogramma, con `class var` il compilatore lo scrive con salti) e gli otto `MT_*SPLASH*`, `MT_*CHUNK`, `MT_LAVASMOKE` di `info_h` (in Heretic e Hexen sono elementi di `mobjtype_t` e `Base` li legge senza `{$IF}`: la qualifica romperebbe i due giochi); in Hexen i cinque array copiati di `xn_strings` (par. 18.6); in Strife `WIPESCREENWIDTH`, `WIPESCREENHEIGHT`, `w_screen32` di `f_fade` (classe diversa secondo la `uses`, par. 19). Gli altri nomi del censimento in `d_items` e `d_check` (`readystate`, `flashstate`, `ammopershot`, `intflags`, `mbf21bits`, `availabledemo`, `savepath`) sono etichette dei campi negli inizializzatori delle tabelle, non variabili. In `Base` restano le 130 del par. 19 (opzioni lette dai menu dei giochi, `validcount`, `finesine`, `screens`, `pg_*`, `ds_*`, ...): ora i quattro giochi le leggono allo stesso modo e si possono portare in un passaggio solo, ma molte stanno nel percorso caldo e vogliono la prova del codice routine per routine.

**Verifica** (Win32 Release, build pulite, base `dc068bbed` costruita da capo in un worktree a parte): i 14 programmi (`Doom32`, `Heretic32`, `Hexen32`, `Strife32`, le quattro GL, `Radix32`, `SpeedHaste32`, i quattro `ddc_*`) compilano a Win32 e Win64 (build pulite); avvisi Win32 di `Doom32`, `GLDoom32`, `Radix32`, `SpeedHaste32` 154, 105, 159, 157 contro 156, 107, 161, 159 della base, nessun testo nuovo (confrontati `Doom32` e `GLDoom32`). `.itext`: stesse unit nello stesso ordine in `Doom32` (180), `GLDoom32` (174), `Radix32` (195), `SpeedHaste32` (183). `Controlla-Defs.ps1`: 0 variabili piccole su 20 `.map` (i dieci programmi di gioco, Win32 e Win64). `Omonimi-Map.ps1` (`Doom32`/`GLDoom32`): 0 da legare, 1 privato (`saved8087cw`), come dopo il par. 19. `Controlla-Rebinding.ps1 -Base dc068bbed`: 20 segnalazioni A, le 19 del par. 19 piu' `G_FinishedDemoPlayback` in `TGameDemoRoutines.G_CheckDemoStatus` di `g_demo` (Hexen), che era gia' un metodo della stessa classe nella base: falso positivo: compare anche confrontando la base con se stessa (`-Base dc068bbed -Testa dc068bbed -Unita IdTech1/Hexen/g_demo.pas`, riga 221); la unit entra nel confronto perche' l'ha cambiata l'agente di Hexen. **Costo** (`Prova-Costo.ps1` su `Doom32` e `GLDoom32` contro la base): dimensione diversa in 36 e 42 routine, le stesse spiegate nel par. 19 (ultima routine prima di un blocco di dati o della RTTI/VMT di una classe nuova, `Finalization`) piu' quelle elencate qui; `Confronta-Routine.ps1` sulle routine che contengono una riga cambiata dall'armonizzazione (`Doom32`: 79 routine presenti, poi 27 per l'ultimo commit): uguali istruzione per istruzione 72 e 22, tra cui `R_DrawFuzzColumn`, `R_DrawFuzzColumn32` (leggono `SCREENWIDTH`), `A_WeaponReady`, `A_FireCGun` (leggono `weaponinfo`), le regole di `MobjRules` e `DoomRules`; diverse: `G_BuildTiccmd` (per tic, una volta: +2 istruzioni, +4 byte in `GLDoom32`, stessa dimensione in `Doom32` per l'allineamento: `if TGameDefState.mousemove and TGameSession.usemouse` con i due booleani membri di classe si scrive con due salti invece di `movzx`/`and al,[mem]`, la forma gia' vista nel par. 12 e che Heretic ha gia'), `ApplyPatch` di DEHACKED e `M_InitMenus` (all'avvio), `TEngineExportWeapons.Get` (esportazione delle tabelle), `ST_Init` (un operando `imul` mascherato in modo diverso) e quattro con la differenza solo dopo l'ultima istruzione (dati che seguono). Nessuna routine per colonna, span, seg o thinker cambia codice. **Deroga alla regola del percorso caldo (per tic)**: `G_BuildTiccmd` cambia codice; la forma comune dei nomi la impone (`Base` legge `TGameSession.usemouse` per i quattro giochi), Heretic32 ha gia' la stessa forma, va misurata a coppie; in Hexen32 e Strife32 `G_BuildTiccmd` non e' stata confrontata. **Righe di `Base` e `OpenGl` qualificate dall'agente di Heretic e mai compilate prima per Doom**: `Confronta-Routine.ps1` sulle 15 routine di `Doom32` e 25 di `GLDoom32` che leggono un booleano portato (`zaxisshift`, `gl_fullscreen`, `allowplayerjumps`, `showdemoplaybackprogress`, `autoloadgwafiles`): uguali, tra cui `R_DoDrawPlane`, `R_DrawPlanes`, `R_Execute3DTransform`, `R_Fake3DAdjustPlanes`, `P_MovePlayer` (GL), `P_DoBulletSlope`, `SceneDrawer.Draw`, `I_FinishUpdate`; `R_SetupFrame` di `Doom32` ha un operando `cmp` mascherato in modo diverso (stessa istruzione), `OpenWebPage` (console, a freddo) diversa, le altre solo dopo l'ultima istruzione. Misura a coppie **non eseguita**. **Suite** Win32 verdi: `Rules` 55, `Rules.Heretic` 47, `Rules.Hexen` 42, `Rules.Strife` 33, `OpenGl` 248, `OpenGl.Doom/Heretic/Hexen` 46, `OpenGl.Strife` 47, `Hud` 168, `EngineSystem` 132, `Configuration` 66, `Dehacked` 138, `Dehacked.Strife` 9, `TableExport` 150, `Script` 131, `ScriptHost` 476. `build.bat strati`: 0 violazioni nuove. Stile: per file e regola nessun peggioramento tranne S17 (informativa: le qualifiche allungano le righe). **Giochi, golden e salvataggi non eseguiti**.

### 19.2 Le globali di `IdTech1\Base`, percorso caldo compreso (#277, 2026-12-19, base `3853c9836`)

**Censimento** (`Censisci-Globali.ps1`): repository da 216 a 91, `IdTech1` da 176 a 51, `IdTech1\Base` da 130 a 5. Portate 125: usefake3d e r_fakecontrast in un primo commit (prova del costo dei booleani), poi le altre 123.

**Metodo**: quello del par. 19 (senza valore `class var`, con valore costante tipizzata scrivibile) nella classe che la unit aveva gia'. I membri nuovi stanno **per primi e nell'ordine di prima**: la classe segue il blocco `var` che c'era, quindi il compilatore li mette dove stavano. Classi nuove solo dove la unit non ne aveva una (`TMobjOptionsData` in `p_mobj_h`) o per i registri (sotto). `cheat_amap_seq` (am_map) e `tantoangle_ex` (tables) sono costanti tipizzate dichiarate tra le variabili: sono entrate nella classe con loro per tenere l'ordine dei dati. Lettori qualificati con `Tools\Verifica\277\Qualifica-Globali.ps1`. Lo script tocca solo i file che nominano la unit nella `uses` e salta i file che dichiarano un omonimo; i `.inc` li qualifica solo con `-Forza`, dopo aver controllato chi li include. Nessun nome spostato sta in un blocco `with` (controllo sulle righe qualificate; i campi omonimi sono `validcount` di line_t, sector_t, mobj_t e polyobj, i puntatori di `TEngineSoftwareOptionLocations` e `TEngineSharedOptionLocations`, `TimerGame` di `TEngineWorldTime`).

**Registri degli span**: `ds_xfrac`, `ds_yfrac`, `ds_xstep`, `ds_ystep`, `ds_size` (r_span), `ds_scale` (r_flatinfo) e `ds_source32` (r_span32). Erano rimasti globali per un motivo preciso. I corpi `R_DrawSpanMedium*.inc` e `R_DrawSpanNormal*.inc` sono inclusi sia dai disegnatori a un thread, che leggono le globali, sia da quelli a thread di `r_flat8`, `r_flat32` e `r_flat32_ripple`, dove gli stessi nomi sono **locali**. Qualificare quei `.inc` avrebbe fatto leggere le globali anche ai disegnatori a thread, senza nessun errore di compilazione. La soluzione: i registri sono class var di classi non `sealed` (`TRendererFlatInfo` <- `TRendererSpanRegisters` <- `TRendererSpan32Registers`), dichiarate dove c'era il blocco `var` (stessi indirizzi). Le classi dei disegnatori a un thread ne derivano (`TRendererSpanDrawers`, `TRendererSpan32Drawers`, `TRendererSpan32RippleDrawers`), quindi nei loro metodi il nome senza classe e' il membro ereditato, mentre nei metodi a thread vince la locale. I `.inc` condivisi non cambiano di un carattere. Sono qualificati i `.inc` delle pendenze (`R_DrawSlopeMedium*`, solo `r_slopes`) e della nebbia di Hexen (`R_DrawSpanNormalFog*`, solo le due unit a un thread). `dc_source32` (r_column) non aveva questo problema: `r_wall32` e `r_batchsky` hanno solo campi omonimi nei record, e i `.inc` che lo leggono sono tutti a un thread (qualificati con `-Forza`).

**Restano** in `Base` (5):
- `videopal`: `absolute`, senza forma di classe.
- `parity_hooks`: letta nella `finalization`; il distruttore di classe cambierebbe l'ordine del rilascio.
- `WIPESCREENWIDTH`, `WIPESCREENHEIGHT`, `w_screen32` di `f_wipe`: `DelphiDoom.Engine.GlFrameEnder` le legge senza nome di unit, e in Strife sceglie le omonime di `f_fade` con la `uses`. Portarle chiede una classe con lo stesso nome in `f_wipe` e in `f_fade` (cartella di Strife); sono lette solo durante una dissolvenza in OpenGL.

**Indirizzi** (`Tools\Verifica\277\Confronta-Indirizzi.ps1`, Win32 Release, build pulite; `Hexen32` e `Strife32` danno lo stesso quadro):
- In `Doom32` e `Heretic32` tutte le globali spostate hanno lo stesso indirizzo fino a `hu_stuff`.
- Da li' in poi la `.bss` scorre di 4 byte (8 in `Doom32` dopo l'allineamento di `r_segs2`): `THudRoutines` ha ora membri `string`, quindi un `$ClassInitFlag` e un costruttore implicito.
- `allowlowdetails`, `allowhidetails` e `optimizedcolumnrendering` di `r_hires` scorrono di 0x20 nella `.data` (dopo `detailStrings`).
- Il `.itext` ha le stesse unit nello stesso ordine e con le stesse dimensioni, tranne `hu_stuff` (0xD0 -> 0xB0: sparito il try/finally dei suoi `string` dall'initialization).

**Costo** (`Doom32`, `Heretic32`, `Hexen32`, `Strife32` contro `3853c9836`; `Prova-Costo.ps1` segnalerebbe circa 17000 routine per i soli indirizzi spostati, quindi e' sostituito da due strumenti):
- `Tools\Verifica\277\Filtra-Indirizzi.ps1` guarda i byte di ogni routine. Se la dimensione e' uguale e ogni byte diverso sta in una parola spostata di uno spostamento dei simboli (anche delle globali rinominate), della differenza di due spostamenti (le call) o in un indirizzo assoluto nell'immagine, scarta la routine. Su circa 31000 routine per gioco restano 14, 14, 21 e 15 (dimensione diversa compresa).
- `Tools\Verifica\277\Confronta-Molte.ps1` (le maschere e le tabelle dei salti di Confronta-Routine, una sola sessione di cdb) le ha guardate tutte. Con una prima versione del filtro, che lasciava 481 e 482 routine in Doom32 e Heretic32 e 526 e 923 in Hexen32 e Strife32, ha guardato anche tutte quelle. Esito: uguali istruzione per istruzione tra cui `R_DrawSpanLow`, `R_DrawSpanMedium*`, `R_DrawSpanNormal`, `R_DrawSpanNormal_Ripple`, `R_DrawSlopeMedium*`, `R_RenderSegLoop32` e le altre varianti di `r_segs2`, `P_CheckPosition`, `P_CrossSubsector`, `R_Interpolate`, `R_RenderMultiThreadFlats32`.
- Le altre:
  - **CODA**: dati dopo un `ret` (letterali, VMT).
  - **Sfasate**: dati dopo un salto al gestore delle eccezioni (`RunMultipleTics`, `P_SpawnSpecials`).
  - **Artefatti della maschera**: stessi byte, provato su `R_AdjustChaseCamera`.
  - **Oscillazioni gia' note**: `mov edx,[typeinfo]` e `lea eax,[ebp-x]` in ordine scambiato prima di una chiamata della RTL, stesso numero di istruzioni. Sono tutte le routine rimaste nel filtro e quasi tutte non toccate e a freddo (`TList<>.Extract*`, `TClipper.SimplifyPolygon*`, `V_ShrinkFlatTo64x64`, i caricatori di voxel, PCX, WAV, OGG e AIFF, `IdentifyVersion`, `ShapeOf`). L'unica per fotogramma e' `R_VisSlopeFromSubsector` di `Hexen32`: una volta per sottosettore in pendenza visibile, non per colonna.
  - **Codice cambiato davvero**, solo a freddo: `R_Fake3DAspectCorrection` (84 -> 88 byte, si chiama da `R_ExecuteSetViewSize`; un `and` di due booleani membri di classe scritto con salti, la forma del par. 19.1) e `ArbitrateStart` (avvio della rete, un `setne` in un registro); `hu_stuff.Finalization` (i `string` li rilascia il distruttore di classe) e `M_SaveFileName` (l'ultima routine prima della tabella dei campi gestiti di `TArgvRoutines`); in `Hexen32` anche `V_ReadPalette` e `AM_ShutDown`, l'ultima routine prima della RTTI di `TVideoDataRoutines` e `TAutomapRoutines` (stesse istruzioni fino al `ret`).
- **Nessuna routine per colonna, span, seg, pixel o thinker cambia istruzioni.** Misura a coppie **non eseguita**.

**Verifica**:
- `Doom32`, `Heretic32`, `Hexen32`, `Strife32` e `GLDoom32` compilano a Win32 e Win64; `GLHeretic32`, `GLHexen32`, `GLStrife32`, `Radix32`, `SpeedHaste32`, `Speed32` e i quattro `ddc_*` anche.
- Suite Win32 verdi: `Configuration` 66, `Audio` 462, `Common` 52, `Dehacked` 138, `Dehacked.Strife` 9, `Renderer` 200, `OpenGl` 258, `OpenGl.Doom/Heretic/Hexen` 46, `OpenGl.Strife` 47, `Rules` 55, `Rules.Heretic` 47, `Rules.Hexen` 42, `Rules.Strife` 33, `Hud` 168, `EngineSystem` 132, `TableExport` 171, `Input` 59, `Demo` 25, `Script` 131, `ScriptHost` 476, `Speed` 214, `Radix` 807, `GameHost` 89, `Win64` 5.
- `Controlla-Rebinding.ps1 -Base 3853c9836`: 13 segnalazioni A, le stesse della base confrontata con se stessa (`i_system` 1, `g_demo` 1, `speed_race` 11).
- `Controlla-Defs.ps1`: 0 sui `.map` dei quattro giochi, di `GLDoom32` e di `Doom32` Win64.
- `build.bat strati`: 0 violazioni nuove.
- Stile: `-Completo` su base e nuovo, per unit e regola nessun peggioramento tranne S17, che e' informativa (+167: le qualifiche allungano le righe). Le tre S05 nuove (classe dei registri e disegnatori nella stessa unit) sono annotate `stile-ok`.

**Giochi, golden, salvataggi e misura del tempo non eseguiti.**
