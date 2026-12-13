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
2. **Area calda**: niente delega (una chiamata in piu'); i chiamanti si qualificano sul posto. **Da provare nell'ondata 0**: una delega `inline` su una routine calda, verificata con `Prova-Costo.ps1`. Se vale 0 byte, anche le calde possono usare le deleghe e lavorare in parallelo.
3. **Chiusura** (seriale, con script): la delega si toglie, qualificando i chiamanti, se i file chiamanti sono **al massimo 5**; altrimenti **resta per sempre**, elencata in `docs\FACCIATE.md`. Il conto "migrata" e' quello del par. 0bis (una routine che delega e' migrata).

### 0.2 Facciate volute (non si convertono)

| Gruppo | Dove | Routine |
|---|---|---:|
| Composition root `Compose*` | 5 unit `*Composition.pas` | 64 |
| Ganci del registratore GL (indirizzi installati nei puntatori OpenGL) | `Framework\OpenGlBinding\Recorder` | 88 |
| Accessori `P_Configure*` e servizi (`LightRandom`, `DoorRunner`...) | `IdTech1\Base\DelphiDoom.Engine.*.Services` | circa 20 |
| Export delle DLL | `DD*.dpr` | 1 per DLL |
| Regole per gioco scelte dalla `uses` (`P_FindSectorFromTag`, `P_FindSectorFromTag2`, `P_FindLine`, `P_ExecuteLineSpecial`, `P_FindMobjFromTID`, `P_GiveArmor`, `P_SpawnDroppedMobj`, `A_NoBlocking`) | `Engine.World.SpecRules`, `MobjRules`, `PickupGivers`, `EnemyRules` | circa 14 |
| Procedure di thread e callback di Windows (`WorkerThreadProc`, `MidiProc`, `EnumerateFace`) | varie | poche |

## 1. Censimento

### 1.1 Come ho contato

Script PowerShell su `git ls-files` (`.pas`, `.inc`, `.dpr`) all'albero `c22681835`, esclusi `Tests\`, `Tools\`, `Reference\`, `Framework\PascalScript`, `dglOpenGL.pas`, `Strumenti\DD_IDE\SynEdit` (gli script stanno nello scratchpad di sessione, non nel repository).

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

