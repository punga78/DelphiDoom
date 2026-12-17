# Linux64 e Android: cosa impedisce oggi di compilare i giochi software (issue #240)

Scopo della #240: far compilare e girare i giochi software (Doom, Heretic, Hexen, Strife, Radix, Speed Haste, Keen, Greed, War, OpenXcom) anche con `dcclinux64` (Linux64) e `dccaarm64` (Android ARM64) di Delphi 11.3, oltre a Win32 e Win64. Gli strumenti VCL (Launcher, DD_IDE, DD_Tools e le loro librerie) restano solo Windows, come dice l'issue.

**Questo passo (2026-12-15, base `2f4d89600`) e' solo analisi: nessun sorgente Pascal e' cambiato e niente e' stato compilato.** I numeri vengono da uno script a sola lettura, `Tools\Verifica\240\Censisci-Piattaforma.ps1` (regola di conteggio nel par. 1.1, uso in fondo al documento). Tutto cio' che riguarda il comportamento dei compilatori di destinazione e' scritto come **da provare** quando non e' letto dai sorgenti della RTL installata.

## 1. Inventario misurato

### 1.1 Regola di conteggio e confronto con l'issue

Lo script legge i `.pas`, `.inc` e `.dpr` tracciati da git, esclusi `Tests`, `Tools`, `Reference` e `.claude` (**5145 `.pas`**, piu' gli `.inc` e i `.dpr`), e toglie commenti e stringhe prima di contare.

- **Unit legata a Windows** (in modo diretto): ha almeno un `uses` verso una unit esterna di Windows (`Windows`, `Winapi.*`, `Messages`, `MMSystem`, `ShellAPI`, `WinSock`, `ActiveX`, `Ole2`...), della VCL (`Vcl.*`, `Forms`, `Controls`, `Graphics`, `Dialogs`...) o di `System.Win.*`/`ComObj`/`Registry`, non guardato da `{$IFDEF MSWINDOWS}`; oppure un blocco `asm` che un compilatore non x86 vedrebbe (fuori da `{$IFDEF CPUX86}`), oppure `{$L}`. Una unit esterna conta solo se nessun file del repository ha quel nome.
- **Chiamate e tipi delle API** (GDI, WGL, waveOut/midiOut, joystick, finestra e messaggi, `MessageBox`, timer, thread, Winsock, file, DLL, handle): contati **solo nelle unit che hanno un `uses` di Windows**. Senza questo filtro `ShowCursor`, `CreateThread`, `SetCapture`, `PlaySound`, `CopyFile` sono metodi dei giochi (Xcom, Keen, D3Game, Gui...) e gonfiano i numeri (la prima versione contava 363 unit "legate" invece di 191).
- **Rami morti per Delphi 11**: un `uses` sotto una condizione che nomina una versione del compilatore (`VER130`, `DELPHI5`, `DELPHI3UP`, `FPC`, `KYLIX`, `CLX`) si valuta come Delphi 11 e non conta se il ramo e' morto; le altre condizioni (piattaforma, gioco) contano tutti i rami. Limite: una direttiva scritta nella stessa riga del nome (`SysUtils {$IFDEF VER130}, Windows {$ENDIF}` di `ps_utils`) non e' vista, quindi **`ps_utils` e `ps_compiler` risultano legate per un ramo morto** (Delphi 5 e FPC): due falsi positivi noti, lasciati nei numeri.
- **Legata in modo transitivo**: la unit raggiunge con i suoi `uses` (tutti i rami `{$IFDEF}`, nomi risolti preferendo la stessa cartella) una unit legata. E' la misura di "cosa non compila se si toglie Windows".
- **Programmi**: dal `.dpr` le unit con `in`, poi la chiusura degli `uses` con le cartelle di `DCC_UnitSearchPath` del `.dproj`, valutando `{$IFDEF}`/`{$IFNDEF}`/`{$ELSE}` e i `{$IF DEFINED()}` semplici con i define del `.dproj`, di `Doom32.inc` e della piattaforma (`-Piattaforma Win32|Linux64|Android64`). Per i quattro giochi id la chiusura ritrova le unit del `.dpr` (Doom32: 1622 contro 1619 elencate; le 3 in piu' sono unit raggiunte per percorso di ricerca).

**Confronto con l'issue** (2026-11-15: "173 unit su 4451 importano Windows/VCL, grep su `uses`"): oggi le unit `.pas` sono 5145 e quelle legate in modo diretto sono **191**, tutte per un `uses` di Windows/VCL/`System.Win` (l'`asm` visibile a un compilatore non x86 nel perimetro sta in `ps_runtime`, che ha anche gli `uses`, e negli `.inc` di Pascal Script). La differenza viene dal codice nuovo dopo il censimento dell'issue (`IdTech4\Quake3` 7, `IdTech4\Doom3` 2, `IdTech4\Q3Render` 4, le `GameHost.Win.*` e `Games\OpenXcom` 8) e dalla regola (qui contano anche `Ole2`, `ActiveX` e le unit VCL senza prefisso). Di queste **75 sono strumenti** (`Strumenti\DD_IDE` 51, `DD_Tools` 17, `Launcher` 5, `Ide` 2, fuori perimetro): restano **116 unit nel perimetro**.

### 1.2 Totali

| Misura (file `.pas`, `.inc`, `.dpr`) | Occorrenze | File |
|---|---:|---:|
| `uses` di `Winapi`/`Windows`/`Messages`/`MMSystem`/... | 231 | 176 |
| `uses` della VCL | 328 | 69 (68 negli strumenti, 1 nel motore: `i_startup`) |
| `uses` di `System.Win.*`/`ComObj`/`Registry` | 6 | 5 |
| `uses` di FMX | 0 | 0 |
| `uses` gia' guardati da `{$IFDEF MSWINDOWS}` | 2 | 2 |
| `asm` dentro `{$IFDEF CPUX86}` (gia' con il ramo Pascal) | 30 | 3 (`d_delphi` 22, `m_fixed` 7, `r_softlights` 1) |
| `asm` visibile a un compilatore non x86 | 49 | 7 (Pascal Script `x86.inc` 6, `x64.inc` 2, `arm.inc` 1, `powerpc.inc` 1, `ps_runtime` 2; SynEdit 37, strumenti) |
| `{$L}` / `{$LINK}` | 0 | 0 |
| direttive con `CPUX86`/`CPU386` | 247 | 34 |
| direttive con `CPUX64` | 58 | 34 |
| direttive con `MSWINDOWS`/`WIN32`/`WIN64` | 50 | 9 (quasi tutte Pascal Script e SynEdit) |
| direttive con `LINUX`/`POSIX`/`ANDROID` | 24 | 10 (tutte di terzi: Pascal Script, SynEdit, `dglOpenGL`; vedi par. 3.4) |
| API GDI / WGL | 76 / 357 | 20 / 9 (WGL quasi tutto in `dglOpenGL`) |
| API waveOut/midiOut/MCI | 58 | 6 |
| API finestra, messaggi, tasti (`WM_*`, `VK_*`, `PeekMessage`...) | 550 | 52 |
| API thread e sincronizzazione / timer / Winsock / file / DLL | 21 / 6 / 29 / 28 / 84 | 6 / 3 / 4 / 13 / 19 |
| tipi di Windows (`HWND`, `HDC`, `TMsg`, `WPARAM`...) | 605 | 72 |
| `LongInt`/`LongWord` | 5549 | 282 (`IdTech1\Base` 3491 in 129 file, quasi tutti `.inc` del renderer) |
| ... dentro un `packed record` | 38 | 11 |
| ... come tipo dichiarato (`X = LongWord`, `array of LongWord`) | 13 | 12 (par. 1.5) |
| `Extended` come tipo | 282 | 32 (110 in `mdl_script_functions`, 40 `psi_system`; nessuno in un `packed record`) |
| `packed record` | 363 | 85 |
| `Set8087CW`/`Get8087CW` | 43 | 16 (i 10 `.dpr` dei giochi id, Xcom `FloatMode`, i contesti GL) |
| `PChar` | 260 | 57 |
| `AnsiString`/`PAnsiChar`/`AnsiChar`/`RawByteString` | 7773 | 997 |
| `ShortString`/`string[n]` | 403 | 90 (Doom 111, Strife 107, Heretic 53, Hexen 45, Base 42) |
| `external` / `stdcall` | 9 / 3436 | 6 / 103 (`stdcall` quasi tutto `dglOpenGL` e i contratti delle DLL `DD*`) |
| righe con `'\'` in una stringa, nei soli `.pas` fuori dagli strumenti | 298 | 132 (percorsi e sequenze di escape; le 22.269 dei `.dpr` sono `in '..\'`, non contano: vedi par. 3.4) |

### 1.3 Per area

Unit `.pas`; **dirette** = legate in modo diretto; **trans.** = legate in modo transitivo; **port.** = portabili in modo transitivo. Solo le aree con almeno una unit legata o con un numero che serve al piano; tutte le altre (`L0`: `Bytes`, `CommandLine`, `Configuration`, `GameMath`, `Geometry`, `IdLib`, `Logging`, `MathCore`, `Yaml`; `L1`: `Cinematic`, `Compression`, `Flic`, `Imaging`, `M2m`, `Ogg`, `Opl`, `Palette`, `Sound`, `Texture`; `L2`: `Audio`, `AudioMix`, `Console`, `Models`, `Scanner`, `Screenshot`, `Serializer`; `IdTech1`: 33 librerie da `Acs` a `Zone`; `IdTech4`: 12 su 16; `Games\Racing` e 14 delle 16 `Xcom\*`) hanno **0 unit legate, nemmeno in modo transitivo**.

| Strato | Area | Unit | Dirette | Trans. | Port. | Cosa le lega |
|---|---|---:|---:|---:|---:|---|
| L0 | `Framework\Base\Clock` | 8 | 2 | 3 | 5 | `WindowsCounters` (`QueryPerformanceCounter`), `WindowsTimerResolution` (`timeBeginPeriod`) |
| L0 | `Framework\Sistema\Platform` | 23 | 7 | 8 | 15 | le sette `Windows*` (versione, CPU, DPI, unita', priorita'), `ExecutableInfo`, `WindowsClipboard` |
| L0 | `Framework\Base\Threading` | 10 | 1 | 3 | 7 | `WorkerThread` (`CreateEvent`/`WaitForSingleObject`) |
| L0 | `Framework\Sistema\NetTransport` | 10 | 3 | 3 | 7 | `WinsockTransport`, `Datagram.WinsockSocket`, `Datagram.WinsockUdp` |
| L0 | `Framework\Formati\Zlib` | 7 | 1 | 1 | 6 | `Loader` (DLL) |
| L1 | `Framework\Formati\Jpeg`, `Png`, `Sndfile`, `Xmi`, `Wad` | 142 | 6 | 8 | 134 | i `Loader` delle DLL `DD*` (non servono: si usa l'engine in-process) |
| L1 | `Framework\Audio\Midi\Midi` | 9 | 1 | 1 | 8 | `Midi.Win.ShortOutput` (`midiOutShortMsg`) |
| L1 | `Framework\Audio\Formati\Mikmod` | 27 | 2 | 4 | 23 | `Tracker.WaveOut`, `Tracker.WindowsOutput` |
| L1 | `Framework\Audio\Formati\Mp3` | 23 | 3 | 9 | 14 | `mp3_Header`, `mp3_Layer3` (`uses Windows` per poco), `Loader` |
| L2 | `Framework\Sistema\Input` | 11 | 3 | 4 | 7 | `WindowsKeyboard`, `WindowsMouse`, `WindowsSystem` (joystick `joyGetPosEx`) |
| L2 | `Framework\Sistema\Video` | 32 | 5 | 6 | 26 | `WindowHost.Intf` e `WindowMessages.Intf` (**contratti con `HWND`**), `WindowMessages`, `WindowsDisplayMetrics`, `WindowsDisplayModeSource` |
| L3 | `Framework\Sistema\GameHost` | 25 | 9 | 13 | 12 | le nove `Win.*` (finestra, GDI, OpenGL/WGL, waveOut, tastiera, messaggi, cursore) |
| L3 | `Framework\Sistema\OpenGlBinding` | 1 | 1 | 1 | 0 | `dglOpenGL` (WGL, `LoadLibrary`) |
| L3 | `Framework\Scripting\PascalScript` | 8 | 3 | 6 | 2 | `ps_runtime` (`ActiveX`, `Windows` se non c'e' `PS_NOIDISPATCH`; chiamate native in `x86.inc`/`x64.inc`); `ps_utils` e `ps_compiler` sono i due falsi positivi del par. 1.1 (rami di Delphi 5 e FPC) |
| L3 | `Framework\Scripting\Script`, `ScriptHost`, `Ddc` | 92 | 4 | 50 | 42 | `Script.Loader`, `ScriptHost.Dll.WindowsLibrary`, `ddc_base`, `ddc` (DLL) |
| IdTech1 | `IdTech1\Common` | 1 | 1 | 1 | 0 | `d_delphi`: `uses Windows` nell'implementation per `ZeroMemory` (10), `GetEnvironmentVariable`, `DeleteFile` |
| IdTech1 | `IdTech1\Base` | 480 | 20 | 401 | 79 | facciate `i_*` (`i_main`, `i_mainwindow`, `i_video`, `i_system`, `i_io`, `i_threads`, `i_midi`, `i_crashlog`, `i_startup` con la VCL) e classi `Engine.Video.*` (GDI), `Engine.Input.*`, `Engine.Midi.StreamPlayer`, `Engine.Music.MusBackend`, `Audio.Mp3Player`, `Engine.System.ShutdownPlan` |
| IdTech1 | `IdTech1\EngineSystem` | 23 | 6 | 8 | 15 | `WindowsCrashLogger`, `WindowsCrashMemory`/`64`, `WindowsMciSequencer`, `WindowsMidiNotifyWindow`, `FileCrashSink` |
| IdTech1 | `IdTech1\Doom`, `Heretic`, `Hexen`, `Strife` | 180 | 0 | 175 | 5 | nessuna diretta: tutte attraverso `Base` |
| IdTech1 | `IdTech1\Radix`, `Speed` | 150 | 0 | 44 | 106 | attraverso `Base` |
| IdTech1 | `IdTech1\ScriptEngine` | 9 | 0 | 9 | 0 | attraverso Pascal Script |
| IdTech1 | `IdTech1\Glbsp`, `Iwad`, `GlContext` | 43 | 5 | 9 | 34 | `Glbsp.Level.Processor` (`Winapi.Windows`), `Loader`; `Iwad.SteamRegistry` (registro di Windows); `GlContext` (WGL) |
| IdTech1 | `IdTech1\OpenGl\Legacy` | 66 | 5 | 63 | 3 | `gl_main`, `gl_render`, `GlContext`, `GlFrameEnder`, `mdl_dllmodel` (fuori dalla #240: renderer OpenGL) |
| Games | `Games\Greed` | 171 | 4 | 6 | 165 | `Composition`, `Net.*` (Winsock), `ScanCodes` (`VK_*`) |
| Games | `Games\War` | 306 | 1 | 4 | 302 | `Composition` |
| Games | `Games\Keen` | 112 | 0 | 2 | 110 | nessuna diretta (passa da `GameHost`) |
| Games | `Games\OpenXcom` | 24 | 8 | 10 | 14 | il programma: finestra, GDI/OpenGL, cartelle |
| Games | `Games\Xcom\Engine` | 93 | 2 | 2 | 91 | `DiskSaveCatalog` (`external`), `DiskFileSystem` |
| IdTech4 | `Doom3`, `Q3Render`, `Quake3` | 156 | 13 | 26 | 130 | finestra e WGL dei due programmi (non sono nel perimetro dell'issue) |

**Il dato che conta per il piano.** Le 401 unit di `Base` legate in modo transitivo (e le 175 dei quattro giochi) non sono 401 problemi: `-Nodi` misura, per ogni unit legata, quante unit la raggiungono con i loro `uses`, e le prime 27 sono raggiunte **ciascuna da 637-698 unit**, la ventottesima da 44 (le `uses` dell'implementation del codice storico di id Tech 1 si richiamano a vicenda, quindi chi raggiunge una di quelle unit raggiunge quasi tutte le altre; la componente fortemente connessa non e' stata calcolata). Rifatto il conto con `-Ignora` su quelle 27 (cioe' "se queste fossero portate"): **`IdTech1\Base` scende da 401 a 22 unit legate in modo transitivo (458 portabili su 480), `Doom`, `Heretic`, `Hexen`, `Strife`, `ScriptEngine`, `ScriptHost`, `Video` e `Console` a 0**.

Le 27 unit nodo: `d_delphi`; `ps_utils`, `ps_compiler`, `ps_runtime`; `dglOpenGL`; `ScriptHost.Dll.WindowsLibrary`; `Video.WindowMessages.Intf`, `Video.WindowHost.Intf`, `Video.WindowMessages`, `Video.WindowsDisplayModeSource`, `Video.WindowsDisplayMetrics`; `Threading.WorkerThread`; `GlContext.PixelFormat`, `GlContext.FullScreenMode`; `i_mainwindow`, `i_startup`, `i_system`, `i_main`, `i_video`, `i_threads`, `i_io`, `Engine.Video.ModeHost`; e cinque unit di `OpenGl\Legacy` (`gl_main`, `gl_render`, `GlContext`, `GlFrameEnder`, `mdl_dllmodel`), che il programma software non collega ma che il grafo per nome (tutti i rami) vede.

### 1.4 Per programma

Chiusura degli `uses` del programma con i define della piattaforma (unit `.pas` del repository; "esterne" sono le unit della RTL/VCL di Windows raggiunte):

| Programma | Unit | Legate | Esterne Windows / VCL / `System.Win` | Legate per area |
|---|---:|---:|---|---|
| `Doom32` | 1622 | 56 | 9 / 7 / 2 | `Base` 19, `EngineSystem` 6, `Platform` 6, `Video` 5, `PascalScript` 3, `Input` 3, `Clock` 2, `Mp3` 2, `GameHost` 2, altre 8 |
| `Heretic32` | 1604 | 56 | 9 / 7 / 2 | come Doom |
| `Hexen32` | 1561 | 56 | 9 / 7 / 2 | come Doom |
| `Strife32` | 1618 | 56 | 9 / 7 / 2 | come Doom |
| `Radix32` | 1737 | 57 | 9 / 7 / 2 | come Doom, `Base` 20 |
| `SpeedHaste32` | 1701 | 56 | 9 / 7 / 2 | come Doom |
| `Speed32` (console: traduce `SPEEDH.JCL` e fa correre le auto del computer, nessuna finestra) | 127 | **0** | 0 | - |
| `Keen32` | 202 | 18 | 4 / 0 / 0 | `GameHost` 7, `Platform` 6, `Input` 3, `Clock` 2 (nessuna di `Games\Keen`) |
| `Greed32` | 290 | 23 | 5 / 0 / 0 | `GameHost` 7, `Platform` 6, `Greed` 4, `Input` 3, `Clock` 2, `NetTransport` 1 |
| `Warcraft32` | 417 | 11 | 4 / 0 / 0 | `GameHost` 7, `Clock` 2, `Midi` 1, `War` 1 |
| `Xcom32` | 894 | 29 | 6 / 0 / 0 | `OpenXcom` 8, `GameHost` 8, `Platform` 6, `Xcom\Engine` 2, `Mp3` 2, `Clock` 2, `OpenGlBinding` 1 |
| `ddc` (console) | 3 | 2 | 1 / 0 / 0 | `Ddc` 2 (carica le `ddc_*.dll`) |
| `ddc_doom` (DLL) | 1543 | 55 | 9 / 7 / 2 | come Doom |
| `Doom3`, `Quake3Server` (fuori perimetro) | 696 / 874 | 13 / 25 | 5 / 6 | `GameHost`, finestra e WGL |

Le 7 unit VCL raggiunte dai giochi id (`Forms`, `Controls`, `Graphics`, `Dialogs`, `StdCtrls`, `ExtCtrls`, `ComCtrls`) vengono **tutte da `i_startup`**, la finestra di avvio (`i_startup.dfm`): e' l'unico uso della VCL nei giochi. `System.Win.Registry` viene da `Iwad.SteamRegistry`, `ActiveX`/`ComObj` da Pascal Script.

**Con i define di Linux64 e di Android64 (`-Piattaforma`) la tabella e' identica, riga per riga**: nessun `uses` del perimetro e' oggi condizionato alla piattaforma (i soli `{$IFDEF MSWINDOWS}` sono di Pascal Script e di SynEdit), quindi il compilatore di destinazione vedrebbe le stesse 56 unit di Windows in `Doom32`. Le unit `Windows*` non si possono "spegnere" con un define: vanno tolte dalla chiusura spostando la scelta nel composition root (par. 3.1).

Elenco completo per programma: `Censisci-Piattaforma.ps1 -Elenco Doom32` (le 56 unit con il motivo).

### 1.5 Tipi che cambiano larghezza: il rischio che non si vede

**`LongInt` e `LongWord` sono di 8 byte sulle piattaforme POSIX a 64 bit** (Linux64, Android64, come `long` del C in LP64). Fonte: la RTL installata lo prevede (`System.pas:249`, `{$IF SizeOf(LongInt) = 8} {$DEFINE LONGINT64}`, e i rami `LONGINT64` di `HRESULT` e delle eccezioni); la documentazione Embarcadero (`Simple Types`) non e' stata letta in questo passo (pagina non raggiungibile): **da confermare con un test `SizeOf` sul primo eseguibile Linux64** (fetta 1). Su Win32 e Win64 restano di 4 byte, quindi oggi nessun test lo vede. Conseguenze, senza errori di compilazione:

- `angle_t = LongWord` (`IdTech1\Base\tables.pas:76`): gli angoli BAM contano sul giro a 32 bit (`ANG90 + ANG270`, `angle shr ANGLETOFINESHIFT`, i confronti con `ANG180`): a 64 bit indici di `finesine` e confronti cambiano e la partita diverge (`-statehash`).
- Buffer di pixel a 32 bit dichiarati `LongWord`: `TLongWordArray` (`d_delphi:55`), `TEnginePalette` (`Engine.Palette.Intf:17`), `ds32_t`, `dc32_t`, `dihertable_t`, `hirestable_t`, `TVideoLongWordRow`, `TLongWordRow`/`TLongWordRow4` (`Video.Stretch`, `Video.RectCopy`): il passo raddoppia, il fotogramma a 32 bit si rompe (e le tabelle `hirestable_t` raddoppiano di memoria).
- **Record su disco** con `LongInt`/`LongWord` in un `packed record` (38 campi in 11 file): `maptexture_t` e i record del livello in `r_defs` (12; `maptexture_t.filler` e' letto dal lump TEXTURE1), `Texture.Decoder.Bmp` (intestazione BMP), `TextureDefs.Types`, `r_visplanes`, `r_voxels`, `s_sound`, `radix_actions` (4), `Strife\p_dialog` (record dei dialoghi letti dal lump), `ps_runtime`. Un lump letto con `SizeOf` di un record allargato legge byte sbagliati.
- I `LongInt` locali dei `.inc` del renderer (3491 in `Base`) sono per lo piu' contatori e frazioni: piu' larghi non cambiano il risultato se non contano sul giro (`frac := frac + fracstep` a 32 bit **si**). Vanno trattati come gli altri, con la stessa sostituzione.

**Sostituzione proposta**: `LongWord` -> `Cardinal` (o `UInt32`), `LongInt` -> `Integer` (o `Int32`) in tutto il codice dei giochi. Su Windows sono **lo stesso tipo**, quindi il codice generato non cambia e si prova su Windows senza il compilatore di destinazione: build pulita, `Prova-Costo.ps1` (routine uguali byte per byte), golden di parita' 88/88. I record su disco ricevono un test `SizeOf` (gia' regola del repository), che sul primo eseguibile Linux64 diventa la prova vera.

**`Extended`**: 10 byte su Win32, 8 su Win64 e su ARM64, **16 byte con precisione a 80 bit (x87) su Linux64** (la RTL installata ha i rami `EXTENDEDIS16BYTES` in `System.pas:111` e `System.Math.pas:55`). Nessun `Extended` sta in un `packed record` (0). Il rischio e' la **parita'**, ed e' una divergenza prevista, non solo da provare: `DelphiDoom.MathCore.X87Double` (6 punti, righe 151-313) e `DelphiDoom.MathCore.FixedMath` (righe 143, 440, 462, 580) scelgono con `{$IF SizeOf(Extended) > SizeOf(Double)}` la via "nativa", scritta per gli intermedi a 80 bit della FPU x87 di Win32 (per esempio l'arrotondamento veloce `LValue + 6755399441055744.0` di `FixedMath:462`). Su Linux64 la condizione e' vera (16 > 8) ma le operazioni tra `Double` girano in SSE a 53 bit: la via nativa li' da' numeri diversi da Win32. **Proposta (fetta 1)**: la guardia diventa `{$IFDEF CPUX86}` (su Win32 e' la stessa scelta, quindi codice identico e provabile con `Prova-Costo`; su Win64, Linux64 e Android64 si prende la via esatta gia' provata a Win64). Android64 (`Extended` di 8 byte) prende gia' la via esatta come Win64 (golden dello stato uguali a 32 e 64 bit).

**`CPUX64` non vuol dire "64 bit"**: Linux64 definisce `CPUX64`, Android64 no (`CPUARM64`). I rami scritti per Win64 con `{$IFDEF CPUX64}` (58 direttive in 34 file) su Android non scattano: `SetExceptionMask(exAllArithmeticExceptions)` dei 10 `.dpr` dei giochi id, `MaxListSize` di `d_delphi:631` (sopra i 2 GB a 64 bit con il ramo `else`), `ps_runtime` che su Android64 include `x86.inc`, i nomi `DD*64.dll` delle `*.Intf`. Dove si intende "64 bit" va `CPU64BITS` (definito anche a Win64: il cambio si prova su Windows); `{$IFNDEF CPUX86}` copre gia' i due casi (e' la forma usata dai rami in Pascal di `m_fixed`, `r_slopes`, `r_3dfloors`). `Set8087CW` esiste solo su x86/x64: su ARM64 i `.dpr` non compilano finche' non sta dietro una classe (regola gia' scritta in CLAUDE.md, "l'ambiente in virgola mobile sta dietro una classe").

### 1.6 Cosa e' installato su questa macchina (letto, non eseguito)

In `C:\Program Files (x86)\Embarcadero\Studio\22.0`: `bin\dcclinux64.exe` c'e', **`dccaarm64` no**; `lib\linux64\release` ha la RTL (2001 file) ma **nessuna unit FMX** (solo due `.res`: FMXLinux non e' installato); `lib\android64\release` ha 180 file, solo FireDAC (**la piattaforma Android non e' installata**); i sorgenti `source\rtl\posix` (`Posix.Pthread`, `Posix.Dlfcn`, `Posix.SysSocket`, `Posix.Time`, `Posix.Unistd`...) e `source\rtl\linux` ci sono, `source\rtl\android` no. Il compilatore non e' stato avviato (consegna di questo passo). Delphi del repository gira in una VM: va verificato che la VM abbia la stessa installazione e il PAServer / SDK Linux (sysroot) per il collegamento.

## 2. Cosa e' gia' portabile

- **Quasi tutto il codice a classi.** Delle aree senza nessuna unit legata, nemmeno in modo transitivo: tutto `L0` tranne `Clock`, `Platform`, `Threading`, `NetTransport`, `Zlib` (e in queste le unit legate sono solo le classi `Windows*`/`Winsock*`/`Loader`); tutto `L1` tranne i `Loader` delle DLL, `Midi.Win.ShortOutput`, `Tracker.WaveOut` e due unit di `mp3`; `L2` tranne `Input` e `Video` (3 e 5 unit); 33 librerie di `IdTech1` (da `Acs` a `Zone`, tra cui `Thinkers`, `Renderer`, `Hud`, `Automap`, `ActorDef`, `Dehacked`, `MapInfo`, `Udmf`, `Net`, `Demo`); `Games\Racing`, 14 aree `Xcom\*` su 16, `Games\Keen` (110 su 112), `Games\War` (302 su 306), `Games\Greed` (165 su 171). `Speed32` (127 unit; oggi un programma a console che traduce `SPEEDH.JCL` e fa una corsa delle auto del computer, senza finestra) **non tocca Windows**.
- **I contratti di piattaforma ci sono quasi tutti** e l'implementazione di Windows e' gia' una classe a parte scelta da una factory o dal composition root:

| Servizio | Contratto | Implementazione Windows | Portabile cosi' com'e'? |
|---|---|---|---|
| tempo | `IClockCounters`, `IClockSource`, `ITimerResolutionSystem` (`Framework\Base\Clock`) | `TWindowsClockCounters`, `TWindowsTimerResolutionSystem` | si' (interi e `Sleep`) |
| thread | `IWorkerThread`, `IWorkerThreadFactory`, `IWorkerPool` (`Framework\Base\Threading`) | `TWorkerThread` (eventi di Windows) | si' |
| audio PCM | `IGameHostPcmOutput`, `IGameHostPcmSource` (`GameHost.Audio.Intf`); il motore id ci passa gia' (`TEngineWaveOutSoundDevice` usa solo `IGameHostPcmOutput`) | `TGameHostWinPcmOutput` (waveOut) | si' |
| uscita dei moduli tracker | `ITrackerAudioDevice`, `ITrackerWorker` | `TTrackerWaveOutDevice`, `TTrackerThreadWorker` | si' |
| MIDI | `IMidiShortOutput` (`Framework\Audio\Midi\Midi`) | `Midi.Win.ShortOutput` (`midiOut`), `WindowsMciSequencer` | si', ma serve un sintetizzatore (par. 3.3) |
| video dei giochi non id | `IGameHostVideoDevice`, `IGameHostWindowStyle`, `IGameHostWindowPlacement`, `IGameHostFilteredDisplay` | `GameHost.Win.GdiVideoDevice`, `Win.OpenGlVideoDevice` | si' |
| eventi e tasti | `IGameHostEventSink`, `IGameHostKeyboard`, `IGameHostKeyState`, `IGameHostMouseState`, `IGameHostCursorArea` | `Win.Keyboard`, `Win.MessageTranslator`, `Win.CursorArea` | si', ma i codici tasto sono i `VK_*` di Windows (par. 3.1) |
| input del motore id | `IKeyboardSystem`, `ICursorSystem`, `IJoystickSystem`, `IKeyMap` (`Framework\Sistema\Input`) | `Windows*` | **no**: `IJoystickSystem.Capture(AWindow: THandle)`, codici `VK_*` |
| presentazione del motore id | `IEngineFramePresenter` (`Engine.Video.FramePresenter.Intf`) | `TEngineGdiPresenter` | si' |
| finestra del motore id | `IVideoWindowHost` (`Video.WindowHost.Intf`), `Video.WindowMessages.Intf` | `Engine.Video.WindowHost` | **no**: espongono `HWND` (sono due dei 27 nodi) |
| finestra dei giochi non id | nessuno: `TGameHostFactory.CreateWindow` restituisce la classe concreta `TGameHostWinWindow` | - | **no**: la usano 6 composition (Keen, Greed, War, Xcom, Doom3, Quake3) |
| rete | `INetUdp`, `INetDatagramSocket`, `INetTransport` | `WinsockUdp`, `WinsockTransport` | si' |
| file e cartelle | `IFileStore`, `ITempFiles`, `IDataFolderLocator`, `IFolderFiles` (`Framework\Sistema\Platform`) | `TFileStore` (SysUtils), `DataFolder.Disk` | si' (gia' RTL), ma vedi maiuscole (par. 3.4) |
| sistema | `IOperatingSystemInfo`, `ICpuInfo`, `IDisplayDpi`, `IDriveInfo`, `IThreadPriority`, `IExecutableInfo` | le `Windows*` di `Platform` | si' (`IDisplayDpi.WindowDpi(AWindow: NativeUInt)` e' un handle generico) |
| crash | `ICrashSink`, `ICrashFileSink`, `ICrashMemory`, `IFatalErrorHandler` (`EngineSystem`) | `WindowsCrashLogger`, `WindowsCrashMemory`/`64` | si' (il gestore delle eccezioni e la lettura dello stack si riscrivono: `signal`/`backtrace` su POSIX) |
| MIDI del motore id | `IMidiStreamSequencer`, `IMciSequencer`, `IMidiNotifyWindow`, `ILegacyMidiPlayer` (`EngineSystem`) | `WindowsMciSequencer`, `WindowsMidiNotifyWindow` | contratti si'; implementazione da sostituire con il sintetizzatore (par. 3.3) |
| DLL `DD*` | i `*.Client` ricevono l'interfaccia dal costruttore | i `*.Loader` | non servono: gli engine in-process sono gia' quelli usati dal motore (`Framework\Formati\Zlib\CLAUDE.md`) |

- **I rami in Pascal dell'`asm` esistono gia'**: `d_delphi` (22 blocchi), `m_fixed` (7), `r_softlights` (1) hanno l'`asm` solo sotto `{$IFDEF CPUX86}` e il ramo Pascal provato a Win64 con i golden (#41, #43). Il resto dell'`asm` nel perimetro e' di Pascal Script (par. 3.2).
- **La parita' senza x87 esiste gia'**: a 64 bit il renderer usa `TX87Double`/`TSoftExtended` (#40) e le impronte dello stato a 64 bit coincidono con i golden a 32 bit; Android64 (senza `Extended` a 80 bit come Win64) eredita la stessa via.
- **I dati a 8 bit sono gia' `AnsiString`/`TBytes`** (7773 occorrenze in 997 file, regola Unicode del repository): con Delphi 10.4+ `AnsiString`, `RawByteString` e `UTF8String` esistono anche sui compilatori LLVM (l'ARC e' stato tolto in 10.4). `ShortString` (403 occorrenze, quasi tutte nelle tabelle dei giochi id) e' **da confermare** sui due compilatori: e' il primo errore che il compilatore di destinazione dira'.

## 3. Cosa serve

### 3.1 Interfacce di piattaforma da completare (iniettate, scelte nel composition root)

1. **Finestra e ciclo dei messaggi** (`IGameHostWindow`, nome da decidere): `Pump`, `SetMode`, `SetTitle`, `State`, `PictureRect`, `OutputRect`, al posto della classe concreta `TGameHostWinWindow` nelle 6 composition; per il motore id la stessa cosa al posto di `i_mainwindow`/`i_main` (`WindowProc`, `DoomMain`) e di `IVideoWindowHost` con `HWND` (il tipo dell'handle diventa `NativeUInt` opaco o sparisce dal contratto). E' la strategia "finestra e ciclo dei messaggi" gia' prevista in `docs\EXE_UNICO.md` par. 2.2 (`IEngineVideoBackend`): **una sola interfaccia per le due issue**.
2. **Codici dei tasti**: oggi i contratti usano i `VK_*` di Windows (`IGameHostKeyboard.CharacterOf(AVirtualKey, AScanCode)`, `IKeyMap.Translate`, `Greed.ScanCodes`, `Keen.KeyboardPump`). Si tengono i `VK_*` **come valori del contratto** (costanti proprie in `GameHost.Types`/`Input.Types`, non da `Winapi.Windows`) e il backend non Windows traduce i suoi codici in quelli: nessun gioco cambia.
3. **Joystick**: `IJoystickSystem.Capture(AWindow: THandle)` -> un `Capture` senza finestra (l'handle lo tiene la classe di Windows).
4. **Audio**: nessun contratto nuovo per gli effetti (`IGameHostPcmOutput`); una seconda implementazione (SDL3 o ALSA/PulseAudio su Linux, AAudio/OpenSL ES su Android).
5. **MIDI**: `IMidiShortOutput` resta; sotto, un sintetizzatore software che scrive nel `IGameHostPcmSource` (par. 3.3).
6. **Avvio**: `i_startup` (la finestra VCL di avvio) diventa una strategia "schermo di avvio" con un'implementazione nulla o a console; e' l'unico uso della VCL nei giochi.
7. **Messaggi d'errore**: `i_io` (`MessageBox`) -> strategia "avviso all'utente" (console/log su Linux, `Toast`/log su Android).
8. **Ambiente in virgola mobile**: `Set8087CW`/`SetExceptionMask` dei `.dpr` dietro una classe (gia' regola del repository), una implementazione per x86/x64 e una per ARM64.
9. **Cartella dei dati e file**: `IDataFolderLocator` con una strategia Android (cartella dell'app, WAD copiati dall'utente o dalle risorse) e una **ricerca dei file senza distinzione di maiuscole** in `IFolderFiles` (vedi par. 3.4).
10. **Registro di Steam** (`Iwad.SteamRegistry`): strategia di ricerca degli IWAD per piattaforma (su Linux le cartelle di Steam in `~/.steam`, su Android nessuna).

Dove le factory delle librerie scelgono oggi la classe di Windows (`TClockFactory`, `TPlatformFactory`, `TGameHostFactory`, `TThreadingFactory`...), la scelta della piattaforma va **solo** nelle `*.Factory` e nei composition root, con classi `*.Windows*`/`*.Posix*`/`*.Android*` in unit separate. Un `{$IFDEF MSWINDOWS}` confinato li' e' una scelta di piattaforma, non un `{$IFDEF}` sparso; va deciso se ammetterlo o se avere una factory per piattaforma scelta dal `.dpr` (par. 5).

### 3.2 Cosa va riscritto o sostituito

- **`d_delphi`** (nodo 1, raggiunto da 698 unit): togliere `uses Windows` (10 `ZeroMemory` -> `FillChar`, `GetEnvironmentVariable` e `DeleteFile` di `SysUtils`). Piccolo, provabile su Windows con i golden.
- **Pascal Script** (`ps_utils`, `ps_compiler`, `ps_runtime`, nodi 2-4): gli `uses` di Windows di `ps_utils` e `ps_compiler` sono gia' morti con Delphi 11 (`VER130`, `DELPHI5`, `PS_FPC_HAS_COM`); `ps_runtime` prende `ActiveX`/`Windows` per l'`IDispatch` nell'interface (su Linux `PascalScript.inc:44` definisce `CLX` con `LINUX` e `CLX` definisce `PS_NOIDISPATCH` a riga 62, quindi quel ramo si spegne da solo; su Android no) e `ComObj` nell'implementation (`ps_runtime.pas:1423`, sotto `DELPHI3UP`, `!FPC`, `!KYLIX`: `{KYLIX}` della riga 44 e' un commento, quindi `ComObj` resta anche su Linux e va guardato con `MSWINDOWS`; la libreria e' di terzi: `docs\StileEsclusi.txt`). Va letto anche cosa altro accende `CLX` (unit della vecchia CLX di Kylix?) alla prima compilazione; **le chiamate native** dello script verso le funzioni registrate dal motore (`psi_*`) passano dall'assembler di `x86.inc`/`x64.inc` (incluse da `ps_runtime.pas:13204`: `x64.inc` con `CPUX64`, altrimenti `x86.inc`). `x64.inc` ha due rami: `{$IFDEF WINDOWS}` con l'ABI di Windows x64 (`asm` a riga 35) e `{$ELSE}` (riga 150) con l'ABI System V scritto per FPC su Linux (`asm` a riga 177): su Linux64 si userebbe il secondo, **se `dcclinux64` accetta l'assembler inline** (da confermare con la prima compilazione, fetta 5: se non lo accetta, ogni `asm` fuori da `{$IFDEF CPUX86}` blocca anche Linux64). Su Android64 `CPUX64` non c'e' e `ps_runtime` include `x86.inc` (assembler x86): non compila, e per ARM64 non esiste un ramo (`arm.inc` e' ARM a 32 bit di FPC). Due vie: (a) portare dalla versione corrente di Pascal Script la chiamata con `System.Rtti.Invoke` (da verificare che esista nella versione a cui il fork puo' allinearsi); (b) registrare le funzioni del motore con un adattatore Pascal per firma (nessuna chiamata generica). E' il **rischio piu' alto** per i giochi id (gli script e ACTORDEF con le funzioni di script).
- **Le 20 unit di `Base` e le 6 di `EngineSystem`**: le facciate `i_*` diventano deleghe a classi `Engine.*` scelte in `ComposeEngine` (come gia' fatto per audio, video e input in parte); le classi di Windows restano.
- **Le 7 unit di `Framework\Sistema\Video`/`Input` con `HWND` e messaggi** (par. 3.1).
- **I tipi**: sostituzione `LongWord`/`LongInt` (par. 1.5), `CPUX64` -> `CPU64BITS` dove si intende "64 bit".

### 3.3 Cosa si lascia fuori

- Gli strumenti VCL (75 unit: `DD_IDE`, `DD_Tools`, `Launcher`, `Ide`), come dice l'issue; e i `Loader` delle DLL `DD*` (gli engine in-process bastano, issue punto 6).
- Il renderer OpenGL (`IdTech1\OpenGl\Legacy`, `GlContext`, `dglOpenGL` con WGL): fuori dai "giochi software"; su Android richiederebbe OpenGL ES, cioe' un renderer diverso.
- `Doom3` e `Quake3Server`: non sono nel perimetro; il loro lato console (`-headless`) eredita il lavoro di `GameHost` e `Platform`.
- **MIDI hardware**: su Linux/Android non c'e' `midiOut`; i giochi id e War/Xcom suonano MIDI e MUS. `Framework\Audio\Midi\Opl` (sintesi OPL di OpenXcom) e `AudioMix.MidiSynth` esistono gia': il sintetizzatore software per il MIDI dei giochi id e' una fetta a parte (issue punto 3), fino ad allora la musica MIDI resta muta su Linux/Android (effetti, MP3, OGG e moduli tracker suonano dal PCM).

### 3.4 Differenze di Delphi per Linux e Android da tenere presenti

- **ARC**: tolto in 10.4 su tutti i compilatori; 11.3 non lo usa. Nessun lavoro.
- **`string`, `Char`, `PChar`**: UTF-16 come su Windows; `PChar + n` avanza di 2 byte ovunque (regola gia' scritta). Le API POSIX vogliono UTF-8 (`MarshaledAString`, `UTF8Encode`): solo nelle classi `Posix*` nuove.
- **Maiuscole nei nomi**: la compilazione incrociata gira su Windows, quindi i nomi delle unit con maiuscole diverse e gli `in '..\Base\x.pas'` dei `.dpr` **non sono un problema di compilazione**. Lo sono **a runtime**: il catalogo degli IWAD cerca `doom2.wad` (`Iwad.Games:89`) mentre in `bin\Doom` c'e' `DOOM1.WAD`; `.ini`, `DATA\`, `*32.swd`, PK3 e cartelle dei mod idem. Serve una ricerca senza distinzione di maiuscole in un punto solo (`IFolderFiles`), non correzioni sparse.
- **Separatore dei percorsi**: 298 righe con `'\'` in una stringa in 132 `.pas` (una parte sono sequenze di escape di Yaml/IdLib); i percorsi vanno costruiti con `TPath.Combine`/`PathDelim`. `IdTech1\Strife\m_saves` (9), `Hexen\sv_save` (6), `Xcom.GameComposition` (6), `Wad.Fs.Paths` (6) sono i primi.
- **Direttive `LINUX` gia' presenti**: tutte di terzi e dell'epoca di Kylix/FPC (`PascalScript.inc:44` definisce `CLX` con `LINUX`, `eDefines.inc`, `uPSPreProcessor`, `uPSC_dll`, SynEdit): con `dcclinux64` (che definisce `LINUX`) **si attivano** e vanno lette, non sono portabilita' gia' fatta.
- **Android non ha programmi a console**: un'app Delphi per Android e' una libreria `.so` caricata da un'Activity Java (FMX: `FMXNativeActivity`; SDL: `SDLActivity`, che chiama `SDL_main` di una `.so`). Il ciclo del gioco (`DoomMain` che non ritorna) va portato in un ciclo a fotogrammi chiamato dall'Activity o in un thread proprio, con l'input e la superficie dati dall'Activity. Le risorse (WAD) stanno nella cartella dell'app, non accanto all'eseguibile.
- **Thread e tempo**: `TThread`, `System.SyncObjs`, `TStopwatch`, `TThread.Sleep` sono della RTL e funzionano ovunque: le classi `Posix*` di `Clock` e `Threading` non hanno bisogno di binding.
- **Librerie dinamiche**: `SysUtils.LoadLibrary`/`GetProcAddress` esistono anche su POSIX (`dlopen`): un backend SDL3 si carica come oggi si carica `OpenGL32.dll`.

## 4. Piano a fette

Regola comune: ogni fetta si prova **su Windows**, senza il compilatore di destinazione, con build Win32 e Win64 (0 errori), golden di parita' 88/88 (stato e fotogrammi), suite toccate, `Tools\build.bat strati` e `stile`, e `Censisci-Piattaforma.ps1` (il numero di unit legate deve scendere e nessuna unit nuova deve legarsi). Le strategie nuove si provano con **finti** nei test DUnitX (nessuna finestra o audio veri), come gia' fanno `GameHost`, `Clock`, `Input`. Solo l'ultima colonna richiede il compilatore di destinazione.

| Fetta | Contenuto | Prova su Windows | Rischio | Prova con il compilatore di destinazione |
|---|---|---|---|---|
| **0** (fatta qui) | censimento e strumento | - |
| **1. Tipi** | `LongWord` -> `Cardinal`, `LongInt` -> `Integer` nel perimetro (prima i tipi dichiarati e i record su disco del par. 1.5, poi il resto per cartella); test `SizeOf` dei record su disco che non l'hanno; `CPUX64` -> `CPU64BITS` dove vuol dire "64 bit"; guardia di `X87Double`/`FixedMath` da `SizeOf(Extended) > SizeOf(Double)` a `CPUX86` | build pulita, `Prova-Costo.ps1` (stesse routine byte per byte: stesso tipo), golden 88/88 | basso (meccanico), ma tocca 282 file: unit storiche grandi "funzione per funzione" (`docs\STILE.md`) | i test `SizeOf` e `-statehash` su Linux64 |
| **2. Nodi piccoli** | `d_delphi` senza `Windows`; guardie `{$IFDEF MSWINDOWS}` sugli `uses` di Pascal Script; `mp3_Header`/`mp3_Layer3`/`Glbsp.Level.Processor`/`Engine.System.ShutdownPlan` senza `Windows` (da vedere cosa usano) | build, golden, suite Pascal Script e Mp3 | basso | compilazione di `Speed32` e di una suite di test (`MathCore`, `Wad`) per Linux64 |
| **3. Contratti senza tipi di Windows** | `IVideoWindowHost`, `WindowMessages.Intf` senza `HWND`; `IJoystickSystem.Capture` senza handle; `IGameHostWindow` al posto di `TGameHostWinWindow` nelle 6 composition; costanti `VK_*` proprie | build, golden, test di `GameHost`, `Input`, `Video` con i finti; prova a mano di finestra e tastiera (#239) | medio (finestra e tastiera dei 6 programmi) | - |
| **4. Facciate `i_*`** | `i_main`/`i_mainwindow`/`i_video`/`i_system`/`i_io`/`i_threads`/`i_midi`/`i_startup`/`i_crashlog` delegano a strategie date da `ComposeEngine`; la finestra VCL di avvio diventa una strategia | golden 88/88, `Prova-Costo` (nessuna routine calda toccata), prova a mano dell'avvio | medio (ciclo dei messaggi, fuoco, Alt+Tab) | - |
| **5. Classi POSIX senza finestra** | `Clock`, `Threading`, `Platform` (sistema, cartelle con maiuscole), `NetTransport` (socket POSIX) in classi `Posix*`; scelta nelle factory | test con finti; la classe POSIX si compila solo con il compilatore di destinazione | basso | **`ddc`, `Speed32` e le suite di test a console su Linux64** (primi eseguibili veri) |
| **6. Pascal Script fuori da Windows** | chiamata nativa senza `x86.inc`/`x64.inc` (par. 3.2) | suite `Script`/`ScriptHost`, `ddc_*` sui sorgenti di prova, golden con gli script | **alto** | `ddc_doom` per Linux64; gli script dei test |
| **7. Backend di piattaforma** | finestra, presentazione del fotogramma, eventi, PCM con SDL3 **o** FMX (decisione, par. 5) | test con finti (traduzione dei tasti, formato dei pixel) | medio | Keen32 per primo (18 unit legate, tutte in `GameHost`/`Platform`/`Input`/`Clock`), poi War e Greed, poi i giochi id |
| **8. Audio musicale** | sintetizzatore MIDI software verso il PCM (`Opl` o un SoundFont) al posto di `midiOut` | golden dei campioni con i brani di prova (`Tools\Tracker`), ascolto a mano | medio | ascolto |
| **9. Linux64 completo** | i giochi id (`Doom32`... con i define di Linux), Radix, SpeedHaste, Greed, War, Xcom | - | - | `-statehash` contro i golden a 32 bit (corpus del par. "Strumenti di parita'"), `X87Double` (par. 1.5), prova a mano |
| **10. Android** | Activity e ciclo a fotogrammi (par. 3.4), cartella dati, `CPUARM64` | - | alto (piattaforma nuova, nessuna console) | NDK/SDK, dispositivo o emulatore; `-statehash` |

**Fetta 1, stato (2026-12-16, parte fatta).** Fatto su Windows, senza il compilatore di destinazione:

- `LongWord` -> `Cardinal` e `LongInt` -> `Integer` (qualsiasi maiuscola) in tutti i `.pas`, `.inc` e `.dpr` di `Framework`, `IdTech1` e `Games`, fuori da Pascal Script (`ps_*`, `uPS*`) e da `dglOpenGL`: 256 file, 3143 righe, solo identificatori (commenti, direttive e stringhe non si toccano: le dichiarazioni degli script, per esempio `'function Actor: LongWord;'` in `ScriptHost.Actors`, restano come sono perche' nominano un tipo dello script, non di Delphi). Restano `PLongWord`/`PLongInt`/`TLongWordArray`: sono nomi propri di `d_delphi` (`PLongWord = ^Cardinal` dopo la sostituzione). Non toccati: `IdTech4` e `Strumenti` (fuori perimetro), `Tests`.
- Guardia `{$IF SizeOf(Extended) > SizeOf(Double)}` -> `{$IFDEF CPUX86}` (e `=` -> `{$IFNDEF CPUX86}`) in `MathCore.X87Double` (20), `MathCore.FixedMath` (4), `Renderer.LevelPrecalc` (3), `Renderer.X87` (2), `Greed.FixedMath` (2): su Win32 e Win64 e' la stessa scelta, su Linux64 si prende la via esatta.
- `MaxListSize` di `d_delphi`: `CPUX64` -> `CPU64BITS`.
- Censimento prima/dopo (`Censisci-Piattaforma.ps1`): `LongInt`/`LongWord` 5531 occorrenze in 283 file -> 1592 in 125 (il resto: `Strumenti`, `IdTech4`, `Tests`, Pascal Script, commenti e stringhe degli script); in un `packed record` 38 in 11 file -> 13 in 2; direttive `CPUX86` 247 -> 278 (le nuove guardie), `CPUX64` 58 -> 57. Unit legate a Windows invariate (191 dirette): la fetta 1 non toglie `uses`. Prova: Doom32, GLDoom32, Heretic32, Hexen32, Strife32, Xcom32, Warcraft32 compilano a Win32 e Win64 (0 errori), `Controlla-Defs.ps1` 0 su cinque mappe Win32, `build.bat strati` 0 nuove, suite di 19 progetti di test verdi a Win32 e Win64 (golden e giochi a runtime non eseguiti).
- **Non fatto**: `Set8087CW`/`SetExceptionMask` dei `.dpr` (e `CPUX64` dei `.dpr` e delle `*.Intf` delle DLL): Win64 li usa, toglierli o spostarli cambia il comportamento a Windows; vanno dietro una classe con la fetta 4 (par. 3.1, punto 8). Test `SizeOf` dei record su disco del motore (`r_defs`, `p_dialog`, `radix_actions`): le unit non si collegano a un progetto di test (le usano solo gli shim), la prova resta quella sul primo eseguibile Linux64.

**Fetta 1, seconda parte (2026-12-17).** Guardie rimaste e `PLongWord`, senza il compilatore di destinazione:

- Le ultime guardie `{$IF SizeOf(Extended) > SizeOf(Double)}` (e `=`) diventano `{$IFDEF CPUX86}` / `{$IFNDEF CPUX86}` (le chiusure `{$IFEND}` di quegli `IF` diventano `{$ENDIF}`): `Strumenti\Font\DelphiDoom.Font.Colorizer` (1), `Strumenti\VoxelEditor\DelphiDoom.VoxelEditor.Rotator` (1) e 16 unit di `Tests\Source` (`MathCore.X87Double` 48, `Renderer.X87` 23, `Renderer.SlopesX87` 14, `Renderer.X87View` 11, `MathCore.SoftArcTan` 9, `Renderer.ClipperX87` 9, `Renderer.Fake3DTables` 8, `MathCore.SoftExtended` 7, `MathCore.X87DoubleSteps` 6, `Renderer.InterpolationX87` 3, `MathCore.FixedMul64Wide` 2, una ciascuna `IdLib.Golden`, `Imaging.WallScale`, `Renderer.LevelPrecalc`, `Renderer.MonitorAspect`, `VoxelEditor.Parity`): 147 guardie in 18 file. Prima e dopo: `SizeOf(Extended)` nei `.pas` fuori da Pascal Script 147 -> 0. Win32 e Win64 prendono la stessa via di prima.
- `PLongWord` -> `PCardinal` nelle unit (e negli `.inc`) che non hanno `d_delphi` nella `uses`: li' il nome non qualificato si legava a `System.PLongWord` (su Linux64 un puntatore a 8 byte). 60 file, di cui 49 `.inc` dei renderer (`IdTech1\Base` 22, Doom 6, Heretic 6, Hexen 8, Strife 7; `R_DrawColorColumnHi_bc` da solo ha 180 occorrenze) e 11 `.pas`: `Framework\Sistema\Video` (PatchPainter32, PatchZoomer, RectCopy, ScreenOps), `Framework\Scripting\ScriptHost` (Compiler, Exec), `Engine.Script.Overlay.Canvas`, `Hexen.PlayerReborn` e 3 test. Restano 51 file con `PLongWord`: tutti hanno `d_delphi` nella `uses` dell'interfaccia (verificato file per file con la sezione `interface`), dove `PLongWord` e' il nome proprio di `d_delphi` e nasconde quello di sistema; `d_delphi` lo dichiara ora `PLongWord = PCardinal` (era `^Cardinal`): un alias dello stesso tipo, perche' due puntatori dichiarati a parte non sono compatibili (E2010 provato: `.inc` con `PCardinal` e variabili `PLongWord` di `d_delphi` nella stessa unit). Per lo stesso motivo le 11 chiamate `System.PLongWord(...)` di `v_video` (verso `Video.RectCopy`, `Video.ScreenOps`) sono diventate `System.PCardinal(...)`; piu' `SynUsp10` (SynEdit, terza parte, solo Windows). `PLongInt` non ha occorrenze. A Windows i due tipi sono lo stesso tipo a 32 bit: nessun cambio di codice generato ne' di `SizeOf`.
- Censimento prima/dopo (righe con `PLongWord` in `.pas`, `.inc`, `.dpr`, fuori da Pascal Script e `Reference`): 762 righe in 112 file -> 360 in 52 (le righe che restano sono nei file con `d_delphi`, soprattutto `IdTech1\Base` e `Framework\Sistema`). I cast di puntatore (`PCardinal(NativeInt(x) + n)`) restano come cast.
- Prova: `Controlla-Rebinding.ps1` 0 segnalazioni in 29 unit; build e suite nel rapporto del commit. `Censisci-Piattaforma.ps1` non cambia: conta gia' `PLongWord` e `PLongInt` in `T_LongInt`.

**Ordine motivato.** Le fette 1 e 2 non cambiano il codice generato su Windows e liberano i nodi piu' raggiunti (`d_delphi` da solo e' raggiunto da 698 unit); la 3 e la 4 tolgono i tipi di Windows dai contratti, cosi' i 27 nodi del par. 1.3 escono dal ciclo e il codice storico diventa portabile in blocco (misura: `Base` da 401 a 22 unit legate). La 5 da' il **primo eseguibile Linux64 vero** (`ddc` a console e i test), che conferma i fatti del par. 1.5 (`SizeOf(LongInt)`, `ShortString`, `Extended`) prima di scrivere un backend. La 6 e' bloccante per i giochi id ma non per Keen, Speed, War e Greed, che possono arrivare prima a Linux con la fetta 7. Android per ultimo: ha bisogno di tutto il resto piu' l'Activity.

**Coerenza con la #252** (eseguibile unico): la fetta 3 e la fetta 6 della #252 (finestra e `DoomMain` unico) sono lo stesso lavoro della fetta 4 qui; conviene una sola interfaccia della finestra per le due issue.

## 5. Decisioni per l'utente

1. **SDL3 o FMX** per finestra, input e audio su Linux e Android.
   - **SDL3**: libreria C caricata a runtime (`LoadLibrary`, come `dglOpenGL`), la stessa API su Linux, Android e anche Windows (un backend in piu', non tre); su Android porta la sua Activity (`SDLActivity`) e l'audio (AAudio/OpenSL ES); serve scrivere il binding (poche decine di funzioni) e distribuire `libSDL3.so`. Licenza zlib.
   - **FMX**: tutto Embarcadero, ma la finestra e il ciclo sono quelli di FMX (eventi, `TForm`), l'audio non ha un PCM a bassa latenza (`TMediaPlayer` non basta: serve comunque ALSA/OpenSL ES), su Linux richiede **FMXLinux** (non installato su questa macchina, par. 1.6); il fotogramma passa da un `TBitmap` o da una superficie GLES.
   - Proposta: SDL3 (un backend solo, audio PCM compreso, nessuna dipendenza da FMX nel motore).
2. **Android: quale Activity** (FMX `FMXNativeActivity` o `SDLActivity`), cartella dei WAD (copiati dall'utente nella cartella dell'app o inclusi nell'APK), controlli a tocco o solo gamepad/tastiera.
3. **Licenze e installazione**: Linux64 richiede l'edizione Enterprise/Architect di Delphi (da verificare sulla licenza in uso), il PAServer e l'SDK Linux (sysroot) nella VM; Android richiede la piattaforma Android nell'installazione (oggi assente: niente `dccaarm64`), NDK e SDK.
4. **Dove si sceglie la piattaforma**: `{$IFDEF MSWINDOWS}`/`POSIX` ammesso **solo** nelle `*.Factory` e nei composition root (proposta), oppure una factory per piattaforma scelta dal `.dpr`.
5. **Pascal Script**: allineare il fork alla versione corrente (chiamata con `Rtti.Invoke`) o scrivere gli adattatori per firma (par. 3.2).
6. **Musica MIDI** su Linux/Android: sintetizzatore OPL (gia' nel repository, suono "AdLib") o SoundFont (servono dati e una licenza: il SoundFont di war1 non si distribuisce, `docs\LICENZE.md`).
7. **Priorita' dei giochi**: `Speed32` (console, 0 unit legate) e `ddc` come primi eseguibili Linux64 (fetta 5); come primo gioco in finestra Keen32 (18 unit legate, nessun Pascal Script), poi War (11) e Greed (23), poi i giochi id.

## 6. Strumento

```
powershell -NoProfile -ExecutionPolicy Bypass -File Tools\Verifica\240\Censisci-Piattaforma.ps1                 # totali, aree, programmi
  -Csv <file>                     # una riga per file con tutti i conteggi (separatore ';')
  -Aree | -Programmi              # solo una sezione
  -Elenco Doom32                  # le unit legate di un programma, con il motivo
  -Nodi                           # per ogni unit legata, quante unit la raggiungono
  -Ignora a.pas,b.pas             # come sopra, trattando quei file come gia' portati
  -Piattaforma Linux64|Android64  # chiusura dei programmi con i define della piattaforma
```

Sola lettura; circa due minuti. Limiti: e' un'analisi lessicale (non un compilatore): le API sono riconosciute per nome, i `{$IF}` con `DECLARED`/`SizeOf` prendono tutti e due i rami, i nomi duplicati si risolvono preferendo la cartella di chi li usa, gli `.inc` contano come file a parte (non nella unit che li include).
