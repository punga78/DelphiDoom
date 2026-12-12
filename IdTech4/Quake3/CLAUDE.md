# IdTech4\Quake3 — note per Claude

Issue #254, fase 7 (ondata 14): il primo eseguibile di Quake III, il **server dedicato a console** `Quake3Server`. Descrizione, uso, codici di uscita e mappa C -> Pascal: [README.md](README.md); piano: `docs\QUAKE3_CENSIMENTO.md` (par. 11). Qui il metodo.

## Unit (una classe per unit, `DelphiDoom.Quake3.*`)

`Types` (opzioni, codici `Q3_EXIT_*`, `EQ3ProgramException`), `CommandLine` (`TQ3CommandLine`), `Clock.Intf` (`IQ3Clock`), `Clock.Adapter` (sopra `IClock` di `Framework\Clock`), `ConsoleOutput`, `Calendar`, `HostTime`, `BotCvars`, `ServerCommands`, `DummyClient`, `ClientGameDriver`, `CommandForwarder`, `ConsoleLogSink` (`ILogSink` sulla console: solo il canale dell'uscita, o ogni avviso uscirebbe due volte), `DedicatedLoop`, `DedicatedServer` (`TQ3DedicatedServer` + `TQ3DedicatedParts`), `Factory` (`TQuake3Factory`, il composition root), `Application` (`TQ3Application.Run`: quello che l'eseguibile fa senza il processo intorno). `Quake3Server.dpr` e' solo l'argomento della riga di comando, l'orologio vero (`TClockFactory`, un timer da 1 ms) e lo scrittore su stdout.

## Regole che costano