| Area | Unit (routine) | Routine (vere + deleghe) | Globali | Chiamanti | C/F | Classi | Taglia |
|---|---|---:|---:|---:|---|---|---|
| **F01 salvataggi** | `Hexen\sv_save` 78; `p_saveg` Strife 25, Heretic 23, Doom 23; `p_serializer` 14; `sv_*` 4x3 | 171 + 4 | 49 | 13 | F | `TSaveGameRoutines` (per gioco), `THexenSaveRoutines`, `TSaveSerializerRoutines`, `TSaveHubRoutines` | XL |
| **F02 script** | `ScriptEngine\psi_game` 310, `psi_map` 79, `dd_compiler` 65, `psi_system` 38, `psi_globals` 35, `ps_main` 29, `psi_overlay` 18, `ps_import` 9 | 569 + 14 | 39 | 41 | F/T | `TScriptGameImports`, `TScriptMapImports`, `TScriptSystemImports`, `TScriptGlobalImports`, `TScriptOverlayImports`, `TScriptMainRoutines`, `TScriptImportRoutines`, `TScriptCompilerRoutines` | L |
| **F03 DeHackEd e info** | `deh_base` 51, `info_common` 34, `info_export` 11, `sounds` 8, `sc_states` 7, `info_rnd` 6, `sc_consts` 4, `info` x4, `sc_params`, `sc_tokens`, `info_fnd` | 122 + 10 | 81 | 67 | F | una per unit (`TDehBaseRoutines`, `TInfoCommonRoutines`...). Le **tabelle** `info`/`sounddata` restano dati | L |
| **F04 Radix** | 27 unit `radix_*` e `mn_font` (`actions` 60, `menu` 32, `weapons` 29, `codepointers` 26, `hud` 22...) | 296 + 30 | 165 | 17 | F/T | `TRadix<Nome>Routines` | XL |
| **F05 Speed** | `speed_race` 19, `menu` 16, `intermission` 14, `hud` 9, `text` 6, `saveg` 4, `statelog` 3, `controls` 1 | 69 + 3 | 50 | 2 | F/T | `TSpeed<Nome>Routines` | S |
| **F06 OpenGL legacy** | `mdl_script_functions` 50, `gl_render` 42, `gl_tex` 28, `gl_main` 21, `mdl_script_model` 18, altre 14 unit | 212 + 16 | 128 | 67 | C (scena) / F | `TGl<Nome>Routines`, `TModelScript<Nome>Routines` | L |
| **F07 sistema e avvio** | `i_system` 46, `z_zone` 20, `mt_utils` 19, `i_startup` 13, `i_midi` 12, `i_midi_legacy` 12, `i_mikplay` 9, `m_argv` 8, `d_check` x3, altre `i_*`/`c_*` | 184 + 4 | 80 | 283 | F (`z_zone`, `mt_utils` T) | `TSystemRoutines`, `TZoneRoutines`, `TWorkerRoutines`... una per unit | L |
| **F08 `g_game` e demo** | `g_game` Doom 64, Strife 61, Heretic 58, Hexen 41; `g_demo` 14. Comprende C4 (`G_DoCompleted`) e C13 | 185 + 53 | 428 | 110 | F (`G_Ticker`, `G_BuildTiccmd` per tic) | `TGameRoutines` (per gioco), `TGameDemoRoutines` | L |
| **F09 `d_delphi`** | `Common\d_delphi` 109, 22 `asm` | 100 + 9 | 4 | 320 | C/F | `TDelphiRoutines` (una sola, le classi della unit restano) | XL |
| **F10 video e automap** | `v_video` 82 (D1, D2), `am_map` 34, `i_video` 15 (D4), `f_wipe` 9, `v_displaymode` 4, `hu_lib`, `v_data` | 138 + 8 | 107 | 79 | T (per fotogramma) | `TVideoRoutines`, `TAutomapRoutines`, `TVideoOutputRoutines`, `TWipeRoutines`... | L |
| **F11 Hexen e Strife propri** | `p_acs` 17, `p_dialog` 17, `p_mapinfo` 15, `s_sndseq` 10, `p_things` 8, `p_anim` 7, `p_simpledialog` 5, `p_ambient`, `acs`, `p_animdefs`. Comprende il test di C16 | 79 + 5 | 72 | 53 | F/T | una per unit | M |
| **F12 oggetti e giocatore** | `p_mobj` 29, `p_enemy` 9, `p_user` 8, `p_pspr` 8, `p_inter` 6, `p_aaptr` 5, altre 12 | 74 + 17 | 16 | 129 | **C** (thinker) | una per unit (`TMobjBaseRoutines`...) | M |
| **F13 mappa e special** | `p_map` 34, `p_sounds` 15, `p_spec` 11, `p_easyslope` 11, `p_lights` 11, `p_genlin` 7, `w_sprite` 7, `p_ceilng` 6, altre 10 | 118 + 7 | 134 | 113 | **C** (`p_map`) / F | una per unit | L |
| **F14 flusso** | `vx_base` 11, `s_pk3sounds` 3, `D_DisplayHU` in `d_main` x4 (A31) | 18 | 2124 (menu, HUD, testi) | 5 | T/F | classi gia' presenti (`TMainRoutines`), `TVoxelRoutines` | XS |
| **R1 renderer dati e cache** | `r_data` 41, `r_fake3d` 14 (E7), `r_pk3textures` 8, `r_aspect` 7, `r_colormaps` 7, altre 16 (E10) | 116 + 10 | 127 | 90 | F, con `R_Get*` caldi | una per unit; in `r_data` si estende `TRendererData` | L |
| **R2 colonne e span** | `R_DrawColorColumnHi_bc.inc` 60 (in `r_colorcolumn`), `R_Wall8_BatchFuncs.inc` 32, `R_Wall32_BatchFuncs.inc` 32, `r_colorcolumn` 13, `r_trans8` 13, `r_flat32` 9, `r_flat8` 8, `r_batchsky` 6, `r_diher` 6, `r_mmx` 2, `r_col_fz` x3 | 184 | 595 | 10 | **C** (colonna, span) | classi accanto a quelle esistenti (`TRendererColorColumns`, `TRendererWallBatch8/32`...) | L |
| **R3 clipper** | `r_clipper` 84, `r_cliputils` 1 (decisione 2) | 83 + 2 | 0 | 2 | **C** | `TClipper` | M |
| **C1 aritmetica** | `m_fixed` 33 (A8, A9), `m_rnd` 16, `tables` 6, `p_local` 5, `m_cheat` 3, `doomtype` 2 | 45 + 20 | 8 | 124 | **C** | `TEngineFixedRoutines`, `TEngineRandomRoutines`, `TEngineTables`... | M |
| **S strumenti** | `Xcom32.dpr` 10, Launcher circa 33, `Ddc` 13, `ParityTool` 6, `ps_dll` 5, MP3 5, `DD_IDE`/`DD_Tools`, altri `.dpr` | 91 | 112 | 5 | F | una per unit; gli export delle DLL restano | M |
| **P aiuti privati** | 267 unit `DelphiDoom.*`, divise per cartella: `Framework`+`Games`+`Strumenti` (P1) e `IdTech1`+`IdTech4` (P2) | 577 | - | 0 | come la unit | metodi `strict private static` della classe che c'e' | 2 x M |
| **A adattatori esportati** | `Engine.*.Thinker` (porte, soffitti, piattaforme, pavimenti), `World.SectorSearch`, `FrictionPushers`, `Player*`, `SpecialRespawn`, `Overlay.Commands` (le non volute delle 118) | circa 60 | - | - | **C** | la classe della unit | M (con F12/F13) |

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
| R1 | golden fotogrammi | PK3 (`Prova-Pk3.ps1`), colormap personalizzate, `R_InitTexturesOld`, fili |
| R2, R3 | golden fotogrammi, `Prova-Costo`, misura a coppie | **varianti di dettaglio alto** (colonne a colori, lightmap) non esercitate da 640x480 `detaillevel` 2/3 |
| C1 | golden di stato, DUnitX a 32 e 64 bit, misura a coppie (A8) | - |
| S, P | suite DUnitX delle librerie, build | programmi interattivi |

