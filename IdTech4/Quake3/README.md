# Quake3 — il server dedicato di Quake III / OpenArena

Primo eseguibile di Quake III (issue #254, fase 7, ondata 14): **`Quake3Server.exe`**, un server dedicato a console (un socket UDP si apre solo con `-listen`, `connect` o `localservers`, vedi "Rete"); una finestra si apre (e gli effetti sonori si sentono) solo con `-cgame -glwindow`. Il motore e' quello delle librerie gia' fatte: `Framework\Formati\Wad` (file system sui `.pk3`), `Framework\Base\Console` (cvar e comandi), `IdTech4\Qvm` (la macchina virtuale), `IdTech4\Q3Host` (le chiamate di sistema, il server in memoria `TQ3Server`, il ponte della botlib), `IdTech4\BotAi` e `IdTech4\Aas` (i bot), `IdTech4\NetQ3` (netchan e parser dei messaggi), `Framework\Sistema\NetTransport` (il filo in memoria) e `Framework\Base\Clock`.

I dati non sono nel repository: la cartella di OpenArena 0.8.8 (quella che ha `baseoa\pak0.pk3`) si dice con `-fs_basepath`.

## Come si lancia

```
Tools\build.bat Quake3Server            # Release Win32; bin\Win32\Release\Tools\Quake3Server.exe (anche Win64)

Quake3Server.exe -fs_basepath <cartella di openarena-0.8.8> +set g_gametype 0 +set sv_maxclients 8 ^
                 +map oa_dm1 +addbot Sarge 3 +addbot Major 3 -frames 300
```

La riga di comando e' quella di Quake III: ogni parola che comincia per `+` apre un comando di console e le parole dopo sono i suoi argomenti.

| Opzione | Significato |
|---|---|
| `+set nome valore` | variabile (g_gametype, sv_maxclients, bot_enable, fs_game ...). Le righe `set` girano **prima** che il server esista (come `Com_StartupVariable`): g_gametype e sv_maxclients sono LATCH e altrimenti resterebbero "in attesa del riavvio" |
| `+map <mappa>` | `SV_Map_f`; una mappa che non c'e' ferma il programma con il codice 3 |
| `+addbot <nome> [skill]` | non e' un comando del programma: e' di `qagame` (`GAME_CONSOLE_COMMAND`), come in Quake III |
| `+map_restart [secondi]`, `+status`, `+quit`, `+echo`, `+set...` | gli altri comandi |
| `devmap`, `spmap`, `spdevmap` | come `map`; `devmap` toglie i bot e accende `sv_cheats`, `map` li tiene |
| `kick <nome>\|all\|allbots`, `clientkick <n>`, `serverinfo`, `systeminfo`, `dumpuser <nome>`, `say <testo>` (solo senza `-glwindow`) | comandi dell'operatore, con le stampe del C |
| `sectorlist`, `killserver` | entita' per settore del mondo (`SV_SectorList_f`); spegne il gioco e lascia un server nuovo che aspetta `map` (`SV_KillServer_f`), anche da `rcon` e dalla console della finestra |
| `+set rconPassword <parola>` | accende `rcon` sul server (vuota, il default: nessun comando gira) |
| `rcon <comando>` (console del client), `rconPassword`, `rconAddress` | comando a un server: quello a cui si e' collegati, altrimenti `rconAddress` (IPv4, `[IPv6]:porta` o nome; porta predefinita 27960) |
| `-fs_basepath`, `-fs_homepath`, `-fs_game` | scorciatoie di `+set fs_basepath ...` ecc. (basepath: dove sta `baseoa`; homepath: dove si puo' scrivere, default la cartella temporanea; game: la mod sopra `baseoa`, ad esempio `missionpack`) |
| `-frames <n>` | si ferma dopo n frame del ciclo principale (senza: fino a `quit`) |
| `-noclient` | niente client nel processo: girano solo il server e i bot |
| `-cgame` | il client del processo fa girare `cgame.qvm` (`CG_INIT` sul gamestate, un `CG_DRAW_ACTIVE_FRAME` per snapshot) col renderer senza OpenGL di `Q3Render` (shader, immagini, modelli e mondo caricati davvero, fronte e backend a ogni frame, le chiamate GL solo contate) e senza suono; il riepilogo aggiunge frame, scene e `DrawStretchPic`, e una seconda riga dice cosa ha caricato il renderer (immagini, modelli, shader e quanti difettosi, superfici del mondo) e cosa ha disegnato (frame, drawSurf, batch, chiamate GL, totali). Non va con `-noclient` |
| `-glwindow` | solo con `-cgame`: cgame e' disegnato con OpenGL in una finestra di 640x480 (mai senza questa opzione). Chiudere la finestra termina il programma con il codice 0; se la finestra o il contesto non si creano scrive `Fatal: <ragione>` ed esce con 3. Con le texture (`R_CreateImage` di `Q3Render`), creata ognuna al primo disegno. Il giocatore si muove con la tastiera e il mouse (vedi "Comandi della finestra"); Esc in partita apre il menu di gioco di `ui.qvm` (vedi "Il menu di gioco"). Si sentono gli effetti sonori di `cgame` (vedi "Suono"); `+set s_initsound 0` li spegne |
| `-help` | l'uso |

**Codice di uscita**: 0 ok (i frame sono finiti o `quit` ha girato), 1 `Com_Error` di un modulo (il gioco o la botlib), 2 chiamata di sistema che l'host non serve, 3 altro (nessuna mappa, cartella assente, errore della macchina virtuale), 4 riga di comando sbagliata. Alla fine, se un server girava, scrive una riga di riepilogo: frame, millisecondi, mappa, giocatori e bot, stato del client e snapshot arrivati.

## File scritti

Si scrive solo in **`fs_homepath\<gioco>`** (default `%TEMP%\Quake3Server\baseoa`), mai in `fs_basepath`: `q3config.cfg` e i file che `qagame`, `cgame` e `ui` aprono in scrittura o in coda (`games.log` di `g_log`, `challenges.dat` ...). Un nome di un modulo con `..`, con `:` (unita' o flusso NTFS) o che comincia con `\` o `/` e' rifiutato (`-1`); il C rifiuta solo `..` e `::`. Nella cartella dei dati non si scrive: se `fs_homepath` (con il gioco) cade in `fs_basepath\baseoa` o `fs_basepath\<fs_game>`, si scrive in `%TEMP%\Quake3Server` e una riga lo dice (il C non ha la regola). Due programmi aperti sulla stessa `fs_homepath` si contendono `games.log`: il secondo scrive `Couldn't open logfile` e va avanti.

## Rete

Di default **nessun socket si apre**: il client del processo parla al server su un filo in memoria.

| Cosa | Come |
|---|---|
| server raggiungibile via UDP | `-listen` (con `-noclient` e' un server dedicato vero); `+set net_port N` (27960, se occupata prova le 9 successive e riscrive la cvar), `+set net_ip a.b.c.d` (default `localhost` = tutti gli indirizzi, come nel C) |
| entrare in un server | `+connect server[:porta]`, o `\connect`, `\reconnect`, `\disconnect` nella console della finestra (o le voci del menu). La partita del processo si chiude; lasciato il server si torna al menu |
| server della LAN | `\localservers` (o `+localservers`, o il menu Multiplayer): `getinfo` in broadcast sulle porte 27960..27963; `\ping server[:porta]` |
| server di Internet | `\globalservers <master> <protocollo> [parole]` (o il menu Multiplayer, fonte "Internet"): `getservers` al master `sv_master1` (porta 27950; `master.quake3arena.com` con `com_protocol 68`, `dpmaster.deathmask.net` con 70 e 71), le risposte `getserversResponse` riempiono la lista globale (`TQ3MasterServers`, parita' sul vero `cl_main.c`) |
| download dei pk3 | `+set cl_allowDownload 1` sul client, `+set sv_allowDownload 1` sul server: in banda; con `+set sv_dlURL "http://host/cartella"` (tra virgolette) il client li prende via HTTP (`INetHttp`, solo dal `.dpr`) se `cl_allowDownload` non ha il bit 2 |

Il server risponde a `getinfo` e `getstatus` come `SVC_Info`/`SVC_Status`; non ci sono heartbeat ai master, autorizzazione, rcon (vedi piu' sotto); il download in banda dei pk3 (`cl_allowDownload`, `sv_allowDownload`) c'e' dal 2026-12-17, quello via HTTP (`sv_dlURL`, bit di ioquake3 presunti) dal 2026-12-18 (dettaglio e differenze: `docs\QUAKE3_CENSIMENTO.md`, par. 11, "Aggiornamento 2026-12-18"). Il protocollo e' quello di `com_protocol` (vedi "Il protocollo"; 68 di default): ci si collega a un altro `Quake3Server` con lo stesso numero; un motore 1.32 senza `sv_pure` (68) o un OpenArena 0.8.8 senza `sv_pure` (71) **non sono provati**. Differenze dal C:

- il tempo di un client remoto e' `cl.serverTime` di `CL_SetCGameTime` (`TQ3ClientServerTime`): vale per i comandi e per `cgame`, che disegna a ogni giro dal primo snapshot di gioco; il giro va a `sv_fps` senza finestra e a `com_maxfps` con (vedi "Il ritmo del giro"); `cl_timeNudge` (-30..30, console del client) come nel C;
- il nome e' la cvar `name` (`UnnamedPlayer` senza), il `cl_guid` e' fisso, il `qport` viene dall'orologio;
- per la velocita' solo il loopback e' LAN (il C: anche gli indirizzi della rete locale), quindi vale il `rate` del client (25000);
- i ping sono quelli di `SV_CalcPings` (in `getstatus` e nel tabellone, `ps.ping`): la media dei messaggi confermati nel tempo del server, che avanza a passi di `sv_fps`; il giocatore del processo ha 0, i bot 0. `status` non li elenca;
- senza il limite della LAN: a un server che non e' sul filo in memoria, con la finestra, vanno al piu' `cl_maxpackets` pacchetti al secondo (30; 15..125) e uno al secondo mentre si carica (il C, per un indirizzo della rete locale, manda a ogni giro); `snap.ping` del lagometro di `cgame` non e' calcolato;
- `connect localhost` non fa nulla (e' la partita del processo); un indirizzo del menu "Specify server" con un nome e' risolto, `ping` no (solo numeri);
- la scadenza di un server muto e' 200 s (`cl_timeout`), contata nei frame;
- `cl_maxPing` (800) non finisce in `q3config.cfg`;
- la lista del menu di Team Arena (`fs_game missionpack`) chiede i ping con `UI_LAN_UPDATEVISIBLEPINGS` (`CL_UpdateVisiblePings_f`): `getinfo` ai server visibili senza ping, al piu' 32 in volo (**non provato a mano**).

## Il protocollo

`+set com_protocol N` sulla riga di comando (variabile `CVAR_INIT` di ioquake3, poi in sola lettura) sceglie il protocollo del programma (`TQ3ProtocolProfile` di `IdTech4\NetQ3`, dato dalla factory al server, al client, alla ricerca dei server e alle demo): **68** (Quake III 1.32, il default), **70** (OpenArena 0.8.0) o **71** (OpenArena 0.8.1-0.8.8); un altro numero scrive `Quake3Server: com_protocol N is not supported (68, 70 or 71): the protocol is 68`. Il numero va nella variabile `protocol` (serverinfo, `getinfo`, menu Demos), nella userinfo di `connect` (un server con un altro numero rifiuta: `Server uses protocol version N.`), nel filtro di `localservers` e nell'estensione delle demo registrate.

I messaggi sono gli stessi per i tre numeri: il vero `cl_parse.c` di 1.32 legge le demo vere di OpenArena 0.8.0 e 0.8.8 fino all'ultimo byte di ogni messaggio. Il motore di OpenArena 0.8.8 (`ioq3+oa 1.36_SVN1910M`, stringhe di `oa_ded.exe` e `openarena.exe` nello zip di `Reference\openarena`) non ha `com_legacyprotocol`: e' anteriore al protocollo 71 di ioquake3 con la somma di controllo nell'intestazione del netchan, quindi il netchan e la cifratura dei pacchetti sono quelli del 68 (**deduzione, mai provata contro un vero OpenArena**: M1). Per entrare in un server OpenArena con `sv_pure 1` (il suo default) il client manda `cp` dopo ogni gamestate (pak puri: `IdTech4\Q3Host`, `TQ3PakChecksums`; i checksum sono uguali a quelli del C su `baseoa`, ma contro un vero OpenArena non e' mai stato provato: M1) e il server verifica i `cp` (`sv_pure` parte a 1 come nel C dal 2026-12-25, #286; `+set sv_pure 0` la spegne). Il client, anche quello dello stesso processo, cerca allora i file solo nei pk3 di `sv_paks`: per i file sciolti di una mod serve `+set sv_pure 0`. Il VoIP (`svc_voip`, `cl_voip`) non c'e': il server lo manda solo a chi lo chiede nella userinfo.

## Comandi della finestra

Solo con `-glwindow`. I tasti passano dai **bind** (vedi "Bind e file di configurazione"); questi sono quelli che il programma lega all'avvio:

| Tasto | Azione |
|---|---|
| W / S, freccia su / giu' | avanti / indietro |
| A / D | spostamento laterale |
| freccia sinistra / destra, PagSu / PagGiu | gira, inclina la vista |
| mouse | sguardo (libero) |
| Spazio, C | salto, abbassarsi |
| Shift | camminare |
| Alt (tenuto) | le frecce e il mouse spostano invece di girare |
| Ctrl, tasto sinistro | sparo (anche per rinascere) |
| 1..9, 0 | arma 1..9, arma 10 (`weapon N`) |
| rotella avanti / indietro | arma precedente / successiva (`weapprev`, `weapnext`) |
| Invio | usa l'oggetto tenuto |
| tasto sotto Esc (`\` sulla tastiera italiana, `` ` `` su quella US) | apre e chiude la console |
| T | chat a tutti (`messagemode`, dal `default.cfg` del gioco; vedi "La chat") |
| Esc | chiude la chat, poi la console; in partita apre e chiude il menu di gioco; nel menu principale e' del menu; durante il caricamento di una mappa esce |
| `/quit`, X della finestra, Alt+F4 | escono con il codice 0 |

La finestra attiva tiene il cursore (nascosto, chiuso nell'immagine); Alt+Tab lo libera. Si legge un comando per giro (`com_maxfps`).

**Il ritmo del giro.** Con la finestra il programma e' un client e il giro dura `1000 / com_maxfps` (predefinito 85, cvar archive della console del client; 0 toglie il limite): a ogni giro si leggono finestra, tastiera e mouse, si manda un comando, `cgame` disegna un fotogramma al tempo `cl.serverTime` di `CL_SetCGameTime` (anche per il server dello stesso processo) e si aggiorna il suono. Il server resta a `sv_fps` (accumula i millisecondi). Il taglio di `Com_ModifyMsec` e' quello di un client: 200 ms col server nel processo, 5000 senza, senza `Hitch warning`. `-frames` conta i giri del ciclo, quindi con la finestra sono piu' corti. Senza finestra nulla cambia: un giro per frame del server. Differenze dal C: in pausa `cls.realtime` qui si ferma (il C lo fa avanzare e `CL_SetCGameTime` esce subito, quindi alla ripresa corregge `serverTimeDelta` di colpo); un tempo degli snapshot che torna indietro nella partita del processo si ignora (solo la sessione remota lo tratta come `ERR_DROP`).

**Cvar del mouse e della velocita'** (quelle di `CL_Init` lette da `cl_input.c`, `TQ3InputCvars`), nella console del client, lette a ogni comando: `cl_run 1` (con 0 si cammina e Shift corre), `sensitivity 5`, `cl_mouseAccel 0`, `cl_freelook 1` (con 0 il mouse in avanti muove invece di inclinare, finche' non si tiene `+mlook`, e lasciandolo la vista si centra), `m_pitch 0.022` (negativo inverte), `m_yaw 0.022`, `m_forward 0.25`, `m_side 0.25`, `m_filter 0` (media di due letture), `cl_yawspeed 140`, `cl_pitchspeed 140`, `cl_anglespeedkey 1.5`. **`centerview`** (`IN_CenterView`; Fine nel `default.cfg` di OpenArena) porta la vista a `-delta_angles` dell'ultimo snapshot.

Il testo del bind va nel buffer della console del client all'arrivo dell'evento (anche con la ripetizione del tasto tenuto, come in `CL_KeyEvent`) e il buffer gira subito dopo i messaggi della finestra. `weapon`, `weapnext` e `weapprev` sono comandi di `cgame` (`CG_CONSOLE_COMMAND`); l'arma scelta torna nel comando utente con `CG_SETUSERCMDVALUE`.

### Bind e file di configurazione

`bind tasto [comando]`, `unbind tasto`, `unbindall`, `bindlist` (`Key_Bind_f` e gli altri di `cl_keys.c`), nella console del client. La tabella e' una sola ed e' la stessa che `cgame` legge (`trap_Key_GetBinding`, `TQ3ClientKeys`). I nomi dei tasti sono quelli del C (`SPACE`, `CTRL`, `MOUSE1`, `MWHEELUP`, `F1`...; le lettere minuscole: `bind W` lega un tasto che non arriva mai, come nel C). Un comando `+nome` va come `+nome tasto 0` alla pressione e `-nome tasto 0` al rilascio; gli altri solo alla pressione. I comandi `+forward`, `+back`, `+moveleft`, `+moveright`, `+left`, `+right`, `+lookup`, `+lookdown`, `+moveup`, `+movedown`, `+speed`, `+strafe`, `+mlook` (serve solo con `cl_freelook 0`), `+attack` e `+button0`..`+button14` sono quelli di `CL_InitInput`, con due tasti per pulsante; `+scores` e `+zoom` sono di `cgame`. Esc e il tasto della console non si legano. Quando la finestra perde il fuoco i tasti premuti si rilasciano (`Key_ClearStates`). I bind e le variabili archiviate restano da un'esecuzione all'altra in `q3config.cfg` (vedi sotto).

All'avvio della finestra (`TQ3StartupConfig`), in quest'ordine:

1. `exec default.cfg` del gioco (quello di OpenArena comincia con `unbindall`);
2. i bind del programma, cioe' la tabella sopra: i tasti che rispondevano prima restano uguali anche se il `default.cfg` ne dice altri o nessuno (PagSu guarda in alto e PagGiu in basso, al contrario di OpenArena);
3. `exec q3config.cfg`: quello che si e' lasciato l'ultima volta (comincia con `unbindall`, quindi vale sopra i due precedenti, anche per un tasto del programma liberato con `unbind`). Nel C viene subito dopo `default.cfg`; qui i bind del programma fanno le veci dei default e stanno prima, o cancellerebbero a ogni avvio le scelte dell'utente;
4. `exec autoexec.cfg`: l'utente ha l'ultima parola;
5. di nuovo le righe `+set` della riga di comando (`Com_StartupVariable`).

**`safe`** (o `cvar_restart`) sulla riga di comando (`+safe`, `Com_SafeMode`) salta `q3config.cfg`; vale solo con la finestra.

**Scrittura** (`Com_WriteConfiguration`, `TQ3ConfigWriter`): all'inizio di ogni frame e alla fine del programma, se dall'avvio e' cambiato un bind o una variabile archiviata, `q3config.cfg` e' riscritto in **`fs_homepath\<gioco>`** (mai altrove; senza `-fs_homepath` e' `%TEMP%\Quake3Server\baseoa`): la riga di commento, `unbindall`, i `bind` per numero di tasto, le `seta` delle variabili archiviate della console del client (la piu' nuova per prima). Se non si e' cambiato nulla il file non si tocca. `writeconfig <nome>` scrive lo stesso testo in un file a scelta. Per ripartire da zero: cancellare il file o `+safe`. Le variabili della console del **server** (`sv_*`, `g_*`) non ci sono (nel C la console e' una sola), e il file della cd key non si scrive.

Tutto questo gira nella console del **client** (e `map` e' registrato dopo i file): un `set g_gametype`, un `seta sv_*` o un `map` in `autoexec.cfg` non arrivano al server (nel C la console e' una sola); per il server si usa la riga di comando (`+set`, `+exec`).

Dal `default.cfg` di OpenArena restano in piu': tasto destro `+strafe` (tenendolo il mouse sposta invece di girare), tasto centrale `+zoom`, Tab `+scores`, F1/F2 `vote yes`/`no`, `[` `]` `/` cambio arma, `-` `=` dimensione della vista, Canc `+lookdown`; `t` (`messagemode`) apre la chat (vedi "La chat"); F3, F11 e Pausa vanno al server, che non li conosce.

Differenze dal C: un `default.cfg` che manca non e' fatale; lettere, cifre e tasti con nome si riconoscono dal tasto virtuale (quindi dal layout), la punteggiatura dallo scan code con la tabella US, il tastierino non ha numero; il tempo dei tasti e' 0 (un rilascio nel frame vale mezzo frame); dopo `unbind x` il comando `bind x` dice "is not bound" (il C stampa `""`); i tasti non arrivano a `cgame` come `CG_KEY_EVENT` (vedi "La chat"); il joystick e' quello di `win_input.c` (tasti `JOY1`..`JOY32`, frecce e `JOY16`..`JOY27` da assi e cappello, trackball sul mouse; vedi "Joystick"), e come nel C a 32 bit non manda `SE_JOYSTICK_AXIS`, quindi `CL_JoystickMove` non ha nulla da leggere; non c'e' `cl_showmouserate`; con la console aperta il moto del mouse si butta.

### La chat

Come `Con_MessageMode_f` ... `Con_MessageMode4_f` (`cl_console.c`) e `Message_Key` (`cl_keys.c`). `messagemode` (T nel `default.cfg` di OpenArena) apre la riga `say:`, `messagemode2` la riga `say_team:` (non ha un tasto: `bind y messagemode2`); un secondo `messagemode` o `messagemode2` la chiude. **Invio** manda `say "testo"` o `say_team "testo"` come comando affidabile (non passa dalla console) se si e' scritto qualcosa e si e' in partita, e chiude in ogni caso; **Esc** annulla. La riga mostra 30 caratteri (25 per la squadra) e si modifica come quella della console (Backspace, Canc, frecce, Home, Fine, Ctrl+V, Maiusc+Ins).

A chat aperta (`KEYCATCH_MESSAGE`, che `cgame` legge con `trap_Key_GetCatcher`) tasti, tasti del mouse e rotella non arrivano al gioco (i rilasci si'), il comando utente porta `BUTTON_TALK` e, come nel C, **il mouse continua a girare la vista**. Con la console aperta sopra la chat i tasti vanno alla console e la riga di chat non si disegna; Esc chiude prima la chat. Le ripetizioni di un tasto preso dalla chat non arrivano al gioco finche' non lo si rilascia (l'Esc che l'ha chiusa non fa uscire il programma). Si disegna sotto le righe di notifica in caratteri 16x16 con l'ombra, con i colori `^x`; come le notifiche, solo quando `cgame` disegna.

`CG_KEY_EVENT`, `CG_MOUSE_EVENT` e `CG_EVENT_HANDLING` (2026-12-24, `TQ3CgameInput` in `Cgame.Input`): con `KEYCATCH_CGAME` e senza `KEYCATCH_UI` le pressioni di tasti, pulsanti e rotella vanno a `cgame` invece che ai bind, i rilasci a tutti e due, il moto del mouse solo a `cgame` (il comando utente non gira e porta `BUTTON_TALK`), Esc toglie il bit e manda `CG_EVENT_HANDLING` 0. Nel C il bit lo mette solo la versione MISSIONPACK (Team Arena): provato solo con eventi e macchina finti. Differenza: la riga di chat sta davanti a `cgame` (nel C `cgame` viene prima del messaggio).

`banUser <nome>` e `banClient <numero>` (`TQ3AuthorizeBan`): come `SV_Ban_f` di 1.32, mandano `banUser a.b.c.d` fuori banda ad `authorize.quake3arena.com:27952`; **il server non tiene una lista di ban** (il file dei ban e' di ioquake3, i cui sorgenti non sono in `Reference\`), quindi il comando non impedisce da solo a nessuno di rientrare. Senza `-listen` il nome non si risolve. Difetto del C conservato: se il nome non si risolve non viene piu' chiesto e i ban seguenti tacciono. Un peer IPv6 non si puo' mandare (lo dice). Mai provato con un server di autorizzazione vero (non esiste piu').

`messagemode3` apre `say:` verso il giocatore che si ha (o si e' avuto nell'ultimo secondo) nel mirino (`CG_CROSSHAIR_PLAYER`), `messagemode4` verso chi ha colpito per ultimo (`CG_LAST_ATTACKER`): **Invio** manda `tell N "testo"` con il numero di client chiesto a `cgame` quando la riga si apre. Non hanno tasti nel `default.cfg` (`bind y messagemode3`, `bind u messagemode4`). Senza un numero tra 0 e 63 il comando non apre e non chiude nulla, ma, come nel C, una riga gia' aperta perde il destinatario di `tell` (va a tutti, o alla squadra se era `say_team:`). Differenza dal C: senza `cgame` non fanno nulla (il C chiama una macchina che non c'e').

### Il menu di gioco

L'host di `ui.qvm` e' `TQ3ClientUi` (`IdTech4\Q3Host`: `CL_InitUI`, `CL_ShutdownUI`, `UI_GameCommand`); solo con `-glwindow`. Parte col primo gamestate, prima di `cgame` (e riparte a ogni mappa). **Esc** in partita fa `UI_SET_ACTIVE_MENU(UIMENU_INGAME)`; col menu aperto (`KEYCATCH_UI`) i tasti, i caratteri (`K_CHAR_FLAG`), la rotella e il moto del mouse vanno a `UI_KEY_EVENT` e `UI_MOUSE_EVENT` (`TQ3MenuInput`), i rilasci sia al menu sia ai bind; il menu si disegna con `UI_REFRESH` dopo `cgame` (che non si disegna sotto un menu a schermo intero) e prima della console. `cl_paused 1` messo dal menu **ferma il gioco** (`SV_CheckPaused`: il solo giocatore e' quello del processo); il fotogramma si ridisegna a ogni giro (20 al secondo).

**Il menu principale** (`UIMENU_MAIN`, `CL_Frame`): avviando con `-glwindow` **senza `+map`** (o con una mappa che non c'e') `ui` parte subito e apre il suo menu principale, che si riapre da solo finche' non si chiede una mappa. **`map` e `spmap`** (dal menu, "Single Player" o "Multiplayer > Create", o scritti nella console della finestra) fanno il `CL_MapLoading`: il menu si chiude, si disegna la schermata di connessione (`UI_DRAW_CONNECT_SCREEN`) e la riga passa alla console del server, che carica il livello; la finestra non risponde durante il caricamento. Con la riga passano al server le variabili che il menu scrive (`g_gametype`, `sv_maxclients`, `timelimit`, `fraglimit`, `capturelimit`, `g_friendlyfire`, `g_doWarmup`, `g_spSkill`, `sv_hostname`; `spmap` mette `g_gametype 2`, `g_doWarmup 0`, `sv_maxclients 8` come `SV_Map_f`), e gli `addbot` del menu vanno al gioco come quelli del server. **`disconnect`** ("Leave arena") chiude la partita (`cgame`, suoni, client, `SV_Shutdown`, poi un server nuovo) e torna al menu principale (`TQ3LocalGame`, `IdTech4\Quake3`). La riga di riepilogo c'e' solo se all'uscita un server gira: dopo "Leave arena" e l'uscita dal menu principale non compare. Una mappa che non c'e', chiesta dal menu o dalla console della finestra, scrive `Can't find map` e non cambia il codice di uscita. Differenza rispetto a prima: `/addbot` scritto in partita nella console della finestra aggiunge il bot (lo registra `TQ3LocalGame`; prima andava al server come comando del giocatore, che qagame rifiuta).

**Come si esce**: la voce di uscita di un menu (`quit`), `/quit` in console, la X della finestra o Alt+F4. Esc esce solo durante il caricamento di una mappa. Con i dati senza `vm/ui.qvm` non c'e' un menu principale e `disconnect` esce.

**Aggiungi e togli bot, riavvia arena**: client e server hanno due console, quindi `TQ3ServerCvarMirror` copia in quella del client `sv_running` e, a server acceso, `bot_enable` e `g_gametype` (solo quando cambiano sul server), e `map_restart` e `clientkick` della console del client passano a quella del server come `addbot` (`clientkick <n>` e' `SV_KickNum_f`: il giocatore del processo non si caccia; il rifiuto si stampa sulla console del programma, il C lo manda come `print` a tutti).

**Voci del menu principale non servite**: i server di Internet: `globalservers` scrive `globalservers: no master server is asked (not supported): ...` (con meno di due argomenti l'uso del C) e non manda nulla; il programma va avanti. Filmati e mod: vedi "I filmati" e "Le mod".

Differenze dal C: le altre variabili del server non si vedono dal client; il menu principale, la schermata di connessione, la lista dei server in LAN, le demo (vedi "Le demo"), i filmati, le mod e la cd key non sono provati (una chiamata di `ui` che l'host non serve ferma il programma; di quelle dell'interfaccia manca solo `UI_CM_LOADMODEL`, che neanche il C serve); `devmap` non c'e'; chiudendo il menu i tasti tenuti non vengono rilasciati (`trap_Key_ClearStates` nel C manda il rilascio: qui un W tenuto continua a camminare finche' non lo si lascia); le combinazioni con Ctrl non danno il carattere di controllo (Ctrl+A, Ctrl+E nei campi); il conteggio `cgame N frames` del riepilogo comprende i ridisegni a menu aperto; gli eventi della finestra vanno a `ui` dopo la procedura della finestra, una volta per giro.

### La console

Come `Console_Key` e i `Field_*` di `cl_keys.c`: il tasto si riconosce dallo **scan code** (0x29, quello di `win_wndproc.c`), non dal carattere, quindi vale su ogni tastiera. Aprire o chiudere svuota la riga. Si scrive con Backspace, Canc, frecce, Home e Fine (solo inserimento, 255 caratteri). **Invio** stampa `]<riga>` e la esegue: con `\` o `/` davanti e' un comando della console del client (quelli di `cgame`, poi il server: `/kill`, `/say ciao`, `/team s`); senza, in partita e' **chat** (`cmd say <riga>`), fuori partita un comando. La console resta aperta. A console aperta tasti, tasti del mouse e rotella non arrivano al gioco (i rilasci si'), il mouse non muove e il comando utente porta `BUTTON_TALK`.

Si disegna la meta' alta con sfondo (`console`), linea rossa, le ultime righe stampate (fino a 13) e la riga di input con i caratteri `gfx/2d/bigchars`, sopra il fotogramma di `cgame`. **Storico** (`historyEditLines`): le ultime 32 righe eseguite (un Invio a vuoto in partita no), con freccia su/giu', Ctrl+P/Ctrl+N o Maiusc+rotella; la riga torna col suo cursore e con la barra messa davanti fuori partita; resta anche chiudendo la console. Come nel C, freccia su senza storico svuota la riga, e dopo 32 righe freccia giu' oltre la piu' nuova mostra la piu' vecchia.

**Scorrimento** (`Con_PageUp`/`Con_PageDown`/`Con_Top`/`Con_Bottom`): PagSu/PagGiu' e rotella di due righe, sei con Ctrl+rotella; Ctrl+Home e Ctrl+Fine agli estremi. La vista tornata indietro ha sotto il testo una riga di `^` rosse, non si muove quando si stampa altro e resta dov'e' chiudendo la console. Come nel C, Ctrl+Home finche' l'anello non si e' riempito due volte mostra solo le primissime righe.

**Completamento** (`Field_CompleteCommand`): Tab completa la prima parola della riga sui nomi di comandi e variabili, senza distinguere le maiuscole. Con una sola corrispondenza la riga diventa `\nome ` (o `\nome` seguito dagli argomenti gia' scritti); con piu' d'una diventa la parte comune e l'elenco viene stampato nella console (`]\parte`, poi un nome per riga). **`clear`** (`Con_Clear_f`), anche con **Ctrl+L**, svuota il testo e torna in fondo; come nel C il testo successivo riparte dalla colonna in cui era la riga in corso.

**Incolla** (`Field_Paste`, `Sys_GetClipboardData`): **Ctrl+V** o **Maiusc+Ins** mettono al cursore il testo degli appunti (`CF_TEXT`, code page ANSI) come se fosse battuto, senza eseguirlo. Come nel C: il testo si ferma al primo a capo o backspace dopo la prima parola; la riga resta di 255 caratteri; i byte da 128 in su (lettere accentate) si perdono, perche' `char` ha il segno, anche se battute entrano; `` ` `` e `~`, che da tastiera non entrano, incollati entrano; tabulazioni e altri controlli si ignorano. Un Ctrl+V (carattere 22) dentro gli appunti nel C richiamerebbe l'incolla senza fine: qui si ignora. Gli appunti sono `IClipboardText` (`Framework\Sistema\Platform`), passati dal solo `Quake3Server.dpr`.

**`exec`** (`Cmd_Exec_f`, gia' in `Framework\Base\Console`): `exec nome` (o `+exec server.cfg`) legge il file dalla cartella del gioco (`baseoa`, `fs_game`, i `.pk3`), aggiunge `.cfg` se manca l'estensione e inserisce il testo in testa al buffer; vale per la console del server e per quella del client. All'avvio della finestra girano `default.cfg` e `autoexec.cfg` (vedi "Bind e file di configurazione"); senza finestra nessun `.cfg`.

**Restano fuori**: sovrascrittura, colori `^x` nella riga di input, animazione di discesa e scritta di versione.

**Testo stampato** (`CL_ConsolePrint`, `Con_DrawSolidConsole`, `Con_DrawNotify` di `cl_console.c`): tutto quello che va sul terminale entra anche in un anello di 420 righe di 78 caratteri (a capo tra le parole, codici `^0`..`^7` come colore della cella, byte da 128 in su sempre bianchi come nel C con `char` col segno). A console chiusa le ultime 4 righe (l'ultima e' di solito quella vuota dopo l'a capo) si vedono in alto per `con_notifytime` secondi (3; cvar della console del client). Le righe in alto si azzerano quando `cgame` parte (`CL_InitCGame`) e quando la console si apre o si chiude. Chat, morti e risposte del server le stampa `cgame` con `CG_PRINT` e non le disegna altrove (la chat di squadra va anche nel riquadro di `cgame` solo con `cg_teamChatHeight` diverso da 0, come nel C; non verificato sul `cgame` di OpenArena, di cui non c'e' il sorgente). Con la finestra l'eco `broadcast:` del server e' spento (nel C c'e' solo sul dedicato): quei messaggi compaiono una volta, da `cgame`, anche sul terminale.

Differenze dal C: `exec` scritto nella console della finestra gira nella console del **client**: i `set` di un file cambiano le variabili del client e non quelle del server (`g_gametype`, `sv_maxclients`), `map`, `map_restart` e `clientkick` arrivano invece alla console del server, mentre `kick` per nome e gli altri comandi del solo server vanno al server come comandi del giocatore, che li rifiuta (per il server si usa `+exec` sulla riga di comando; nel C la console e' una). Tab e l'elenco delle corrispondenze vedono solo i comandi e le variabili della console del client (compresi quelli di `cgame`): client e server hanno due console, mentre nel C l'elenco e' uno e completa anche `map`, `status` e le `sv_*` del server dello stesso processo; `clear` c'e' solo con `-glwindow`; Esc chiude la console (nel 1.32 apre il menu sopra la console); il carattere del tasto della console non entra mai nella riga; il cursore del mouse resta catturato (Alt+Tab lo libera); `cgame` non vede `KEYCATCH_CONSOLE`; il conteggio `stretch pics` del riepilogo comprende i caratteri della console. La console e le notifiche si disegnano solo quando si disegna un fotogramma (uno snapshot nuovo di `cgame`, o ogni giro con un menu aperto): durante il caricamento, o se gli snapshot si fermano, non si vedono e non si aggiornano.

## Le demo

Il formato e' `.dm_68` di Quake III (`cl_main.c`), uguale per le `.dm_70` e `.dm_71` di OpenArena: per ogni messaggio del server il numero di sequenza, la lunghezza e i byte dopo l'intestazione del netchan; due `-1` in fondo. I comandi stanno sulla console del client (con `-cgame`; senza, su quella del programma). Vogliono `-cgame` per vedere qualcosa.

| Comando | Effetto |
|---|---|
| `record [nome]` | registra la partita in corso in `fs_homepath\<gioco>\demos\<nome>.dm_<com_protocol>` (`.dm_68` di default) (senza nome `demo0000` ... `demo9999`, il primo libero). Scrive il gamestate del momento e chiede al server uno snapshot senza delta, dal quale scrive i messaggi. Fuori da una partita: `You must be in a level to record.` |
| `stoprecord` | chiude il file. Lo fanno anche `disconnect`, `connect`, `demo` e la fine del programma; un cambio di mappa no |
| `demo <nome>` | chiude la partita e riproduce `demos/<nome>.dm_NN` (dai `.pk3` o da `fs_homepath`) provando 66, 67, 68, 70 e 71 nell'ordine di 1.32 con `com_protocol` 68 (il default) e con `com_protocol` prima negli altri casi (`CL_WalkDemoExt` di ioquake3); il nome puo' avere l'estensione, e con una di queste cinque la demo si apre qualunque sia `com_protocol`. Anche `+demo nome` sulla riga di comando |

Si esce con `disconnect`, la voce del menu o, con la finestra e senza menu aperti, un tasto qualsiasi (tasti speciali esclusi, come `F1`) o il tasto sinistro: si torna al menu principale. A fine demo gira `nextdemo`. Con `timedemo 1` ogni fotogramma vale 50 ms di server, il giro non ha limite e alla fine si scrive `N frames, T seconds: F fps`. Il menu "Demos" di `ui` elenca i file con la variabile `protocol` (= `com_protocol`: 68 di default, quindi le `.dm_70` di OpenArena non sono nel menu e si aprono con `demo nome` o `demo nome.dm_70`, come nel C).

```
Quake3Server.exe -fs_basepath <openarena-0.8.8> -fs_homepath <cartella> -cgame -glwindow +set g_synchronousClients 1 +map oa_dm1 +addbot Sarge 3
\record prova     (nella console della finestra, poi \stoprecord)
\demo prova
```

Differenze dal C: `record` durante una demo e' rifiutato (il C scrive un file col solo gamestate); non c'e' la scritta `RECORDING nome: Nk` in alto; non ci sono `cl_freezeDemo`, `cl_avidemo`, `activeAction` e il ciclo delle demo del menu (`d1`); un messaggio illeggibile o un errore di `cgame` chiude la demo e il programma va avanti; senza finestra la demo scorre a `sv_fps` (un giro per frame del server) e non c'e' `disconnect`.

**Demo vere** (2026-12-15): le 11 demo dei `.pk3` di OpenArena 0.8.8 (`boomtest.dm_68` di `missionpack`, nove `.dm_70` di OpenArena 0.8.0, `demo088-test1.dm_71`) sono lette dal parser con gli stessi stati del vero `cl_parse.c` di 1.32 (`Tests\Data\Net\demos`, `TTestQ3RealDemos`), e il programma senza finestra riproduce `demo088-test1` fino in fondo in `timedemo` (`TTestQ3Reach`). Con la finestra: prova a mano M1.

## I filmati

Solo con `-cgame -glwindow`. `cinematic <file> [1|2]` (`CL_PlayCinematic_f`, console del client; il menu **Cinematics** di `ui` manda `disconnect; cinematic <nome>.RoQ`) riproduce un RoQ (`video/<file>` se il nome non ha barre) su tutta la finestra: il decoder e il player sono `Framework\Formati\Cinematic` dietro `TQ3RoqCinematics` (`IdTech4\Q3Host`), la sessione e' `TQ3CinematicSession` (`Cinematic.Session`), il disegno e' `RE_StretchRaw` di `IdTech4\Q3Render` (texture di appoggio per maniglia, `GL_RGB8` lineare e fermata ai bordi, quad con mezzo texel di margine, luce di identita'), l'audio va a `S_RawSamples` del suono del client (`TQ3CinematicAudio`). Con `1` (e per `demoEnd.RoQ` ed `end.RoQ`) il filmato resta sull'ultimo fotogramma, con `2` ricomincia. Partendo: `S_StopAllSounds`, il menu si chiude (`UIMENU_NONE`), la console si chiude. Mentre gira (`CA_CINEMATIC`) ha lo schermo: sopra si disegnano solo un menu aperto e la console. Un tasto (sotto 128) o il tasto sinistro, senza menu aperti, lo fermano e riaprono il menu principale; `disconnect` lo ferma. Alla fine, o fermato, gira il testo della variabile `nextmap` (il menu mette `ui_cinematics N`, che riapre il menu Cinematics) e la variabile si svuota. In OpenArena 0.8.8 c'e' un solo filmato, `video/idlogo.RoQ` (512x512, `pak6-misc.pk3`).

Differenze dal C: un file che c'e' ma non e' un RoQ non chiude il menu; un errore del file o del renderer (dimensioni non potenze di due: `ERR_DROP` nel C) e' stampato e ferma il filmato; il tempo e' l'orologio del programma, non `com_timescale`; dal 2026-12-18 `cgame` e `ui` usano la stessa tabella del comando (`Parts.Cinematics`, come la `cinTable` del C; senza finestra restano muti, `TQ3NullCinematics`); non c'e' il ridimensionamento a 256x256 delle schede con texture piccole (`readQuadInfo`).

## Le mod

Solo con `-glwindow`. Il menu **Mods** chiede `$modlist` (`FS_GetModList`, `TQ3ModList` di `IdTech4\Q3Host`): le cartelle di `fs_homepath` e `fs_basepath` con almeno un `.pk3`, senza `baseoa` e senza i nomi che cominciano col punto, ognuna con i primi 48 byte di `description.txt` (o il nome). Scegliendone una `ui` scrive `fs_game` nella console del client e manda `vid_restart`: se `fs_game` e' cambiato e non si e' in partita (`TQ3VideoRestart`), il ciclo finisce e `TQ3Application.Run` **riparte** con le sole righe `set`/`safe` della riga di comando piu' `set fs_game <mod>` (la finestra si chiude e si riapre, il suono si riapre, `q3config.cfg` e' quello della cartella della mod). In partita il cambio aspetta (una riga lo dice).

**Dal 2026-12-19 il cambio e' sul posto** (`TQ3GameFolderRestart`, `IdTech4\Quake3\DelphiDoom.Quake3.GameFolderRestart.pas`; in `Framework\Formati\Wad` `IGameFolderSelection`): fuori partita `vid_restart` con un `fs_game` nuovo fa la sequenza di `CL_Vid_Restart_f` del paragrafo seguente e, al posto di `FS_ConditionalRestart`, `FS_Restart` sul nuovo `fs_game` (lo stadio `FileSystem` del registro sullo stesso oggetto: chi tiene il file system lo tiene ancora, lo scrittore scrive in `fs_homepath\<mod>` perche' segue la cartella del file system); poi `default.cfg` deve esserci, altrimenti il file system torna alla cartella di prima con `Invalid game folder` (stampato e in `com_errorMessage`, che il menu principale mostra) e renderer e `ui` ripartono lo stesso, come dopo l'`ERR_DROP` del C; con una cartella diversa dall'ultima valida e senza `safe` va nel buffer `exec q3config.cfg` (quello della mod); `fs_game` si scrive anche nella console del server del processo (nel C la console e' una). Il riavvio del programma resta solo quando lo scrittore finirebbe nei dati del gioco (`TQ3WriteFolder`) o senza registro. Differenze dal C: in partita il cambio aspetta ancora (il C lo fa al `vid_restart`; qui `cgame` e `qagame` della partita resterebbero sulla lista vecchia); il ripristino della cartella di prima scrive `fs_game` (il C di 1.32 scrive per errore una cvar `fs_gamedirvar` e finisce in `ERR_FATAL`; ioquake3 scrive `fs_game`); `HasMainMenu` si legge una volta (con `baseoa` sempre nella lista `vm/ui.qvm` non puo' sparire); dopo `exec q3config.cfg` non si dimenticano i cambiamenti (come il C: `Com_WriteConfiguration` riscrive il file della mod).

## `vid_restart` e `snd_restart` sul posto

Solo con `-glwindow` (2026-12-18). `vid_restart` senza cambiare `fs_game` (anche dal pulsante **Apply** del menu di sistema) ferma e riavvia **sugli stessi oggetti** ui, cgame e il renderer, come `CL_Vid_Restart_f`, senza uscire dalla partita: lo fa uno stadio del ciclo dopo i messaggi della finestra (il comando prende solo nota). Ordine: `S_StopAllSounds`; arresto di ui, cgame, renderer; `vdr` al server; i riferimenti di ui e cgame ai pak dimenticati; il file system ripartito se il feed del gamestate e' cambiato (`FS_ConditionalRestart`); `cl_paused 0`; avvio di renderer, ui e (in partita) cgame; `cp` al server. Il gamestate e gli snapshot restano al client: la partita prosegue, il server puro non rimanda il gamestate. `snd_restart` chiude e riapre l'uscita audio (`S_Shutdown`, `S_Init`) e poi fa `vid_restart`. Il file system riparte anche, da solo, quando un gamestate porta un feed nuovo (un server altrove, una mappa nuova): la lista dei pk3 si rifa sullo stesso oggetto e, con un server puro, i suoi pak tornano in testa. **Il renderer** (2026-12-18, notte) rifa' davvero le sue tabelle sullo stesso oggetto (`IQ3RenderRestart` di `IdTech4\Q3Render`): l'arresto lascia cadere il frame e cancella le texture (`R_DeleteTextures`), l'avvio rilegge `r_picmip`, `r_overBrightBits`, `r_intensity` e `r_gamma` (`TQ3RendererCvars`, `R_Register`: un valore latch come `set r_picmip 0` vale da qui; nel C anche dalla mappa successiva, perche' il C rifa' il renderer a ogni gamestate, e `r_gamma` si riapplica gia' al frame dopo il cambio: qui solo con `vid_restart`) con i limiti che `R_SetColorMappings` riscrive nelle cvar, e rifa' immagini, shader (gli script si rileggono), modelli, skin, tabella degli shader e deposito delle texture; il mondo torna quando cgame lo ricarica. La finestra e il contesto restano e la finestra cambia misura (`r_mode`, `r_fullscreen`, sotto "Modo video e rampa gamma"), e i numeri delle texture non si ridanno (il C li ridà da capo). Registro dei servizi e contatori: `Parts.Restarts` (`IQ3RestartRegistry`); dettaglio e differenze dal C: `docs\QUAKE3_CENSIMENTO.md` par. 11, voce "2026-12-18 (sera)".

Differenze dal C: il C riavvia sul posto file system, renderer, suono, `ui` e `cgame` (`CL_Vid_Restart_f`, `FS_ConditionalRestart`), anche in partita; qui riparte il programma (le righe `map`, `connect`, `demo`, `exec` della riga di comando non si ripetono e `-frames` riconta da capo); il percorso `fs_cdpath` non c'e'; l'ordine e' quello di `Sys_ListFiles` di Windows del 1.32 (dal nome piu' grande), il gioco di base escluso e' `baseoa` (`com_basegame` di ioquake3) e non `baseq3`.

## Modo video e rampa gamma (#286)

- Cvar `r_mode` (3; tabella di `tr_init.c`, -1 = `r_customwidth` x `r_customheight`), `r_fullscreen`, `r_ignorehwgamma`, latched: valgono all'avvio e a `vid_restart`. La finestra e il contesto OpenGL restano, cambia la loro misura; `glconfig` (misure, aspetto, `isFullscreen`, `deviceSupportsGamma`) va a `cgame` e `ui`, console e filmati si scalano da 640 x 480.
- Schermo intero: finestra senza bordo sopra il monitor (il modo del display non cambia, quindi le misure sono quelle del monitor e non di `r_mode`); la rampa gamma e' quella di `win_gamma.c` (`Video.GammaControl`), rimessa all'uscita e tornando in finestra.
- Differenze dal C: `r_fullscreen` parte da 0 (nel C 1); non c'e' il limite di Windows 2000 sulla rampa ne' il ramo 3dfx; la rampa resta se si passa a un'altra applicazione.
- **Mai eseguito sullo schermo vero**: `Screen.Gl` (`SetMode`, `GetDeviceGammaRamp`, `SetDeviceGammaRamp`); le prove usano uno schermo finto (`docs\PROVE_A_MANO.md`, M1).

## Joystick (#286)

- Il joystick di `win_input.c` (`IN_StartupJoystick`, `IN_JoyMove`), solo con `-glwindow`: cvar `in_joystick` (0, latched), `joy_threshold` (0.15), `in_joyBallScale` (0.02), `in_debugjoystick`; `in_restart` lo riavvia (e applica `in_joystick`). Si cerca il primo joystick valido di `joyGetNumDevs`, si stampano le sue caratteristiche come nel C.
- A ogni giro, prima dei messaggi della finestra: i pulsanti sono i tasti `JOY1`..`JOY32`; i primi quattro assi (X, Y, Z, R) oltre la soglia e il cappello (solo le quattro direzioni) sono `LEFTARROW`, `RIGHTARROW`, `UPARROW`, `DOWNARROW` e `JOY16`..`JOY27` (`joyDirectionKeys`); con sei assi il quinto e il sesto (trackball) muovono il mouse. I tasti seguono la strada di quelli della finestra (console, chat, menu, `cgame`, bind); le frecce sono quelle della tastiera, gli altri hanno un tasto virtuale fuori da 0..255 (`TQ3KeyNumbers.VirtualKeyOf`).
- Differenze dal C: `in_restart` riavvia solo il joystick (non il mouse); i tasti `JOYn` non contano in `TQ3InputState` (che conta i tasti virtuali: per esempio `anykeydown`), le frecce del joystick si'. Come nel C a 32 bit nessun `SE_JOYSTICK_AXIS`: `CL_JoystickMove` non c'e'.
- **Mai provato con un joystick vero**: `Joystick.Windows` (`joyGetPosEx`, `joyGetDevCaps`) lo nomina solo `Quake3Server.dpr`; i test usano `TQ3FakeJoystickSystem` (`docs\PROVE_A_MANO.md`, M1).

## Suono

Solo con `-cgame -glwindow`: **effetti sonori** di `cgame` (armi, passi, oggetti, voci, suoni continui) e **musica di sottofondo** (`S_StartBackgroundTrack`: l'intro e poi il ciclo, dai `.pk3`, `.wav` o `.ogg`). Il sistema e' `TQ3SoundSystem` di `Framework\Audio` (`snd_dma.c`, `snd_mix.c`) dietro `TQ3SoundSystemAdapter` di `Q3Host`; i `.wav` si leggono dai `.pk3` con il lettore di `Framework\Audio\Formati\Sound`. Il dispositivo vero (`TGameHostWinPcmOutput` di `Framework\Sistema\GameHost`, waveOut; la sua unit e' GPL v3 o successiva) lo nomina **solo `Quake3Server.dpr`**: senza un'uscita data a `TQ3Application.Run` nulla suona (e' cosi' nei test).

| Cvar (console del client) | Significato |
|---|---|
| `s_initsound` | 1; con 0 il suono non si apre (`S_Init`). Si legge una volta all'avvio: riga di comando (`+set s_initsound 0`) o `autoexec.cfg` |
| `s_volume` | 0.8 (archive) |
| `s_doppler`, `s_mixahead`, `s_mixPreStep` | 1, 0.2, 0.05 (archive) |
| `s_musicvolume` | 0.25 (archive); come nel C il volume si assesta a due terzi del valore, e da 0 le prime frazioni di secondo di un brano si sentono piano |
| `s_separation`, `s_khz` | registrate come nel C, qui senza effetto |

**Musica.** `TQ3BackgroundTrack` di `Framework\Audio` (le tre funzioni di `snd_dma.c`) sta dietro `IQ3BackgroundMusic` del sistema sonoro e a ogni frame riempie con `S_RawSamples` lo spazio libero dell'anello (16384 coppie). `cgame` la avvia dalla configstring `CS_MUSIC` della mappa; nella console della finestra `music <file> [ciclo]` la avvia a mano (con un nome solo suona una volta). Un nome senza estensione vale `.wav`; se il `.wav` non c'e' si cerca `.ogg` e viceversa (come i codec di ioquake3). Un brano che manca scrive `WARNING: couldn't open music file ...` e il gioco prosegue. Differenze dal C: il file si legge e si decodifica **tutto** all'avvio del brano (resta in memoria l'ultimo, cosi' un ciclo non si ridecodifica; il primo passaggio dall'intro al ciclo si'), gli 8 bit stereo sono senza segno. In OpenArena 0.8.8 le mappe chiedono brani (`sonic*`, `fla22k_*`) che non sono nei `.pk3`: ci sono solo `music/OA01.ogg` ... `OA14.ogg`.

Differenze dal C: `TQ3PcmSoundDevice` fa le veci del buffer di DirectSound (64 KB, 22050 Hz stereo 16 bit) e legge a 44100 Hz suonando ogni frame due volte; la coda di waveOut aggiunge circa 90 ms di latenza; cio' che e' stato letto torna a zero, quindi un ciclo fermo (caricamento di un livello) si sente come silenzio e non come l'ultimo secondo e mezzo ripetuto. `S_Update` gira una volta per giro (`com_maxfps`). Al cambio di livello `S_DisableSounds` e `S_BeginRegistration`; il primo suono registrato e' `sound/feedback/hit.wav` (handle 0, come nel C). Senza scheda audio una riga lo dice e il gioco prosegue. Non ci sono i comandi `play`, `s_list`, `s_info`, `s_stop`.

## Cosa fa

- **Ciclo `Com_Frame`** (`TQ3DedicatedLoop`) col tempo reale: aspetta (dorme, non gira a vuoto) finche' e' passato un giro (senza finestra un frame del server, `1000 / sv_fps`, `SV_FrameMsec` come ioquake3; con la finestra `1000 / com_maxfps`), esegue il buffer dei comandi, passa i millisecondi da `Com_ModifyMsec` (avviso `Hitch warning` oltre 500 ms, taglio a 5000 per un dedicato) e fa girare gli stadi: client, pacchetti del server, `SV_Frame`, pacchetti per il client. Il tempo e' `IQ3Clock` (sopra `IClock` di `Framework\Base\Clock`; in produzione le sorgenti di Windows e un timer da 1 ms, nei test `TManualClock`, il cui `Sleep` fa avanzare l'orologio).
- **Console su stdout** (`TQ3ConsoleOutput`): `Com_Printf` del server, del gioco e della botlib (con i codici colore `^1` tolti, come `Q_CleanStr`) e, come un server dedicato, l'eco dei `print` mandati a tutti (`broadcast: print "Major entered the game\n"`).
- **Comandi del server** (`TQ3ServerCommands`): `map`, `devmap`, `spmap`, `spdevmap`, `map_restart`, `status`, `kick`, `clientkick`, `serverinfo`, `systeminfo`, `dumpuser`, `say`, `heartbeat`, `quit` (le stampe sono quelle di `sv_ccmds.c`: `TQ3OperatorCommands` di `Q3Host`). Tutto il resto (`addbot` e gli altri comandi del gioco) e' una riga che nessuno prende e che `TQ3UnhandledCommands` manda a `qagame` come `GAME_CONSOLE_COMMAND`, come `SV_GameCommand`.
- **Un client senza schermo** (`TQ3DummyClient`): sul filo in memoria (`TNetLoopbackPair`, nessun socket) fa `getchallenge`, `connect` con le info utente compresse, prende il gamestate (a frammenti) e gli snapshot dal parser dei messaggi e a ogni frame manda un usercmd: con `-glwindow` quello di tastiera e mouse (`TQ3InputState` raccoglie gli eventi della finestra, `TQ3CursorMouseLook` il moto del cursore, `TQ3UserCmdBuilder` fa il `CL_CreateCmd`), altrimenti uno che cammina avanti e gira, cosi' c'e' un giocatore e i bot hanno qualcuno da vedere. Suono e cgame solo con `-cgame` (il suono solo con la finestra).
- **cgame nel client** (`-cgame`): `TQ3ClientGame` di `Q3Host` (la parte di `cl_cgame.c`: `CL_InitCGame`, `CL_CGameRendering`, `CL_ShutdownCGame`) guidato da `TQ3ClientGameDriver` (un avvio per gamestate, un disegno per snapshot valido nuovo). Il client ha una console sua (cvar e comandi), come un client in un altro processo: i comandi che cgame registra (`addbot`, `say` ...) non coprono quelli del server. La mappa viene dal `mapname` del server info del gamestate. Differenze dal C: senza finestra, col server dello stesso processo, il tempo di un frame e' quello dell'ultimo snapshot (con la finestra e' `cl.serverTime`, vedi "Il ritmo del giro"); i comandi della console del client che `cgame` non prende vanno al server come comandi affidabili (`CL_ForwardCommandToServer`; `cmd` e' `CL_ForwardToServer_f`), senza passare dal `SV_GameCommand` del server dello stesso processo; `cgame` non riceve `CG_KEY_EVENT` ne' `CG_MOUSE_EVENT`.
- **Il renderer di cgame**: `TQ3HostRendererAdapter` di `IdTech4\Q3Render` (`TQ3RenderFactory.CreateRenderingHostRenderer`, fase R1; `TQ3ClientGameDriver` apre e chiude il frame con `IQ3RenderFrames` attorno a ogni disegno, `TQ3GlCallCounter` conta le chiamate GL senza tenerle; le chiamate 2D di `CG_INIT` si disegnano col primo frame, perche' `SCR_UpdateScreen` non fa nulla) sopra `TQ3RecordingRenderer` di `Q3Host`, che continua a dare gli handle e a contare le chiamate; le tabelle (`IQ3RenderSystem`) leggono gli stessi `.pk3` del server. Rispetto al solo registratore cambiano alcune risposte (`RegisterModel` da' 0 per un modello che non si carica, `RegisterSkin` da' 0 per una skin senza superfici, `RegisterShader` da' 0 per una shader difettosa, `ModelBounds` anche dell'handle 0, `LerpTag`, `InPVS`). Il riepilogo finale elenca una volta ciascuno i modelli chiesti e non trovati (`Quake3Server: N models not found: ...`). Gli avvisi dell'adattatore e del renderer (un mondo, un modello o un JPEG che non si leggono) vanno sulla console con `TQ3ConsoleLogSink`; un'immagine che manca o un TGA difettoso (il C: `ERR_DROP`) non fermano il programma: l'immagine risulta mancante e la shader difettosa, senza avviso. Lo stadio del client gira con le eccezioni della FPU mascherate (`TQ3FloatMask`), come il C.
- **La finestra** (`-glwindow`): `IQ3Screen` (`Screen.Intf`), con `TQ3GlScreen` (`Screen.Gl`: finestra di `Framework\Sistema\GameHost`, GPL v3 o successiva, e contesto WGL di `Q3Render`) che **solo `Quake3Server.dpr`** passa a `TQ3Application.Run`: senza un opener la factory rifiuta l'opzione, quindi i test non possono aprire finestre. Le chiamate del backend vanno al contesto (e restano contate), dopo ogni frame si fa `SwapBuffers`, i messaggi della finestra si leggono a ogni giro del ciclo (uno per frame del server). La tastiera e il mouse arrivano come eventi della finestra; la factory passa al `TQ3ScreenOpener` chi li raccoglie e lo schermo da' il mouse (`GetMouseLook`). Durante il caricamento della mappa (primo frame, diversi secondi) i messaggi non si leggono e Windows puo' dire "non risponde". Le texture le crea `TQ3GlTextureStore` di `Q3Render` al primo disegno (il primo fotogramma e' piu' lento) e si cancellano al cambio di mappa. In finestra l'overbright e' 0 come nel C (luce di identita' 1, lightmap con shift 2: `Q3Render\README.md`, 'R2, quarto passo'); senza finestra resta 1. **Luminosita'**: `+set r_gamma 1.5` (0.5..3, predefinito 1, cvar archive: finisce in `q3config.cfg` quando il file si riscrive) schiarisce i texel delle texture e `r_intensity` (almeno 1) quelle con mipmap; si leggono una volta all'avvio (un cambio dalla console vale dal prossimo avvio). Differenza dal C: su una scheda con rampa gamma il C cambia la rampa dello schermo intero di Windows, anche in finestra; qui lo schermo non si tocca (percorso del C senza rampa), quindi le lightmap non cambiano.
- **Composition root** `TQuake3Factory.CreateDedicatedServer` (l'unico posto che conosce le classi concrete): console con `TQ3ConsoleInfoWriter`, file system su disco con `PakExtension = '.pk3'`, `TQ3SourceHandles` (la tabella dei sorgenti per il precompilatore della botlib), `TQ3Server` con `UnalignedBlockCopy` (OpenArena gira su ioquake3), `TQ3ServerNetwork`, il client, il ciclo. `TQ3DedicatedServer` possiede i pezzi e li libera nell'ordine che funziona.

## Mappa dal C

| C | Pascal |
|---|---|
| `Com_Frame`, `Com_ModifyMsec` (`common.c`) | `TQ3DedicatedLoop.RunFrame`, `ModifyMilliseconds` |
| `Com_ParseCommandLine`, `Com_AddStartupCommands`, `Com_StartupVariable` | `TQ3CommandLine`, `TQuake3Factory` (le righe `set` prima del server) |
| `Com_Printf`, `Q_CleanStr` | `TQ3ConsoleOutput` |
| `SV_KickNum_f`, `SV_GetPlayerByNum` | `TQ3ServerCommands.ClientKick` |
| `sv_running` e le variabili del server lette dai menu | `TQ3ServerCvarMirror` |
| `SV_Map_f`, `SV_MapRestart_f`, `SV_Status_f`, `Com_Quit_f` | `TQ3ServerCommands` |
| `SV_BotInitCvars` (`sv_bot.c`) | `TQ3BotCvars.Register` |
| `Sys_Milliseconds`, `Sys_Sleep` | `IQ3Clock`, `TQ3ClockAdapter` |
| `CL_Connect_f`, `CL_CheckForResend`, `CL_WritePacket` | `TQ3DummyClient` sopra `TQ3ClientNetwork` |
| `CL_KeyEvent`, `Key_ClearStates` (`cl_keys.c`) | `TQ3InputState` |
| `CL_CreateCmd`, `CL_AdjustAngles`, `CL_CmdButtons`, `CL_KeyMove`, `CL_MouseMove` (`cl_input.c`) | `TQ3UserCmdBuilder` |
| le cvar di input di `CL_Init` | `TQ3InputCvars` |
| `IN_CenterView` | `TQ3CenterViewCommand` e `TQ3UserCmdBuilder` |
| `CL_KeyEvent` (i bind), `CL_AddKeyUpCommands`, `Key_ClearStates`, rotella di `MainWndProc` | `TQ3KeyBindings` |
| `MapKey`, `s_scantokey` | `TQ3KeyNumbers` |
| `Key_Bind_f`, `Key_Unbind_f`, `Key_Unbindall_f`, `Key_Bindlist_f` | `TQ3BindCommands` sopra `TQ3ClientKeys` (`Q3Host`) |
| `kbutton_t`, `IN_KeyDown`, `IN_KeyUp`, `CL_InitInput` | `TQ3KeyButton`, `TQ3ButtonSet` |
| le righe `exec` di `Com_Init` | `TQ3StartupConfig` |
| `Com_WriteConfiguration`, `Com_WriteConfigToFile`, `Com_WriteConfig_f`, `Key_WriteBindings` | `TQ3ConfigWriter` |
| `Com_SafeMode` | `TQ3CommandLine.IsSafeCommand` |
| `CL_GameCommand` | `TQ3ClientGame.ConsoleCommand` |
| `CL_KeyEvent` (tasto della console), `CL_CharEvent`, `Console_Key` | `TQ3ConsoleInput` |
| `field_t`, `Field_CharEvent`, `Field_KeyDownEvent`, `Field_VariableSizeDraw` | `TQ3ConsoleField` |
| `Con_DrawSolidConsole`, `Con_DrawNotify`, `Con_DrawInput`, `SCR_DrawSmallChar` | `TQ3ConsoleDrawer` sopra `TQ3ConsoleHostCanvas` |
| `CL_ConsolePrint`, `Con_Linefeed`, `Con_ClearNotify`, `Con_PageUp`/`PageDown`/`Top`/`Bottom` | `TQ3ConsoleScrollBuffer` (riceve il testo da `TQ3ConsoleOutput`) |
| `Field_Paste`, `Sys_GetClipboardData` | `TQ3ConsoleField.Paste`, `IClipboardText` (`TWindowsClipboardText`) |
| `Cmd_Exec_f`, `FS_ReadFile` | `TQ3StandardCommands.Exec`, `TQ3GameFileSystem`, `TQ3DeferredFiles` |
| `historyEditLines` e i tasti dello storico (`Console_Key`) | `TQ3ConsoleHistory`, `TQ3ConsoleInput` |
| `Field_CompleteCommand` (`common.c`), tasto Tab | `TQ3ConsoleCompleter` sopra `TQ3FieldCompleter` (`Framework\Base\Console`) |
| `Con_MessageMode_f` ... `Con_MessageMode4_f`, `Message_Key` | `TQ3ChatInput` |
| `VM_Call( cgvm, CG_CROSSHAIR_PLAYER )`, `CG_LAST_ATTACKER` | `IQ3ClientGame.CrosshairPlayer`, `LastAttacker` (`IdTech4\Q3Host`) |
| `Field_CharEvent`, `Field_KeyDownEvent` (i tasti che modificano la riga) | `TQ3FieldKeys` |
| `Con_DrawNotify` (riga di chat), `SCR_DrawBigString` | `TQ3ConsoleDrawer` |
| `Con_Clear_f`, Ctrl+L | `TQ3ConsoleScrollBuffer.Clear`, `TQ3ConsoleInput` |
| `CL_ForwardCommandToServer`, `CL_ForwardToServer_f` | `TQ3CommandForwarder` |
| `IN_Win32Mouse` (`win_input.c`) | `TQ3CursorMouseLook` |
| `S_Init`, `S_BeginRegistration`, `S_Update` e `cls.framecount`, `S_DisableSounds`, `S_Shutdown` | `TQ3ClientSound`, `TQ3ClientSoundClock` |
| `SNDDMA_Init`, `SNDDMA_GetDMAPos` (`win_snd.c`) | `TQ3PcmSoundDevice` |
| `FS_ReadFile` dei suoni | `TQ3PakSoundFiles` |
| `CL_InitCGame`, `CL_CGameRendering`, `CL_ShutdownCGame` | `TQ3ClientGame` (`IdTech4\Q3Host`), `TQ3ClientGameDriver` |
| `SCR_UpdateScreen`: `RE_BeginFrame`, `RE_EndFrame` | `TQ3ClientGameDriver` con `IQ3RenderFrames` (`IdTech4\Q3Render`) |
| `CL_InitUI`, `CL_ShutdownUI`, `UI_GameCommand` | `TQ3ClientUi` (`IdTech4\Q3Host`) |
| `CL_MapLoading`, `CL_Disconnect_f`, `SV_Map_f` (`spmap`), "if disconnected, bring up the menu" | `TQ3LocalGame`, `TQ3ClientGameDriver` |
| `SV_Shutdown` | `TQ3Server.Shutdown`, `TQ3ServerNetwork.Farewell` (`IdTech4\Q3Host`) |
| `NET_OpenIP` | `TQ3NetListener` |
| `CL_Connect_f`, `CL_Reconnect_f`, `CL_Disconnect`, `CL_CheckTimeout` | `TQ3RemoteSession` |
| `CL_SetCGameTime`, `CL_FirstSnapshot`, `CL_AdjustTimeDelta` | `TQ3ClientServerTime` (`IdTech4\Q3Host`) sotto `TQ3RemoteServerLink` |
| `FS_FOpenFileWrite`, `FS_FOpenFileAppend` di `qagame`, `cgame`, `ui` | `TQ3GameHostFiles` con `IGameFileWriter` (`Framework\Formati\Wad`) |
| `CL_LocalServers_f`, `CL_Ping_f`, `CL_ServerInfoPacket`, `CL_GetPing` | `TQ3ServerBrowser`, `TQ3PingList` e `TQ3LanServers` (`IdTech4\Q3Host`) |
| `CL_GlobalServers_f` (solo l'uso e un avviso, nessun master server) | `TQ3ServerBrowser.GlobalServers` |
| `com_protocol`, `PROTOCOL_VERSION`, `demo_protocols`, `CL_WalkDemoExt` di ioquake3 | `TQ3ProtocolProfile` (`IdTech4\NetQ3`), `TQuake3Factory.ProtocolOf`, `TQ3DemoSession` |
| `SVC_Info`, `SVC_Status` | `TQ3ServerQueries` (`IdTech4\Q3Host`) |
| `CL_KeyEvent`, `CL_CharEvent`, `CL_MouseEvent` verso `ui` | `TQ3MenuInput` |
| `GetClientState` (`cl_ui.c`) | `TQ3MenuConnection` |
| `SV_CheckPaused` | `TQuake3Factory.IsPaused` |
| `SV_SendServerCommand` (eco del dedicato) | `TQ3Server.SendServerCommand` con `TQ3ServerSettings.EchoBroadcast` |
| `CL_PlayCinematic_f`, `SCR_RunCinematic`, `SCR_DrawCinematic`, `SCR_StopCinematic`, `RoQShutdown` (`alterGameState`) | `TQ3CinematicSession`, `TQ3ClientGameDriver.Cinematic` |
| `S_RawSamples` di `RoQInterrupt` | `TQ3CinematicAudio`, `TQ3ClientSound.RawSamples` |
| `RE_StretchRaw` | `IQ3RenderRawImage` (`IdTech4\Q3Render`) |
| `Con_Close` | `TQ3ConsoleInput.Close` |
| `FS_GetModList` | `TQ3ModList` (`IdTech4\Q3Host`) |
| `CL_Vid_Restart_f`, `FS_ConditionalRestart` (cambio di `fs_game`) | `TQ3VideoRestart`, `TQ3CommandLine.RestartCommands`, `TQ3Application.Run` |
| `CL_Vid_Restart_f`, `CL_Snd_Restart_f` (stesso `fs_game`), `CL_StartHunkUsers` | `TQ3VideoRestart.Frame`, `TQ3RestartRegistry` |
| `CL_ShutdownUI`/`CL_InitUI`, `CL_ShutdownCGame`/`CL_InitCGame`, `CL_ShutdownRef`/`CL_InitRef`, `S_Shutdown`/`S_Init` | `TQ3UiRestart`, `TQ3ClientGameRestart`, `TQ3RendererRestart`, `TQ3SoundRestart` (`TQ3ClientSound.Startup`) |
| `FS_ConditionalRestart`, `FS_Restart` (feed nuovo) | `TQ3FileSystemCondition`, `TQ3FileSystemRestart`, `TQ3DummyClient.FileSystemRestarter` |
| `CL_ResetPureClientAtServer`, `CL_SendPureChecksums` (di `vid_restart`) | `TQ3DummyClient.ResetPureAtServer`, `SendPureChecksumsNow` |

## Differenze dal C e cose non fatte

- **Luminosita'**: come nel C, i valori limitati (0.5..3, almeno 1) si riscrivono in `r_gamma` e `r_intensity` a ogni avvio del renderer, `r_intensity` e `r_picmip` sono `CVAR_LATCH` e tutto si rilegge con `vid_restart`; in finestra il gamma va nei texel e la rampa dello schermo non si tocca; con `r_fullscreen 1` il gamma va nella rampa (#286, sotto "Modo video e rampa gamma"). Dal 2026-12-18 r_picmip si legge da q3config.cfg e dalla riga di comando (prima valeva sempre 1) e, con r_overBrightBits, e' ARCHIVE: finisce in q3config.cfg.
- **Rete**: vedi "Rete" e "Il protocollo".
- **Input**: `bind`, le cvar di input e i file di configurazione solo con la finestra, il joystick con `+set in_joystick 1` (mai provato con uno vero); gli eventi non hanno il tempo, quindi un tasto di movimento lasciato durante il frame vale mezzo frame (il ripiego di `IN_KeyUp`); durante il caricamento Esc esce.
- **Rotella**: un comando ogni 120 di `WHEEL_DELTA`, la strada `WM_MOUSEWHEEL` di `win_wndproc.c`; un mouse o touch pad con scatti piu' piccoli non cambia arma.
- **`rcon`**: con `-listen` e `rconPassword` il server esegue i comandi dei datagrammi "rcon" e rimanda cio' che stampano (`TQ3RemoteConsole`, un datagramma ogni 500 ms); il client ha il comando `rcon` (`TQ3RconClient`). Differenze dal C: la partita nello stesso processo non ha un indirizzo, quindi vale `rconAddress`; `rconAddress` puo' essere IPv6 (su un secondo socket, aperto al primo comando). `killserver` si esegue dopo il giro dei comandi, quindi la risposta di `rcon` non porta le righe dello spegnimento. Mancano `banUser`/`banClient` (vogliono il server di autorizzazione, spento). Non ci sono (il menu principale e `disconnect` sono solo della finestra) i `.cfg` del server all'avvio, heartbeat ai master (il client chiede le liste: `globalservers`), tabelle e contesto del renderer rifatti da `vid_restart` e cambio di `fs_game` sul posto (vedi "`vid_restart` e `snd_restart` sul posto"), autorizzazione dei pure server di id (il server e' puro di default, `sv_pure 1`, e il client di un server puro cerca solo nei pk3 di `sv_paks`).
- Il Hitch warning e il taglio sono quelli del C per un dedicato, ma il primo frame conta dal momento in cui il ciclo e' creato (il C parte da `lastTime = 0`).
- `Sys_Sleep(1)` a ogni giro che non e' ancora un frame: il C del 1.32 gira a vuoto.
- I campi di `TQ3DedicatedParts` sono pubblici perche' la factory li riempie uno a uno e, se qualcosa fallisce, l'oggetto libera solo quelli fatti.

## Cosa manca per un client

Vedi `docs\QUAKE3_CENSIMENTO.md`, par. 11.

## `fs_game` del server e `servercache.dat` (issue #254)

- **Il client segue il `fs_game` del server** (`CL_SystemInfoChanged` e `FS_ConditionalRestart`): il server mette `fs_game` nella `systeminfo` (`CVAR_INIT | CVAR_SYSTEMINFO`, come `FS_Startup`); a ogni gamestate di un server in rete il client con la finestra, se il nome e' diverso, ferma ui, cgame e renderer, cambia cartella sul posto, riavvia renderer e ui ed esegue `q3config.cfg` della mod; cgame riparte dal gamestate. Differenze dal C: un nome che non e' una cartella semplice (`..`, `/`, `\`, `:`, `.`) e' ignorato; dove lo scrittore finirebbe nei dati del gioco il client resta dov'e' e lo dice; il client senza schermo (`-cgame` senza `-glwindow`) non segue; le altre variabili della `systeminfo` non si scrivono in blocco.
- **`servercache.dat`** (`LAN_LoadCachedServers`/`LAN_SaveServersToCache`): le liste globale, multiplayer e preferiti dei menu si leggono da `fs_homepath` (poi `fs_basepath`) e si scrivono solo in `fs_homepath`, col formato di 1.32 a 32 bit (parita' col C: `Tools\Verifica\254\cachegen.c`).

## Rete, ban e `game_restart` di ioquake3 (issue #295)

- Variabili di rete di ioquake3: `net_enabled` (3), `net_ip6` (`::`), `net_port6` (27960, con la ricerca della porta), `net_mcast6addr`, `net_mcast6iface`. Il socket IPv6 ha la sua porta (`+set net_port6 0` per farla scegliere a Windows).
- Comandi della console del server: `rehashbans`, `listbans`, `banaddr ip[/subnet] | numero [subnet]`, `exceptaddr`, `bandel`, `exceptdel`, `flushbans`; file `sv_banFile` (`serverbans.dat`) sotto `fs_homepath/<gioco>`, letto all'avvio. Un indirizzo bandito riceve `You are banned from this server.`.
- `localservers` cerca anche nel gruppo multicast IPv6 (`net_mcast6addr`), in cui entra ogni server che ascolta su IPv6.
- `game_restart [mod]` (`Com_GameRestart`): il programma riparte sul mod dato (vuoto: il gioco di base).
- Con `com_protocol 70`/`71` o con IPv6 il battito ai master segue ioquake3 (la porta scritta in `sv_master*` vale).