- **Mai usare test o classi dei test nell'eseguibile**: `TQ3LoopSession`, `TQ3RecordingConsole`, `TQ3FixedCalendar` e simili stanno in `Tests\Source`; l'eseguibile ha le sue (`TQ3ConsoleOutput`, `TQ3SystemCalendar`...). La factory del server e della botlib e' `Q3Host`; qui si assembla soltanto.
- **Un'unit non puo' chiamarsi `...Program`** (parola riservata, E2029): `Application`.
- **Ordine di avvio**: console + `Init`, variabili dei bot, poi le righe `set` della riga di comando (eseguite subito), poi file system (`fs_basepath`, `fs_game`, `fs_homepath`), poi il server (`TQ3Server.Create` fa i `Get` delle sue cvar: quelle LATCH tengono il valore gia' dato), rete e client, comandi, ciclo; le altre righe (`map`, `addbot`...) vanno nel buffer e girano nel primo frame. Chi mette un `set` dopo il server ottiene "will be changed upon restarting".
- **Il client senza schermo** usa gli stessi `IQ3CommandArguments` della console (nel C il tokenizzatore e' uno) e lo stesso `IQ3HuffmanCoder` del server. Il server e il filo vanno liberati prima del client? No: l'ordine e' scritto nel distruttore di `TQ3DedicatedServer` (output del server a nil, client, filo, ciclo, comandi, server, sorgenti, file system, console).
- **`-cgame`**: l'host di cgame e' `TQ3ClientGame` in `Q3Host` (dietro `IQ3ClientGame`, la macchina arriva da `TQ3CgameLoader`: nei test un finto). Il client ha **una console sua** e il `TQ3DummyClient` deve ricevere i suoi `IQ3CommandArguments`: `CG_GETSERVERCOMMAND` tokenizza negli argomenti dello stato e `CG_ARGV` legge quelli dell'host, devono essere gli stessi. Ordine di rilascio: guida, cgame, renderer, tabelle del renderer (prima del file system), client, console del client. Il renderer e' l'adattatore di `Q3Render` sopra il registratore: `Parts.CgameRenderer` (registratore, contatori) e `Parts.CgameRendererIntf` (adattatore) sono due oggetti. L'adattatore e' quello R1 (`CreateRenderingHostRenderer`): la guida chiama `BeginFrame`/`EndFrame` (`AbortFrame` se il disegno solleva: un frame lasciato aperto fa fallire il successivo) tramite `Parts.CgameFrames`, e le chiamate GL vanno a `Parts.CgameGlCalls`, che le conta e basta (mai un `TGlCallRecorder` nel programma: tiene tutto il testo). Il tempo del renderer e' quello di `IQ3Clock`.
- **`-glwindow`**: la finestra vera (`Screen.Gl`) la nomina **solo `Quake3Server.dpr`**; factory e `Application` ricevono un `TQ3ScreenOpener` e senza di quello rifiutano l'opzione. Non dare mai alla factory o ai test una dipendenza da `Screen.Gl` (aprirebbe una finestra e linkerebbe `dglOpenGL`). Ordine di rilascio: guida, cgame, frame e adattatore (tengono sink e contesto), poi `Parts.Screen` (contesto e poi finestra). Con la finestra `Parts.CgameFrames` e' `TQ3PresentingFrames` sopra l'adattatore.
- **Input** (`Input.Intf`, `Input.State`, `Input.MouseLook`, `Input.UserCmdBuilder`): lo crea la factory solo con `-glwindow`; `TQ3InputState` e' l'`IGameHostEventSink` passato al `TQ3ScreenOpener`, il mouse viene da `IQ3Screen.GetMouseLook` (nil nello schermo finto) e il costruttore dei comandi va al `TQ3DummyClient` (senza: il comando fisso). Il cursore vero (`GetCursorPos`, `ClipCursor`) sta solo in `Screen.Gl`; il punto d'ancora del mouse si rilegge dopo averlo spostato, per non inventare moto se il sistema lo mette altrove. Nessun test ha bisogno di una finestra.
- **Console del client** (solo con `-cgame`, `TQuake3Factory.AddClientConsole`): `TQ3UnhandledCommands` con `CL_GameCommand` (`IQ3ClientGame.ConsoleCommand`) e poi `TQ3CommandForwarder`. I bind (`Input.KeyBindings`, ventaglio di `TGameHostEventFanOut` accanto a `TQ3InputState`) scrivono nel buffer di quella console, eseguito nello stadio dei messaggi della finestra. Le chiusure date al forwarder vengono da funzioni separate (`PhaseOf`, `ReliableCommandOf`): scritte dentro `AddClientConsole` farebbero un ciclo di riferimenti col frame che tiene il forwarder.
- **Riga di console** (`Console.Intf`, `Console.Field`, `Console.Input`, `Console.Drawer`, `Console.HostCanvas`; solo con `-glwindow`): `TQ3ConsoleInput` sta **davanti** al ventaglio di input e bind e scrive nel buffer della console del client; il disegno e' un `IQ3ConsoleOverlay` del `TQ3ClientGameDriver`, dentro il frame e dopo `cgame`. Il colore passa da `IQ3Render2DColor` (`Q3Render`) perche' `re.SetColor` di `IQ3HostRenderer` legge la memoria della macchina. Le shader si registrano a ogni disegno (idempotente). `Parts.ConsoleLine` va messo a nil prima di `Parts.ClientConsole.Free` (tiene il buffer). Il tasto si riconosce dallo scan code (`TGameHostEvent.ScanCode`).
- **`addbot` non si registra**: arriva a `qagame` come `GAME_CONSOLE_COMMAND` da `TQ3UnhandledCommands`. Funziona subito dopo `map` nello stesso buffer perche' `SpawnServer` ha gia' fatto 4 `BOTAI_START_FRAME` (la AAS e' inizializzata).
- **L'eco `broadcast:`** (`TQ3ServerSettings.EchoBroadcast`) e' acceso solo dalla factory: i test di `Q3Host` non lo accendono (221 con i test di `ClientGame`).
- Il tempo: `IQ3Clock.Sleep` e' la sola attesa. Nei test `TManualClock` (`Framework\Clock`) la fa avanzare: nessun `Sleep` vero, nessun test dipende dalla macchina.

## Come si prova

```
Tools\build.bat Quake3Server Release [Win64]
Tools\build.bat Tests\DelphiDoom.Tests.Quake3 Release [Win64]     # i tre test su OpenArena si ignorano senza i dati
```

Esecuzione vera (console, nessuna finestra; senza compilare nello stesso momento): `Tools\Esegui-gioco.ps1` con `cmd.exe /c "Quake3Server.exe ... > log"` per catturare stdout. DELPHIDOOM_OPENARENA indica la cartella dei dati ai test (altrimenti `Reference\openarena\openarena-0.8.8` risalendo dalla cartella dell'exe).

## Esecuzione registrata (2026-11-19, Win32 Release, oa_dm1, 2 bot + client, `-frames 300`)

Uscita 0; 300 frame in circa 15,5 s di tempo reale (frame da 50 ms come `sv_fps 20`; circa 7 s in piu' per aprire i `.pk3` e caricare); `Quake3Server: 300 frames in 15480 ms, map oa_dm1, 1 players, 2 bots, client Playing (297 commands, 297 snapshots, 1 entities in the last), exit code 0`. Messaggi: botlib (`AAS initialized.`, i caratteri dei bot), `broadcast: print "Major connected\n"`, `... entered the game`, `Dummy entered the game`.

## Resta da fare

Il client vero (`bind` configurabili, il testo stampato nella console della finestra con notifiche, storico e scorrimento, la luminosita' (overbright) e `clampmap` delle texture, suono, menu `ui`), la rete su socket (`TWinsockNetTransport` non e' mai stato collegato), `exec` dei `.cfg`, `devmap`, `kick`, rcon: `docs\QUAKE3_CENSIMENTO.md` par. 11.