### 2.2 Ostacoli da controllare caso per caso

- **Callback per indirizzo**: `@PS_*` e gli accessori di proprieta' `(Self: TRTL...; var T)` di F02; procedure di thread (`mt_utils`, batch dei renderer, `stdcall`); `LoadState`/`StoreState` di porte e piattaforme; `menuitem_t` e tabella di `m_defs`. Un metodo statico ha la stessa forma di una procedura, ma convenzione di chiamata e `of object` vanno controllati.
- **Metodi anonimi**: in `udmf_spec` hanno costato +1736 byte (par. 11.33, 11.37): non introdurne.
- **Omonimi risolti dalla `uses`**: con le deleghe restano come sono; in chiusura non si qualificano (sono facciate volute).
- **`inline` e `overload`** tra unit: `inline` richiede che il corpo sia visibile prima dell'uso; controllare con `Prova-Costo`.

## 3. Ordine delle ondate

Dentro un'ondata le unit toccate da agenti diversi sono **disgiunte**. `Composition`, `.dpr`, `.dproj` e `docs\FACCIATE.md` li tocca solo chi integra.

| Ondata | Agente 1 | Agente 2 | Agente 3 | Agente 4 | Perche' qui |
|---|---|---|---|---|---|
| **0 preparazione** | golden e sonda (un agente) | | | | senza, le altre non si provano |
| **1 fredde** | F02 | F04 | F05 + F14 + S | P1 | isolate, pochi chiamanti |
| **2 fredde** | F01 | F03 | F07 | F11 | |
| **3 fredde e tiepide** | F06 | F08 | F10 | P2 | F06 dopo lo stato di #177 |
| **4 calde, logica** | F12 + A (thinker) | F13 + A (mappa) | C1 | - | chiamanti in comune: in serie se la sonda non da' 0 byte |
| **5 calde, renderer** | R1 | R2 | R3 | - | una misura a coppie per ondata |
| **6 `d_delphi`** | F09 da solo | | | | 320 file chiamanti |
| **7 chiusura** | deleghe da togliere, globali (decisione 4), misura a coppie finale, documenti | | | | seriale |

