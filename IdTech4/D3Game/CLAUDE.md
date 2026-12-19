# IdTech4\D3Game — note per Claude

`IdTech4\D3Game` (issue #255, fase 3 "il gioco senza renderer" di `docs\DOOM3_CENSIMENTO.md`, ondata 11) e' il primo pezzo del lato **gioco** di Doom 3 (`Reference\doom3\neo\game`): la riflessione delle classi (`idClass`, `idTypeInfo`), l'entita' di base, la tabella delle entita' di `idGameLocal` con la generazione dalle `entityDef` e dalle mappe, il ciclo di think di `RunFrame` e il collegamento con la macchina degli script di `IdTech4\DoomScript`. **Non ha chiamanti nel motore** (nessun eseguibile `Doom3`). Licenza: **GPL v3 o successiva con gli "Additional Terms" di `Reference\doom3\COPYING.txt`** per le unit derivate (intestazione di ognuna: `Types`, `Errors`, `ClassBase`, `ClassSystem`, `Entity`, `Local` e, dall'ondata 12a, `EntityEvents`, `PhysicsTime`, `PhysicsStatic`, `PhysicsParametric`, `Trigger` e `Trigger.*`, `MoverBinary`, `Door`, `Mover`, `Worldspawn`, `Elevator` e, dall'ondata 29, `Item`); GPL v2 o successiva per le unit scritte da zero (`Intf`, `Physics.Intf`, `WorldClasses`, `DeclEntityDefs`, `MapFileSource`, `Settings`, `LogPrinter`, `ScriptBridge` e i test).

## Classi (una per unit, `DelphiDoom.D3Game.*`)

| C++ | Pascal |
|---|---|
| `idTypeInfo` (costruttore con collegamento in qualunque ordine, `Init`, `Shutdown`, `IsType`, `RespondsTo`, `CreateInstance`) e `idClass` (`GetType`, `GetClassname`, `IsType`, `RespondsTo`, `CallSpawn`, `ProcessEventArgPtr` ridotto, distruttore con `idEvent::CancelEvents`) | `TD3TypeInfo`, `TD3EventMap`, `TD3Class` (`ClassBase`: `Class.h` le dichiara insieme; l'unit non si chiama `Class` perche' e' una parola riservata) |
| `idClass::typelist`/`types`/`typenums`/`typeNumBits`/`classHierarchy`, `Init`, `Shutdown`, `GetClass`, `GetType( int )`, `CreateInstance( name )`, `ListClasses_f`, e `idClass` stessa con `EV_Remove` ed `EV_SafeRemove` | `TD3ClassSystem` (`ClassSystem`) |
| `idEntity` (numero, nome, argomenti, flag di think, liste; `Spawn` ridotto, `SetName`, `GetEntityDefName`, `IsActive`, `BecomeActive`, `BecomeInactive`, distruttore) | `TD3Entity`, `ID3EntityWorld` (`Entity`) |
| `idGameLocal` (tabella, `RegisterEntity`, `UnregisterEntity`, `SpawnEntityType`, `SpawnEntityDef`, `FindEntityDef`, `InhibitEntitySpawn`, `SpawnMapEntities`, `MapPopulate`, hash dei nomi, `FindEntity`, `FindEntityUsingDef`, il ciclo di think di `RunFrame`, l'inizio di `InitFromNewMap`) | `TD3GameLocal`, `TD3GameServices` (`Local`) |
| `gameLocal.Error` | `TD3GameErrors` (`Errors`), `ED3GameException` (`Types`) |
| costanti di `Game_local.h` e `Entity.h` | `Types` (`D3_*`) |
| `common`, `declManager`, `program`, `idEvent`, i cvar `g_skill`, `g_cinematic` | interfacce piccole in `Intf` (`ID3GamePrinter`, `ID3EntityDefs`, `ID3SpawnFunctions`, `ID3ScriptNames`, `ID3MapSource`, `ID3GameSettings`, `ID3MapSteps`, `ID3EventCanceller`, `ID3EventPoster`, `ID3EntityObserver`) |
| adattatori | `TD3DeclEntityDefs` (sopra `IDeclManager`), `TD3MapFileSource` (sopra `TMapFile`), `TD3GameSettings`, `TD3GameLogPrinter` (sopra `IIdLibLog`), `TD3ScriptBridge` (sopra `TDoomScriptMachine`) |

### Ondata 12a (2026-11-18): target, fisica lineare, trigger, mover e porte

| C++ | Pascal |
|---|---|
| gli `idEventDef` di `Entity.cpp`, `Trigger.cpp` e `Mover.cpp` usati dalle classi | `TD3EntityEvents` (`EntityEvents`: definiti nel registro della macchina prima di compilare gli script) |
| `idEntityPtr<idEntity>` (stessa codifica del C++: `spawnId << GENTITYNUM_BITS \| numero`) | `TD3EntityPtr` (record nell'unit `Entity`) |
| `idEntity::Hide/Show/IsHidden`, `FindTargets`, `RemoveNullTargets`, `ActivateTargets`, `RunPhysics` (ridotta), `InitDefaultPhysics`, `PostEventMS/Sec`, `CancelEvents( ev )`, `Event_*` di nome, target, hide/show | `TD3Entity` (+ `ID3EntityGame`: tempo, caso, ricerche, eventi e script che le sottoclassi chiedono al gioco; `TD3GameLocal` lo implementa; un mondo che non lo supporta, come il finto dei primi test, lascia `Game` a nil e le entita' non postano eventi) |
| `idPhysics` ridotta, `idPhysics_Static`, `idPhysics_Parametric` (lineare), `idPhysics::SnapTimeToPhysicsFrame` | `ID3Physics` (`Physics.Intf`), `TD3PhysicsStatic`, `TD3PhysicsParametric`, `TD3PhysicsTime` |
| `idTrigger`, `idTrigger_Multi`, `_Timer`, `_Count`, `_Hurt`, `_Fade` | `TD3Trigger`, `TD3TriggerMulti`, `TD3TriggerTimer`, `TD3TriggerCount`, `TD3TriggerHurt`, `TD3TriggerFade` (`Trigger`, `Trigger.Multi`, ...) |
| `idMover_Binary`, `idDoor`, `idMover` (lineare), `idWorldspawn` (solo l'entita') | `TD3MoverBinary`, `TD3Door`, `TD3Mover`, `TD3Worldspawn` |
| le righe `CLASS_DECLARATION` di queste classi | `TD3WorldClasses.Declare` (`WorldClasses`; ogni classe ha un `DeclareEvents` con le sue righe `EVENT`) |
| `idEvent::Post` con argomenti e `CancelEvents( ev )`, `FindFunction`, `idThread::Return*`/`CurrentThreadNum`/`ObjectMoveDone` | `ID3EventQueue`, `ID3ScriptFunctions`, `ID3ScriptThreads` (`Intf`); implementati da `TD3ScriptBridge` (sopra la macchina) |

- **Ordine dei fotogrammi**: `TD3GameLocal.RunFrame` = `RunFrameThink` + `ID3MapSteps.ServiceEvents` (come `idGameLocal::RunFrame`: prima il pensiero, poi `idEvent::ServiceEvents`). **Il tempo del gioco e quello della macchina degli script devono essere uno**: la coda della macchina programma sul tempo dell'`IDoomScriptHost`; chi li collega (la prova, `Tests.D3Host.WorldProof`) mette il tempo dell'host a `Time + Msec` **prima** di `RunFrameThink` perche' gli eventi postati mentre le entita' pensano partano dal tempo giusto.
- **Le entita' non hanno una fisica propria nel gioco senza `ID3EntityGame`**: `RunPhysics` esce. Una sottoclasse con movimento (`TD3MoverBinary`, `TD3Mover`) crea il suo `TD3PhysicsParametric` in `SpawnClass` e lo mette con `SetPhysics`; le sue chiamate a `BecomeActive`/`BecomeInactive` e al tempo passano da un `TD3PhysicsHost` (metodi anonimi), per non legare la fisica a `TD3Entity`.
- **Gli argomenti degli eventi** sono `TDoomScriptEventArg` (un'entita' e' il suo numero, -1 per nessuna); `TD3Entity.EntityArg`/`EntityFromArg` li convertono. Una porta che apre `triggerOpened` posta `activate` con l'`activatedBy` come `idEntityPtr` (nullo se l'entita' e' sparita).
- **Difetti del C++ conservati**: `idMover_Binary::Event_Enable` chiama `Enable( false )` (come `Event_Disable`: un `enable` spegne il mover); `idTrigger_Multi::Spawn` mette `random = wait - 1` ma `idTrigger_Timer::Spawn` `wait - 0.001`; `idTrigger_Timer` ha `random` predefinito 1, quindi **ogni ciclo estrae un numero casuale** (l'ordine delle estrazioni fa parte della parita': `TIdRandom` a seme 0 a ogni `NewMap`); `idDoor::Event_SpawnDoorTrigger` marca `toggle` su tutta la squadra; `idMover::Event_MoveTo` con un'entita' nulla avvisa e poi dereferenzia (qui esce); `GotoPosition1/2` a meta' corsa riparte dal tempo della fisica meno il tratto mancante.
- **Dove il port si ferma** (nessuna riga a meta'; aggiornato all'ondata 14: bind, squadre, angoli e un giocatore ridotto ci sono): `idPush` e `Contacts`, spline, suoni, portali, gui, il giocatore intero (movimento, armi, vista), segnali, `Save`/`Restore`. L'elenco con i motivi e' nei par. 7-9 di `docs\DOOM3_CENSIMENTO.md`.
- **`trigger_once` e `trigger_relay`** non hanno classe: sono entityDef di `idTrigger_Multi` nei dati del gioco; i test usano entityDef sintetiche (`wait -1`; `wait 0` e `noTouch 1`). **Ipotesi non verificabile qui** (nessun `.def` nel repository).
- **Parita'**: quarto harness `Tools\Verifica\255\Build-Harness-World.ps1` + `harness_world.cpp`. Compila con bcc32c i **veri** `Trigger.h`, `Mover.h`, il template `idEntityPtr`, la **coda degli eventi vera** (`idEvent::Alloc/CopyArgs/Schedule/CancelEvents/ServiceEvents` e `idClass::PostEvent*`/`ProcessEvent*`/`ProcessEventArgPtr`) e i corpi veri (tagliati dal sorgente) di `Trigger.cpp` (tutto tranne `Save`/`Restore`, `DrawDebugInfo`, `_EntityName`, `_Touch`), `Mover.cpp` (`idMover_Binary`, `idDoor` e `idMover` lineare), `Physics_Parametric.cpp` (percorso lineare e accessori), `Entity.cpp` (`Hide`, `Show`, target, `InitDefaultPhysics`, `Spawn` e `RunPhysics` ridotte alle istruzioni che il port ha, nell'ordine) e `Game_local.cpp` (`GetTargets`, `RequirementMet`, la tabella). Le classi `idEntity`, `idPhysics*`, `idClipModel` e `idGameLocal` sono dichiarate nell'harness con i membri che i corpi veri usano; render, suono, clip, script, giocatore sono finti che non fanno nulla o scrivono la chiamata (`idThread` scrive `CALL idThread ...`, `RETURN`, `ObjectMoveDone`). Cinque scenari in `Tests\Data\D3World\scenarios` (`triggers_multi`, `triggers_others`, `door`, `door_team`, `mover`; comandi nell'intestazione di `harness_world.cpp`), 1834 righe di golden, rifatti da `TD3WorldScenarioRunner` (`Tests\Source\DelphiDoom.Tests.D3Game.WorldScenario.pas`) sul gioco con finti (`TD3WorldRig`: coda in memoria con le regole di `idEvent`, thread e mondo finti): **zero differenze, nessuna tolleranza, a Win32 e a Win64**; i float sono scritti come bit (`%08X`). **Trappole**: senza `idMath::Init` l'harness da' `idVec3::Length` sbagliato di circa l'1% (la tabella di `idMath::Sqrt`): era l'unica causa delle prime due differenze; `Get-Member` dello script deve cercare la riga di definizione che finisce in `{` perche' il commento sopra la funzione ha lo stesso nome; `PostEvent` di un oggetto che non risponde all'evento e' ignorato (il ponte lo fa guardando la classe della macchina: **la classe radice `idClass` della macchina era vuota e il ponte non le portava `<immediateremove>`**: un trigger che si rimuoveva restava vivo, trovato dalla prova senza dati; ora `BindClasses` porta le righe `EVENT` della radice).
- **Prova senza dati** (`Tests\DelphiDoom.Tests.D3Host`, unit `WorldProof`): `trigger_once` (target `door1`) e due `func_door`, script con `scriptEvent` dichiarati nel testo e un `main` che attiva il trigger, aspetta la porta, apre la seconda e aspetta; il thread riprende da `ObjectMoveDone`.
- **Test**: `Tests\DelphiDoom.Tests.D3Game` 47 (13 + 15 di trigger + 14 di mover/porta/fisica + 5 di parita'), `Tests\DelphiDoom.Tests.D3Host` 45; Win32 e Win64.

### Ondata 13 (2026-11-19, tag `ondata13-255-1`): clip, contatti, `TouchTriggers`

| C++ | Pascal |
|---|---|
| `idClipModel` (`Init`, costruttori, `LoadModel`, `Link`, `Unlink`, `SetPosition`, `Handle`), `clipSector_t`, `clipLink_t` | `TD3ClipModel`, `TD3ClipSector`, `TD3ClipLink` (`ClipModel`; il clip model tiene il suo `TTraceModel`, copia) |
| `idClip` (`Init`, `CreateClipSectors_r`, `ClipModelsTouchingBounds`, `EntitiesTouchingBounds`, `GetTraceClipModels`, `Translation`, `TranslationEntities`, `Rotation`, `Motion`, `Contents`, `TracePoint`, `TraceBounds`, `*Model`) | `TD3Clip` (`Clip`; `ID3ClipEntities` dice al clip numero, nome e proprietario delle entita': lo implementa `TD3GameLocal`) |
| i membri del clip model di `idPhysics_Static` e `idPhysics_Parametric` | `TD3PhysicsClip` (`PhysicsClip`, una sola copia) dentro `TD3PhysicsStatic` e `TD3PhysicsParametric`; i metodi nuovi di `ID3Physics` |
| `idEntity::TouchTriggers`, `InitDefaultPhysics` (clip model da `size`/`mins`/`maxs`, `cylinder`, `cone`), `Damage`, `Pain`, `Killed` | `TD3Entity` (`TouchTriggers`, `TouchTrace`, `TakeDamage`) |
| `idDoor::CalcTriggerBounds`, `Event_SpawnDoorTrigger`, `Event_Touch`, `Use` | `TD3Door` (`Trigger`, `NormalAxisIndex`) |
| conversioni | `TD3ClipConvert` (`TIdVec3`/`TIdMat3` del gioco <-> `TGeoVec3`/`TGeoMat3` della collisione, solo ai confini) |

Licenza: `ClipModel`, `Clip`, `PhysicsClip` e le parti nuove di `Door`, `Entity`, `PhysicsStatic`, `PhysicsParametric`, `Trigger` sono **GPL v3 o successiva con gli Additional Terms** (derivano da `Clip.cpp`, `Entity.cpp`, `Mover.cpp`, `Physics_*.cpp`, `Trigger.cpp`); `ClipConvert` e i test sono GPL v2 o successiva.

- **Il gioco ha o non ha un clip** (`TD3GameServices.Clip`, non posseduto; `Clip.Init` lo chiama chi compone, dopo avere caricato il modello `worldMap` nel manager): senza clip le entita' non hanno clip model, `TouchTriggers` esce e **tutto il resto e' come prima** (i golden del mondo, senza clip, restano uguali). Con un clip: un'entita' con `size` ha un clip model (contenuto `CONTENTS_BODY`); un trigger ha il contenuto `CONTENTS_TRIGGER` (`Spawn`, `Enable`; `Disable` lo azzera e disabilita il clip); un mover ne fa una **copia** (anche se l'entita' non aveva `size`: quella di default del clip, 8 attorno all'origine, come `GetClipModel()` dell'originale) e la rilinka a ogni `Evaluate`.
- **Ordine di distruzione**: i clip model si scollegano dai settori nel loro distruttore, quindi **le entita' (il gioco) vanno liberate prima del clip** (`MapShutdown` prima di `idClip::Shutdown`); `TD3Clip.Shutdown` non scollega nulla.
- **Chi chiama `TouchTriggers`**: nel C++ solo `idPlayer::Think` e `idAI::Think`; nessuno qui (manca il giocatore): le prove lo chiamano a mano.
- **`<touch>` e la traccia**: l'evento porta l'entita' che tocca; la traccia (`trace_t`: `c.id`, `c.contents`, `c.entityNum`, `endpos`, `endAxis`) e' in `TD3Entity.TouchTrace` durante l'evento (la porta guarda `c.id` per distinguere il suo trigger, id 255, dal suo corpo).
- **`trace.c.id` di un colpo mancato**: il C++ lo lascia com'era nella memoria; il harness non lo scrive e il port lo lascia a 0.
- **`idClipModel::LoadModel( name )`**: il C++ dice "non trovato" con il handle 0, che e' anche il mondo; il port lo conserva.
- **`D3_SIG_TRIGGER`** valeva 0 (sbagliato: l'enum di `Entity.h` parte da `SIG_TOUCH` = 0, `SIG_TRIGGER` e' 2): corretto, aggiunto `D3_SIG_TOUCH`; i segnali non sono portati, nessun effetto.
- **Dimensioni assolute con un clip**: quelle del clip model, con l'epsilon di 1 (`CM_BOX_EPSILON`) per lato; `idDoor::Spawn` le usa per la distanza di apertura: con un clip la porta si apre di 2 unita' in piu' che senza (come nel C++ vero, che ha sempre un clip). I golden del mondo non lo vedono.
- **Non portati**: `idPush::ClipPush` (nessun blocco: `isBlocked` resta falso, i mover non spingono), `Contacts` e `GetModelContactFeature` di `idClip`, i clip model dei render model MD5 e MD3 (ASE, LWO e MA si convertono dalla #255), `idTrigger_EntityName`/`_Touch`/`_Flashlight`, `Event_SpawnSoundTrigger`, `GetLocalTriggerPosition` (la porta legata a un padre), le chiavi `clipmodel` e `model`, il bind e le squadre, il giocatore, gli angoli.
- **Parita'**: quinto harness bcc32c `Tools\Verifica\255\Build-Harness-Clip.ps1` (+ `harness_clip.cpp`; costruisce da solo la idlib e `neo\cm` con la ricetta di `Tools\Verifica\108` in `%TEMP%\dd255clip`, il C++ non entra nel repository): il `Clip.h` e il `Clip.cpp` veri senza `Save`/`Restore`/disegno, i corpi veri di `idEntity::TouchTriggers` e di `idPhysics_Static`, il mondo `Tests\Data\Collision\Doom3\room.map` (copiata: il codice vero scrive il `.cm`). Comandi nell'intestazione del harness; scenari `clip_translation`, `clip_rotation`, `clip_touch` in `Tests\Data\D3Clip`, 265 righe. `TD3ClipScenarioRunner` (`Tests\Source\DelphiDoom.Tests.D3Game.ClipScenario.pas`) li rifa sul gioco vero (`TD3WorldRig` con `TD3ClipWorld`: manager con `room.cm`) e `TTestD3GameClipParity` confronta: **righe `TRACE` con tolleranza di 4 ULP sui float** (frazione e punto di contatto: la libreria di collisione ha gia' questa dichiarazione nel suo `CLAUDE.md`), **tutto il resto bit per bit**, a Win32 e a Win64. **Trappole**: gli angoli a tre assi (10 20 30) danno una matrice che differisce di un bit dall'x87 (`TIdRotationConversions.AnglesToMat`), e un vettore di rotazione non assiale (0.707 0.707 0) un bit nella matrice di rotazione: gli scenari non li usano; un raggio che passa per lo spigolo di un box ruotato di 45 gradi da' normali di segno diverso per un ULP (scenario rifatto con il raggio spostato); `std::string`/`<map>` non si includono dopo la idlib con bcc32c (conflitto con `idStr`): il driver usa solo C; il `Build-Harness.ps1` del 108 cancella la cartella di lavoro a ogni giro (la compilazione intera dura circa 3 minuti: `-NoBuild` riesegue solo gli scenari).
- **Test**: `Tests\DelphiDoom.Tests.D3Game` 61 (13 + 15 trigger + 14 mover + 5 parita' del mondo + 3 parita' del clip + 11 di entita' sul clip: porta e trigger, trigger multi, disabilitato, danno, entita' senza dimensioni, il clip model che segue la porta), `Tests\DelphiDoom.Tests.D3Host` 45, Win32 e Win64.

### Ondata 14 (2026-11-19, tag `ondata14-255-1`..`-3`): rotazione, bind e squadre fisiche, `idTrigger_EntityName`, giocatore ridotto

| C++ | Pascal |
|---|---|
| `idPhysics_Parametric` con gli angoli (`angularExtrapolation`, `angularInterpolation`, `localAngles`, `angles`, `Normalize360`, `axis = localAngles.ToMat3()`), `SetMaster`, `SetPusher`, `TestIfAtRest`/`UpdateTime`/`GetAngularEndTime` con gli angoli | `TD3PhysicsParametric` (`SetAngularExtrapolation`, `SetAngularInterpolation`, `GetLocalAngles`, `GetAngles`, `SetMaster`, `SetPusher`, `IsParametric`); `idExtrapolate<idAngles>` e `idInterpolateAccelDecelLinear<idAngles>` di MathCore con `TIdCurveAnglesArithmetic` (`DelphiDoom.MathCore.Float.Curve.Arithmetic.Angles`, nuova) |
| `idPhysics_Static` con `localOrigin`, `localAxis`, `hasMaster`, `Evaluate`, `SetMaster` | `TD3PhysicsStatic` |
| `idMover::BeginRotation`, `Event_UpdateRotation`, `Event_StopRotating`, `Event_Rotate`, `Event_RotateOnce`, `Event_RotateTo`, `Event_RotateUpTo/DownTo`, `Event_IsRotating`, `DoneRotating`, `VectorForDir` con gli angoli locali, `MoveToPos`/`Event_MoveTo` in coordinate locali | `TD3Mover` (`BeginRotation`, `Rot`, `DestAngles`, `RotateThread`) |
| `idEntity::Bind`, `BindToBody`, `BindToJoint` (avviso: nessuno scheletro), `InitBind`, `FinishBind`, `Unbind`, `RemoveBinds`, `IsBoundTo`, `GetMasterPosition`, `GetLocalCoordinates/Vector`, `GetWorldCoordinates/Vector`, `JoinTeam`, `QuitTeam`, `Event_Bind/BindPosition/Unbind/RemoveBinds/SpawnBind` (la chiave `bind`), `PreBind`/`PostBind` di `idMover_Binary` | `TD3Entity` |
| `idEntity::RunPhysics` intera (squadra, `solidForTeam`, eventi `<reachedpos>` e `<reachedang>`), `BecomeActive`/`BecomeInactive` con le regole della squadra, `SetPhysics`, `SetOrigin`, `SetAxis`, `SetAngles`, `UpdateModelTransform`, `UpdateFromPhysics`, destruttore con `RemoveBinds`/`Unbind`/`QuitTeam`; `Spawn` con `rotation`/`angle`, `solidForTeam`, `SetOrigin`/`SetAxis`, `bind` | `TD3Entity` |
| `idGameLocal::SortActiveEntityList`, `world`, `GetLocalPlayer`, `SpawnPlayer` | `TD3GameLocal` (`SortActiveEntityList`, `GetWorldEntity`, `SpawnPlayer`, `GetLocalPlayer`); `idWorldspawn::Spawn` mette `world` (`TD3Worldspawn.SpawnClass`) |
| `idTrigger_EntityName` | `TD3TriggerEntityName` (`Trigger.EntityName`) |
| `idPlayer` (solo lo stato), `idGameLocal::RequirementMet` vera, `idTrigger_Multi::CheckFacing` e le regole `touchClient`/`spectating` di `Event_Touch` | `TD3Player` (`Player`), `TD3Entity.RequirementMet`/`IsPlayer`/`FindInventoryItem`, `TD3TriggerMulti` |

Licenza: le unit nuove e le parti nuove delle vecchie derivano da `Entity.cpp`, `Game_local.cpp`, `Mover.cpp`, `Trigger.cpp`, `Player.cpp`, `Physics_*.cpp`, `Extrapolate.h`, `Angles.cpp`, `Matrix.cpp` e sono **GPL v3 o successiva con gli Additional Terms** (stessa intestazione delle altre).

- **Il harness del mondo (il quarto) cresce** (`Tools\Verifica\255\Build-Harness-World.ps1` + `harness_world.cpp`, stesse regole: i corpi veri tagliati dal sorgente a ogni costruzione). Ora compila **interi**: `idEntity::RunPhysics`, `BecomeActive`/`BecomeInactive` con le squadre, `Bind`, `Unbind`, `RemoveBinds`, `JoinTeam`, `QuitTeam`, `InitBind`, `FinishBind`, `GetMasterPosition`, `SetPhysics`, `SetOrigin`, `SetAxis`, `Event_SpawnBind`, `idGameLocal::SortActiveEntityList` (chiamata prima del ciclo di think), `idPhysics_Static` (tutti i corpi) e `idPhysics_Parametric` (con `SetMaster`), la rotazione di `idMover`, `PreBind`/`PostBind` di `idMover_Binary` e `idDoor`, `idTrigger_EntityName` e `idEntity::Spawn` con `rotation`/`angle`, `solidForTeam` e `bind`. I cinque golden di prima **non cambiano** (zero differenze: stessi 1834 righe) con il codice vero al posto di quello ridotto. Scenari nuovi in `Tests\Data\D3World`: `mover_rotate` (1012 righe), `bind` (554), `trigger_entityname` (372), `trigger_player` (359); `TTestD3GameWorldParity` 9 casi, **zero differenze a Win32 e a Win64**, nessuna tolleranza. Comandi nuovi: `bind`, `unbind`, `removebinds`, `bindstate`, `rot`, `rotq`, `setorigin`, `setangles`, `world`, `give`, `spectate`, `viewangles`, `items`.
- **`idMath::SinCos` nel harness**: l'`_asm` di `fsincos` non gira sotto bcc32c (crash) e la copia di idlib ripiega su `sinf`/`cosf`, che differiscono di 1-2 ULP da `fsincos`; lo script del mondo lo riscrive a `(float)sinl()`/`cosl()` (quello che fanno `fsincos` e `fstp`) e ricompila `Angles.cpp` e `Rotation.cpp`. Con questo `idAngles::ToMat3` esce **bit per bit** uguale anche a tre assi (la nota dell'ondata 13 dava la colpa alla libreria di MathCore: non era lei, era il harness).
- **`idMat3::ToAngles` (MathCore) era sbagliato di un bit**: `asin( float )` e `atan2( float, float )` sono gli overload `float` della libreria matematica del C++ e il loro risultato e' arrotondato a `float` prima di moltiplicare per `RAD2DEG`; `TIdRotationConversions.MatToAngles` li teneva in `Double`. Corretto (MathCore 408 test e Decl 588 verdi a Win32; MathCore anche a Win64). Cio' che resta: l'`atan2f` del C a volte differisce di un bit dall'x87 (`SetAxis` con tre angoli qualsiasi): gli scenari usano `rotq` (ten-millesimi) per i valori che passano da `ToAngles`, e `ROT` scrive solo `anglesSame` per gli angoli del mondo.
- **`idDoor::Spawn` azzera gli angoli** quando non c'e' `movedir` (`SetAngles( ang_zero )`: l'`angle` della porta e' una direzione, non un'orientazione): lo trovo' il harness; mancava nel port.
- **`idMover_Binary::Spawn`**: `SetPusher` se non c'e' `nopush` (non `!hModel || !nopush` come `idMover`), `JoinTeam` della squadra fisica oltre a quella di attivazione; entrambi i mover mettono gli angoli dall'asse (`SetAngularExtrapolation( NONE, GetAxis().ToAngles() )`).
- **La chiave `angle`/`rotation` ora dà l'asse** (`ParseSpawnArgsToRenderEntity`); `trigger` e statici hanno asse identita' se non sono dati. `idEntity::UpdateVisuals` e' ridotto a `UpdateModelTransform` (il flag `TH_UPDATEVISUALS` che `UpdateModel` mette e `Present` toglie non e' portato: farebbe solo passare ogni entita' dalla lista attiva per un fotogramma).
- **Bug di vita trovato dal Win64**: `TD3Clip` teneva un'interfaccia verso il gioco gia' distrutto (`ID3ClipEntities`) e la rilasciava al suo `Destroy` (`Tests.D3Game` dava un AV intermittente a Win64 appena la memoria veniva riusata in modo diverso); `TD3GameLocal.Destroy` ora la azzera. Un metodo anonimo dentro un metodo di classe che cattura `Self` implicito e che riempie un record di ritorno e' fragile a Win64: `CreatePhysicsHost`/`CreateMasterPositionFunc` catturano una variabile locale (`LSelf`).
- **Giocatore (`TD3Player`, nessun oracolo C++)**: `idPlayer` non si compila isolato; sono portati solo lo stato che il resto della libreria chiede (`spectating`, `viewAngles`, inventario di nomi, `fl.takedamage`) e un `Think` ridotto (fisica poi `TouchTriggers` se non e' spettatore ed e' vivo). `SpawnPlayer` (`player%d`, `player_doommarine`, primo `info_player_start`, +4 +`CM_BOX_EPSILON` in alto, angoli dell'asse del punto, `activateTargets` del punto) e' provata solo da test a mano (`Tests.D3Game.Player`, 7); le regole di giocatore dei trigger (`touchClient`, `spectating`, `requires`/`removeItem`, `facing`/`angleLimit`) hanno la **parita'** (`trigger_player`: il harness ha un `idPlayer` con inventario e angoli, il resto e' il codice vero). Niente salute con corazza, armi, vista, HUD.
- **Non fatto, con il motivo**: **`idPush::ClipPush`** (un mover che spinge e viene bloccato: `Push.cpp` intero e `idClip::Contacts`; `GetBlockingEntity` della fisica e' sempre nullo e il ramo "bloccato" di `RunPhysics` non e' portato; serve un harness col clip e il mondo di `Tools\Verifica\108`, non c'e' tempo in un'ondata); **`idTrigger_Touch`** e `_Flashlight` (chiedono `EntitiesTouchingBounds` del clip nel harness del mondo, che ha un clip finto); la posizione del trigger di una porta legata (`idDoor::GetLocalTriggerPosition`, `Think` che rilinka i trigger) e le porte compagne; `BindToJoint` con scheletro; `Save`/`Restore`; suoni (nessun oracolo); segnali.
- **Test**: `Tests.D3Game` **72** (61 di prima, 4 casi nuovi di parita' del mondo e 7 del giocatore) e `Tests.D3Host` 45, MathCore 408, Win32 e Win64 verdi.

### Ondata 15 (2026-12-10): `idWorldspawn`, lo script del livello e il suo `main`

| C++ | Pascal |
|---|---|
| `idWorldspawn::Spawn`, `Event_Remove` e le righe `EVENT` di `WorldSpawn.cpp` | `TD3Worldspawn` (`SpawnClass`, `DeclareEvents`) |
| `fileSystem->ReadFile` e `gameLocal.program.CompileFile` | `ID3LevelScripts` (`Intf`), adattatore `TD3LevelScripts` (`LevelScripts`, sopra `IIdLibFileSystem` e `TDoomScriptProgram`) |
| `g_gravity`, `pm_stamina` | `ID3WorldCVars` (`Intf`); nessun adattatore sopra i cvar veri |
| `gameLocal.mapFileName`, `GetMapName` | `TD3GameLocal.MapName` (lo mette chi carica la mappa, **prima** di `MapPopulate`), `ID3EntityGame.GetMapName` |

Licenza: `Worldspawn` deriva da `WorldSpawn.cpp` (GPL v3 o successiva con gli Additional Terms); `LevelScripts` e i test sono GPL v2 o successiva.

- **`main` non gira dentro `MapPopulate` al tempo 0**: `idThread::DelayedStart` aggiunge 1 ms se `gameLocal.time <= 0`, quindi il thread parte nel primo fotogramma, **dopo** i `<findTargets>` dell'avvio (le prove di `D3Host` controllano che dopo `Map` non sia stato ancora stampato nulla).
- `TD3GameServices.LevelScripts` e `WorldCVars` possono essere nil: il mondo non compila e non scrive niente. Le chiavi `call...` passano da `ID3SpawnFunctions` (come `spawnfunc`) anche senza file dello script; una funzione che manca e' un errore.
- **Non portati**: `Save`/`Restore`. Il distruttore di `idWorldspawn` (toglie `gameLocal.world`) lo fa gia' quello di `TD3Entity`.
- **Parita': nessuna.** I test (`Tests.D3Game.Worldspawn`, 8) seguono a mano il sorgente; il harness del mondo non e' stato esteso.
- `TD3LevelScripts` controlla il file con il file system ricevuto e `CompileFile` lo rilegge con quello del programma: il composition root deve dare **la stessa istanza**. Un errore di compilazione dello script esce da `Spawn` come `EDoomScriptError` (nel C++ `CompileText` lo fa diventare `gameLocal.Error`): lo dovra' mappare la sessione.
- Le unit toccate includono `DelphiDoom.D3Game.inc` (regola S03; per ora senza direttive).

### Ondata 16: caricare, far girare e chiudere una mappa

| C++ | Pascal |
|---|---|
| `idGameLocal::InitFromNewMap`/`LoadMap`, `RunFrame`, l'ordine di `MapShutdown` | `TD3MapRunner` (`MapRunner`; `ID3MapLoader` e `ID3GameRunner` di `D3Host`) |
| `idGameLocal::MapClear( true )` | `TD3GameLocal.MapClear` |
| `idCollisionModelManagerLocal::LoadMap`/`BuildModels`, `FreeMap` | `ID3MapCollision`, `TD3MapCollision` (`MapCollision`) |
| `idGameLocal::InitScriptForMap`, `idProgram::Restart` | `ID3MapScript`, `TD3MapScript` (`MapScript`) |
| `gameLocal.time` letto dalla macchina degli script | `ID3ScriptClock` (le tre interfacce in `MapCollision.Intf`, `MapScript.Intf`, `ScriptClock.Intf`): il runner scrive il tempo, l'host della macchina lo risponde |

- **Durata degli oggetti**: file system, macchina (gia' avviata con `ScriptProgram.Startup`, altrimenti `Restart` cancella anche i tipi di base), eventi, ponte, sistema delle classi, clip e `TD3GameLocal` si costruiscono **una volta** (composition root) e servono una mappa dopo l'altra; per mappa ci sono solo la `TMapFile`, i modelli di collisione, la tabella e lo script del livello. Il runner non possiede il gioco: si chiama `UnloadMap` (la sessione lo fa con `Stop`) e si libera il runner prima del gioco.
- **Ordine di caricamento**: `Parse` della mappa, `MapName := mappa.Name` (senza estensione), collisione, `NewMap`, tempo 0 all'orologio, `Clip.Init` (serve `worldMap`: un worldspawn senza brush e' un errore), `InitForMap`, `MapPopulate`. Un errore (mappa mancante, script che non compila, entita') pulisce tutto e passa al chiamante: `TD3Session.Map` torna `ssIdle` e non chiamerebbe `UnloadMap`.
- **Ordine di chiusura**: `MapClear` (le entita' escono dai settori e dalla coda), `Restart` del programma, `Clip.Shutdown`, `FreeMap`, la `TMapFile`.
- **Non portati**: scrittura del `.cm`, riuso della mappa e della collisione quando il nome e' lo stesso (si rilegge sempre), `RemovePrimitiveData`, `SpawnPlayer` (lo chiama la sessione), PVS, AAS, animazioni (il thread `frameCommands` esiste ma nessuno lo usa), `LocalMapRestart`, salvataggi, le stampe "Game Map Init/Shutdown".
- **Test** (in `Tests\DelphiDoom.Tests.D3Host`, che collega gia' `D3Game`): `Tests.D3Game.MapRunner` (8) e `Tests.D3Game.MapCollision` (4) su `TD3MapRig`, dati sintetici (il `.cm` e' `Tests\Data\Collision\Doom3\room.cm` col CRC riscritto). Nessuna parita' col C++.

### Ondata 17: gli adattatori di produzione che mancavano al composition root

| C++ | Pascal |
|---|---|
| `declManager->FindMaterial` nella collisione (contenuti, due facce, `_tracemodel`) | `TD3MaterialCatalog` (`MaterialCatalog`; `ICollisionMaterialCatalog` sopra `IDeclFinder`) |
| `g_skill`, `g_cinematic`, `g_gravity`, `pm_stamina`, `developer`, `g_debugScript`, `g_disasm` | `TD3GameCVars` (`CVars`; `ID3GameSettings`, `ID3WorldCVars`, `ID3ScriptCVars`, `ID3SkillCVar` sopra `ICVarSystem` del profilo id Tech 4) |
| `idGameLocal::SetSkill` | `TD3SkillMapSteps` (`MapSteps.Skill`; decora il `ID3MapSteps` del ponte) |
| cio' che gli script chiedono a `gameLocal` (tempo, `msec`, `random`, `DPrintf`, percorsi) | `TD3ScriptHost` (`ScriptHost`; `IDoomScriptHost` e `ID3ScriptClock`) |
| `gameLocal.FindEntity`, `SpawnEntityDef`, `spawnArgs.Copy` degli eventi di `sys` | `TD3ScriptWorld` (`ScriptWorld`; `IDoomScriptWorld`) |
| `game->SpawnPlayer` di `ExecuteMapChange` | `TD3PlayerMapLoader` (`PlayerMapLoader`; decora un `ID3MapLoader`) |

Licenza: le unit derivano da `SysCvar.cpp`, `Common.cpp`, `CollisionModel_load.cpp`, `Game_local.cpp`, `Script_Thread.cpp` e `Session.cpp` (GPL v3 o successiva con gli Additional Terms); le due interfacce dei cvar (`ScriptCVars.Intf`, `SkillCVar.Intf`) e i test sono GPL v2 o successiva.

- **Tempo**: `TD3ScriptHost.GetTime` e' l'ultimo valore di `SetTime`, non `TD3GameLocal.Time` (il runner mette il tempo del fotogramma prima che le entita' pensino).
- **Un solo generatore**: `sys.random` estrae da `gameLocal.random` (`TD3GameLocal.RandomFloat`, aggiunto), lo stesso dei trigger.
- **Collegamento tardivo**: la macchina nasce prima del gioco; `ScriptHost.Attach` e `ScriptWorld.Attach` danno il gioco (non posseduto; `nil` per staccare).
- **Ordine per chi compone**: registrare la cartella dei materiali, poi `TD3MaterialCatalog`, poi il manager della collisione (chiede `_tracemodel` nel costruttore); liberare il manager prima del catalogo, il gioco (con `TD3SkillMapSteps`, che tiene il ponte non contato) prima del ponte, e `TD3GameCVars` prima di `TIdTech4Console.Shutdown` (tiene i puntatori alle variabili).
- **Il materiale e' una copia** letta alla prima richiesta: un reload delle dichiarazioni non si vede.
- **Non portati**: i segnali (`onSignal` da' un avviso), i 10 fotogrammi di assestamento dopo `SpawnPlayer`, `r_skipSpecular`.
- **Test**: `Tests.D3Game` (`CVars` 5, `MaterialCatalog` 5, `ScriptHost` 7, `ScriptWorld` 4), `Tests.D3Host` (`D3Game.PlayerMapLoader` 2); dati sintetici, nessuna parita' col C++. `TD3MapRig.AddMap` puo' aggiungere un `info_player_start`.

### Ondata 18: il composition root del gioco

`TD3GameComposition` (`Composition`, GPL v3) e' il solo posto della libreria che conosce le classi concrete: riceve file (`IIdLibFileSystem`), log, `IDeclManager` e `ICVarSystem` e costruisce una volta macchina, clip, classi, gioco e `TD3MapRunner` con gli adattatori di produzione; espone `Loader` (con il giocatore) e `Runner`.

- Registra lui le cartelle di `idGameLocal::Init` (`def`, `fx`, `particles`, `af`, `newpdas`); il manager ricevuto ha gia' i tipi standard e le cartelle di materiali, skin e suoni.
- Dichiara `idPlayerStart` come entita' senza niente di proprio (non e' in `TD3WorldClasses`, per non cambiare la numerazione dei tipi dei golden).
- Si libera **prima** del sistema dei cvar (il distruttore scarica la mappa); il manager delle dichiarazioni e' tenuto per conteggio dei riferimenti dagli adattatori del gioco.
- Il motore e il programma stanno in `IdTech4\Doom3`.
- Test: `Tests.D3Game.Composition` (7, nel progetto `Tests.D3Host`); nessuna parita' col C++.

### Ondata 19: tutti gli eventi del gioco per il compilatore degli script

- `TD3EventCatalog` (`EventCatalog`, GPL v3): nome, formato e tipo di ritorno dei 473 `idEventDef` distinti dei `.cpp` di `neo\game` (non `d3xp`), ricavati dal sorgente; `Define` li mette nel registro della macchina (quelli gia' presenti sono condivisi, una differenza di formato e' un errore). **Nessun gestore**: su un'entita' che non risponde l'interprete da' il valore neutro del tipo, con un avviso solo in modo developer (come l'originale).
- `TD3SysWorldEvents` (`SysWorldEvents`, GPL v3): gli eventi di `sys` che nessuno implementa (cvar, argomenti persistenti, camera, trace, dissolvenze, musica, danno ad area, disegno di debug, multiplayer) hanno un gestore che avvisa **la prima volta** per evento (con file e riga dello script) e restituisce il valore neutro; senza gestore il compilatore rifiuterebbe la chiamata. Un gestore gia' presente resta; quello aggiunto dopo con `AddEvent` lo sostituisce.
- Li chiama `TD3GameComposition.BuildGame` dopo `TD3EntityEvents` e prima di `TD3ClassSystem.Init` (le tabelle degli eventi hanno la dimensione del registro).
- La libreria `DoomScript` non cambia (i suoi golden restano).
- Test (progetto `Tests.D3Host`): `D3Game.EventCatalog`, `D3Game.SysWorldEvents` e uno in `D3Game.Composition`.

### Ondata 20: i clip model nominati dalle chiavi `clipmodel` e `model`

- `idEntity::InitDefaultPhysics` ha ora l'ordine del C++: `clipmodel` (fuori dal test di `noclipmodel`), poi `mins`/`maxs`/`size`, poi `model`; `idClipModel::CheckModel` e' `TD3ClipModel.CheckModel` (handle 0 = mondo o non trovato). Il C++ guarda solo `model` (`CollisionModelForMapEntity` nomina il modello inline con `model`, o con `name` se manca): un'entita' di brush con il solo `name` non ha clip model ne' li' ne' qui. **Atteso, non verificabile senza dati**: nelle mappe vere le entita' fatte di brush (porte, mover, trigger) hanno `model`.
- **Porte con modello a mesh**: un `func_door` il cui `model` e' un `.lwo`/`.ase` ha ancora il clip model di default (8 attorno all'origine) nella fisica del mover, e si apre di una distanza sbagliata.
- **`idCollisionModelManagerLocal::LoadModel`** (#255): modello gia' caricato, poi il `.cm` col nome del modello, poi la conversione del file ASE, LWO o MA (`TD3RenderModelCollision`: `Framework\Formati\Models` legge e rifinisce, `BuildFromRenderModel` costruisce; `TD3StaticMaterialInfo`, `TD3ModelPaths` = `OSPathToRelativePath` senza le cartelle dei mod). Vale per ogni entita' con un modello, come `idClipModel::CheckModel`: anche i `func_static` con modello visivo ora sono solidi. File mancante o rotto: avviso e nessun modello (handle 0). Un progetto che usa queste unit vuole `Framework\Formati\Models` e `Framework\Base\Bytes` nel percorso.
- Un clip model per nome non ha un trace model: come nel C++, `TouchTriggers` di un'entita' fatta di brush solleva l'errore `TraceModelForClipModel` (lo chiamano solo giocatore e IA).
- **Test**: `Tests.D3Game.ClipModelKeys` (8, nel progetto `Tests.D3Host`, su `TD3MapRig` con brush sintetici); nessuna parita' col C++.

### Ondata 21: `idStaticEntity` (`func_static`)

| C++ | Pascal |
|---|---|
| `idStaticEntity` (`Spawn`, `Think`, `Fade`, `Hide`, `Show`, `Event_Activate`), `idEntity::GetColor/SetColor`, i `shaderParms` di `ParseSpawnArgsToRenderEntity` | `TD3StaticEntity` (`StaticEntity`) |
| `gameLocal.random.RandomInt` | `ID3EntityGame.RandomInt` (nuovo) |

Licenza: `StaticEntity` deriva da `Misc.cpp` ed `Entity.cpp` (GPL v3 o successiva con gli Additional Terms).

- La classe **non e' in `TD3WorldClasses`** (come `idPlayerStart`, per non cambiare la numerazione dei tipi dei golden): la dichiarano `TD3GameComposition` e il rig delle mappe con `TD3StaticEntity.Declare`, prima di `TD3ClassSystem.Init`.
- Un `model` con `.prt` **estrae un numero casuale** (`RandomInt( 32767 )`): fa parte della sequenza del gioco.
- Come per `UpdateVisuals`, il `BecomeActive( TH_UPDATEVISUALS )` di `Event_Activate` non e' portato: senza `Present` l'entita' non lascerebbe mai la lista attiva.
- Il colore e gli altri parametri di shader sono di `idEntity` (ondata 22; `idLight` ne ha una seconda copia, ondata 24); nessun renderer li legge ancora.
- **Non portati**: `Save`/`Restore`, snapshot, `ShowEditingDialog`, la gui di `Think`, `idFuncEmitter` e le altre sottoclassi di `idStaticEntity`.
- Che nei `.def` veri `func_static` abbia `spawnclass idStaticEntity` non e' verificabile senza dati. `Fade` non ha ancora chiamanti (nel C++ lo chiama `idTarget_SetInfluence`, non portato).
- Un `func_static` con modello a mesh (`.lwo`/`.ase`) resta senza clip model (limite dell'ondata 20): su di lui `solid` non ha effetto, solo quelli fatti di brush diventano solidi.
- **Test**: `Tests.D3Game.StaticEntity` (11, nel progetto `Tests.D3Host`), compilati e non eseguiti; nessuna parita' col C++.

### Ondata 22: colore e parametri di shader di `idEntity`, le classi `idTarget_*`

| C++ | Pascal |
|---|---|
| `renderEntity.shaderParms` (letti da `ParseSpawnArgsToRenderEntity`), `idEntity::SetShaderParm`, `SetColor`, `GetColor` | `TD3Entity` (`SetShaderParm`, `GetShaderParm`, `SetColor`, `GetColor`); costanti `D3_SHADERPARM_*` in `Types` |
| `getShaderParm`, `setShaderParm`, `setShaderParms`, `setColor`, `getColor` | `TD3Entity.DeclareEvents`; `ID3ScriptThreads.ReturnVector` (nuovo) |
| `idTarget` e `_Remove`, `_Show`, `_Damage`, `_SetShaderParm`, `_SetShaderTime`, `_FadeEntity` | `TD3Target*` (`Target`, `Target.*`), dichiarate da `TD3TargetClasses.Declare` (`Target.Classes`) |

Licenza: le unit `Target*` derivano da `Target.cpp` e hanno l'intestazione GPL v3 o successiva con gli Additional Terms (anche `Target.Classes`); i test sono GPL v2 o successiva.

- Come per `idStaticEntity`, i target **non sono in `TD3WorldClasses`**: li dichiarano `TD3GameComposition` e il rig delle mappe, prima di `TD3ClassSystem.Init`.
- Un indice fuori intervallo e' un avviso in `setShaderParm` e un errore in `getShaderParm` (come nel C++).
- `idTarget_SetShaderParm` con `toggle` scrive il valore invertito nei propri `spawnArgs`; il colore cambia solo se c'e' la chiave `_color`.
- **Non portati**: `UpdateVisuals` (nessun renderer), il `SHADERPARM_MODE` che porte e mover scrivono su se stessi e sui `buddy`; `idTarget_WaitForButton` (`usercmd`), `_Give` e `_GiveEmail` (item, PDA), `_SetModel` (renderer), `_SetInfluence`, `_SetGlobalShaderTime` (`_EndLevel` e `_SessionCommand`: ondata 23; `_LightFadeIn/Out` e la luce di `_SetShaderTime`: ondata 24).
- Che nei `.def` veri `target_*` abbia quelle `spawnclass` non e' verificabile senza dati.
- **Test** (progetto `Tests.D3Host`): `D3Game.ShaderParms` (6), `D3Game.Targets` (9), compilati e non eseguiti; nessuna parita' col C++.

### Ondata 23: `idTarget_SessionCommand`, `idTarget_EndLevel` e il comando alla sessione

| C++ | Pascal |
|---|---|
| `idTarget_SessionCommand`, `idTarget_EndLevel` | `TD3TargetSessionCommand`, `TD3TargetEndLevel` (`Target.SessionCommand`, `Target.EndLevel`; dichiarate da `TD3TargetClasses.Declare`) |
| `gameLocal.sessionCommand` | `TD3GameLocal.SessionCommand`, `ID3EntityGame.SetSessionCommand`; azzerato da `NewMap` |
| `gameReturn_t.sessionCommand` | `ID3SessionCommandSource` (`D3Host.Session.Intf`), implementata da `TD3MapRunner` (e inoltrata da `TD3EngineLinks`) |
| il blocco di `idSessionLocal::RunGameTic` che lo legge | `TD3SessionCommand.Parse` (`D3Host.SessionCommand`, GPL v3), eseguito da `TD3Session.Frame` dopo il fotogramma |
| `cvarSystem->SetCVarBool( "g_nightmare", true )` | `ID3NightmareCVar` (`NightmareCVar.Intf`), implementata da `TD3GameCVars` (`g_nightmare`, con il flag di archivio) |

- Il comando **resta** finche' non si carica un'altra mappa (come nel C++): la sessione lo legge a ogni fotogramma; `map`/`devmap` caricano la mappa (che lo azzera), `died`/`disconnect` fermano, gli altri non fanno nulla.
- Ramo **non demo** di `EndLevel` (`endOfGame` da' `disconnect`, non `endofDemo`); `nextMap` assente stampa il testo dell'originale (che nomina `idTarget_SessionCommand`).
- **Non portati**: lo stato persistente del giocatore tra le mappe, la chiave `devmap` del serverinfo, il menu di riavvio dopo `died`, `stoprecording`, il comando `endOfDemo`; `idPlayer` che chiede `died`.
- Una `map` verso un file che non c'e' esce da `Frame` come errore del gioco (`ED3GameException`, che il ciclo di vita non intercetta): il programma termina con codice 1 (test di `Doom3.Application`).
- **Test** (progetto `Tests.D3Host`): `D3Game.SessionCommands` (7 piu' 6 casi di lettura del comando), due in `Doom3.Application`; compilati e non eseguiti; nessuna parita' col C++.

### Ondata 24: `idLight`, la sola logica, e `idTarget_LightFadeIn/Out`

| C++ | Pascal |
|---|---|
| `idLight` (`Spawn`, `SetLightLevel`, `GetColor`/`SetColor`, `SetShader`, `SetLightParm(s)`, `SetRadius(XYZ)`, `On`, `Off`, `Fade`, `FadeIn/Out`, `Killed`, `BecomeBroken`, `Think`, eventi) | `TD3Light` (`Light`; `On`/`Off` sono `SwitchOn`/`SwitchOff`) |
| `idGameEdit::ParseSpawnArgsToRenderLight`, `renderLight_t` | `TD3RenderLight.Parse` (`RenderLight`) |
| `idTarget_LightFadeIn`, `_LightFadeOut`, il parametro di luce di `idTarget_SetShaderTime` | `Target.LightFadeIn`, `Target.LightFadeOut`, `Target.SetShaderTime` |

- La luce ha **due insiemi di parametri**: quelli di `renderLight` (letti da `GetColor`) e quelli dell'entita'. `SetColor`/`GetColor` di `TD3Entity` sono ora virtuali (come nel C++); `setShaderParms` degli script scrive i parametri senza passare da `SetColor` (come `Event_SetShaderParms`).
- Gli eventi della luce sono definiti da `TD3Light.Declare` nel registro (non in `TD3EntityEvents`, per non cambiare la numerazione degli eventi dei rig di parita'); la luce non e' in `TD3WorldClasses`.
- **Non portati**: render e suono (`Present`, `lightDef`, `soundWasPlaying`, `<postspawn>` che condivide l'emettitore), `TH_UPDATEVISUALS`, la rotazione della luce (`light_rotation`, `rotation`, `angle`) e l'origine relativa alla fisica, il modello rotto di una luce con `health` (serve `renderModelManager`: restano `takedamage`, il contenuto solido, i bersagli, `mtr_broken`; `broken` e' ignorata), il materiale (solo il nome), `def_damage` del server, `Save`/`Restore`. `Killed` non riceve l'attaccante: i bersagli di una luce rotta dal danno sono attivati da nessuno.
- Che nei `.def` veri `light` abbia `spawnclass idLight` non e' verificabile senza dati.
- **Test**: `Tests.D3Game.Light` (10, nel progetto `Tests.D3Host`), compilati e non eseguiti; nessuna parita' col C++.

### Ondata 25: `idPlat` (`func_plat`)

| C++ | Pascal |
|---|---|
| `idPlat` (`Spawn`, `Think`, `PostBind`, `GetLocalTriggerPosition`, `SpawnPlatTrigger`, `Event_Touch`, `Event_TeamBlocked`, `Event_PartBlocked`) | `TD3Plat` (`Plat`) |

Licenza: `Plat` deriva da `Mover.cpp` (GPL v3 o successiva con gli Additional Terms).

- La classe **non e' in `TD3WorldClasses`** (numerazione dei tipi dei golden): la dichiarano `TD3GameComposition` e il rig delle mappe con `TD3Plat.Declare`. `<teamblocked>` e `<partblocked>` sono definiti li', non in `TD3EntityEvents`; senza `idPush` non li posta nessuno.
- L'altezza di default e i limiti del trigger vengono dai limiti **del clip model** (senza l'epsilon delle dimensioni assolute, al contrario di `idDoor`).
- Nel C++ e nel port: `damage` e' passato come scala della def `damage_moverCrush` (che `idEntity::Damage` ignora); il `Think` rilinka il trigger con id 0 (non 255) se la piattaforma e' legata a un padre (il confronto di `Event_Touch` segue l'id del clip model).
- Che nei `.def` veri `func_plat` abbia `spawnclass idPlat` non e' verificabile senza dati.
- **Non portati**: `Save`/`Restore`, suoni.
- **Test**: `Tests.D3Game.Plat` (11, nel progetto `Tests.D3Host`); nessuna parita' col C++.

### Ondata 26: i mover periodici (`idRotater`, `idBobber`, `idPendulum`, `idRiser`)

| C++ | Pascal |
|---|---|
| `idMover_Periodic` | `TD3MoverPeriodic` (`Mover.Periodic`) |
| `idRotater`, `idBobber`, `idPendulum`, `idRiser` | `TD3Rotater`, `TD3Bobber`, `TD3Pendulum`, `TD3Riser` (`Mover.*`), dichiarate da `TD3MoverPeriodicClasses.Declare` (`Mover.Periodic.Classes`) |
| `g_gravity.GetFloat()` | `ID3GravityCVar` (`GravityCVar.Intf`), implementata da `TD3GameCVars`; nil = 1066 |

Licenza: le unit `Mover.*` derivano da `Mover.cpp` (GPL v3 o successiva con gli Additional Terms); `GravityCVar.Intf` e i test sono GPL v2 o successiva.

- Non sono in `TD3WorldClasses` (numerazione dei tipi dei golden), come `idPlat`.
- Le conversioni da secondi e frazioni a millisecondi (`phase * 1000`, `speed * 500`, `500 / freq`, `time * 1000`) sono troncamenti di un `Single`; il C++ x87 converte dalla precisione estesa (nessun oracolo).
- `idRiser` usa `height` come **velocita'** (unita' al secondo) per `time` secondi, come il sorgente.
- Che nei `.def` veri `func_rotating`, `func_bobbing`, `func_pendulum` e `func_riser` abbiano queste `spawnclass` non e' verificabile senza dati.
- **Non portati**: `Save`/`Restore`, snapshot, `activatedBy` del rotater (serve solo al salvataggio), suoni.
- **Test**: `Tests.D3Game.MoverPeriodic` (7, nel progetto `Tests.D3Host`); nessuna parita' col C++.

### Ondata 27: `accelTo`, `decelTo`, `bob` e `sway` di `idMover`

| C++ | Pascal |
|---|---|
| `Event_MoveAccelerateTo`, `Event_MoveDecelerateTo`, `Event_Bob`, `Event_Sway` | `TD3Mover` (`EventMoveAccelerateTo`, `EventMoveDecelerateTo`, `EventBob`, `EventSway`) |
| `idPhysics_Parametric::GetLinearVelocity` | `TD3PhysicsParametric.GetLinearVelocity` |

- I nomi degli eventi negli script sono `accelTo` e `decelTo`. Le quattro definizioni sono **in coda** a `TD3EntityEvents` (gli scenari di parita' scrivono i nomi degli eventi, non i numeri).
- **Difetto del C++ conservato**: `accelTo`/`decelTo` non aggiornano `move.dir` ne' `dest_position`; a fine rampa `<reachedpos>` rifa' la fase con la direzione vecchia (e velocita' di base zero) e alla fine successiva `DoneMoving` riporta il mover sulla vecchia destinazione.
- `bob` e `sway` hanno `EXTRAPOLATION_NOSTOP`: nessun `<reachedpos>`/`<reachedang>`, il corpo non va mai a riposo, `waitFor` non ritorna.
- `sway` con velocita' 0: nel C++ solo un `assert` (tempi non numerici); qui e' `gameLocal.Error`. Con ampiezza nulla la velocita' angolare (NaN nel C++, mai letta) e' zero.
- Restano senza effetto `openPortal`/`closePortal` (serve il renderer), `accelSound`/`decelSound`/`moveSound` (nel C++ i corpi sono commentati), gli eventi delle spline e `teamblocked`/`partblocked` (`idPush`).
- **Test**: 8 in `Tests.D3Game.Movers` (nel progetto `Tests.D3Game`), attesi ricavati a mano; nessuna parita' col C++ (il harness del mondo non e' stato esteso).

### Ondata 28: `idElevator` (`func_elevator`)

| C++ | Pascal |
|---|---|
| `idElevator` (`Spawn`, `Think`, `Event_Touch`, `Event_Activate`, `Event_TeamBlocked`, `Event_GotoFloor`, `GetFloorInfo`, `GetDoor`, `OpenFloorDoor`, `OpenInnerDoor`, `BeginMove`, `DoneMoving`, `Event_PostFloorArrival`, chiusura/abilitazione delle porte) e `idMover_Binary::BindTeam` | `TD3Elevator` (`Elevator`) |

Licenza: `Elevator` deriva da `Mover.cpp` (GPL v3 o successiva con gli Additional Terms).

- `TD3Mover.BeginMove` e `DoneMoving` sono ora **virtuali** (come in C++). La classe non e' in `TD3WorldClasses` (numerazione dei tipi dei golden); `gotoFloor` e `postArrival` sono quelli di `TD3EventCatalog`.
- La porta interna si lega all'ascensore al primo fotogramma; un piano chiesto mentre e' aperta si ripresenta ogni mezzo secondo finche' non si e' chiusa. Un tocco conta solo con la fisica a riposo, e il suo orario vale per i 2 secondi successivi anche se l'ascensore si muove.
- **Non portati**: la gui (`HandleSingleGuiCommand`, quindi il comando `changefloor`, `SetGuiStates`, `statusGui`), i suoni, le porte compagne (`SetCompanion`), `<partblocked>` (danno di `idMover`, serve `idPush`), `Save`/`Restore`. `<teamblocked>` c'e' ma nessuno lo posta. Il trigger di una porta interna non segue l'ascensore (limite di `TD3Door`).
- Che nei `.def` veri `func_elevator` abbia `spawnclass idElevator` non e' verificabile senza dati.
- **Test**: `Tests.D3Game.Elevator` (16, nel progetto `Tests.D3Host`); nessuna parita' col C++.

### Ondata 29: `idItem` (oggetti che il giocatore raccoglie)

| C++ | Pascal |
|---|---|
| `idItem` (`Spawn`, `Think`, `GetAttributes`, `GiveToPlayer`, `Pickup`, `Event_DropToFloor`, `Event_Touch`, `Event_Trigger`, `Event_Respawn`, `Event_RespawnFx`) | `TD3Item` (`Item`) |
| `idPlayer::GiveItem`, `Give`, `GiveInventoryItem`, `idInventory::Give` (parte) | `TD3Player` (`GiveItem`, `Give`, `GiveInventoryItem`, `Armor`, `Stamina`), `TD3Entity.ChangeHealth` |

Licenza: `Item` deriva da `Item.cpp` e le parti nuove di `Player` da `Player.cpp` (GPL v3 o successiva con gli Additional Terms).

- La classe **non e' in `TD3WorldClasses`** (numerazione dei tipi dei golden): la dichiarano `TD3GameComposition` e il rig delle mappe con `TD3Item.Declare`.
- Come nel C++, `Think` **non** chiama `idEntity::Think` (nessuna fisica): solo rotazione e oscillazione.
- **Senza renderer** `renderEntity.bounds` di `dropToFloor` sono i limiti del clip model dello spawn (presi prima di `triggersize`); senza forma si traccia un punto.
- `triggersize` su un oggetto senza clip model: il C++ modifica quello di default del clip, qui l'oggetto ne ha uno suo.
- Del giocatore si danno `health`, `stamina`, `heartRate`, `armor` e, dall'ondata 30, munizioni e armi: **poteri e aria non sono portati**, l'oggetto resta a terra. L'inventario degli oggetti portati tiene solo `inv_name`, senza doppioni.
- **Non portati**: l'evidenziazione (`itemHighlightShell`, `ModelCallback`, che nell'originale e' spenta), suoni, fx di ricomparsa (l'evento c'e' e non fa nulla), regole multigiocatore, snapshot, `Save`/`Restore`, le sottoclassi (`idItemPowerup`, `idObjective`, `idPDAItem`, `idVideoCDItem`, `idMoveableItem`).
- Che nei `.def` veri gli oggetti abbiano `spawnclass idItem` non e' verificabile senza dati.
- **Salute del giocatore**: come `idPlayer::RestorePersistantInfo`, `health` assente vale 100 (in `idEntity` 0); "0" esplicito e' un giocatore morto. Il minimo di 25 di `idPlayer::Spawn` (con `g_skill` sotto 2) non e' portato. Nessun golden cambia: nessuno scrive la salute di un `idPlayer`.
- **Test**: `Tests.D3Game.Item` (18, nel progetto `Tests.D3Host`), compilati e non eseguiti; nessuna parita' col C++.

### Ondata 30: munizioni e armi nell'inventario

| C++ | Pascal |
|---|---|
| `idInventory::Give` (`ammo_`, `inclip_`, `weapon`), `WeaponIndexForAmmoClass`, `MaxAmmoForAmmoClass`, `idWeapon::GetAmmoNumForName` | `TD3Inventory` (`Inventory`; `TD3Player.Inventory`), a cui `TD3Player.Give` passa quelle statistiche |

Licenza: `Inventory` deriva da `Player.cpp` e `Weapon.cpp` (GPL v3 o successiva con gli Additional Terms).

- I tipi di munizioni vengono dall'entityDef `ammo_types` (manca, tipo sconosciuto o fuori da 0..15: `gameLocal.Error`); il limite e' `max_ammo_*` del giocatore e **senza la chiave non si prende nulla**.
- **Difetto del C++ conservato**: un nome di arma vuoto (valore vuoto o virgola finale) vale il primo `def_weaponN` mancante. I nomi delle armi si confrontano distinguendo le maiuscole, il prefisso `inclip_` anche.
- Il C++ ha sempre un `gameLocal.world` per `no_Weapons`; qui senza worldspawn non si vieta nulla.
- `GiveInventoryItem` non tocca munizioni e armi, come nel C++ (arrivano da `GiveItem`).
- **Non portati**: la parte di munizioni e armi di `RestoreInventory` allo spawn (il corredo iniziale: chiavi `weapon`, `weapon_nightmare`, `ammo_*`, `weapon_bits`), i nomi mostrati dal HUD (`ammo_names`), `idWeapon`, cambio d'arma, `UseAmmo`, `Drop`.
- **Test**: `Tests.D3Game.Inventory` (12, nel progetto `Tests.D3Game`) e uno in piu' in `Tests.D3Game.Item`; nessuna parita' col C++.

## Decisioni

- **Niente globali**: `gameLocal`, `common`, `declManager`, `program`, `idEvent` e i cvar sono interfacce nel record `TD3GameServices`; il sistema delle classi (`TD3ClassSystem`) e' un oggetto, non i membri statici di `idClass`. Gli eventi sono quelli di `TDoomScriptEventRegistry` (la stessa numerazione di `idEventDef`, gia' in parita'): il sistema delle classi definisce `<immediateremove>` e `remove` nel registro che riceve e dichiara `idClass` con i suoi due gestori.
- **`Spawn` e `CreateInstance`**: la funzione di spawn di una classe e' una `class procedure ... static` (`TD3SpawnProc`); una classe che non ne ha una propria da' quella della superclasse, e `CallSpawn` non chiama due volte di fila la stessa (si confrontano gli indirizzi: **`@` su una variabile procedurale da' l'indirizzo della procedura, non della variabile**: `PPointer(@V)^` leggeva i byte del codice e rendeva uguali due funzioni con lo stesso prologo, trovato dalla parita'). `CreateInstance` e' un metodo anonimo (la fabbrica, `new nameofclass`): `nil` per una classe astratta (`ABSTRACT_DECLARATION`), che e' un errore.
- **Una classe nasce con il suo tipo**: `TD3TypeInfo.CreateInstance` fa `AssignType` sull'oggetto; durante il costruttore `GetType` non c'e', come in C++ non c'e' la funzione virtuale giusta.
- **Proprieta'**: `TD3ClassSystem` possiede le descrizioni delle classi e il nodo radice della gerarchia (`TIdHierarchy` di `Framework\Matematica\IdLib`, come `idHierarchy`: `ParentTo` mette il nodo in **testa** ai figli, quindi l'ordine dei numeri dipende da `Init` in ordine alfabetico); `TD3GameLocal` **possiede ogni oggetto che crea** (`CreateObject`, usato da `SpawnEntityDef` e `SpawnEntityType`; il C++ li lascia alla sua cancellazione) e li libera con se' o con `RemoveEntity`; un oggetto distrutto prima (il gestore di `<immediateremove>` fa `Free`) esce dalla lista perche' il suo distruttore chiama `CancelEvents` del gioco, che implementa `ID3EventCanceller`. Il gioco e il ponte implementano le loro interfacce **senza conteggio dei riferimenti** (come `TD3FakeWorld` di D3Host): il proprietario li tiene in vita; gli adattatori `TInterfacedObject` sono contati.
- **Distruzione**: l'ordine di `~idEntity` e' conservato (smette di pensare, lascia la lista attiva, l'hash dei nomi, la tabella, poi `~idClass` annulla gli eventi); quando il gioco e' in distruzione le chiamate al mondo da parte delle entita' sono ignorate.
- **`TD3Entity` e' ridotta**: numero, nome, argomenti, flag, liste, `Spawn` (registra, cerca l'entityDef, `hide`, `cinematic`, nome o `classe_entityDef_numero`, target, `health`, fisica di default), nome e attivita', dall'ondata 12a anche target, nascondere/mostrare e una fisica minima. Mancano render, suono, binding, team, oggetto di script, rete: **le regole dei team fisici di `BecomeActive`/`BecomeInactive` non sono portate** (nessun team); i harness le tolgono dal sorgente vero. I sette scenari del primo harness provano `Spawn` senza le istruzioni dell'ondata 12a (non hanno chiavi `hide` ne' `target`); quelle sono provate dal quarto harness.
- **Il ponte degli script** (`TD3ScriptBridge`) e' dove il gioco e DoomScript si incontrano: `ID3EntityObserver` aggiunge ogni entita' registrata alla tabella di `TDoomScriptEntityTable` (con lo spawn id del gioco; `TDoomScriptEntityTable` parte da 3, il C++ da 1: il ponte lo allinea prima di ogni `Add`), `ID3ScriptNames` fa `program.SetEntity` e dice il nome alla tabella, `BindClasses` dichiara nella macchina le classi del gioco (superclasse prima) con i gestori dei loro `EVENT`, `ID3SpawnFunctions` avvia la funzione dello `spawnfunc` con `DelayedStart( 0 )`, `ID3MapSteps.ServiceEvents` serve gli eventi pendenti, `ID3EventCanceller` svuota la coda di un'entita' che esce. Il `main` della mappa lo avvia `idWorldspawn` (ondata 15).

## Difetti ed effetti del C++ conservati

- `idClass::GetType( n )` **prima di `Init`** da' il primo tipo (tutti hanno numero 0); l'ordine di costruzione conta solo per il collegamento a ritroso (un sottotipo dichiarato prima del suo padre).
- `idTypeInfo::Shutdown` non azzera il nodo ne' `freeEventMap`: un secondo `Init` riparte dall'albero vecchio e la riga "bytes for event callbacks" **somma** i byte di tutti gli `Init` (`D3_EVENT_CALLBACK_SIZE` = 8: la dimensione di un puntatore a funzione membro di bcc32c, 4 per Visual C++).
- **Il hash dei nomi e' sensibile alle maiuscole, il confronto no**: `FindEntity( "DOOR1" )` non trova `door1` (bucket diverso); `AddEntityToHash` accetta due entita' che differiscono solo per le maiuscole.
- `SetName` assegna il nome **prima** di chiedere l'hash: dopo `Multiple entities named` l'entita' resta col nome, fuori dall'hash; `SpawnEntityType` non azzera `spawnArgs` se `Spawn` solleva un errore; un `spawn_entnum` fuori dalla tabella scrive fuori dall'array nel C++ (qui e' un errore).
- `RegisterEntity` con `spawn_entnum`: `num_entities` cresce di uno solo (anche per il numero del mondo, 4094).
- Il ciclo di think con `g_timeentities` (misura dei tempi) **non e' portato**; `ProcessEvent` non controlla il formato degli argomenti (lo fa `TDoomScriptEventTarget.ProcessHostEvent`).

## Parita' col C++ (Win32 e Win64)

`Tools\Verifica\255\Build-Harness-Game.ps1` (dopo `Build-Harness.ps1` con lo stesso `-Work`) compila con `bcc32c` (a 32 bit, x87, `-DNDEBUG`): i **veri** `Class.h` ed `Event.h`; i **corpi veri** (tagliati dal sorgente al momento della costruzione, mai copiati nel repository) di `Class.cpp` (`idTypeInfo` e `idClass` tranne gli eventi e `new`/`delete`), di `Event.cpp` (`idEventDef::idEventDef`, `NumEventCommands`, `GetEventCommand`, `FindEvent`), di `Entity.cpp` (`GetEntityDefName`, `SetName`, `GetName`, `IsActive`, `BecomeActive`, `BecomeInactive` senza i blocchi dei team fisici) e di `Game_local.cpp` (`RegisterEntity`, `UnregisterEntity`, `SpawnEntityType`, `SpawnEntityDef`, `FindEntityDef`, `FindEntityDefDict`, `InhibitEntitySpawn`, `SpawnMapEntities`, `AddEntityToHash`, `RemoveEntityFromHash`, `FindEntity`, `FindEntityUsingDef`, `MapPopulate`, e le righe di `RunFrame` da "let entities think" a "numEntitiesToDeactivate = 0"), con `precompiled_game.h` e `harness_game.cpp` (finti che scrivono ogni chiamata, le classi di prova `idDoor`, `idMover`..., dichiarate **un sottotipo prima del padre** per provare il collegamento a ritroso). **Ridotti, ma sempre tagliati dal sorgente vero** (`gamefw\entity_reduced.inc`, `newmap_extract.inc`, `frame_head.inc`): il costruttore, `Spawn` e il distruttore di `idEntity` con le sole istruzioni che la fase porta (le altre: render, suono, fisica, binding, oggetto di script, target, rete, sono semplicemente non prese), le istruzioni della tabella di `InitFromNewMap` e di `Clear`, l'aggiornamento del tempo di `RunFrame`; per questi pezzi il C++ risponde solo per cio' che resta, non per le parti tolte. Nessun testo del C++ sta nel `.ps1` (solo i punti dove cercarlo). Sette scenari in `Tests\Data\D3Game\scenarios` (tipi e numerazione, eventi, oggetti e `CallSpawn`, spawn da entityDef e da classe, tabella e nomi, mappa e `MapPopulate`, ciclo di think) danno `Tests\Data\D3Game\golden` (1410 righe); `TTestD3GameParity` rifa gli stessi scenari sulle classi Delphi (`TD3GameScenarioRunner`, `TD3GameRig`: le classi di prova sono in `Tests\Source\DelphiDoom.Tests.D3Game.Classes.pas`) e confronta riga per riga: **zero differenze, nessuna tolleranza**, a Win32 e a Win64. `DD_D3GAME_TRACE=<cartella>` salva la traccia completa di ogni scenario per il confronto a mano. **Trappole dell'harness (bcc32c)**: un'eccezione che attraversa una funzione con un `try` che non la cattura (`SpawnEntityType` cattura `idAllocError`) manda in crash il processo: `gameLocal.Error` esce con `longjmp`; un indirizzo riusato da `new` dopo un `delete` dava lo stesso indice di oggetto (il harness azzera la voce dopo `<immediateremove>`).

Test: `Tests\DelphiDoom.Tests.D3Game` (13: 7 di parita' e 6 sulle regole del port), `Tools\build.bat Tests\DelphiDoom.Tests.D3Game Release both`; la prova senza dati (`Tests\DelphiDoom.Tests.D3Host`, `Proof`) ora fa generare le entita' della mappa sintetica dal gioco (mondo nel numero 4094, le altre da 32) e fa arrivare al `main` dello script gli eventi su di esse (44 test).

## Cosa resta (vedi il censimento)

Fatte nelle ondate 12a-14: `idMover`/`idDoor`/`idMover_Binary` (anche rotanti e legati), `idTrigger_*` (tranne `_Touch` e `_Flashlight`), `GetTargets` con `idEntityPtr`, `idEvent::PostEvent` con argomenti, la fisica parametrica con gli angoli, clip e `TouchTriggers`, bind e squadre fisiche, un `idPlayer` ridotto. Restano: `idPush::ClipPush` e `Contacts`, `idTrigger_Touch`, le altre sottoclassi di `idEntity` (quelle di `idItem`, i restanti `idTarget_*`...), il giocatore intero e l'`idActor`, le altre fisiche, le animazioni, l'IA, il `RunFrame` intero (`usercmd`, PVS), `MapShutdown`/`LocalMapRestart`, i salvataggi, `SysCmds` e il resto di `SysCvar`. Composition root e programma `Doom3 -headless` fatti nell'ondata 18, mai provati con i dati del gioco.

**Ondata 31**: `TD3GameComposition` registra, come `idGameLocal::Init`, i tipi di dichiarazione `model` ed `export` prima delle cartelle (senza di essi ogni blocco dei `def/*.def` dava la coppia di avvisi "Expecting {" / "Missing decl name"). `idDeclModelDef` (md5 e animazioni) non e' portato: un `model` conserva solo il testo.

**Ondata 32**: `TD3PathCorner` (`idPathCorner`: l'evento `randomPath` sceglie a caso, con il generatore del gioco, tra i bersagli che sono angoli di percorso; `TD3PathCorner.RandomPath` serve poi a IA e mover) e `TD3LocationEntity` (`idLocationEntity`: la chiave `location`, o il nome dell'entita'). Non portati il disegno di debug e `idGameLocal::SpreadLocations` (aree del renderer). Si dichiarano con `Declare` (lo fa il composition root). Test su mappa sintetica; nessuna parita' col C++.

**Ondata 33**: `TD3Sound` (`idSound`, `speaker`) e il suono degli entita' senza audio. Il blocco di `map_marscity1::main` su `sys.trigger( $speaker_mouse )` veniva dalla classe mancante (`$nome` senza entita' chiude il thread, come `CallSysEvent` del C++); `sys.trigger` e `sys.cacheSoundShader` sono ora veri (`TD3SysGameEvents`, dichiarato **prima** di `TD3SysWorldEvents`, che da' il gestore neutro a chi non ne ha). `TD3Entity` ha `RefSound` (`TD3RefSound`, chiavi `s_*`), `SoundEmitter` (`TD3SoundEmitter`, nasce al primo avvio), avvio allo spawn senza `s_waitfortrigger` e gli eventi `cacheSoundShader`, `startSoundShader`, `startSound`, `stopSound`, `fadeSound`; gli shader passano da `ID3SoundShaders` (`TD3DeclSoundShaders` sulle dichiarazioni).

- **Ogni avvio senza `s_diversity` estrae `gameLocal.random.RandomFloat`** (parte della sequenza del gioco), anche allo spawn di qualunque entita' con `s_shader`.
- **Scostamento dichiarato**: senza campioni la durata non e' nota; un suono in loop (shader o `s_looping`) suona finche' lo si ferma, uno non in loop e' finito appena partito (nel C++ finisce dopo la sua durata) e `startSoundShader` restituisce 0.
- **Non portati**: origine e volume dell'emettitore, `SetSound`, `UpdateChangeableSpawnArgs`, `Save`/`Restore` (i suoni di porte, mover, oggetti e luci: ondata 35).
- Licenza: `Sound`, `SoundEmitter`, `RefSound` e `SysGameEvents` derivano da `Sound.cpp`, `snd_emitter.cpp`, `Entity.cpp` e `Script_Thread.cpp` (GPL v3 o successiva con gli Additional Terms); `SoundShaders.Intf`, `DeclSoundShaders` e i test sono GPL v2 o successiva.
- Test (progetto `Tests.D3Host`): `D3Game.Sound`, `D3Game.SoundEmitter`, `D3Game.SysGameEvents`; nessuna parita' col C++.

**Ondata 34**: `TD3FuncEmitter` (`idFuncEmitter`) e `TD3FuncSplat` (`idFuncSplat`), le sottoclassi di `idStaticEntity`: stato dei parametri `PARTICLE_STOPTIME` e `TIMEOFFSET` (`start_off`, `cycleTrigger`); lo splat sceglie dopo `splatDelay` un materiale `mtr_splat*` per ciascuno degli `splatCount` (`ID3EntityGame.RandomPrefix`, una estrazione per materiale) senza proiettare la decalcomania (la proietta dall'ottava fetta della fase 8: `ProjectDecal`, in fondo). Lo `Spawn` di `idStaticEntity` gira prima: un emitter con un modello `.prt` **estrae `RandomInt( 32767 )` allo spawn**, quindi nelle mappe con molti `func_emitter` la sequenza casuale cambia rispetto a prima (come nel C++). Si dichiarano con `Declare` (composition root e rig delle mappe). Test `D3Game.FuncEmitter` e `D3Game.FuncSplat` (progetto `Tests.D3Host`); nessuna parita' col C++.

**Ondata 35**: i suoni di porte, mover, oggetti e luci, senza audio (stessa regola di `idSound`: ogni avvio senza `s_diversity` estrae un numero del gioco, quindi le sequenze casuali delle mappe cambiano come nel C++). `TD3Entity` ha `EmitSound`, `AddSoundFlags`, `StartOnEmitter` (senza estrazione) e `FreeSoundEmitter`.

- `idMover_Binary`: `snd_open`/`snd_close` in `SetMoverState` e `snd_opened` all'arrivo in pos2, solo il master della squadra. `idDoor`: `SSF_NO_OCCLUSION`, `snd_unlocked`, `snd_locked` con il suo trigger (clip id 254, `<spawnSoundTrigger>`, al massimo ogni 10 s).
- `idMover`: `snd_accel`/`snd_move`/`snd_decel` per stadio (moto e rotazione), in `accelTo`/`decelTo`; il canale del corpo si ferma alla fine.
- `idLight`: `Off` ferma il suono che sta suonando e `On` lo riavvia (o avvia quello `s_waitfortrigger`); luce rotta con `altSound`/`snd_broken` senza estrazione; `<postspawn>` toglie l'emettitore alle luci bersaglio. `idItem`: `snd_acquire` e `snd_respawn`.
- **Scostamenti**: un suono non in loop e' finito appena partito, quindi una luce spenta subito dopo l'avvio non lo riavvia (nel C++ lo farebbe, con una estrazione in piu'); una luce rotta senza emettitore non suona (il C++ dereferenzia nil); `gameLocal.isNewFrame` e' sempre vero.
- **Golden**: nessuna riga cambia (argomento statico: il harness del mondo non fa suonare nulla e nessuno scenario ha chiavi `snd_*` o `s_shader`); per i suoni non c'e' oracolo C++.
- Test `D3Game.EntitySounds` (progetto `Tests.D3Host`), attesi ricavati a mano.

**Ondata 36**: `TD3Moveable` (`idMoveable`) e la fisica a corpo rigido `TD3PhysicsRigidBody` (`idPhysics_RigidBody` con le parti di `idPhysics_Base` che usa e l'integratore di Eulero): integrazione, collisioni con `Motion`, impulso, attrito di contatto, riposo, `DropToFloor`, legame a un padre. Servono `TTraceModelMass` e `TTraceModel.Shrink` (`Framework\Matematica\Geometry`), `TGeoWinding.AddToConvexHull`, `TD3Clip.Contacts`, l'interfaccia `ID3ImpactPhysics` (gli urti: la fisica statica risponde zero) e `ID3CollisionModels` (`collisionModelManager->LoadModel`: solo file `.cm`). `Declare` e' nel composition root (dopo `idItem`), non in `WorldClasses`. Test `D3Game.Moveable` (progetto `Tests.D3Host`) e `Geometry.TraceModelMass`, attesi ricavati a mano; **nessuna parita' col C++**.

- **Scostamento dichiarato**: i modelli `.lwo`/`.ase` senza `.cm` non si convertono; il `idMoveable` che li usa (in `mars_city1` 35 entita' su 61) resta con la fisica statica e un avviso, dove il C++ converte il modello di rendering (se non puo', si ferma con un errore).

- **Non portati**: spline iniziale, `fx_collide`, volume del rimbalzo, modello rotto, `idBarrel`, `idExplodingBarrel` (estrae molti numeri casuali), `AddForce`, le velocita' di spinta, `Save`/`Restore`. `setOwner`, `setLinearVelocity` e `setAngularVelocity` (di `idEntity` in C++) rispondono solo su `idMoveable`. 
- **Modelli per nome** (`idClipModel::CheckModel` chiama `LoadModel`): `TD3Clip.CollisionModels` carica il `.cm` alla prima richiesta anche per `clipmodel` e `model` di ogni entita' (`CreateNamedClipModel`). Effetto in `mars_city1`: le entita' (`func_static` comprese) il cui modello ha un `.cm` sono ora solide, come nel C++; senza `CollisionModels` (rig del mondo e del clip) nulla cambia.
- **Licenza**: `Moveable`, `PhysicsRigidBody`, `Geometry.TraceModel.Mass` e `TD3Clip.Contacts` derivano dal sorgente GPL di Doom 3 (GPL v3 o successiva con gli Additional Terms); `Physics.Impact.Intf`, `CollisionModels(.Intf)` e i test sono GPL v2 o successiva.

- **Golden**: nessuno scenario di `Tests\Data` usa `idMoveable`; i golden del mondo e del clip non devono cambiare.

**Ondata 37**: le classi della storia. `idTarget_Tip`, `_GiveEmail`, `_SetPrimaryObjective`, `_CallObjectFunction` (dichiarate da `TD3TargetClasses`), `idPDAItem`, `idVideoCDItem`, `idObjective`, `idItemRemover`, `idObjectiveComplete` (`TD3ItemClasses`, `Item.Classes`), `idLocationSeparatorEntity`, `idSplinePath`. Lo stato di PDA, mail, video, suggerimenti e obiettivi del giocatore e' `TD3PlayerJournal` (`TD3Player.Journal`; evento `hideTip` del giocatore).

- **HUD e schermata del PDA sono considerati presenti** per lo stato (senza `hud` il C++ salterebbe gli obiettivi): non si disegna nulla. Le liste tengono l'ordine di inserimento senza doppioni e con le maiuscole distinte (`idList::AddUnique`).
- **Scostamenti**: la mail non entra nella dichiarazione del PDA e i video delle `pda` non si copiano; nessun dizionario di lingua (il testo mancante dell'obiettivo principale e' la chiave `#str_04253`); `idObjective` non fa la foto (`<camshot>` non fa nulla); il separatore non avvisa che non tocca un portale; `idTarget_CallObjectFunction` non ha oggetti di script (avvisa solo per un bersaglio con `scriptobject`); dove il C++ dereferenzia un giocatore mancante il port esce.
- **Parita': nessuna.** Test `D3Game.StoryClasses` (progetto `Tests.D3Host`), attesi ricavati a mano. **Golden**: nessuna riga deve cambiare (classi fuori da `WorldClasses`, eventi in coda; `idPlayer` ha un callback in piu', che nessun golden stampa).

**Ondata 38**: `TD3EntityFx` (`idEntityFx`, `func_fx`; `EntityFx`), sopra `ID3FxDecls` (`TD3DeclFxDecls`). Sono portati i tempi, `restart`, `fire`, `sibling`, il suono e **le estrazioni casuali** allo stesso punto del C++: il ritardo `random` in `Setup` (**allo spawn** se non `triggered`), quello di `restart`, quello di `_killfx`, l'angolo della decalcomania (`idGameLocal::ProjectDecal` senza angolo, `g_decals` acceso) e i suoni. La stessa estrazione dell'angolo mancava in `TD3FuncSplat` (ora c'e' se `splatAngle` e' 0).

- **Non portati**: luci, modelli, particelle, decalcomanie (proiettate dall'ottava fetta della fase 8, in fondo), scossa della vista, `RadiusPush`, i proiettili di `launch` (nel C++ generano un'entita'), `idEntityFx::StartFx` (quindi `<respawnFx>` degli oggetti resta vuoto), `idTeleporter`, `Save`/`Restore`, `g_skipFX`.
- **Effetto in `mars_city1`**: la sequenza casuale si sposta per gli `func_fx` (come nel C++). **Golden**: nessuna riga deve cambiare.
- Test `D3Game.EntityFx` (progetto `Tests.D3Host`); nessuna parita' col C++.

- I tempi di `EntityFx` (ritardi, durata) si calcolano in `Double` e poi si troncano, per imitare la precisione estesa dell'x87; i mover periodici dell'ondata 26 troncano invece un `Single`. Nessuno dei due ha un oracolo C++.

**Ondata 39**: le camere e la cinematica, senza renderer. `TD3Camera` (`Camera`, `idCamera`), `TD3CameraView` (`Camera.View`), `TD3CameraAnim` (`Camera.Anim`) con `TD3CameraAnimParser` (`.md5camera`), dichiarate da `TD3CameraClasses` (composition root e rig delle mappe, non `WorldClasses`); `TD3ViewFov` (`idGameLocal::CalcFov`). `TD3GameLocal`: `SetCamera`, `GetCamera`, `SkipCinematic`, `r_aspectRatio` (`AspectRatio`, 0), `g_cinematicMaxSkipTime` (`CinematicMaxSkipSeconds`, 600) e il ciclo di `RunFrame` che salta la cinematica (`TD3GameServices.Clock` porta il tempo alla macchina degli script a ogni fotogramma del salto). `sys.setCamera` e `sys.firstPerson` sono veri (`TD3SysGameEvents`). `TD3Player` pensa durante la cinematica, si nasconde, non prende danni, salta il pensiero mentre si salta, e alla fine del pensiero chiede la vista alla camera (`CalculateRenderView`).

- **Chi finisce una animazione**: `GetViewParms`, chiamata dal giocatore una volta al fotogramma (come nel C++); `Think` della camera solo mentre si salta. **Senza giocatore la cinematica non finisce.**
- **Scostamenti**: senza giocatore `SetCamera` procede (il C++ lo dereferenzia); `disconnect` diventa il comando di sessione; una camera cancellata mentre e' la vista la toglie (il C++ tiene il puntatore); gli agganci di `idCameraView` sono `idEntityPtr`; una camera che non si puo' lasciare (giocatore morto) resta sull'ultimo fotogramma (il C++ ricorre all'infinito); un'animazione con tanti tagli quanti fotogrammi e' un errore invece di un ciclo senza fine.
- **Non portati**: mostri e proiettili tolti dalla cinematica, `isDormant`, `r_znear`, silenziamento del salto, `privateCameraView`, la vista in prima persona, `UpdatePVSAreas`, `UpdateChangeableSpawnArgs`, `g_debugCinematic`/`g_showcamerainfo`, `Save`/`Restore`, `idAnimated`. Nessuno chiama `SkipCinematic` (manca l'input). `idGameLocal::RunFrame` estrae un `random.RandomInt()` all'inizio di ogni fotogramma: **non e' portato** (gia' prima di questa ondata).
- **Parita': nessuna** (nessun harness; attesi ricavati a mano dal sorgente). Test `D3Game.Camera` (progetto `Tests.D3Host`). **Golden**: nessuna riga deve cambiare.
- **Licenza**: le unit nuove derivano da `Camera.cpp`, `Game_local.cpp`, `Player.cpp` (GPL v3 o successiva con gli Additional Terms).

**Ondata 40**: i modelli animati. `idDeclModelDef` e' collegato ad `idAnimator` di `Framework\Formati\Models`, e ci sono `idAnimatedEntity`, `idAFEntity_Base`, `idAFEntity_Gibbable`, `idAnimated` e `idAFEntity_Generic` senza la figura articolata.

| C++ | Pascal |
|---|---|
| `idDeclModelDef` (`Parse`, `DefaultDefinition`, `FreeData`) | `TD3DeclModelDef` (`DeclModelDef`), registrata da `TD3GameComposition` come tipo `model` |
| `renderModelManager`, `animationLib`, i lookup dei frame command, `CallFrameCommand` | `TD3Animation` (`Animation`, `ID3Animation`), `TD3ModelDefLookup`, `TD3ModelFileSource` |
| `idAnimatedEntity` | `TD3AnimatedEntity` (+ `TD3AnimatorSink`: l'animator tiene un riferimento debole) |
| lo `switch` di `idAnim::CallFrameCommands` | `TD3FrameCommandRunner` (`FrameCommands`) |
| `idAFEntity_Base`, `_Gibbable`, `_Generic`, `idAnimated` | `TD3AFEntityBase`, `TD3AFEntityGibbable`, `TD3AFEntityGeneric`, `TD3Animated`, dichiarate da `TD3AnimatedClasses` (non in `WorldClasses`) |
| `idEntity::SetModel` | `TD3Entity.SetModel` (virtuale, vuoto: chiamato allo spawn se c'e' la chiave `model`) |

- **La dichiarazione si legge alla prima ricerca** (`FindType`), cioe' allo spawn della prima entita' animata che la usa: carica md5mesh e md5anim; gli avvisi di un modello rotto escono li'.
- **Scostamento**: nel C++ `ParseSpawnArgsToRenderEntity` cerca la modelDef per **ogni** entita' con la chiave `model`, quindi anche `func_static` e `idMoveable` caricano gli md5 e ne danno gli avvisi; qui lo fanno solo le classi animate (i conteggi degli avvisi non si confrontano uno a uno).
- **Numeri casuali**: inizio casuale dei cicli, varianti `anim1`/`anim2` e suoni dei frame command estraggono da `gameLocal.random`.
- **Ciclo di vita**: il manager delle dichiarazioni tiene `TD3Animation` (attraverso le dichiarazioni): `TD3GameComposition` la stacca con `Detach` dopo avere liberato il gioco.
- **Non portati**: la figura articolata (`idAF`, `idPhysics_AF`: ragdoll, `PutToRest`, `init_velocity`, `keepRunningPhysics`, `setConstraintPosition`), gib e modello dello scheletro, combat model, `launchMissiles`, il trasformato del giunto del suono, skin di default, renderer; nei frame command le funzioni degli oggetti di script, `skin`, `fx`, `recordDemo`, `aviGame`. `idAFEntity_Base::LoadAF` che fallisce nel C++ e' un errore: qui senza la chiave resta un errore, con la chiave e' un avviso. La chiamata di funzione di un frame command usa un thread nuovo ogni volta (il C++ ne riusa uno: cambiano i numeri dei thread).
- **Licenza**: tutte le unit nuove derivano da Doom 3 (GPL v3 o successiva con gli Additional Terms) salvo `Animation.Intf`, `DeclModelDef.Intf`, `ModelDefParsers.Intf`, `ModelFileSource`, `AnimatorSink` e i test (GPL v2 o successiva).
- **Parita': nessuna** (nessun harness; attesi ricavati a mano). Test `D3Game.Animated` (progetto `Tests.D3Host`), sul cubo md5 di `Tests\Data\Models\md5`. **Golden**: le righe di `Tests\Data` non devono cambiare (classi fuori da `WorldClasses`); nella corsa di `mars_city1` cambiano entita', classi mancanti, avvisi, durata e, per i suoni dei frame command e i cicli casuali, la sequenza casuale.

**Ondata 41**: `idActor` e `idAI`, **solo stato allo spawn e attivazione** (`TD3Actor`, `TD3AI`, dichiarate da `TD3AIClasses` nel composition root, non in `WorldClasses` ne' nel rig delle mappe).

| C++ | Pascal |
|---|---|
| `idActor::Spawn` (chiavi `rank`, `team`, `offsetModel`, `use_combat_bbox`, `fov`, `pain_*`, `sound_bone`, `finalBoss`), `FinishSetup`, `Hide`, `Show` | `TD3Actor` (`Actor`) |
| `idAI::Spawn` (squadra predefinita 1, `num_cinematics`, `noDamage`, contenuti, sollevamento di `CM_CLIP_EPSILON`, nascosta con `hide`/`teleport`/`trigger_anim`/cinematiche, salute minima 1, `snd_ambient`, il tempo di `SetChatSound`), `Think`, `Hide`, `Show`, `Activate` | `TD3AI` (`AI`) |
| `idScriptObject::SetType` | `ID3ScriptObjects` (`Intf`), implementata da `TD3ScriptBridge`; nil in `TD3GameServices` = nessun oggetto |

- **Oggetto di script**: i soli dati, azzerati. Il costruttore (`init`), il thread dell'attore e `destroy` **non girano** (servono `idAnimState` e gli eventi di `idActor`/`idAI`); un tipo che manca e' `gameLocal.Error`, come nel C++. Le entita' non attori con `scriptobject` restano senza oggetto.
- **Testa e allegati**: dall'ondata 42 (sotto). Il proiettile di `def_projectile` non viene preparato.
- **Cinematiche non giocate**: `Activate` di una AI con `num_cinematics` avvisa e basta (senza la durata delle animazioni la catena dei bersagli partirebbe molto prima): resta nascosta e **non attiva i bersagli**.
- **Sequenza casuale**: non coincide col C++: non si fanno le ricerche di `walkIK.Init`, ne' `GetAnim( "idle" )` di `idActor::SetupBody` (senza `eye_height`), ne' `CheckBlink` e il chiacchiericcio di `Think`; `SetChatSound` estrae come nell'originale.
- **Non portati**: percezione, AAS e movimento (`idPhysics_Monster`: la fisica e' quella statica), combattimento, dolore e morte, IK, occhi, `talk_state`, eventi di `idActor`/`idAI` (restano neutri), `Save`/`Restore`.
- **`g_monsters`** non e' portato (con 0 il C++ toglie le AI allo spawn).
- **`cinematic_remove`**: `RemoveForCinematic` salta le `idAI` (il C++ le toglie solo con un nemico, che qui non c'e'); in `mars_city1` nessuna ha la chiave.
- **Parita': nessuna** (attesi ricavati a mano). Test `D3Game.AI` (progetto `Tests.D3Host`), compilati e non eseguiti. **Golden**: nessuna riga deve cambiare.
- **Effetto atteso in `mars_city1`** (non provato): 52 entita' `idAI` in piu' (49 con `scriptobject` `character`, 3 `char_sentry`), con clip model e modelli md5 caricati allo spawn (caricamento piu' lungo, avvisi nuovi dei modelli); classi non portate 16 -> 15; lo script di mappa non nomina nessuna di queste entita'.

**Ondata 42**: il legame ai giunti, la testa e gli allegati degli attori.

| C++ | Pascal |
|---|---|
| `idEntity::BindToJoint` (per nome e per numero), il giunto in `GetMasterPosition`, `bindJoint` | `TD3Entity.BindToJoint`, `BindJoint`; `GetJointHandle`, `GetJointTransform`, `BeginBindPose`/`EndBindPose` virtuali, ridefiniti da `TD3AnimatedEntity` |
| il ramo `bindToJoint`/`bindanim` di `Event_SpawnBind`, `Event_BindToJoint` (`bindToJoint` degli script) | `TD3Entity` (evento aggiunto **in coda** a `TD3EntityEvents`) |
| `gameEdit->ANIM_CreateAnimFrame` | `TAnimator.CreateAnimFrame` (`Framework\Formati\Models`) |
| `idActor::Spawn` (posa `ik_pose`, `def_attach`, `blink`, `def_head`), `Attach`, `SetupHead`, `~idActor`, la testa in `Hide`/`Show` | `TD3Actor` |
| `idAFAttachment` (`SetBody`, `ClearBody`, `GetBody`, `Damage`) | `TD3AFAttachment` (`AFAttachment`, dichiarata da `TD3AIClasses`) |
| `gameLocal.SpawnEntityDef`/`SpawnEntityType` chiesti da un'entita' | `ID3EntityGame.SpawnEntityDef`, `SpawnEntityClass` |

- **Errori del C++ diventati avvisi** (la causa puo' essere un buco del port: modello non caricato, classe non portata, e un errore ferma il caricamento): giunto mancante in `Event_SpawnBind`, animazione di bind mancante, `head_joint` mancante (niente testa), `joint` di un allegato mancante (l'allegato e' tolto), allegato che non si genera. Resta errore, come nel C++, un `bindToJoint` verso un'entita' senza scheletro.
- **Non portati**: `copy_joint` (la testa non copia i giunti del corpo), `SetupDamageGroups` (il danno della testa va al suo giunto), `modelOffset`/`viewAxis` nella trasformazione visiva dell'attore (`idActor::GetPhysicsToVisualTransform`: le parti legate non hanno lo scostamento che il C++ aggiunge a `renderEntity.origin`), combat model, effetti del danno, la figura articolata del genitore (i giunti dei lampadari `idAFEntity_Generic` sono quelli della posa di partenza), `idMoveableItem`/`idMoveablePDAItem`.
- `GetEntityByNumber` risponde nil mentre il gioco viene liberato (le entita' restano in tabella dopo essere sparite): il distruttore di `idActor` lo richiede.
- **Parita': nessuna.** Test `D3Game.Bind` (progetto `Tests.D3Host`), attesi ricavati a mano sul cubo md5. **Golden**: nessuna riga deve cambiare (nessuno scenario di `Tests\Data` usa giunti, teste o allegati). In `mars_city1` (dati letti: 84 `bindToJoint`, 55 attori con `def_head`, allegati `idAnimated` e 7 `idMoveablePDAItem`; **mappa non eseguita**) cambiano: numero di entita' (teste e allegati), numeri delle entita' dopo ogni attore, sequenza casuale (`ik_pose`, `bindanim`, `blink`, spawn degli allegati), posizioni delle parti legate, avvisi (spariscono gli 84 del bind, compaiono quelli delle PDA).

**Ondata 43**: lo script degli attori. Il costruttore (`init`) e le funzioni di stato di `idActor` girano sul loro thread, con i tre `idAnimState` (testa, busto, gambe) e gli eventi di animazione; `idAI::Think` fa `UpdateAIScript`.

| C++ | Pascal |
|---|---|
| `idActor::ConstructScriptObject`, `SetState`, `UpdateScript`, `ShutdownThreads` | `TD3ActorScript` (`Actor.Script`) e `TD3Actor` |
| `idAnimState` | `TD3AnimState` (`AnimState`) |
| `SetAnimState`, `GetAnim`, `SyncAnimChannels`, `Event_PlayAnim/PlayCycle/IdleAnim/OverrideAnim/SetSyncedAnimWeight`, `waitState`, `animPrefix` | `TD3ActorAnims` (`Actor.Anims`) |
| le righe `EVENT` di `idActor` | `TD3ActorEvents` (`Actor.Events`) |
| `idThread` e `idScriptObject` visti dall'attore, `idScriptBool` | `ID3ActorScripts`, `ID3ScriptThread` (`ActorScripts.Intf`); `TD3ScriptActors`, `TD3ScriptThread` sopra la macchina; `TD3GameServices.ActorScripts` (nil: nessuno script, come prima) |
| `idActor::CheckBlink`, `SetupBody` (i thread), `LinkScriptVariables` (`AI_ACTIVATED`, `AI_DEAD`, `AI_PAIN`, `AI_SPECIAL_DAMAGE`, `AI_PUSHED`) | `TD3Actor`, `TD3AI` |

- **Ordine**: come nel C++ il costruttore non gira allo spawn ma al primo `Think` della AI (nessun cambio dei caricamenti); i thread nascono nell'ordine script, testa, busto, gambe (la numerazione dei thread cambia: quattro per attore con oggetto, tre senza).
- **Scostamento: errori di script**. Un errore (runaway, funzione mancante, `checkAnim` su un modello non caricato) in `UpdateScript`/`UpdateAnimState` ferma gli script di **quell'attore** con un avviso; il C++ chiude la mappa. Gli errori dei dati allo spawn (tipo o costruttore mancante) restano errori.
- **Eventi non portati**: rispondono il valore neutro (come il C++), e `IDoomScriptUnsupportedEvents` (`DoomScript`, nuova, facoltativa per l'host) fa dare a `TD3ScriptHost` un avviso la prima volta per nome di evento, per ogni entita'.
- **`destroy`** gira alla rimozione di un attore, non alla chiusura della mappa (`ID3EntityGame.IsShuttingDown`). Le entita' non attori restano senza oggetto.
- **Scostamenti**: `AI_ONGROUND`, `AI_MOVE_DONE` e gli altri flag di movimento e percezione non sono scritti; i nemici sono sempre nessuno; `getPainAnim` e' `pain`; passi e IK rispondono senza fare nulla; `waitAction` e gli altri eventi di `idAI` non sono portati (uno script che aspetta un'azione prosegue subito); la dormienza per PVS c'e' solo con `g_dormancy 1` (ondata 56); le cinematiche di `idAI` (`num_cinematics`) restano non giocate; `PlayChatter` non portato.
- **Numeri casuali**: ora si estraggono anche la ricerca di `idle` di `SetupBody` (senza `eye_height`), `CheckBlink` ed `enableEyeFocus`, oltre a cio' che estraggono gli script.
- `pain_delay` era troncato: `SEC2MS` arrotonda (`FtoiFast`).
- **Parita': nessuna** (attesi ricavati a mano). Test `D3Game.ActorScript` (progetto `Tests.D3Host`), sul cubo md5. **Golden**: nessuna riga di `Tests\Data` deve cambiare. In `mars_city1` (non eseguita) cambiano numeri dei thread, sequenza casuale, avvisi (eventi non portati, script fermati) e durata della corsa.

**Ondata 44**: gli eventi di thread di `idEntity` (`Event_WaitFrame`, `Event_Wait`, `Event_HasFunction`, `Event_CallFunction`), in `TD3EntityThreadEvents` (`Entity.ThreadEvents`, registrato dal composition root sul tipo `idEntity`). Dentro un metodo di un oggetto un `waitFrame()` nudo e' un evento **dell'entita'**, non di `sys`: senza il gestore rispondeva neutro, nessun ciclo aspettava e in `mars_city1` i 45 personaggi fermavano gli script con `runaway loop`. I test che usano solo `sys.waitFrame()` non lo vedono.

**Ondata 45**: gli eventi di script che `mars_city1` trovava ancora senza gestore.

| C++ | Pascal |
|---|---|
| `idEntity::Event_SetKey/GetKey/GetIntKey/GetFloatKey/GetVectorKey/GetEntityKey` | `TD3EntityKeyEvents` (`Entity.KeyEvents`, sul tipo `idEntity`) |
| `idAI::Event_CanBecomeSolid`, `Event_BecomeSolid`, `Event_RandomPath`, `Event_StopMove`, `Event_HeardSound`, `Event_AllowMovement`, `setBoneMod` | `TD3AIEvents` (`AI.Events`); `TD3AI.CanBecomeSolid`, `BecomeSolid`, `StopMove`, `AllowMovement`, `AllowJointMod` |

- `canBecomeSolid` serve agli script dei personaggi nascosti (`hide`, `trigger_anim`): senza rispondeva 0 e restavano in attesa per sempre.
- `stopMove` scrive i soli flag di `StopMove` (`AI_MOVE_DONE`, `AI_FORWARD`, `AI_DEST_UNREACHABLE`, `AI_OBSTACLE_IN_PATH`, `AI_BLOCKED`): non c'e' uno stato di movimento. `allowMovement` e `setBoneMod` tengono il valore, che nulla legge (niente movimento ne' messa a fuoco degli occhi).
- `heardSound` risponde sempre nessuno: niente avvisa le AI (`GetAlertEntity` non e' portato).
- Test in `D3Game.ActorScript` (attesi ricavati a mano); **nessuna parita' col C++**.
- **Misurato in `mars_city1`** (Win32, 60 fotogrammi): spariti i 9 avvisi di eventi non supportati, avvisi 32 -> 29, 2048 entita', nessun `runaway loop` ne' script fermato. Restano senza gestore `setTalkState`, `getTurnDelta`, `turnTo`, `facingIdeal`, `moveToEntity`, `moveStatus` (chi aspetta `facingIdeal` non va avanti). `canBecomeSolid` non viene raggiunto in 60 fotogrammi: provato solo dai test.

**Ondata 46**: la rotazione di `idAI` e lo stato del dialogo.

| C++ | Pascal |
|---|---|
| `idAI::Turn`, `FacingIdeal`, `TurnToward`, `Event_AnimTurn`, `Event_GetTurnDelta`, `current_yaw`, `ideal_yaw`, `turnRate` (`turn_rate`), `turnVel` | `TD3AITurn` (`AI.Turn`: solo numeri), usata da `TD3AI` (`Turning`, `Think`) |
| `Event_TurnTo/TurnToPos/TurnToEntity/FacingIdeal/GetTurnDelta/GetCurrentYaw/GetTurnRate/SetTurnRate/AnimTurn/SetTalkState` | `TD3AIEvents` |
| `talk_state` (chiavi `npc_name`, `talks`), `GetTalkState` | `TD3AI.GetTalkState`/`SetTalkState`, `TD3TalkState` |
| `viewAxis` scritto dalla mente | `TD3Actor.SetViewYaw` |

- L'AI visibile e viva gira dopo il suo script e prima della fisica (il posto di `AnimMove`); le nascoste e le cinematiche no. Il passo e' `D3_USERCMD_MSEC`.
- Il solo tempo di `Turn` con un'animazione `anim_turn` segue la rotazione della radice (`GetDeltaRotation`) e pesa le due animazioni sincronizzate di gambe e busto.
- **Solo stato**: `viewAxis` non arriva alla trasformazione visiva (`GetPhysicsToVisualTransform` non e' portato): il modello, la testa e i giunti restano orientati come allo spawn.
- **Non portati**: `deltaViewAngles` (rotazione imposta dai mover), `FlyTurn`, `faceEnemy`/`faceEntity`, `Event_SetAngles`/`GetAngles` di `idAI`, `TalkTo`/`setTalkTarget`. Senza nemici `TurnToward( pos )` ha sempre la soglia di 0.1 unita'.
- **`moveToEntity`/`moveStatus` non portati** (nessun `moveStatus` finto: cambierebbe il flusso degli script). Servono: `idPhysics_Monster` (la fisica delle AI e' quella statica), `AnimMove` (spostamento dall'animazione), lo stato `move` (comando, stato, destinazione; `MoveToEntity`, `ReachedPos`, `GetMovePos`, `StopMove` intero), `SetAAS` col caricamento del file `maps/<nome>.aas<dimensione>` e il percorso verso `TD3AasNavigator`/`Router` di `IdTech4\Aas`, e in un secondo tempo `CheckObstacleAvoidance`.
- Test `D3Game.AITurn` e due in `D3Game.ActorScript` (progetto `Tests.D3Host`), attesi ricavati a mano; **nessuna parita' col C++**.
- **Misurato in `mars_city1`** (Win32, 60 fotogrammi): avvisi 29 -> 25, 2048 entita', nessun `runaway loop` ne' script fermato; restano senza gestore solo `moveToEntity` e `moveStatus` (`tim_char_marine_helmet_1`). `animTurn` non e' stato provato sulla mappa: non si sa se in 60 fotogrammi sia chiamato.

**Ondata 47**: i personaggi camminano (`moveToEntity`, `moveStatus`, movimento dall'animazione).

| C++ | Pascal |
|---|---|
| `idPhysics_Monster` | `TD3PhysicsMonster` (`Physics.Monster`) |
| `idMoveState`, `moveCommand_t`, `moveStatus_t` | `TD3MoveState`, `TD3MoveCommand`, `TD3MoveStatus` (`AI.Move.Types`) |
| `idAI::StopMove`, `ReachedPos`, `PointReachableAreaNum`, `PathToGoal`, `MoveToEntity`, `GetMovePos` | `TD3AIMovement` (`AI.Movement`) |
| `SetAAS`, `AnimMove`, `DeadMove`, `GetMoveDelta`, `idEntity::GetFloorPos`, `Event_MoveToEntity`, `Event_MoveStatus` | `TD3AI`, `TD3AIEvents` |
| `aasList`, `aasNames`, `GetAAS( name )`; il caricamento di `maps/<nome>.<aas>` in `LoadMap` col CRC della geometria | `ID3AasMaps` (`Aas.Intf`), `TD3AasMaps` (`AasMaps`), `TD3DeveloperLog` (`DWarning`), `TD3MapRunner` |
| `GetPhysicsToVisualTransform` di `idEntity` e `idActor` | `TD3Entity`, `TD3Actor` (solo per le AI con la fisica dei mostri) |

- La fisica dei mostri sostituisce quella statica solo se il gioco ha il clip e l'entita' ha un clip model; altrimenti tutto come prima.
- **Scostamenti**: dove l'originale vaga (`NewWanderDir`/`StepDirection`, cioe' senza percorso o senza AAS) il movimento finisce con `DestinationUnreachable`; **nessun aggiramento degli ostacoli** (l'AI punta al punto del percorso e resta contro un attore fermo; fatto nell'ondata 48); `ValidForBounds` fallito e' un avviso (l'originale: errore).
- **Non portati**: gli altri comandi di movimento (`moveToEnemy`, `moveToPosition`, `slideTo`, `wander`, `faceEntity`, `saveMove`/`restoreMove`, `waitMove`, `getObstacle`, `setMoveType`: i volanti camminano), `SlideMove`/`FlyMove`/`StaticMove`, `BlockedFailSafe` (senza nemici non fa nulla), `KickObstacles`, gravita' non verticale. Dall'ondata 48 ci sono `moveToPosition`, `waitMove`, `getObstacle`, `setMoveType`, `saveMove`/`restoreMove` e `StaticMove`.
- **Misurato in `mars_city1`** (Win32): caricamento circa 10 s (carica `aas48`; gli altri cinque tipi non hanno il file), avvisi 25 -> 23, nessun `runaway loop` ne' script fermato. `tim_char_marine_helmet_1` (diagnostica temporanea, 1800 fotogrammi): da `(-3405, -3052)` risale fino a `y = -2500`, gira verso `path_corner_12` `(-2678, -2484)` e si ferma a `x = -3100` contro `tim_char_marine_helmet_p90_1` (`(-3068, -2504)`): serve `CheckObstacleAvoidance` (`IdTech4\Aas`, `TAvoidPathFinder`).
- Test `D3Game.AIMovement`, `D3Game.AasMaps` (progetto `Tests.D3Host`), attesi ricavati a mano; `D3Game.PhysicsMonster` (caduta, delta, riposo, urti sulla stanza del rig); **nessuna parita' col C++**.

**Ondata 48**: aggiramento degli ostacoli, `setMoveType`, `moveToPosition`, `waitMove`.

| C++ | Pascal |
|---|---|
| la parte di `GetObstacles` che legge la fisica di chi cammina e sceglie per entita' | `TD3AvoidBody` (`AI.AvoidBody`; `IAvoidBody` di `IdTech4\Aas`) |
| `idAI::CheckObstacleAvoidance`, `ignore_obstacles`, `AI_OBSTACLE_IN_PATH`, `move.obstacle`, `MOVE_STATUS_BLOCKED_BY_*` | `TD3AIAvoidance` (`AI.Avoidance`), chiamata in `TD3AI.AnimMove` tra `GetMovePos` e la rotazione |
| `Event_SetMoveType`/`GetMoveType` (`travelFlags`, `TFL_FLY`, `FlyPathToGoal`, riquadro di `SLIDE`), `MoveToPosition`, `SaveMove`/`RestoreMove`, `Event_GetObstacle` | `TD3AIMovement`, `TD3AI`, `TD3AIEvents` |
| `StaticMove` e lo `switch( move.moveType )` di `Think` | `TD3AI.StaticMove`, `TD3AI.Think` |
| `Event_WaitMove` (evento su piu' fotogrammi) | `ID3ScriptThreads.BeginMultiFrameEvent`/`EndMultiFrameEvent` (il ponte traduce l'oggetto del gioco nel `TDoomScriptEventTarget` della macchina, che l'interprete confronta) |

- `getMoveType` e `saveMove`/`restoreMove` servono: gli script fanno `movetype = getMoveType(); setMoveType( STATIC ); ...; setMoveType( movetype )` (senza il primo il valore neutro e' `MOVETYPE_DEAD`) e `saveMove(); stopMove(); ...; restoreMove()` quando sono bloccati.
- L'id di un ostacolo e' il numero dell'entita' piu' uno: l'entita' 0 e' un giocatore e l'id 0 (`AVOID_NO_ENTITY`) e' un muro. Il giocatore conta come attore (in C++ `idPlayer` e' un `idActor`; qui `TD3Player` no).
- `ID3LinearVelocity` (`Physics.Intf`): solo la fisica dei mostri; per le altre la velocita' e' zero.
- **Scostamenti**: una ricerca che non puo' proseguire (`EAasAvoidException`: l'originale gira all'infinito o legge fuori dagli array) da' un avviso per AI e il punto del percorso; `KickObstacles` non e' portato (`kickObstacles` degli script risponde neutro: un oggetto in mezzo resta li'); nessun nemico (ne' `ignore`, ne' `BlockedByEnemy`); `FlyMove` e `SlideMove` non portati (volano e scivolano camminando); `restoreMove` riporta solo nessun comando, verso un'entita' e verso una posizione.
- **Parita': nessuna** (attesi ricavati a mano; la geometria dell'aggiramento ha la sua parita' in `IdTech4\Aas`). Test `D3Game.AIAvoidance`, `D3Game.AIMovement`, due in `D3Game.ActorScript` (`waitMove` sulla macchina vera, gli ostacoli sul gioco composto) con `TD3FakeNavigator`. Non provato: il filtro degli attori che vanno nella stessa direzione.

**Ondata 49**: il vagabondaggio (`NewWanderDir`, `StepDirection`, `PredictPath`), `wander` e `kickObstacles`.

| C++ | Pascal |
|---|---|
| `PathTrace`, `idAI::PredictPath` (`SE_BLOCKED`, `SE_ENTER_LEDGE_AREA`, `SE_ENTER_OBSTACLE`, `predictedPath_t`) | `TD3PathPredictor` (`AI.PathPredictor`): con la navigazione segue prima l'AAS (`Trace`) e poi `TranslationEntities`, senza solo il clip |
| `idAI::NewWanderDir`, `StepDirection` (anche il ramo dei volanti), `move.wanderYaw`, `nextWanderTime`, `moveDir` | `TD3AIWander` (`AI.Wander`); i tre campi sono in `TD3MoveState` |
| `idAI::GetMovePos` intera (`MOVE_WANDER`, `TO_POSITION_DIRECT`, `SLIDE_TO_POSITION`, il vagabondaggio quando il percorso manca o e' bloccato), `WanderAround`, i rami `NewWanderDir` di `MoveToEntity` e `MoveToPosition` | `TD3AIMovement` (`GiveUp` non c'e' piu') |
| `idAI::KickObstacles`, `Event_KickObstacles`, la spinta di `AnimMove` a chi blocca | `TD3AIKick` (`AI.Kick`), `TD3AI.KickObstacles`, `TD3AIEvents` |
| `Event_Wander` | `TD3AIEvents`, `TD3AI.WanderAround` |

- `TD3MoveBody` ha due delegati nuovi (`GetEntity`, `GetCurrentYaw`, anche nil: senza di essi, o senza gioco e clip, ogni passo e' bloccato e il movimento senza percorso finisce come prima con `DestinationUnreachable`).
- **Scostamenti**: `RandomInt() & 1` e' `RandomInt( 2 )`; un `moveToEntity` con percorso fallito non vaga (come l'originale); `MOVE_WANDER` non passa dall'aggiramento degli ostacoli (come l'originale); `KickObstacles` spinge solo i `TD3Moveable` con fisica rigida e `IsPushable`, la massa e' l'inverso di `InvMass`.
- **Non portati**: `FlyMove`, `SlideMove`, `BlockedFailSafe`, `moveToEnemy`, `slideTo`, `idMoveableItem`/`idMoveablePDAItem` (sono le 12 delle 23 avvisi di `mars_city1`: la classe non c'e').
- **Parita': nessuna** (attesi ricavati a mano). Test `D3Game.AIWander` (5, progetto `Tests.D3Host`: passo libero, passo contro un muro, vagabondaggio verso la meta, cambio di direzione, `wander`); `KickObstacles` e' compilato e provato solo dalla corsa (nessun caso).
- **Misurato in `mars_city1`** (Win32 e Win64, 600 fotogrammi): caricamento circa 10 s, avvisi 23 -> 23 (restano le 12 delle PDA, i 9 delle figure articolate e 3 senza AAS), nessun `runaway loop` ne' script fermato; nessun evento senza gestore in 600 fotogrammi, quindi nulla da aggiungere per quel criterio.

**Ondata 50**: `idMoveableItem` e `idMoveablePDAItem`.

| C++ | Pascal |
|---|---|
| `idMoveableItem` (`Spawn`, `Think`, `Pickup`, `Event_DropToFloor`, `Event_Gib`) | `TD3MoveableItem` (`Item.Moveable`), sottoclasse di `TD3Item`: corpo rigido (`CONTENTS_RENDERMODEL`, maschera `SOLID or MOVEABLECLIP`, densita'/attrito/rimbalzo come nel C++) e trigger proprio (`triggersize` 16, `CONTENTS_TRIGGER`, entita' = l'oggetto) che segue il corpo in `Think` |
| `idMoveablePDAItem::GiveToPlayer` | `TD3MoveablePdaItem` (`Item.MoveablePda`) |

- Dichiarate dal composition root **dopo** `idMoveable` (la numerazione dei tipi di `idItem` e dei precedenti non cambia) e dal rig delle mappe.
- `<dropToFloor>` e' un gestore vuoto della sottoclasse (la fisica fa cadere l'oggetto: cade davvero, con rimbalzi, non con `DropToFloor`).
- **Scostamenti**: modello di collisione non caricabile = avviso e fisica statica (il C++ ferma il gioco); `smoke_trail` avvisa e non fa fumo; niente `Present`; `gib` toglie l'oggetto senza sbuffo.
- **Non portati**: `DropItem`/`DropItems` (nessuno lascia oggetti alla morte), `Save`/`Restore`, snapshot, particelle.
- **Misurato in `mars_city1`** (Win32 e Win64, 600 fotogrammi): avvisi 23 -> 9, entita' 2055, nessun `runaway loop` ne' script fermato, circa 10 s. Restano i 9 delle figure articolate (`idAFEntity_Generic`: serve `idPhysics_AF`, `idAF`, `LoadAF` con `idDeclAF`: non portati) e 3 senza AAS.
- Test `D3Game.MoveableItem` (6, progetto `Tests.D3Host`; il test di `Bind` sull'allegato PDA ora si aspetta l'allegato); **nessuna parita' col C++**. D3Host 413 verdi a Win32 e Win64.

**Ondata 51**: le figure articolate (`idAF`, `LoadAF`, `idAFEntity_Base/Generic`) con una **fisica minima**.

| C++ | Pascal |
|---|---|
| `declManager->FindType( DECL_AF, name )` | `ID3ArticulatedFigures` (`Figures.Intf`), `TD3DeclArticulatedFigures` (`DeclFigures`); il tipo `articulatedFigure` lo registra gia' `Decl.StandardTypes` |
| la `GetJointTransform` statica di `AF.cpp` che `idAF::Load` passa a `idDeclAF::Finish` | `TD3AFJointResolver` (`AF.JointResolver`, `IAfJointResolver` sopra i giunti della posa `af_pose` di `TAnimator.CreateAnimFrame`) |
| `idAF` (`Load`, `LoadBody`, `LoadConstraint`, `AddBody`, `SetBase`, `Start`, `Stop`, `Rest`, `GetBounds`, `UpdateAnimation`, `GetPhysicsToVisualTransform`, `BodyForClipModelId`), `jointConversion_t` | `TD3AF` (`AF`), `TD3AFJointMod` (`AF.Types`) |
| `idAFBody` (`Init`, `SetDensity`, `SetFriction`, `SetBouncyness`, `SetClipMask`, `GetPointVelocity`) | `TD3AFBody` (`AF.Body`) |
| `idAFConstraint` e le sottoclassi `_BallAndSocketJoint`, `_UniversalJoint`, `_Hinge`, `_Fixed` | `TD3AFConstraint` (`AF.Constraint`) e `TD3AFConstraintBallAndSocket`, `...Universal`, `...Hinge`, `...Fixed` (`AF.Constraint.*`) |
| `idPhysics_AF` (corpi, vincoli, default della figura, `Evaluate`, `CheckForCollisions`, `CollisionImpulse`, `TestIfAtRest`, `Rest`, `Activate`, `PutToRest`, `Translate`, `Rotate`, `SetOrigin`, `SetAxis`, `GetImpactInfo`, `ApplyImpulse`) | `TD3PhysicsAF` (`Physics.AF`; `ID3Physics` e `ID3ImpactPhysics`) |
| `idAFEntity_Base::LoadAF`, `Spawn`, `Think`, `UpdateAnimationControllers`, `GetPhysicsToVisualTransform`; `idAFEntity_Generic::Spawn` e `Event_Activate` | `TD3AFEntityBase`, `TD3AFEntityGeneric` |
| `idEntity::UpdateAnimationControllers` (chiamata da `RunPhysics`, anche a fisica spenta) | `TD3Entity.UpdateAnimationControllers` (virtuale) |

- **(Superato dall'ondata 52: ora e' il port.)** **La fisica NON e' un port di `idPhysics_AF`**: il C++ (circa 8000 righe di `Physics_AF.cpp`) risolve i vincoli con alberi (`idAFTree`), una matrice fattorizzata e un LCP (`idLCP`, `idMatX`), che il repository non ha. Qui i corpi sono integrati come nell'originale (gravita', velocita' del passo successivo, attrito lineare e angolare, orientamento dalla rotazione della velocita' angolare), i vincoli sono risolti con **impulsi sequenziali** (16 giri, Baumgarte 0.2; scritto da zero per il repository, intestazione di `AF.Constraint`) e le collisioni sono `Motion` per corpo con l'impulso di `CollisionImpulse`. **Nessuna parita' col C++.** `SetupCollisionForBody` e' portato: un corpo tenuto al mondo da un vincolo non collide col modello del mondo.
- **Scostamenti dichiarati**: un impatto lento e' un contatto (l'impulso va al centro di massa, niente rimbalzo, la rotazione si smorza del 30%: senza vincoli di contatto un angolo del box farebbe dondolare il corpo); l'accelerazione per il riposo e' la variazione di velocita' sul passo (il riposo non guarda `noMoveTranslation`/`noMoveRotation`: un corpo che rimbalza si muoverebbe poco e andrebbe a riposo in aria); il giunto universale e' omocinetico come nell'originale (la rotazione attorno all'albero e' uguale nei due corpi) senza correggere la deriva della torsione; **nessun limite** (cono, piramide, cerniera: `coneLimit` dei lampadari e' ignorato), attrito dei giunti, ne' autocollisione.
- **Non portati**: `SetupPose`, `ChangePose`, `StartFromCurrentPose` (il ragdoll degli attori morti), `TestSolid`, `EntitiesTouchingAF`, vincoli di bind, `SaveState`/`LoadState`, `SetConstraintPosition`, `Save`/`Restore`, vincoli slider e spring (avviso e saltati), vincoli di contatto e `idAFTree`, `keepRunningPhysics`, il modello di combattimento (`SetCombatModel`), i suoni di rimbalzo, `init_velocityDelay`/`init_avelocityDelay` (la velocita' si da' subito), `idAFEntity_WithAttachedHead` e le altre sottoclassi.
- **Servizi**: `TD3AnimatedClasses.Declare` riceve `ID3ArticulatedFigures` e `ID3GravityCVar`; senza le dichiarazioni (il rig dei test, per esempio) un `idAFEntity_Generic` resta fermo con l'avviso `no declarations of articulated figures`. Come nel C++ una figura che non si carica (file mancante, nessun corpo sul giunto `origin`, modello o animazione `af_pose` mancante) e' un **errore del gioco** (`Couldn't load af file on entity`), non un avviso.
- **Chi possiede cosa**: `TD3AF` (membro dell'entita', come `idAF`) possiede la fisica; l'entita' la tiene anche come `ID3Physics` (`SetPhysics`) e la lascia nel suo distruttore. `TD3PhysicsAF` possiede corpi (con i clip model) e vincoli.
- **Misurato in `mars_city1`** (Win32 e Win64, 600 fotogrammi): avvisi del riepilogo 9 -> 0 (restano le tre righe `has no AAS file`), entita' 2055, nessun `runaway loop` ne' script fermato, circa 10 s di CPU. I cinque lampadari/altalene (`kitchen_swing*`, `env_swinglight_*`) pendono fermi (a riposo dopo circa 150 ms), i gib `spine` e `leftarm` cadono e vanno a riposo; **`torso` e `leftleg` restano sul pavimento ma non vanno mai a riposo** (senza vincoli di contatto i tre corpi sul pavimento tremano: velocita' alte con posizioni ferme).
- **Resta da fare per il resto** (LCP, alberi, contatti con attrito, limiti, autocollisione e attrito dei giunti fatti nell'ondata 52): LCP e alberi di vincoli (ragdoll dei morti che si accasciano in modo stabile, contatti con attrito), limiti (cono/piramide/cerniera), autocollisione, attrito dei giunti, slider e spring (`env_cranegame`, ecc.), `StartFromCurrentPose` per `idActor`, vincoli di bind, `SetConstraintPosition`, salvataggio dello stato dei corpi.
- Test: `D3Game.PhysicsAF` (8, progetto `Tests.D3Host`: caduta e riposo, giunto sferico, pendolo appeso al mondo, cerniera, giunto universale, riposo e impulso, `Translate` dei vincoli del mondo, id dei corpi) e `D3Game.Animated` (la figura `test_figure` sul cubo md5: due corpi, due clip model). D3Host 421, D3Game 124, verdi a Win32 e Win64; **nessuna parita' col C++**.

**Ondata 52**: il solutore dell'ondata 51 (impulsi sequenziali scritti da zero) e' sostituito dal **port di `idPhysics_AF`**: alberi di vincoli primari, vincoli ausiliari risolti con l'LCP, contatti con attrito, limiti, riposo come nel C++. Licenza: tutte le unit `AF.*` e `Physics.AF` derivano da `Physics_AF.cpp` (GPL v3 o successiva con gli Additional Terms) salvo `AF.Constraint.Host.Intf` (GPL v2 o successiva).

| C++ | Pascal |
|---|---|
| `idAFBody` (due stati `current`/`next` con velocita' e forza esterna spaziali, `saved`, `atRest*`, le variabili del solutore, `SetDensity` con `CENTER_OF_MASS_EPSILON` 1e-4, direzioni di attrito e motore di contatto, `AddForce`, `InverseWorldSpatialInertiaMultiply`) | `TD3AFBody` (`AF.Body`; `TD3AFBodyState` in `AF.Types`) |
| `idAFConstraint` (J1, J2, c1, c2, lo, hi, e, `boxConstraint`, `boxIndex`, invI, J, s, lm, `firstIndex`, flag) | `TD3AFConstraint` (`AF.Constraint`) |
| `_Fixed`, `_BallAndSocketJoint`, `_UniversalJoint`, `_Hinge` con `Evaluate`, `ApplyFriction`, limiti e attrito | `AF.Constraint.Fixed`, `.BallAndSocket`, `.Universal`, `.Hinge` |
| `_BallAndSocketJointFriction`, `_UniversalJointFriction`, `_HingeFriction` | `AF.Constraint.BallAndSocketFriction`, `.UniversalFriction`, `.HingeFriction` |
| `_Contact`, `_ContactFriction` | `AF.Constraint.Contact`, `.ContactFriction` |
| `_ConeLimit`, `_PyramidLimit` | `AF.Constraint.ConeLimit`, `.PyramidLimit` |
| `idAFTree` (`Factor`, `Solve`, `Response`, `CalculateForces`, `SetMaxSubTreeAuxiliaryIndex`, `SortBodies`) | `TD3AFTree` (`AF.Tree`) |
| `idPhysics_AF` (`Evaluate` riga per riga, `BuildTrees`, `EvaluateContacts`, `SetupContactConstraints`, `EvaluateConstraints`, `EvaluateBodies`, `ApplyFriction` con le "dent", `PrimaryFactor`, `PrimaryForces`, `AuxiliaryForces` con `idLCP_Symmetric`, `Evolve` con i limiti di velocita', `VerifyContactConstraints`, `CheckForCollisions`, `SetupCollisionForBody`, `CollisionImpulse`, `ApplyCollisions`, `TestIfAtRest` con `noMoveTime`, `Rest`, `Activate` che aggiunge la gravita', `ApplyImpulse` con la soglia di 500, `AddForce`, i contatti e le entita' di contatto di `idPhysics_Base`) | `TD3PhysicsAF` (`Physics.AF`; anche `ID3AFConstraintHost`) |
| i cvar `af_*` letti dal solutore | `TD3AFSettings` (`AF.Types`, i default di `SysCvar.cpp`; `TD3PhysicsAF.Settings`) |
| `idAF::LoadConstraint` (limiti a cono e piramide, limite della cerniera, attrito), `LoadBody` (direzioni, avviso di `SetDensity`) | `TD3AF` |

- **Friend del C++**: le variabili del solutore sono campi pubblici di `TD3AFBody` e `TD3AFConstraint`; i legami del corpo all'albero (`PrimaryConstraint`, `Constraints`, `Tree`) sono `TObject` perche' l'unit dei vincoli usa quella dei corpi. Le frizioni dei giunti e del contatto ricevono da `Add` cio' che leggevano dal giunto (`GetFriction * lm.Length`, alberi, assi, punto e normale), per non avere due unit che si usano a vicenda. I vincoli tengono la fisica come interfaccia `[unsafe]` (la fisica li possiede).
- **Proprieta'**: la fisica possiede corpi (con i clip model), vincoli, alberi e il pool dei contatti; i limiti e le frizioni appartengono al loro giunto, la frizione del contatto al contatto; la lista dei vincoli del fotogramma non possiede nulla.
- **Comportamento del C++ da conoscere** (conservato): una figura appena creata e' ferma finche' `PutToRest` + `Activate` non aggiungono la gravita' (lo fa `idAFEntity_Generic::Spawn`; senza, il primo passo la mette a riposo); `CollisionImpulse` non spinge il corpo della figura, solo l'altra entita' (i contatti del passo dopo lo fermano); i contatti si cercano **2 unita' avanti** (`CONTACT_EPSILON` commentato nell'originale), quindi un corpo si ferma tra 0 e 2 unita' sopra il pavimento; la morbidezza dei limiti (`LIMIT_LCP_EPSILON` 1e-4) e' grande per un corpo pesante; `SetLinearVelocity`/`SetAngularVelocity` cambiano **un** corpo (la base per default, come `Event_Activate`); dopo ogni passo i clip model della figura sono disabilitati se c'e' l'autocollisione (`DisableClip` di `Evaluate`) e li riabilita `TD3Entity.RunPhysics` (come `idEntity::RunPhysics`, per le parti non `solidForTeam`); `ForceBodyId` qui rinumera anche i clip model (il C++ no: nel caricamento la base e' sempre il primo corpo, quindi non cambia nulla).
- **Scostamenti**: `IsOutsideWorld` avvisa una volta (il C++ a ogni passo, ma poi la figura riposa); un errore della matrice non sparsa e' un'eccezione (irraggiungibile: il centro di massa e' sempre azzerato); `GetAngle` di una cerniera al mondo da' 0 (il C++ dereferenzia nil); senza fisica un vincolo usa i default dei cvar.
- **Non portati**: `_Slider`, `_Spring`, `_CylindricalJoint`, `_Line`, `_Plane`, `_HingeSteering`, `_Suspension` (slider e spring restano saltati con l'avviso), il corpo master (`SetMaster`, `masterBody`: `GetMasterBody` da' nil), le velocita' di spinta (`SetPushed`), `SaveState`/`RestoreState`, `DeleteBody`/`DeleteConstraint`, `ClipTranslation`/`ClipRotation`, `GetForce`, `DebugDraw`, i tempi, `Save`/`Restore`, gli snapshot; in `idAF`: `StartFromCurrentPose`/`SetupPose`/`ChangePose` e `TestSolid` (fatti nell'ondata 53), vincoli di bind, `SetConstraintPosition`. `TD3AFSettings` ha i default di `SysCvar.cpp` e non e' collegato ai cvar veri (`TD3GameCVars`).
- **Misurato in `mars_city1`** (Win32 e Win64, 600 fotogrammi, diagnostica temporanea poi tolta): avvisi 0, nessun `runaway loop`, circa 10 s. Lampadari e altalene (`kitchen_swing*`, `env_swinglight_*`, un albero ciascuno) sono a riposo dal primo passo (appesi fermi, come nel C++); i gib: `leftarm` a riposo a 0,48 s, `spine` a 0,70 s, **`torso` a 2,32 s (2,05 s a Win64), `leftleg` a 3,07 s** (con 2-5 contatti col pavimento; prima non andavano mai a riposo). Nessun LCP fallito.
- **Test**: `D3Game.PhysicsAF` 15 (progetto `Tests.D3Host`): i corpi delle prove partono come `idAFEntity_Generic` (`PutToRest` + `Activate`); attese cambiate rispetto all'ondata 51: l'altezza di riposo e' tra 8 e 10 (i 2 di contatto), l'impulso di 100 non sveglia piu' la figura (soglia di 500, provato), la prova usa 1000. Nuovi: velocita' nulle e riposo che dura con i contatti, scatola su uno spigolo, attrito che ferma lo scivolamento, limite a cono, a piramide e della cerniera (corpi leggeri), anello di tre corpi (2 vincoli primari, uno ausiliario, un albero). **Nessuna parita' col C++** (nessun harness: i corpi del gioco vogliono clip, collisione e LCP veri; l'LCP ha la sua parita' in `Framework\Matematica\MathCore`).

**Ondata 53**: i cadaveri dei personaggi (il ragdoll di `idActor`).

| C++ | Pascal |
|---|---|
| `idAF::SetupPose`, `ChangePose`, `StartFromCurrentPose`, `TestSolid`, `poseTime` | `TD3AF` (`AF`; `af_testSolid` e' `TD3AFSettings.TestSolid`) |
| `af.SetAnimator` + `af.Load` senza `Start` | `TD3AFEntityBase.CanLoadFigure`/`LoadFigure`; `LoadAF` ora virtuale |
| `idActor::LoadAF` (chiave `ragdoll`), `StartRagdoll`, `StopRagdoll`, `RemoveAttachments`, `Damage`, la parte di `Pain` sulla figura, `SetState( function )`, `UpdateAnimationControllers`, la figura in `GetPhysicsToVisualTransform` | `TD3Actor` (`Ragdoll` da' la figura); `TD3ActorScript.SetState`, `DoneProcessing` |
| `idAI::Killed`, `Event_Kill`/`Event_RealKill` (`kill`, `<kill>`), `Event_BecomeRagdoll`, `Event_StopRagdoll`, `Event_WaitAction`, `Event_StopThinking` | `TD3AI` (`Killed`, `RealKill`, `StopThinking`, `SpawnDrops`), `TD3AIEvents` |
| `Cmd_Damage_f` (`damage <entita'> <danno>`) | `TD3DamageCommand` (`SysCmds.Damage`), registrato da `TD3EngineSteps` (`IdTech4\Doom3`) |

Licenza: tutte le parti nuove derivano da `AF.cpp`, `Actor.cpp`, `ai/AI.cpp`, `ai/AI_events.cpp`, `SysCmds.cpp` (GPL v3 o successiva con gli Additional Terms; `SysCmds.Damage` ha la stessa intestazione); i test sono GPL v2 o successiva.

- **Servizi**: `TD3AIClasses.Declare` riceve ora `ID3ArticulatedFigures` (ultimo parametro, facoltativo; il composition root lo da'). Senza, un attore con la chiave `ragdoll` avvisa `no declarations of articulated figures` e resta senza figura. Una figura che non si carica e' un avviso (come nel C++, `idActor::LoadAF` restituisce falso), non un errore come per `idAFEntity_Base`.
- **Ordine allo spawn**: `LoadAF` subito dopo le chiavi di `idActor::Spawn`, prima della posa `ik_pose` e degli allegati (come nel C++). `af.Load` cerca `af_pose` e quindi **estrae un numero del gioco** se ci sono varianti: la sequenza casuale cambia per gli attori con `ragdoll` (in `mars_city1` i tre `char_sentry`, gli altri personaggi non hanno la chiave).
- **La morte**: `TD3Entity.Killed( danno )` non ha ne' inflictor ne' attacker: `AI_SPECIAL_DAMAGE` e' 0, nessuno e' avvisato (`AlertAI`), i bersagli sono attivati da nessuno, `AddAIKill` non c'e'. `StartRagdoll` spegne il clip del corpo del mostro, chiama `UpdateModelTransform` (per avere la posa di dove l'entita' e' disegnata) e poi `StartFromCurrentPose`; aggiornare il modello e presentarlo lo fa l'attore (metodi protetti). Poi rampa del tempo e attriti `ragdoll_*` come nel C++. Il pensiero da morto e' quello che c'era (`DeadMove`, che fa girare la fisica della figura).
- **Comportamento del C++ conservato**: una figura che parte senza essere mai stata a riposo (attore ucciso in un colpo, senza dolore prima, senza `velocityTime`) non riceve la gravita' da `Activate` e con velocita' nulla il primo passo la mette a riposo dove e' (`TestIfAtRest`): resta in aria se era in aria. Il dolore (`Pain` -> `af.Rest`), `kill` (`Event_RealKill` -> `af.Rest`) o `velocityTime` (`PutToRest`) la fanno cadere. Il test `DovrebbeFermarsiSubitoSenzaRiposoPrima` lo fissa.
- **`stopThinking`**: ferma il thread dello script dell'attore (il C++ quello che chiama l'evento, che negli script e' lo stesso).
- **Non portati**: i gib (`Gib`/`SpawnGibs`: con le condizioni del C++ un avviso la prima volta; in `mars_city1` nessun personaggio ha `gib`), `idMoveableItem::DropItems` e `idAFEntity_Base::DropAFs`, i gruppi di danno (`GetDamageForLocation`), `DamageFeedback`, `model_death` solo in parte (suono, parametro di shader, `SetModel`; non velocita', riposo e impatti della fisica del mostro), `af_push_moveables`, `UseFlyMove`, `TestSolid` non stampa il `DWarning`, `net_allowCheats`. Restano non portati (ondata 52): vincoli slider/spring/steering/suspension, bind a un master, velocita' di spinta, `SaveState`/`RestoreState`.
- **Misurato in `mars_city1`** (600 fotogrammi; prima delle modifiche: entita' 2055, avvisi 0): senza uccisioni 2055 entita', 0 avvisi, nessun `runaway loop`, 12 s a Win32 e 13 s a Win64. Con `+wait 100 +damage tim_char_sentry_1 310` (Win32, diagnostica temporanea poi tolta): la sentinella muore a 1,6 s con la figura attiva, i corpi scendono da z 212..243 a 211..225 (pavimento a 208), la base si sposta di circa 10 unita' e la figura e' **a riposo a 3,15 s** (poi l'attore smette di pensare: `stopThinking`); 0 avvisi dopo il port di `waitAction` e `stopThinking` (prima erano 2). Win64 (stessa diagnostica): stessa caduta con differenze di qualche centesimo nelle quote (base a 221,32, a Win32 221,29), a riposo tra 3,36 e 3,52 s (ultima stampa della figura attiva a 3,36 s; a Win32 a 3,04 s), 2055 entita', 0 avvisi. La sentinella cade anche uccisa in un colpo perche' la posa dell'animazione non soddisfa esattamente i vincoli e il solutore la muove; `damage` non da' impulsi (nel gioco vero i proiettili si').
- **Test** (progetto `Tests.D3Host`, `D3Game.Ragdoll`, 10, sul cubo md5 con `test_figure`): figura caricata e non avviata; senza chiave nessuna figura; alla morte la figura parte dalla posa (base sull'origine, braccio a 6 unita'), la fisica e' quella della figura, `MOVETYPE_DEAD`; dopo un dolore cade e va a riposo sul pavimento; `kill` uccide al fotogramma dopo e la figura cade; uccisa in un colpo resta ferma (sopra); con `velocityTime` 100 (`PutToRest`, `ChangePose`) uccisa in un colpo cade e va a riposo; due morti; morte senza figura; danno nullo che mette a riposo. D3Host 461, D3Game 161, verdi a Win32 e Win64; **nessuna parita' col C++**.

**Ondata 54**: le entita' nel mondo del suono (IdTech4\D3Sound, fase 7 del censimento).

| C++ | Pascal |
|---|---|
| `gameSoundWorld` | `TD3GameServices.SoundWorld`, `ID3EntityGame.GetSoundWorld` (nil: come prima) |
| `refSound.referenceSound`, `AllocSoundEmitter` in `StartSoundShader`, `UpdateSound`, `FreeSoundEmitter( true/false )`, `refSound.listenerId = entityNumber + 1` | `TD3Entity` (`WorldSoundEmitter`, `UpdateSound`, `SoundCurrentlyPlaying`; `StartOnEmitter` restituisce la durata e prende la diversita') |
| `ParseSpawnArgsToRefSound` (`s_mindistance`, `s_maxdistance`, `s_volume`, `s_shakes`, `s_soundClass`) | `TD3RefSound` (`ShaderParms`) |
| `gameSoundWorld->PlaceListener` di `idPlayerView::SingleView` | `TD3SoundListenerRunner` (`SoundListenerRunner`: decora il runner; occhio del giocatore a `pm_normalviewheight` 68 o la camera della cinematica; id del giocatore + 1) |
| `ClearAllSoundEmitters` di `LoadMap`/`MapShutdown` | `TD3GameLocal.MapClear` |

- **Senza mondo del suono nulla cambia** (rig, golden, test di prima): lo stato del gioco (`TD3SoundEmitter`) resta e
  lo tengono anche le entita' che suonano nel mondo; `SoundCurrentlyPlaying` chiede al mondo se c'e'.
- **Con il mondo** (`TD3GameComposition.Create(..., ASoundWorld)`, lo fa `Doom3`): `startSoundShader`/`startSound`
  restituiscono agli script la durata vera (il C++ lo fa: cambia i tempi degli script che aspettano un suono);
  un suono che non ripete finisce dopo la sua durata (luci e `speaker` lo vedono); la diversita' estratta e' la
  stessa di prima (stessa estrazione, ora usata); l'emettitore segue l'origine della fisica in `UpdateFromPhysics`
  (`UpdateVisuals` del C++); l'entita' distrutta libera l'emettitore dopo i suoni (`Free( false )`).
- **Scostamenti**: l'ascoltatore e' l'occhio fermo (niente bob, `viewBob`, inclinazioni), l'area ha il nome
  `Undefined` (niente HUD), senza giocatore non si colloca (i suoni non finiscono, come nel C++ prima della prima
  vista); `StartOnEmitter` (luce rotta, `idLight::On`) aggiorna l'emettitore prima del suono (il C++ di `Light.cpp`
  no: differenza solo se la luce si e' mossa).
- **Misurato in `mars_city1`** (Win32 e Win64, 600 fotogrammi, uguali): 2055 entita', avvisi 0 -> 1
  (`Couldn't load sound 'guisounds.wav' using default`: uno `s_shader` `guisounds` senza dichiarazione; il C++
  da' lo stesso avviso alla lettura dello shader implicito), 112 emettitori (105 in suono), 105 canali, 104 blocchi
  (103 con suono, picco 8192, al piu' 4 suoni in un blocco); uscite uguali a quelle di prima salvo le righe del suono e l'avviso (cartella di salvataggio nuova per ogni corsa). Tempi indicativi (una corsa, VM condivisa): Win32 da 9-11 s a 10-15 s, Win64 da 10-15 s a 15-16 s; causa probabile la decodifica intera di ogni OGG al primo suono.
- Test `D3Game.SoundWorld` (7, progetto `Tests.D3Host`); `TD3MapRig.Create` ha il parametro facoltativo del mondo.

**Ondata 55 (fase 8, prima fetta)**: il mondo di rendering (`IdTech4\D3Render`) e le porte che chiudono i portali.

| C++ | Pascal |
|---|---|
| `gameRenderWorld` | `TD3GameServices.RenderWorld` (`ID3RenderWorld`; nil = nessun cambiamento), `TD3GameLocal.RenderWorld`; lo crea `TD3GameComposition` sui file del gioco |
| `rw->InitFromMap( mapName )` di `idSessionLocal::ExecuteMapChange` | `TD3MapRunner.Populate` (dopo avere letto la `.map`, prima di `NewMap`); senza `.proc` un mondo di un'area e un messaggio |
| `gameRenderWorld->FindPortal`, `gameLocal.SetPortalState`, `GetPortalState` | `ID3GamePortals` (`Portals.Intf`), implementata da `TD3GameLocal`; un'entita' la chiede con `Supports` sul gioco |
| `idMover_Binary::Event_OpenPortal/ClosePortal`, `SetPortalState`, la chiusura all'arrivo in `pos1` e l'apertura di `GotoPosition2`/`Use_BinaryMover` | `TD3MoverBinary` (`OpenPortal`/`ClosePortal` virtuali, `AreaPortal`) |
| `idDoor::Spawn` (`areaPortal`, chiuso se non `start_open`), `idDoor::Event_OpenPortal/ClosePortal` | `TD3Door` |
| `idMover::Spawn` (`areaPortal`), `Event_OpenPortal/ClosePortal` | `TD3Mover` |
| `idGameLocal::SpreadLocations` (dopo `SpawnMapEntities`, oltre al passo `ID3MapSteps.SpreadLocations` dei rig), `LocationForPoint`, `locationEntities` | `TD3GameLocal.SpreadLocations`, `LocationForPoint` (nulla senza mondo di rendering) |
| `idLocationSeparatorEntity::Spawn` (portale entro 16 unita' dall'origine chiuso per i luoghi, avviso se non c'e') | `TD3LocationSeparator.SpawnClass` (senza mondo di rendering: nessun avviso) |
| `EV_Mover_OpenPortal`, `EV_Mover_ClosePortal` | `TD3EntityEvents.OpenPortal`/`ClosePortal` (**in coda**: la numerazione degli eventi di prima non cambia) |

- Licenza: le parti nuove di `MoverBinary`, `Door`, `Mover`, `Local`, `MapRunner` derivano da `Mover.cpp`, `Game_local.cpp`, `Session.cpp` (GPL v3 o successiva con gli Additional Terms); `Portals.Intf` e i test sono GPL v2 o successiva.
- **Non portati**: `SetAASAreaState` delle porte (lo stato delle aree AAS chiuse), il messaggio del portale ai client, `idVacuumSeparatorEntity`/`idVacuumEntity` e `idPVS` (fatti nell'ondata 56). Nessuno legge ancora `LocationForPoint` (nel C++ il giocatore, per il HUD).
- **Golden**: nessuna riga deve cambiare (i rig di parita' non hanno mondo di rendering: ogni portale e' 0).
- **Misurato in `mars_city1`** (Win32, 600 fotogrammi): uscita 0, 2055 entita', 0 avvisi, come prima; con una diagnostica temporanea (poi tolta) 20 porte su 41 trovano un portale (13 portali distinti, le porte doppie lo condividono).
- **Test**: `D3Game.Portals` (8, progetto `Tests.D3Host`, `TD3MapRig.Create( nil, True )` con un `.proc` di due aree): mondo caricato con la mappa, portale chiuso alla nascita, aperto quando la porta parte, richiuso all'arrivo in `pos1`, un'area senza `.proc`, un luogo per stanza con il separatore, due luoghi nelle stesse aree collegate (avviso), un separatore lontano dai portali (avviso); attesi ricavati a mano, **nessuna parita' col C++**.

**Ondata 56 (fase 8, seconda fetta)**: `idPVS`, la dormienza delle entita' dietro `g_dormancy` e le entita' del vuoto.

| C++ | Pascal |
|---|---|
| `idPVS` (`Init`, `Shutdown`, `GetPVSArea(s)`, `SetupCurrentPVS` x4, `MergeCurrentPVS`, `FreeCurrentPVS`, `InCurrentPVS` x4, `GetConnectedAreas`, `AllocCurrentPVS`); `pvsHandle_t`, `pvsType_t`, `MAX_CURRENT_PVS` | `TD3PVS` (`PVS`), `ID3PVS` (`PVS.Intf`), `TD3PVSHandle`/`TD3PVSType` (`PVS.Types`) |
| `CreatePVSData`, `FrontPortalPVS`, `FloodFrontPortalPVS_r`, `CopyPortalPVSToMightSee`, `CreatePassages`, `PassagePVS`, `FloodPassagePVS_r`, `AreaPVSFromPortalPVS` | `TD3PVSBuilder` (`PVS.Builder`) |
| `AddPassageBoundaries` | `TD3PVSPassageBoundaries` (`PVS.Passages`) |
| `idGameLocal::SetupPlayerPVS`, `FreePlayerPVS`, `InPlayerPVS`, `InPlayerConnectedArea` | `TD3GameDormancy` (`Dormancy`), `ID3GameDormancy` (`Dormancy.Intf`, quello che le entita' chiedono), `ID3DormancyControl` (`DormancyControl.Intf`, quello che il gioco chiama); `TD3GameServices.Dormancy` |
| `idEntity::DoDormantTests`, `CheckDormant`, `DormantBegin/End`, `UpdatePVSAreas`, `GetPVSAreas`, `Event_SetNeverDormant`, `fl.neverDormant/hasAwakened/isDormant`, `dormantStart` | `TD3Entity` (`CheckDormant`, `GetPVSAreas`, `SetNeverDormant`, `NeverDormant`, `IsDormant`, `DormantStart`), `TD3EntityDormancyEvents` |
| `idAI::Think` e `idMover_Periodic::Think` (`if ( CheckDormant() ) return;`), `idAI::Activate` (`dormantStart = 0`) | `TD3AI`, `TD3MoverPeriodic` |
| `idVacuumSeparatorEntity` (`Spawn`, `Event_Activate`), `idVacuumEntity::Spawn`, `gameLocal.vacuumAreaNum` | `TD3VacuumSeparator`, `TD3VacuumEntity`, `TD3GameLocal.GetVacuumAreaNum` (`ID3GamePortals` ha ora `PointInArea` e il vuoto) |

Licenza: le unit derivate da `Pvs.cpp`, `Entity.cpp`, `Game_local.cpp`, `Misc.cpp` (`PVS`, `PVS.Builder`, `PVS.Passages`, `Dormancy`, `Entity.DormancyEvents`, `VacuumSeparator`, `VacuumEntity`) sono **GPL v3 o successiva con gli Additional Terms**; `PVS.Types`, `PVS.Intf`, `Dormancy.Intf`, `DormancyControl.Intf`, `DormancyCVar.Intf` e i test sono GPL v2 o successiva. Si e' **riscritto leggendo** `game\Pvs.cpp` (portato, non riscritto da zero: stessi nomi, stesso ordine).

- **`g_dormancy` (0)**: non esiste nel C++ (li' la dormienza e' sempre accesa). Con 0 **non si fa la PVS** (`InitDormancy` di `TD3MapRunner.Populate` la scarta), non si stampa nulla e nessuna entita' va dormiente: l'uscita di `Doom3 -headless` e' quella di prima (mars_city1, 600 fotogrammi: 2055 entita', 1 avviso, 112 emettitori, uguale a Win32 e Win64). Con 1 la PVS si fa al caricamento della mappa (dopo `InitFromMap`) e si stampano le righe di `idPVS::Init` (passaggi, aree, portali, aree viste in media, byte) **senza la riga dei millisecondi** (cambierebbe a ogni corsa). Cambiare il cvar a mappa caricata non fa la PVS: serve ricaricare.
- **Portali**: il numero di portali e' quello di `GetPortal` per area (ogni portale conta due volte: mars_city1 ha 55 portali e `GetPortalCount` dice 110). Il `GetPortal` di D3Render copia i punti a ogni chiamata: `Init` legge a parte, una volta, (area di arrivo, handle) di ogni portale e `GetConnectedAreas` legge lo stato col handle (`GetPortalState`), non con `GetPortal`. `MAX_PASSAGE_BOUNDS` 128 e l'avviso `max passage boundaries.` ci sono.
- **Insiemi correnti**: al massimo 8 (`D3_MAX_CURRENT_PVS`); il nono e' `gameLocal.Error` (`ED3GameException`), come una maniglia con `h` sbagliato. Non e' un errore liberare due volte la stessa maniglia (il C++ guarda solo `h`). Senza aree (`Init` mai fatto) un insieme e' vuoto. `Init` con una sola area e nessun portale lascia le righe tutte a 1 (il C++ non le pulisce).
- **Il difetto di `GetClientPVS` e' conservato**: non passa `type` a `SetupCurrentPVS`, quindi `playerConnectedAreas` e `playerPVS` sono **lo stesso insieme** (normale: aree viste attraverso i portali aperti). Per l'entita' "area connessa" e "in PVS" sono la stessa domanda, e `hasAwakened` non cambia nulla (provato dal test sul portale chiuso: dormiente 3 secondi dopo la chiusura). Non e' un errore del port.
- **Aree dell'entita'**: `idEntity::UpdatePVSAreas` usa i limiti del render entity (`FromTransformedBounds`); qui non c'e' un render entity e si usano i **limiti assoluti della fisica** (`GetAbsBoundsMin/Max`), ricalcolati a ogni richiesta (niente `ClearPVSAreas`). Se sono piu' di 4 aree si rifa con l'origine +-64 e si tiene il massimo di 4, come nel C++.
- **Ciclo di vita delle maniglie del fotogramma**: `RunSingleFrame` fa `SetupPlayerPVS` (dopo l'aggiornamento del tempo, prima dell'ordinamento) e `FreePlayerPVS` in un `finally` dopo gli eventi; `SetupPlayerPVS` comincia comunque rilasciando quelle di un fotogramma interrotto (sono solo 8). La sorgente di un giocatore e' la camera della cinematica se c'e' (`GetClientPVS`), altrimenti lui; senza giocatori `playerPVS.i` e' -1 e **ogni entita' che puo' andare dormiente lo diventa dopo 3 secondi** (come nel C++).
- **Spawn**: `fl.neverDormant` dell'entita' e' il valore della chiave `neverDormant` (predefinito 0: la `true` del costruttore di `idEntity` e' sempre sovrascritta da `Spawn`); `dormantStart = time - DELAY_DORMANT_TIME + msec * 5` (un'entita' isolata si addormenta entro 5 fotogrammi dalla nascita). `setNeverDormant` (evento di script) mette il flag e azzera `dormantStart`.
- **Chi controlla la dormienza**: solo `idAI::Think` e `idMover_Periodic::Think` (i rotater, bobber, pendulum, riser). Il C++ lo chiede anche a due entita' di `Misc.cpp` (fumo e un'altra) non portate. `idAI::DormantBegin/End` (particelle e lista dei nemici) non fanno nulla: non esistono. `idAI::PlayCinematic` (che mette `neverDormant`) non e' portato.
- **Entita' del vuoto**: `idVacuumSeparatorEntity` chiude a `PS_BLOCK_AIR | PS_BLOCK_LOCATION` il portale entro 16 unita' (avviso se non c'e'; senza mondo di rendering e' solo un'entita'); `activate` lo riapre (`PS_BLOCK_NONE`). `idVacuumEntity` mette `vacuumAreaNum` (una seconda e' un avviso e non cambia nulla); nessuno lo legge ancora (il giocatore, per l'aria, non c'e'). Le dichiara il composition root (non `WorldClasses`).
- **Parita'**: sesto harness bcc32c `Tools\Verifica\255\Build-Harness-PVS.ps1` + `harness_pvs.cpp`: compila il vero `Pvs.h` e il vero `Pvs.cpp` (senza `DrawPVS`, `DrawCurrentPVS` e le funzioni di rete) sulla idlib di `Tools\Verifica\108`, con un mondo di rendering finto che risponde da un dump dei portali (area di arrivo e punti come bit). Tre scenari in `Tests\Data\D3PVS` (`rooms`: quattro stanze e tre portali; `zigzag`: cinque stanze con i portali a due estremi in giri alterni; `stairs`: lo stesso in verticale), dump (`scenarios`) e golden (`golden`) di 9-10 righe: righe stampate da `Init` (senza i millisecondi) e insieme di ogni area con `PVS_ALL_PORTALS_OPEN`. `TTestD3GamePVSParity` rifa il dump dal `.proc` con D3Render (`DD_D3PVS_WRITE_DUMPS` lo riscrive) e il risultato dalle classi Delphi: **zero differenze, a Win32 e Win64**. **mars_city1 vera** (56 aree, 110 lati di portale): il dump e le righe del Delphi si scrivono con `DD_D3PVS_MARS_FOLDER=<cartella>` (i dati sono commerciali: restano nel blocco appunti), il harness li rilegge con `-Dump`/`-Result`: **61 righe identiche** (aree viste in media 9, 527 coppie, 42 asimmetriche: la visibilita' dei passaggi **non e' simmetrica**). Il test su mars_city1 non lo afferma (nessun oracolo oltre al harness).
- **Test** (progetto `Tests.D3Host`): `D3Game.PVS` (15: la riga di ogni area, le cifre stampate, una mappa senza portali, aree attraverso i portali aperti, portale chiuso, `ALL_PORTALS_OPEN`, `CONNECTED_AREAS`, fuori mappa, scatola, unione, nono insieme, maniglie vecchie, bersagli, nessuna area, riavvio), `D3Game.PVS.Parity` (7), `D3Game.PVS.MarsCity` (1, salta senza dati), `D3Game.Dormancy` (9: cvar spento, cvar acceso, sveglio senza dormienza, dorme tagliato fuori, resta sveglio nella stessa area, si sveglia se il portale si apre e dorme di nuovo dopo 3 secondi, `neverDormant`, `SetNeverDormant`, senza giocatore), `D3Game.Vacuum` (7). D3Host 558, D3Game 161, D3Render 51 verdi a Win32 e Win64; `Doom3` Win32 e Win64 compilati senza avvisi nuovi.
- **Misurato in `mars_city1`** (Win32 e Win64, 600 fotogrammi, uguali): `g_dormancy 0` 2055 entita', 1 avviso, 112 emettitori (105 in suono), invariato; `g_dormancy 1`: 2055 entita', 1 avviso, la PVS (56 aree, 110 portali, 9 aree viste in media, 448 byte, 2 KB di passaggi) e **110 emettitori (102 in suono)**: alcuni personaggi e mover tagliati fuori dal giocatore vanno dormienti dopo 3 secondi. Tempo di una corsa invariato (11-14 s).
- **Non portato / da fare**: `CheckDormant` delle due classi di `Misc.cpp`, `DrawPVS`/`DrawCurrentPVS` (`g_showPVS`), `CheckAreasForPortalSky` e il portalSky di `SetupPlayerPVS` (sono di `d3xp`), `WritePVS`/`ReadPVS` (rete), `privateCameraView`, `idPlayer::GetPVSAreas` con i limiti del render entity, il filtro per area dei suoni dietro i portali chiusi, `SetAASAreaState` dei portali delle porte, e che il giocatore legga `vacuumAreaNum` per l'aria.

**Fase 8, quarta fetta (#255)**: `TD3GameComposition` crea il mondo di rendering con i materiali delle dichiarazioni
(`TD3RenderFactory.CreateDeclMaterials`, esposti come `RenderMaterials`) e con una pulizia delle superfici facoltativa
(ultimo parametro del costruttore, `ID3SurfaceCleanup`; nil = niente geometria, come prima). La da' `Doom3`
(`TD3EngineSteps`); i test e i rig non la passano. Solo composizione: nessuna entita' cambia comportamento, nessun golden
cambia (D3Host 558, D3Game 161 verdi a Win32 e Win64). Il `Present` di entita' e luci resta non portato: i numeri
del renderer nel riepilogo li fa la sonda di `IdTech4\Doom3`.

**Fase 8, quinta fetta (#255): il `Present` del gioco.**

| C++ | Pascal |
|---|---|
| `idEntity::Present`, `idLight::PresentLightDefChange`, la callback del modello di `idAnimatedEntity`, `ParseSpawnArgsToRenderEntity`/`ParseSpawnArgsToRenderLight` per cio' che il mondo legge | `TD3RenderPresenter` (`RenderPresenter`, GPL v3; `ID3FramePresenter` e `ID3RenderPresentation`, interfacce in `FramePresenter.Intf` e `RenderPresentation.Intf`) |
| la presentazione alla fine del pensiero, dopo il fotogramma | `TD3RenderPresentRunner` (`RenderPresentRunner`: decora `ID3GameRunner` e `ID3MapLoader`) |
| `renderModelManager->FindModel` di una mesh MD5 | `ID3RenderModels` (`RenderModels.Intf`; l'implementazione e' in `IdTech4\Doom3`, `TD3Md5RenderModels`) |

- **Come si attiva**: ultimo parametro di `TD3GameComposition.Create` (`ARenderModels`); nil (test e rig) = nessuna
  presentazione, tutto come prima. Con i modelli il composition root crea il presentatore (con i materiali del mondo)
  e mette il decoratore davanti a runner e loader; `Presenter` (`ID3RenderPresentation`) da' i conteggi.
- **Cosa presenta**: dopo ogni fotogramma, prima tutte le luci poi tutti i modelli (l'ordine delle maniglie della sonda
  della quarta fetta); una definizione si aggiunge la prima volta, si aggiorna quando i parametri cambiano (per un MD5
  quando l'animator fa un fotogramma nuovo), si libera quando l'entita' si nasconde, sparisce o un'altra prende il suo
  numero (spawn id). `LoadMap`/`UnloadMap` restituiscono prima tutte le definizioni.
- **Scostamenti dichiarati**: `TH_UPDATEVISUALS` non e' portato (si confrontano i parametri); l'animator fa il
  fotogramma di ogni entita' animata a ogni fotogramma (l'originale solo per quelle in vista: `CreateFrame` ha una cache
  per tempo e nessun effetto sul gioco: entita', avvisi, emettitori di mars_city1 invariati); il giocatore e i modelli
  che non sono del `.proc` o MD5 (LWO, ASE, particelle: 562 in mars_city1) non sono presentati.
- **Misurato** (mars_city1, 600 fotogrammi, Win32 e Win64): 459 luci puntiformi, 6 proiettate, 420 modelli del
  `.proc`, 64 MD5; 484 entita' aggiunte, 21232 aggiornamenti a Win32 e 21215 a Win64 (i parametri si confrontano bit
  per bit: qualche trasformato differisce nell'ultimo bit tra x87 e SSE e conta come cambiato; causa non verificata
  entita' per entita'; il frontend da' gli stessi numeri), 465 luci aggiunte, nessuna liberata. Senza le proiettate
  il frontend da' gli stessi numeri della sonda (vedi `IdTech4\Doom3\README.md`).
- **Test**: `D3Game.RenderPresentRunner` (3, progetto `Tests.D3Host`: ordine fotogramma-presentazione e restituzione
  prima di caricare e scaricare, su finti). Il presentatore stesso e' provato solo da `Doom3 -headless` con i dati veri
  (serve un gioco con mappa, animator e mondo con il `.proc`): nessuna parita' col C++.

**Fase 8, sesta fetta (#255)**: `TD3RenderPresenter` presenta anche la chiave `skin` dell'entita'
(`TD3RenderEntityParms.CustomSkin`, come `ParseSpawnArgsToRenderEntity`; non la skin predefinita della `modelDef`, ne'
`customShader`), la confronta in `SameModel` e la conta (`TD3RenderPresentStats.SkinnedModels`: 5 in mars_city1). Il
mondo la applica con `R_RemapShaderBySkin` (`IdTech4\D3Render`). Nessun golden cambia; D3Game 161 e D3Host 561 verdi a
Win32 e Win64.

**Fase 8, settima fetta (#255)**: `TD3RenderPresenter` presenta anche le chiavi `gui`, `gui2`, `gui3` dell'entita' (`TD3RenderEntityParms.Guis`, per nome: `idEntity::Spawn` le da' a `renderEntity.gui`) e le confronta in `SameModel`; il mondo decide la gui di ogni superficie disegnata (`IdTech4\D3Render`). Le decalcomanie e gli overlay del mondo (`ID3RenderDecals`) hanno un chiamante nel gioco dall'ottava fetta (sotto). Nessun golden cambia.

**Fase 8, ottava fetta (#255): il gioco che proietta.**

| C++ | Pascal |
|---|---|
| la geometria di `idGameLocal::ProjectDecal` (assi girati di `SinCos16`, quadrato con s e t, origine della proiezione, `depth * 0.5`) e di `idEntity::ProjectOverlay` (piani delle coordinate di texture nello spazio dell'entita') | `TD3DecalWinding` (`DecalWinding`, GPL v3, classe pura) |
| `idGameLocal::ProjectDecal`, `idEntity::ProjectOverlay` | `TD3GameLocal.ProjectDecal`, `TD3GameLocal.ProjectOverlay` (anche in `ID3EntityGame`) |
| `modelDefHandle` e `renderEntity` dell'entita' | `ID3EntityRenderModels` (`EntityRenderModels.Intf`, GPL v2), implementata da `TD3RenderPresenter`; `TD3GameLocal.EntityRenderModels` la riceve dal composition root |

- **Sequenza casuale invariata**: `ProjectDecal` estrae `RandomFloat` solo se l'angolo e' 0, anche senza mondo di
  rendering (come prima facevano `TD3FuncSplat` e `TD3EntityFx` da soli: l'estrazione si e' spostata, non duplicata);
  `ProjectOverlay` estrae solo dopo i due controlli (definizione dell'entita', modello fatto per cambio). `g_decals` e'
  sempre acceso. Nessun golden cambia; `Doom3 -headless` su mars_city1 da' gli stessi numeri di prima (21232/21215
  aggiornamenti a Win32/Win64).
- **Chiamanti**: `TD3FuncSplat.EventSplat` (`GetAxis()[2]`, `splatDistance`, `splatSize`, `splatAngle`) e
  `TD3EntityFx.PerformAction` `FX_DECAL` (la gravita' della fisica statica, cioe' giu', profondita' 8, `size` dell'azione).
  `ProjectOverlay` non aveva chiamanti: dalla nona fetta (in fondo) lo chiamano `AddDamageEffect` e i proiettili
  (`idAFEntity_WithAttachedHead::ProjectOverlay` resta non portato). Il `UpdateVisuals` dopo l'overlay e' il confronto dei parametri del presentatore (un
  overlay su un modello che non cambia si vede solo quando l'istantanea si rifa, come nel mondo).
- **Camere remote**: il presentatore da' `remoteRenderView` alle entita' con `cameraTarget` (occhio e assi della fisica
  del bersaglio, fov 120, tempo del gioco; `SameRemoteView` aggiorna la definizione quando la camera si muove).
  Scostamenti: a ogni fotogramma (l'originale solo con l'entita' nel PVS del giocatore); `Event_UpdateCameraTarget`
  (la mira a un `target_null`, che gira anche l'entita') non e' portato. mars_city1 non ha `cameraTarget`.
- **Numeri su mars_city1**: in 600 fotogrammi il gioco proietta **0 decalcomanie e 0 overlay** (la mappa non ha
  `func_splat`; nessuno dei 9 `func_fx` fa una decalcomania in quel tempo); la riga `render decals` di `Doom3
  -headless` lo dice. La geometria del gioco sui dati veri e' provata dal test `MarsCityFrontend` di `D3Render`.
- **Test** (progetto `Tests.D3Host`, 569): `D3Game.DecalWinding` (4, attesi ricavati a mano con le approssimazioni di
  `SinCos16` e `InvSqrt` nella tolleranza), `D3Game.GameDecals` (4: decalcomania del gioco su un muro del mondo, una
  sola estrazione quando l'angolo manca, nessuna estrazione senza modello fatto per cambio, overlay sul modello
  dell'entita'). Nessuna parita' col C++.

**Fase 8, nona fetta (#255): gli effetti del danno e i proiettili che proiettano.**

| C++ | Pascal |
|---|---|
| `idEntity::AddDamageEffect`, `idAnimatedEntity::AddDamageEffect` e `AddLocalDamageEffect`, `idGameLocal::BloodSplat`, `idProjectile::DefaultDamageEffect` | `TD3DamageEffects` (`DamageEffects`, GPL v3; contratto `ID3DamageEffects`, `ID3DamageEffectGame` e il record `TD3DamageEffectTarget` in `DamageEffect.Intf`, GPL v2) |
| `idGameLocal::sufaceTypeNames`, `idMaterial::GetSurfaceType`, `SURF_NOIMPACT` | `TD3SurfaceTypes` (`SurfaceTypes`); il materiale della collisione porta ora i flag di superficie (`TCollisionMaterial.SurfaceFlags`, riempito da `TD3MaterialCatalog`) |
| i virtuali `AddDamageEffect` e `ProjectOverlay` di `idEntity`, `idAnimatedEntity`, `idActor` (la squadra legata che sanguina), `idAFAttachment` (il corpo, sul giunto dell'allegato) | metodi virtuali di `TD3Entity`, `TD3AnimatedEntity`, `TD3Actor`, `TD3AFAttachment`; `DamageEffectTarget` (protetto) da' l'entita' come la vedono gli effetti |
| `idProjectile` (`Spawn`, `Create`, `Launch`, `Think`, `Collide`, `AddDefaultDamageEffect`, `Killed`, `Fizzle`, `Explode`, gli eventi `<explode>`, `<fizzle>`, `<radiusdmg>`, `getProjectileState`, `<touch>`) | `TD3Projectile` (`Projectile`, GPL v3), sul corpo rigido `TD3PhysicsRigidBody`, dichiarato da `TD3GameComposition` |

- **Chi proietta**: `Collide` di un proiettile con `impact_damage_effect` chiama `AddDamageEffect` dell'entita' colpita se ha `bleed`, altrimenti `DefaultDamageEffect` (suono e decalcomania del tipo di superficie: `ProjectDecal`); un'entita' animata colpita sul clip model di un giunto proietta il suo overlay (`ProjectOverlay`) e lo schizzo di sangue sulle superfici vicine (`BloodSplat`: traccia di un quadrato con `idClip::Translation`, poi `ProjectDecal`). `g_decals` e `g_bloodEffects` sono accesi.
- **Nessuno lancia proiettili**: non ci sono `idWeapon` ne' gli eventi `createMissile`/`launchMissile` di `idAI` (`AI.pas`: "no projectile"); `CreateProjectile` e `Launch` li chiamano solo i test. In `Doom3 -headless` su mars_city1 la riga `render decals` resta 0 decalcomanie e 0 overlay (provato a Win32 e Win64, numeri uguali alla base della stessa piattaforma: cambia solo la riga delle classi, 70 invece di 69; la differenza tra le due piattaforme, 21232 aggiornamenti a Win32 e 21215 a Win64, c'era gia'; la riga `Unknown command 's_restart'` della base a Win32 e' della prima esecuzione nella cartella di salvataggio, non del codice).
- **Parita' sul C++ vero** (`Tools\Verifica\255\Build-Harness-Damage.ps1` + `harness_damage.cpp`, ricetta della 108 come le decalcomanie, cartelle `%TEMP%\dd255damage*`): i corpi veri di `idEntity::AddDamageEffect`, `idEntity::ProjectOverlay`, `idAnimatedEntity::AddDamageEffect` (senza il messaggio del server), `AddLocalDamageEffect`, `idActor::GetDefaultSurfaceType`, `idGameLocal::ProjectDecal` e `BloodSplat`, `idProjectile::DefaultDamageEffect`, con `idDict`, `idRandom`, `idJointMat` e `idTraceModel` veri; 3 scenari in `Tests\Data\D3Game\damage` (300 righe: suoni, overlay con i piani di `ProjectOverlay`, decalcomanie con il winding, tracce dello schizzo, ferite che sanguinano, seme del generatore dopo ogni chiamata). `TTestD3GameDamageEffectsParity` (progetto `Tests.D3Game`) rifa gli scenari con `TD3DamageEffects` e `TD3DecalWinding`: **zero differenze, nessuna tolleranza, a Win32 e Win64**. Cosi' anche la geometria di `TD3DecalWinding` (ottava fetta, prima senza parita') e' provata bit per bit sul C++.
- **Differenze dichiarate**: una collisione senza materiale e' il tipo `none` in `AddDamageEffect`/`AddLocalDamageEffect` (il C++ legge un puntatore nullo); un giunto che l'entita' non ha non da' effetto; le ferite che sanguinano (`damageEffect_t` di `smoke_wound_*`) non si tengono (nel sorgente `UpdateDamageEffects` le libera soltanto: non si disegnano mai); i giunti sono quelli dell'animator al tempo del gioco (`renderEntity.joints` e' l'ultimo fotogramma presentato); `Damage` ha la firma ridotta (nessun inflittore, attaccante, direzione ne' giunto: il moltiplicatore dei colpi del giocatore e i power up non ci sono).
- **Non portato di `idProjectile`**: la luce del proiettile e dell'esplosione (solo i tempi e `BecomeActive( TH_THINK )`), il fumo (si estrae il numero di `EmitSmoke`, nulla si emette), il propulsore (`idForce_Constant`), il danno ad area (`idGameLocal::RadiusDamage`), i detriti (`idDebris`), l'allarme dell'IA, il noclip del giocatore, le porte aperte in multiplayer, il volume del rimbalzo, la rete, `idGuidedProjectile`, `idSoulCubeMissile`, `idBFGProjectile`. Il modello di combattimento (`CONTENTS_RENDERMODEL` degli attori) non e' portato: un proiettile con la maschera del C++ (`MASK_SHOT_RENDERMODEL`) non colpisce gli attori.
- **Composizione**: `TD3DamageEffects` lo crea `TD3GameComposition` (e `TD3MapRig` nei test) e lo da' al gioco con `TD3GameLocal.DamageEffects`; senza (`TD3GameRig` dei test di parita' del gioco) colpi e proiettili non lasciano effetti.
- **Test**: `Tests.D3Game` 173 (+9: 3 di parita', 5 di `SurfaceTypes`, 1 del catalogo dei materiali), `Tests.D3Host` 577 (+8 di `Projectile` sulla mappa del rig: esplode sul pavimento e proietta la decalcomania, senza `impact_damage_effect` non proietta, rimbalza senza `detonate_on_world`, miccia che esplode e che si spegne, `Killed`, massa nulla, e il mondo con `bleed` che prende la ferita: `Collide` arriva a `ProjectOverlay` con la presentazione finta di `GameDecals`), `Tests.Collision` invariato (161, 158 passati e 3 saltati come prima); tutti verdi a Win32 e Win64. `idActor::ProjectOverlay` sulla squadra e `idAFAttachment::AddDamageEffect` non hanno un test (servono un attore con testa e un modello).

### Combattimento (2026-12-19, #255): missili dell'IA, fuoco di `idWeapon`, comando `script`

| C++ | Pascal |
|---|---|
| il blocco del proiettile di `idAI::Spawn`, `CreateProjectileClipModel`, `GetAimDir`, `BeginAttack`, `EndAttack`, `CreateProjectile`, `RemoveProjectile`, `LaunchProjectile`, `GetMuzzle`, `TriggerWeaponEffects` (`ai\AI.cpp`); `Event_CreateMissile`, `Event_LaunchMissile`, `Event_MuzzleFlash` (`ai\AI_events.cpp`) | `TD3AIMissile` (`AI.Missile`; `TD3AI.Missile`, nil in un mondo che non e' un gioco) |
| `ballistics_t`, `Ballistics`, `HeightForTrajectory`, `idAI::TestTrajectory`, `idAI::PredictTrajectory` (`ai\AI_pathing.cpp`) | `TD3AITrajectory` (`AI.Trajectory`) |
| le righe `EVENT` di `createMissile`, `attackMissile`, `fireMissileAtTarget`, `launchMissile`, `muzzleFlash`, `attackBegin`, `attackEnd` | `TD3AIMissileEvents` (`AI.MissileEvents`, dichiarato da `TD3AIClasses`) |
| cio' che i colpi chiedono al gioco, a chi spara e al proiettile | `ID3ShotWorld`, `ID3MissileShooter`, `ID3MissileProjectile`, `TD3ShotTrace`, `TD3AimTarget` (`Missile.Intf`); adattatori `TD3GameShotWorld` (`ShotWorld`: `GetTraceEntity`, `GetAIAimTargets`), `TD3ActorShooter` (`ActorShooter`: anche `idPhysics_Actor::SetClipModelAxis`), `TD3ProjectileHandle` (`ProjectileHandle`, un `idEntityPtr`) |
| `idGuidedProjectile`, `idSoulCubeMissile`, `idBFGProjectile` (solo la gerarchia) | `TD3ProjectileClasses` (`Projectile.Classes`) |
| le chiavi di `idWeapon::GetWeaponDef` lette dal fuoco, `GetGlobalJointTransform`, `SetPushVelocity`, `AmmoInClip`, `ClipSize`, `Event_UseAmmo`, `Event_AddToClip`, `Event_AmmoAvailable`, `Event_TotalAmmoCount`, `Event_LaunchProjectiles` (giocatore singolo) | `TD3WeaponFire` (`Weapon.Fire`), contratto `ID3WeaponHost` (`Weapon.Intf`) |
| `idInventory::HasAmmo( ammo_t, int )`, `UseAmmo` | `TD3Inventory.HasAmmo`, `UseAmmo` (e `SetAmmoCount`) |
| `Cmd_Script_f` | `TD3ScriptCommand` (`SysCmds.Script`), registrato da `TD3EngineSteps` (`IdTech4\Doom3`) |
| (contatori per il riepilogo) | `ID3ProjectileStats` (`ProjectileStats.Intf`), `TD3ProjectileStats`: `TD3Projectile` conta `Launch`, `Explode`, `Fizzle`; `TD3GameComposition.ProjectileStats` |

Licenza: `AI.Missile`, `AI.Trajectory`, `AI.MissileEvents`, `ShotWorld`, `ActorShooter`, `Projectile.Classes`, `Weapon.Fire`, `SysCmds.Script` e le parti nuove di `Inventory` derivano dal sorgente di Doom 3 (GPL v3 o successiva con gli Additional Terms); `Missile.Intf`, `Weapon.Intf`, `ProjectileHandle`, `ProjectileStats(.Intf)` e i test sono GPL v2 o successiva.

- **Ordine delle estrazioni**: ogni chiamata al generatore e' un'istruzione a se' con una variabile locale (a 32 e a 64 bit gli argomenti si valutano in ordine opposto). Nell'IA il primo proiettile nasce **prima** del ciclo della dispersione (le sue estrazioni di spawn vengono prima di `ang`/`spin`), nell'arma **dentro** il ciclo, dopo `ang` e `spin`; l'arma estrae prima `CRandomFloat` per `SHADERPARM_DIVERSITY`, l'IA estrae `CRandomFloat` in `TriggerWeaponEffects` (`g_muzzleFlash` acceso) dopo il lancio.
- **Spawn dell'IA**: con `def_projectile` il proiettile nasce una volta per misurarne il raggio e viene cancellato (consuma un numero di entita' e uno spawn id, come nel C++). Su `mars_city1` (600 fotogrammi, riepilogo intero confrontato riga per riga con l'eseguibile di `f92abdb59`, Win32 e Win64) cambiano solo la riga delle classi (70 -> 73: le tre sottoclassi del proiettile) e la riga nuova `projectiles`; entita', avvisi, emettitori e chiamate al mondo di rendering restano 2055, 1, 112, 21232/21215 aggiornamenti a Win32/Win64. La sentinella cinematica di `mars_city1` ha come proiettile `projectile_bfg_cinematic` (`idBFGProjectile`): senza `TD3ProjectileClasses` lo spawn falliva e la mappa si fermava.
- **Scostamenti dichiarati**: il nemico non e' portato (`attackMissile` spara lungo la vista: e' quello che fa il C++ senza nemico; `lastVisibleEnemyPos` non c'e'); un attore mirato e' mirato agli occhi di `eye_height`, altrimenti 6 sotto la cima del box (gli occhi dell'animazione `idle` di `idActor::SetupBody` non sono portati); il giocatore e' mirato al centro del suo box (`idPlayer::GetAIAimTargets` legge giunti che il giocatore ridotto non ha); la luce del lampo di `TriggerWeaponEffects` (`worldMuzzleFlash`) non c'e', i parametri di shader si'; `attackMelee`, `meleeAttackToJoint`, `directDamage`, `radiusDamageFromJoint` non sono portati (rispondono neutri); `GetMuzzle` senza giunto non tocca l'asse e il C++ crea il proiettile lungo un asse **non inizializzato** (spazzatura dello stack): qui l'identita' (nessun effetto: il lancio rifa' l'asse).
- **`idWeapon` non e' un'entita'**: `TD3WeaponFire` e' il fuoco e le munizioni con le dipendenze iniettate; **non sono portati** l'entita' `idWeapon`, il modello di vista, lo script dell'arma (`weapon_*.script`: `weaponState`, `WEAPON_ATTACK`...), il cambio d'arma del giocatore (`SelectWeapon`, `NextWeapon`, la regola `no_Weapons`), `usercmd`, `Event_CreateProjectile` (granate), `Event_Melee`, luce, fumo, bossoli, `MuzzleRise`. Nessuno chiama `TD3WeaponFire` nel gioco: e' provato solo dalla parita'. `mars_city1` ha `no_Weapons 1`: anche nel C++ il giocatore non spara.
- **Parita' sul C++ vero**: `Tools\Verifica\255\Build-Harness-Missile.ps1` + `harness_missile.cpp` (i corpi veri elencati sopra per l'IA e `idProjectile::GetVelocity`/`GetGravity`, 3 scenari in `Tests\Data\D3Game\missile`, 223 righe) e `Build-Harness-Weapon.ps1` + `harness_weapon.cpp` (i corpi veri di `Weapon.cpp` e di `idInventory::HasAmmo`/`UseAmmo`, 3 scenari in `Tests\Data\D3Game\weapon`, 384 righe); `TTestD3GameMissileParity` e `TTestD3GameWeaponParity` (progetto `Tests.D3Game`): **zero differenze, nessuna tolleranza, a Win32 e Win64**. **Trappola**: con `sinf`/`cosf`/`atan2f` del CRT di bcc32c restavano 1-2 ULP (una direzione della dispersione, un tempo balistico); i due harness compilano `idMath::Sin`, `Cos`, `SinCos` e `atan2`/`cos` di `Ballistics` come `long double` arrotondato a `float`, cioe' le istruzioni x87 `fsin`/`fcos`/`fpatan` del compilatore originale (stessa decisione di `SinCos` nell'harness del mondo). `t * 5.1` dell'imprecisione e' un prodotto in `double` passato a `Sin16( float )`: in Pascal in una `Double` locale. `gameLocal` statico dell'harness nasce prima di `mat3_identity`: l'asse del proiettile va messo in `main`.
- **Comando `script`** (`Cmd_Script_f`): compila `void ConsoleFunction_<n>() {<testo>;}` (il contatore e' un campo del comando, non un globale), da' agli script i nomi di tutte le entita' e avvia il thread subito; niente prima del giocatore locale o in multigiocatore. Come nel C++ gli argomenti perdono le virgolette (`idCmdArgs::Args`): una stringa negli script si scrive senza letterali, per esempio `$player1.getName()`.
- **Dati veri** (`D3Game.MarsCityCombat`, categoria `RealData`, si salta senza `base\pak000.pk4`): il motore di `Doom3 -headless` su `game/mars_city1`, 100 fotogrammi, poi `tim_char_sentry_1.Missile.LaunchProjectile( 'Barrel', giocatore, False )` (`fireMissileAtTarget`): il proiettile parte dal giunto vero del modello md5 (-3600.18 -2709.77 215.30; la sentinella e' a -3600.00 -2722.00 208.25), esplode entro 2 secondi e proietta 1 decalcomania; stesse cifre a Win32 e Win64. **Trappola dei test**: un `GetPhysics` (interfaccia) letto nel metodo di prova resta in un temporaneo fino alla fine del metodo e libera il corpo rigido dopo il motore (violazione di accesso): si legge in una funzione a parte.
- **Test**: `Tests.D3Game` 179 (+6 di parita'), `Tests.D3Host` 584 (+1 sui dati veri e +6 di `D3Game.AIMissile`: misura allo spawn, `launchMissile` che esplode sul pavimento con la decalcomania, `attackMissile` lungo la vista, IA senza proiettile, assi della gravita', proiettile non lanciato tolto alla morte); verdi a Win32 e Win64.
- **Misurato su `mars_city1`** (`Doom3 -headless -frames 600`, Win32 e Win64, cifre uguali): senza comandi `projectiles: 0 launched, 0 exploded, 0 fizzled` (nessuno spara: niente nemici, `no_Weapons`); con `+wait 100 +script "$tim_char_sentry_1.fireMissileAtTarget( $player1.getKey( $player1.getName() ), $player1.getName() )" +wait 30 +script "$tim_char_sentry_1.attackMissile( $player1.getKey( $player1.getName() ) )" +wait 30 +script "..."` (di nuovo il primo) `3 launched, 3 exploded, 0 fizzled`, 3 decalcomanie proiettate dal gioco, 1 entita' di rendering con 1 blocco di decalcomania (14 triangoli), 0 overlay (il modello di combattimento non e' portato: un proiettile con `MASK_SHOT_RENDERMODEL` passa attraverso gli attori), entita' 2055, avvisi 1, emettitori 112 (104 in suono, 105 senza colpi). Dove finiscono gli altri due proiettili (perche' le loro decalcomanie non hanno triangoli nel mondo di rendering) non e' stato guardato. Nessun oracolo per la partita intera: il C++ e' in parita' per pezzi, non per la corsa.

### Modelli e particelle degli effetti (2026-12-19, #255, O2)

| C++ | Pascal |
|---|---|
| il `case FX_ATTACHENTITY/FX_PARTICLE/FX_MODEL` di `idEntityFx::Run`, `ApplyFade` (modello), `CleanUpSingleAction` (modello), `~idEntityFx` | `TD3EntityFx` (`PresentModel`, `ApplyFade`, `CleanUpSingleAction`, `Destroy`; `TActionState` ha `ModelHandle`, `ModelParms`, `ModelMissing`) |
| `renderModelManager->FindModel`, `gameRenderWorld->AddEntityDef/UpdateEntityDef/FreeEntityDef` visti dall'effetto | `ID3FxRenderModels` (`FxRenderModels.Intf`), `TD3FxRenderModels` (`FxRenderModels`: `FindProcModel` e `Defs` del mondo del gioco), conteggi in `ID3FxRenderModelStats` (`FxRenderModelStats.Intf`) |

- **Come si attiva**: `TD3EntityFx.Declare` ha l'ultimo parametro facoltativo; `TD3GameComposition` lo da' solo con la presentazione attiva (`ARenderModels` e mondo di rendering), quindi test, rig e golden senza presentazione non cambiano. `TD3GameComposition.FxRenderStats` (nil senza presentazione) da' la riga `render effects` di `Doom3 -headless`.
- **Fedele al C++**: origine della fisica piu' `offset`, asse `axis` se esplicito altrimenti quello della fisica, parametri 0-3 a 1, `SHADERPARM_TIMEOFFSET` = `-MS2SEC( time )` (prodotto per una costante `Single` 0.001: un solo arrotondamento a `float`, uguale a x87 e SSE), parametro 5 a 0; con `trackorigin` origine e asse cambiano nei parametri ma la definizione si aggiorna **solo** in `ApplyFade` (come il C++); la definizione si libera in `CleanUp` (fine dell'effetto con `_killfx`, `Stop`, distruttore) se l'azione non ha `sibling` e non e' `attachEntity` (le altre restano, come il C++). **Nessuna estrazione casuale nuova** (il C++ non ne fa in questo ramo; `TTestD3GameEntityFxModels.NonDovrebbeEstrarrePerIModelli`).
- **Scostamenti dichiarati**: un nome senza modello non aggiunge nulla e non viene richiesto di nuovo fino al `Setup` successivo (il C++ presenta il modello di default); la sfumatura divide in `Double` e arrotonda a `Single` (il C++ in precisione estesa: un doppio arrotondamento possibile, mai osservato); luci (`FX_LIGHT`, `FX_ATTACHLIGHT`) ancora non portate.
- **Cambio di mappa controllato**: `TD3MapRunner.LoadMap` fa `UnloadMap` (`MapClear`: gli effetti liberano le loro definizioni nel mondo della mappa vecchia) prima di `Populate` (`InitFromMap` della nuova), come `MapShutdown` prima di `InitFromMap` nel C++; test `DovrebbeLiberareIlModelloPrimaDellaMappaNuova`.
- **Su `mars_city1`** (600 fotogrammi, Win32 e Win64 uguali): i 9 `func_fx` usano `fx/sparks.fx` (`model "sparks.prt"`); i tre con `restart` (`func_fx_13`, `tim_func_fx_14`, `tim_func_fx_15`) presentano il modello: `render effects: ... added 9 entity definitions, updated 0, freed 7; 0 without a model`; `render particles` passa da 72 a 74 entita' (le particelle nelle 8 viste del giocatore non cambiano: gli effetti sono fuori vista). Le particelle vive le prova il test sui dati veri `D3Game.MarsCityModels`: dopo 60 fotogrammi una vista dall'origine di `tim_func_fx_14` ha 1 superficie di particelle con **64 particelle vive** (Win32 e Win64). Entita' 2055, avvisi 1, emettitori 112 invariati.
- **Parita': nessuna col C++** (nessun harness di `idEntityFx::Run`: i valori attesi sono ricavati a mano dal sorgente; `TTestD3GameEntityFxModels`, 6, con il finto `TD3FakeFxRenderModels`; `TTestD3GameFxRenderModels`, 2, sul mondo del rig).
- **Licenza**: le parti nuove di `EntityFx` derivano da `Fx.cpp` (GPL v3 con gli Additional Terms); `FxRenderModels`, i due `.Intf` e i test sono GPL v2 o successiva.
- **Test**: `Tests.D3Host` 601 (9 nuovi: `D3Game.EntityFxModels` 6, `D3Game.FxRenderModels` 2, `D3Game.MarsCityModels` 1 sui dati veri), `Tests.D3Game` 179 invariato; verdi a Win32 e Win64.
### Arma del giocatore (2026-12-19, #255): l'entita' `idWeapon`, il cambio d'arma, `give` e un usercmd di prova

Supera il punto "`idWeapon` non e' un'entita'" della sezione "Combattimento": `TD3WeaponFire` ha ora il suo chiamante.

| C++ | Pascal |
|---|---|
| `idWeapon::Spawn`, `SetOwner`, `Clear`, `InitWorldModel`, `GetWeaponDef`, `Raise`, `PutAway`, `Reload`, `LowerWeapon`, `RaiseWeapon`, `HideWeapon`, `ShowWeapon`, `BeginAttack`, `EndAttack`, `IsReady`, `IsReloading`, `IsHolstered`, `EnterCinematic`, `ExitCinematic`, `PresentWeapon` (ridotto) e i corpi degli eventi di stato e di animazione | `TD3Weapon` (`Weapon`, sotto `idAnimatedEntity`); il giocatore lo vede come `ID3PlayerWeapon` (`PlayerWeapon.Intf`, senza conteggio dei riferimenti come `TD3GameLocal`) |
| `idWeapon::SetState`, `UpdateScript`, `ConstructScriptObject`, `DeconstructScriptObject`, le `idScriptBool` `WEAPON_*`, la parte di stato di `Event_WeaponState` | `TD3WeaponScript` (`Weapon.Script`, sopra `ID3ActorScripts`/`ID3ScriptThread`) |
| le righe `EVENT` di `idWeapon` | `TD3WeaponEvents` (`Weapon.Events`); `TD3WeaponClasses` (`Weapon.Classes`, dichiarato dal composition root dopo le classi animate) |
| `owner` visto dall'arma | `ID3WeaponOwner` (`WeaponOwner.Intf`) |
| `idPlayer::SetupWeaponEntity`, la parte d'arma di `Init`, `RestorePersistantInfo` e `Spawn`, `SlotForWeapon`, `NextBestWeapon`, `NextWeapon`, `PrevWeapon`, `SelectWeapon`, `Reload`, `Weapon_Combat`, `FireWeapon`, `StopFiring`, `UpdateWeapon`, gli impulsi 0..15 di `PerformImpulse`, la parte d'arma di `EnterCinematic`/`ExitCinematic` | `TD3PlayerWeapons` (`PlayerWeapons`; `TD3Player.Weapons`) |
| `Event_EnableWeapon`, `Event_DisableWeapon`, `Event_GetCurrentWeapon`, `Event_GetPreviousWeapon`, `Event_SelectWeapon`, `Event_GetWeaponEntity`, `Event_GetIdealWeapon` | `TD3PlayerWeaponEvents` (`Player.WeaponEvents`) |
| la parte munizioni e armi di `idInventory::RestoreInventory`, `HasAmmo( weapon_classname )`, `MaxAmmoForAmmoClass`, `idWeapon::GetAmmoNameForNum`, `&idealWeapon` di `idInventory::Give` (`ui_autoSwitch`) | `TD3Inventory.RestoreAmmoAndWeapons`, `HasAmmoForWeapon`, `MaxAmmoForAmmoClass`, `AmmoName`, `GiveWeapons( value, var ideal )`, `SetClip`, `SetWeapons` |
| `usercmd` e `oldButtons` di `idPlayer::Think`, `gameLocal.usercmds` di `RunFrame`, gli impulsi di `EvaluateControls` | `TD3Player.SetUsercmd`/`Usercmd`; `ID3UsercmdSource` (`Usercmds.Intf`), `TD3UsercmdRunner` (`UsercmdRunner`) |
| `Cmd_Give_f`, `idPlayer::GiveItem( const char * )` | `TD3GiveCommand` (`SysCmds.Give`), registrato da `TD3EngineSteps` |
| (nessuno: aiuto di prova) | `TD3TestUsercmds` (`TestUsercmds`), comando `testUsercmd attack 0|1`, `testUsercmd impulse <n>`, `testUsercmd clear`; `TD3GameComposition.TestUsercmds` |

Licenza: `Weapon`, `Weapon.Script`, `Weapon.Events`, `PlayerWeapons`, `Player.WeaponEvents`, `SysCmds.Give` e le parti nuove di `Inventory` e `Player` derivano dal sorgente di Doom 3 (GPL v3 o successiva con gli Additional Terms); `WeaponOwner.Intf`, `PlayerWeapon.Intf`, `Weapon.Classes`, `Usercmds.Intf`, `UsercmdRunner`, `TestUsercmds` e i test sono GPL v2 o successiva.

- **Come gira**: allo spawn il giocatore crea l'entita' `idWeapon` (`player1_weapon`) e il suo modello del mondo (`player1_weapon_worldmodel`, un `idAnimatedEntity`); in `SpawnToPoint` (la `Init` del C++) restaura munizioni e armi dalle chiavi (`ammo_*`, `weapon_bits`, `weapon`), l'arma ideale e' `current_weapon`; con `no_Weapons` l'arma e' nascosta e ideale i pugni. A ogni `Think` il giocatore prende l'usercmd del fotogramma, fa gli impulsi, la fisica, i trigger, la vista, e poi `UpdateWeapon`: alla prima volta `GetWeaponDef( def_weaponN )` (modello di vista md5 di `model_view`, giunto `barrel`, fuoco, `SetType( weapon_scriptobject )`, `init` subito), poi `Weapon_Combat` (cambio con `PutAway`/`IsHolstered`/`GetWeaponDef`/`Raise`, fuoco con `BeginAttack`/`EndAttack`, caricatore nell'inventario) e `PresentWeapon` (script dell'arma, animazione). L'arma non pensa da sola (`Think` vuoto, come il C++).
- **Ordine delle estrazioni casuali**: `playAnim`/`playCycle` estraggono la variante sul modello di vista e poi su quello del mondo (`FindAnim`), come `Event_PlayAnim`; il resto delle estrazioni e' quello di `TD3WeaponFire` (sezione "Combattimento").
- **Scostamenti dichiarati** (nessuno inventa un valore): la vista in prima persona e' l'origine piu' 68 (`pm_normalviewheight`) con gli assi di `ViewAngles`, senza bob, kick e smussatura (`CalculateFirstPersonView`), e il modello di vista sta nella vista (`CalculateViewWeaponPos` e `MuzzleRise` non portati); il modello del mondo **non e' legato** alla mano (il giocatore non ha scheletro: `BindToJoint` darebbe errore) e resta nascosto; `weapon_nightmare` (`g_skill` 3) non e' letto (la skill non arriva al giocatore); `ui_autoSwitch` e `ui_autoReload` valgono 1 (il default delle user info, che non sono portate); `isInvisible` 0; lo script del giocatore (`player.script`: stati `RaiseWeapon`, `LowerWeapon`, `ReloadWeapon`, `AI_WEAPON_FIRED`, `AI_ATTACK_HELD`, `AI_RELOAD`) **non gira**: le chiamate del C++ sono punti vuoti in `TD3WeaponOwnerLink`; non portati: luce del lampo, fumo (il C++ estrae `gameLocal.random.RandomFloat` a ogni fotogramma finche' il fumo dura: qui no), bossoli (`EV_Weapon_EjectBrass` non postato), gui, nozzle, skin (`UpdateSkin`, `setSkin`), corpo a corpo (`melee` 0), granate (`createProjectile` nessuna entita'), `OwnerDied`, `DropItem`, `WeaponStolen`, `CacheWeapon`, l'HUD, gui e npc che abbassano l'arma, il cubo dell'anima, la rete; `AlertAI` non portato (nessun mostro sente lo sparo).
- **Senza `ammo_types`** il gioco si ferma come il C++ (`idPlayer::Init` -> `GetAmmoNameForNum`: `ED3GameException` con il testo `Could not find entity definition for 'ammo_types'`); la guardia che lasciava il giocatore senza arma e' stata tolta il 2026-12-19 (sottosezione "Correzioni della revisione" in fondo).
- **Usercmd**: il generatore di `D3Host` (`TD3UsercmdGen`) **non e' collegato** al gioco (la sessione non passa gli usercmd e in `-headless` non ci sono dispositivi): il gioco legge `ID3UsercmdSource` per tic, che il composition root da' come `TD3TestUsercmds` (vuoto senza comandi: il giocatore non preme nulla). `testUsercmd` **non esiste nel C++**: e' un aiuto di prova. Collegare il generatore vero e' il passo successivo (sorgente che legge `TicCmd` della sessione).
- **`give`** (`Cmd_Give_f`): `all`, `weapon*` (toglie `no_Weapons` dal mondo e posta `selectWeapon def_weapon1` al giocatore dopo 0,5 s, come il C++), `weapon_*`/`item_*`/`ammo_*` (l'entityDef nasce con `owner` e il giocatore la tocca al fotogramma dopo: evento a 0 ms), `health`, `weapons`, `ammo`, `armor`, una statistica di `idPlayer::Give`; `berserk`, `invis`, `pda`, `video` stampano "not ported"; `CheatsOk` senza `net_allowCheats` ne' `developer`.
- **Parita'**: **nessuna col C++ per la macchina a stati** (servirebbe la macchina degli script del C++ nell'harness); attesi ricavati a mano da `Weapon.cpp` e `Player.cpp`. Test `Tests.D3Game`: `D3Game.PlayerWeapons` (14: slot, cambio automatico, `SelectWeapon` con munizioni, `allowempty`, `no_Weapons`, `NextWeapon`/`PrevWeapon`/`NextBestWeapon`, impulsi, `selectWeapon` per nome, restauro, nomi delle munizioni, `HasAmmo` per arma), `D3Game.WeaponScript` (9: costruttore, errori, dieci giri di `UpdateScript`, `WEAPON_RELOAD`, `Fire`, usercmd di prova) con un finto della macchina (`Tests\Source\DelphiDoom.Tests.D3Game.FakeWeaponScripts.pas`); `Tests.D3Game` 202 verdi a Win32 e Win64. Dati veri: `D3Game.MarsCityWeapon` (`Tests.D3Host`, `RealData`): dopo 100 fotogrammi i pugni sono l'arma corrente, collegata a `weapon_fists.script`, nascosta da `no_Weapons`, 48 `ammo_bullets` (tipo 2); `give weapon_pistol` da' la pistola e 12 proiettili (60), dopo 120 fotogrammi la pistola e' corrente, pronta, con 12 colpi nel caricatore; con l'attacco tenuto per 375 fotogrammi (6 s) **12 lanciati, 12 esplosi, 48 proiettili rimasti, 0 nel caricatore**, uguale a Win32 e Win64. `Tests.D3Host` 593 verdi a Win32 e Win64.
- **Misurato in `Doom3 -headless` su `mars_city1`** (600 fotogrammi, Win32 e Win64 con le stesse cifre salvo la differenza gia' nota delle chiamate di aggiornamento, 21232/21215 prima): **senza comandi** cambiano rispetto a `f13de32ae` le classi (73 -> 74), le entita' (2055 -> 2057: l'arma e il suo modello del mondo) e gli emettitori (112 (105 suonano) -> 113 (104 suonano), blocchi con il picco 8192 -> 12831, piu' suoni in un blocco 4 -> 5: un emettitore in piu', ma quelli che suonano passano da 105 a 104: oltre a quello nuovo, uno degli emettitori di prima ha smesso di suonare; la causa non e' stata indagata, probabilmente la sequenza casuale spostata dalle estrazioni dello script dei pugni); il resto del riepilogo e' uguale: i modelli md5 presentati restano 64 (perche' il modello di vista dei pugni non compaia non e' stato indagato; quello della pistola compare). **Con** `+wait 100 +give weapon_pistol +wait 120 +testUsercmd attack 1`: `projectiles: 12 launched, 12 exploded, 0 fizzled`, entita' 2061, 65 modelli md5 (il modello di vista della pistola), 12 decalcomanie proiettate (1 entita' di rendering con 29 blocchi, 504 triangoli), 623 superfici ambiente; con `-frames 1500` 36 lanciati (ricariche automatiche), uguale a Win32 e Win64. Nessun oracolo per la partita intera.
- **Non provato**: la partita con i comandi veri di un giocatore (tastiera, mouse), le altre armi oltre pugni e pistola (fucile, mitragliatrice, granate: `createProjectile` non portato), il cambio d'arma con gli impulsi su una mappa vera, le cinematiche che entrano ed escono con l'arma in mano.
### Danno degli attori e modello di combattimento (2026-12-19, #255, O4)

| C++ | Pascal |
|---|---|
| `idEntity::Damage`, `DamageFeedback`, `Pain`, `Killed` con inflittore, attaccante, direzione e giunto | `TD3Entity` (overload a firma intera; `Damage( def, scale )` resta e chiama la nuova con il mondo, `Pain( danno )`/`Killed( danno )` restano e la base delle nuove li chiama: luci, moveable e proiettili non cambiano; dal 2026-12-19 solo `trigger_hurt` usa ancora la firma corta, vedi "Correzioni della revisione") |
| `idActor::Damage` (soul cube del boss finale, `int * float` troncato, gib), `idActor::Pain` (suono a `pain_delay`, `allowPain`, `painTime`, soglia, `painAnim`), `Event_GetPainAnim` | `TD3Actor.Damage`/`Pain`/`PainAnim`/`PainDebounceTime`, `TD3ActorPain` (`Actor.Pain`) |
| `idAI::Pain` (`AI_PAIN`, `AI_DAMAGE`, battito, `AI_SPECIAL_DAMAGE` dall'inflittore), `idAI::Killed` con inflittore e attaccante (`ActivateTargets( attacker )`), `Event_RealKill` (`Killed( this, this, ... )`) | `TD3AI` |
| `idAFAttachment::Damage` (il corpo, al giunto dell'allegato), `idPlayer::Damage` (solo la cinematica) | `TD3AFAttachment`, `TD3Player` |
| `idGameLocal::RadiusDamage`, `RadiusPush`, `RadiusPushClipModel` (ramo `!trm \|\| 1`), `GetTraceEntity`, `idEntity::CanDamage` | `TD3RadiusDamage` (`RadiusDamage`), contratto `ID3RadiusDamage`/`ID3FastWorldTrace` (`RadiusDamage.Intf`); `TD3GameLocal.RadiusDamage`, `ID3EntityGame.GetRadiusDamage` |
| `idProjectile::Collide` con inflittore, proprietario, direzione e giunto (`CLIPMODEL_ID_TO_JOINT_HANDLE`), `Explode` col danno ad area (`delay_splash`), `Event_RadiusDamage` | `TD3Projectile` (`RadiusDamage`), `TD3JointClipIds` (`JointClipIds`) |
| `idClipModel( renderModelHandle )`, `LoadModel( handle )`, `IsRenderModel`; in `idClip` `TraceRenderModel` (anche l'id del giunto scritto nel clip model) e i salti dei render model in `Rotation`, `Contacts`, `Contents`, parte rotazionale di `Motion` | `TD3ClipModel.LoadRenderModel`/`IsRenderModel`/`RenderModelHandle`, `TD3Clip` (`RenderModels`: `ID3ClipRenderModels` in `ClipRenderModels.Intf`) |
| `idRenderWorldLocal::ModelTrace` (superfici di collisione o disegnate opache/perforate, skin), `R_LocalTrace`, `idSIMD_Generic::TracePointCull`, `mesh->surfaceNum` di `InstantiateDynamicModel` | `TD3RenderModelTrace` (`RenderModelTrace`, sui contratti pubblici di `IdTech4\D3Render`: nessuna unit di D3Render toccata), `TD3LocalTrace` (`LocalTrace`), `TD3Md5SurfaceMeshes` (`Md5SurfaceMeshes`); `NearestJoint` e' quello gia' portato di `TMd5Mesh` |
| `combatModel`, `SetCombatModel`, `LinkCombat`, `UnlinkCombat` di `idActor` e della testa (`idAFAttachment`, proprietario il corpo) | `TD3CombatModel` (`CombatModel`, posseduto da `TD3AnimatedEntity.CombatModel`), `TD3CombatLinkRunner` (`CombatLinkRunner`); **le teste restano scollegate**: il presentatore non le presenta (vuole la chiave `model` negli argomenti, che la testa nata da `SetupHead` non ha: misurato, 0 teste collegate su mars_city1), quindi un colpo alla testa la attraversa |
| (contatori per il riepilogo) | `ID3DamageStats`, `TD3DamageStats` (`DamageStats(.Intf)`), `TD3GameComposition.DamageStats`, riga `damage:` di `Doom3 -headless` |

Licenza: `RadiusDamage`, `Actor.Pain`, `JointClipIds`, `LocalTrace`, `RenderModelTrace`, `Md5SurfaceMeshes`, `CombatModel`, `CombatLinkRunner` derivano dal sorgente di Doom 3 (GPL v3 o successiva con gli Additional Terms); `DamageStats(.Intf)`, `RadiusDamage.Intf`, `ClipRenderModels.Intf` e i test sono GPL v2 o successiva.

- **Composizione**: `TD3GameComposition` crea `TD3DamageStats` e `TD3RadiusDamage`; con i modelli di rendering (solo `Doom3`) mette `TD3RenderModelTrace` nel clip e `TD3CombatLinkRunner` davanti al runner della presentazione. Senza presentatore (rig, test) nessun combat model esiste: tutto come prima.
- **Scostamenti dichiarati**: il combat model si collega **dopo la presentazione del fotogramma** (il C++ subito dopo il `Present` di `idAI::Think`): cio' che un attore fa in un fotogramma si colpisce dal successivo, con giunti e limiti appena presentati; `ModelTrace` rifa il modello a ogni traccia (il C++ lo tiene per il fotogramma); il giocatore non e' un `TD3Actor` e non e' presentato, quindi non ha combat model (il proiettile della sentinella lo attraversa, come prima); `FastWorldTrace` di `RadiusPush` non e' portato (strategia nil: nulla blocca la spinta, come un mondo di rendering che non trova niente); `GetDamageForLocation`/`GetDamageGroup` senza gruppi di danno (`damage_zone`, `damage_scale` non portati: ogni scala vale uno, ogni gruppo e' vuoto); `AlertAI`, `ReactionTo`/`SetEnemy`, `AddAIKill`, `DamageFeedback` del giocatore, armatura/knockback/`damage_scale` dell'abilita' di `idPlayer::Damage`, la spinta `quake` di `RadiusPush` non sono portati. `idEntity::Damage` con un def che manca resta un errore (il C++ con `makeDefault` crea un def vuoto e il danno vale 0).
- **Parita' sul C++ vero** (Win32 e Win64, zero differenze bit per bit, nessuna tolleranza): `Build-Harness-Radius.ps1` + `harness_radius.cpp` (Clip.cpp vero sulla stanza di `room.map`, corpi veri di `CanDamage`, `Damage`, `Pain`, `idActor::Damage/Pain/GetDamageForLocation/GetDamageGroup`, `idAFAttachment::Damage`, `RadiusDamage`, `RadiusPush`, `RadiusPushClipModel`, `GetTraceEntity`; 2 scenari in `Tests\Data\D3Game\radius`, 307 righe) -> `TTestD3GameRadiusParity`; `Build-Harness-Trace.ps1` + `harness_trace.cpp` (`R_DeriveFacePlanes`, `R_LocalTrace`, `idMD5Mesh::NearestJoint` veri; 1 scenario in `Tests\Data\D3Game\trace`, 283 righe: 79 tracce di punti e sfere, anche i rami dei bordi col raggio, e 8 giunti, compreso l'ultimo peso che non vince mai) -> `TTestD3GameTraceParity`. **Trappole**: la scala del danno ad area `dmgPower * ( 1.0f - dist / radius )` e `d1 / ( d1 - d2 )` di `R_LocalTrace` sono espressioni x87 arrotondate una volta: in `Double` (in `Single` per passo la prima differiva di 1 ULP con potenza 0.75); `int * float` di `idActor::Damage` e' esatto in `Double`. La scelta dell'animazione del dolore con animazioni del modello non e' nella parita' (gli attori dei rig non hanno modello): solo `TTestD3GameActorPain` (13, attesi a mano).
- **Senza oracolo**: `ModelTrace` per intero (trasformazione in spazio del modello, scelta delle superfici di collisione o disegnate opache/perforate, skin) e la mappa superficie -> mesh per nome (un'approssimazione di `surfaceNum`, che puo' divergere da una mesh saltata per la skin: il port di D3Render salta le mesh col materiale non rimappato) non hanno parita'; la parita' copre `R_LocalTrace`, `R_DeriveFacePlanes` e `NearestJoint`. Il contatore `killed` conta i colpi che portano la salute da sopra zero a zero o meno (il C++ chiama `Killed` anche sui morti: quelle chiamate ci sono, ma non contano come uccisioni).
- **Dati veri** (`TTestD3GameMarsCityDamage`, `RealData`, si salta senza dati): la sentinella spara a `marscity_soldier_young_pda_1` (giunto vuoto: `GetMuzzle` senza giunto; dal giunto `Barrel` il proiettile esplode sul PDA del soldato, un `idMoveablePDAItem` col corpo `CONTENTS_RENDERMODEL` che non prende danno, misurato) e lo colpisce sul combat model (1 colpo da 5, salute 1 -> -4, ucciso); con `mtr_wound_flesh` **dato dal test** al soldato il colpo proietta **1 overlay**; un `projectile_rocket` lanciato dalla sentinella sul soldato da' 3 colpi, 349 di salute, 1 ucciso, 1 danno ad area con 2 vittime; uguale a Win32 e Win64.
- **Misurato su `mars_city1`** (`Doom3 -headless -frames 600`, riepilogo confrontato riga per riga con l'eseguibile di `f13de32ae` a Win32 e Win64): **senza comandi cambia solo la riga nuova** `damage: 0 hits, 0 health, 0 killed, 0 splash, 0 splash victims`. Con tre `+script "$tim_char_sentry_1.fireMissileAtTarget( $player1.getKey( $player1.getName() ), $marscity_soldier_young_pda_1.getName() )"` a 20 fotogrammi l'uno dall'altro: `projectiles: 3 launched, 3 exploded`, `damage: 3 hits, 15 health, 1 killed, 0 splash` (la base: gli stessi 3 proiettili attraversavano il soldato e proiettavano 3 decalcomanie sul muro; ora 0 decalcomanie e 0 overlay); entita' 2055 -> 2054 e una gui in meno (alla morte il PDA con `remove` se ne va), emettitori 112 -> 113; uguale a Win32 e Win64 salvo gli aggiornamenti del mondo di rendering (21242 e 21180, la differenza tra le piattaforme c'era gia'). **Overlay a 0 anche nel C++**: nessun personaggio di mars_city1 ha `mtr_wound_*` (in `npcs.def` e' solo un `editor_var`, nel `.map` la chiave non compare) e `damage_sentry_bullet` non ne ha; la spinta del danno ad area passa attraverso i muri (nessun `FastWorldTrace`); il danno ad area non si vede senza comandi ne' con la sentinella (`projectile_sentry_bullet` non ha `def_splash_damage`, e `+script` non accetta stringhe letterali per un `sys.radiusDamage`).
- **Test**: `Tests.D3Host` 614 (592 prima, +22: 2 di `RadiusParity`, 1 di `TraceParity`, 13 di `ActorPain`, 3 del danno ad area dei proiettili sulla mappa del rig, 3 di `MarsCityDamage` sui dati veri), `Tests.D3Game` 179 invariati (anche `ClipParity`); verdi a Win32 e Win64.

### Correzioni della revisione del combattimento (2026-12-19, #255)

Correzioni trovate da una revisione indipendente dopo le sezioni "Arma del giocatore" e "Danno degli attori".

- **Uso di memoria liberata in `TD3PlayerWeapons.Destroy`**: l'arma era presa come `ID3PlayerWeapon` (interfaccia senza conteggio di `TD3Weapon`) e liberata con `GetEntity.Free`; alla fine del metodo il compilatore rilasciava l'interfaccia leggendo la tabella dell'istanza gia' liberata. Ora l'entita' si prende dal puntatore (`FWeapon.GetEntity`) senza interfaccia. Cercato lo stesso schema nelle altre unit di armi e danno: `TD3Weapon` e' l'unica entita' con un'interfaccia senza conteggio (le altre sono `TD3GameLocal` e `TD3ScriptBridge`, che non si liberano durante il gioco) e nessun altro metodo libera un'entita' tenuta come interfaccia. Test `D3Game.PlayerWeaponEntity` (`Tests.D3Host`): il giocatore liberato fuori da `MapClear` porta via arma e modello del mondo, con `TD3FreedInstancePoison` (`Tests\Source`: un gestore di memoria che riempie di $80 le istanze di `TD3Weapon` liberate); provato a Win32 (Debug) con la sola `PlayerWeapons.pas` della base: col veleno il test da' una violazione di accesso, senza veleno passa (il blocco liberato conserva i valori vecchi), col codice nuovo passa col veleno. La violazione e' una scrittura a `0000000C` in codice di `TIdLinkList` (righe del `.map`), non una lettura dell'indirizzo del veleno: il rilascio salta attraverso un puntatore avvelenato a codice qualsiasi; non analizzata oltre. Il fallimento prima della correzione non e' stato provato a Win64. I progetti di test non hanno FastMM in modo di controllo.
- **Inflittore e attaccante del C++** (prima passavano il mondo con `Damage( def, scale )`): `target_damage` (`Target.cpp:143`), `<partblocked>` di `idPlat` (`Mover.cpp:4226`) e di `idMover_Periodic` (`Mover.cpp:4317`) passano `Self, Self`; `idMoveable::Collide` (`Moveable.cpp:289`) passa `Self`, il proprietario del clip model (nil, cioe' il mondo, se manca) e la velocita' normalizzata con `NormalizeFast`; il comando `damage` (`SysCmds.cpp:833`) passa il mondo e la direzione `0 0 1` (prima `0 0 0`). Restano a firma corta solo `trigger_hurt` (`NULL, NULL`, come il C++). `<partblocked>` di `idMover` e di `idDoor` (`Mover.cpp:1000`, `3789`) non sono portati (nessuno li posta: `idPush` non e' portato). Test `D3Game.DamageInflictor` (`Tests.D3Host`, 4): `AI_SPECIAL_DAMAGE` dell'IA da `special_damage` del `target_damage` e della piattaforma, la porta bersaglio dell'IA uccisa da un `target_damage` attivata da lui; i tre falliscono col codice di prima (0 invece di 2, 3, 7). **Non provati da un test**: l'attaccante e la direzione di `idMoveable::Collide` e la direzione del comando `damage`.
- **`ammo_types` obbligatorio** (vedi sopra): `TD3SyntheticData.DECLS` lo ha ora (`ammo_bullets 1`); test `SenzaAmmoTypesDovrebbeFermareIlGioco` (fallisce col codice di prima). Con l'entita' arma i giochi dei test sui dati sintetici hanno due entita' in piu' per giocatore: nessun atteso e' cambiato.
- **`FFxRenderStats`** di `TD3GameComposition` si azzera nel distruttore insieme al presentatore, prima di `FGame.Free`; l'altra referenza all'adattatore (e quindi al mondo di rendering) e' nella fabbrica di `idEntityFx` dentro le classi e se ne va con `FClasses.Free`, subito dopo il gioco, come prima.
- **Cambiamenti di comportamento dei percorsi vecchi dovuti al modello di combattimento** (introdotti dalla sezione "Danno degli attori", qui solo documentati): (1) un danno non letale a un attore chiama `idActor::Pain`, che suona `snd_pain_small/medium/large/huge` sul canale della voce (secondo la salute) e mette `pain_debounce_time`; prima il danno non aveva effetti sull'attore oltre la salute. (2) Un danno non letale a un'IA fa `ForceBlink` (`blink_time = 0`, come `idAI::Pain`): nessuna estrazione nel danno, ma il `CheckBlink` successivo di un'IA con l'animazione `blink` estrae subito `RandomFloat` per il battito dopo, invece che al tempo del battito di prima: la sequenza casuale si sposta come nel C++. (3) Un proiettile con `delay_splash` non zero non fa il danno ad area subito: accoda `<radiusdmg>` dopo il ritardo e allunga la rimozione a `( delay + 0.1 ) * 1000` ms (`idProjectile::Explode`). Test `IlDannoNonLetaleAllIANonDovrebbeEstrarreNumeriCasuali` (`D3Game.DamageInflictor`): il danno non letale di un `target_damage` a un'IA senza modello lascia la sequenza del generatore dov'era; l'estrazione spostata del battito non ha un test (serve un'IA con modello e animazione `blink`).
- **Verifica**: `Tests.D3Game` 202, `Tests.D3Host` 631 (+7: 3 di `PlayerWeaponEntity`, 4 di `DamageInflictor`), `Tests.D3Render` 200, tutti verdi a Win32 e Win64; `Doom3 -headless -frames 600` su `game/mars_city1` da' un riepilogo identico riga per riga a quello della base `8886908cd` a Win32 e a Win64.
