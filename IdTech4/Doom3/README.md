# Doom3 (senza renderer)

Programma console che avvia il motore di Doom 3 portato (issue #255), carica una mappa, fa girare N fotogrammi del
gioco e stampa un riepilogo. Non ha finestra, renderer, suono, rete ne' input: c'e' solo il modo `-headless`.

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
```

## Licenza

Il programma collega unit derivate dal sorgente GPL di Doom 3: **GPL v3 o successiva con gli Additional Terms**
(`Reference\doom3\COPYING.txt`). Le unit scritte da zero (gli adattatori) sono GPL v2 o successiva.

## Stato

Provato solo con la compilazione (Win32 e Win64) e con i test su dati sintetici scritti ma non eseguiti
dall'autore. **Mai provato con i dati del gioco.** Vedi `CLAUDE.md` per cio' che con i dati veri probabilmente non va.