**Stima: l'ondata 0 piu' 7.** Se la sonda del par. 0.1 da' 0 byte, le ondate 4 e 5 vanno in parallelo pieno; se le calde devono qualificare in serie, contare 2 ondate in piu' (totale 0 + 9).

Protocollo di ogni agente: converte solo le sue unit; script di conversione con la modalita' "delega" (ondata 0); build; prova meccanica; un commit per unit, cosi' un'unit che non passa si annulla da sola. L'integratore esegue suite, corpus e golden dopo i merge.

## 4. Cosa serve prima (ondata 0)

1. **Sonda della delega `inline`** su una routine calda (`Prova-Costo`): decide la forma delle ondate 4-5.
2. **Script**: `Converti-InClasse.ps1`/`Converti-Renderer.ps1` con la modalita' "delega" e uno per togliere le deleghe (`Qualifica-Incrociate.ps1` lavora dentro una sola unit).
3. **Golden mancanti**: stato e fotogrammi per `Radix32` e `Speed32` (oggi solo copioni); automap (D8); un confronto vecchio/nuovo con `detaillevel` alti (`-ExtraIni`, con `-RefExe`); una raccolta di patch DEH e uno script che chiami un campione largo delle funzioni di F02.
4. **`R_InitTexturesOld`** (Strife): gira solo con il `TEXTURE1` del teaser (riconosciuto per CRC), che non c'e'. Proposta: nessun WAD; portare il lettore nel metodo di `r_data` e provarlo con un DUnitX che confronta, su `PNAMES`/`TEXTURE1` sintetici, con la copia letterale del testo di oggi (schema gia' usato per `TTextureDefsPk3Writer`). Se l'utente ha il WAD del teaser, vale un golden in piu'.
5. **Eseguibili di riferimento** (Win32 e Win64, `.map` compresi) dell'albero di partenza, rifatti a ogni ondata.
6. **Cancello di stile**: le unit storiche medie toccate andrebbero portate a norma per intero (decisione 5).

## 5. Decisioni che restano all'utente

1. **Facciate storiche.** Raccomando il par. 0.1: nelle fredde il nome resta come delega; in chiusura si toglie se i file chiamanti sono al massimo 5, altrimenti resta, dichiarata. Alternativa "nessuna facciata": qualificare i 608 file chiamanti in passi seriali (piu' 3-4 ondate).
2. **`r_clipper`** (licenza BSL, codice di terzi nel sorgente, E2): non e' tra le esclusioni date. Raccomando di **lasciarlo fuori** (si confronta con l'originale). Il decoder MP3 per `docs\LICENZE.md` e' codice DelphiDoom GPL: **dentro** (in S).
3. **Voci chiuse per costo misurato** e non riaperte (B1, B2, C11 stato nel mondo; E15, E16, E17 rami nei cicli, `.inc`, contesti di colonna) e i `{$IF}` di gioco/`OPENGL` (E14, E18): non sono "routine non a classi". Raccomando che **restino chiuse** (romperebbero la regola del 5%), E18 in #252, E19 (renderer in parallelo) e' una funzione nuova, non migrazione.
4. **Globali.** Raccomando: quelle di **stato** diventano `class var` della classe della stessa unit, in chiusura, con script; **testi DEH, tabelle legate per indirizzo (`m_defs`, `menuitem_t`) e `info`/`sounddata` restano dati**. Vanno qualificati i lettori (fino a 551 file).
5. **Stile.** La conversione tocca unit storiche non a norma. Raccomando: conversione **a testo invariato**, violazioni nuove zero nel codice aggiunto, il resto ai lotti della #260 (dichiarato nel commit). Portare a norma per intero ogni unit toccata raddoppia almeno il lavoro e toglie la prova "stesso testo".
6. **Perimetro largo.** Raccomando di tenere dentro OpenGL legacy (F06, coordinata con #177/#248), gli aiuti privati delle `DelphiDoom.*` (P, meccanico) e gli strumenti (S).
