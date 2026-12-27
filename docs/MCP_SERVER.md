# Server MCP per creare un gioco con un'intelligenza artificiale (issue #47)

Obiettivo della issue: un agente, con il solo server MCP, parte da una richiesta ("tre stanze, una chiave rossa, un'uscita"), produce un PWAD, lo avvia con il motore, legge immagini e log, corregge e consegna un WAD che il gioco scelto carica e che si puo' finire.

Questo documento e' il progetto: architettura, elenco degli strumenti, fette in ordine, decisioni (prese dall'utente il 2026-12-27, sezione 4). Le **fette 1, 2 e 3 sono fatte** (`defs_edit` con la 4), della **4 e' fatto `game_run`**, della **5 l'esempio guidato e' stato provato a mano** (`Strumenti\Mcp`, vedi sotto).

## 1. Architettura

```
client MCP (Claude Code, Claude Desktop, ...)
   | stdio: JSON-RPC 2.0, un messaggio per riga, UTF-8
DDMcp.exe  (Strumenti\Mcp, modulo Strumenti)
   TMcpStreamTransport  ->  TMcpServer  ->  IMcpToolRegistry  ->  IMcpTool (uno per unit)
                                                                    |
                                     IMcpWorkspace (percorsi)   IMcpWadLibrary (WAD)   IMcpNodeBuilder (fetta 2)
                                                                    |                     |
                                                    Framework\Formati\Wad     IdTech1\Glbsp (in memoria), IdTech1\Blockmap
```

