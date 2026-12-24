# IdTech4\D3Game

Il lato gioco di Doom 3 (id Tech 4) senza renderer: le classi del gioco con la loro riflessione (`idClass`, `idTypeInfo`), l'entita' di base, la tabella delle entita' di `idGameLocal` con la generazione dalle `entityDef` e dalla mappa, il ciclo di think di un fotogramma e il collegamento alla macchina degli script. Issue #255, fase 3 (`docs\DOOM3_CENSIMENTO.md`). Port di `game\gamesys\Class.cpp`, `Class.h`, `game\Entity.cpp`, `game\Game_local.cpp` di `Reference\doom3`. **Licenza**: GPL v3 o successiva con gli "Additional Terms" di Doom 3 (`Reference\doom3\COPYING.txt`) per le unit derivate, dichiarata nell'intestazione; il motore di Doom resta GPL v2 o successiva. Nessun chiamante nel motore.

```pascal
// il sistema delle classi: dichiarazioni in qualunque ordine, poi Init
LClasses := TD3ClassSystem.Create(LPrinter, LEvents, LEventPoster);   // dichiara idClass
LClasses.Declare('idEntity', 'idClass', nil, TD3Entity.SpawnClass, True);          // ABSTRACT_DECLARATION
LDoor := LClasses.Declare('idDoor', 'idEntity',
  function: TD3Class begin Result := TMyDoor.Create(LGame, LGame); end, TMyDoor.SpawnClass);
LDoor.AddEvent(LEvents.FindEvent('open'), procedure(const ATarget: TD3Class; ...) begin ... end);
LClasses.Init;

// il gioco: la tabella delle entita' e lo spawn
LGame := TD3GameLocal.Create(LServices, LClasses);   // TD3GameServices: interfacce piccole
LGame.NewMap;
LGame.MapSource := TD3MapFileSource.Create(LMapFile);
LGame.MapPopulate;                                   // worldspawn nel numero 4094, le altre da 32
LGame.RunFrameThink;                                 // fa pensare le entita' attive
LEntity := LGame.FindEntity('door1');

// la chiusura: i gestori degli eventi catturano gioco e ponte, che non sono contati, e la macchina li libera per ultima
LBridge.UnbindClasses;
LClasses.ReleaseHandlers;
LGame.Free;
LClasses.Free;
LBridge.Free;
LMachine.Free;
```

