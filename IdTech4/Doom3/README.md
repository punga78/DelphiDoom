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
```

Il suono (`IdTech4\D3Sound`) gira su un dispositivo **nullo**: nessuna scheda audio, i blocchi di 4096 campioni
stereo sono mescolati e contati, non ascoltati. Il tempo del mixaggio avanza di 16 ms a ogni tic (non con l'orologio
della macchina), quindi i contatori sono gli stessi a ogni esecuzione. I campioni WAV e OGG si leggono dai PK4 alla
prima volta che un'entita' li suona.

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
