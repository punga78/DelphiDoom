# Doom 3: classi mancanti e salvataggi rifiutati, mappa per mappa (#299, 2027-01-01)

Base per i prossimi giri della #299. Le 33 mappe `maps/game/*` dei pk4 (con `game/pdas` e le cinque `game/mp/*`) caricate una per una:

```
Doom3 -headless -frames 5 -savegame 3 <file> +set fs_basepath <dati> +set fs_savepath <cartella> +map game/<mappa>
```

Win32, difficolta' di default, codice di `4b27d2e95` (le cinque classi che restavano senza salvataggio ci sono gia'); `delta2b` e `delta3` rifatte dopo la correzione di `idAnimated` (sotto).

**Cosa non vede**: le entita' tolte dalla difficolta' (`not_medium`...), quelle che nascono dopo i primi cinque fotogrammi, gli eventi e gli script che partono col gioco. Una classe che manca non nasce, quindi non compare tra i salvataggi rifiutati.

## Mappe

| Mappa | Classi non trovate | Salvataggio al fotogramma 3 |
|---|---|---|
| `mars_city1`, `mc_underground`, `mars_city2`, `admin`, `alphalabs1` | nessuna | si' |
| `alphalabs2` | `idDamagable` (1), `idSecurityCamera` (6) | **rifiutato**: `idTarget` e `idLight` nati da script; **tutto portato il 2027-01-02** |
| `alphalabs3` | `idAFEntity_ClawFourFingers` (`crane`), `idTrigger_Touch` (1), portati il 2027-01-02 | si' |
| `alphalabs4` | `idAI_Vagary` (2), portato il 2027-01-02 | si' |
| `enpro` | `idActivator` (1), portato il 2027-01-02 | **rifiutato**: `idLight` nata da script; **accettato dal 2027-01-02** |
| `commoutside` | nessuna | si' |
| `comm1` | ~~`idTarget_LevelTrigger` (2)~~ nessuna (2027-01-02) | si' |
| `recycling1` | `idDamagable` (1), portato il 2027-01-02 e provato in partita (`D3Game.Recycling1Walk`) | si' |
| `recycling2` | nessuna | si' |
| `monorail` | `idActivator` (2), portato il 2027-01-02 | si' |
| `delta1`, `delta2a` | nessuna | si' |
| `delta2b` | nessuna | si' (prima della correzione non si caricava) |
| `delta3` | `idSecurityCamera` (2) | si' (prima della correzione non si caricava) |
| `delta4`, `delta5` | ~~`idTarget_RemoveWeapons` (1 ciascuna)~~ nessuna (2027-01-02) | si' |
| `hell1` | ~~`idTeleporter` (1), `idTarget_RemoveWeapons` (3)~~ nessuna (2027-01-02) | si' dal 2027-01-02 (prima rifiutato: 9 `idLight`, 3 `idStaticEntity`, 2 `idBeam`, 1 `idMover` nati da script) |
| `cpu` | `idSecurityCamera` (6) | si' |
| `cpuboss` | nessuna | si' |
| `site3` | `idActivator` (1), portato il 2027-01-02 | si' |
| `caverns1` | nessuna | si' |
| `caverns2` | `idAI_Vagary` (2), portato il 2027-01-02 (mappa non ricaricata) | si' |
| `hellhole` | ~~`idTarget_EnableStamina` (1)~~ nessuna (2027-01-02) | si' dal 2027-01-02 (prima rifiutato: 2 `idLight` nate da script) |
| `mp/d3dm1`..`d3dm4` | nessuna | si' |
| `mp/d3dm5` | `idDamagable` (1) | si' |
| `pdas` | non caricata | `ECollisionFormatException`: il `.cm` ha una coordinata di 1E30 alla riga 3382 (contenitore di PDA, nessun livello la carica) |

## Per classe

| Classe | Mappe |
|---|---|
| `idDamagable` | `alphalabs2`, `recycling1`, `mp/d3dm5` (in lavorazione con `alphalabs2`) |
| `idSecurityCamera` | `alphalabs2`, `delta3`, `cpu` (in lavorazione con `alphalabs2`) |
| `idAFEntity_ClawFourFingers`, `idTrigger_Touch` | `alphalabs3`; senza la gru `map_alphalabs3_crane.script(490)` ferma il `main` della mappa (`bindToJoint`) |
| `idAI_Vagary` | `alphalabs4`, `caverns2`: **portato** il 2027-01-02 |
| ~~`idActivator`~~ | `enpro`, `monorail`, `site3`: **portato il 2027-01-02** (`DelphiDoom.D3Game.Activator`), con il salvataggio |
| `idTarget_RemoveWeapons` (portata il 2027-01-02) | `delta4`, `delta5`, `hell1` |
| `idTarget_LevelTrigger` (portata il 2027-01-02) | `comm1` |
| `idTeleporter` (portata il 2027-01-02) | `hell1` |
| `idTarget_EnableStamina` (portata il 2027-01-02) | `hellhole` |

**Salvataggio**: nessuna classe nata con la mappa e' piu' rifiutata. Le entita' che uno script fa nascere con `sys.spawn` si salvano se la classe ha `RespawnsForRestore`: dal 2027-01-02 anche `idLight`, `idTarget`, `idStaticEntity`, `idBeam` e `idMover` (le altre: `born after the map and the player`). Vale anche per un effetto di `startFx` (`idEntityFx`) finche' dura.

## Altro visto nei primi fotogrammi

- **Corretto**: `idAnimated` con la chiave `wait` passava un numero sbagliato di argomenti ad `activate` e il caricamento di `delta2b` e `delta3` finiva con `idEvent::Alloc : Wrong number of args`.
- Eventi di script senza gestore: `time` (`caverns1`, non indagato; in `commoutside` e' un errore del dato: `goofyarm_4` e' una `func_static`), ~~`setSmokeVisibility` (`commoutside`, `delta4`)~~ (portato lo stesso giorno, con le particelle delle IA), `setOwner` su un'IA (`hell1`), ~~`onSignal` (`commoutside`)~~ (portato il 2027-01-02 con `clearSignalThread` e `idEntity::Signal`), `sys.setShaderParm` (`delta1`, `mp/d3dm1`), `sys.setcvar` (`hellhole`).
- ~~`ragdoll` di `idAnimated` non portato: `enpro` (2), `delta4` (2)~~ (portato il 2027-01-02); `smoke_trail` `gibwound.prt` degli `idMoveableItem`: `delta1`.
- Non indagati: `af_pose` mancante dei tre marine di `alphalabs2`; `monster_boss_sabaoth_1` di `cpuboss` che non raggiunge i `path_corner`; ~~`monster_turret_1` (`monorail`) senza AAS~~ (del dato, `"aas" ""`: la torretta spara e si spegne, 2027-01-02); `guardian_spawn` (`hell1`) senza AAS; `map_delta4::d4_fadesounds` che manca.

## Censimento rifatto il 2027-01-02

`comm1`, `delta4`, `delta5`, `hell1`, `hellhole`, stesso comando, Win32: nessuna classe non trovata e salvataggio accettato in tutte e cinque. Le altre mappe non sono state rifatte. `idAI_Vagary` e `idActivator`, che restavano, sono portate lo stesso giorno.
