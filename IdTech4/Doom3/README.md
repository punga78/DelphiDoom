# Doom3 (senza renderer)

Programma console che avvia il motore di Doom 3 portato (issue #255), carica una mappa, fa girare N fotogrammi del
gioco e stampa un riepilogo (`-headless`): senza finestra, rete ne' input; il suono si mescola sempre, ma va alla scheda
audio solo con `-sound`. C'e' anche `-viewmap`, un
visualizzatore della geometria di una mappa (sotto).

```
Tools\build.bat doom3 Release both
bin\Win32\Release\Tools\Doom3.exe -headless -frames 60 +set fs_basepath "<cartella di Doom 3>" +map game/mars_city1
```

| Argomento | Significato |
|---|---|
| `-headless` | obbligatorio |
| `-frames N` | fotogrammi da eseguire (60) |
| `-guievents "<script>"` | eventi di sistema scritti (tasti, mouse, clic sulle finestre della gui): sezione "Menu principale e sessione" |
| `+set fs_basepath <cartella>` | cartella che contiene `base\` (predefinita: quella dell'eseguibile) |
| `+set fs_game <mod>` | cartella del mod |
| `+set fs_savepath <cartella>` | dove il motore scrive `base\config.spec` (predefinita: `doom3save` accanto all'eseguibile) |
| `+map <nome>` | mappa `maps/<nome>.map` |
| `-sound` | il mixaggio va anche alla scheda audio (waveOut, 44100 Hz stereo): una corsa piu' veloce del tempo vero va al passo del suono, una piu' lenta mescola i blocchi che servono alla scheda prima dei tic (tre blocchi avanti, circa 280 ms), quindi l'impronta `sound mix` dipende dalla macchina; senza scheda un avviso e si continua. Vale anche con `-glwindow` (riga `sound device:` in fondo) |
| `-soundrecord <file.wav>` | il mixaggio va anche in un file WAV (44100 Hz, 16 bit, stereo) |
| `-events <file>` | eventi di tastiera e mouse registrati (sotto): passano dalle associazioni di `default.cfg` e dal generatore degli usercmd al giocatore |
| `-savegame <F> <file>` | alla fine del fotogramma F salva la partita nel file; se il gioco non si puo' salvare stampa `savegame: frame F, refused: ...` e una riga `savegame: cannot be saved: <classe> <entita'>` per classe (le piu' frequenti prima), non scrive nulla e la corsa finisce con 1 dopo il riepilogo |
| `-loadgame <file>` | carica il salvataggio nella mappa di `+map` subito dopo il caricamento e la nascita del giocatore, prima del suo primo fotogramma (riga `loadgame: <file>, game time <ms> ms, game frame <n>`); i fotogrammi di `-frames` si contano da li' |
| `-gamedigest` | in coda al riepilogo `game digest: time <ms>, frame <n>, seed <seme>, <n> entities, <FNV-1a 64>` (tempo, generatore, numero, classe, think, salute, nascosta, origine e asse di ogni entita', e del giocatore fisica, angoli, armatura, stamina, arma e munizioni); con `-savegame`/`-loadgame` anche al salvataggio (`saved game digest: ...`) e dopo il restore (`restored game digest: ...`) |

Le opzioni del programma (`-headless`, `-frames`, `-guievents`, `-events`, `-sound`, `-soundrecord`, `-savegame`, `-loadgame`, `-gamedigest`) vanno prima del primo `+`; `-events` e `-guievents` non vanno insieme, e con `-guievents` non si usano `-savegame` e `-loadgame` (codice 2).

**Salvataggi (2026-12-24, #255, T23)**: il criterio e' che una corsa `-frames M -savegame N f` e una corsa `-loadgame f -frames M-N` diano lo stesso `game digest` (e lo stesso `saved`/`restored`); il riepilogo non e' il criterio: molte righe sono contatori della corsa (chiamate al render, blocchi del suono, colpi). Il giro e' provato dai test su una mappa sintetica (pavimento, `func_rotating`, il giocatore con la sua arma vuota: `TTestDoom3Application`). **Su `mars_city1` il giro funziona dal 2026-12-24 (T33)**: `-frames 700 -savegame 600 f -gamedigest` e `-loadgame f -frames 100 -gamedigest` danno la stessa riga `saved`/`restored` e lo stesso `game digest` finale (anche 600 -> 2000 e, dopo l'intro col giocatore che cammina, 6000 -> 6400; numeri in `IdTech4\D3Game\CLAUDE.md`, fetta 2c). Prima della T33 il salvataggio era rifiutato: bloccavano 21 classi e 381 entita' su 2056 (`idMoveable` 61, `idItem` 56, `idAI` 55, `idAFAttachment` 52, `idDoor` 42, `idAnimated` 33, `idCameraAnim` 30, `idMover` 9, `idEntityFx` 9, `idAFEntity_Generic` 9, `idMoveablePDAItem` 7, `idTrigger_Fade` 4, `idObjectiveComplete`, `idCameraView`, `idObjective`, `idPDAItem`, `idVideoCDItem` 2, `idTrigger_Hurt`, `idSplinePath`, `idTrigger_Count` 1, `idWeapon: the animator of a model` 1), uguale a Win32 e Win64; prima di questa fetta erano 38 classi e 1378 entita' (`idLight` 466, `idPathCorner` 167, `idSound` 121, `idTrigger_Multi` 95, `idFuncEmitter` 72 i primi). Senza `-savegame`/`-loadgame`/`-gamedigest` il riepilogo non cambia. Dettagli in `IdTech4\D3Game\CLAUDE.md`, "I salvataggi".

**Oltre `mars_city1`: `mc_underground` (2026-12-25, #255)**: la mappa successiva si salva e si carica. Prima il salvataggio era rifiutato da `idVacuumEntity` 1 e `idElevator` 1; ora `-frames 300 -savegame 200 f -gamedigest +map game/mc_underground` e `-loadgame f -frames 100 -gamedigest +map game/mc_underground` danno le stesse righe `saved`/`restored` e lo stesso `game digest` finale (anche 600 -> 2000). Anche dopo il cambio di livello con l'inventario: `-frames 400 -savegame 200 f -gamedigest +map game/mars_city1 +wait 10 +damage player1 2 +give weapon_pistol +wait 20 +script "$tim_target_endlevel_1.activate( $player1 )"` salva `mc_underground` (fotogramma 169 della mappa) e `-loadgame f -frames 200 +map game/mc_underground` arriva alla stessa impronta; la riga `hud shows` della corsa intera mostra la pistola portata da `mars_city1` (`weapons 210000000000`, salute 98). Classi nuove (`idFuncPortal`, `idFuncAASObstacle`, `idShaking`, `idFuncSmoke`, `idTarget_LockDoor`, `idTarget_EnableLevelWeapons`, `idCombatNode`, `idSpawnableEntity`): gli avvisi di `mc_underground` caricata direttamente passano da 49 a 17. Cifre e cambi in `IdTech4\D3Game\CLAUDE.md`, sezione "mc_underground". **Dal 2026-12-25** (HUD delle armi, stato dell'HUD nel salvataggio, powerup, ragdoll con la testa, campi di forza): `mc_underground` ha 2577 entita' e 12 righe `WARNING` (8 sono i barili); le impronte sopra sono superate (200 -> 300 ora `88155a29577667cf` -> `f2cab675863be068` a Win32), e dopo `-loadgame` la riga `hud shows` e' quella della corsa intera (prima `weapons 200000000000` e icona vuota). Sezione "HUD delle armi, stato dell'HUD nel salvataggio..." di `IdTech4\D3Game\CLAUDE.md`.

Comando del gioco per le prove: `damage <nome dell'entita'> <danno>` (come `Cmd_Damage_f`: `damage_moverCrush` scalato
dal numero, dal mondo; serve il giocatore). Con `wait` si sceglie il fotogramma, per esempio
`+map game/mars_city1 +wait 100 +damage tim_char_sentry_1 310` uccide una sentinella, che cade come ragdoll.

Codici di uscita: 0 fatto (anche se il gioco chiude la sessione); 1 errore del motore o della mappa; 2 riga di
comando errata.

Una mappa puo' chiederne un'altra (`target_endlevel`, `target_sessioncommand`): il programma continua su quella e il
riepilogo ha in testa la riga `session command: <comando>`. Con `died` o `disconnect` il gioco finisce: dopo quella
riga c'e' `the game ended the session after N frames` e il codice di uscita e' 0 (con `died` la mappa e' scaricata e
il menu di riavvio `guis/restart.gui` e' la gui attiva: nessuno lo clicca senza `-events`/`-guievents`). Una mappa
chiesta che non esiste e' un errore (1).

**Con `-events` la corsa non si ferma fuori dal gioco (2026-12-27, #255)**: dopo `died` (menu di riavvio) o
`disconnect` (menu principale) girano tutti i fotogrammi, e gli eventi registrati arrivano al menu attivo: un clic su
`Restart` carica l'autosave (o la mappa di nuovo) e la corsa finisce in gioco con il riepilogo (la riga
`session command: died` resta: e' l'ultimo comando del gioco). `frames:` conta i fotogrammi del gioco (meno di `-frames`
con il menu su); `-savegame F` conta quelli del programma ed e' rifiutato a un fotogramma senza mappa
(`savegame: frame F, refused: no map is running`, uscita 1). In coda, dopo la riga `input:`,
`session maps: N frames of the program, G game frames; M maps loaded, R restarts, A autosaves`; un `died` che nessuno
clicca stampa anche queste due righe dopo `the game ended...`. Senza `-events` nulla cambia (la corsa si ferma).
Le stesse regole valgono per `-record` e `-glwindow` (sotto).

**Autosave e riavvio (2026-12-26, #255)**: all'inizio di ogni mappa che non e' un `devmap` (`+map`, il `map` di
`target_endlevel`) il gioco e' salvato in `savegames/AutoSave__<nome della mapDef>.save` di `fs_savepath`
(`base\savegames\AutoSave__Mars_City.save` per `mars_city1`; `idSessionLocal::MoveToNewMap`); un salvataggio rifiutato
(classi non salvate, giocatore morto) non scrive nulla e lo dice solo con `developer 1`. Il `restart` del menu di
riavvio carica quell'autosave nella mappa caricata di nuovo per lo stesso giocatore (cio' che aveva portato nel
livello); senza autosave ricarica la mappa. Dal 2026-12-27 il file ha la testata del C++ (nome del gioco, versione, mappa,
info del giocatore) e accanto la descrizione `.txt`.

**Salvataggi del menu (2026-12-27, #255)**: dal menu principale (in partita con ESC, o all'avvio senza `+map`) Save Game
scrive `savegames/<nome>.save` (testata e gioco) e `<nome>.txt` (nome, mappa, terza riga vuota come nel C++; con
`-record` e `-glwindow` anche la schermata `<nome>.tga`, dal 2026-12-27, #297; con `-headless` nessuna), Load Game elenca i salvataggi dal piu' recente e carica quello scelto (la mappa viene dalla testata),
Delete Game li cancella. Con `-gamedigest` ogni salvataggio del menu stampa `session save '<nome>': game digest: ...` e
ogni caricamento della sessione (menu e riavvio) `session load '<nome>': game digest: ...`. Esempio con `-events` e le
cifre su `mars_city1` e `mc_underground`: `IdTech4\Doom3\CLAUDE.md`, sezione "Salvataggi del menu e testata del file".

**Comandi `saveGame` e `loadGame` (2026-12-27, #297)**: come `SaveGame_f`/`LoadGame_f`, nello stesso formato dei
salvataggi del menu. `saveGame <nome>` salva la partita in corso (riga `Saved <nome>`), senza argomento o con `quick` il
salvataggio rapido (`#str_07178` della lingua); `loadGame <nome>` carica la mappa della testata e il salvataggio, anche a
freddo. Giro su `mars_city1` (Win32 e Win64 uguali tra le due corse):
`Doom3.exe -headless -frames 700 -gamedigest +set fs_basepath <cartella> +set fs_savepath <cartella> +map game/mars_city1 +wait 600 +saveGame slot`
poi `Doom3.exe -headless -frames 100 -gamedigest +set fs_basepath <cartella> +set fs_savepath <cartella> +loadGame slot`:
stessa riga `session save`/`session load` e stesso `game digest` finale (cifre in `IdTech4\Doom3\CLAUDE.md`).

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

Le ultime righe del riepilogo (suono, 2026-12-23, dopo tutte le altre):

```
sound samples: <campioni chiesti> asked for (<letti> loaded, <di default> defaulted, <stereo> stereo), <campioni a 16 bit> samples, <kB> kB, <ms come listSounds> ms as listSounds, <ms che si sentono> ms of sound
sound mix: <blocchi> blocks, <valori> values, digest <FNV-1a 64 di tutti i blocchi>
sound record: <file>, <byte> bytes of samples                                    (solo con -soundrecord)
sound device: open|not open, <blocchi in coda> blocks queued, <scartati> dropped, <buchi> underruns   (solo con -sound)
```

Su `mars_city1` (600 fotogrammi, Win32 e Win64 uguali): `sound samples: 202 asked for (201 loaded, 1 defaulted, 0
stereo), 32148268 samples, 62789 kB, 1418771 ms as listSounds, 1415360 ms of sound` e `sound mix: 104 blocks, 851968
values, digest 8fbcb88423a9539a`. I campioni chiesti sono quelli degli shader che il gioco ha letto (ogni `.sndshd`
letto carica i suoi, come `idSoundCache`); `ms as listSounds` conta due volte uno stereo, come il C++.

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
delle chiavi `gui`, `gui2`, `gui3` di ogni entita' del gioco, cioe' **quelle che l'entita' ha trovato allo spawn**
(`TD3Entity.Guis`, gestore delle gui delle entita' di `TD3EngineSteps`: `AddRenderGui`/`UpdateGuiParms`, uniche se
l'entita' ha un `gui_parm`, con gli stati scritti dagli script con `setGuiParm`/`setGuiFloat` e i `Trigger`), le gui
globali dei materiali trovate nello **stesso** gestore (un solo `uiManager`, come nel C++), poi `R_RenderGuiSurf` su ogni
superficie gui delle 8 viste (`TD3GuiSurfaceRenderer` sul gui model di quel gestore e `TD3GuiModel` di
`IdTech4\D3Render`) e i conteggi di cio' che il gui model emette. Segue una riga `gui warning: <testo>` per ogni avviso
distinto delle gui (dal caricamento allo spawn; non passano dal log del motore, la riga `warnings:` non cambia).

```
render guis drawn: <gui nel gestore> guis loaded (<uniche>) for <chiavi gui> gui keys of <entita'> entities (<non lette>), <materiali> materials; <superfici gui nelle viste> gui surfaces in the views, <disegnate> drawn (<senza gui>, <senza coordinate di texture>, <di decalcomanie>), <quad> quads drawn by the guis; the gui model emitted <superfici> surfaces, <vertici> vertexes, <indici> indexes; <avvisi> gui warnings (<distinti>)
```

Su `mars_city1` (600 fotogrammi, Win32 e Win64 uguali): `96 guis loaded (46 unique) for 156 gui keys of 113 entities
(0 not read), 64 materials; 2 gui surfaces in the views, 2 drawn (0 without a gui, 0 without texture coordinates, 0 of
decals), 586 quads drawn by the guis; the gui model emitted 28 surfaces, 2344 vertexes, 3516 indexes; 16 gui warnings
(1 distinct)` e
`gui warning: idDict::FindKey: empty key` (cifre della prima versione; quelle di oggi sotto). **Dal 2026-12-25** il
disegno usa le gui del gioco, lette allo spawn come nell'originale (prima il riepilogo ne leggeva copie sue alla fine dei
fotogrammi, che non vedevano `setGuiParm` ne' `Trigger`). Su `mars_city1` (700 fotogrammi, Win32) la riga passa da
`132 materials ... 3974 quads ... 586 surfaces, 15910 vertexes, 23850 indexes` a `143 materials ... 3986 quads ... 598
surfaces, 15958 vertexes, 23922 indexes` (stesse 96 gui, 46 uniche, 32 superfici disegnate); causa probabile, non
verificata finestra per finestra: le gui vivono dallo spawn e non dalla fine della corsa. Dopo `-loadgame` le cifre sono quelle di prima (le gui rinascono con la mappa popolata di nuovo: il tempo
delle gui non e' nel salvataggio, il C++ lo rimette con `ReadUserInterface`). I quad sono le chiamate `DrawStretchPic`
del device context (anche quelli tagliati via) dal `LoadGame` del disegno. Le cifre di `mars_city1` non hanno un
confronto col C++: lo hanno i pezzi (gui di `IdTech4\Gui`, gui model e `R_RenderGuiSurf`).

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

**Eventi registrati (`-events`, 2026-12-24, #255 T13).** Un file di testo, un evento per riga:

```
# <fotogramma> <evento> <valori>      (1 = il primo fotogramma, quello che esegue i + della riga di comando)
5860 key w down                       # i nomi di bind: lettere minuscole, SHIFT, SPACE, LEFTARROW, F5...
5900 mouse 200 0                      # spostamento in unita' del dispositivo (sensitivity, m_yaw, m_pitch)
5930 key space down
6000 button 1 down                    # pulsante 1..8 del mouse (MOUSE1...)
6010 wheel -1                         # scatti della rotella
6020 char 97                          # un carattere (per la console e le caselle di testo delle gui)
```

Ogni tasto arriva al ciclo degli eventi (in gioco esegue la sua associazione: `bind F5 "..."`) e al generatore degli
usercmd (`_forward`, `_attack`, `_impulse0`... di `default.cfg`), che da' al giocatore il comando del tic come
`idSessionLocal::RunGameTic` (`com_asyncInput 0`: i dispositivi letti al tic). In coda al riepilogo:
`input: <eventi dati> events of <eventi del file> read from <file>, <tasti associati> keys bound`. Senza `-events`
il riepilogo e' quello di prima. Esempio su `mars_city1` con il file `mars_city1_walk.events` di questa cartella
(`w` da 5860 a 5920, mouse 200 e 200/-50 a 5900-5901, salto a 5930, `d` da 5960 a 5990, un colpo di `MOUSE1` a 6000):

```
Doom3.exe -headless -frames 6100 -events IdTech4\Doom3\mars_city1_walk.events +set fs_basepath <cartella> +set fs_savepath <cartella> +map game/mars_city1
```

da' `player physics: origin (1155.16 -1415.94 0.25), ...; travelled 300.08, 1 jumps, ...` e
`input: 10 events of 10 read from ..., 54 keys bound`, uguali a Win32 e Win64. File che manca o riga
sbagliata: uscita 1 con `Fatal: ... input events, line N: ...`.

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
| `-glwindow` | una finestra con un contesto OpenGL vero (`TD3GlDevice` su `dglOpenGL`); gira finche' la si chiude (o per `-frames N`), un fotogramma del gioco ogni 16 ms; **senza `-events` si gioca con tastiera e mouse della finestra** (sotto, "Tastiera e mouse"); esce con 0 anche col Quit di un menu. Prova a mano: `docs\PROVE_A_MANO.md`, O1 |
| `-frames N` | fotogrammi del gioco (60 con `-record`; senza limite con `-glwindow`) |
| `-from F` | `-record`: il primo fotogramma disegnato (1); quelli prima girano senza disegno |
| `-width W -height H` | misura della vista (640 x 480); con `-glwindow` anche della finestra, che si puo' ridimensionare |
| `-events <file>` | eventi registrati, come in `-headless`: arrivano alle associazioni, al giocatore e ai menu della sessione; con loro girano anche i fotogrammi fuori dal gioco (menu di riavvio, menu principale), che non disegnano nulla; in coda la riga `session maps:`. Con `-glwindow` **prendono il posto** di tastiera e mouse (una sola sorgente di eventi: la corsa si ripete) |

**Tastiera e mouse (`-glwindow`, 2026-12-27, #255).** Senza `-events`, appena la finestra e' aperta (come
`Sys_InitInput` dopo la finestra in `R_InitOpenGL`) il programma stampa `input: the keyboard and the mouse of the
window` e il motore legge i dispositivi della finestra a ogni fotogramma (`Sys_GenerateEvents`): i tasti che cambiano
(`GetKeyboardState`, tasti virtuali US -> `K_*` di `TD3WindowsKeyMap`), il mouse come distanza dal centro dell'area
client con il cursore riportato al centro (il mouse "preso" di `IN_ActivateMouse`; il cursore di sistema non si vede
sopra l'area client), i tre pulsanti visti dalla finestra, i caratteri (`WM_CHAR`: anche 8, 9, 13, 27 di backspace,
tab, invio, escape, che le caselle di testo dei menu usano) e la rotella in scatti (`WM_MOUSEWHEEL / WHEEL_DELTA`).
Tutto passa da `TD3SystemInput` come gli eventi registrati: associazioni di `default.cfg` e usercmd in partita, menu
della sessione (il puntatore delle gui si muove con il mouse) fuori. **Fuoco**: quando la finestra non e' in primo piano
(alt-tab, minimizzata) nulla si legge, i tasti e i pulsanti tenuti si rilasciano una volta e il cursore e' libero (come
`IN_DeactivateMouse` con `win32.activeApp` falso); al ritorno il primo fotogramma riporta solo il cursore al centro.
Alt e F10 non aprono il menu della finestra (sono tasti del gioco). **Uscita**: la X della finestra (nel C++ `quit` in
coda; con il fuoco il cursore e' preso, quindi Alt+F4 o la X dopo un alt-tab) o il Quit di un menu (`common->Quit`: righe `the menu quit the program in frame N`, poi il resoconto del backend,
uscita 0); tastiera e mouse si fermano prima che la finestra si chiuda. Con i dispositivi girano anche i fotogrammi
fuori dal gioco (come con `-events`). **Differenze dall'originale**: niente DirectInput (il mouse in pixel del cursore,
non in mickey; niente `in_mouse`, `in_nograb`); la tastiera e' quella US dei tasti virtuali (`sys_lang` non cambia la
tabella); la console non si disegna (dal 2026-12-27 c'e' e prende i tasti: sezione "Console" sotto); il cursore resta nascosto
sopra l'area client anche quando la finestra non ha il fuoco; il mouse non si rilascia durante il caricamento di una
mappa (`Sys_GrabMouseCursor( false )` di `ExecuteMapChange`). Classi: `TD3GlWindowInput` (`GlWindowInput`),
`TD3WindowEvents`, `TD3InputFeedChain`, `TD3LateInputFeed`, `ID3GlWindowInput` (dato da `TD3RenderGlWindow`).

**Un renderer per mappa (2026-12-27, #255).** Ogni mappa caricata mentre si disegna (il livello dopo, il riavvio del
menu, una `map` della console) ha un renderer nuovo sul suo mondo (`TD3MapBackend`, che guarda
`TD3Session.MapLoads`): quello di prima restituisce tutte le sue texture al dispositivo (`PurgeAllImages`, come
`vid_restart`), poi programmi, tabella delle immagini e cache rinascono sullo stesso dispositivo e sulla stessa finestra.
`-record` lo scrive come un fotogramma `start <fotogramma>` (il primo resta `start`) e stampa
`backend prepared N times: ...` (solo con piu' di uno); i totali di `backend frames:` non contano i `start`. Su
`mars_city1` -> `mc_underground` (`-frames 310 -from 295 ... +wait 300 +map game/mc_underground`, Win32) i fotogrammi
hanno le stesse chiamate e gli stessi disegni di prima salvo il primo dopo il cambio (919 contro 816: le texture
create di nuovo), le impronte cambiano (nomi delle texture) e la tabella delle immagini e' quella della mappa nuova (48
immagini, 26 di file, invece delle 98 delle due mappe insieme). **Differenza dall'originale**: il C++ tiene il renderer
e, a fine caricamento, libera solo le immagini che il livello nuovo non nomina (`idImageManager::EndLevelLoad`); qui il
backend risolve i materiali al disegno e non sa quali immagini il livello nominera', quindi le libera tutte (come
`com_purgeAll`) e le ricarica al primo `Bind`.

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
fotogrammi e' **uguale byte per byte nelle due esecuzioni a Win32 e a Win64** (somma delle somme `7e3d9887ab7bcafd`, delle
somme stabili `82b331f20d2c1765`, dei nomi `4d2234818ed22d16`). Le 8 viste del riepilogo: 43921 chiamate, 2307 disegni,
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
eseguito con un contesto vero** (`-glwindow` compila soltanto: la prova e' dell'utente, `docs\PROVE_A_MANO.md` O1); i
programmi ARB non sono mai stati compilati da un driver; nessuna immagine e' stata guardata. Differenze dall'originale
(dettagli in `IdTech4\D3Backend\CLAUDE.md`, fetta 9): le immagini si caricano al primo `Bind` (come con `image_preload 0`),
le `.dds` precompresse non si leggono (come con `image_usePrecompressedTextures 0`), le gui non si disegnano, il suono delle
`soundMap` non c'e', il ridimensionamento cambia il viewport ma non `glConfig.vidWidth`. La logica di `-glwindow` (cambio di livello,
riavvio, eventi, dispositivi, Quit del menu) e' provata con una finestra finta, il dispositivo che registra e
dispositivi finti (`Doom3.GlWindowApplication`, `Doom3.GlWindowInput`: le fabbriche del dispositivo e dell'input sono
date dal programma); il contesto vero e tastiera e mouse veri **no** (mai eseguiti).

## Console e PDA (2026-12-27, #298)

**Console**: `idConsoleLocal` (`TD3Console` di `IdTech4\D3Host`, senza disegno) e' la console del motore: `idCommon`
ci stampa e prende gli eventi come `idSessionLocal::ProcessEvent` (ESC senza menu la chiude e apre il menu; poi la
console, il menu, fuori dal gioco la console forzata, in gioco le associazioni). Il tasto e' `` ` `` (e `~`), come
`Sys_GetConsoleKey` con la tastiera US; come una build Release di Windows (`ID_CONSOLE_LOCK`) si apre solo con
`+set com_allowConsole 1` o tenendo Ctrl e Alt. A console aperta lo usercmd e' fermo (`InhibitUsercmd`). Con
`-events`: `150 key 0x60 down`, i caratteri della riga (`char`), `key ENTER down`, poi `key 0x60` per chiuderla; la
riga stampata (`]give weapon_pistol`) e il comando eseguito si vedono nell'uscita. Non portati: il disegno, il
completamento con le cvar del gioco oltre a quelle registrate, `ui_name` (vuoto).

**PDA**: con un PDA (dato da un oggetto o da `give pda`) in coda al riepilogo c'e' la riga `pda: open|closed, <n> pdas,
<n> videos, <n> emails, <n> objectives; the objective system drawn <n> frames, shows '<listPDA_item_0>' (personal
'<pda_personal>'), clearance '<PDASecurityClearance>'`; senza PDA la riga non c'e' (l'uscita e' quella di prima). A
PDA aperto si disegna il sistema degli obiettivi al posto dell'HUD (quei fotogrammi non sono nella riga `hud:`). Su
`mars_city1` (ESC a 120 salta l'intro, `give pda` dalla console a 150, ESC a 230, `+set com_allowConsole 1`): a 229
fotogrammi `pda: open, 1 pdas, 1 videos, 0 emails, 0 objectives; the objective system drawn 70 frames, shows
'^5Personal^0' (personal '1'), clearance 'Marine HQ'` e `hud: guis/hud.gui, drawn 134 frames`; dopo l'ESC il PDA e'
chiuso con tutti i fotogrammi di gioco (l'ESC ha chiuso il PDA, non aperto il menu); TAB a 240 (`_impulse19`) alza
l'arma del PDA, che lo riapre (a 330 `pda: open`, `drawn 96 frames`).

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

**Cifre dopo l'unione del 2026-12-24** (HUD, menu, salvataggi fino alla fetta 2c, corpi e figure spinti, gib, gruppi di danno, backend, cinematiche): i paragrafi sotto danno le cifre misurate da ogni ramo da solo (quelle degli esempi dello zombi, della sentinella, dell'HUD e del menu sono superate); quelle dei rami uniti (600 e 6100 fotogrammi, `-events`, `testDamage`, zombi, sentinella, HUD, `-guievents`, il giro `-savegame`/`-loadgame` su `mars_city1`, che ora funziona) sono in `IdTech4\D3Game\CLAUDE.md`, sezione "Unione 2026-12-24", "Cifre finali con i nove rami".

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

**Percezione dell'IA (2026-12-20, #255)**: il comando del gioco `spawn classname [chiave valore]...` (`Cmd_Spawn_f`, `TD3SpawnCommand`, richiede il giocatore locale) mette un'entita' 80 unita' davanti al giocatore, girata verso di lui. Su `mars_city1` nessuna IA sceglie il giocatore come nemico (sono tutte della sua squadra, come nel C++); con `+wait 100 +spawn monster_turret` (nessun `+script`) la torretta lo vede, lo sceglie e spara da sola: `projectiles: 67 launched, 66 exploded, 0 fizzled`, `damage: 0 hits` (il giocatore ridotto non ha il modello di combattimento: i colpi finiscono sul muro; con `g_playerScript 1`, il default dal 2026-12-26, il giocatore e' colpito: paragrafo del 2026-12-20 qui sotto), uguale a Win32 e Win64. Senza `spawn` il riepilogo non cambia.
**Animazioni del giocatore (2026-12-20, #255, Q5)**: cvar del port `g_playerScript` (**1 dal 2026-12-26**, prima 0; da mettere prima di `+map`, `+set g_playerScript 0` per il comportamento di prima: "Spenta" qui sotto e gli esempi senza `+set` scritti prima di quella data): con 1 il giocatore fa girare lo script `object player` di `ai_player.script` sul suo modello e il riepilogo ha in coda `player animation: <n> torso states, <n> legs states, <n> torso anims, <n> legs anims, <n> turns; torso <stato> (<animazione>), legs <stato> (<animazione>)`. `testUsercmd` ha anche `forward <n>`, `right <n>` e `yaw <short>` (16384 = 90 gradi). Su `mars_city1` (600 fotogrammi, Win32 e Win64 uguali): senza comandi `3 torso states, 2 legs states, ..., torso Torso_Idle (fists_idle)`; con `+wait 100 +testUsercmd yaw 16384 +wait 200 +testUsercmd yaw 0` 6 stati delle gambe e 2 giri; con `+wait 100 +give weapon_pistol +wait 120 +testUsercmd attack 1` 19 stati del busto (`Torso_Reload` alla fine); `forward` non muove le gambe (manca `idPhysics_Player`). Spenta, il riepilogo e' quello di prima (dettagli e la differenza dei vertici statici a Win64 in `IdTech4\D3Game\CLAUDE.md`, sezione Q5).
**Il giocatore come bersaglio (2026-12-20, #255, R4)**: con `+set g_playerScript 1` (prima di `+map`) il corpo del giocatore e' presentato (soppresso nelle sue viste: le 8 viste del riepilogo hanno ora `viewID` = numero + 1) e il suo modello di combattimento e' collegato, quindi i proiettili lo colpiscono; `idPlayer::Damage` intero (armatura, spinta, protezione dinamica, dolore, morte) e, da morto, il comando di sessione `died`. **Con `g_playerScript 0` il giocatore non ha il modello del corpo e i colpi lo attraversano** (era il default fino al 2026-12-26; ora e' 1, il `+set g_playerScript 1` degli esempi non serve piu'). Su `mars_city1`, Win32 e Win64 uguali: `Doom3.exe -headless -frames 6500 +set fs_basepath <cartella> +set fs_savepath <cartella> +set g_playerScript 1 +map game/mars_city1 +wait 5850 +spawn monster_turret` da' `projectiles: 20 launched, 20 exploded` e `damage: 20 hits, 100 health, 1 killed` (il giocatore muore); con `-frames 7400` la riga finale e' `session command: died` e il codice di uscita 0. L'udito dell'IA (`AlertAI`, `heardSound`) fa reagire un personaggio agli scoppi (2 avvisi in piu': `setTalkTarget`, `lookAt` non portati). Dettagli in `IdTech4\D3Game\CLAUDE.md` (sezione R4).

**Fisica del giocatore (2026-12-20, #255, Q3)**: in coda al riepilogo la riga `player physics: origin (<x> <y> <z>), speed <v>, on ground 0|1, crouched 0|1, water level <n>; travelled <unita'>, <n> jumps, <n> frames stepped, <n> landings, largest fall delta <d>, stamina <s>, health <n>; frozen <n> frames (last at <ms> ms)` (conteggi del port, due decimali). `testUsercmd` ha in piu' `forward|right|up <-127..127>` e `run 0|1`. **L'intro di `mars_city1` ora parte** (la scatola del giocatore tocca `trigger_once_19`, come nel C++): per 5707 fotogrammi (fino a 92832 ms) il giocatore e' congelato, quindi gli esempi di sopra con l'arma danno 0 proiettili nei primi 600 fotogrammi e **tutte le cifre su `mars_city1` scritte prima di questo paragrafo** (entita', emettitori, rendering, `fov`, sentinella, danno, fumo) descrivono la partita senza intro e non si riproducono piu'. Dopo l'intro il giocatore resta alla partenza (il teletrasporto di `idPlayerStart` non e' portato). Esempio di movimento (Win32 e Win64 uguali): `Doom3.exe -headless -frames 6100 +set fs_basepath <cartella> +set fs_savepath <cartella> +map game/mars_city1 +wait 5850 +testUsercmd forward 127 +testUsercmd run 1 +wait 60 +testUsercmd up 127 +wait 60 +testUsercmd clear` da' `travelled 164.48, 1 jumps, 1 frames stepped, 1 landings, largest fall delta 10.23`.

**Fisica e animazioni del giocatore insieme (2026-12-20, #255)**: `testUsercmd` ha ora un solo insieme di comandi: `attack 0|1`, `run 0|1`, `forward|right|up <-127..127>`, `yaw <short>` (16384 = 90 gradi), `impulse <n>`, `clear` (rilascia i pulsanti **e le mosse**, non lo `yaw`). Con `g_playerScript 1` le gambe camminano: `Doom3.exe -headless -frames 5870 +set fs_basepath <cartella> +set fs_savepath <cartella> +set g_playerScript 1 +map game/mars_city1 +wait 5850 +testUsercmd forward 127` finisce con `legs Legs_Walk_Forward (walk)` (18 stati delle gambe; 17 e `Legs_Idle` con gli stessi 5870 fotogrammi senza comandi), stesse cifre a Win32 e Win64. Nei primi 600 fotogrammi (intro) le righe sono le stesse con e senza lo script, salvo `player animation`.

**Partenza e cambio di mappa (2026-12-20, #255, R5)**: dopo l'intro il giocatore esce dove lo mette il gioco (`info_player_teleport_1`, attivato dall'ultima camera): `-frames 6100` senza comandi finisce con `player physics: origin (1267.00 -1501.00 0.25), ...; frozen 5707 frames (last at 92832 ms)` e l'esempio di movimento qui sopra (`+wait 5850 +testUsercmd forward 127 ...`) ora da' `origin (1036.25 -1501.00 0.25) ...; travelled 302.11, 1 jumps, 1 frames stepped, 1 landings, largest fall delta 10.23` (Win32 e Win64 uguali; le cifre di 600 fotogrammi non cambiano). Il cambio di mappa porta con se' il giocatore: `Doom3.exe -headless -frames 300 +set fs_basepath <cartella> +set fs_savepath <cartella> +map game/mars_city1 +wait 10 +damage player1 2 +give weapon_pistol +wait 20 +script "$tim_target_endlevel_1.activate( $player1 )"` finisce su `map: maps/game/mc_underground` con `health 99` (il danno preso su `mars_city1`).

**Le IA che combattono (2026-12-24, #255, T4)**: in coda al riepilogo una riga per ogni IA che ha un nemico alla fine, `ai <nome>: state <stato dello script>, enemy <nemico>, move <comando>, <d> from the enemy at the spawn and <d> now (origin <x> <y> <z>), <n> projectiles launched` (due decimali, conteggi del port); senza IA con un nemico nessuna riga (600 e 6100 fotogrammi senza comandi come prima). Esempi su `mars_city1`, Win32 e Win64 uguali: `Doom3.exe -headless -frames 6500 +set fs_basepath <cartella> +map game/mars_city1 +wait 5850 +spawn monster_zombie_jumpsuit name t4_zombie origin "1027 -1501 1"` da' `ai t4_zombie: state state_Combat, enemy player1, move 3, 240.00 from the enemy at the spawn and 69.94 now (origin 1202.86 -1473.10 0.25), 0 projectiles launched`; `-frames 6600 ... +wait 5850 +spawn monster_turret name t4_turret origin "1187 -1501 32.25" +spawn char_sentry name t4_sentry lead_player 1 origin "1267 -1581 1" +wait 10 +script "$t4_sentry.activate( $player1 )"` da' `ai t4_sentry: state state_Combat, enemy t4_turret, ..., 89 projectiles launched`.

**Il corpo a corpo (2026-12-24, #255, T8)**: lo stesso esempio dello zombi (Win32) ora da' `damage: 4 hits, 56 health`, `4 damage kicks, largest kick 12.96 degrees`, `player physics: origin (1350.30 -1458.72 0.25), ..., travelled 132.34, ..., health 44` e `ai t4_zombie: state state_Combat, enemy player1, move 1, 326.05 from the enemy at the spawn and 49.71 now (origin 1300.90 -1464.24 0.25), 0 projectiles launched`, 4 avvisi (non c'e' piu' `testMeleeAttack`); quello della sentinella le stesse righe `ai` e `projectiles` di T4, 4 avvisi invece di 5 (`lookAt` e `canReachEntity` portati, compare `getReachableEntityPosition`). 600 e 6100 fotogrammi senza comandi come prima. Dettagli in `IdTech4\D3Game\CLAUDE.md`, sezione T8.

**HUD del giocatore (2026-12-24, #255, T20)**: in coda al riepilogo tre righe sull'HUD del giocatore locale (`guis/hud.gui`, letto dal gestore delle gui dell'HUD e disegnato nel gui model dopo ogni fotogramma, senza GL): `hud: <gui>, drawn <n> frames (cursor <n>), not drawn <n> (camera <n>, no weapon <n>, spectator <n>, g_showHud <n>); the last redraw sent <n> quads, the gui model <n> surfaces, <n> vertexes, <n> indexes; <n> pickups shown, <n> queued; <n> gui warnings`, `hud shows: health .., armor .., stamina .., heart rate .., ammo '..' of '..' (clips '..'), weapon icon '..', weapons <stati di weapon0..11>, location '..'; window MPHealth says '..'` (lo stato che le finestre leggono e il testo della finestra della salute all'ultimo disegno) e `hud events: <evento> x<n>, ...`. Su `mars_city1` con 600 fotogrammi l'HUD si disegna nei 94 fotogrammi prima dell'intro (506 saltati sotto la camera, come nel C++): `health 100, armor 0, stamina 100`, icona dei pugni, `MPHealth says '100'`; le righe di prima sono identiche a quelle della base `37ee8203b`. Con `-frames 6400 ... +map game/mars_city1 +wait 5850 +spawn monster_zombie_maint +give weapon_pistol +wait 200 +damage player1 7`: `drawn 693 frames`, `health 94` (il danno di 7 meno la protezione dinamica), `ammo '12' of '48' (clips '5')`, icona della pistola, `weapons 120000000000`, `MPHealth says '94'`, eventi `newWeapon x1`, `ammoPulse x1`, `itemPickup1 x1` (il nome delle munizioni). In entrambe le corse le righe di prima sono identiche a quelle della base `37ee8203b` (le tre righe sono in piu'); Win32 e Win64 danno le stesse righe dell'HUD (il resto differisce solo negli aggiornamenti del mondo di rendering, differenza gia' nota). Lo zombi messo con `spawn` non attacca: il corpo a corpo dell'IA non e' portato (il danno dello zombi e' provato dal test `D3Game.MarsCityHud`, vedi `IdTech4\D3Game\CLAUDE.md`, sezione "HUD del giocatore"). Queste cifre sono state misurate prima dell'unione con il corpo a corpo (T8): dopo l'unione lo zombi attacca e le cifre di salute di questo esempio cambiano.

**Quad sopra la vista (2026-12-27, #296)**: `view screen: <n> pictures over the view (textures/decals/bfgvision <n>)`, ultima riga del riepilogo e **solo se** la vista del giocatore ha disegnato qualcosa (la visione del BFG di `idPlayerView::SingleView`, quando un BFG altrui ha il giocatore per bersaglio): le corse di prima hanno le stesse righe. Il quad va nel gui model dell'HUD (`TD3ViewScreen`), che non arriva al backend come l'HUD.

## Menu principale e sessione (`-guievents`, T14, 2026-12-24, #255)

Senza comandi `+` diversi da `+set` il motore apre il menu principale (`StartMenu( true )`, come il gioco vero): `guis/mainmenu.gui` e' letto, disegnato a ogni fotogramma sul gui model 2D del renderer (senza OpenGL) e riceve gli eventi. In `-headless` gli eventi vengono da uno script:

```
Doom3.exe -headless -frames 700 -guievents "30 press ESCAPE; 60 click NewGameBtnText; 120 click NGBtnText3; 400 press ESCAPE" +set fs_basepath <cartella> +set fs_savepath <cartella>
```

| Azione (dopo il numero del fotogramma, da 1) | Eventi |
|---|---|
| `press <tasto>` | tasto giu' e su (nomi di `bind`: `ESCAPE`, `ENTER`, `MOUSE1`... o il numero) |
| `key <tasto> 0\|1` | un tasto su o giu' |
| `mouse <dx> <dy>` | movimento relativo del cursore della gui |
| `char <codice>` | un carattere |
| `click <finestra>` | il cursore al centro della finestra della gui attiva, poi `MOUSE1` giu' e su; una finestra che non c'e' e' contata e non fa nulla |

Con `-guievents` girano sempre tutti i fotogrammi; alla fine (o al `quit` del menu) il programma stampa il resoconto della sessione e, se c'e' una partita, il riepilogo di sempre:

```
session: <idle|loading|in game>, map <mappa|none>, active gui <gui|none>, <n> game frames, <n> screen updates
session skill: g_skill <n>                      (solo con il gioco caricato)
session events: <n> events from the script at frame <n>, <n> clicks on windows not found[: <finestre>]
session command of a gui: <com_frameNumber> <gui>: <comando>          (uno per comando dato alla sessione)
session sounds: <n> menu sounds asked (last <shader>), the menu sound world is playing|is not playing
session screen: <cosa>: <n> updates, <n> quads; the last: <n> quads, <n> surfaces, <n> vertexes, <n> indexes, <n> materials, digest <fnv>
session gui warnings: <n> (<distinti>)          (poi i primi 5)
the menu quit the program in frame <n>          (solo dopo un quit)
```

`<cosa>` e' `gui <file>` (gui attiva), `loading <file>` (gui di caricamento della mappa: 20 disegni con `map_loading` da 0 a 0,95; nel C++ `PacifierUpdate` la fa avanzare con i byte letti durante il caricamento, qui no, quindi sono sempre 20), `game` (partita: la vista del gioco non e' del menu), `console`. L'impronta e' FNV-1a del gui model dell'ultimo disegno (materiale, colore, posizioni e coordinate di texture in centesimi, colori dei vertici, indici).

Su `mars_city1` (Win32 e Win64 uguali, righe `session` identiche, impronte comprese):

- **Nuova partita a difficolta' 2**: l'esempio qui sopra con in coda `; 450 press ESCAPE; 480 press ESCAPE; 540 press ESCAPE` da' `startgame game/mars_city1` al fotogramma 268 (2400 ms dopo il clic, l'animazione `AnimNewGame`), `session skill: g_skill 2`, 20 disegni di `guis/map/mars_city1.gui`, l'intro (`guis/intro.gui`) fino all'ESC del fotogramma 400 (`startgame` dell'intro), poi la partita. L'ESC del fotogramma 450 apre il menu in partita (`inGame 1`, musica `guisounds_menuingame`), quello del 480 lo chiude (`close` dell'`onESC` del menu) e la partita riprende; quello del 540, durante la cinematica d'apertura, la salta (`idPlayer::HandleESC`: `game time` 95408 ms dopo 271 fotogrammi di gioco su 700). Il salto attiva i personaggi delle cinematiche: `warnings: 2` (in piu' `idAI: the cinematics ('num_cinematics') are not ported`, del gioco). Con la difficolta' 1 (`NGBtnText2`) e senza ESC in partita il riepilogo ha `entities: 2056` come con `+map`.
- **Esci**: `-frames 300 -guievents "30 press ESCAPE; 60 click ExitBtnText; 120 click QOSYesBtnText"` da' `quit` al fotogramma 143 (400 ms dopo il clic) e `the menu quit the program in frame 144`, codice 0.
- `NGBtnText4` (incubo) e' bloccato come nel gioco (`g_nightmare 0`: `play guisounds_error`).

Gli avvisi delle gui della sessione (48 distinti su `mainmenu.gui`: finestre legate a cvar del motore che le gui non vedono, `references undefined cvar`) vanno nel loro log, non nella riga `warnings:`. **Non portati**: opzioni (salvataggi e caricamenti portati il 2026-12-27, sopra), multigiocatore, CD key, finestre di messaggio, menu di riavvio dopo la morte, il suono dei menu (solo contato), la console. Una corsa con `+map` ha l'uscita di prima (provato riga per riga contro l'eseguibile di `1b43aa558`). `-guievents` non si usa insieme a `-events` (codice 2): gli eventi vengono da una sola sorgente; con `-events` un ESC registrato apre il menu come qui.

**Gruppi di danno e morte dell'IA (2026-12-24, #255, T27)**: comando di prova `testDamage <entita'> <danno> <giunto>` (**non esiste nel C++**: come `damage`, cioe' `damage_moverCrush` per il numero dal mondo, ma al giunto nominato, per colpire una zona di danno senza un mirino) e due righe in coda al riepilogo, stampate solo quando servono (senza comandi il riepilogo non cambia): `damage zones: <n> hits on a zone of an actor, <n> on the head; <n> damage before the scales of the zones, <n> after` e, per ogni IA morta, `dead ai <nome>: health <n>, state <stato>, thinking 0|1, ragdoll none|not running|moving|at rest (origin x y z)`. Esempio su `mars_city1` (Win32): `Doom3.exe -headless -frames 6600 +set fs_basepath <cartella> +set fs_savepath <cartella> +map game/mars_city1 +wait 5850 +spawn monster_zombie_jumpsuit name t27_zombie origin "1027 -1501 1" +wait 5 +testDamage t27_zombie 10 Chest +wait 5 +testDamage t27_zombie 10 headcontrol +wait 5 +testDamage t27_zombie 30 headcontrol` da' `damage: 3 hits, 90 health, 1 killed`, `damage zones: 3 hits on a zone of an actor, 2 on the head; 50 damage before the scales of the zones, 90 after` (il petto 10, la testa il doppio) e `dead ai t27_zombie: health -10, state state_Killed, thinking 0, ragdoll at rest (origin 1062.15 -1483.94 15.29)`. Dettagli in `IdTech4\D3Game\CLAUDE.md` (sezione T27).

**Le cinematiche dell'IA e gli eventi che mancavano (2026-12-24, #255)**: `idAI::PlayCinematic` e gli eventi `getNextKey`, `setTalkTarget`, `getTalkTarget`, `wakeOnFlashlight`, `getReachableEntityPosition` (dettagli in `IdTech4\D3Game\CLAUDE.md`, sezione "Le cinematiche dell'IA"). Con `+set developer 1` su `mars_city1` le righe di avviso "not ported"/"not supported" passano da 0 a 0 (600 fotogrammi, uscita identica), da 3 a 0 (6100, con e senza `-events`), da 8 a 0 (zombi di T4) e da 606 a 0 (sentinella di T4); la riga `warnings:` resta a 1 (`guisounds.wav`, anche nel C++). Le cifre degli esempi cambiano: lo zombi ora da' `damage: 3 hits, 42 health`, `travelled 121.22`, `health 58`; la sentinella `projectiles: 201 launched, 98 exploded, 67 fizzled` e 2076 entita'; le righe `player physics` e `input` dei 6100 fotogrammi (anche con `-events`) non cambiano. Win32 e Win64 uguali salvo memoria degli script e aggiornamenti del mondo di rendering.

**notarget, fade della vista, skin e melee delle armi (2026-12-24, #255)**: comando `notarget` (`Cmd_Notarget_f`, con il controllo dei trucchi di `give`: stampa `notarget ON`/`notarget OFF`; i mostri non attaccano a vista il giocatore e la torcia non li sveglia). Due righe in coda alle righe del giocatore, solo quando servono: `player view fade: <n> fades, <n> flashes, <n> views covered; colour now (r g b a)` (su `mars_city1` sempre: i due `trigger_fade` dell'intro) e `player melee: <n> swings, <n> hits, <n> that took damage, <n> strikes on a surface`. Su `mars_city1` (`no_Weapons 1`) i pugni si alzano con un impulso d'arma (`+testUsercmd impulse 0`) e poi l'attacco sferra; l'avviso `setSkin` della torcia data con `give` non c'e' piu'. Dettagli e cifre in `IdTech4\D3Game\CLAUDE.md`, sezione "notarget, fade della vista, skin, melee".

**Dormienza di default (2027-01-02, #299)**: `g_dormancy` vale 1 e la mappa stampa le righe di `idPVS::Init`. Le impronte `game digest` e i conteggi scritti prima di questa data qui e in `CLAUDE.md` valgono per `g_dormancy 0`. I salvataggi scritti prima non si caricano (il giocatore ha in coda i trigger dei livelli).
