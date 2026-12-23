# Doom3 (senza renderer)

Programma console che avvia il motore di Doom 3 portato (issue #255), carica una mappa, fa girare N fotogrammi del
gioco e stampa un riepilogo (`-headless`): senza finestra, suono, rete ne' input. C'e' anche `-viewmap`, un
visualizzatore della geometria di una mappa (sotto).

```
Tools\build.bat doom3 Release both
bin\Win32\Release\Tools\Doom3.exe -headless -frames 60 +set fs_basepath "<cartella di Doom 3>" +map game/mars_city1
```

| Argomento | Significato |
|---|---|
| `-headless` | obbligatorio |
| `-frames N` | fotogrammi da eseguire (60) |
| `+set fs_basepath <cartella>` | cartella che contiene `base\` (predefinita: quella dell'eseguibile) |
| `+set fs_game <mod>` | cartella del mod |
| `+set fs_savepath <cartella>` | dove il motore scrive `base\config.spec` (predefinita: `doom3save` accanto all'eseguibile) |
| `+map <nome>` | mappa `maps/<nome>.map` |

Le opzioni del programma (`-headless`, `-frames`) vanno prima del primo `+`.

Comando del gioco per le prove: `damage <nome dell'entita'> <danno>` (come `Cmd_Damage_f`: `damage_moverCrush` scalato
dal numero, dal mondo; serve il giocatore). Con `wait` si sceglie il fotogramma, per esempio
`+map game/mars_city1 +wait 100 +damage tim_char_sentry_1 310` uccide una sentinella, che cade come ragdoll.

Codici di uscita: 0 fatto (anche se il gioco chiude la sessione); 1 errore del motore o della mappa; 2 riga di
comando errata.

Una mappa puo' chiederne un'altra (`target_endlevel`, `target_sessioncommand`): il programma continua su quella e il
riepilogo ha in testa la riga `session command: <comando>`. Con `died` o `disconnect` il gioco finisce: dopo quella
riga c'e' `the game ended the session after N frames` e il codice di uscita e' 0. Una mappa chiesta che non esiste e'
un errore (1).

Riepilogo:

```
map: maps/<nome>
frames: N
game time: <ms> ms
entities: <entita' nella tabella>
warnings: <avvisi distinti>
sound emitters: <emettitori delle entita'> (<quelli con un suono acceso> playing)
sounds playing: <canali accesi>
sound blocks: <blocchi mescolati> (<con suono>, peak <valore massimo>, most sounds in a block <canali>)
render world (presented by the game): <luci puntiformi> point lights (<con prelight>), <proiettate> projected lights (<in qualche area> in areas), <modelli del .proc>, <md5>, <senza modello di rendering>
render world calls: entities <aggiunte> added, <aggiornate> updated, <liberate> freed; lights <aggiunte> added, <aggiornate> updated, <liberate> freed
render, 8 views from the player: <superfici ambiente>, <luci> (<proiettate>, <nebbia>, <fusione>), <superfici di luce> (<con triangoli>, <indici illuminati>; <di luci proiettate>), <ombre> (<volumi>: <turbo>, <statici>, <prelight>; <di modelli md5>, <di luci proiettate>), <interazioni>
render lights and passes: <luci> lights, <riferimenti alle aree> area references; <luci passate dal flusso dei portali> flowed through the portals (<loro riferimenti>, <con un'area due volte>); <modelli con skin> models with a skin; <passate di disegno delle viste> draw passes in the views (<luci disegnate>, <nebbia>, <fusione>)
render guis and subviews: <gui sulle superfici> gui surfaces (<dell'entita'> of an entity), <sottoviste> subviews (<specchi> mirrors), <superfici di decalcomanie> decal surfaces in the views
render decals: the game projected <decalcomanie> decals and <overlay> overlays; <entita'> entities with <blocchi> decal blocks (<triangoli> triangles), <con overlay> with overlays; <viste delle sottoviste> subview scenes, depth <profondita'>
render particles: <entita'> entities with a particle model; <superfici> particle surfaces in the views, <particelle vive> particles alive (<indici> indexes)
render static models: <entita'> entities with a static model of a file (.ase, .lwo, .ma); <modelli distinti> distinct models (<cubi di default> default cubes), <superfici> surfaces, <vertici> vertexes, <indici> indexes
render effects: the model and particle actions of the effects added <definizioni> entity definitions, updated <aggiornate>, freed <liberate>; <nomi senza modello> without a model
```

L'ultima riga (settima fetta, in coda: le righe di prima non cambiano) conta nelle 8 viste le gui decise sulle superfici
disegnate (chiavi `gui`, `gui2`, `gui3` presentate dal gioco), le sottoviste decise (non fatte) e le superfici delle
decalcomanie. Su `mars_city1` (600 fotogrammi, Win32 e Win64 uguali): `2 gui surfaces (2 of an entity), 0 subviews
(0 mirrors), 0 decal surfaces`; le altre righe sono quelle della sesta fetta.

L'ultima riga (ottava fetta, in coda) conta le decalcomanie e gli overlay proiettati dal gioco (`idGameLocal::ProjectDecal`,
`idEntity::ProjectOverlay`), le definizioni con decalcomanie e overlay nel mondo e le viste fatte per le sottoviste
nelle 8 viste (ricorsive, con la profondita' massima). Su `mars_city1` (600 fotogrammi, Win32 e Win64 uguali):
`the game projected 0 decals and 0 overlays; 0 entities with 0 decal blocks (0 triangles), 0 with overlays; 0
subview scenes, depth 0` (nessun `func_splat` nella mappa e nessun `func_fx` con decalcomania nei primi 9,6 s).

L'ultima riga (gui disegnate, 2026-12-19, in coda: le righe di prima non cambiano) viene da `TD3GuiSystem`: le gui
delle chiavi `gui`, `gui2`, `gui3` di ogni entita' del gioco lette dal gestore delle gui di `IdTech4\Gui`
(`AddRenderGui`/`UpdateGuiParms`: uniche se l'entita' ha un `gui_parm`), poi `R_RenderGuiSurf` su ogni superficie gui
delle 8 viste (`TD3GuiSurfaceRenderer` e `TD3GuiModel` di `IdTech4\D3Render`) e i conteggi di cio' che il gui model
emette. Segue una riga `gui warning: <testo>` per ogni avviso distinto delle gui (non passano dal log del motore, la riga
`warnings:` non cambia).

```
render guis drawn: <gui nel gestore> guis loaded (<uniche>) for <chiavi gui> gui keys of <entita'> entities (<non lette>), <materiali> materials; <superfici gui nelle viste> gui surfaces in the views, <disegnate> drawn (<senza gui>, <senza coordinate di texture>, <di decalcomanie>), <quad> quads drawn by the guis; the gui model emitted <superfici> surfaces, <vertici> vertexes, <indici> indexes; <avvisi> gui warnings (<distinti>)
```

Su `mars_city1` (600 fotogrammi, Win32 e Win64 uguali): `96 guis loaded (46 unique) for 156 gui keys of 113 entities
(0 not read), 64 materials; 2 gui surfaces in the views, 2 drawn (0 without a gui, 0 without texture coordinates, 0 of
decals), 586 quads drawn by the guis; the gui model emitted 28 surfaces, 2344 vertexes, 3516 indexes; 16 gui warnings
(1 distinct)` e
`gui warning: idDict::FindKey: empty key`. Le gui sono lette alla fine dei fotogrammi (l'originale le legge allo spawn):
cio' che il gioco fa alle gui durante la partita (stati, `Trigger`) non c'e', e tutte si ridisegnano al tempo di fine
partita. I quad sono le chiamate `DrawStretchPic` del device context (anche quelli tagliati via). Le cifre di
`mars_city1` non hanno un confronto col C++: lo hanno i pezzi (gui di `IdTech4\Gui`, gui model e `R_RenderGuiSurf`).

Le tre righe del rendering (fase 8, quinta fetta) vengono dal **gioco**: dopo ogni fotogramma `TD3RenderPresenter`
(`IdTech4\D3Game`, collegato da `TD3GameComposition` con le `ID3RenderModels` di `TD3Md5RenderModels`) presenta al
mondo di rendering le luci non nascoste e i modelli delle entita' (modelli del `.proc` e MD5 posati dall'animator),
come `idEntity::Present` e `idLight::PresentLightDefChange`; alla fine `TD3RenderSummary` fa girare il frontend su 8
viste dall'occhio del giocatore, con la geometria vera, e conta. Su `mars_city1` a 600 fotogrammi (Win32 e Win64):
459 luci puntiformi (258 con prelight), 6 proiettate (6 in qualche area), 420 modelli del `.proc`, 64 MD5, 562 senza
modello di rendering; 484 entita' aggiunte e 21232 aggiornamenti (gli MD5 animati; 21215 a Win64: i parametri si confrontano bit per
bit e alcuni trasformati differiscono nell'ultimo bit tra x87 e SSE), 465 luci aggiunte; 337 superfici
ambiente, 54 luci (2 proiettate), 463 superfici di luce (tutte con triangoli, 81105 indici; 4 di luci proiettate), 48
ombre (26 turbo, 22 prelight; 19 di MD5, 2 di luci proiettate), 482 interazioni. Togliendo le proiettate (prova a mano,
non nel codice) i numeri sono quelli della sonda della quarta fetta, che non c'e' piu': 52 luci, 459 superfici di
luce, 80193 indici, 46 ombre (24 turbo, 22 prelight, 17 di MD5), 453 interazioni.

La quarta riga (sesta fetta) conta le luci del mondo e i loro riferimenti alle aree, quelle che prendono le aree dal
flusso dei portali (`FlowLightThroughPortals`: prelight e materiale che fa ombra), i modelli presentati con la chiave
`skin` e le passate del comando di disegno delle 8 viste (`TD3DrawViewPlan`). Su `mars_city1` a 600 fotogrammi, uguale
a Win32 e Win64: 465 luci, 643 riferimenti; 259 passate dal flusso (395 riferimenti, 10 con un'area due volte); 5
modelli con skin; 173 passate di disegno (41 luci disegnate, nessuna di nebbia o di fusione). Le tre righe di prima hanno
gli stessi totali di prima del flusso (si confrontano solo i totali, non le liste).

Il suono (`IdTech4\D3Sound`) gira su un dispositivo **nullo**: nessuna scheda audio, i blocchi di 4096 campioni
stereo sono mescolati e contati, non ascoltati. Il tempo del mixaggio avanza di 16 ms a ogni tic (non con l'orologio
della macchina), quindi i contatori sono gli stessi a ogni esecuzione. I campioni WAV e OGG si leggono dai PK4 alla
prima volta che un'entita' li suona.

## Il backend ARB2: `-record` e `-glwindow` (fetta 9, 2026-12-23)

Il renderer di Doom 3 intero (frontend di `IdTech4\D3Render`, backend ARB2 di `IdTech4\D3Backend`) sui fotogrammi del gioco:
per ogni fotogramma la vista del giocatore (`idPlayer::CalculateRenderView`: la camera dell'introduzione, poi gli occhi)
passa da `TD3BackendSceneAdapter` e la esegue `TD3Backend`, con le immagini dei materiali lette dai pk4 (`TD3ImageManager`,
TGA e programmi delle immagini), i programmi ARB di `glprogs/`, le ombre a stencil e le interazioni.

```
bin\Win32\Release\Tools\Doom3.exe -record calls.txt -frames 160 -from 101 +set fs_basepath <cartella> +set fs_savepath <cartella> +map game/mars_city1
bin\Win32\Release\Tools\Doom3.exe -glwindow +set fs_basepath <cartella> +set fs_savepath <cartella> +map game/mars_city1
```

| Argomento | Significato |
|---|---|
| `-record <file>` | nessuna finestra ne' contesto: il dispositivo che registra (`TD3RecordingGlDevice`) scrive nel file le chiamate GL di ogni fotogramma, ognuno chiuso dalla riga `FRAME <nome> calls=N sum=<FNV-1a>` |
| `-glwindow` | una finestra con un contesto OpenGL vero (`TD3GlDevice` su `dglOpenGL`); gira finche' la si chiude (o per `-frames N`), un fotogramma del gioco ogni 16 ms; **nessun input**: si guarda il gioco che va da solo. Prova a mano: `docs\PROVE_A_MANO.md`, N1 |
| `-frames N` | fotogrammi del gioco (60 con `-record`; senza limite con `-glwindow`) |
| `-from F` | `-record`: il primo fotogramma disegnato (1); quelli prima girano senza disegno |
| `-width W -height H` | misura della vista (640 x 480); con `-glwindow` anche della finestra, che si puo' ridimensionare |

Riepilogo di `-record` (dopo i fotogrammi, un fotogramma in piu' con le 8 viste del riepilogo di `-headless`):

```
backend start: <chiamate dell'avvio del renderer: R_ARB2_Init e i programmi>
backend frame <n>: <chiamate> calls, <glDrawElements> draws, sum <FNV-1a delle righe>, stable sum <senza le coordinate alias>, names <FNV-1a dei soli nomi>
backend summary: ... (le 8 viste)
backend frames: <fotogrammi> recorded (from frame F, W x H), <chiamate> calls (<min> to <max> a frame), <disegni> draws (<min> to <max> a frame), sum of the sums ..., of the stable sums ..., of the names ...
backend summary views: <scene> scenes, <viste> views in <comandi> commands, <chiamate> calls, <disegni> draws, sum ..., stable sum ...
backend images: <immagini> in the table (<di file>: <caricate> loaded, <non caricate> not loaded)
backend image not loaded: <nome>          (una per immagine che il file non ha dato: pixel di default, come l'originale)
backend programs: <programmi> in the table, <caricati> loaded, ARB2 path 0|1
backend scene: <superfici senza vertici interi>, <superfici gui non disegnate>, <ombre lasciate fuori>, <cinematiche aperte>
backend warnings: <avvisi> (<distinti>)   e una riga backend warning: <testo> per ognuno
backend failures: <ED3BackendException contate>   (e backend first failure: <testo>)
backend file: <file>
```

**`sum` e `stable sum`.** `RB_StencilShadowPass` dell'originale riabilita `GL_TEXTURE_COORD_ARRAY` dopo le ombre, e le
interazioni disegnano con il puntatore delle coordinate di una superficie precedente (sui driver dell'epoca l'attributo 8
del programma lo sostituisce): il registratore fa l'impronta di quell'array per gli indici del disegno, cioe' **legge oltre
la copia di quella superficie**. Con la cache dei vertici di prima (un array per copia) leggeva memoria del heap e `sum`
cambiava tra due esecuzioni; dal 2026-12-23 `TD3VertexCache` mette le copie di un fotogramma una dopo l'altra in blocchi di
2 MB azzerati e tenuti (come i `tempBuffers` di `idVertexCache`) e la lettura trova i vertici che seguono, o zeri: `sum` e'
deterministica. `stable sum` e' la stessa impronta senza quel campo (`TD3FrameCallCounter.WithoutAliasedTexCoord`), utile
per confrontare con un flusso in cui quel puntatore vale altro.

Su `mars_city1` (2026-12-23, `-frames 160 -from 101`, Win32 due volte e Win64): **60 fotogrammi, 122360 chiamate (da
2021 a 3075 per fotogramma), 8040 `glDrawElements` (134 per fotogramma), 0 fallimenti, 331 immagini (309 di file: 290
caricate, 0 non caricate; le altre 19 non sono mai state legate), 22 programmi caricati**; il file delle chiamate dei 60
fotogrammi e' **uguale byte per byte nelle due esecuzioni a Win32 e a Win64** (somma delle somme `58b96d8c023321fc`, delle
somme stabili `335a771bbcb50d2c`, dei nomi `4d2234818ed22d16`). Le 8 viste del riepilogo: 43921 chiamate, 2307 disegni,
uguali a Win32 e Win64; `sum` uguale tra due esecuzioni a Win32 ma non tra Win32 e Win64: 18 righe `glDrawElements` dei
volumi d'ombra (vertici di 16 byte della cache delle ombre) hanno l'impronta dei vertici diversa, **presumibilmente**
l'ultimo bit dei vertici di modelli animati tra x87 e SSE (la stessa causa delle 21232 e 21215 `entities updated` del
riepilogo di `-headless`; i valori non sono stati stampati). Con `-frames 10` (dal primo fotogramma, introduzione): 23173
chiamate, 1240 disegni, 0 fallimenti, 276 immagini di file caricate su 294.

**`-glwindow` scrive** le righe del backend mentre arrivano (`backend: <testo>` per `R_ARB2_Init`, il caricamento dei
programmi con `GL_PROGRAM_ERROR_STRING_ARB` e `error at`, `GL_CheckErrors`; `backend warning: <testo>`), e rifiuta un formato
di pixel senza 24 bit di profondita' e 8 di stencil (`DescribePixelFormat` dopo `ChoosePixelFormat`, che da' il piu'
vicino).

**Cosa e' provato e cosa no.** Con il dispositivo che registra: il flusso delle chiamate di ogni fotogramma (conteggi e
impronte), che ogni immagine dei materiali delle viste si carica, che nessuna passata da' `ED3BackendException`. **Mai
eseguito con un contesto vero** (`-glwindow` compila soltanto: la prova e' dell'utente, `docs\PROVE_A_MANO.md` N1); i
programmi ARB non sono mai stati compilati da un driver; nessuna immagine e' stata guardata. Differenze dall'originale
(dettagli in `IdTech4\D3Backend\CLAUDE.md`, fetta 9): le immagini si caricano al primo `Bind` (come con `image_preload 0`),
le `.dds` precompresse non si leggono (come con `image_usePrecompressedTextures 0`), le gui non si disegnano, il suono delle
`soundMap` non c'e', il ridimensionamento cambia il viewport ma non `glConfig.vidWidth`, nessun input in `-glwindow`.

## Visualizzatore della mappa (`-viewmap`)

Apre una finestra OpenGL e disegna la geometria fissa del file `.proc` e i modelli delle entita' della mappa con la
sola immagine di base di ogni materiale. **Non e' il renderer di Doom 3**: niente luci, ombre o animazioni.
Non avvia il gioco: legge solo `maps/<nome>.proc`, `maps/<nome>.map` (entita'), le dichiarazioni (materiali, skin,
`entityDef`, `model`) e i file `.md5mesh`, `.ase`, `.lwo`.

```
bin\Win32\Release\Tools\Doom3.exe -viewmap +set fs_basepath "<cartella di Doom 3>" +map game/mars_city1
```

| Comando | Effetto |
|---|---|
| mouse | guarda |
| `W` `A` `S` `D` | avanti (dove si guarda), sinistra, indietro, destra |
| `Spazio` / `C` | su / giu' |
| `Maiusc` | veloce |
| `Esc` o chiusura della finestra | esce (codice 0) |

- Si parte dagli occhi di `info_player_start` (senza: dal centro del livello).
- Immagine di un materiale: stadio diffuso, altrimenti il primo stadio semplice, altrimenti `qer_editorimage`.
  File TGA, altrimenti `dds/<nome>.dds`; lato massimo 512. Senza immagine: un colore fisso per materiale, con
  un'ombreggiatura dalle normali. I materiali senza immagine sono elencati sull'uscita.
- I materiali senza stadi (`nodraw`) e il portal sky non si disegnano.
- I modelli del `.proc` che non sono aree vanno dove sta la loro entita' (`model`/`name`, `origin`,
  `rotation`/`angle`).
- Il modello di un'entita' e' la chiave `model` (sua o della sua `entityDef`): un file, oppure un `modelDef` (se ne
  leggono `inherit`, `mesh`, `skin`, `offset`). I personaggi sono nella **posa di riferimento** dell'`.md5mesh`, con
  la testa di `def_head` al giunto `head_joint`. Saltate le entita' `hide` e `inline`; armi e altri attacchi mancano.
- Le facce si disegnano dai due lati: da fuori dal livello si vedono i muri esterni.

## Licenza

Il programma collega unit derivate dal sorgente GPL di Doom 3: **GPL v3 o successiva con gli Additional Terms**
(`Reference\doom3\COPYING.txt`). Le unit scritte da zero (gli adattatori) sono GPL v2 o successiva.

## Stato

Con i dati del gioco: `-headless` esegue 60 fotogrammi di `game/mars_city1` (uscita 0, 1969 entita' nate, 25
avvisi) e il caricamento di `-viewmap` e' provato con uno schermo finto (542 entita' con modello, 42 teste).
**Non provati** la finestra e l'aspetto dei modelli (orientamento della posa di riferimento, posizione delle teste).
I test su dati sintetici non sono stati eseguiti dall'autore. Vedi `CLAUDE.md`.

**Particelle (2026-12-19, #255).** La riga `render particles` (in coda) conta le definizioni con un modello `.prt`
(`idRenderModelPrt`, dato al mondo del gioco da `TD3EngineSteps` con `TD3ParticleFactory`) e, nelle 8 viste, le
superfici ambiente di particelle, le particelle vive e i loro indici. Su `mars_city1` (600 fotogrammi, Win32 e Win64
uguali): `72 entities with a particle model; 37 particle surfaces in the views, 340 particles alive (2760 indexes)`;
le altre righe del rendering cambiano di conseguenza (dettagli in `IdTech4\D3Render\CLAUDE.md`, sezione "Particelle").
**Modelli statici ed effetti (2026-12-19, #255, O2).** Due righe dopo `render particles`: `render static models` (le definizioni con un modello `.ase`/`.lwo`/`.ma` dato al mondo del gioco da `TD3StaticFileModels`, i modelli distinti con le loro superfici, vertici e indici, lati posteriori compresi) e `render effects` (`TD3GameComposition.FxRenderStats`: le definizioni delle azioni `model`/`particle` dei `func_fx`, cumulative). Su `mars_city1` (600 fotogrammi, Win32 e Win64 uguali): `490 entities with a static model of a file (.ase, .lwo, .ma); 153 distinct models (0 default cubes), 380 surfaces, 40176 vertexes, 86817 indexes` e `added 9 entity definitions, updated 0, freed 7; 0 without a model`; `0 models without a render model` (erano 490); `render particles` 74 entita' (erano 72). Cambiano di conseguenza le righe del rendering (dettagli in `IdTech4\D3Render\CLAUDE.md`, "Modelli statici dei file"); entita', avvisi ed emettitori no.
**Combattimento (2026-12-19, #255)**: il riepilogo ha in coda la riga `projectiles: <lanciati> launched, <esplosi> exploded, <spenti> fizzled` (`TD3GameComposition.ProjectileStats`) e c'e' il comando del gioco `script <testo>` (`Cmd_Script_f`, `TD3ScriptCommand`, come `damage` richiede il giocatore locale). Gli argomenti perdono le virgolette (come `idCmdArgs::Args`): lo script va passato come un solo argomento e senza stringhe letterali. Esempio deterministico su `mars_city1` (da PowerShell, con `Start-Process -ArgumentList` come stringa unica; da Git Bash le virgolette interne arrivano come `\"`):

```
Doom3.exe -headless -frames 600 +set fs_basepath <cartella> +set fs_savepath <cartella> +map game/mars_city1 +wait 100 +script "$tim_char_sentry_1.fireMissileAtTarget( $player1.getKey( $player1.getName() ), $player1.getName() )"
```

Senza comandi la riga dice 0 (nessuno spara su `mars_city1`, anche nel C++); con tre colpi (`fireMissileAtTarget`, `attackMissile`, `fireMissileAtTarget` a 30 fotogrammi l'uno dall'altro) `3 launched, 3 exploded, 0 fizzled` e 3 decalcomanie del gioco, a Win32 e Win64.

**Arma del giocatore (2026-12-19, #255)**: due comandi del gioco in piu'. `give <oggetto>` (`Cmd_Give_f`: `weapon_pistol`, `ammo`, `all`... ; un'arma su una mappa con `no_Weapons` toglie la regola e fa scegliere al giocatore l'arma dello slot 1 dopo mezzo secondo) e `testUsercmd attack 0|1` / `testUsercmd impulse <n>` / `testUsercmd clear`, un aiuto di prova che **non esiste nel C++**: in `-headless` non ci sono dispositivi e il generatore degli usercmd non e' collegato al gioco, cosi' si tiene premuto l'attacco. Esempio su `mars_city1`: `Doom3.exe -headless -frames 600 +set fs_basepath <cartella> +set fs_savepath <cartella> +map game/mars_city1 +wait 100 +give weapon_pistol +wait 120 +testUsercmd attack 1` da' `projectiles: 12 launched, 12 exploded, 0 fizzled` (Win32 e Win64). Senza comandi il riepilogo ha 2057 entita' (erano 2055: l'arma del giocatore e il suo modello del mondo), 74 classi e 113 emettitori.
**Danno degli attori (2026-12-19, #255)**: in coda al riepilogo la riga `damage: <colpi> hits, <salute tolta> health, <uccisi> killed, <danni ad area> splash, <vittime> splash victims` (`TD3GameComposition.DamageStats`). Gli attori hanno il modello di combattimento: un proiettile li colpisce sui triangoli del loro MD5. Su `mars_city1` senza comandi la riga dice 0; con tre `+script "$tim_char_sentry_1.fireMissileAtTarget( $player1.getKey( $player1.getName() ), $marscity_soldier_young_pda_1.getName() )"` (20 fotogrammi l'uno dall'altro) `damage: 3 hits, 15 health, 1 killed, 0 splash, 0 splash victims` (`killed` conta i colpi che uccidono un vivo), a Win32 e Win64.
**Teste e fumo (2026-12-19, #255)**: in coda al riepilogo le righe `smoke: <emessi> particles emitted, <vivi> alive in <stadi> stages; the last view that made the smoke drew <particelle> particles in <superfici> surfaces` (`TD3GameComposition.Smoke`) e `heads: <teste> of shown actors, <presentate> presented, <collegate> with the combat model linked (last frame); <danni> damages passed to the body` (`ID3HeadStats`). Su `mars_city1` senza comandi `heads: 31 ..., 31 presented, 31 ... linked` e `smoke: 0 ...` (nessun proiettile con `smoke_fly`), a Win32 e Win64. Cvar nuova `r_skipParticles` (letta al caricamento del gioco): con `+set r_skipParticles 1` le viste non hanno particelle.
**Vista del giocatore (2026-12-19, #255, P4)**: in coda al riepilogo la riga `player view: eye <altezza>, fov <x> x <y>, <n> recoil kicks, <n> damage kicks, largest kick <gradi> degrees; view weapon placed <n> times, largest gun angle <gradi> degrees, muzzle rise in <n> frames; muzzle flash lights <n> added, <n> freed` (valori a due decimali; sono conteggi del port, non del C++). Su `mars_city1` (600 fotogrammi, Win32 e Win64 uguali) senza comandi `eye 68.00, fov 90.00 x 73.74`, nessun kick, deriva della canna fino a 0,40 gradi; con `+wait 100 +give weapon_pistol +wait 120 +testUsercmd attack 1` 12 kick di rinculo (1,19 gradi al piu') e 24 luci del lampo; con `+wait 100 +give all +wait 60 +testUsercmd impulse 3 +wait 120 +testUsercmd attack 1` (mitragliatrice) 23 kick e 319 fotogrammi di salita della canna. Il riepilogo di `render lights` salta le luci liberate (`ID3RenderLightHandles`).

**Percezione dell'IA (2026-12-20, #255)**: il comando del gioco `spawn classname [chiave valore]...` (`Cmd_Spawn_f`, `TD3SpawnCommand`, richiede il giocatore locale) mette un'entita' 80 unita' davanti al giocatore, girata verso di lui. Su `mars_city1` nessuna IA sceglie il giocatore come nemico (sono tutte della sua squadra, come nel C++); con `+wait 100 +spawn monster_turret` (nessun `+script`) la torretta lo vede, lo sceglie e spara da sola: `projectiles: 67 launched, 66 exploded, 0 fizzled`, `damage: 0 hits` (il giocatore ridotto non ha il modello di combattimento: i colpi finiscono sul muro; con `+set g_playerScript 1` il giocatore e' colpito: paragrafo del 2026-12-20 qui sotto), uguale a Win32 e Win64. Senza `spawn` il riepilogo non cambia.
**Animazioni del giocatore (2026-12-20, #255, Q5)**: cvar del port `g_playerScript` (0; da mettere prima di `+map`): con 1 il giocatore fa girare lo script `object player` di `ai_player.script` sul suo modello e il riepilogo ha in coda `player animation: <n> torso states, <n> legs states, <n> torso anims, <n> legs anims, <n> turns; torso <stato> (<animazione>), legs <stato> (<animazione>)`. `testUsercmd` ha anche `forward <n>`, `right <n>` e `yaw <short>` (16384 = 90 gradi). Su `mars_city1` (600 fotogrammi, Win32 e Win64 uguali): senza comandi `3 torso states, 2 legs states, ..., torso Torso_Idle (fists_idle)`; con `+wait 100 +testUsercmd yaw 16384 +wait 200 +testUsercmd yaw 0` 6 stati delle gambe e 2 giri; con `+wait 100 +give weapon_pistol +wait 120 +testUsercmd attack 1` 19 stati del busto (`Torso_Reload` alla fine); `forward` non muove le gambe (manca `idPhysics_Player`). Spenta, il riepilogo e' quello di prima (dettagli e la differenza dei vertici statici a Win64 in `IdTech4\D3Game\CLAUDE.md`, sezione Q5).
**Il giocatore come bersaglio (2026-12-20, #255, R4)**: con `+set g_playerScript 1` (prima di `+map`) il corpo del giocatore e' presentato (soppresso nelle sue viste: le 8 viste del riepilogo hanno ora `viewID` = numero + 1) e il suo modello di combattimento e' collegato, quindi i proiettili lo colpiscono; `idPlayer::Damage` intero (armatura, spinta, protezione dinamica, dolore, morte) e, da morto, il comando di sessione `died`. **Con `g_playerScript 0` (predefinito) il giocatore non ha il modello del corpo e i colpi lo attraversano come prima.** Su `mars_city1`, Win32 e Win64 uguali: `Doom3.exe -headless -frames 6500 +set fs_basepath <cartella> +set fs_savepath <cartella> +set g_playerScript 1 +map game/mars_city1 +wait 5850 +spawn monster_turret` da' `projectiles: 20 launched, 20 exploded` e `damage: 20 hits, 100 health, 1 killed` (il giocatore muore); con `-frames 7400` la riga finale e' `session command: died` e il codice di uscita 0. L'udito dell'IA (`AlertAI`, `heardSound`) fa reagire un personaggio agli scoppi (2 avvisi in piu': `setTalkTarget`, `lookAt` non portati). Dettagli in `IdTech4\D3Game\CLAUDE.md` (sezione R4).

**Fisica del giocatore (2026-12-20, #255, Q3)**: in coda al riepilogo la riga `player physics: origin (<x> <y> <z>), speed <v>, on ground 0|1, crouched 0|1, water level <n>; travelled <unita'>, <n> jumps, <n> frames stepped, <n> landings, largest fall delta <d>, stamina <s>, health <n>; frozen <n> frames (last at <ms> ms)` (conteggi del port, due decimali). `testUsercmd` ha in piu' `forward|right|up <-127..127>` e `run 0|1`. **L'intro di `mars_city1` ora parte** (la scatola del giocatore tocca `trigger_once_19`, come nel C++): per 5707 fotogrammi (fino a 92832 ms) il giocatore e' congelato, quindi gli esempi di sopra con l'arma danno 0 proiettili nei primi 600 fotogrammi e **tutte le cifre su `mars_city1` scritte prima di questo paragrafo** (entita', emettitori, rendering, `fov`, sentinella, danno, fumo) descrivono la partita senza intro e non si riproducono piu'. Dopo l'intro il giocatore resta alla partenza (il teletrasporto di `idPlayerStart` non e' portato). Esempio di movimento (Win32 e Win64 uguali): `Doom3.exe -headless -frames 6100 +set fs_basepath <cartella> +set fs_savepath <cartella> +map game/mars_city1 +wait 5850 +testUsercmd forward 127 +testUsercmd run 1 +wait 60 +testUsercmd up 127 +wait 60 +testUsercmd clear` da' `travelled 164.48, 1 jumps, 1 frames stepped, 1 landings, largest fall delta 10.23`.

**Fisica e animazioni del giocatore insieme (2026-12-20, #255)**: `testUsercmd` ha ora un solo insieme di comandi: `attack 0|1`, `run 0|1`, `forward|right|up <-127..127>`, `yaw <short>` (16384 = 90 gradi), `impulse <n>`, `clear` (rilascia i pulsanti **e le mosse**, non lo `yaw`). Con `g_playerScript 1` le gambe camminano: `Doom3.exe -headless -frames 5870 +set fs_basepath <cartella> +set fs_savepath <cartella> +set g_playerScript 1 +map game/mars_city1 +wait 5850 +testUsercmd forward 127` finisce con `legs Legs_Walk_Forward (walk)` (18 stati delle gambe; 17 e `Legs_Idle` con gli stessi 5870 fotogrammi senza comandi), stesse cifre a Win32 e Win64. Nei primi 600 fotogrammi (intro) le righe sono le stesse con e senza lo script, salvo `player animation`.

**Partenza e cambio di mappa (2026-12-20, #255, R5)**: dopo l'intro il giocatore esce dove lo mette il gioco (`info_player_teleport_1`, attivato dall'ultima camera): `-frames 6100` senza comandi finisce con `player physics: origin (1267.00 -1501.00 0.25), ...; frozen 5707 frames (last at 92832 ms)` e l'esempio di movimento qui sopra (`+wait 5850 +testUsercmd forward 127 ...`) ora da' `origin (1036.25 -1501.00 0.25) ...; travelled 302.11, 1 jumps, 1 frames stepped, 1 landings, largest fall delta 10.23` (Win32 e Win64 uguali; le cifre di 600 fotogrammi non cambiano). Il cambio di mappa porta con se' il giocatore: `Doom3.exe -headless -frames 300 +set fs_basepath <cartella> +set fs_savepath <cartella> +map game/mars_city1 +wait 10 +damage player1 2 +give weapon_pistol +wait 20 +script "$tim_target_endlevel_1.activate( $player1 )"` finisce su `map: maps/game/mc_underground` con `health 99` (il danno preso su `mars_city1`).
