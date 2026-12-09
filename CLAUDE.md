# DelphiDoom — istruzioni per Claude

Informazioni specifiche di questo repository. Le regole generali (commit, issue, lingua, MCP) sono nel CLAUDE.md globale.

## Progetto

Source port di Doom, Heretic, Hexen e Strife in Delphi (versione software e OpenGL), più Launcher, DD_IDE (editor degli script) e i compilatori `ddc*`.
Il target di sviluppo è **Delphi 11 (XE11), Win32**. Il codice nasce per Delphi 7: non si mantiene più la compatibilità con Delphi 7 nelle parti toccate.

- Cartelle di gioco: `Doom`, `Heretic`, `Hexen`, `Strife`; codice condiviso in `Base`, `Common`, `OPENGL`. Nel repository non c'è più codice C: libsndfile, libvorbis, libflac e il runtime `C_LIB` sono stati cancellati (restano nella storia di git, ultimo commit che li contiene: `a449cacd`).
- Un `.dpr` + `.dproj` per ogni eseguibile (`Doom32`, `GLDoom32`, `Heretic32`, …). I define di gioco (`DOOM`, `HERETIC`, `HEXEN`, `STRIFE`, `OPENGL`) stanno nei `.dproj`.
- **Script engine (issue #172, fetta 1, meccanica)**: la cartella `SCRIPT\` non esiste più. `Framework\PascalScript\` è il nucleo di Pascal Script (di terzi, modificato: `ps_defs`, `ps_keywords`, `ps_utils`, `ps_compiler`, `ps_runtime`, `uPSPreProcessor`, `uPSDisassembly`, `uPSC_/uPSR_dateutils` e `dll`, più i `.inc`); `Framework\ScriptHost\` è il collegamento al motore (`ps_import`, `ps_main`, `ps_events`, `ps_serializer`, `ps_proclist`, `ps_dll`, `psi_*`; la conversione dei `PS_*` a classi sarà la fetta 2); `Framework\Ddc\` è il compilatore da riga di comando (`ddc`, `ddc_base`, `dd_compiler`, `cmdline_compiler`). Le unit mantengono i nomi di prima; i `.dproj` dei giochi e dei `ddc_*` hanno `..\Framework\PascalScript` nel `DCC_UnitSearchPath` perché i `.inc` si includono a catena. Spostamento con `git mv`, nessuna modifica al codice: Doom32.exe, Hexen32.exe e ddc.exe hanno le stesse dimensioni di prima. README in ognuna delle tre cartelle.
- **Layout della radice (issue #170)**: in radice restano solo `CLAUDE.md`, `README.md`, `.gitignore`, `.gitattributes`, i quattro gruppi per l'IDE `DelphiDoom.Games.groupproj` (15 giochi, con Warcraft32 in `War`), `DelphiDoom.Dll.groupproj` (10 DLL `DD*`), `DelphiDoom.Tools.groupproj` (Launcher, DD_IDE, DD_Tools, `ddc*`, ParityTool) e `DelphiDoom.Tests.groupproj` (113 test): un solo gruppo con tutti i progetti era troppo grande per l'IDE e le cartelle. I progetti stanno nella cartella del loro prodotto: `IdTech1\Doom\` (`Doom32`, `GLDoom32`, `ddc_doom`, icone), `IdTech1\Heretic\`, `IdTech1\Hexen\`, `IdTech1\Strife\` (idem), `Strumenti\Launcher\`, `Strumenti\DD_IDE\`, `Strumenti\DD_Tools\`, `Framework\Ddc\ddc.dpr`, `Games\Keen\`, `<Modulo>\<Lib>\DD*.dpr`, `Tests\*.dproj`. Nei `.dpr` le unit sono `in '..\Base\x.pas'` (cartelle vicine di `IdTech1\`) o `in '..\..\Framework\<Lib>\x.pas'`; i `.dproj` dei giochi hanno `.;..\Base;..\Common` nei percorsi e scrivono in `..\..\bin\$(Platform)\$(Config)\...` e `..\..\dcu\$(Platform)\$(Config)\...` (vedi "Build e prove": uscite separate per piattaforma e configurazione, issue #230). `Doom32.inc` (incluso da centinaia di unit con `{$I Doom32.inc}`) sta in `IdTech1\Common\`: il compilatore lo trova perché `..\Common` (da `Strumenti\`: `..\..\IdTech1\Common`) è nel `DCC_UnitSearchPath` dei progetti dei giochi, di `ddc`, `Launcher`, `DD_IDE` e `DD_Tools`; i progetti di test e le DLL che hanno un loro `Doom32.inc` ridotto (`Tests\Include`) lo mettono nel percorso prima di `Common`; `Framework\PascalScript`, `Framework\ScriptHost` e `Framework\Mp3` non usano piu' `Common` ne' `Doom32.inc` (issue #224: `PascalScriptCodegen.inc` e `Mp3Codegen.inc`, nessuna cartella `Shim`). La documentazione sta in `docs\` (`docs\FACCIATE.md`, `docs\PENDING_ISSUES.md`, `docs\RUN*.md`, le note di versione dei giochi). **Cartelle di primo livello (issue #226: `Libs\` non esiste più)**: `Framework\` (47 librerie senza dominio di un gioco, strati L0-L3), `IdTech1\` (`Base`, `Common`, i giochi `Doom`, `Heretic`, `Hexen`, `Strife`, `Radix`, `Speed` e le 41 librerie del motore), `IdTech4\` (porte di id Tech 3 e 4), `Games\` (Keen, Greed, War, Racing, le `Xcom*`, `OpenXcom`) e `Strumenti\` (Launcher, DD_IDE, DD_Tools, editor e le loro librerie; non `Tools\`, che è degli script); `<Modulo>\<Nome>` nel resto del testo è una di queste cartelle (il modulo di ogni libreria è in `docs\Strati.psd1`). Il programma di un gioco sta nella cartella della sua libreria (`Games\Keen\Keen32.dpr`, `IdTech1\Radix\Radix32.dpr`, `Strumenti\Launcher\Launcher.dpr`). Mappa vecchio -> nuovo e ragioni: `docs\FRAMEWORK_CENSIMENTO.md` §8; strumento: `Tools\Verifica\226\Sposta-Fetta.ps1`.

## Build e prove

```
Tools\build.bat                     # Doom32, Release
Tools\build.bat all                 # tutti i progetti (giochi + strumenti)
Tools\build.bat giochi | strumenti  # gruppi
Tools\build.bat Heretic32 Debug     # un progetto
Tools\build.bat all Release clean   # cancella prima la cartella dcu
Tools\build.bat all Release Win64   # 64 bit (dcc64); Win32 (predefinita) | Win64 | both
Tools\build.bat tests Release both  # librerie e test a 32 e a 64 bit, li esegue
```

- Il progetto si indica per nome (`Doom32`, `ddc_hexen`, `DDWad`, `DelphiDoom.Tests.Wad`) o per percorso senza estensione; `Tools\build.bat` si chiama da qualsiasi cartella (calcola la radice dal proprio percorso) e ha la tabella nome -> percorso nelle liste `GIOCHI`, `STRUMENTI`, `LIBRERIE`, `TESTS`. Per l'IDE: i quattro `DelphiDoom.<Games|Dll|Tools|Tests>.groupproj`.
- Output (**issue #230: ogni combinazione piattaforma x configurazione ha le sue cartelle, nessuna build ne sovrascrive un'altra**): `bin\<Piattaforma>\<Configurazione>\Doom|Heretic|Hexen|Strife` (giochi, es. `bin\Win32\Release\Doom\Doom32.exe`), `...\Tools` (DD_IDE, ddc, `ddc_*.dll`), `...\Libs` (DLL `DD*`: `DDZlib.dll` a 32 bit, `DDZlib64.dll` a 64 bit, con `{$LIBSUFFIX '64'}` nel `.dpr` e `DD*_LIBRARY_NAME` sotto `{$IFDEF CPUX64}` nelle unit `*.Intf`; i test le caricano da `..\Libs\` accanto a loro (`Libs` è il nome della cartella delle DLL in `bin\`, non una cartella dei sorgenti)), `...\Tests` (test, stessa bitness delle DLL), `bin\<Piattaforma>\<Configurazione>` (Launcher); `.dcu` in `dcu\<Piattaforma>\<Configurazione>\<progetto>`; i `.map` e `.drc` accanto all'exe; log in `logs\<progetto>.log` (Win32) e `logs\Win64\`. Tutte queste cartelle sono ignorate da git. I `.dproj` usano `$(Platform)` e `$(Config)` (nessun `{$IFDEF}`): li riscrive in modo uniforme `Tools\Aggiorna-Uscite-Dproj.ps1`. **I dati dei giochi non si duplicano**: WAD, `*32.swd`, `.ini`, `DATA` (log, salvataggi), `Doom32.cmd` restano in `bin\<Gioco>`; all'avvio `M_InitArgv` cambia cartella con `TDataFolderLocator` (`Framework\Platform\DelphiDoom.Platform.DataFolder*`, dato da `ComposeEngine` con `M_ConfigureDataFolder`): prima `-data <cartella>`, poi la cartella dell'exe se ha WAD/`.swd`/`.pk3`/`.ini`/`.dat` o `DATA`, poi `bin\<Area>` se l'exe sta in `bin\<Piattaforma>\<Configurazione>\<Area>`, altrimenti la cartella dell'exe. Launcher, DD_IDE e DD_Tools usano lo stesso localizzatore per `.ini` e risorse. `crash.txt` e il `.map` restano accanto all'exe. I test cercano `Tests\Data` e `Reference\` con `..\..\..\..\` dalla cartella dell'exe (o con `TTestFiles.FindUp`). **Win64 (issue #44)**: ogni `.dproj` dichiara anche Win64 (`TargetedPlatforms` 3, gruppo `'$(Platform)'=='Win64'` con il solo `DCC_Platform` x64). Il riepilogo di `build.bat` è per piattaforma; a 64 bit i progetti che non compilano ancora (asm, `{$L}`: #41, #42, #43) sono elencati a parte con il primo errore e non alzano il codice di uscita (quello di Win32 sì). **Stato a 64 bit (2026-11-13)**: `build.bat all Release Win64` compila tutti i 34 progetti (10 DLL `DD*`, i 10 giochi, `ddc` e i quattro `ddc_*`, Launcher, DD_IDE, DD_Tools, Keen32, Greed32, Speed32, Xcom32, ParityTool); Debug Win64 provato per Doom32 e Strife32. Prova a runtime: le impronte dello stato di `-statehash` coincidono con i golden a 32 bit per Doom, Heretic, Hexen e Strife (corpus intero in modo 8); le impronte dei fotogrammi differiscono in 1 o 2 pixel su pochi fotogrammi di Doom e Heretic (vedi "Aree ancora aperte"). I giochi OpenGL, Radix32 e SpeedHaste32 compilano ma non sono stati avviati a 64 bit.
- Delphi è installato **in una VM** che legge il progetto da una cartella condivisa. Conseguenze: i file possono risultare bloccati (`Device or resource busy`) o letti con dimensione vecchia (errori di "fine file" su sorgenti integri); `Tools\build.bat` elenca i file prima di compilare per aggiornare la cache. Se un file è bloccato non ritentare in ciclo: chiedere di sospendere la VM.
- Per leggere i risultati di una build usare `logs\*.log` (righe `error`), non gli output a video.
- Prove a runtime: i WAD stanno in `bin\<Gioco>` (`DOOM1.WAD`, `FREEDOOM2.WAD`, `HERETIC1.WAD`, `HEXEN.WAD`, `STRIFE0.WAD`) insieme ai `*32.swd`. Log in `bin\<Gioco>\DATA\LOGS\` (`*_stderr.txt`, `*_stdout.txt`). Con `-devparm` si vedono le tracce di caricamento; in caso di crash `crash.txt` (unit `IdTech1\Base\i_crashlog.pas`) e il file `.map` accanto all'exe permettono di risalire all'indirizzo.
- **Strumenti di parita' (issue #185)**: prima di toccare logica o renderer dei giochi si verifica che il comportamento non cambi. `Tools\Verifica\185\Confronta-Golden.ps1` rilancia l'eseguibile sul corpus (`Corpus.psd1`: demo interne dei WAD e demo registrate col pilota in `Tests\Data\Parity\<Gioco>\*.lmp`) e confronta le impronte dello stato (per tic) e dei fotogrammi (8 e 32 bit) con i golden `Tests\Data\Parity\<Gioco>\*.gz`, dicendo la prima differenza (tic, oggetto e campo con `-RefExe`); `Registra-Golden.ps1` li rifa (solo con un eseguibile del codice di partenza), `Registra-Demo.ps1` registra le demo del pilota, `Rumore-Zero.ps1` prova che due esecuzioni danno impronte uguali, `Tools\Misura-Coppie.ps1` misura vecchio e nuovo a coppie e rifiuta la misura non affidabile. Opzioni del motore (inerti se non passate): `-statehash file`, `-statehash-detail primo ultimo`, `-framehash file`, `-framedump tic file`, `-autodemo seme tic`. Uso ed esempi: `docs\PARITA_MOTORE.md`; librerie: `IdTech1\Parity`.
- **Configurazioni nell'IDE (struttura standard dei `.dproj`)**: ogni `.dproj` ha la struttura di un progetto creato dall'IDE di Delphi 11: gruppi bandiera `Base`, `Base_Win32`/`Base_Win64`, `Cfg_1` (Debug), `Cfg_2` (Release) e `Cfg_N_Win32`/`Cfg_N_Win64` (con `CfgParent`), poi i gruppi dei valori (`'$(Base)'!=''` valori comuni e `DCC_Define`, percorsi, uscite con `$(Platform)`/`$(Config)`; `Base_Win32`/`Base_Win64` `DCC_Platform`; `Cfg_1` `DEBUG`, nessuna ottimizzazione, informazioni di debug e stack frame; `Cfg_2` `RELEASE`, niente informazioni di debug) e `ProjectExtensions` con le piattaforme. L'IDE mostra Base, Debug e Release e Win32 e Win64 e salva le modifiche fatte dalla finestra delle opzioni nel gruppo della configurazione/piattaforma scelta; a mano si modifica il gruppo giusto (mai `Condition="'$(Config)'=='Debug'"`). Un `.dproj` nuovo si copia da uno vicino. `Tools\Aggiorna-Configurazioni-Dproj.ps1` ha portato i 141 file a questa forma (ripetibile; conserva BOM e CRLF) e `Tools\Confronta-Proprieta-Dproj.ps1 -Salva|-Confronta <file>` prova che le proprietà valutate da MSBuild per Debug/Release x Win32/Win64 sono identiche (da lanciare dopo `rsvars.bat`; da usare ogni volta che si riscrivono i `.dproj` in massa). Unica eccezione: `Tests\DelphiDoom.Tests.War.dproj` dichiara solo Win32 (`TargetedPlatforms` 1, nessun gruppo Win64), come prima. Non provato: l'apertura nell'IDE.
- Non committare i `.res` (riscritti dal compilatore a ogni build) né i file generati dall'IDE.
- **Icone degli eseguibili**: ogni programma ha `<Programma>_Icon.rc` (`MAINICON ICON "<file>.ico"`, percorso relativo al `.rc`) accanto al `.dpr`, con `{$R '<Programma>_Icon.res' '<Programma>_Icon.rc'}` nel `.dpr` e nel `.dproj` un item `<RcCompile Include="<Programma>_Icon.rc"><Form><Programma>_Icon.res</Form></RcCompile>` più `<BRCC_CompilerToUse>rc</BRCC_CompilerToUse>` (il resource compiler `rc`/cgrc; il `brcc32` predefinito fallisce senza errore con i PNG di `openxcom.ico` e con percorsi che contengono una cartella che inizia per `.`, come `.claude\worktrees`). Il `_Icon.res` è generato (ignorato). Le `.ico` (versionate) stanno accanto al programma: `doom.ico`, `GLDoom32_Icon.ico`, `heretic.ico`, `hexen.ico`, `strife.ico`, `launcher.ico`, `DD_IDE.ico`, `radix.ico` (estratta da `Reference\Rad-X\RAD.res`), `xGreed.ico`, `speed.ico`, `openxcom.ico`; `IdTech1\Base\base.ico` per DD_Tools e Keen32; `Games\War\war1.ico` è pronta per il futuro Warcraft32. Per aggiungere un programma: `.ico`, `.rc`, riga `{$R}`, item nel `.dproj`; la verifica è l'icona estratta dall'exe (`ExtractAssociatedIcon`) e il `RT_GROUP_ICON` `MAINICON`.

## Librerie in DLL (cartelle `<Modulo>\<Lib>`)

Le librerie di uso comune si estraggono una alla volta in una DLL Delphi, con questo schema (modello: `Framework\Zlib`):

| Unit | Ruolo |
|---|---|
| `DelphiDoom.<Lib>.Intf` | contratto condiviso: interfaccia `I<Lib>`, codici di errore, eccezione `E<Lib>Exception`, nome della DLL e dell'export. Solo buffer grezzi e interi attraversano la DLL; l'interfaccia è `stdcall` e non passa mai `string` o tipi gestiti |
| `DelphiDoom.<Lib>.Native` | binding verso il codice C/Pascal della libreria (`{$L}` degli `.obj`), senza dipendenze dal resto del motore |
| `DelphiDoom.<Lib>.Engine` | `T<Lib>Engine`: implementa `I<Lib>` sopra il binding |
| `DelphiDoom.<Lib>.Loader` | `T<Lib>Loader`: carica la DLL, chiama l'export `DDxxxCreate` e rilascia l'interfaccia prima di `FreeLibrary` |
| `DelphiDoom.<Lib>.Client` | `T<Lib>Client`: la classe che il motore usa al posto della libreria; riceve un `I<Lib>` dal costruttore (funziona con la DLL, con l'engine in-process o con un finto nei test) |

La DLL è un progetto `DDxxx.dpr/.dproj` dentro la cartella della libreria, `<Modulo>\<Lib>\` (output in `bin\<Piattaforma>\<Configurazione>\Libs`; per compilarla `Tools\build.bat <Modulo>\<Lib>\DDxxx`) che esporta `DDxxxCreate(out A: I<Lib>): Integer`. Test in `Tests\Source`, progetto `Tests\DelphiDoom.Tests.dproj` (`Tools\build.bat tests`, eseguibile in `bin\<Piattaforma>\<Configurazione>\Tests`).
Librerie già estratte (sorgenti in `<Modulo>\<Lib>`, DLL in `bin\<Piattaforma>\<Configurazione>\Libs`, un progetto di test per libreria in `Tests\`): `Zlib` (`DDZlib`), `Jpeg` (`DDJpeg`), `Mp3` (`DDMp3`), `Xmi` (`DDXmi`), `Sndfile` (`DDSndfile`), `Mikmod` (`DDMikmod`), `Glbsp` (`DDGlbsp`), `Png` (`DDPng`), `Script` (`DDScript`), più `M2m` (convertitore MIDI→MUS), `Ogg` (contenitore Ogg), `IdTech` (il motore e la sua versione), `CommandLine` (gli argomenti del programma), `Configuration` (il file `.ini`) e `Wad` (lettura e scrittura di WAD, PAK, ZIP e cartelle, issue #46; ha la DLL `DDWad`, il motore non la usa). Ogni libreria ha il proprio progetto di test (`DelphiDoom.Tests` per zlib, poi `DelphiDoom.Tests.Jpeg`, …) perché le unit di libreria possono avere lo stesso nome (gli shim di `d_delphi`) o simboli C in conflitto, e non vanno linkate nello stesso eseguibile.

## Indice delle librerie e delle sezioni trasversali

Il CLAUDE.md di radice è stato diviso (issue #178): qui restano le regole generali valide per tutto il repository; il testo di dettaglio di ogni libreria (paragrafi spostati alla lettera, senza riassunti) sta in `<Modulo>\<Nome>\CLAUDE.md`, accanto al suo `README.md`. Un paragrafo che riguarda più librerie sta nella libreria principale e le altre rimandano a lui. Ogni voce dell'indice indica tra parentesi la cartella della libreria: lì stanno `CLAUDE.md` (dettaglio) e `README.md`.

Sezioni trasversali (non di una singola libreria), in [docs/CLAUDE_TRASVERSALI.md](docs/CLAUDE_TRASVERSALI.md):

- **Caricamento del livello** (issue #142): `TLevelLoader`, `ILevelLoader` e le regole per gioco.
- **Assembler inline** (issue #41): doppia versione `{$IFDEF CPUX86}` e Pascal di `Framework\MathCore`.
- **Uscita e schermi per le classi del motore** (issue #155): `IEngineShutdown`, `IEngineScreens`.
- **Lump e zone per le classi del motore** (issue #151): `IEngineLumps`, `TEngineZoneAllocator`.
- **Prova dei percorsi PK3** (issue #48): dati di prova e `Prova-Pk3.ps1`.
- **Progetti di `Reference\`** (issue #157): stato di integrazione, licenze e ordine consigliato in [docs/INTEGRAZIONE_REFERENCE.md](docs/INTEGRAZIONE_REFERENCE.md).
- **Prove a mano** (issue #239): [docs/PROVE_A_MANO.md](docs/PROVE_A_MANO.md), lista di controllo per chi prova con tastiera, finestra, audio e joystick veri tutto cio' che e' dichiarato non provato o non ascoltato (per programma, con comando, criterio di riuscita e log).
- **Strati delle librerie** (issue #219): ogni cartella di `Framework\`, `IdTech1\`, `IdTech4\`, `Games\` e `Strumenti\` (librerie e programmi) sta in uno strato (`L0` fondazione, `L1` formati, `L2` servizi, `L3` piattaforma e scripting) o in un modulo (`IdTech1`, `IdTech4`, `Games`, `Strumenti`: la cartella ha il nome del modulo) in `docs\Strati.psd1` (spiegato in [docs/STRATI.md](docs/STRATI.md)); uno strato usa solo strati uguali o piu' bassi, un modulo gli strati e se stesso. **`Tools\build.bat strati`** (non compila: prova lo script su 18 casi di `Tests\Data\Strati` ed esegue `Tools\Verifica\219\Controlla-Strati.ps1` sul repository) deve dare 0 violazioni nuove prima di ogni commit che tocca i `uses` di una libreria; oggi 0 violazioni nuove e 1 eccezione dichiarata (`IdTech1\Speed` -> `Games\Racing`, #226: `Speed32` e `SpeedHaste32` stanno nella stessa area; uscita 2 se diventa stantia, va tolta con la correzione). **Per aggiungere una libreria**: una riga in `Aree` di `docs\Strati.psd1` con il piu' basso strato che contiene le sue dipendenze (senza, il controllo dice `AREA NON ASSEGNATA`); mai un'eccezione per una dipendenza nuova. Numeri e differenze dal censimento: `docs\FRAMEWORK_CENSIMENTO.md` §7.
- **Inventario di cio' che non e' ancora a classi** (issue #185, #244-#247): voci, motivi, costo, proposta e spunte da chiudere in [docs/INVENTARIO_NON_MIGRATO.md](docs/INVENTARIO_NON_MIGRATO.md).
- **Chiusura della Release 1** (2026-11-19): lista di congelamento, comando della misura finale (`Tools\Misura-Finale.ps1`: vecchio contro nuovo a macchina scarica, Win32 e Win64, software e OpenGL, rapporto in `docs\MISURA_FINALE_<data>.md`), schede e testi dei commenti delle 15 issue aperte, tabella di chiusura e divergenze trovate tra documenti e codice in [docs/CHIUSURA_RELEASE1.md](docs/CHIUSURA_RELEASE1.md).

- **Licenze** (decisioni dell'utente del 2026-11-17, valide finche' il repository e' un fork): tabella per componente, fatti letti da `Reference\` e cose non risolte in [docs/LICENZE.md](docs/LICENZE.md); codice del repository GPL v2 o successive, **xGreed GPL v2** (intestazioni di `Games\Greed` uniformi con la nota di provenienza), unit derivate da Doom 3 e OpenXcom GPL v3 o successive; mai distribuire il SoundFont `GMGeneric.SF2` di war1, il TTF "DooM" e i dati di Mars3D.

Librerie (CLAUDE.md di dettaglio, README):

- **Aas** — AAS di Quake III Arena (botlib) e navigazione AAS di Doom 3. (`IdTech4\Aas`)
- **Acs** — Compilatore ACS (ACC 1.10 di Raven) e interprete del bytecode BEHAVIOR di Hexen, a classi. (`IdTech1\Acs`)
- **Actions** — Registro delle azioni degli stati. (`IdTech1\Actions`)
- **ActorDef** — Parser di ACTORDEF/DECORATE e SNDINFO a classi. (`IdTech1\ActorDef`)
- **Audio** — Effetti sonori (canali, voci, dispositivo) e musica (backend e player) del motore. (`Framework\Audio`)
- **AudioMix** — Mixing audio comune a XcomAudio, War e Greed. (`Framework\AudioMix`)
- **Automap** — Modello dell'automap (finestra sulla mappa, navigazione, segni, trasformazioni, ritaglio). (`IdTech1\Automap`)
- **Blockmap** — Costruzione e lettura della blockmap e rimozione delle slime trails. (`IdTech1\Blockmap`)
- **BotAi** — IA dei bot di Quake III (botlib) a classi. (`IdTech4\BotAi`)
- **Bytes** — Lettura di byte (strato L0, issue #229). (`Framework\Bytes`)
- **Cinematic** — Decoder dei video RoQ (id Tech 3 e 4) a classi. (`Framework\Cinematic`)
- **Clock** — Tempo del motore: sorgente di contatore monotono e orologio. (`Framework\Clock`)
- **Collision** — Port del modello di collisione di Doom 3 / id Tech 4. (`IdTech4\Collision`)
- **CommandLine** — Argomenti del programma, file di argomenti di default, file di risposta, liste di autoload, riga di comando dell'avvio. (`Framework\CommandLine`)
- **Compression** — Compressori di id Tech 4 (`idCompressor`). (`Framework\Compression`)
- **Configuration** — Formato del file `.ini` del motore. (`Framework\Configuration`)
- **Console** — Meccanismo della console: registro dei comandi, interprete, variabili, coda, cronologia, riga di input. (`Framework\Console`)
- **Ddc** — Compilatore da riga di comando degli script. (`Framework\Ddc`) (paragrafo in `Framework\ScriptHost`)
- **D3Game** — Lato gioco di Doom 3 senza renderer. (`IdTech4\D3Game`)
- **D3Host** — Parti di `idCommon` e `idEventLoop` di Doom 3 senza sessione, renderer e gioco. (`IdTech4\D3Host`)
- **Decl** — Gestore delle dichiarazioni di id Tech 4. (`IdTech4\Decl`)
- **Demo** — Formato dei byte delle demo di Doom, Heretic, Hexen e Strife. (`IdTech1\Demo`)
- **Definitions** — Lettura di ANIMDEFS, della tabella degli interruttori e della tabella del terreno. (`IdTech1\Definitions`)
- **Dehacked** — Parser delle patch DEHACKED/BEX con modello neutro. (`IdTech1\Dehacked`)
- **DoomScript** — Linguaggio di script di Doom 3 / id Tech 4 a classi. (`IdTech4\DoomScript`)
- **DynLights** — Parser e registro delle luci dinamiche. (`IdTech1\DynLights`)
- **Endoom** — Schermo di testo di fine gioco. (`IdTech1\Endoom`)
- **EndoomEditor** — Logica della finestra di ENDEDIT senza VCL. (`Strumenti\EndoomEditor`)
- **EngineSystem** — Parte fredda delle unit `i_*`. (`IdTech1\EngineSystem`)
- **Flic** — Decoder dei fotogrammi FLI/FLC. (`Framework\Flic`)
- **Font** — Logica del creatore di font DD_FONT. (`Strumenti\Font`)
- **FontEditor** — Presenter e viste del creatore di font. (`Strumenti\FontEditor`) (paragrafo in `Strumenti\Font`)
- **GameData** — Parte comune dei fork Mars3D, Rad-X e Speed. (`IdTech1\GameData`)
- **GameMath** — Matematica di id Tech 1 separata da `MathCore`. (`Framework\GameMath`)
- **GameHost** — Piattaforma comune dei giochi fuori dal motore di Doom. (`Framework\GameHost`)
- **GameState** — `IGameContext`: ciò che una classe può chiedere del gioco in corso senza leggere i globali. (`IdTech1\GameState`)
- **Geometry** — Tipi geometrici di id Tech 4. (`Framework\Geometry`) (paragrafo in `IdTech4\Collision`)
- **GlMath** — Geometria del renderer OpenGL a classi. (`IdTech1\GlMath`)
- **Glbsp** — Port in Pascal di glBSP 2.24. (`IdTech1\Glbsp`) (paragrafo in `Framework\Png`)
- **Greed** — Port a classi di xGreed ("In Pursuit of Greed"). (`Games\Greed`)
- **Gui** — Menu di Team Arena e font `.dat` di Quake III a classi. (`IdTech4\Gui`)
- **Hud** — HUD del motore (messaggi, chat, widget di testo, contatore FPS, layout dei glifi) a classi. (`IdTech1\Hud`)
- **IdLib** — Port a classi di idLib, la libreria di base di Doom 3. (`Framework\IdLib`)
- **IdTech** — Descrizione del motore su cui gira il port. (`IdTech1\IdTech`)
- **Ide** — Logica dell'editor degli script DD_IDE senza VCL. (`Strumenti\Ide`)
- **Imaging** — Patch, flat e immagini a classi su buffer, ricampionatore, miniatura dei salvataggi. (`Framework\Imaging`)
- **Info** — Logica delle tabelle `info`. (`IdTech1\Info`)
- **Input** — Tastiera, mouse e joystick. (`Framework\Input`)
- **Iwad** — Ricerca e riconoscimento degli IWAD. (`IdTech1\Iwad`)
- **Jpeg** — Decoder JPEG a classi (port della decompressione di libjpeg 6b). (`Framework\Jpeg`)
- **Keen** — **Completata (#165)**: port a classi di Commander Keen in Keen Dreams, `Keen32` è il gioco in finestra. (`Games\Keen`)
- **Launcher** — Logica del Launcher senza VCL. (`Strumenti\Launcher`)
- **Logging** — Log del motore: `ILog`, canali e sink. (`Framework\Logging`)
- **M2m** — Convertitore MIDI in MUS. (`Framework\M2m`) (paragrafo in `Framework\Zlib`)
- **MapFile** — Lettura e scrittura di `.map`, `.proc`, `.aas` e BSP di id Tech 4 e Quake III. (`IdTech4\MapFile`)
- **MapInfo** — Lettura di UMAPINFO e catalogo delle mappe. (`IdTech1\MapInfo`)
- **MathCore** — Parti generiche: CRC, SHA-1, pile e code di interi, `Extended` in software. (`Framework\MathCore`)
- **Midi** — Sequencer MIDI senza dispositivo, volume ed event feeder. (`Framework\Midi`)
- **Mikmod** — Lettore di moduli tracker. (`Framework\Mikmod`) (paragrafo in `Framework\Zlib`)
- **Models** — Lettura dei modelli 3D (MD2, I3D di Speed, MD5 di id Tech 4). (`Framework\Models`)
- **Mp3** — Decoder MP3 (MPEG-1/2 layer III). (`Framework\Mp3`) (paragrafo in `Framework\Zlib`)
- **MusInfo** — Lettura del lump MUSINFO. (`IdTech1\MusInfo`)
- **NetTransport** — Trasporto UDP separato da `Net`. (`Framework\NetTransport`)
- **Net** — Protocollo dei pacchetti e sincronizzazione dei ticcmd. (`IdTech1\Net`) (paragrafo in `IdTech1\DynLights`)
- **NetQ3** — Rete di Quake III / id Tech 3. (`IdTech4\NetQ3`)
- **Nodes** — Lettura dei nodi di una mappa. (`IdTech1\Nodes`)
- **Obituary** — Testo dei necrologi e tabella dei generi. (`IdTech1\Obituary`)
- **Ogg** — Contenitore Ogg (port di libogg 1.3.x). (`Framework\Ogg`) (paragrafo in `Framework\Zlib`)
- **OpenGl** — Unit del renderer OpenGL storico di id Tech 1. (`IdTech1\OpenGl`)
- **Palette** — Palette, colormap e tabelle di traduzione come classi pure. (`Framework\Palette`)
- **Parity** — Strumenti di parita' del motore. (`IdTech1\Parity`)
- **PascalScript** — Nucleo di Pascal Script (di terzi, modificato). (`Framework\PascalScript`) (paragrafo in `Framework\ScriptHost`)
- **Platform** — Servizi del sistema operativo. (`Framework\Platform`)
- **Pmove** — Movimento del giocatore di Quake III. (`IdTech4\Pmove`)
- **Png** — Codifica e decodifica PNG. (`Framework\Png`)
- **Q3Host** — Lato motore delle chiamate di sistema di `qagame`, `cgame` e `ui` di Quake III. (`IdTech4\Q3Host`)
- **Q3Render** — Renderer di Quake III senza OpenGL. (`IdTech4\Q3Render`)
- **Quake3** — `Quake3Server`, server dedicato a console di Quake III (#254); `Tools\build.bat Quake3Server` (non è in `giochi`: servono i dati di OpenArena). (`IdTech4\Quake3`)
- **Qvm** — Macchina virtuale QVM di Quake III Arena a classi. (`IdTech4\Qvm`)
- **Racing** — Auto, fisica, IA, percorso, giri e tabelle dei tempi di Speed Haste. (`Games\Racing`)
- **Renderer** — Analisi del renderer e fette fredde. (`IdTech1\Renderer`)
- **Scanner** — Scanner dei testi degli script, preprocessore, valutatore di espressioni, AUTOLOAD. (`Framework\Scanner`)
- **Screenshot** — Scrittura degli screenshot. (`Framework\Screenshot`)
- **ScriptEngine** — Collegamento di Pascal Script al motore di id Tech 1. (`IdTech1\ScriptEngine`)
- **Script** — Fetta verticale di Pascal Script. (`Framework\Script`) (paragrafo in `Framework\Png`)
- **ScriptHost** — Collegamento di Pascal Script al motore. (`Framework\ScriptHost`)
- **Serializer** — Serializzatore dei record dei salvataggi. (`Framework\Serializer`)
- **Sndfile** — Contratto `ISndfile` e provider che usa il motore di `LibsSound`. (`Framework\Sndfile`) (paragrafo in `Framework\Sound`)
- **Sound** — Sostituto in Pascal di libsndfile, libvorbis e libflac. (`Framework\Sound`)
- **Specials** — Registro degli special delle linee al posto del grande `case`. (`IdTech1\Specials`)
- **Speed** — Traduzione di `SPEEDH.JCL` di Speed Haste in un WAD in memoria; programmi `Speed32` e `SpeedHaste32` (`Tools\build.bat SpeedHaste32`, gioco di corse, #168). (`IdTech1\Speed`)
- **TableExport** — Scrittura delle tabelle correnti del motore come DEH, ACTORDEF, WEAPONDEF, CSV e sorgente Pascal. (`IdTech1\TableExport`)
- **Texture** — Decoder dei file di immagine delle texture esterne e immagine in memoria. (`Framework\Texture`)
- **TextureDefs** — Lettura delle definizioni delle texture. (`IdTech1\TextureDefs`)
- **Thinkers** — Luci, porte, piattaforme, teletrasporti, passo di pavimenti e soffitti a classi. (`IdTech1\Thinkers`)
- **Threading** — Thread di lavoro e pool del motore. (`Framework\Threading`)
- **ToolsCore** — Codice comune dei tool: annulla/rifai, file recenti, impostazioni, avanzamento, copia di sicurezza. (`Strumenti\ToolsCore`) (paragrafo in `Strumenti\EndoomEditor`)
- **Udmf** — Conversione di una mappa UDMF. (`IdTech1\Udmf`)
- **Video** — Parte del video indipendente dall'API grafica. (`Framework\Video`)
- **Voxel** — Lettura dei file dei voxel e del lump VOXELDEF. (`IdTech1\Voxel`)
- **VoxelEditor** — Editor di voxel (modulo Voxel di DD_Tools). (`Strumenti\VoxelEditor`)
- **Wad** — Lettura e scrittura di WAD, PAK, ZIP e cartelle. (`Framework\Wad`)
- **War** — Lettura di `DATA.WAR` di Warcraft e port a classi di war1 (#191); i dati non sono nel repository; programma `Warcraft32` (#200): `Games\War\CLAUDE.Warcraft32.md`, `Games\War\README.Warcraft32.md`. (`Games\War`)
- **XcomAudio** — Mixer, musica (Adlib e WAV) ed effetti di OpenXcom sopra `Framework\Opl`. (`Games\XcomAudio`)
- **XcomBattle** — Battlescape di OpenXcom (modello e logica senza UI). (`Games\XcomBattle`)
- **XcomBattlescape** — Disegno della battaglia di OpenXcom. (`Games\XcomBattlescape`)
- **XcomBattleStates** — Stati del Battlescape di OpenXcom. (`Games\XcomBattleStates`)
- **XcomEngine** — Motore di OpenXcom a classi senza SDL. (`Games\XcomEngine`)
- **XcomFormats** — Lettura dei formati di dati di UFO. (`Games\XcomFormats`)
- **XcomDebriefing** — Fine missione di OpenXcom. (`Games\XcomDebriefing`)
- **XcomBasescape** — Basescape di OpenXcom a classi senza SDL. (`Games\XcomBasescape`)
- **XcomGeoscape** — Geoscape di OpenXcom a classi senza SDL. (`Games\XcomGeoscape`)
- **XcomMenu** — Stati di Menu\ di OpenXcom. (`Games\XcomMenu`)
- **XcomStrategy** — Gioco strategico di OpenXcom mentre il tempo passa. (`Games\XcomStrategy`)
- **XcomUfopaedia** — Ufopaedia di OpenXcom a classi senza SDL. (`Games\XcomUfopaedia`)
- **XcomUi** — Widget di Interface\ di OpenXcom. (`Games\XcomUi`)
- **Xmi** — Convertitore XMI/CMF in MIDI. (`Framework\Xmi`) (paragrafo in `Framework\Zlib`)
- **Zlib** — Compressione e decompressione zlib. (`Framework\Zlib`)
- **Zone** — Allocatore della zone memory a classi. (`IdTech1\Zone`)
- **OpenGlBinding** — Binding OpenGL di terzi (`dglOpenGL.pas`, strato L3, usato anche da `GameHost`) e registratore delle chiamate OpenGL (`Recorder\`, criterio di parità per le fette del renderer OpenGL); separati da `IdTech1\OpenGl` con la #220. (`Framework\OpenGlBinding`), [Recorder](Framework/OpenGlBinding/Recorder/CLAUDE.md)

## Stile del codice

**Riferimento obbligatorio:** `D:\Progetti\Skema\SupervisioneNats\lib\delphi-neon` (libreria Neon). Prima di scrivere codice nuovo leggere un'unit di `Source\` e imitarla.

Regole ricavate da Neon:

- **Unit**: una responsabilità per unit, nome a punti (`Area.Sottoarea.Nome`), intestazione di licenza, `{$I File.inc}` subito dopo `unit`, poi `interface` / `uses` / `implementation`. Le direttive `{$IFDEF}` iniziano a colonna 0.
- **Indentazione**: 2 spazi, `begin` su riga propria, una riga vuota tra metodi, righe lunghe spezzate sugli argomenti.
- **Nomi**: classi `TNome`, eccezioni `ENome`, interfacce `INome`, campi `FNome`, parametri `ANome`, variabili locali `LNome`, costanti per i messaggi `SNome`, `Result` per il valore di ritorno. Nomi interi e descrittivi, niente abbreviazioni (`LArrayLength`, non `len2`).
- **Firme**: parametri `const` per stringhe e record, `Assigned()` per i controlli su nil, `class function ... static` per le utility senza stato, `overload` esplicito, generics dove evitano duplicazioni.
- **Commenti**: documentazione XML (`/// <summary>`, `/// <remarks>`) sui tipi e sui metodi pubblici; commento breve `//` solo per il *perché* di un punto non ovvio.
- **Errori**: eccezioni dedicate (`raise ENomeException.Create(SMessaggio)`), niente `Exit` silenziosi che nascondono un errore.
- **Visibilità**: `private`/`protected`/`public` esplicite, dati privati accessibili via metodi o property.

### Codice esistente

Il codice storico usa `snake_case` e tipi/funzioni in minuscolo (`P_SetupLevel`, `lumpinfo_t`, `mobj_t`). **Non** rinominare in massa né riformattare: rende illeggibile il diff e la sincronizzazione con il progetto originale. Lo stile Neon vale per il codice nuovo e per le unit riscritte; dentro una funzione storica modificata si mantiene la coerenza locale, ma le funzioni e le classi nuove seguono Neon.

## Principi SOLID

Applicare ai moduli nuovi o riscritti, con buon senso nei percorsi critici per le prestazioni (renderer, thinker, blockmap):

- **S** — una classe/unit, una ragione di cambiare (caricamento dati, rendering, I/O, script e audio non vanno mescolati).
- **O** — estendere con interfacce, strategie o registrazione di classi invece di aggiungere `case`/`if` su tipo nel codice esistente.
- **L** — le classi derivate non restringono i contratti della base (precondizioni, eccezioni, valori ammessi).
- **I** — interfacce piccole e mirate (come `IDynamicMap`, `IDynamicList` in Neon), non una interfaccia "dio".
- **D** — dipendere da interfacce, passare le dipendenze dal costruttore; niente nuove variabili globali o `uses` circolari. I globali del motore (`gamemode`, `devparm`, `lumpinfo`…) restano, ma i moduli nuovi non devono dipendere direttamente da loro: riceverli come parametri.

## Classi e dependency injection (issue #45)

Il codice nuovo o riscritto è **a classi, con le dipendenze iniettate**; lo schema è quello di `<Modulo>\` (interfaccia, engine, client che la riceve dal costruttore, provider/factory).

- Le dipendenze arrivano dal costruttore come **interfacce piccole**; niente `uses` verso unit concrete per ottenere un servizio, niente nuove variabili globali.
- **Composition root**: un solo posto (per il motore `DelphiDoom.Engine.Composition`, per le librerie la loro `*.Factory`/`*.Provider`) conosce le classi concrete e le assembla. Il resto conosce solo le interfacce.
- Si sceglie tra due implementazioni (32/64 bit, DLL/in-process, finto nei test) **iniettando una strategia**, non con `{$IFDEF}` sparsi.
- Ogni classe ha test con un **finto** al posto delle dipendenze (nessun WAD, finestra, audio, rete).
- I globali storici si leggono solo nel composition root o nel codice storico; le classi nuove li ricevono come parametri.

## Una classe per unit

- Ogni unit nuova o riscritta contiene **una sola classe** (o un solo record/interfaccia principale). Il nome dell'unit deriva dal tipo: `TWadReader` → `DelphiDoom.Wad.Reader`.
- Nelle unit nuove i nomi sono a punti con prefisso `DelphiDoom.<Area>.` (come `Neon.Core.*`), non `snake_case`.
- Nella stessa unit possono stare solo i tipi di supporto usati esclusivamente da quella classe (un `enum`, un `record` di parametri, un'eccezione propria). Eccezioni e tipi condivisi vanno in una unit `*.Types`.
- Interfaccia e implementazione in unit separate quando esistono più implementazioni o quando serve sostituire la dipendenza nei test.
- **Non aggiungere classi alle unit storiche enormi** (`IdTech1\Common\d_delphi.pas`, `Framework\PascalScript\ps_runtime.pas`…): creare un'unit nuova e farla usare dal chiamante.
- Le unit storiche con più classi non si spezzano in massa; si separano solo quando la classe viene riscritta.

## Test

- Framework: **DUnitX**, come in `delphi-neon\Tests`. Una fixture (`[TestFixture]`) per ogni unit, una unit di test per ogni classe: `DelphiDoom.Tests.<Area>.<Classe>`, classe `TTest<Classe>`.
- Struttura: cartella `Tests\` alla radice con il progetto console `DelphiDoom.Tests.dpr/.dproj`, `Tests\Source` (una unit per fixture) e `Tests\Data` (file di input). Attributi come in Neon: `[TestFixture]`, `[Category('…')]`, `[Setup]`/`[TearDown]`, `[Test]`, `[TestCase('nome', 'a,b')]`, `Assert.AreEqual`.
- Codice nuovo o riscritto: ogni classe ha i suoi test. Ogni bug corretto in codice testabile (parsing, conversioni di nomi e stringhe, tabelle, formati WAD/savegame) ha un test di regressione che fallisce prima della correzione.
- Test deterministici e isolati: nessun WAD commerciale, nessuna finestra, audio o rete, nessun `sleep`. Dati minimi in `Tests\Data` o costruiti in memoria; ogni test crea e libera le proprie risorse (`Setup`/`TearDown`) e non dipende dall'ordine.
- Ciò che richiede il motore completo (caricamento di un livello, rendering, demo) non si copre con DUnitX: si prova avviando il gioco come descritto in "Build e prove" e si controllano `DATA\LOGS` ed eventuale `crash.txt`.
- Prima di ogni commit: compilare (`Tools\build.bat all`) ed eseguire la suite quando esiste. Descrizioni dei test e commenti di business in italiano, identificatori in inglese.

## Regole Unicode (XE11)

`string`, `Char` e `PChar` sono Unicode (2 byte). Il motore tratta come byte molti dati: per questi usare i tipi a 8 bit.

- Dati binari o testo a 8 bit (lump, WAD, savegame, cheat, script, log, MIDI, ACS, librerie C): `AnsiString`, `AnsiChar`, `PAnsiChar`. Mai `string` letta/scritta con `Move`, `BlockRead`, `BlockWrite` o puntatori.
- Aritmetica su puntatori: `PChar + n` avanza di 2 byte per elemento. Usare `PAnsiChar` o `PByte`.
- Dimensioni dei buffer di caratteri: `Length(buf)` (caratteri), non `SizeOf(buf)` (byte), quando l'API conta caratteri.
- API Windows: le versioni `W` vogliono `PChar`; Winsock, `GetProcAddress`, `WinExec`, le librerie C vogliono `PAnsiChar` (convertire con `PAnsiChar(AnsiString(s))`).
- Costruzione di caratteri da interi: `AnsiChar(x and $FF)`; `Chr(x)` con `x > 255` non tronca più.
- `CreateProcess` può scrivere nel buffer della riga di comando: passare una copia scrivibile (`UniqueString`).
- Formattazione numerica: `FormatSettings.DecimalSeparator`, non le vecchie globali.

## 32 e 64 bit (issue #40)

L'obiettivo è che ogni progetto compili e funzioni sia a Win32 sia a Win64; Win64 compila per tutti i progetti e i giochi software girano (issue #44, vedi "Build e prove"). Nel codice nuovo:

- **Mai** `Integer`/`Cardinal` per contenere un puntatore o un handle: `NativeInt`/`NativeUInt`/`PtrUInt`, o un puntatore tipizzato.
- **Mai** assembler inline (`asm`) né `{$L file.obj}`: Pascal puro; l'`asm` storico si sostituisce con Pascal e test di parità (#41), gli `.obj` OMF spariscono con le riscritture (#42).
- Record dei formati su disco (savegame, WAD, lump) senza puntatori e con `SizeOf` coperto da un test: devono essere uguali a 32 e 64 bit.
- `Extended` a 64 bit vale 8 byte: dove serve una precisione scrivere `Double` in modo esplicito; l'ambiente in virgola mobile (`Set8087CW`) sta dietro una classe, non nel codice che lo usa.
- Le DLL `DD*.dll` devono avere la stessa bitness dell'eseguibile.
- **Trappole trovate nel porting a 64 bit (issue #44)**: (1) `integer(puntatore)` e `longword(puntatore)` troncano senza errore né avviso: la differenza tra due puntatori si scrive con `NativeInt`/`NativeUInt` (il test con `-statehash` e i golden li trova, l'accesso al puntatore tronco è una violazione di accesso con indirizzo `FFFFFFFF........`); `mobj_t.special1/special2` sono `NativeInt` perché Heretic e Hexen ci mettono dei puntatori. (2) Un indice senza segno meno uno (`segs[sub.firstline - 1]`) a 32 bit vale -1, a 64 bit 4294967295: usare `dec(puntatore)`. (3) **Ordine di valutazione**: il compilatore a 32 bit valuta gli argomenti di una chiamata da destra a sinistra, quello a 64 bit da sinistra a destra: `P_SpawnMobj(x + P_Random.., y + P_Random.., ..)` dà posizioni diverse e fa divergere la partita; con più chiamate che consumano il generatore casuale in argomenti diversi si scrive con variabili locali nell'ordine di Win32 (destra-sinistra); `P_Random - P_Random` e `a + b + c` hanno lo stesso ordine nei due compilatori. (4) I record delle API di Windows con puntatori devono avere la dimensione del C (la trappola dei `DDSURFACEDESC2` e' sparita con DirectDraw: `IdTech1\Common\DirectX.pas` e' stato cancellato, issue #189; `Tests\DelphiDoom.Tests.Win64` ha ora solo i puntatori di `d_delphi`). (5) A 64 bit le eccezioni in virgola mobile sono quelle dell'unità SSE: `Set8087CW` non basta, i `.dpr` dei giochi chiamano `SetExceptionMask(exAllArithmeticExceptions)` sotto `{$IFDEF CPUX64}`. (6) `d_delphi` usa le unit di `Framework\MathCore` solo a 64 bit: un `.dpr` che usa `d_delphi` senza il percorso di `Framework\MathCore` le elenca sotto `{$IFNDEF CPUX86}` (come `Framework\Ddc\ddc.dpr`).

**Stato a 64 bit, test e #40**: Win32 e Win64 sono uguali (`Tools\build.bat all Release` compila 33 progetti su 33 a entrambe; le suite di test sono verdi su entrambe). Elenco delle trappole nei test, parità con l'x87, fotogrammi, salvataggi, avvio dei programmi e cosa resta aperto: [docs/STATO_LAVORI.md](docs/STATO_LAVORI.md).
## Aree ancora aperte

- Circa 800 warning di conversione tra `string`, `AnsiString` e `ShortString` (W1057/W1058), firmato/senza segno (W1024) e `Char` negli insiemi (W1050): sistemarli file per file con cast espliciti, non sopprimerli; l'elenco per file è in `logs\REPORT_WARNING.md`. I warning dei cast sugli angoli (W1024) vanno provati con `-timedemo`.
- **Tutto a classi, anche il percorso caldo (issue #185, decisione del 2026-11-12)**: i renderer software e OpenGL, i thinker, la logica di gioco e i savegame non sono più "storici per scelta"; il piano a fasi (strumenti di parità, freddo, logica in un mondo solo, renderer, chiusura) e le regole del percorso caldo (nessuna chiamata virtuale o a interfaccia per colonna, span, pixel, seg o thinker; prestazioni entro il 5% misurate a coppie; un passo che non rispetta parità o prestazioni si annulla) sono in `docs\PIANO_TUTTO_A_CLASSI.md`.
- **Cronaca delle ondate della #185/#244/#245/#246/#247, #44, #189, #163 e #162** (fasi 1 e 2, `p_*` in copia unica, regole per gioco, classi `sealed` di metodi statici, prove di costo dai `.map`, avvisi, codice morto): in [docs/STATO_LAVORI.md](docs/STATO_LAVORI.md) e nei par. 10-13 di `docs\PIANO_TUTTO_A_CLASSI.md`. Regola che resta: un passo non deve cambiare dimensione o byte delle routine calde (prova con `Tools\Verifica\185\Prova-Costo.ps1`, build `clean`) né rompere i golden di parità.
## Radix (issue #169)

`IdTech1\Radix` traduce `RADIX.DAT` (Radix - beyond the void) in un WAD in memoria e ha il programma `Radix32` (`Tools\build.bat IdTech1\Radix\Radix32`, define `DOOM;RADIX`, unit di `IdTech1\Doom\`). Traduttore completo e identico al vecchio; E1M1 si gioca dall'hangar al debriefing con un copione (`-autoscript`), fisica agganciata alle regole di `IdTech1\Doom\` tramite `DelphiDoom.Engine.World.PhysicsExtension`. **Non provato**: partita con tastiera vera, ascolto, confronto a schermo col fork. Stato, elenco "Cosa resta" e punti di estensione: `IdTech1\Radix\CLAUDE.md`; testo storico completo: [docs/STATO_LAVORI.md](docs/STATO_LAVORI.md).