| C++ | Pascal |
|---|---|
| `idTypeInfo`, `idClass` | `TD3TypeInfo`, `TD3Class` (`ClassBase`) |
| i membri statici di `idClass`, `idClass::Init` | `TD3ClassSystem` |
| `idEntity` | `TD3Entity` |
| `idGameLocal` (tabella delle entita', spawn, mappa, think) | `TD3GameLocal` |
| `common`, `declManager`, `program`, `idEvent`, cvar | `ID3GamePrinter`, `ID3EntityDefs`, `ID3SpawnFunctions`, `ID3ScriptNames`, `ID3MapSource`, `ID3GameSettings`, `ID3MapSteps`, `ID3EventCanceller`, `ID3EventPoster`, `ID3EntityObserver` |
| adattatori sopra `Decl`, `MapFile`, `IdLib`, `DoomScript` | `TD3DeclEntityDefs`, `TD3MapFileSource`, `TD3GameLogPrinter`, `TD3GameSettings`, `TD3ScriptBridge` |

Dettagli, decisioni, difetti del C++ conservati e parita' (7 scenari su 1410 righe del C++ vero, Win32 e Win64) in `IdTech4\D3Game\CLAUDE.md`; harness in `Tools\Verifica\255\Build-Harness-Game.ps1`; test in `Tests\DelphiDoom.Tests.D3Game` (13 test).

**Ondata 12a**: target (`idEntityPtr`), nascondere/mostrare, fisica parametrica lineare, i trigger (`TD3TriggerMulti`, `Timer`, `Count`, `Hurt`, `Fade`; `trigger_once` e `trigger_relay` sono entityDef di `idTrigger_Multi`, ipotesi), `TD3MoverBinary`, `TD3Door` e `TD3Mover` (movimento lineare). Si dichiarano con `TD3WorldClasses.Declare( LClasses, LEntityEvents, LGame )` (gli eventi nel registro della macchina prima di compilare gli script); il ponte degli script porta le code degli eventi e i valori di ritorno. Parita' sul C++ vero con un quarto harness (`Tools\Verifica\255\Build-Harness-World.ps1`: `Trigger.h`, `Mover.h`, la coda degli eventi vera e i corpi veri di `Trigger.cpp`, `Mover.cpp`, `Physics_Parametric.cpp`), 5 scenari, 1834 righe, zero differenze a Win32 e Win64; prova senza dati con un `trigger_once` che apre una porta e un `main` che l'aspetta (`Tests.D3Host.WorldProof`). Test: `Tests\DelphiDoom.Tests.D3Game` (47), `Tests\DelphiDoom.Tests.D3Host` (45).

**Ondata 13**: `TD3ClipModel` e `TD3Clip` (`idClipModel` e `idClip`: settori, `Translation`, `Rotation`, `Motion`, `Contents`, i modelli che toccano un volume) sopra `IdTech4\Collision`, le fisiche con clip model (`TD3PhysicsClip`), `idEntity::TouchTriggers` (i trigger sono clip model `CONTENTS_TRIGGER`, il `<touch>` lo manda il clip), il trigger clip model della porta con il suo `Event_Touch`, `idEntity::Damage` vero (il trigger `Hurt` toglie salute). Si usa dando al gioco un clip (`TD3GameServices.Clip`, costruito su un `ICollisionModelManager` che ha il modello `worldMap`: `Clip.Init`); senza clip tutto e' come prima. Parita' col `Clip.cpp` vero e con `neo\cm` (`Tools\Verifica\255\Build-Harness-Clip.ps1`, 265 righe di golden, tolleranza 4 ULP sulle righe `TRACE`); test 61 (Win32 e Win64). Resta fuori: bind, il giocatore (nessuno chiama `TouchTriggers` da solo), `idPush`, gli angoli, `Contacts`, `idTrigger_EntityName`/`_Touch` (par. 8 di `docs\DOOM3_CENSIMENTO.md`).

**Ondata 14**: rotazione (`TD3PhysicsParametric` con gli angoli, `TD3Mover` rotante: `rotateOnce`, `rotate`, `rotateTo`, `rotateUpTo`, `rotateDownTo`, `stopRotating`), bind e squadre fisiche (`TD3Entity.Bind`/`Unbind`/`RemoveBinds`/`JoinTeam`/`QuitTeam`, `RunPhysics` della squadra, `SortActiveEntityList`, la chiave `bind`), `TD3TriggerEntityName`, `TD3Player` ridotto (stato, inventario, `SpawnPlayer`) con le regole di giocatore dei trigger; parita' sul C++ vero con quattro scenari nuovi del harness del mondo (`mover_rotate`, `bind`, `trigger_entityname`, `trigger_player`), `Tests.D3Game` 72, Win32 e Win64.

**Ondata 15**: `idWorldspawn` vero (`TD3Worldspawn`): scrive gravita' e stamina (`ID3WorldCVars`), compila `<mappa>.script` (`ID3LevelScripts`, adattatore `TD3LevelScripts`) e ne avvia `main`, avvia le funzioni delle chiavi `call...`, non si puo' rimuovere. Chi compone da' al gioco `TD3GameServices.LevelScripts` e `TD3GameLocal.MapName` prima di `MapPopulate`; `main` parte con `DelayedStart( 0 )` e al tempo 0 gira nel primo fotogramma. Nessuna parita' col C++.

**Ondata 16**: il caricatore di mappe di produzione, `TD3MapRunner` (`ID3MapLoader` e `ID3GameRunner` di D3Host): legge la `.map`, ne fa i modelli di collisione (`TD3MapCollision`: `<mappa>.cm` se vale per quella geometria, altrimenti dalle entita' della mappa con i nodi di `<mappa>.proc`), svuota la tabella, avvia `doom_main` (`TD3MapScript`), popola il gioco col nome della mappa letta, fa girare i fotogrammi e alla chiusura toglie entita', thread e script del livello, settori del clip e modelli. Gioco, classi, ponte degli script e clip si costruiscono una volta e servono una mappa dopo l'altra. Chi compone da' un `ID3ScriptClock` (il tempo che l'host della macchina deve rispondere). Provato solo con dati sintetici; nessuna parita' col C++.

**Ondata 17**: gli adattatori di produzione per il composition root: `TD3ScriptHost` e `TD3ScriptWorld` (host e mondo della macchina degli script), `TD3MaterialCatalog` (materiali di collisione sopra le dichiarazioni), `TD3GameCVars` e `TD3SkillMapSteps` (cvar), `TD3PlayerMapLoader` (`SpawnPlayer` dopo il caricamento). Provati solo con dati sintetici.

**Ondata 20**: le entita' prendono il modello di collisione nominato dalle chiavi `clipmodel` e `model` (`TD3ClipModel.CheckModel`, stesso ordine di `idEntity::InitDefaultPhysics`), cosi' porte, mover e trigger fatti di brush hanno la forma dei loro brush. Si trovano solo i modelli gia' caricati (quelli della mappa): niente `.cm` per nome del modello e niente conversione ASE/LWO. Test su mappa sintetica; nessuna parita' col C++.

**Ondata 21**: `TD3StaticEntity` (`idStaticEntity`, i `func_static`): solido con la chiave `solid`, nascosto con `hide` o `inline`, `activate` che mostra e nasconde, sfumatura del colore (`Fade`). Si dichiara con `TD3StaticEntity.Declare` (lo fa il composition root). Test su mappa sintetica; nessuna parita' col C++.

**Ondata 22**: colore e parametri di shader sono di ogni entita' (`SetColor`, `SetShaderParm` e gli eventi `setColor`, `getColor`, `setShaderParm`, `getShaderParm`, `setShaderParms` degli script); i bersagli `idTarget` (`_Remove`, `_Show`, `_Damage`, `_SetShaderParm`, `_SetShaderTime`, `_FadeEntity`) si dichiarano con `TD3TargetClasses.Declare` (lo fa il composition root). Test su mappa sintetica; nessuna parita' col C++.

**Ondata 23**: `idTarget_SessionCommand` e `idTarget_EndLevel`; il comando che lasciano (`TD3GameLocal.SessionCommand`) lo legge la sessione dopo ogni fotogramma e carica la mappa successiva o ferma il gioco. Test su mappa sintetica; nessuna parita' col C++.

**Ondata 24**: la logica di `idLight` (`TD3Light`: livelli, acceso e spento, colore, parametri, raggio, sfumature, eventi degli script, rottura) senza renderer ne' suono, con `idTarget_LightFadeIn/Out`. Si dichiara con `TD3Light.Declare` (lo fa il composition root). Test su mappa sintetica; nessuna parita' col C++.

**Ondata 25**: `idPlat` (`TD3Plat`, i `func_plat`): riposa in basso, sale quando un giocatore vivo tocca il trigger sopra di lui e torna dopo `wait`; `no_touch`, `height`/`lip`, `time`/`speed`, `accel_time`/`decel_time`. Si dichiara con `TD3Plat.Declare` (lo fa il composition root). Test su mappa sintetica; nessuna parita' col C++.

**Ondata 26**: i mover periodici `TD3Rotater`, `TD3Bobber`, `TD3Pendulum` e `TD3Riser` (`func_rotating`, `func_bobbing`, `func_pendulum`, `func_riser`), dichiarati da `TD3MoverPeriodicClasses.Declare` (lo fa il composition root). Test su mappa sintetica; nessuna parita' col C++.

**Ondata 28**: `idElevator` (`TD3Elevator`, i `func_elevator`): piani dalle chiavi `floorPos_N`/`floorDoor_N`, porta interna legata, `gotoFloor`, `activate`, tocco del giocatore, pausa e ritorno; senza gui. Si dichiara con `TD3Elevator.Declare` (lo fa il composition root). Test su mappa sintetica; nessuna parita' col C++.

**Ondata 29**: `idItem` (`TD3Item`), gli oggetti raccolti toccandoli o attivandoli: `spin`, `dropToFloor`, `triggersize`, `start_off`, `triggerFirst`, `owner`, `respawn`, `inv_carry`; senza gui ne' suoni. `TD3Player` prende `health`, `stamina`, `heartRate` e `armor` (`Give`, `GiveItem`) (munizioni e armi: ondata 30). Si dichiara con `TD3Item.Declare` (lo fa il composition root). Test su mappa sintetica; nessuna parita' col C++.

**Ondata 30**: munizioni e armi nell'inventario di `idPlayer` (`TD3Inventory`: statistiche `ammo_`, `inclip_`, `weapon`, con `ammo_types` e i limiti `max_ammo_*`), e `health` del giocatore predefinita a 100; senza `idWeapon` ne' corredo iniziale. Test con finti; nessuna parita' col C++.

Cosa non c'e' ancora: `idPush`/`Contacts`, `idTrigger_Touch`, il giocatore intero (movimento, armi, vista), le sottoclassi di `idItem`, la figura articolata, l'IA, i salvataggi, il `RunFrame` intero (elenco con i motivi nei par. 7-10 di `docs\DOOM3_CENSIMENTO.md`).

**Ondata 31**: i tipi di dichiarazione `model` ed `export` sono registrati (i `model` senza md5 ne' animazioni).

**Ondata 40**: i `model` si leggono con md5mesh e md5anim e ci sono le entita' animate (`idAnimatedEntity`, `idAnimated`, `idAFEntity_Generic` senza figura articolata), senza renderer. Dettagli e cosa manca in `CLAUDE.md`.

**Ondata 32**: `TD3PathCorner` (`idPathCorner`: l'evento `randomPath` sceglie a caso, con il generatore del gioco, tra i bersagli che sono angoli di percorso; `TD3PathCorner.RandomPath` serve poi a IA e mover) e `TD3LocationEntity` (`idLocationEntity`: la chiave `location`, o il nome dell'entita'). Non portati il disegno di debug e `idGameLocal::SpreadLocations` (aree del renderer). Si dichiarano con `Declare` (lo fa il composition root). Test su mappa sintetica; nessuna parita' col C++.

**Ondata 33**: `TD3Sound` (`idSound`, i `speaker`) e il suono di ogni entita' senza audio: chiavi `s_*`, stato dell'emettitore, eventi `activate`/`On`/`Off` e `startSoundShader`/`stopSound` degli script; `sys.trigger` e `sys.cacheSoundShader` sono veri. Un suono in loop dura finche' lo si ferma, gli altri finiscono subito (nessun campione letto). Test su mappa sintetica; nessuna parita' col C++.

**Ondata 34**: `func_emitter` e `func_splat` (`TD3FuncEmitter`, `TD3FuncSplat`): accensione e spegnimento delle particelle come stato, senza renderer. Test su mappa sintetica; nessuna parita' col C++.

**Ondata 35**: suoni di porte, mover, oggetti e luci come stato dell'emettitore, con le estrazioni casuali del C++. Nessun audio; test su mappa sintetica, nessuna parita' col C++.

**Ondata 36**: `idMoveable` (`TD3Moveable`) con la fisica a corpo rigido (`TD3PhysicsRigidBody`): cade, urta, si ferma, si attiva. Il modello di collisione viene dal file `.cm`; senza, l'oggetto resta fisso con un avviso. Ora anche le altre entita' caricano il `.cm` del loro modello. Test su dati sintetici; nessuna parita' col C++.

**Classi della storia** (ondata 37): `TD3TargetClasses` (tip, email, obiettivo principale, chiamata di funzione), `TD3ItemClasses` (PDA, video, obiettivi), `TD3LocationSeparator`, `TD3SplinePath`; lo stato del PDA e dei suggerimenti e' `TD3Player.Journal`.

**Effetti** (ondata 38): `TD3EntityFx` (`func_fx`) sulle dichiarazioni `fx`: tempi, suoni ed estrazioni casuali; nulla di disegnato.

**Camere e cinematica** (ondata 39): `func_cameraview` e `func_cameraanim` (`TD3CameraClasses`, lettura di `.md5camera`), `setCamera`/`firstPerson` degli script, `SetCamera` e `SkipCinematic` del gioco; nulla di disegnato. Test su mappa sintetica; nessuna parita' col C++.

**Ondata 41**: `TD3Actor` (`idActor`) e `TD3AI` (`idAI`), solo stato allo spawn e attivazione: visibili e solidi o nascosti come nell'originale, con i dati dell'oggetto di script ma senza eseguirlo. Niente percezione, navigazione, movimento, combattimento, testa, allegati ne' cinematiche. Si dichiarano con `TD3AIClasses.Declare` (lo fa il composition root). Test su dati sintetici; nessuna parita' col C++. Dettagli in `CLAUDE.md`.

**Ondata 46**: le AI si girano (`turnTo`, `turnToPos`, `turnToEntity`, `facingIdeal`, `getTurnDelta`, `animTurn` e la velocita' di rotazione, `TD3AITurn`) e gli script cambiano lo stato del dialogo (`setTalkState`). La rotazione e' solo stato: nulla la disegna. Nessuna parita' col C++.

**Ondata 47**: i personaggi camminano (`moveToEntity`, `moveStatus`): fisica dei mostri (`TD3PhysicsMonster`), movimento dall'animazione lungo il percorso AAS della mappa (`TD3AIMovement`, `TD3AasMaps`). Nessun aggiramento degli ostacoli (fatto nell'ondata 48); nessuna parita' col C++. Dettagli in `CLAUDE.md`.

**Ondata 48**: aggiramento degli ostacoli (`TD3AvoidBody`, `TD3AIAvoidance`, unit `AI.AvoidBody` e `AI.Avoidance`, sopra `TAvoidPathFinder` di `IdTech4\Aas`; chiave `ignore_obstacles`), eventi `moveToPosition`, `waitMove`, `getMoveType`, `setMoveType`, `saveMove`, `restoreMove`, `getObstacle`. I volanti e chi scivola camminano; `kickObstacles` non e' portato; nessuna parita' col C++.

**Fase 8, nona fetta**: gli effetti del danno (`TD3DamageEffects`: suono, ferita, schizzo di sangue e decalcomania del tipo di superficie, con parita' bit per bit sul C++ vero, `Tools\Verifica\255\Build-Harness-Damage.ps1`) e `idProjectile` (`TD3Projectile`: lancio, urto, esplosione, miccia), che li chiama; nessuna arma o IA lancia ancora un proiettile. Dettagli in `CLAUDE.md`.

**Combattimento (2026-12-19)**: le IA lanciano missili (`TD3AIMissile`: `createMissile`, `attackMissile`, `fireMissileAtTarget`, `launchMissile`, con la traiettoria di `TD3AITrajectory`) e il fuoco e le munizioni di `idWeapon` sono portati (`TD3WeaponFire`, non ancora collegato a un'arma del giocatore); parita' bit per bit sul C++ vero (`Tools\Verifica\255\Build-Harness-Missile.ps1`, `Build-Harness-Weapon.ps1`). Il comando `script` (`TD3ScriptCommand`) fa girare una riga di script, i proiettili sono contati (`TD3GameComposition.ProjectileStats`). Dettagli in `CLAUDE.md`.

**Arma del giocatore (2026-12-19)**: `idWeapon` e' un'entita' del giocatore (`TD3Weapon`, macchina a stati dello script dell'arma `TD3WeaponScript`, eventi `TD3WeaponEvents`), con il cambio d'arma, il fuoco e gli impulsi di `idPlayer` (`TD3PlayerWeapons`), la parte armi e munizioni di `RestoreInventory`, il comando `give` (`TD3GiveCommand`) e un usercmd di prova (`TD3TestUsercmds`, comando `testUsercmd`: il generatore vero non e' collegato). Su `mars_city1` il giocatore ha i pugni nascosti da `no_Weapons`; con `give weapon_pistol` e l'attacco tenuto la pistola spara il caricatore (12 lanciati in 6 s, uguale a Win32 e Win64). Nessuna parita' col C++ per la macchina a stati; vista in prima persona ridotta, script del giocatore non portato. Dettagli in `CLAUDE.md`.
**Danno degli attori (2026-12-19)**: danno con inflittore e attaccante, dolore di `idActor` e `idAI`, danno ad area (`TD3RadiusDamage`) e modello di combattimento degli attori (i proiettili colpiscono i triangoli dell'MD5: `TD3RenderModelTrace`, `TD3CombatLinkRunner`); parita' bit per bit sul C++ vero (`Tools\Verifica\255\Build-Harness-Radius.ps1`, `Build-Harness-Trace.ps1`). Dettagli in `CLAUDE.md`.
**Teste e fumo (2026-12-19)**: le teste degli attori (`idAFAttachment` di `SetupHead`) sono presentate e hanno il loro modello di combattimento (un colpo alla testa passa il danno al corpo, `TD3HeadStats`); il fumo del gioco (`idSmokeParticles`: `TD3SmokeParticles`, `TD3SmokeRunner`, `TD3SmokeRenderModel`) e' collegato ai proiettili con `smoke_fly`, con parita' sul C++ vero (`Tools\Verifica\255\Build-Harness-Smoke.ps1`). Dettagli in `CLAUDE.md`.
**Vista del giocatore (2026-12-19, P4)**: la vista in prima persona di `idPlayer` (`TD3PlayerView`: bob, occhio, kick del danno e del rinculo, `CalcFov` e zoom, angoli dall'usercmd con i delta, posto dell'arma di vista con `GunTurningOffset`/`GunAcceleratingOffset` e la deriva) e `idWeapon::MuzzleRise`, con parita' bit per bit sul C++ vero (`Tools\Verifica\255\Build-Harness-View.ps1`, 773 righe, Win32 e Win64); `ui_autoSwitch`/`ui_autoReload` dalle user info (`TD3UserInfoCVars`), `weapon_nightmare` a skill 3, le luci del lampo dell'arma (`TD3WeaponFlashLight`). Senza `idPhysics_Player` nel gioco il giocatore sta fermo: bob e accovacciamento sono provati solo dalla parita'. Lo script del giocatore (`ai_player.script`, animazioni di busto e gambe) e i bossoli non sono portati. Dettagli in `CLAUDE.md`.
**Percezione dell'IA (2026-12-20, Q4)**: le IA vedono (campo visivo, linea di vista dagli occhi), reagiscono per squadra e rango, scelgono il nemico (`findEnemy`, `findEnemyAI`, `setEnemy`), lo seguono a ogni fotogramma (`AI_ENEMY_VISIBLE`, `AI_ENEMY_IN_FOV`, l'ultima posizione vista) e `attackMissile` gli spara dove l'hanno visto (`TD3AISight`, `TD3AIEnemy`, `TD3AIEnemyEvents`, `TD3GameSightWorld`); `canHitEnemyFromJoint` e il comando di console `spawn` (`TD3SpawnCommand`). Parita' bit per bit sul C++ vero (`Tools\Verifica\255\Build-Harness-Sight.ps1`, scenario `enemy` di `Build-Harness-Missile.ps1`). Su `mars_city1` nessuna IA sceglie il giocatore (sono della sua squadra, come nel C++); una `monster_turret` messa davanti a lui con `spawn` lo sceglie e spara da sola. Udito, corpo a corpo e movimento verso il nemico non sono portati. Dettagli in `CLAUDE.md`.

**Animazioni e script del giocatore (2026-12-20, Q5)**: con la cvar del port `g_playerScript 1` il giocatore ha l'animator del suo modello (`model_sp_marine`, busto e gambe), i tre stati di animazione e l'oggetto di script `object player` di `ai_player.script` (`TD3PlayerAnimation`, componente di `TD3Player`, che non diventa un `TD3Actor`), `AdjustBodyAngles` e `UpdateConditions` con parita' bit per bit sul C++ vero (`Tools\Verifica\255\Build-Harness-Body.ps1`, 203 righe, Win32 e Win64), gli stati `RaiseWeapon`/`LowerWeapon`/`ReloadWeapon` e le `AI_*` dell'arma. Spento (predefinito) nulla cambia. Senza `idPhysics_Player` le gambe non camminano (`xyspeed` 0): girano con la vista e il busto alza, spara, mira e ricarica. Dettagli in `CLAUDE.md`.

**Fisica del giocatore (2026-12-20, Q3)**: `idPhysics_Player` (`TD3PhysicsPlayer`: cammino, corsa con stamina, salto, accovacciarsi, scale, acqua, salita e discesa dei gradini, scivolamento sui piani ripidi, cadute con `CrashLand`) con parita' a zero differenze sul C++ vero (`Tools\Verifica\255\Build-Harness-PhysPlayer.ps1`, 10 scenari su un mondo finto di piani, Win32 e Win64), collegata a `TD3Player` (`TD3PlayerMovement`) in un gioco con il clip: bob, salita, atterraggio e accovacciamento della vista non sono piu' a zero. Su `mars_city1` la scatola del giocatore tocca il trigger dell'intro (come nel C++): `Doom3 -headless` resta nell'intro per circa 93 s. Dettagli in `CLAUDE.md`.

**Fisica e animazioni del giocatore insieme (2026-12-20)**: unendo Q3 e Q5 i flag `AI_ONGROUND`, `AI_CROUCH`, `AI_ONLADDER`, `AI_JUMP` dello script vengono da `idPhysics_Player` dopo la fisica e prima del bob e di `CrashLand` (come in `idPlayer::Move`) e `AI_RUN` legge la stamina vera: con `g_playerScript 1` e `testUsercmd forward 127` le gambe passano a `Legs_Walk_Forward`. `testUsercmd clear` rilascia anche le mosse (conflitto tra i due filoni, tenuto il significato di Q3). Dettagli in `CLAUDE.md`, sezione "Unione della fisica".

**Partenza, teletrasporto e cambio di mappa (2026-12-20, R5)**: `idPlayerStart` (`TD3PlayerStart`) teletrasporta il giocatore quando e' attivato (`idPlayer::Teleport`: abbassa l'arma, origine piu' l'epsilon del clip, pavimento entro 16 unita' se non ha contatti, angoli del punto, gambe dritte, `KillBox` che in giocatore singolo avvisa soltanto), con `exitTeleporter` e le tre fasi di `visualFx` (la vista privata di `visualEffect` non e' portata). Su `mars_city1` l'ultima camera dell'intro attiva `info_player_teleport_1`: dopo i 92832 ms dell'intro il giocatore e' a 1267 -1501 0,25 e cammina da li' (prima restava alla partenza; il `info_player_teleport_2` citato prima non esiste nella mappa). Il cambio di mappa di `idTarget_EndLevel` porta salute, armatura, munizioni, armi, arma corrente e oggetti alla mappa successiva (`TD3MapChange` tra sessione e gioco, `SavePersistantInfo`/`RestorePersistantInfo`); provato anche su dati veri, `mars_city1` -> `mc_underground`. Dettagli in `CLAUDE.md`, sezione "Partenza, teletrasporto e cambio di mappa".
**Il giocatore come bersaglio e l'udito (2026-12-20, R4)**: `idPlayer::Damage`, `CalcDamagePoints`, `Killed` e il respawn (`TD3PlayerDamage`, con la parita' bit per bit sul C++ vero: `Tools\Verifica\255\Build-Harness-PlayerDamage.ps1`), le cvar `g_knockback`, `g_damageScale`, `g_armorProtection`, `g_useDynamicProtection`; con `g_playerScript 1` il corpo del giocatore e' presentato e ha il modello di combattimento (i proiettili lo colpiscono; con 0 no). L'udito dell'IA: `gameLocal.AlertAI` (`TD3AIAlert`), `heardSound`, il nemico che nasce dal danno, con lo scenario `alert` del harness della vista. Su `mars_city1` una `monster_turret` uccide il giocatore (20 colpi) e la sessione riceve `died`. Non fatti: la lista dei nemici degli attori e `moveToEnemy`. Dettagli in `CLAUDE.md`.

**La spinta geometrica (2026-12-23, S5)**: `idPush` (`TD3Push`, parita' bit per bit con `Tools\Verifica\255\Build-Harness-Push.ps1`, tre scenari), `gameLocal.push` (`TD3GamePush`), la fisica parametrica che spinge, si blocca e salva lo stato, `RunPhysics` con `<teamblocked>`/`<partblocked>`, il ramo del push di `SlideMove`, i gestori della porta e il suo `solidForTeam`. Solo il giocatore e' spingibile (mostri, moveable, figure no). Su `mars_city1` la porta `level2left` che si chiude spinge il giocatore di 33 unita' contro l'altra meta', e' bloccata da lui e si riapre. Dettagli in `CLAUDE.md`.

**Figure articolate spinte (2026-12-24)**: dopo mostri e corpi rigidi (T25) anche `idPhysics_AF` risponde a `idPush` (`TD3PhysicsAF` e' un `ID3PushBody`: `SaveState`, `RestoreState`, `SetPushed`, la velocita' di spinta di `Evaluate`, `ClipTranslation`/`ClipRotation` di tutti i corpi, `IsGroundEntity`); porte, mover e ascensori spingono i ragdoll e si bloccano su di loro; `IsActiveGibbingFigure` riconosce la figura attiva con `gib`. Parita' bit per bit con `Build-Harness-PushBody.ps1` (scenario `af`). Poi il gib (`idAFEntity_Gibbable::Gib`, `SpawnGibs`, l'evento `gib`, `idActor::Gib`) e `DropAFs`: un cadavere con `gib` che blocca una porta va a pezzi, un mostro ucciso sotto -20 da un danno con `gib` lascia i suoi pezzi; senza oracolo (attesi dal sorgente). Dettagli in `CLAUDE.md`.

**La lista dei nemici (2026-12-23, S5)**: `idActor::enemyList` (`TD3EnemyLists` del gioco, `SetEnemy`/`ClearEnemy`/dormienza), `hasEnemies`, `nextEnemy`, `closestEnemyToPoint` (anche sul giocatore), `closestReachableEnemyOfEntity`; parita' bit per bit con due scenari nuovi del harness della vista. Su `mars_city1` una `char_sentry` con `lead_player 1`, attivata, sceglie come nemico la `monster_turret` che attacca il giocatore ed entra in `state_Combat` (non combatte: gli eventi d'attacco del suo script non sono portati). Dettagli in `CLAUDE.md`.

**L'IA che combatte (2026-12-24, T4)**: `canHitEnemy`, `canHitEnemyFromAnim` (con `CalculateAttackOffsets` in un fotogramma proprio), `canReachEnemy`, `locateEnemy`, `moveToEnemy`, `moveToAttackPosition` (`idAASFindAttackPosition` su `FindNearestGoal`) e i frame command `begin_attack`, `end_attack`, `muzzle_flash`, `create_missile`, `launch_missile`; parita' bit per bit con lo scenario nuovo `canhitanim` del harness dei missili e con il harness nuovo del movimento sul vero `idAASLocal` (`Tools\Verifica\255\Build-Harness-AIMove.ps1`, due scenari). Su `mars_city1` la sentinella resta in `state_Combat` e spara alla torretta, uno zombi si avvicina al giocatore sull'AAS da 240 a 70 unita' (`Doom3 -headless`, riga `ai ...`, Win32 e Win64 uguali). Non fatti: il corpo a corpo, `fire_missile_at_target`, `idPlayer::GetAASLocation`, il PVS della ricerca della posizione d'attacco. Dettagli in `CLAUDE.md`.
