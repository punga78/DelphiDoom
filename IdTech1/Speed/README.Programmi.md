# Speed

Due programmi: `Speed32` (da riga di comando, sotto) e `SpeedHaste32` (il gioco sul motore di Doom, in fondo: "SpeedHaste32").

Speed Haste (Noriaworks 1995, fork GLSpeed di DelphiDoom, issue #168). `Speed32` **non e il gioco**: e un programma di prova nello stile di `Games\Keen\Keen32` e `Games\Greed\Greed32`, con composition root
proprio (`DelphiDoom.Speed.Composition.pas`; non tocca `ComposeEngine` ne `TIdTechGeneration`).

```
Tools\build.bat IdTech1\Speed\Speed32            (output bin\Speed\Speed32.exe)
Speed32 -jcl <SPEEDH.JCL o la cartella> -list                  elenca i lump del WAD tradotto e i modelli I3D
Speed32 -jcl <...> -level 1..8 -laps 2 -cars 8 -tics 20000     una gara di auto del computer su una pista
```

* La traduzione e `IdTech1\Speed` (S1-S2): il contenitore diventa un WAD in memoria (`IGameWadComposer`).
* La gara e `DelphiDoom.Speed.RaceSimulation`: legge `THINGS` (punti del percorso di tipo 512 e posizioni di partenza di tipo 241), `PATH` (velocita) e il flat `FMAPnn` (terreno) del livello E1M<n>
  e fa girare le classi di `Games\Racing` (guidatore del computer, fisica, percorso, classifica). Non c'e il motore: niente muri e niente urti tra le auto, niente suono (`DelphiDoom.Speed.Sim.Effects`
  conta le richieste), la vista e il punto di partenza della prima auto (`DelphiDoom.Speed.Sim.Geometry`).
* Con i dati dello shareware (`Reference\_dati\speed\SPEEDH.JCL`: 1613 lump, 50 modelli, E1M1 con 88 punti e E1M2 con 186) le otto auto finiscono 2 giri sia su E1M1 sia su E1M2. Il tempo dei giri su E1M2 varia molto
  (2761-4433 tic) perche senza muri le auto escono dalla pista; **non c'e un riferimento dal vecchio gioco** per questo.
* Codice di uscita: 0 se tutte le auto finiscono i giri entro `-tics`, 2 se no (anche se il livello non c'e: lo dice il testo), 1 per un errore (file mancante, argomento sbagliato).
* Test: `Tests\DelphiDoom.Tests.Speed` (`DelphiDoom.Tests.Speed.RaceSimulation`).

## Che cosa manca per il gioco (S5)

Il gioco su motore id Tech 1 (`GLSpeed32`): `m_base` con `_GAME`, profilo Iwad e `TSpeedLevelRules` in `ComposeLevelRules`; `mobj_t` e `player_t` propri (con `TRacingCarState` copiato da e verso l'oggetto);
le azioni `A_*` di `speed_actions`, HUD (`speed_hud`), menu, schermate, intermission, `speed_end_screen`; il file dei record su disco (`TRacingScoreTableStore`); i savegame (`Framework\Base\Serializer` con la tabella del
gioco); l'adattatore OpenGL dei modelli I3D (`Framework\Formati\Models`). Vedi `IdTech1\Speed\README.md` e `Games\Racing\README.md` ("Come si collega").

## SpeedHaste32: il gioco sul motore di Doom (primo passo)

```
Tools\build.bat SpeedHaste32             (output bin\Speed\SpeedHaste32.exe; e nella lista "giochi")
SpeedHaste32 -devparm -nomusic -nosound -warp 1 1
```

Accanto all'eseguibile servono `SPEEDH.JCL` (i dati del gioco, non sono nel repository) e `Speed32.swd` (per ora una copia di `Doom32.swd`).

* `SpeedHaste32.dpr` e' il motore di Doom software con i define `DOOM;SPEED` (`_GAME = 'Speed'`), come `IdTech1\Radix\Radix32`; `Speed32` resta il programma da riga di comando (le sue uscite non cambiano).
* `W_AddFile` traduce `SPEEDH.JCL` con `IdTech1\Speed` (`IdTech1\Base\DelphiDoom.Engine.Speed.DataConverter.pas`); il livello si carica con le regole di Doom piu' `DelphiDoom.Engine.Level.SpeedRules.pas` (in questa cartella), che legge il percorso della gara.
* A runtime (shareware): carica E1M1 (88 punti di percorso, 19 posizioni di partenza) e resta nel livello; si vedono l'erba del circuito e i muri con i cartelloni. Non ci sono ancora le auto, la gara, l'HUD, il menu, il cielo del circuito: il giocatore e' il marine di Doom a piedi.
* Che cosa manca e il censimento delle unit del fork: `IdTech1\Speed\CLAUDE.md`.
* `GLSpeedHaste32` (`Tools\build.bat GLSpeedHaste32`) e' lo stesso gioco con il renderer OpenGL (auto e decorazioni come modelli I3D, #290); compilato, non provato a schermo.
* Nel menu di New race, in tutti e due i programmi, l'auto scelta gira disegnata dal suo modello I3D (`mn_drawmodel` del fork; `DelphiDoom.Speed.CarPreview`).