- **Un eseguibile Delphi** che e' insieme lo strumento e il server: nessun runtime da installare, stessa build di tutto il repository (Win32 e Win64), stesse librerie dei giochi. Il protocollo sta in tre unit (`Transport`, `Server`, `Tool.Intf`): se cambia, si cambia li'.
- **Trasporto iniettato** (`IMcpTransport`): il programma usa gli handle di stdin/stdout come stream; i test un trasporto finto o stream in memoria. Un trasporto HTTP (Streamable HTTP di MCP) sarebbe una seconda classe, non serve ora.
- **Ogni strumento e' una classe** (`IMcpTool`: nome, descrizione, schema JSON degli argomenti, `Execute`) con le dipendenze dal costruttore; `TMcpFactory` e' l'unico composition root.
- **Area di lavoro**: ogni percorso passa da `IMcpWorkspace`; si scrive solo nella cartella data con `--workspace`, si legge anche da cartelle `--read-only` (gli IWAD dell'utente). Gli IWAD non si toccano mai.
- **Errori**: un errore di uno strumento torna al modello come risultato con `isError` e un messaggio che dice cosa correggere; gli errori JSON-RPC sono solo per messaggi malformati, metodi o strumenti sconosciuti.

## 2. Strumenti

Stato: **F** = fatto (fetta 1), **F2** = fatto nella fetta 2, **F3** = fatto nella fetta 3, numero = fetta che lo porta.

| Strumento | Cosa fa | Librerie | Stato |
|---|---|---|---|
| `wad_info` | contenitore, numero e byte dei lump, mappe | Wad | F |
| `wad_list_lumps` | indice, nome, dimensione, a pagine | Wad | F |
| `wad_read_lump` | byte di un lump (testo, hex, base64), a pezzi di 1 MiB | Wad | F |
| `wad_create` | nuovo WAD da un elenco di lump | Wad | F |
| `wad_put_lump` | sostituisce, aggiunge o inserisce un lump | Wad | F |
| `level_check` | controllo statico di una mappa | Wad (`Level.Types`) | F (parte statica) |
| `wad_remove_lump`, `wad_rename_lump`, `wad_move_lump` | il resto di `IWadBuilder` (per indice o per nome) | Wad | F2 |
| `level_create` | mappa da una descrizione JSON (stanze come poligoni, linee sui muri, cose), tradotta nel formato binario di Doom o Hexen, con nodi, REJECT e BLOCKMAP di glBSP e il rapporto di `level_check` | Wad, Glbsp, Blockmap | F2 |
| `level_edit` | cose, settori, linee e vertici di una mappa per indice, nodi rifatti | Wad, Glbsp, Blockmap | F2 |
| `nodes_build` | non e' uno strumento a parte: `level_create` e `level_edit` rifanno sempre i nodi (`IMcpNodeBuilder`) | Glbsp (in memoria, non `DDGlbsp`) | F2 (dentro) |
| `level_check` (geometria e raggiungibilita') | settori che non chiudono, linee girate, texture mancanti, cose in nessuna abilita', blockmap, uscita, chiavi e porte chiuse raggiungibili dalla partenza | Blockmap | F2 |
| `image_import`, `image_export` | PNG <-> patch, sprite (tra `SS_START`/`SS_END`) e flat (tra `FF_START`/`FF_END`) con la palette di un gioco o il PLAYPAL di un WAD; alfa sotto 128 trasparente, `grAb` per gli scostamenti | Png, Imaging, Palette | F3 |
| `palette_create` | PLAYPAL (con i flash) e COLORMAP da una palette di base (PNG a palette, PLAYPAL di un WAD o un gioco), profilo doom o hexen | Palette, Png | F3 |
| `sound_import`, `sound_export`, `music_import` | WAV (e i formati di Sound) <-> lump DMX a 8 bit mono, MIDI/XMI -> MUS (o MIDI), MUS invariato | Sound, Sndfile, M2m, Xmi, `WavBuilder` | F3 |
| `script_compile` | ACS (ACC in memoria, nel BEHAVIOR di una mappa, errori con la riga) e DDScript (le `ddc_<gioco>.dll`, errori a riga e colonna); il codice in un file, in un lump o nel BEHAVIOR | Acs, Ddc | F3 |
| `defs_edit` | controlla e mette nel suo lump DEHACKED (parser del motore), UMAPINFO (parser del motore con i nomi di mappa del gioco; il MAPINFO di Doom, Heretic e Strife), ACTORDEF/DECORATE (solo la forma: il parser del motore vuole le tabelle del gioco, il resto lo dice `game_run`); sostituisce o aggiunge in fondo; con avvisi scrive solo con `force` | Dehacked, MapInfo, Scanner, Logging | F4 |
| `game_run` | avvia il gioco dato con `--game` senza finestra (`-nowindow`), IWAD, PWAD, mappa, abilita', pilota automatico per N tic (`-autodemo`), tempo massimo, chiusura del processo; da' esito, errori e avvisi, stato dell'ultimo tic (`-statehash`) e il fotogramma di un tic (`-framedump`) come immagine PNG del risultato | (processo), Png | F4 |
| `game_screenshot` | non e' uno strumento a parte: il fotogramma e' nel risultato di `game_run` (e in `frame.png` della cartella della corsa) | `-framedump`, Png | F4 (dentro) |
| `game_read_logs` | non e' uno strumento a parte: `game_run` legge `DATA\LOGS\<Exe>_stderr.txt` (righe `I_Error`, `I_Warning`, file mancanti), la coda di `_stdout.txt` e `crash.txt` accanto all'eseguibile se piu' recente dell'avvio (non risolto col `.map`) | (file) | F4 (dentro, senza `.map`) |
| `demo_record`, `demo_play` | esito riproducibile, impronte di stato | Demo, Parity (`-statehash`, `-autodemo`) | 4 (non fatti: lo stesso seme di `game_run` da' la stessa partita) |
| `docs_search` | documentazione dei formati inclusa nel server | (testo) | 5 |

## 3. Fette, in ordine di valore e rischio

Ogni fetta: build Win32 e Win64 verdi, suite `DelphiDoom.Tests.Mcp` verde, `build.bat stile` e `strati` senza violazioni nuove; rollback = revert del commit (il server non e' usato dal motore).

1. **Fatta (2026-12-27)** — `DDMcp` console, JSON-RPC su stdio, i sei strumenti sopra `Framework\Formati\Wad`, controllo dei percorsi, `level_check` statico. Test: 127 (vedi `Strumenti\Mcp\CLAUDE.md`). **Non provato**: con un client MCP vero (Claude Code o Desktop): provato solo il programma su stream in memoria nei test e con una pipe in una prova a mano (`initialize`, `tools/list`, `tools/call`, fine dell'input).
2. **Fatta (2026-12-27)** — **Livelli**: `level_create` (descrizione JSON, D2), `level_edit`, nodi, REJECT e BLOCKMAP con il port di glBSP in memoria (`TGlbspWadBuilder` su stream, mai `IGlbsp`, che vuole percorsi ANSI), `wad_remove_lump`/`wad_rename_lump`/`wad_move_lump`, geometria e raggiungibilita' in `level_check` (con `IdTech1\Blockmap`: il lump BLOCKMAP si controlla con `IBlockmapLumpReader`, la blockmap che il motore costruirebbe con `IBlockmapBuilder`; la scrive glBSP). Protezione: impronta FNV-1a del WAD di una descrizione di prova (stessa a Win32 e Win64), byte uguali a ogni costruzione (riga `TIME` di glBSP fissa), `level_check` valido e **senza avvisi** sulle mappe Doom e Hexen generate, costruttore di nodi finto per l'installazione della mappa nel WAD. Test: 233 (106 nuovi). Dettagli, regole della traduzione e limiti in `Strumenti\Mcp\CLAUDE.md`. **Non provato**: le mappe generate nel motore (fetta 4, `-nowindow`), un client MCP vero.
3. **Risorse — fatta (2026-12-27; `defs_edit` insieme alla fetta 4)** — immagini, suoni, musica, script, definizioni. Fatti i sette strumenti F3 della tabella e `defs_edit` (F4). Test: 338 (105 nuovi), Win32 e Win64; impronta FNV-1a dei lump prodotti uguale a 32 e 64 bit; prova a mano su una pipe con la vera `ddc_doom.dll` a 32 e 64 bit (dettagli in `Strumenti\Mcp\CLAUDE.md`). **Non provato**: i lump nel motore (fetta 4), l'ascolto dei suoni, un client MCP vero. Protezione: andata e ritorno PNG -> patch -> PNG, WAV -> lump -> WAV; errori di `script_compile` con riga e colonna su script di prova. Rischio basso (librerie gia' a classi e provate).
4. **Prova col motore — `game_run` fatto (2026-12-27)** — processo con tempo massimo (60 s, al piu' 600: D7), chiusura sicura (`TerminateProcess` alla scadenza, job object che chiude il gioco se il server muore), cartella `-data` nell'area di lavoro, fotogramma di `-framedump` come immagine MCP, log, stato di `-statehash`, pilota `-autodemo`. Il protocollo ha ora i contenuti immagine (`IMcpContentTool`, versione del server 0.4.0). Provato davvero su una pipe con Doom32 Win32 e FREEDOOM2.WAD (esito `ok`, fotogramma 640x480, scadenza e uccisione del processo, cartella con spazi); mappa assente rifiutata prima di avviare (il motore con `-warp` a una mappa che non c'e' gioca un'altra mappa senza errori: trovato nella prova). `demo_record`/`demo_play` non fatti. Dettagli in `Strumenti\Mcp\CLAUDE.md`. **Non provato**: un client MCP vero, Heretic/Hexen/Strife con `game_run`, il server a 64 bit con un gioco.
5. **Esempio guidato** — mini-episodio costruito da un agente da una descrizione, registrato come test di accettazione (demo che finisce il livello, impronte di stato), `docs_search`. **Provato a mano il 2026-12-27** (non registrato come test, niente `docs_search`): su una pipe, con FREEDOOM2.WAD in sola lettura, `level_create` di "tre stanze, una chiave rossa, un'uscita" (sala con la chiave, porta rossa 28, corridoio, stanza dell'uscita con l'interruttore 11, due zombie e un medikit) valida e senza avvisi, `level_check` uguale, `defs_edit` DEHACKED rifiutato due volte con l'avviso del parser (`Initial health` in un blocco Thing e poi in Misc: DelphiDoom non ha quel campo BEX) e accettato con `Initial Bullets = 123`, `defs_edit` UMAPINFO con `iwad` (musica `D_RUNNIN`), `game_run` 300 tic: `ok`, `mapFrom` il PWAD, fotogramma con la stanza generata e 122 colpi nel HUD (la patch applicata e un colpo sparato). La prima prova ha trovato che con un PWAD senza la mappa il gioco gioca quella dell'IWAD con esito `ok`: ora `game_run` dice `mapFrom`/`mapFromIwad`. Il pilota non finisce il livello (non sa la strada: servirebbe `-autoscript`, non esposto).

## 4. Decisioni

**Decise il 2026-12-27**: l'utente ha approvato tutte le raccomandazioni D1-D8 della tabella; la colonna "Raccomandazione" e' ora la decisione. D3 (`-nowindow`) si realizza nella fetta 4, nel motore, da un altro lavoro; D8 si scrive quando il server e' stato provato con un client vero (non ancora fatto). D2 e' realizzata nella fetta 2 (UDMF in uscita resta da fare).

| # | Decisione | Decisa | Perche' |
|---|---|---|---|
| D1 | **Linguaggio del server**: la issue raccomandava TypeScript (SDK ufficiale) che lancia uno strumento `ddtool`; la fetta 1 e' Delphi per consegna | **Tenere il server in Delphi** (un solo eseguibile) | Il protocollo usato e' piccolo (4 metodi) e sta in tre unit; niente Node da installare accanto ai giochi; nessun JSON da serializzare due volte; test DUnitX sullo stesso codice. Se un giorno servono risorse, prompt o HTTP, si valuta di nuovo: costo di passare a TypeScript = scrivere il server e tenere `DDMcp` come `ddtool` (gli strumenti restano). |
| D2 | **Formato dei sorgenti di un livello** per `level_create`/`level_edit` | **JSON strutturato** (stanze e linee con coordinate, cose con tipo e posizione), tradotto dal server in formato binario Doom o Hexen; UDMF come uscita dopo | Il modello produce bene JSON validato da uno schema; il server controlla tutto prima di scrivere; UDMF e' testo libero difficile da validare per riga. |
| D3 | **Prova senza finestra** | **Opzioni del motore gia' esistenti** (`-framedump`, `-statehash`, `-autodemo`) piu' una nuova `-nowindow` che non apre la finestra | Le opzioni di parita' danno gia' fotogrammi e stato deterministici; catturare una finestra vera dipende dal desktop e non e' riproducibile. **`-nowindow` fatta (issue #47)** nei giochi software: uso, codici di uscita e limiti in `docs\PARITA_MOTORE.md`, 2 ter. |
| D4 | **WAD in-process o `DDWad.dll`** | **In-process** (`TWadFactory`) | Stessa bitness, nessuna DLL da distribuire accanto; `IMcpWadLibrary` permette di passare a `TWadDllClient` senza toccare gli strumenti. |
| D5 | **Dove vive il server** | `Strumenti\Mcp` (fatto), uscita in `bin\...\Tools` | `Tools\` contiene script ed e' escluso dal controllo degli strati. |
| D6 | **Contenuti** | Solo IWAD dell'utente o FreeDoom, letti da `--read-only`; mai dati di gioco nel repository; i test costruiscono i WAD in memoria | Licenze (`docs\LICENZE.md`). |
| D7 | **Limiti** | 16 MiB per messaggio, 1 MiB per lettura, 64 MiB di dati per scrittura, 5000 lump per pagina, 200 problemi per controllo (costanti in `DelphiDoom.Mcp.Types`); `game_run`: 60 s di attesa (al piu' 600), 350 tic (al piu' 21000), 100 righe per elenco di errori e avvisi | Proteggono il contesto del modello e la macchina; si alzano senza cambiare il protocollo. |
| D8 | **Registrazione nel client** | Documentare la riga per Claude Code (`claude mcp add ddmcp -- <percorso>\DDMcp.exe --workspace <cartella> --read-only <cartella IWAD>`) quando la fetta 1 e' stata provata con un client vero | Non provata in questa fetta. |

## 5. Sicurezza

- Scritture solo nella cartella di lavoro (controllo in `TMcpWorkspace`, regole e test in `Strumenti\Mcp\CLAUDE.md`); le cartelle di sola lettura restano tali anche se stanno dentro l'area.
- Gli strumenti della fetta 2 passano dallo stesso controllo (`ResolveForWrite`); glBSP lavora su stream in memoria e non riceve percorsi.
- Fetta 3: ogni sorgente (PNG, WAV, MIDI, script, `#include` di ACS, `paletteWad`) passa da `ResolveForRead`, ogni uscita da `ResolveForWrite`. `script_compile` con `ddscript` carica `ddc_<gioco>.dll` con l'ordine di ricerca di Windows (prima la cartella del programma): il gioco viene da un elenco chiuso e le direttive `{$I}`/`{$INCLUDE}` sono rifiutate, perche' la DLL leggerebbe i file dal disco fuori dall'area di lavoro. **Limite noto**: una `ddc_<gioco>.dll` messa da altri in una cartella del percorso di ricerca verrebbe caricata.
- Niente rete, niente processi nelle fette 1, 2 e 3. `game_run` (fetta 4) avvia solo l'eseguibile dato al server con `--game` (mai un percorso della richiesta); gli argomenti sono una lista chiusa costruita da campi controllati (interi con limiti, mappa `ExMy`/`MAPxx`, percorsi passati da `ResolveForRead`/`ResolveForWrite`), e `TMcpProcessLaunch` rifiuta virgolette, caratteri di controllo e barre finali tra virgolette, quindi la richiesta non puo' aggiungere opzioni; il figlio non eredita gli handle del protocollo (stdin/stdout del server resi non ereditabili; i suoi vanno su `NUL` e su file della corsa), nessuna console (`CREATE_NO_WINDOW`), tempo massimo, job object con `KILL_ON_JOB_CLOSE`; l'ambiente del figlio ha `DOOMWADDIR`/`DOOMWADPATH` (e quelle del gioco) sulla cartella dell'IWAD e dell'eseguibile, perche' il motore ci cerca il WAD di sistema `<Gioco>32.swd`. **Limite noto**: il gioco legge e scrive dove vuole il motore (la cartella `-data` e' nell'area di lavoro, ma `crash.txt` va accanto all'eseguibile); non c'e' isolamento del processo.
- **Limiti noti**: junction o link creati da un altro processo tra il controllo e l'apertura del file (corsa) non sono coperti; il rifiuto di una junction esistente non e' provato da un test.
