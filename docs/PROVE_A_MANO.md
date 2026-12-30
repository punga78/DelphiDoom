# Prove a mano (issue #239)

Lista di controllo per chi prova **con le proprie mani**: tastiera, mouse, joystick, finestra, schermo intero, scheda grafica e audio
veri. Raccoglie tutto cio' che il repository dichiara **non provato**, **non ascoltato** o **da provare a mano** (CLAUDE.md di
`Framework\Audio`, `Framework\Sistema\GameHost`, `Framework\Sistema\Input`, `Strumenti\Ide`, `Strumenti\Launcher`, `Games\War`, `IdTech1\Radix`,
`IdTech1\Speed`, `IdTech1\OpenGl`, `Games\Keen`, `Games\Greed`, `docs\WAR1_AUDIO.md`, `docs\WAR1_DIFFERENZE.md`, issue #239).
**Nessuno dei comandi qui sotto e' stato eseguito per scrivere questo documento**: percorsi e opzioni sono controllati sul codice, sui
`.dproj` e sugli script; dove non e' stato possibile c'e' scritto **da verificare**.

## Da fare in fretta (riordino del 2026-12-25)

Comandi da PowerShell nella cartella principale `C:\Progetti\DelphiDoom` (i dati **non** stanno nei worktree). Prima di una prova ricostruire:
gli eseguibili gia' in `bin\` possono essere di un commit vecchio. `R32` = `bin\Win32\Release`, `B:` = build. **Esito**: scrivere `ok` o `no` e la data;
per un `no` usare il modulo di segnalazione. Dettaglio di ogni prova nella sezione indicata.

| Pri | Prova (sezione) | Sblocca | Comando esatto | Dati | Riuscito se | Esito |
|---|---|---|---|---|---|---|
| 1 | Misure sull'ospite (S) | #284 (residui di #275, #277, #207, #208, #211, #276, #283) | **Sull'ospite, VM ferma**, in `D:\Progetti\DelphiDoom\bin\Misure`: `powershell -NoProfile -ExecutionPolicy Bypass -File .\Esegui-Misure.ps1` | gia' in `D:\Progetti\DelphiDoom\bin` | esce `risultati\<data>\riepilogo.md` senza misure "rumorosa" (2-3 ore, da solo) | [ ] |
| 2 | Audio e finestra Doom32 (A1-A3) | #239 (#189) | B: `Tools\build.bat Doom32 Release`; `R32\Doom\Doom32.exe -iwad DOOM1.WAD -warp 1 1 -nomusic` e `R32\Doom\Doom32.exe -iwad DOOM1.WAD -fullscreen -screenwidth 1024 -screenheight 768` | `bin\Doom` | effetti posizionati senza scatti; Alt+Tab e uscita rimettono il desktop com'era | [ ] |
| 3 | Scheda grafica vera (G1-G3) | #239 (#40), #252 | B: `Tools\build.bat GLDoom32 Release`; `R32\Doom\GLDoom32.exe -iwad DOOM1.WAD -warp 1 1 -windowed -screenwidth 1024 -screenheight 768` (poi `-fullscreen`) | `bin\Doom` | livello, HUD e sprite senza difetti; nessun `crash.txt`; modo video ripristinato | [ ] |
| 4 | Quake III con GPU e audio veri (M1) | #286, #254 | B: `Tools\build.bat Quake3Server Release`; `R32\Tools\Quake3Server.exe -fs_basepath Reference\openarena\openarena-0.8.8 +map oa_dm1 +addbot Sarge 3 -cgame -glwindow` | `Reference\openarena` | texture e HUD corretti, effetti e musica udibili e posizionati, Esc apre il menu, `/quit` esce con 0 | [ ] |
| 5 | Radix E1M1 con la tastiera e audio (B1, B3, B4) | #239 (#169) | B: `Tools\build.bat Radix32 Release`; `R32\Radix\Radix32.exe -warp 1 1 -screenwidth 640 -screenheight 480` | `bin\Radix` | si arriva al debriefing e a E1M2; F2/F3 ricaricano lo stesso stato; musica, motore e sirena udibili | [ ] |
| 6 | Audio di War1 e Greed32 (D2, D3, F3) | #239 (#198, #175) | B: `Tools\build.bat Warcraft32 Release` e `Greed32 Release`; `R32\War\Warcraft32.exe -data bin\War -music midi -play human 1 -audiostats`; per Greed vedi F3 | `bin\War`; `Reference\_dati\greed\full` (copiare) | effetti e musica udibili, F9 riporta la musica, nessuna nota appesa | [ ] |
| 7 | Icone e IDE (A5, K1) | #239 (#232, #235) | IDE: aprire i quattro `DelphiDoom.*.groupproj`; dopo `git status --short` e `git diff --stat` | nessuno | Base/Debug/Release, Win32/Win64, nessun `.dproj` riscritto; ogni finestra ha la sua icona | [ ] |
| 8 | LAN e OpenArena vero (M1: rete, protocollo 71, download) | #286 | B: `Quake3Server`; vedi sotto-prove di M1 | due PC; `oa_ded.exe` di `Reference\openarena` | ingresso in partita, `rcon` risponde, nessun `Unpure` | [ ] |
| 9 | Doom 3: suono e finestra ARB2 (N1, O1) | #255 | B: `Tools\build.bat doom3 Release`; `R32\Tools\Doom3.exe -headless -sound -frames 1800 +set fs_basepath Reference\_dati\doom3 +map game/mars_city1`; poi `-glwindow -frames 900` al posto di `-headless -sound -frames 1800` | `Reference\_dati\doom3` | `0 dropped`, `U` 0 o 1; finestra con scena e ombre, `0 failures` (salvare il lavoro: rischio blocco driver) | [ ] |
| 10 | Rete e salvataggi dei giochi Doom (P) | #239 (voci da #271) | due PC: `R32\Doom\Doom32.exe -net 1 <ip-B> -deathmatch -warp 1 1` e `... -net 2 <ip-A> -deathmatch -warp 1 1` | `bin\Doom` | i due si vedono e si colpiscono; salva/carica dal menu ridanno lo stesso stato | [ ] |
| 11 | War1: campagne e dungeon (D4-D6, D3b) | #253, #289 | `R32\War\Warcraft32.exe -data bin\War -play human 4` (e `orc 4`, `human 12`, `orc 12`) | `bin\War` | vittoria raggiungibile, finale visibile, mostri come in DOSBox; strade, muri (anche distrutti) e rovine del dungeon con le tegole di War1gus (#289: dal menu una partita personalizzata su un dungeon, municipio, strada e muro, poi un muro abbattuto; riferimento War1gus, non DOSBox) | [ ] |
| 12 | Voci di menu e schermo del renderer (R) | #252 | `R32\Heretic\Heretic32.exe -iwad HERETIC1.WAD -warp 1 1` e lo stesso con `GLHeretic32.exe` | `bin\Heretic` | gamma (F11), lampi di palette, wipe e intermezzi come prima, nei due programmi | [ ] |
| 13 | OpenXcom: cio' che non e' mai stato guardato (Q) | #217 (HD), #239 | B: `Tools\build.bat Xcom32 Release`; `R32\OpenXcom\Xcom32.exe -data bin\OpenXcom -game bin\OpenXcom\TFTD -truecolor` | `bin\OpenXcom` | Battlescape in finestra, ridimensionata e a schermo intero senza difetti | [ ] |
| 14 | Giochi restanti (C, E, F, H, I) e 64 bit / DPI (L) | #239 | vedi sezioni | vedi sezioni | criteri delle sezioni | [ ] |

### Gia' provato dall'utente (commenti della #239): non rifare

| Data | Cosa | Effetto |
|---|---|---|
| 2026-12-15 | `Doom3 -viewmap` su `game/mars_city1`, Win64 | ok (la camera attraversa i muri: atteso) |
| 2026-12-15 | Quake III: server e client UDP sullo stesso PC, record/demo, menu Demos, Leave arena, seconda mappa | ok; restano due PC in LAN e la lista dei server |
| 2026-12-15 | War1: campagna umani 1, 2, 3 | ok; restano le altre missioni, effetti, musica, F5/F9 |
| 2026-12-15 | OpenXcom TFTD con `-truecolor` e opzioni `DELPHIDOOM` accese, comprese `smoothMovement`, `smoothCamera`, `smoothGlobe`, `smoothFlights` | "tutto funziona": la prova a mano della **#208 risulta gia' fatta** (resta il costo, in #284). Il riepilogo eventi (tasto `e`) non mostrava eventi: da chiarire |

Note: i comandi delle righe 2-14 sono controllati su sorgenti, `build.bat` e cartelle dei dati, **non eseguiti**. Le voci **da verificare** restano tali.
Il pacchetto della riga 1 e' del 2026-12-18 (`209a65d4c`): non misura il codice successivo ne' il renderer in parallelo (#269).

## Modulo di segnalazione

```
PROGRAMMA:        (es. Radix32, Win32 Release)
PROVA:            (es. B1 - E1M1 con la tastiera)
COMMIT/VERSIONE:  (git rev-parse --short HEAD del albero con cui si e' costruito; data della build)
MACCHINA:         (Windows, scheda grafica e driver, DPI/scala, scheda audio, joystick)
COMANDO:          (riga esatta, cartella di lavoro)
PASSI:            1) ... 2) ... 3) ...
ATTESO:           (il criterio di riuscita della prova)
OSSERVATO:        (cosa e' successo; schermata o registrazione se serve)
LOG:              (ultime righe di bin\<Gioco>\DATA\LOGS\*_stderr.txt; crash.txt accanto all'exe, se c'e')
```

## Percorsi, build e log

Cartella di partenza: la radice del repository (dove c'e' `Tools\build.bat`). `<P>` = `Win32` o `Win64`.

| Programma | Build | Eseguibile | Dati e `.ini` | Log |
|---|---|---|---|---|
| Doom32 | `Tools\build.bat Doom32 Release` | `bin\<P>\Release\Doom\Doom32.exe` | `bin\Doom` (`DOOM1.WAD`, `Doom32.swd`, `Doom32.ini`) | `bin\Doom\DATA\LOGS` |
| GLDoom32 | `Tools\build.bat GLDoom32 Release` | `bin\<P>\Release\Doom\GLDoom32.exe` | come Doom32 (il codice del `.ini` e' lo stesso: `Doom32.ini`) | `bin\Doom\DATA\LOGS` |
| Heretic32, GLHeretic32 | `Tools\build.bat Heretic32 Release` | `bin\<P>\Release\Heretic\Heretic32.exe` | `bin\Heretic` (`HERETIC1.WAD`, `Heretic32.ini`) | `bin\Heretic\DATA\LOGS` |
| Hexen32, GLHexen32 | `Tools\build.bat Hexen32 Release` | `bin\<P>\Release\Hexen\Hexen32.exe` | `bin\Hexen` (`HEXEN.WAD`, `Hexen32.ini`) | `bin\Hexen\DATA\LOGS` |
| Strife32, GLStrife32 | `Tools\build.bat Strife32 Release` | `bin\<P>\Release\Strife\Strife32.exe` | `bin\Strife` (`STRIFE0.WAD`, `Strife32.ini`) | `bin\Strife\DATA\LOGS` |
| Radix32 | `Tools\build.bat Radix32 Release` | `bin\<P>\Release\Radix\Radix32.exe` | `bin\Radix` (`RADIX.DAT`, `Radix32.swd` = copia di `Doom32.swd`) | `bin\Radix\DATA\LOGS` |
| SpeedHaste32 | `Tools\build.bat SpeedHaste32 Release` | `bin\<P>\Release\Speed\SpeedHaste32.exe` | `bin\Speed` (`SPEEDH.JCL`, `Speed32.swd` = copia di `Doom32.swd`; le scelte della gara stanno nel `.ini`, `Doom32.ini` secondo `IdTech1\Speed\CLAUDE.md`) | `bin\Speed\DATA\LOGS` |
| Warcraft32 | `Tools\build.bat Warcraft32 Release` | `bin\<P>\Release\War\Warcraft32.exe` | `bin\War` o `-data <cartella>` (`DATA.WAR`; font `war1_font_1.png`, `war1_font_2.png`); `Warcraft32.ini` accanto all'exe | stderr della console; `-audiostats` |
| Keen32 | `Tools\build.bat Keen32 Release` | `bin\<P>\Release\Keen\Keen32.exe` | accanto all'exe o `-data <cartella>` (dati di Keen Dreams); `KDREAMS.CFG` | stderr della console |
| Greed32 | `Tools\build.bat Greed32 Release` | `bin\<P>\Release\Greed\Greed32.exe` | `GREED.BLO` accanto all'exe o in cartella corrente; `DATA\xGreed.ini`, `DATA\SAVE1.*` | stderr della console |
| Launcher | `Tools\build.bat Launcher Release` | `bin\<P>\Release\Launcher.exe` | trova i giochi in `bin\<P>\Release\<Gioco>` | `Launcher.last.cmd` (la riga che ha lanciato) |
| DD_IDE | `Tools\build.bat DD_IDE Release` | `bin\<P>\Release\Tools\DD_IDE.exe` | compilatori `ddc` e `ddc_*.dll` in `bin\<P>\Release\Tools` (`Tools\build.bat strumenti Release`) | - |
| DD_Tools | `Tools\build.bat DD_Tools Release` | `bin\<P>\Release\Tools\DD_Tools.exe` | - | - |

- Il **crash** di un gioco scrive `crash.txt` **accanto all'eseguibile** (`bin\<P>\Release\<Cartella>\crash.txt`), non in `bin\<Gioco>`; `I_Error` non e' un'eccezione e non lo scrive: lo dice `stderr` (`bin\<Gioco>\DATA\LOGS\*_stderr.txt`). Il `.map` accanto all'exe risale all'indirizzo (`IdTech1\Base\i_crashlog.pas`).
- Per vedere `stderr` di un programma senza cartella `DATA\LOGS` (Warcraft32, Keen32, Greed32) lanciarlo da `cmd`: `cmd /c "bin\Win32\Release\War\Warcraft32.exe -data C:\dati\war 2> errori.txt"`.
- Nei comandi `<dati>` e' la cartella con i dati; i giochi di Doom la trovano da soli in `bin\<Gioco>` (`TDataFolderLocator`), per gli altri si passa `-data <cartella>`.
- Gli `.ini` dei giochi si **riscrivono alla chiusura**: prima di una prova da zero, spostarli.
- I comandi sono scritti per PowerShell dalla radice del repository, con i percorsi a barra rovesciata. A 64 bit il nome del file e' lo stesso e cambia solo la cartella `Win64` (**da verificare** con `dir` dopo la prima build `Win64`).

---

## A. Giochi software: Doom32, Heretic32, Hexen32, Strife32 (issue #189, #40, #232)

Valore alto: sono i programmi piu' usati e il loro audio e la loro finestra sono stati riscritti con la #189 (mixer software su waveOut,
`GDI` al posto di DirectDraw). Provare prima Doom32, poi gli altri tre con la stessa lista.

### A1. Audio degli effetti (mixer su waveOut) — #189 — non ascoltato
- [ ] **Programma**: Doom32 (poi Heretic32, Hexen32, Strife32). **Build**: `Tools\build.bat Doom32 Release`.
- **Comando**: `bin\Win32\Release\Doom\Doom32.exe -iwad DOOM1.WAD -warp 1 1 -nomusic`
- **Fare**: sparare con Ctrl, aprire una porta (barra spaziatrice), farsi sparare dal primo mostro, camminare per i corridoi; poi `-skill 4` per avere piu' suoni insieme.
- **Osservare**: gli effetti si sentono, nel posto giusto (destra/sinistra, piu' piano da lontano), **senza scatti, clic o ritardo evidente** tra il colpo e il suono (latenza attesa 70-90 ms al massimo, ricampionamento lineare a 44100 Hz: `Framework\Audio\CLAUDE.md`). Fallimento: silenzio, crepitii, suono in ritardo che disturba, suoni tagliati.
- **Confronto** (se si ha il vecchio eseguibile con DirectSound, `a449cacd` e precedenti): annotare se il timbro e' piu' "ruvido" (interpolazione lineare al posto del filtro di Windows).
- **Log**: `bin\Doom\DATA\LOGS\*_stderr.txt` (cercare `Sfx` e `not found`).

### A2. Finestra: avvio, scala, ridimensionamento, cambio di modo — #189
- [ ] **Comando**: `bin\Win32\Release\Doom\Doom32.exe -iwad DOOM1.WAD -windowed -screenwidth 800 -screenheight 600`, poi `-screenwidth 640 -screenheight 480`.
- **Fare**: aprire il menu (Esc) > Options > Display e cambiare risoluzione e `r_blitmultiplier` (se c'e' la voce), ridimensionare la finestra con il mouse, minimizzare e ripristinare.
- **Osservare**: l'immagine e' nitida (scalatura a **pixel piu' vicino**, `StretchDIBits`, confrontata a occhio con il vecchio DirectDraw), non c'e' sfarfallio, i colori della palette sono giusti (anche quando si prende un colpo o si raccoglie un oggetto: lampi di palette), il mouse resta dentro la finestra in gioco.
- **Log**: `bin\Doom\DATA\LOGS`.

### A3. Schermo intero esclusivo e Alt+Tab — #189 — non visto
- [ ] **Comando**: `bin\Win32\Release\Doom\Doom32.exe -iwad DOOM1.WAD -fullscreen -screenwidth 1024 -screenheight 768` (e `-windowed` per tornare).
- **Fare**: giocare un minuto; Alt+Tab verso un altro programma e ritorno; (menu Options) passare da schermo intero a finestra a runtime.
- **Osservare**: `ChangeDisplaySettings` porta il monitor al modo richiesto **e lo rimette com'era** all'uscita e dopo Alt+Tab (la risoluzione del desktop e le icone non restano cambiate); nessuno schermo nero, nessun blocco; chiudendo il gioco il desktop e' intatto.
- **Se resta il modo sbagliato**: annotare risoluzione, monitor e scheda; `bin\Doom\DATA\LOGS\*_stderr.txt`.

### A4. Joystick vero — #189/#232 — non provato
- [ ] **Comando**: `bin\Win32\Release\Doom\Doom32.exe -iwad DOOM1.WAD -joystick` (**da verificare**: `-joystick` e `-nojoystick` sono letti dal codice; l'impostazione stabile e' `use_joystick` in `Doom32.ini`, da guardare in `IdTech1\Base\m_defs.pas`).
- **Fare**: calibrare dal menu (Options > Joystick, se presente: **da verificare**), muovere gli assi, premere sparo/usa (`joyb_fire`, `joyb_use` nel `.ini`).
- **Osservare**: assi e pulsanti rispondono, nessuna deriva con la leva ferma.

### A5. Icona in finestra e nella barra delle applicazioni — #232
- [ ] **Comando**: lanciare ogni programma (Doom32, Heretic32, Hexen32, Strife32, GLDoom32, Radix32, SpeedHaste32, Warcraft32, Keen32, Greed32, Launcher, DD_IDE, DD_Tools).
- **Osservare**: l'icona giusta nell'angolo della finestra, nella barra delle applicazioni e in Alt+Tab (`doom.ico`, `heretic.ico`, `hexen.ico`, `strife.ico`, `radix.ico`, `speed.ico`, `xGreed.ico`, `launcher.ico`, `DD_IDE.ico`, `base.ico` per DD_Tools e Keen32; `war1.ico` per Warcraft32: **da verificare** che il `.dproj` la usi). Fallimento: icona di default di Delphi o icona sbagliata.
- Anche l'icona del file `.exe` in Esplora risorse.

### A6. Musica sul player MIDI legacy, XMI e pausa — Framework\Audio — non provati
- [ ] **Comando**: impostare `snd_uselegacymidiplayer = 1` in `bin\Doom\Doom32.ini`, poi `bin\Win32\Release\Doom\Doom32.exe -iwad DOOM1.WAD -warp 1 1` (senza `-nomusic`).
- **Fare**: ascoltare, aprire il menu (pausa), richiudere; cambiare livello.
- **Osservare**: la musica parte, si ferma e riprende dopo la pausa, nessuna nota appesa. Confronto con `snd_uselegacymidiplayer = 0` (percorso normale).

### A7. Altri tre giochi con la stessa lista
- [ ] Heretic32: `bin\Win32\Release\Heretic\Heretic32.exe -iwad HERETIC1.WAD -warp 1 1` (A1-A3).
- [ ] Hexen32: `bin\Win32\Release\Hexen\Hexen32.exe -iwad HEXEN.WAD -warp 1` (A1-A3).
- [ ] Strife32: `bin\Win32\Release\Strife\Strife32.exe -iwad STRIFE0.WAD -warp 32` (A1-A3; la mappa 32 e' quella dei golden: **da verificare** che sia giocabile da shareware).

---

## B. Radix32 (issue #169) — **mai giocato con la tastiera**

Valore altissimo: tutto cio' che si sa viene da un copione automatico. **Build**: `Tools\build.bat Radix32 Release`. Servono
`RADIX.DAT` e `Radix32.swd` in `bin\Radix`.

### B1. E1M1 dall'inizio alla fine con la tastiera
- [ ] **Comando**: `bin\Win32\Release\Radix\Radix32.exe -warp 1 1 -screenwidth 640 -screenheight 480`
- **Fare**: volare per l'hangar (frecce per girare e avanzare), sparare ai muri-bersaglio e ai nemici, raccogliere oggetti, **entrare nei settori segreti** (non visti mai), arrivare all'uscita, vedere debriefing e passaggio a E1M2. Armi oltre i cannoni, cabina (`screenblocks` 11).
- **Osservare**: nemici che muoiono e danneggiano, danno da contatto, muri che si rompono, salute/scudo/energia nell'HUD di Radix; l'uscita porta al debriefing; **nessun** `I_Error` ne' blocco. Il copione del repository finisce al tic 11544: un tempo molto diverso con la stessa partita e' un indizio.
- **Log**: `bin\Radix\DATA\LOGS\*_stderr.txt`; `-radixstate stato.txt` (opzione di `IdTech1\Radix\radix_statelog.pas`) scrive una riga a ogni cambio di salute, corazza, energia, bombe, uccisioni.

### B2. Tasti della navetta: postbruciatore, bomba al plasma, vola su/giu'
- [ ] **Comando**: come B1, aggiungendo `-radixbombs 3` (da' tre bombe alla nascita, a skill 2 non si raggiungono).
- **Fare**: premere i tasti di default del `.ini`: vola su `e` (101), vola giu' `q` (113), bomba al plasma `b` (98), postbruciatore `/` (47); poi verificarli nel menu dei tasti ("Fly up", "Fly down", "Afterburner", "Plasma Bomb").
- **Osservare**: la navetta sale e scende, il postbruciatore accelera e scarica l'energia (circa un punto ogni 8 tic), la bomba uccide i nemici vicini e non si ripete dentro 8 tic. Documento: "Non provati: i tasti veri della tastiera, la voce di menu".

### B3. Menu, briefing, debriefing, salvataggio e caricamento
- [ ] **Comando**: `bin\Win32\Release\Radix\Radix32.exe` (senza `-warp`: titolo e menu).
- **Fare**: percorrere il menu principale e le opzioni; dal gioco salvare (F2) e caricare (F3) o dal menu; controllare che nasca `<salvataggio>.radix` accanto al file; ricaricare e verificare salute, energia, posizione e nemici.
- **Osservare**: il menu e' quello di Doom "vestito da Radix"; il salvataggio si ricarica con lo stesso stato; il tasto `ESC to play` e l'aiuto `F12` degli obiettivi (**da verificare**: indicati come "restano" in `IdTech1\Radix\CLAUDE.md`).

### B4. Audio e musica — **mai ascoltati**
- [ ] **Comando**: `bin\Win32\Release\Radix\Radix32.exe -warp 1 1` (senza `-nomusic` ne' `-nosound`).
- **Fare**: ascoltare titolo, E1M1, motore della navetta, **sirena** (scudo sotto un quarto con un nemico che vede la navetta entro 2048 unita'), armi, urti, debriefing.
- **Osservare**: la musica (moduli ProTracker, tracker di `Framework\Audio\Formati\Mikmod`) suona senza scatti; il motore e' udibile sopra gli altri suoni, la sirena parte; i suoni degli urti; nota: resta senza suono `slop` (un'uscita su otto).

### B5. Fine di E1M8, E1M9 e livelli 2..9
- [ ] **Comando**: `bin\Win32\Release\Radix\Radix32.exe -warp 1 9` (poi `-warp 1 2` ... `1 8`).
- **Osservare**: i livelli si caricano e si giocano; l'uscita di E1M9 porta al livello 5 (`radixnamedlevel`: mai arrivata davvero) e dopo E1M8 il motore va alla fine dell'episodio **senza** debriefing (da confrontare con il fork: non verificato).

### B6. Radix32 a 64 bit con la finestra
- [ ] **Build**: `Tools\build.bat Radix32 Release Win64`. **Comando**: `bin\Win64\Release\Radix\Radix32.exe` e poi `-warp 1 1`. Documentato: parte al titolo; **da verificare** `-warp` a 64 bit (a 32 bit funziona).

---

## C. SpeedHaste32 (issue #168)

**Build**: `Tools\build.bat SpeedHaste32 Release`. Servono `SPEEDH.JCL` e `Speed32.swd` (copia di `Doom32.swd`; con il `SYS.WAD` del fork si ha `I_Error: XCROSS0 not found`).

### C1. Una gara intera con la tastiera
- [ ] **Comando**: `bin\Win32\Release\Speed\SpeedHaste32.exe -warp 1 1` (o dal menu: New race).
- **Fare**: accelerare, frenare, sterzare, fare i giri, vedere display, cielo e montagne, posizioni, classifica, tabelle dei record, arrivare al traguardo.
- **Osservare**: l'auto risponde ai tasti, le 19 auto del computer corrono, la partenza a luci, i giri, il traguardo, la classifica; nessun `I_Error`. Il copione arriva al traguardo in circa 2723 tic con l'auto predefinita.
- **Log**: `bin\Speed\DATA\LOGS`; `crash.txt` accanto all'exe (`bin\Win32\Release\Speed`).

### C2. Suono e musica — non ascoltati
- [ ] **Comando**: come C1, senza `-nomusic` ne' `-nosound`.
- **Osservare**: il motore delle auto, gli urti tra auto (evento `Collision`), la musica del JCL.

### C3. Menu di New race, campionato, cambio manuale
- [ ] **Comando**: `bin\Win32\Release\Speed\SpeedHaste32.exe` e scegliere New race (pista, auto, giri, cambio, tipo di gioco, difficolta'); per il cambio manuale `-manual` con i tasti `key_gearup`/`key_geardown` del `.ini`.
- **Osservare**: le immagini dei menu sono rese con il **testo** (non ci sono le immagini di Doom); dopo la gara risultato, classifica, record, campionato che passa da E1M1 a E1M2; la marcia sale e scende. E1M3..E1M8 non sono nello shareware. **Auto del menu (#290)**: in basso a destra l'auto scelta gira (un giro in circa 18 secondi), disegnata dal suo modello I3D come nella schermata della scelta dell'auto del fork; con `TEXTURES\*.png` accanto a `SPEEDH.JCL` ha la sua livrea. Lo shareware ha i 12 modelli delle 40 auto; un modello che manca o non si legge lascia l'auto senza immagine con un avviso nello stdout. Lo stesso in `GLSpeedHaste32` (il menu passa da `SCN_TMP` anche li').

### C4. Joystick
- [ ] **Comando**: come C1; abilitare il joystick come in A4. **Osservare**: sterzo e acceleratore su assi e pulsanti. (La documentazione non cita un joystick per Speed: **da verificare**.)

### C5. 64 bit: gara intera, schermate, salvataggi
- [ ] **Build**: `Tools\build.bat SpeedHaste32 Release Win64`; **comando**: `bin\Win64\Release\Speed\SpeedHaste32.exe -warp 1 1`. Documentato: lo stato della gara a 64 bit e' uguale a quello a 32; **non provati** la gara intera con finestra, le schermate e i salvataggi. Salvare e caricare a 64 bit, e un salvataggio fatto a 32 bit caricato a 64.

### C6. GLSpeedHaste32 — **mai avviato** (#290)
- [ ] **Build**: `Tools\build.bat GLSpeedHaste32 Release`; **comando**: `bin\Win32\Release\Speed\GLSpeedHaste32.exe -warp 1 1`.
- **Osservare**: pista (`FMAPnn` di 4096x4096), muri, cielo con le montagne, display, menu e classifiche come in C1 e C3; nessun `I_Error`. **Modelli 3D (#290)**: le auto del computer e le decorazioni (`XPRnnn`) sono i modelli I3D di `SPEEDH.JCL`, non gli sprite; le ruote anteriori sterzano e tutte girano con la velocita'; con `TEXTURES\*.png` del fork accanto a `SPEEDH.JCL` le auto hanno la loro livrea, senza la texture del modello. Nello stdout con `-devparm` 39 righe `Found external model` (12 auto, 26 decorazioni, `SPEEDPLAYERCAR.I3D` dell'auto del giocatore) e nessun avviso `TEngineSpeedModelFormats`; il comando `modelmapping` della console da' `SpeedCar -> model mapped`. Per l'aspetto del fork copiare `Reference\Speed\WADSRC\MODELS\*.txt` (le correzioni dei modelli, non nel repository) in `bin\Speed\MODELS\`: senza, alcune facce che il fork nascondeva si vedono (non e' un difetto). Da guardare: orientamento delle auto (davanti nella direzione di marcia), dimensione rispetto alla pista, ruote che non si staccano dalla carrozzeria. **Auto del giocatore (#290)**: con la telecamera esterna (`chasecamera`) il giocatore e' il modello dell'auto scelta nel menu (non lo sprite del marine), con livrea, ruote che girano e sterzano; in curva veloce le auto (anche quelle del computer) girano un poco oltre la direzione di marcia (la deriva del fork).
- **Display in gara (#239, 2026-12-28)**: la lancetta rossa del contagiri (in basso a destra) si muove con i giri del motore in ogni marcia, come in `SpeedHaste32`; tempo, giro e posizione in alto a sinistra cambiano a ogni secondo. Prima della correzione l'overlay 2D si caricava solo nelle righe della barra di stato di Doom (sotto la riga 168) e in quelle dei messaggi in alto: la lancetta (righe 145-189) spariva. **Menu (#239)**: F1 (due pagine di testo), F2, F3, F4, F6, F9 e Load/Save/Help/Options dal menu non fermano il gioco; salvare e ricaricare una gara.

---

## D. Warcraft32 (issue #198, #199, #200, #203, #238)

**Build**: `Tools\build.bat Warcraft32 Release`. **Dati**: `DATA.WAR` del gioco DOS (12852768 byte) e i due PNG dei font (`war1_font_1.png`, `war1_font_2.png`); `-data <cartella>` e, se serve, `-fonts <cartella>`. Per le prove: `Reference\_dati\warcraft`.

### D1. Finestra, logo, introduzione FLIC, menu, mouse
- [ ] **Comando**: `bin\Win32\Release\War\Warcraft32.exe -data <dati> -scale 3`
- **Fare**: guardare il logo della Blizzard, l'introduzione (CAVE1, CAVE2, CAVE3, TITLE), saltare con un tasto/clic e con `Esc`; dal menu principale "Replay introduction"; muovere il mouse e cliccare i bottoni.
- **Osservare**: la finestra (320x200 per scala) e' nitida, 60 fotogrammi al secondo senza strappi, i filmati FLIC si vedono completi, il clic salta l'animazione che gira, `Esc` salta tutto, il mouse e' preciso. **Non vista in una finestra vera** (#199): sono provati solo i fotogrammi dei file.
- **Log**: stderr della console (`cmd /c ... 2> errori.txt`).

### D2. Effetti sonori — non ascoltati
- [ ] **Comando**: `bin\Win32\Release\War\Warcraft32.exe -data <dati> -music none -play human 1 -audiostats` (con `-music none` si sentono solo gli effetti).
- **Fare**: clic su un contadino (voci di conferma), clic destro sulla mappa, far partire colpi e crolli.
- **Osservare**: voci di conferma, colpi e crolli con la posizione (piu' lontani = piu' piano, tra 120 e 200 pixel dal centro; con la nebbia accesa un suono nella nebbia non si sente). Alla chiusura `-audiostats` stampa: `Sounds started` = 0 (le scene non chiedono suoni), `sounds that could not be played` > 0 (decodifica), `Buffers played by the sound device` = 0 (il dispositivo non consuma), tutto positivo (allora volume, `.ini`, uscita di Windows). **Se non si sente nulla**: cancellare `Warcraft32.ini` accanto all'exe (puo' avere `sound`/`music` spenti) e controllare il mixer di Windows.

### D3. Musica sul MIDI di Windows — non ascoltata
- [ ] **Comando**: `bin\Win32\Release\War\Warcraft32.exe -data <dati> -music midi -play human 1` (e poi `-music none`).
- **Fare**: menu principale (musica del titolo); mappa (musica della mappa); passaggio mappa/menu; salvare con F5, caricare con F9; volume della musica dal menu F10.
- **Osservare**: la musica suona sul "Microsoft GS Wavetable Synth" (timbri GM, diversi dal remake), il tempo ha lo sfarfallio di 23 ms (se disturba, vedi `FRAMES_PER_BUFFER` in `docs\WAR1_AUDIO.md`), la dissolvenza tra scene, **F9 riporta la musica del livello**, nessuna nota appesa con la musica spenta, `-music none` e `-nosound` tolgono la musica. Fallimento: `No MIDI device` (il programma lo dice) o note appese.

### D3b. Finali delle campagne (issue #253) — mai visti ne' ascoltati
- [ ] **Comando**: `bin\Win32\Release\War\Warcraft32.exe -data <dati> -play human 12` (e `-play orc 12`); Invio, `Yours truly`, Invio; "Continue" nel menu di fine.
- **Osservare**: umani: `HFINALE` con la sua voce, poi il menu principale; orchi: `OFINALE` in ciclo finche' non si preme un tasto o si clicca, poi il menu. Fallimento: nero senza filmato (file `*FINALE.WAR` mancante accanto a `DATA.WAR`), voce che continua nel menu dopo un salto (annotare).

### D4. Umani 1 giocata a mano (lista di `docs\WAR1_DIFFERENZE.md` sez. 5)
- [ ] **Comando**: `bin\Win32\Release\War\Warcraft32.exe -data <dati> -play human 1`
- **Fare**: costruire 6 fattorie e una caserma; raccogliere oro e legna con i contadini; addestrare in coda e annullare.
- **Osservare**: arriva la vittoria? (obiettivo del remake: 6 fattorie + 1 caserma); il cibo limita l'addestramento; costruzione (anteprima verde/rossa, costo, tempo, annulla con rimborso, riparazione).

### D5. Salvataggio rapido e caricamento
- [ ] **Comando**: come D4. **Fare**: giocare 5, 15 e 30 minuti, F5 (salva), F9 (carica); anche Save/Load dal menu F10; chiudere e riaprire con `-load <file>` (o lo slot rapido `SAVES\quick.war1sav` accanto al programma).
- **Osservare**: la partita si ritrova uguale (e' la storia dei comandi rigiocata, circa 2 ms per fotogramma: un minuto abbondante per 10 minuti di gioco): annotare i **tempi di caricamento**.

### D6. Altre missioni e combattimento (resto della lista di `docs\WAR1_DIFFERENZE.md` sez. 5)
- [ ] Umani 2 e 3, orchi 1-3: condizioni di vittoria e sconfitta, passaggio al briefing successivo.
- [ ] **Umani 4**: atteso oggi uscita con codice 1 e il messaggio sul tipo 16 (livello 123, feriti senza dati); annotare cosa si osserva.
- [ ] Orchi 4 (dungeon) e missioni dungeon 8: tile di muri, strade, rovine (confronto con DOSBox in `Reference\_dati\warcraft`).
- [ ] Combattimento (frecce, catapulta, incantesimi), movimento di gruppo, nebbia, minimappa, menu F10 (opzioni, velocita', volumi), trucchi (`Invio`, `Yours truly` = vittoria), pausa `Ctrl+P`.
- [ ] Confronto in DOSBox (sez. 6 di `docs\WAR1_DIFFERENZE.md`): feriti, tile, statistiche, vittoria/sconfitta, IA, salvataggio.

### D7. Schermo intero e 64 bit con la finestra
- [ ] Schermo intero: **non documentata una opzione** (la finestra e' scalata con `-scale 1..8`): **da verificare** se Warcraft32 sa andare a schermo intero; se non puo', annotarlo come "non c'e'".
- [ ] **Build**: `Tools\build.bat Warcraft32 Release Win64`; **comando**: `bin\Win64\Release\War\Warcraft32.exe -data <dati> -play human 1`. Documentato: a Win64 gira senza finestra con le stesse impronte; la finestra non e' stata provata.
- [ ] Prova automatica con finestra vera (serve un desktop attivo): `Tools\Verifica\200\Prova-Finestra.ps1`.

---

## E. Keen32 (issue #165)

**Build**: `Tools\build.bat Keen32 Release`. **Dati**: quelli di Commander Keen in Keen Dreams (proprietari); accanto all'exe o `-data <cartella>`.

### E1. Giocare con la tastiera in finestra
- [ ] **Comando**: `bin\Win32\Release\Keen\Keen32.exe -data <dati> -scale 3`
- **Fare**: titolo, pannello di controllo (scegliere tastiera), nuova partita, mappa del mondo, entrare in un livello, camminare, saltare, lanciare (Alt lancia: l'Alt non apre il menu della finestra), nemici, raccolta, morire, salvare e caricare; **finire il livello 1 (Horseradish Hill)**, mai finito (si e' finito un livello piccolo, il 6).
- **Osservare**: ritmo a 70 tic e 35 quadri al secondo, nessun strappo, colori EGA giusti, i punteggi, la fine livello e il finale. Opzione di diagnostica: `-report` stampa tic, refresh e tempi.
- **Log**: stderr della console; `KDREAMS.CFG`.

### E2. Audio AdLib — solo contato
- [ ] **Comando**: come E1 (senza `-nosound`; per spegnere l'AdLib `noal`, con o senza `-`).
- **Osservare**: gli effetti e la musica AdLib (emulatore `Framework\Audio\Midi\Opl`) sono quelli del gioco DOS, niente scatti. (L'audio digitalizzato Sound Blaster non e' portato: lo shareware non ha i dati; la musica di `SD_StartMusic` non e' scritta.)

### E3. Mouse vero
- [ ] **Comando**: come E1; nel pannello di controllo scegliere il mouse come controllo.
- **Fare**: muovere a destra/sinistra, pulsanti. **Osservare**: Keen va a destra e sinistra, salta; **la finestra deve avere il primo piano** (a finestra in secondo piano il mouse e' ignorato per costruzione). Parametro `nomouse` lo spegne.

### E4. Joystick vero — non provato
- [ ] **Comando**: come E1; scegliere il joystick come controllo nel pannello. **Osservare**: rilevamento (`IN_Startup`, parametro `nojoys` lo spegne), assi e pulsanti. Questa e' l'unica prova con un joystick vero (finora solo un finto).

### E5. Salvataggio dell'originale DOS e dati 1.93
- [ ] **Comando**: `Keen32 -importsave <file> -exe <KDREAMS.EXE> [-slot n]` con un salvataggio preso **dentro un livello** da `KDREAMS.EXE` 1.13 (provato solo con uno preso in DOSBox dalla mappa). I dati 1.93 non sono disponibili: **non provabili** senza di essi.

---

## F. Greed32 (issue #175)

**Build**: `Tools\build.bat Greed32 Release`. **Dati**: `GREED.BLO` (o i dati della demo) accanto all'exe o in cartella corrente.

### F1. Giocare con la tastiera in finestra
- [ ] **Comando**: `bin\Win32\Release\Greed\Greed32.exe -play 0 -nomouse`
- **Fare**: frecce o `W` `S` per avanzare, `Q` `E` per girare, `A` `D` di lato, Maiusc per correre, Esc per il menu; aprire porte, sparare, raccogliere; il menu (`-skipintro`, `-nobriefing` le salta; `-game1/2/3` sceglie l'episodio); chiudere con la X.
- **Osservare**: la vista in prima persona 640x400 (opzione `-lowres` per piu' leggera), le porte si aprono e richiudono, lo specchietto, l'HUD, nessuna eccezione, la **chiusura con la X** (mai provata). Il puntatore del mouse vince sulle frecce del menu: per usare solo tasti passare `-nomouse`.
- **Log**: stderr della console; `DATA\xGreed.ini`, `DATA\SAVE1.*`.

### F2. Tasti configurabili `bt_*` di `xGreed.ini`
- [ ] **Comando**: spegnere il gioco, aprire `bin\Win32\Release\Greed\DATA\xGreed.ini`, cambiare per esempio `bt_fire` (scan code della tastiera; i 19 tasti sono `bt_*`), rilanciare come F1.
- **Osservare**: il nuovo tasto fa il nuovo comando, i vecchi no. Annotare i nomi dei `bt_*` presenti nel file (**da verificare** l'elenco con il file generato alla prima chiusura).

### F3. Audio — non ascoltato
- [ ] **Comando**: `bin\Win32\Release\Greed\Greed32.exe -play 0 -nomouse -musicvol 6 -sfxvol 6 -audiostats`
- **Osservare**: effetti (WAV con volume e pan) e musica (moduli tracker di `Framework\Audio\Formati\Mikmod`) senza scatti; `-audiostats` alla fine stampa i buffer suonati (nei test: 254 buffer, 260096 frame).

### F4. Mouse di sistema
- [ ] **Comando**: `bin\Win32\Release\Greed\Greed32.exe -play 0` (senza `-nomouse`).
- **Osservare**: il cursore e' ricentrato a ogni lettura, nei menu il puntatore sceglie la voce, YES/NO di `ShowQuit` col clic, sparo e uso coi pulsanti. A finestra non attiva il gioco ignora il mouse.

### F5. Joystick vero (estensione dichiarata, non c'e' in xGreed)
- [ ] **Comando**: `bin\Win32\Release\Greed\Greed32.exe -play 0 -nomouse -joystick`
- **Osservare**: assi e pulsanti comandano il giocatore. Senza `-joystick` il joystick resta spento.

### F6. Rete tra due macchine — non provata
- [ ] **Comando** (due macchine A e B): A: `Greed32.exe -play 0 -net 0 2 -netport 5000 -netpeer <ip-di-B>:5000 -netname A`; B: `Greed32.exe -play 0 -net 1 2 -netport 5000 -netpeer <ip-di-A>:5000 -netname B` (forma `-net <giocatore> <giocatori> -netport P -netpeer host[:porta] -netname N`; il numero del giocatore parte da 0).
- **Osservare**: i due vedono l'altro e i suoi colpi; mancano HUD dei frag, menu di rete e specchietto sul nemico (non portati). Possibile blocco del firewall di Windows (UDP): annotarlo.

### F7. Schermo intero, DPI, 64 bit con la finestra
- [ ] Schermo intero e DPI diverso da 100%: **non provati**; l'opzione per lo schermo intero non e' documentata (**da verificare** nel codice di `Games\Greed`).
- [ ] **Build**: `Tools\build.bat Greed32 Release Win64`; `bin\Win64\Release\Greed\Greed32.exe -play 0 -nomouse`. Documentato: la finestra a 64 bit e il mouse di sistema a 64 bit non sono provati.

---

## G. Giochi OpenGL: GLDoom32, GLHeretic32, GLHexen32, GLStrife32 (issue #177, #248-#250, #40)

Valore alto per chi ha una scheda grafica vera: i test e le catture sono fatti con un OpenGL software di una VM (Mesa) senza scheda vera.
**Build**: `Tools\build.bat GLDoom32 Release` (e `GLHeretic32`, `GLHexen32`, `GLStrife32`). Si lanciano dalla stessa cartella dei giochi software
(`bin\Win32\Release\<Gioco>\`) e usano gli stessi dati.

### G1. Finestra e livello
- [ ] **Comando**: `bin\Win32\Release\Doom\GLDoom32.exe -iwad DOOM1.WAD -warp 1 1 -windowed -screenwidth 1024 -screenheight 768`
- **Osservare**: la finestra OpenGL si apre sulla scheda vera, il livello si vede senza errori grafici (muri, pavimenti, cielo, sprite, HUD), nessun `I_Error` o `crash.txt`. Annotare scheda e driver.
- **Log**: `bin\Doom\DATA\LOGS\*_stderr.txt`.

### G2. Schermo intero
- [ ] **Comando**: `bin\Win32\Release\Doom\GLDoom32.exe -iwad DOOM1.WAD -warp 1 1 -fullscreen -screenwidth 1280 -screenheight 720`
- **Osservare**: modo cambiato e ripristinato all'uscita, nessun nero, Alt+Tab; (`TEngineGlContext.ApplyFullScreen`).

### G3. Sincronizzazione verticale (vsync)
- [ ] **Comando**: come G1; impostare `gl_screensync` (nel menu Options > Display/OpenGL o nel `.ini`) a 1 e a 0.
- **Osservare**: con 1 niente strappi e fotogrammi limitati al monitor; con 0 piu' fotogrammi e strappi possibili; il cambio a runtime vale subito (`wglSwapIntervalEXT`). Annotare il numero di fotogrammi.

### G4. Luci dinamiche (GLDEFS) — #249
- [ ] **Comando**: `bin\Win32\Release\Doom\GLDoom32.exe -iwad DOOM1.WAD -warp 1 1 -devparm -file C:\ddgl_pack\zlgt_d.pk3` dopo aver copiato `Tests\Data\LightsGl\zlgt_d.pk3` in un percorso **senza punti nel nome delle cartelle** (`-file` prende l'estensione dal primo punto: un albero sotto `.claude\worktrees` fa vedere il PK3 come "WAD non valido") e aver messo `uselightboost=1` e `gl_drawshadows=1` nel `.ini`.
- **Osservare**: dischi di luce colorati attorno a spari e oggetti (tre sprite su quattro), flicker e pulse, ombre sotto gli sprite senza luce.

### G5. Strife con luci
- [ ] **Comando**: `bin\Win32\Release\Strife\GLStrife32.exe -iwad STRIFE0.WAD -warp 32 -devparm -file C:\ddgl_pack\zlgt_s.pk3` (stesse impostazioni del `.ini` di G4: `Strife32.ini`). **Osservare**: luci e ombre; le trasparenze di Strife corrette.

### G6. Modelli 3D — #177 fetta 11
- [ ] **Comando**: `bin\Win32\Release\Doom\GLDoom32.exe -iwad DOOM1.WAD -warp 1 1 -devparm -file C:\ddgl_pack\zmdl_d.pk3` (da `Tests\Data\ModelsGl`; `gl_drawmodels` acceso). **Osservare**: ogni sprite e' un cubo MD2 con texture; Heretic, Hexen e Strife con `zmdl_h`, `zmdl_x`, `zmdl_s` e il rispettivo `GL*32.exe`.

### G7. Voxel — #177 fetta 12
- [ ] **Comando**: `bin\Win32\Release\Doom\GLDoom32.exe -iwad DOOM1.WAD -warp 1 1 -devparm -file C:\ddgl_pack\zvox_d.pk3` (da `Tests\Data\VoxelsGl`; `gl_drawvoxels` acceso). **Osservare**: ogni sprite e' la piramide a gradini 8x8x8; con `zvox_p.pk3` (rotazione `AngleOffset 45`, `DroppedSpin 60`, `PlacedSpin 90`) gli oggetti girano.

### G8. Prestazioni (comandi della misura GL)
- [ ] **Comando**: `bin\Win32\Release\Doom\GLDoom32.exe -iwad DOOM1.WAD -timedemo demo3` (poi `demo1`).
- **Osservare**: il gioco scrive `timed N gametics in R realtics` (demo3 = 2134 gametic); annotare `R` con vsync spento (G3) e scheda. Il confronto vecchio/nuovo con `Tools\Verifica\opengl\Misura-Gl.ps1 -Game GLDoom -Pairs 5` richiede due eseguibili costruiti con `Compila.ps1` (strumento temporaneo della #177): **da verificare** se e' ancora usabile prima di contare su di esso.

### G9. GLHeretic32, GLHexen32 e DPI
- [ ] Stesso comando di G1 con `GLHeretic32.exe -iwad HERETIC1.WAD -warp 1 1`, `GLHexen32.exe -iwad HEXEN.WAD -warp 1`.
- [ ] DPI diverso da 100% (Impostazioni di Windows > Scala): finestra e schermo intero a 125% e 150%: nessuna immagine tagliata o sfocata e il mouse allineato.
- [ ] **Win64**: `Tools\build.bat GLDoom32 Release Win64`; `bin\Win64\Release\Doom\GLDoom32.exe -iwad DOOM1.WAD -warp 1 1` con la scheda vera (a 64 bit parte e disegna solo su Mesa).

---

## H. Launcher (issue #232)

**Build**: `Tools\build.bat Launcher Release`. **Eseguibile**: `bin\Win32\Release\Launcher.exe`.

### H1. Avvio e Play per ogni gioco
- [ ] **Comando**: `bin\Win32\Release\Launcher.exe`
- **Fare**: scegliere Doom, poi Heretic, Hexen, Strife, Radix nella lista; premere **Play** (e la linguetta "Advanced"); provare le opzioni (risoluzione, schermo intero, `-nomusic`).
- **Osservare**: il gioco parte; `Launcher.last.cmd` accanto al Launcher contiene la riga esatta (es. `...\radix32.exe  -screenwidth 640 -screenheight 480`). Provato solo con Radix (gli altri quattro, stesso codice, WAD assenti).
- [ ] **Casella OpenGL con Radix a schermo** (solo nei test): scegliere Radix con la casella OpenGL accesa (GLRadix32 non esiste: **da verificare** cosa fa).
- [ ] **Doppio clic sulla lista**; rete (opzioni di rete); l'immagine di Radix nella lista "Easy Start" (oggi un punto interrogativo, noto).

---

## I. DD_IDE e DD_Tools (finestre VCL)

### I1. DD_IDE
- [ ] **Build**: `Tools\build.bat DD_IDE Release` e `Tools\build.bat strumenti Release` (i compilatori). **Comando**: `bin\Win32\Release\Tools\DD_IDE.exe`.
- **Fare**: aprire un progetto di script, pannelli di **libreria**, **ricerca e sostituzione**, **stampa**, finestra di **completamento**, salvare il progetto e il **PK3**; compilare un progetto **Radix** (usa `ddc_doom.dll`).
- **Osservare**: la finestra e' completa e i pannelli funzionano; la compilazione dei progetti Doom e Radix; nessun errore al salvataggio. Documentato: "Non provato" gli altri pannelli, il salvataggio del progetto e del PK3, la finestra di completamento.

### I2. DD_Tools (editor dei voxel, dei font, di ENDOOM)
- [ ] **Build**: `Tools\build.bat DD_Tools Release`. **Comando**: `bin\Win32\Release\Tools\DD_Tools.exe`.
- **Fare**: aprire i moduli (Voxel: cubo, viste, strumenti, formati DDVOX/KVX/VOX/DDMESH; Font: creatore di DD_FONT; Endoom: ENDEDIT), aprire e salvare un file, annulla/rifai, file recenti.
- **Osservare**: i moduli si aprono, gli editor disegnano e salvano; **da verificare** quali parti sono gia' provate a runtime nei `CLAUDE.md` di `Strumenti\VoxelEditor`, `Strumenti\Font`, `Strumenti\EndoomEditor`.

---

## K. L'IDE di Delphi e i gruppi di progetti (issue #235)

### K1. I quattro gruppi
- [ ] **Comando**: dall'IDE di Delphi aprire `DelphiDoom.Games.groupproj`, poi `DelphiDoom.Dll.groupproj`, `DelphiDoom.Tools.groupproj`, `DelphiDoom.Tests.groupproj` (alla radice).
- **Osservare**: il gruppo si apre; per ogni progetto il gestore delle configurazioni mostra **Base, Debug, Release** e le piattaforme **Win32 e Win64** (tranne `DelphiDoom.Tests.War`, solo Win32, voluto); compilare un progetto dall'IDE (Release e Win64).
- **Verifica che l'IDE non riscriva i `.dproj`**: prima `git status --short` pulito; aprire, compilare e chiudere salvando; `git status --short` e `git diff --stat` **non devono mostrare modifiche** ai `.dproj`. Se ne mostrano, annotare quale file e quali righe (e `Tools\Confronta-Proprieta-Dproj.ps1` prova che le proprieta' valutate non sono cambiate).

---

## L. Trasversali: 64 bit con la finestra, schermo intero, DPI

### L1. Win64 dove non e' provato
- [ ] **Build**: `Tools\build.bat giochi Release Win64` e `Tools\build.bat strumenti Release Win64`. Provare con la finestra: Doom32 (A1-A3), Radix32 (B1), SpeedHaste32 (C1), Warcraft32 (D1), Keen32 (E1), Greed32 (F1), i quattro GL (G1), Launcher, DD_IDE, DD_Tools. Annotare ogni differenza rispetto a Win32 (audio, mouse, colori, schermo intero).
- Elementi documentati come non provati a 64 bit: la finestra e il mouse di sistema di Greed32, la finestra di Warcraft32, la gara intera e i salvataggi di Speed, l'audio di ogni gioco, lo schermo intero esclusivo, la scheda grafica vera dei GL.

### L2. Audio di Windows
- [ ] In ogni prova audio verificare che il programma compaia come voce a parte nel mixer di Windows (volume per applicazione) e che non resti suono dopo la chiusura.

### L3. DPI diverso da 100%
- [ ] Per Doom32, GLDoom32, Radix32, SpeedHaste32, Greed32, Keen32, Warcraft32: scala di Windows a 125% e 150%, finestra e schermo intero; la dimensione e l'immagine devono restare corrette (nessun ritaglio) e il mouse allineato. (#40, `Games\Greed\CLAUDE.md`: "non provato: schermo intero, DPI diverso da 100%".)

---

## M. Quake3Server con la finestra (issue #254, residui #286) — provato in parte (vedi la tabella "Gia' provato")

### M1. `-cgame -glwindow`

**Esito (2026-12-11, master 188649612, Win32, OpenGL in software con Mesa llvmpipe):** la finestra si apre e disegna con le texture; lettere, frecce e mouse rispondono in modo fluido; le armi si vedono; il programma si chiude con codice 0. Da indagare: si vedono gli assi delle coordinate (modello nullo di almeno un'entita', commento sulla #254); il bot e' stato visto solo di sfuggita; non provati Esc, il DPI diverso da 100% e una scheda grafica vera.
- **Rischio**: apre il driver OpenGL; in questa VM il driver grafico ha gia' bloccato Windows. Salvare il lavoro prima.
- [ ] **Build**: `Tools\build.bat Quake3Server Release`. Dati: OpenArena 0.8.8 (non nel repository).
- **Comando**: `bin\Win32\Release\Tools\Quake3Server.exe -fs_basepath <cartella di openarena-0.8.8> +map oa_dm1 -cgame -glwindow -frames 300`. Ripetere con `Tools\build.bat Quake3Server Release Win64` e `bin\Win64\Release\Tools\Quake3Server.exe`.
- **Riuscita**: compare la riga `Quake3Server: window of 640x480, OpenGL <versione>, renderer "..."`; nella finestra si vedono **le texture** della mappa `oa_dm1` (muri e pavimenti riconoscibili, con le ombre delle lightmap), il cielo se in vista e i caratteri e le icone dell'HUD leggibili; il giocatore sta **fermo** finche' non si usano tasti o mouse (con la finestra non cammina piu' da solo); dopo 300 frame (circa 15 s piu' il caricamento) si chiude con codice di uscita 0 e `GL calls` maggiore di 0 nel riepilogo. Ripetere senza `-frames` e chiudere la finestra: uscita 0.
- **Annotare**: superfici bianche o nere, rettangoli pieni al posto di scritte o icone, la scacchiera a quadro con bordo bianco (`*default`: immagine mancante, deve esserci una riga `WARNING: no image for the texture '<nome>'`), bordi che sbavano sul lato opposto (probabile `clampmap`), scatti al primo apparire di un oggetto.
- [ ] **Modo video e rampa gamma** (#286; **mai eseguiti** sullo schermo vero): aggiungere `+set r_mode 6` (finestra 1024x768, HUD e console in proporzione); poi dalla console `r_mode 4` e `vid_restart` (800x600); `r_fullscreen 1` e `vid_restart`: schermo intero senza bordo, immagine non dimezzata di luminosita', `r_gamma 1.3` + `vid_restart` la schiarisce; uscendo (anche con `r_fullscreen 0` + `vid_restart`) il desktop torna ai colori di prima. Annotare cosa succede con Alt+Tab.
- **Luminosita'** (due esecuzioni): la seconda con `+set r_gamma 2` mostra le texture piu' chiare (muri, modelli, icone ridotte dal picmip), le ombre delle lightmap restano; dopo, `+set r_gamma 1` per tornare (il valore puo' essere rimasto in `q3config.cfg`);
- **Atteso, non un difetto**: "non risponde" durante il caricamento della mappa; primo fotogramma lento.
- **Se fallisce**: `Fatal: This OpenGL has no ARB multitexture` (uscita 3) su un driver generico; `The GL call <X> of the backend is not known` o `does not take these arguments`: annotare `<X>`.
- [ ] **Effetti sonori** (stessa esecuzione, senza `-frames`, con `+addbot Sarge 1`; altoparlanti o cuffie, **mai ascoltato**):
  - all'avvio la riga `Quake3Server: sound effects at 22050 Hz and music (+set s_initsound 0 turns the sound off)`; annotare i suoni che mancano (nessun messaggio li segnala);
  - si sentono sparo, cambio arma, passi, salto e atterraggio, raccolta di armi e munizioni, dolore e morte, l'annuncio di inizio; su `oa_dm1` nessuna musica: la mappa chiede `music/sonic6.ogg`, che OpenArena 0.8.8 non ha (riga `WARNING: couldn't open music file music/sonic6.ogg`);
  - il bot vicino e lontano: piu' forte da vicino, a sinistra quando e' a sinistra e a destra quando e' a destra (girando su se stessi il suono si sposta);
  - i suoni continui (motosega, lightning gun, razzo in volo, ronzii della mappa) non si interrompono e si spengono quando finiscono;
  - **annotare**: ritardo percepito tra click e sparo (attesi circa 150 ms), scatti, fruscii, ripetizioni a loop, suoni che mancano o il "colpo a segno" (`hit.wav`) al posto di altri;
  - durante il caricamento della mappa **silenzio**, non un pezzo ripetuto; `/set s_volume 0` ammutolisce, `/set s_volume 0.8` ripristina; chiudendo il programma il suono si ferma subito;
  - una seconda esecuzione con `+set s_initsound 0`: la riga `sound not initializing` e silenzio completo; ripetere il tutto a Win64;
  - **se fallisce**: `Fatal: ... EQ3SoundException` (uscita 3; per esempio un numero di entita' fuori da 0..1023, dove il C farebbe `ERR_DROP`): annotare il messaggio intero.
- [ ] **Tastiera e mouse** (senza `-frames`, aggiungendo `+addbot Sarge 1` per avere un bersaglio): la console scrive la riga dei comandi (`W A S D move, mouse look, ...`). Da provare, una cosa alla volta:
  - W/S/A/D e frecce su/giu' muovono; Shift cammina piano; Spazio salta; C si abbassa;
  - il mouse gira la vista (a destra gira a destra, in avanti guarda in alto), senza scatti all'indietro e senza deriva a mouse fermo; frecce sinistra/destra girano, PagSu/PagGiu inclinano; Alt trasforma il mouse in movimento laterale e avanti;
  - Ctrl e il tasto sinistro sparano (anche un tocco brevissimo); dopo la morte lo sparo fa rinascere;
  - il cursore e' nascosto e non esce dalla finestra; Alt+Tab lo libera, al ritorno la vista non fa un salto e nessun tasto resta "premuto"; Alt da solo non apre il menu della finestra;
  - **Esc** in partita apre il menu di gioco (vedi 'Menu di gioco'); **Alt+F4**, la X della finestra e `/quit` in console escono (uscita 0, riepilogo stampato). Dopo l'uscita il cursore si muove liberamente in tutto lo schermo.
- [ ] **Joystick** (#286; `win_input.c` portato, **mai provato** con un joystick vero: i test usano un finto). Con un joystick o un gamepad collegato, aggiungere `+set in_joystick 1`:
  - all'avvio le righe `Joystick found.`, `Pname: ...`, `Numbuttons: n / m`, `Axis: n / m`, `Caps: 0x...` e `HASPOV` o `no POV`; senza `+set in_joystick 1` la riga `Joystick is not active.`; senza joystick `joystick not found -- ...`;
  - `/set in_debugjoystick 1`: una riga per fotogramma con pulsanti, cappello e assi; muovendo la levetta i valori vanno da -1.00 a 1.00 (poi `0`);
  - la levetta (assi X e Y) fa da frecce: su e giu' muovono, sinistra e destra girano; `/bind JOY1 +attack` e il primo pulsante spara; `/bind JOY24 +moveup` e il cappello in avanti salta; nel menu (Esc) la levetta scorre le voci;
  - `/set joy_threshold 0.5` rende la levetta meno sensibile; `/set in_joystick 0` e `/in_restart`: `Joystick is not active.` e la levetta non fa piu' nulla;
  - **annotare**: assi che non tornano al centro (la deriva fa scattare le frecce), pulsanti con il numero sbagliato, un joystick con trackball (sei assi: il mouse si muove anche col quinto e sesto asse).
- **Annotare** per i comandi: il ritardo percepito (un comando per frame del server, 20 al secondo: lo scatto della vista a 20 Hz e' atteso), la sensibilita' troppo alta o bassa, il risultato con scala DPI diversa da 100% (cursore che esce, vista che deriva).
- [ ] **Musica** (stessa esecuzione, **mai ascoltata**): nella console della finestra (tasto sotto Esc):
  - `/music music/OA01` parte il brano (il `.ogg` si trova anche senza estensione; il caricamento puo' fermare il gioco per un momento; atteso l'avviso `is not 22k stereo` se il file non e' a 22050 Hz stereo); suona alla velocita' e all'altezza giuste, senza scatti, ripetizioni di un frammento o fruscii, insieme agli effetti, e una volta sola;
  - `/music music/OA02 music/OA06`: alla fine di `OA02` parte `OA06` e poi si ripete; annotare la durata della pausa al passaggio;
  - `/set s_musicvolume 0` la spegne dopo circa un secondo (quello che era gia' nell'anello, 0,75 s, si sente ancora, come nel C), `0.25` la riporta con lo stesso ritardo, `1` e' piu' forte e non distorce; `s_volume` non la cambia; il valore resta in `q3config.cfg`;
  - uscendo (`/quit`) la musica si ferma subito;
  - **se fallisce**: `WARNING: the music file ... is not a sound` o `Fatal:`: annotare il messaggio.
- [ ] **Cambio arma e comandi al server** (stessa esecuzione): raccogliere una o due armi, poi:
  - se la rotella non fa nulla: annotare il mouse (scatti sotto 120 non contano);
  - i tasti 1..9 e 0 (0 = arma 10) scelgono l'arma posseduta, quelle che non si hanno non fanno nulla; l'arma nella vista e nell'HUD cambia;
  - la rotella **avanti** (lontano da se') va all'arma precedente, **indietro** alla successiva, un'arma per scatto; il guanto (arma 1) e le armi senza munizioni si saltano, come in Quake III;
  - dopo il cambio lo sparo usa l'arma scelta;
  - sulla console non compaiono `Unknown command` per `weapon`, `weapnext`, `weapprev` a gioco avviato. L'inoltro al server si prova con la console (prova sotto).
- [ ] **Bind e file di configurazione** (stessa esecuzione, senza `-frames`):
  - nel terminale, all'avvio: `execing default.cfg` (quello di OpenArena) e `couldn't exec autoexec.cfg`; nessun `Unknown command` per `+forward`, `+attack` e simili;
  - **tutto come prima**: W/S/A/D, mouse, Spazio, C, Ctrl e tasto sinistro, Shift, 1..9 e 0, rotella, Esc, frecce, PagSu/PagGiu, Alt, Invio si comportano come nelle prove sopra;
  - nuovi dal `default.cfg`: **tasto destro** tenuto, il mouse sposta invece di girare; tasto centrale zooma; **Tab** tenuto mostra il punteggio e al rilascio lo toglie; `[` e `]` cambiano arma;
  - console: `/bind w` risponde `"w" = "+forward"`; `/bindlist` elenca; `/bind x +moveup` e X salta; `/unbind x` e X non fa nulla; `/bind x "weapon 1;say ciao"` fa le due cose; `/bind zz a` dice `"zz" isn't a valid key`;
  - tenendo W premuto fare Alt+Tab e tornare: il giocatore e' **fermo**; lo stesso con Tab (il punteggio sparisce);
  - creare `<openarena>\baseoa\autoexec.cfg` con `bind w +back`: riavviando, W va **indietro**; cancellarlo e W torna avanti.
- [ ] **Sensibilita', `centerview` e `q3config.cfg`** (aggiungere al comando `-fs_homepath C:\Temp\q3home`, cartella vuota):
  - all'avvio `couldn't exec q3config.cfg`; chiudendo senza aver cambiato nulla `C:\Temp\q3home\baseoa\q3config.cfg` **non** compare;
  - in console `/sensitivity` risponde 5; `/set sensitivity 15` rende il mouse tre volte piu' veloce, `/set sensitivity 5` torna come prima; `/set m_pitch -0.022` inverte su e giu' (poi `0.022`); `/set cl_run 0` fa camminare e Shift correre (poi `1`);
  - **Fine** (`centerview`) con la vista inclinata la riporta all'orizzonte; con `/set cl_freelook 0` il mouse in avanti fa avanzare invece di inclinare (poi `1`);
  - `/bind x +moveup`, `/unbind d`, `/set sensitivity 8`, `/quit`: il file c'e', comincia con `unbindall`, ha `bind x "+moveup"`, nessun `bind d` e `seta sensitivity "8"`;
  - riavviando lo stesso comando: `execing q3config.cfg`, X salta, D **non** fa nulla (scelta salvata), la sensibilita' e' 8; tutti gli altri tasti come nelle prove sopra;
  - aggiungendo `+safe`: D torna a funzionare, X non salta, sensibilita' 5; cancellare il file per tornare come all'inizio;
  - senza `-fs_homepath` il file sta in `%TEMP%\Quake3Server\baseoa\`; **nessun** `q3config.cfg` nella cartella dei dati di OpenArena.
- [ ] **Console del client** (stessa esecuzione, senza `-frames`; tastiera italiana compresa):
  - il tasto **sotto Esc** (`\` sulla tastiera italiana, `` ` `` su quella US) apre la console sulla meta' alta (sfondo, linea rossa, `]` e cursore lampeggiante) e lo richiude; il carattere del tasto non compare nella riga; tenerlo premuto non la fa lampeggiare;
  - scrivere: lettere, maiuscole, spazi, `@ # [ ]` con AltGr, lettere accentate; Backspace, Canc, frecce, Home, Fine; una riga piu' lunga dello schermo scorre e il cursore resta visibile;
  - a console aperta W A S D, mouse, sparo, numeri e rotella **non fanno nulla** (un tasto gia' premuto all'apertura continua finche' non lo si lascia, come in Quake III); chiudendola la vista non fa un salto;
  - **`/kill`** + Invio: il giocatore muore (rinasce con Ctrl a console chiusa); **`/say ciao`** e la riga **`ciao`** senza barra mandano la chat: il messaggio del giocatore compare nel terminale, nella console aperta e, a console chiusa, in alto; attenzione: `kill` senza barra e' **chat**, non il comando;
  - `/team s`, `/team f`, `/give all` (rifiutato: senza `sv_cheats`, messaggio nel terminale e nella console), `/weapon 2`; un comando inventato (`/pippo`) va al server;
  - **Esc** a console aperta la chiude **senza aprire il menu**, anche tenuto un secondo; un secondo Esc apre il menu di gioco.
- [ ] **Chat con T** (stessa esecuzione, senza `-frames`):
  - **T** apre in alto, sotto le righe stampate, `say:` in caratteri grandi con l'ombra e il cursore lampeggiante; la lettera `t` non entra nella riga (se entra, annotarlo); i tasti W A S D, spazio, sparo, numeri e rotella scrivono o non fanno nulla, ma il **mouse gira ancora la vista** (come in Quake III);
  - scrivere `ciao` + **Invio**: la riga sparisce e il messaggio `Dummy: ciao` compare nel terminale e in alto; Invio su riga vuota chiude senza mandare nulla;
  - riaprire con T, scrivere qualcosa, **Esc**: la riga sparisce, il menu **non** si apre (anche tenendo Esc un secondo); un secondo Esc apre il menu;
  - tenendo W premuto aprire la chat con T e poi lasciare W: il giocatore si ferma;
  - **chat a un giocatore** (serve un bersaglio: `+addbot Sarge 1`): `/bind y messagemode3` e `/bind u messagemode4`; con il bot nel mirino Y apre `say:` e Invio manda un messaggio privato al bot (`tell`); senza nessuno nel mirino da piu' di un secondo Y non fa nulla; U non fa nulla finche' nessuno ha colpito il giocatore, dopo un colpo del bot apre `say:` e il messaggio va a lui; nessun `Unknown command` per `tell`;
  - `/bind y messagemode2` in console, poi Y: compare `say_team:`; Invio manda la chat di squadra (in `g_gametype 0` qagame la tratta come chat a tutti);
  - una riga lunga (oltre 30 caratteri) scorre; Backspace, frecce, Home, Fine e Ctrl+V funzionano; `^1rosso` si disegna in rosso e il cursore resta dopo l'ultima lettera;
  - con la chat aperta il tasto sotto Esc apre la console (la riga di chat non si vede finche' la console e' aperta); Esc chiude **prima la chat**, un secondo Esc la console.
- [ ] **Menu di gioco** (`ui.qvm`; stessa esecuzione, senza `-frames`, con `+addbot Sarge 1`; **mai visto**):
  - in partita **Esc** apre il menu di gioco sopra la scena: scritte e riquadri leggibili, il cursore del menu si muove col mouse senza scatti all'indietro, le voci si illuminano passandoci sopra e con le frecce; si sentono i suoni del menu;
  - col menu aperto il gioco e' **fermo** (il bot non si muove, non si muore); W A S D, sparo e rotella non muovono il giocatore;
  - **Esc** (o la voce per riprendere) chiude il menu e la partita riparte senza salti della vista e senza tasti rimasti premuti (provare anche tenendo W mentre si apre e si chiude);
  - entrare in **Setup** e nei sottomenu (a schermo intero la scena non si vede), tornare indietro con Esc; in Controls cambiare un tasto e verificare che il nuovo bind valga; nel campo del nome del giocatore scrivere e cancellare con Backspace;
  - il tasto sotto Esc apre la console anche col menu aperto, Esc chiude prima la console;
  - **uscite**: la voce di uscita del menu (con la conferma e la schermata dei crediti, un tasto) chiude il programma con codice 0; la voce che lascia l'arena **non** esce (vedi 'Menu principale');
  - **Add bots** (non grigia; grigia solo in Single Player): sceglierne uno e **Accept**: il bot entra; **Remove bots**: la lista lo mostra, toglierlo: esce e il terminale lo dice (`was kicked`); **Restart arena** (con conferma): la partita ricomincia (punteggi a zero, bot presenti), si continua a giocare e la vista non resta storta; tutto questo anche dopo "Leave arena" e una seconda mappa;
  - **annotare**: voci che non fanno nulla, `Fatal:` (in particolare `system trap`), testo storto, menu lento (si ridisegna a 20 Hz).
- [ ] **Menu principale** (`bin\Win32\Release\Tools\Quake3Server.exe -fs_basepath <cartella> -cgame -glwindow`, **senza `+map`** e senza `-frames`; **mai visto**):
  - la finestra mostra il menu principale di OpenArena (sfondo, voci, cursore che segue il mouse, suoni del menu), non un'immagine nera; Esc non esce, nemmeno premuto due volte di fila o tenuto;
  - **Single Player** (scegliere un'arena e partire) e poi, in una seconda prova, **Multiplayer > Create** (mappa, due bot, Fight): compare la schermata di connessione, poi la finestra puo' dire "non risponde" mentre carica, poi la partita con i bot scelti;
  - in partita **Esc > Leave arena** (con conferma): torna il menu principale, i suoni della mappa si fermano, il terminale scrive `----- Server Shutdown -----`, nessun `Fatal:`;
  - dal menu avviare **una seconda mappa**, diversa: si gioca come la prima (texture giuste, bot, sparo, chat);
  - nella console della finestra al menu principale `/map oa_dm1` fa lo stesso; `/map manca` scrive `Can't find map` e il menu torna;
  - la voce di uscita del menu principale chiude con codice 0;
  - la lista dei server di Internet (**Multiplayer** con la fonte "Internet"; socket aperto solo a quel momento; **mai provata**, 2026-12-18): la console scrive `Requesting servers from the master...` e, se il master risponde, `CL_ServersResponsePacket` e `N servers parsed (total N)`; la lista del menu si riempie e i ping arrivano. Master: `sv_master1` (con `+set com_protocol 71` vale `dpmaster.deathmask.net`; con 68 `master.quake3arena.com`, che non risponde piu': **atteso** che resti vuota). **Annotare**: `could not resolve address of master`, nessuna risposta, server elencati ma senza ping, `Fatal:`. Il programma **non** si ferma (Demos, Cinematics e Mods hanno le loro prove sotto);
  - **annotare**: ogni voce che ferma il programma (`Fatal:`, in particolare `system trap`), limiti di frag/tempo scelti nel menu che non valgono, bot mancanti, porte o piattaforme invisibili nella seconda mappa.
- [ ] **Testo stampato nella finestra** (stessa esecuzione):
  - a console aperta, sopra la riga `]` si vedono le ultime righe stampate (fino a 13), le piu' recenti in basso: quelle dell'avvio, i comandi scritti (`]/kill`), le risposte; le righe lunghe vanno a capo tra le parole entro la larghezza dello schermo; i nomi colorati hanno il loro colore e non si leggono `^1`, `^7`;
  - a console chiusa i messaggi (morti, `X entered the game`, chat) compaiono in alto a sinistra, al massimo 3 o 4 righe, e spariscono dopo circa **3 secondi**; `/set con_notifytime 8` li tiene 8 secondi, `/set con_notifytime 0` li toglie;
  - ogni messaggio compare **una volta sola** (niente seconda riga `broadcast: print ...`); appena entrati in gioco non c'e' in alto il testo del caricamento;
  - aprire e richiudere la console toglie i messaggi in alto; le scritte al centro (frag, `You fragged ...`) restano quelle di cgame.
- [ ] **Storico e scorrimento della console** (stessa esecuzione, senza `-frames`):
  - scrivere `/kill`, poi `ciao`, poi `/team f` (Invio dopo ciascuna): **freccia su** le ripropone dalla piu' recente, col cursore in fondo, e sulla piu' vecchia resta; **freccia giu'** torna avanti fino alla riga vuota; lo stesso con Ctrl+P / Ctrl+N e con Maiusc+rotella (anche con la tastierina numerica senza Bloc Num); una riga richiamata si esegue con Invio; chiudendo e riaprendo la console lo storico c'e' ancora;
  - con tante righe stampate (`/kill` piu' volte, o l'avvio): **PagSu** e la **rotella avanti** salgono di due righe, con sotto il testo una fila di `^` **rosse**; **PagGiu** e rotella indietro tornano giu' e in fondo le frecce spariscono; **Ctrl+rotella** sale di sei righe; **Ctrl+Fine** torna all'ultima riga; **Ctrl+Home** va all'inizio (atteso, come nel C: finche' non si sono stampate piu' di 420 righe si vede solo la primissima, con sopra il vuoto);
  - tornati indietro, far arrivare un messaggio: il testo mostrato **non si muove**; chiudendo la console i messaggi in alto compaiono comunque e riaprendola la vista e' dove era; tenendo premuto PagSu si scorre di continuo;
  - a console aperta PagSu/PagGiu **non inclinano la vista** e la rotella non cambia arma; a console chiusa tornano a farlo.
- [ ] **Completamento e `clear`** (stessa esecuzione, console aperta):
  - `cvarl` + **Tab** diventa `\cvarlist ` (cursore dopo lo spazio); Invio lo esegue;
  - `c` + Tab diventa la parte comune (`\c`) e stampa sopra la riga `]\c` e l'elenco dei comandi e delle variabili che cominciano per c, uno per riga, rientrati;
  - a gioco avviato `/weapp` + Tab diventa `\weapprev ` (comando di `cgame`); `pippo` + Tab non cambia nulla; a console chiusa Tab resta del gioco;
  - `cvarlist cg_` + Tab diventa `\cvarlist cg_`: la barra davanti e l'argomento conservato;
  - **Ctrl+L**: il testo sopra la riga sparisce (la vista torna in fondo anche se era scorsa indietro) e quello che si stava scrivendo resta; `/clear` + Invio fa lo stesso; il messaggio successivo compare in basso.
- [ ] **Incolla** (stessa esecuzione, console aperta): copiare in Blocco note `/say ciao dagli appunti`, poi **Ctrl+V**: la riga compare al cursore e **non** parte finche' non si preme Invio; lo stesso con **Maiusc+Ins** (anche lo `0` della tastierina senza Bloc Num); copiando due righe entra solo la prima; le lettere accentate incollate spariscono (battute entrano: atteso, come nel C); un testo di piu' di 255 caratteri si ferma a 255; con appunti vuoti o un'immagine copiata non succede nulla; a console chiusa Ctrl+V resta del gioco.
- [ ] **Filmati** (issue #254, 2026-12-15; **mai visti ne' ascoltati**; menu principale come sopra, senza `+map`):
  - menu **Cinematics** (in OpenArena c'e' solo `video/idlogo.RoQ`, 512x512, in `pak6-misc.pk3`): scegliere **idlogo**; **Riuscita**: il menu sparisce e il filmato occupa tutta la finestra (640x480, stirato), scorre alla velocita' giusta (circa 4 s, 30 fotogrammi al secondo), colori giusti (niente rosso e blu scambiati), **si sente l'audio** del filmato (stereo, 22050 Hz) in sincronia; la musica del menu si ferma;
  - alla fine del filmato si torna al menu **Cinematics** (lo riapre la variabile `nextmap` = `ui_cinematics 0`); un **tasto qualsiasi** (lettera, spazio, Esc) o il **tasto sinistro** durante il filmato lo fermano subito, l'audio si ferma e si torna al menu Cinematics sopra il menu principale; nessun `Fatal:`;
  - le altre voci (tier1 ... end, che OpenArena non ha) non fanno nulla e il menu resta;
  - dalla console della finestra: `/cinematic idlogo.RoQ` (filmato e ritorno al menu principale), `/cinematic idlogo.RoQ 1` (resta fermo sull'ultimo fotogramma finche' non si preme un tasto), `/cinematic idlogo.RoQ 2` (ricomincia da capo finche' non si preme un tasto), `/disconnect` durante il filmato lo ferma;
  - **annotare**: immagine capovolta, tremolio, bordi sfocati o una riga di colore sui lati (mezzo texel), fotogrammi saltati, audio a meta' velocita' o a scatti, ritardo tra audio e immagine.
  - **filmati dei menu** (2026-12-18, **mai visti**): dal 2026-12-18 `cgame` e `ui` hanno la stessa tabella del comando `cinematic` (prima nessun filmato dei moduli). Con `-fs_game missionpack` (Team Arena), menu **Create Server**: l'anteprima della mappa e' un filmato `video/<mappa>.roq` che OpenArena non ha: **atteso** nessun filmato e nessun errore; mettendo un qualsiasi `.roq` come `<fs_homepath>\missionpack\video\<mappa>.roq` si deve vedere nel riquadro dell'anteprima, a ciclo. Annotare `CIN_HandleForVideo: none free` (16 filmati aperti) e `Fatal:`.
- [ ] **Mod** (issue #254, 2026-12-15; **mai provate**; menu principale come sopra, con `-fs_homepath <cartella vuota>`):
  - menu **Mods**: la lista mostra la voce del gioco di base e **missionpack** (con la prima riga di `missionpack\description.txt`, se c'e', o il nome della cartella); `baseoa` non e' in elenco; le cartelle senza `.pk3` non ci sono;
  - scegliere **missionpack** e confermare: il terminale scrive `vid_restart: fs_game "missionpack", the program starts again`, la finestra si chiude e si riapre (atteso, e' il limite di questo passo) e compare il **menu di Team Arena**; si puo' avviare una mappa;
  - nel menu di Team Arena scegliere la mod di base (OpenArena) e confermare: la finestra si riapre col menu di OpenArena; il `q3config.cfg` di ciascuna e' in `<cartella>\missionpack\` e `<cartella>\baseoa\`;
  - in partita la stessa scelta (`/set fs_game missionpack`, `/vid_restart` in console) scrive `waits: leave the game first` e non cambia nulla;
  - **annotare**: `Fatal:`, il suono che non riparte dopo la riapertura, la porta UDP (con `-listen`) che non si riapre (`Can't bind`), finestra che non si riapre.
- [ ] **`vid_restart` e `snd_restart` sul posto** (issue #254, 2026-12-18; **mai provati a mano**, provati con due programmi in memoria e finestra finta: `Tests.Quake3.NetRestart`): in partita (`+map oa_dm1`, oppure `-listen` su una macchina e `+connect` dall'altra con `+set sv_pure 1` sul server) scrivere `/vid_restart` in console. **Atteso**: la finestra **non** si chiude, nessuna riga `vid_restart:`, il menu (se aperto) si chiude, l'HUD e il mondo ricompaiono entro un fotogramma o due (cgame ricarica la mappa: un breve scatto e' normale), il giocatore resta dov'era, i bot continuano, il punteggio non cambia, sul server nessun `Unpure` ne' `Cannot validate`. `/snd_restart`: un attimo di silenzio, poi effetti e musica tornano (`S_StopAllSounds` ferma anche la musica: la riavvia `cgame`, da capo; lo stesso con `/vid_restart`). Dal menu **Setup > System** il pulsante **Apply** manda lo stesso `vid_restart`: deve comportarsi uguale. **Luminosita' e picmip** (dal 2026-12-18, notte): `/set r_picmip 0` non cambia nulla (cvar latch) finche' non si da' `/vid_restart`, poi le texture devono essere piu' nitide; `/set r_gamma 2` + `/vid_restart` le schiarisce (le lightmap no), `/set r_gamma 1` + `/vid_restart` torna come prima; `/set r_gamma 5` + `/vid_restart` riscrive `r_gamma` a `3.0`. **Limite noto**: la modalita' video (`r_mode`, `r_fullscreen`) non cambia (finestra e contesto restano: `docs\QUAKE3_CENSIMENTO.md` par. 11). **Annotare**: `Fatal:`, schermo nero che resta, suono che non torna, il client che esce dalla partita o riceve di nuovo il gamestate (schermata di caricamento);
- [ ] **`exec`**: creare `<cartella di openarena-0.8.8>\baseoa\prova.cfg` (o nella cartella data con `+set fs_game`) con `echo ciao dal cfg`; a console aperta `/exec prova` stampa `execing prova` e `ciao dal cfg`; `/exec manca` stampa `couldn't exec manca`. Senza finestra: aggiungere `+exec prova` al comando. Cancellare poi il file.

---

- [ ] **Rete (UDP: `-listen`, `connect`, `localservers`), mai provata con socket veri**: i test usano una rete in memoria; `<OA>` e' la cartella di openarena-0.8.8. Sotto-prove:
- [ ] **Server e client sullo stesso PC** (due console):
  - A: `bin\Win32\Release\Tools\Quake3Server.exe -fs_basepath <OA> -noclient -listen +set sv_maxclients 8 +map oa_dm1 +addbot Sarge 3`
  - B: `bin\Win32\Release\Tools\Quake3Server.exe -fs_basepath <OA> -cgame -glwindow +connect 127.0.0.1`
  - **Riuscita**: A scrive `Quake3Server: listening on UDP port 27960` e `UnnamedPlayer entered the game`; B scrive `127.0.0.1 resolved to 127.0.0.1:27960`, si vede la mappa con il bot, ci si muove e si spara; `\disconnect` nella console di B torna al menu principale e `\reconnect` rientra; `/quit` in B libera il posto in A.
  - Variante senza finestra in B (senza `-cgame -glwindow`, con `-frames 600`): il riepilogo di B non c'e' (il suo server non gira), ma A scrive l'ingresso.
- [ ] **Due PC della LAN**: A come sopra (il firewall di Windows chiede il permesso: concederlo sulla rete privata); B con `+connect <IP di A>`. Annotare scatti e ritardo (l'interpolazione del tempo e' semplificata).
- [ ] **Lista dei server**: B avviato senza `+connect` (`-cgame -glwindow`), menu `Multiplayer`: il server di A compare con nome, mappa, giocatori e ping; scegliendolo si entra. Dalla console: `\localservers`.
- [ ] **rcon** (issue #254; **mai provato tra due macchine**): A con `+set rconPassword prova`; B (o la console di un vero OpenArena) con `\rconPassword prova`, `\rconAddress <IP di A>`, poi `\rcon status`, `\rcon kick allbots`, `\rcon map oa_dm2`. **Riuscita**: B stampa la tabella dei giocatori, A scrive `Rcon from ...`; con la parola sbagliata B stampa `Bad rconpassword.`
- [ ] **fs_game del server, killserver, servercache.dat** (issue #254; **mai provati con la finestra o tra due macchine**): A con `-fs_game missionpack +map <mappa>`; B con `-glwindow` sul gioco di base si collega: **riuscita** = B passa alla mod senza riavviarsi, ui e cgame sono quelli di Team Arena, si gioca. Su A `killserver` e poi `map <mappa>`. Su B aggiornare la lista Internet dal menu, chiudere e riaprire: la lista salvata compare (`servercache.dat` in `fs_homepath`).
- [ ] **Senza rete di default**: `Quake3Server.exe -fs_basepath <OA> +map oa_dm1` e in un'altra console `netstat -ano -p udp`: nessuna porta UDP del processo.
- [ ] **Demo** (issue #254; **mai provate**): `bin\Win32\Release\Tools\Quake3Server.exe -fs_basepath <OA> -fs_homepath <cartella vuota> -cgame -glwindow +set g_synchronousClients 1 +map oa_dm1 +addbot Sarge 3`.
  - In partita, console: `\record prova`, giocare 20-30 secondi, `\stoprecord`. **Riuscita**: `recording to demos/prova.dm_68.` e `Stopped demo.`; il file esiste in `<cartella>\baseoa\demos\` e cresce durante la registrazione.
  - `\demo prova`: **Riuscita**: `Demo file: demos/prova.dm_68`, si rivede la partita (movimento fluido, bot, suoni) e alla fine si torna al menu principale. Rifarlo dal menu "Demos" (deve elencare `prova`) e uscire a meta' con un tasto.
  - `\timedemo 1` e `\demo prova`: **Riuscita**: la demo corre senza limite e scrive `N frames, T seconds: F fps`.
  - **Demo vere di OpenArena** (2026-12-15; nei `.pk3`: `demos/flyby_*.dm_70` e `stress_*.dm_70` in `pak6-misc.pk3`, `demos/demo088-test1.dm_71` in `pak6-patch088.pk3`, `demos/boomtest.dm_68` in `missionpack\mp-pak0.pk3`; il parser e' provato contro il C sulle 11 demo e il programma senza finestra riproduce fino in fondo nei test `boomtest.dm_68`, `flyby_oa_dm3.dm_70`, `stress_schism.dm_70` e `demo088-test1.dm_71` (`Tests.Quake3.Reach`, #288), **mai viste**): `\demo flyby_oa_dm3.dm_70`, `\demo demo088-test1` con `+set com_protocol 71` sulla riga di comando, `\timedemo 1` e `\demo stress_sago.dm_70`. **Riuscita**: la mappa si vede, la camera vola, alla fine si torna al menu; il timedemo scrive `N frames, T seconds: F fps`. Senza `com_protocol` il menu "Demos" elenca solo le `.dm_68`, con `+set com_protocol 71` solo le `.dm_71` (come il C: il menu legge la variabile `protocol`). **Attese senza mappa** (la mappa della serverinfo non e' in nessun `.pk3` di 0.8.8, lettura dei file e del `CHANGES`): `boomtest.dm_68` (`cratere3`, di Team Arena), `stress_q3dm6ishv2.dm_70` (`q3dm6ish_v2`) e `stress_schism.dm_70` (`schism-b2`, tolta in 0.8.1): con `-cgame` non partono, non e' un difetto. Le altre: `CTF_COMPROMISE`, `HYDRONEX`, `OA_DM3`, `OA_SPIRIT3`, `SUSPENDED` (nomi in maiuscolo, i `.bsp` sono in minuscolo: annotare se non le trova), `oa_bases3`, `oasago2`, `oa_shouse`. Annotare inoltre `Fatal:`, `cl.snap.serverTime < cl.oldFrameServerTime`, demo che finiscono subito.
- [ ] **Protocollo 71 contro un vero OpenArena 0.8.8** (2026-12-15; **senza finestra provato il 2026-12-25, issue #288**: `oa_ded.exe +set net_enabled 1 +set net_ip 127.0.0.1 +set dedicated 1 +set fs_homepath <cartella> +map oa_dm1`, solo su 127.0.0.1 (controllato con `netstat`); B = `Quake3Server.exe -fs_basepath <OA> -fs_homepath <cartella> -cgame +set com_protocol 71 +connect 127.0.0.1 -frames 400`: con `sv_pure 0` e con `sv_pure 1` B scrive `UnnamedPlayer entered the game` (stampa di `qagame` di OpenArena, quindi challenge, gamestate, `cp` e comandi passano nei due sensi) e nessun `Unpure client`/`Cannot validate pure client!`; senza `com_protocol 71` B scrive `Server uses protocol version 71 (yours is 68).` a ogni nuovo tentativo, come il C. **Resta da provare a mano**: con `-glwindow` (vedere e giocare), il verso opposto con `openarena.exe`, una partita lunga): l'eseguibile `oa_ded.exe` sta in `Reference\openarena\openarena-0.8.8.zip`. A: `oa_ded.exe +set sv_pure 0 +set dedicated 1 +map oa_dm1` (cartella di OpenArena, in una console); B: `bin\Win32\Release\Tools\Quake3Server.exe -fs_basepath <OA> -cgame -glwindow +set com_protocol 71 +connect 127.0.0.1`. **Riuscita**: B entra e gioca. Senza `com_protocol 71` B scrive `Server uses protocol version 71 (yours is 68).`. Rifare con `sv_pure 1` (il default di OpenArena; dal 2026-12-16 il client manda `cp` dopo ogni gamestate con i checksum dei pk3 che ha letto, calcolati come il C e uguali al C compilato su `baseoa`: `Tests\Data\Q3Host\pakchecks.golden.txt`): **atteso** che B entri e giochi; se esce con `Unpure client detected. Invalid .PK3 files referenced!` o `Cannot validate pure client!` annotare il testo e `sv_paks`/`sv_pakNames` del server (`cvarlist` o `getstatus`). Dal 2026-12-16 il client e' anche **puro** (`FS_PureServerSetLoadedPaks`): dopo il gamestate di un server con `sv_pure 1` cerca i file solo nei pk3 di `sv_paks` (nessun file sciolto tranne `.cfg`, `.menu`, `.game`, le demo e `.dat`) e mette i pk3 del server per primi nel suo ordine. **Prova in piu'**: metti un pk3 qualsiasi con un file nuovo (es. `extra/hello.txt`) in `<fs_homepath>\baseoa` di B, entra nel server `sv_pure 1` e dalla console di B guarda `path` (il pk3 in piu' deve stare dopo quelli del server) e `fdir extra/*` (vuoto); con `sv_pure 0` il pk3 si vede. Dopo `disconnect` il client resta limitato fino al gamestate seguente (come il C). **Download**: dal 2026-12-17 il client puo' scaricare i pk3 che il server referenzia e non ha (voce seguente). Al contrario, A con `openarena.exe +connect 127.0.0.1` verso un `Quake3Server -listen +set com_protocol 71`. Annotare: `Awaiting challenge` che non finisce (vorrebbe dire netchan diverso: la deduzione dalle stringhe dell'eseguibile sarebbe sbagliata), `bad command byte`, `Bad connectionless packet`.
- [ ] **Download dei pk3 mancanti** (2026-12-17; **mai provato su un vero server**: nei test solo due programmi in memoria con un pk3 sintetico). Serve un server che abbia un pk3 che il client non ha (con `sv_pure 1` o 0, `sv_allowDownload 1`, `sv_referencedPakNames` lo elenca: cartella di una mod, o un pk3 messo in `<fs_homepath>\baseoa` del server e letto dalla mappa). A: `bin\Win32\Release\Tools\Quake3Server.exe -fs_basepath <OA> -fs_homepath <cartella A> -noclient -listen +set sv_allowDownload 1 +set sv_pure 1 +map oa_dm1`; B (senza il pk3): `Quake3Server.exe -fs_basepath <OA> -fs_homepath <cartella B> -cgame -glwindow +set cl_allowDownload 1 +connect <IP di A>`. **Riuscita**: B stampa `Need paks: baseoa/<nome>.pk3`, entra nella partita, `<cartella B>\baseoa\<nome>.pk3` esiste (nessun `.tmp` accanto) ed e' uguale a quello di A; il log di A dice `clientDownload: 0 : begining "baseoa/<nome>.pk3"` e `file ... completed`. Il file e' diventato visibile con il riavvio del file system (comando `path` di B: il pk3 e' in lista). **Altri casi**: A con `sv_allowDownload 0`: B stampa `Download failed: Could not download "..." because autodownloading is disabled on the server.` ed esce dal server (con `sv_pure 1` il testo dice anche `You will need to get this file elsewhere before you can connect to this pure server.`); B con `cl_allowDownload 0` (il default, come nel C): `WARNING: You are missing some files referenced by the server:` e nessun file scritto; un pk3 grande (decine di MB) e una rete con perdita (blocchi riletti dopo un secondo, il download non si blocca e la velocita' segue `rate`: annotare tempo e dimensione); **Download via HTTP** (2026-12-18, **mai provato**: nei test solo un web in memoria; il client HTTP vero, `System.Net.HttpClient`, non e' mai stato eseguito): mettere il pk3 su un server web (anche `python -m http.server` nella cartella `<cartella A>`, che contiene `baseoa\<nome>.pk3`), A con in piu' `+set sv_dlURL "http://<IP di A>:8000"` (tra virgolette: `//` fuori dalle virgolette e' un commento), B come sopra. **Riuscita**: B stampa `URL: http://<IP di A>:8000/baseoa/<nome>.pk3`, il log di A **non** ha `begining`, B entra e il file e' uguale a quello di A. Varianti: B con `+set cl_allowDownload 3` (HTTP vietato dal client) scrive `WARNING: server allows download redirection, but it disabled by client configuration (cl_allowDownload is 3)` e scarica in banda; A con `sv_allowDownload 3` fa scrivere a B `WARNING: server does not allow download redirection (sv_allowDownload is 3)`; un `sv_dlURL` sbagliato da' `Download failed: Download Error: HTTP response code said error Code: 404 URL: ...` (o il testo di Windows per un host che non risponde) e B esce. Contro un vero OpenArena: `oa_ded.exe +set sv_allowDownload 1 +set sv_dlURL "http://..."`. Annotare: un download HTTP che non finisce mai, B che viene buttato fuori per timeout durante un pk3 grande (il client resta collegato durante l'HTTP: differenza dichiarata), `Fatal:` alla chiusura durante un download. **Annotare**: un client che resta fermo a `Awaiting gamestate` (donedl senza nuovo gamestate), `broken download`, pk3 rifiutato per `bytes long and the server said` / `checksum`.
- **Annotare**: `Can't bind`, `Server connection timed out`, client che non esce da "Awaiting challenge", pacchetti scartati, comportamento al cambio di mappa (`map_restart`, `map`) con il client collegato, una mappa che B non ha.
- [ ] **Segni e ombre sul mondo** (`RE_MarkFragments`, 2026-12-20; **mai visti**: nei test solo il conteggio dei frammenti e la parita' col C senza disegno): `bin\Win32\Release\Tools\Quake3Server.exe -fs_basepath <OA> -cgame -glwindow +map oa_dm1 +addbot Sarge 1`, senza `-frames`. **Atteso**: sotto i piedi del bot (e sotto i propri, guardando in basso) una macchia scura rotonda che segue il giocatore sul pavimento e sulle scale (`cg_shadows 1`); sparando con la mitragliatrice o lo shotgun a un muro restano i fori, un razzo lascia una bruciatura, il sangue di un colpo lascia macchie che svaniscono; sulle superfici curve (le patch: `+map oa_ctf2`, che ne ha) i segni seguono la curva; sui liquidi, il cielo e le superfici `nomarks` nessun segno. `/set cg_shadows 0` toglie le ombre, `/set cg_marks 0` i segni. **Annotare**: segni che galleggiano staccati dal muro o vi entrano (sfarfallio), segni su superfici che non dovrebbero averli, macchie squadrate o tagliate male agli spigoli, rallentamenti con tanti segni.

## N. Doom3 -headless con il suono (issue #255) — **mai ascoltato**

**Build**: `Tools\build.bat doom3 Release both`. Servono i dati di Doom 3 (`<D3>\base\pak00*.pk4`; nelle prove della
macchina di sviluppo `Reference\_dati\doom3`). Senza finestra: il programma e' a console e con `-sound` va al passo della
scheda audio (la coda e' di 4 blocchi da 4096 campioni, circa 370 ms), quindi 600 fotogrammi durano circa 10 s. Una
macchina piu' lenta (fotogrammi di piu' di 16 ms) non va al passo: dal 2026-12-28 il mixaggio tiene la scheda tre blocchi
avanti (circa 280 ms) mescolando i blocchi che le servono prima dei tic (la prima prova del 2026-12-28, con un eseguibile
di prima, dava `311 blocks queued, 0 dropped, 300 underruns` e il suono a scatti: un buco a ogni blocco).

### N1. mars_city1 sulle casse
- [ ] **Comando**: `bin\Win32\Release\Tools\Doom3.exe -headless -sound -frames 1800 +set fs_basepath "<D3>" +map game/mars_city1`
  (poi lo stesso con `bin\Win64\Release\Tools\Doom3.exe`).
- **Osservare**: dopo il caricamento (silenzio) si sentono per circa 30 s i suoni che le entita' della mappa accendono
  all'inizio (nel riepilogo senza casse: 104 emettitori su 115 suonano e fino a 6 canali per blocco; non si sa quali
  siano a orecchio: annotarli). Il giocatore e' fermo: un suono alla sua sinistra deve stare piu' a sinistra, uno
  lontano piu' piano. **Riuscita**: suono continuo,
  senza crepitii, scatti o buchi regolari; in fondo al riepilogo `sound device: open, N blocks queued, 0 dropped,
  U underruns` con `U` uguale a 0 o 1 (un buco e' il silenzio tra due blocchi: quello atteso e' il caricamento della
  mappa, se il primo blocco si mescola prima; il silenzio dopo l'ultimo blocco non conta). **Fallimento**: `U` maggiore
  di 1 (scatti), silenzio con `open`, rumore bianco, suoni accelerati o rallentati (rate sbagliato), un canale solo,
  `dropped` maggiore di zero.
- **Senza scheda audio** il programma scrive `WARNING: the sound card could not be opened: the run goes on without it` e
  va avanti (riga `sound device: not open`).
- **Log**: l'uscita del programma (riepilogo in fondo: `sound samples`, `sound mix`, `sound device`). Con `-sound` la riga
  `sound mix` dipende dalla velocita' della macchina (i blocchi seguono la scheda): non confrontarla con N2.
- [ ] **Con la finestra**: `bin\Win32\Release\Tools\Doom3.exe -glwindow -sound -frames 900 +set fs_basepath "<D3>" +set
  fs_savepath <cartella vuota> +map game/mars_city1` (rischi e build di O1). **Riuscita**: la scena di O1 con il suono
  continuo come sopra; in fondo `sound device: open, N blocks queued, 0 dropped, U underruns`. Qualche buco nei primi
  secondi o quando si apre un'area nuova e' atteso (texture caricate al primo uso: un fotogramma di piu' di circa 300 ms
  supera la scorta); il fallimento sono gli scatti regolari dopo. Chiudere con `-frames` o con la X: dopo il Quit del
  menu la scheda e' gia' chiusa e la riga dice `not open` (i numeri restano quelli della corsa).

### N2. Registrazione del mixaggio e confronto senza casse
- [ ] **Comando**: `bin\Win32\Release\Tools\Doom3.exe -headless -frames 600 -soundrecord c:\temp\mars32.wav +set
  fs_basepath "<D3>" +map game/mars_city1` e lo stesso con `bin\Win64\...` in `mars64.wav`.
- **Osservare**: ascoltare i due WAV (44100 Hz, 16 bit, stereo, circa 9,7 s) con un lettore qualsiasi: sono quello che
  `-sound` manda alla scheda. **Riuscita**: i due file sono uguali byte per byte (`fc /b`) e la riga `sound mix: 104
  blocks, 851968 values, digest 8fbcb88423a9539a` e' la stessa nelle due uscite (provato il 2026-12-23: uguali).
  **Annotare**: cio' che si sente di strano (volumi, posizione dei suoni), con il tempo nel file.

## O. Doom3 con il backend ARB2 nella finestra (issue #255, fetta 9) — **mai eseguito**

### O1. `-glwindow` (la M1 di Doom 3)

- **Rischio**: apre il driver OpenGL con i programmi ARB (`GL_ARB_vertex_program`, `GL_ARB_fragment_program`); in questa VM il driver grafico ha gia' bloccato Windows. Salvare il lavoro prima. Il GL in software di Windows (GDI, OpenGL 1.1) non ha i programmi ARB: serve una scheda vera o Mesa `llvmpipe` accanto all'eseguibile (come per M1).
- [ ] **Build**: `Tools\build.bat doom3 Release` (e `Tools\build.bat doom3 Release Win64`). Dati: la cartella di Doom 3 con `base\pak000.pk4`..`pak008.pk4` (`Reference\_dati\doom3`, mai nel repository).
- **Comando**: `bin\Win32\Release\Tools\Doom3.exe -glwindow -frames 900 +set fs_basepath <cartella di Doom 3> +set fs_savepath <cartella vuota> +map game/mars_city1` (senza `-frames` gira finche' non si chiude la finestra; `-width 1024 -height 768` per un'altra misura). Poi lo stesso con `bin\Win64\Release\Tools\Doom3.exe`.
- **Riuscita**: la console scrive `input: the keyboard and the mouse of the window` e `backend driver: <fornitore>, <renderer>, <versione>`; si apre una finestra 640x480 con il titolo `Doom 3 (DelphiDoom, ARB2 backend)` e, dopo il caricamento (`...1969 entities spawned`), si vede **l'introduzione di mars_city1 dalla camera del gioco** (il giocatore e' fermo per 5707 fotogrammi, circa 92 secondi, se non la si salta con ESC: la camera si muove da sola): muri e pavimenti con le loro texture, **luci con ombre a stencil** (le ombre dei personaggi e degli oggetti sul pavimento), riflessi speculari, il cielo `textures/skies/commoutside` (cubo `env/cloudy`) dalle finestre, il vetro (`glass2`, `heatHaze`). Alla chiusura (X della finestra o `-frames`) le righe `backend: <n> frames drawn, 0 failures`, `backend images: ... 0 not loaded`, `backend programs: 22 in the table, 22 loaded, ARB2 path 1`, uscita 0.
- **Confronto a occhio**: con Doom 3 originale (`doom3.exe +map game/mars_city1`, lo stesso punto dell'introduzione): luminosita' (`r_lightScale` 2, overbright), colore delle luci, forma e direzione delle ombre, specchio del bagno se in vista.
- **Atteso, non un difetto**: niente gui sugli schermi (le superfici gui non sono disegnate, riga `backend scene: ... gui surfaces not drawn`), niente console, niente suono (senza `-sound`: con l'opzione e' la seconda prova di N1), niente arma in mano nell'intro; texture caricate al primo uso (scatti nei primi fotogrammi); le texture sono le `.tga` (Doom 3 originale con `image_usePrecompressedTextures 1` usa le `.dds` compresse di `pak001.pk4`: stessa immagine, compressione diversa).
- **Annotare**: superfici nere o bianche, scacchiere grigie con bordo bianco (`_default`: immagine mancante, nel riepilogo `backend image not loaded: <nome>`), ombre che "bucano" i muri o che sfarfallano (stencil), luci che saturano tutto o che mancano, il cielo storto o a quadri, `backend failures` diverso da 0 (con `backend first failure: <testo>`), `Fatal:` (riga intera, uscita 1). **Copiare tutte le righe `backend: ...` e `backend warning: ...` dell'avvio** (sono le risposte del driver: `---------- R_ARB2_Init ----------` e `Available.`, una riga per programma caricato, e soprattutto `GL_PROGRAM_ERROR_STRING_ARB` / `error at <posizione>` se il driver rifiuta `interaction.vfp`, `shadow.vp` o un altro programma, e `GL_CheckErrors` con un errore GL): il conteggio `22 loaded` del riepilogo **non** dice che il driver li ha compilati. **Se fallisce subito**: `Fatal: ED3RenderGlWindowException: The OpenGL pixel format has <d> depth bits and <s> stencil bits: Doom 3 needs 24 and 8` (driver senza stencil) o `backend programs: ... ARB2 path 0` (driver senza programmi ARB: la scena non avra' interazioni).
- [ ] **Ridimensionamento**: trascinare il bordo della finestra: la vista segue la nuova misura (il viewport e' l'area client); annotare se l'immagine si deforma o resta in un angolo (`glConfig.vidWidth` resta quello dell'avvio: differenza dichiarata in `IdTech4\Doom3\README.md`).
- [ ] **Tastiera e mouse veri** (collegati il 2026-12-27, #255, **mai provati**: solo test con dispositivi finti). **Comando**: `bin\Win32\Release\Tools\Doom3.exe -glwindow +set fs_basepath <cartella di Doom 3> +set fs_savepath <cartella vuota> +map game/mars_city1 > doom3_glwindow.txt` (senza `-frames` e **senza `-events`**: con `-events` tastiera e mouse non si leggono); poi lo stesso con `bin\Win64\Release\Tools\Doom3.exe`. **Log**: il programma scrive solo sulla console (nessun `DATA\LOGS`): reindirizzare l'uscita come sopra e allegare il file; codice di uscita con `echo %ERRORLEVEL%`. Tasti da provare, in ordine (associazioni di `default.cfg` di `pak000.pk4`):
  1. **ESC** durante l'introduzione: la salta (la camera passa al giocatore); **ESC** di nuovo: menu principale; il **puntatore** delle gui si muove col mouse e un **clic** sinistro preme un pulsante (per esempio "Load Game", poi ESC per tornare); ESC chiude il menu e si torna al gioco.
  2. In partita: **W A S D** camminano, **mouse** guarda (orizzontale e verticale), **clic sinistro** o **ctrl** spara (con un'arma: `+give weapon_pistol` sulla riga di comando dopo `+map`), **spazio** o **clic destro** salta, **C** si accovaccia, **shift** corre, **rotella** cambia arma, **R** ricarica, **TAB** il PDA; un pannello di gui guardato da vicino si clicca col puntatore.
  3. Menu di salvataggio: ESC, "Save Game", scrivere un nome (lettere, **backspace** cancella), INVIO: il file appare in `<cartella vuota>\savegames`.
  4. **Fuoco**: tenendo premuto **W**, alt-tab su un'altra finestra: il giocatore si ferma (il tasto si rilascia), il cursore di Windows e' libero e si muove fuori dalla finestra; tornando sulla finestra (clic sul titolo o alt-tab) il cursore torna al centro e la vista **non** salta; lo stesso minimizzando e ripristinando.
  5. **Uscita** (con il fuoco il cursore torna al centro a ogni fotogramma: la X del titolo non si raggiunge col mouse): il pulsante **Quit** del menu principale (ESC, poi Quit: riga `the menu quit the program in frame <n>`, poi le righe del backend, uscita 0); in un'altra corsa **Alt+F4** (resta attivo: `SuppressKeyMenu` ferma solo il menu della finestra); in una terza alt-tab su un'altra finestra e clic sulla X della finestra di Doom 3 senza fuoco (righe `backend: <n> frames drawn, ...` e `session maps: ...`, uscita 0); `-frames N` chiude da solo. In ogni caso il cursore di Windows torna visibile e libero.
  **Riuscita**: tutti i punti sopra; nessun `Fatal:`; uscita 0. **Annotare**: la vista che gira da sola o a scatti quando il mouse e' fermo (centro sbagliato: annotare DPI e scala di Windows), mouse troppo lento o troppo veloce (sono pixel del cursore, non mickey di DirectInput: `sensitivity` nella console non c'e', `+set sensitivity 10` sulla riga di comando), tasti che non rispondono (tastiera non US: la tabella e' quella dei tasti virtuali US), caratteri sbagliati nel nome del salvataggio, il cursore che resta prigioniero dopo alt-tab, un tasto che resta "tenuto" dopo il ritorno. **Atteso, non un difetto**: niente console (il tasto `~` non fa nulla: non portata), il cursore nascosto sopra la finestra anche quando non ha il fuoco, il mouse non rilasciato durante il caricamento di una mappa.

## P. Rete e salvataggi dei giochi Doom (spostate da #271)

- [ ] **Deathmatch tra due PC**: build `Tools\build.bat Doom32 Release`; A: `bin\Win32\Release\Doom\Doom32.exe -net 1 <ip-B> -deathmatch -warp 1 1`, B: lo stesso con `-net 2 <ip-A>` (forma `-net <giocatore da 1> <altri host>`, `-port` per cambiare porta: `IdTech1\EngineSystem\DelphiDoom.EngineSystem.NetCommandLineReader.pas`). **Riuscita**: i due entrano nella mappa, si vedono, si colpiscono, la chat arriva; annotare firewall e scatti.
- [ ] **Salva e carica dai menu** nei quattro giochi (F2/F3): posizione, salute, armi e mostri uguali; con la vista ridotta (`screenblocks` < 10) il bordo si vede dopo il caricamento.
- [ ] **Automap aperto** (titolo, tempo, statistiche) e chat (`docs\PENDING_ISSUES.md`, #185: non provati a runtime).

## Q. OpenXcom (Xcom32)

**Build**: `Tools\build.bat Xcom32 Release`. **Comando** (TFTD): `bin\Win32\Release\OpenXcom\Xcom32.exe -data bin\OpenXcom -game bin\OpenXcom\TFTD -truecolor`;
per UFO `-game bin\OpenXcom\UFO -mod xcom1`. Senza `-user` opzioni e salvataggi stanno in `user\` accanto all'eseguibile.

- [ ] **Finestra** (`docs\XCOM_32BIT.md`, non guardati): Battlescape in finestra, finestra ridimensionata, schermo intero; con OpenGL scelto nelle opzioni e con GDI.
- [ ] **Sprite HD** (#217, mai provato sui dati veri): generare un pacchetto con `Xcom32 -data bin\OpenXcom\TFTD -hdpack <cartella> -pck TERRAIN\PORT01.PCK` (vedi `docs\XCOM_32BIT.md` par. sul generatore), rilanciare con `-hd <cartella>` e `hdSprites` accesa. **Riuscita**: tegole HD allineate, pannello non coperto, fluidita' accettabile (atteso un costo, par. 14).
- [ ] **Font di Windows** (`-fonts <fonts.cfg>`): testo leggibile e dentro i riquadri.
- [ ] **Riepilogo eventi** (tasto `e` nel Geoscape): dopo qualche giorno di gioco deve elencare gli eventi (il 15/12 era vuoto).

## R. Renderer scelto da strategie (#252): prove a mano rimaste

Nei due programmi (software e OpenGL) di Heretic e Hexen, o di Doom: cambio di gamma (F11), lampi di palette (danno, bonus, armi di Hexen), fine episodio e intermezzo, `drawfps`, barra della demo, wipe, fade di Radix (`docs\EXE_UNICO.md` par. 3.4).

- [ ] Gli otto punti sopra.
- [ ] Menu video: schermo intero dalla voce e con Alt+Invio, testo della profondita'; `-fullscreen`, `-windowed`, `-fake3d`; `.ini` uguale prima e dopo.
- [ ] `-file qualcosa.gwa` nel software (un lump) e in OpenGL (un WAD).
- [ ] **`D_Display` unificata** (`docs\EXE_UNICO.md` par. 3.17), nei quattro giochi OpenGL (`R32` = `bin\Win32\Release`): `R32\Doom\GLDoom32.exe -iwad DOOM1.WAD -windowed`, `R32\Heretic\GLHeretic32.exe -iwad HERETIC1.WAD -windowed`, `R32\Hexen\GLHexen32.exe -iwad HEXEN.WAD -windowed`, `R32\Strife\GLStrife32.exe -iwad STRIFE0.WAD -windowed`; poi lo stesso con i quattro programmi software.
  - **Fare**: dal titolo iniziare una partita (wipe; dissolvenza in Strife); ridurre la vista con `-` finche' compare il bordo, aprire e chiudere menu e console sopra il bordo; automap piena e in sovrapposizione (`Tab`), anche in pausa; finire un livello (intermezzo e ritorno); uscire dal menu (schermo ENDOOM: Doom, Heretic e Strife); una partita con `drawfps 1` nella console.
  - **Riuscita**: HUD, barra, menu e console **sopra** la vista e mai sotto; nessun resto del menu o della console sul bordo dopo la chiusura; il wipe parte una volta sola per cambio di schermo e il menu vi resta sopra; l'automap in sovrapposizione si vede sulla vista; ENDOOM compare e un tasto chiude; il contatore dei fotogrammi segna un valore pari a quello di prima (non doppio). **Fallimento**: schermo nero o vista che copre l'HUD, wipe ripetuto a ogni fotogramma, bordo sporco. **Log**: `bin\<Gioco>\DATA\LOGS\*_stderr.txt`, `crash.txt` accanto all'exe.
  - **Non e' una regressione**: `GLHexen32` disegna la vista (e l'automap in sovrapposizione) due volte per fotogramma, come prima.
  - `-nodraw` (per confronto, facoltativo): il software non mostra niente, OpenGL mostra la vista senza HUD, come prima.
- [ ] **Pagine del renderer nei menu** (`docs\EXE_UNICO.md` par. 3.18), nei quattro giochi OpenGL (righe di comando del punto sopra) e in `GLSpeedHaste32`: nessuna prova automatica le ha mai disegnate.
  - **Fare**: Options, Display Options: la prima voce e' OpenGL (non Detail). Girare l'anello con `<<` e `>>` (OpenGL, Automap, Appearance, Advanced, 32 bit e di nuovo OpenGL). Aprire Set video mode, Models, Voxels, Texture filtering e Fog e tornare con backspace e con la freccia sinistra. Cambiare ogni voce e rimetterla; spostare i due cursori della nebbia fino ai limiti; nella console `menu_opengl`. Uscire e rileggere il `.ini`.
  - **Riuscita**: stesse voci, ordine e valori di `GLDoom32` di prima (13 voci nella pagina OpenGL in Release); valori bianchi accanto al nome in Voxel mesh optimization e Filter; cursori sotto Normal fog density e White fog density; Advanced **senza** Lightmap, True 3d emulation e Optimized; il filtro cambia subito le texture. **Fallimento**: pagina vuota, cursore o valore sulla riga sbagliata, freccia che porta alla pagina Detail, `crash.txt`.
  - Nel software resta da provare a mano solo Set video mode, `Apply` (il resto lo fa `Tools\Verifica\252\Confronta-Menu.ps1`).

## S. Misure di tempo sull'ospite (#284)

Vedi `D:\Progetti\DelphiDoom\bin\Misure\LEGGIMI.md`. Con i dati altrove: `-DataRoot <cartella bin>`; opzioni `-Coppie 5`, `-Ripetizioni 3`, `-Salta assembler,vecchionuovo,xcom`.

- [ ] Pacchetto eseguito a macchina scarica, riepilogo copiato nella #284.

## T. Risorse fatte dal server MCP (issue #47, fetta 3) — **mai viste ne' ascoltate nel gioco**

**Build**: `Tools\build.bat Strumenti\Mcp\DDMcp` (e `IdTech1\Doom\ddc_doom` per DDScript). Gli strumenti si chiamano su una pipe o da un client MCP (`Strumenti\Mcp\README.md`).

### T1. Sprite, flat, suono e musica in Doom
- [ ] **Comando**: con `image_import` (uno sprite `TROOA1` e un flat `FLOOR4_8` da PNG), `sound_import` (`DSPISTOL` da un WAV) e `music_import` (`D_E1M1` da un MIDI) in `prova.wad`, poi `bin\Win32\Release\Doom\Doom32.exe -iwad DOOM1.WAD -file <area>\prova.wad -warp 1 1`.
- **Osservare**: l'imp ha l'immagine nuova con i piedi a terra (scostamenti al centro in basso), il pavimento usa il flat nuovo senza colori sbagliati, la pistola ha il suono nuovo alla stessa altezza e durata del WAV, la musica e' quella del MIDI. **Fallimento**: colori scambiati (rosso/blu), sprite che galleggia o sprofonda, flat a righe, suono accelerato o rallentato, musica muta. **Log**: `bin\Doom\DATA\LOGS\*_stderr.txt`.

### T2. Script compilati
- [ ] **Comando**: `level_create` di una mappa Hexen e `script_compile` ACS con `map` (uno script `OPEN` con `print`), poi `Hexen32.exe -iwad HEXEN.WAD -file <area>\prova.wad -warp 1`; per DDScript `script_compile` con `lump` e il nome che il motore cerca.
- **Osservare**: il messaggio dello script all'avvio della mappa. **Fallimento**: `I_Error` sul BEHAVIOR, script che non parte.

### T3. `game_run` da un client MCP vero (fetta 4)
- [ ] **Comando**: `claude mcp add ddmcp -- <bin>\Tools\DDMcp.exe --workspace <area> --read-only C:\Progetti\DelphiDoom\bin\Doom --game doom=<bin>\Doom\Doom32.exe`, poi chiedere a Claude Code un `level_create` e un `game_run` sulla mappa (anche con Heretic32, Hexen32 e Strife32 e i loro IWAD).
- **Osservare**: il client mostra il fotogramma come immagine; `outcome` `ok` per una mappa buona, `error` con la riga `I_Error` per una rotta, `timeout` con un tempo piccolo; nessuna finestra e nessun `*32.exe` rimasto dopo la chiamata. **Fallimento**: immagine non mostrata (contenuto `image` non accettato dal client), `I_Error: ... FOGMAP not found!` (WAD di sistema non trovato: `.swd` non accanto all'IWAD ne' all'eseguibile), processo che resta. Provato solo su una pipe (`Strumenti\Mcp\CLAUDE.md`, fetta 4).

## Conteggio

Le prove con casella `[ ]` sono numerate per sezione (A1-A7, B1-B6, C1-C5, D1-D7, E1-E5, F1-F7, G1-G9, H1, I1-I2, K1, L1-L3, M1, N1-N2, O1, P, Q, R, S, T1-T3) piu' le sotto-caselle di D6, G9, H1, F7, O1. Le voci **da verificare** sono quelle in cui il comando o l'opzione non si e' potuto controllare sul codice: vanno prima verificate e poi eseguite.
