{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom battlescape library - the game in         }
{  progress (BattlescapeGame): end of the turn, reserved time units, the        }
{  actions of the mouse and the buttons, on a saved battle of the scenarios     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomBattle.BattlescapeGame;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.Shared.Skip, DelphiDoom.XcomMod.MapBlock,
  DelphiDoom.XcomMod.MapData, DelphiDoom.XcomMod.RuleItem, DelphiDoom.XcomBattle.Types, DelphiDoom.XcomBattle.Model,
  DelphiDoom.XcomBattle.Options, DelphiDoom.XcomBattle.AIModule, DelphiDoom.XcomBattle.Action, DelphiDoom.XcomBattle.UnitFallState,
  DelphiDoom.Tests.XcomBattle.Scene;

type
  [TestFixture]
  [Category('xcom-battle')]
  [Category('xcom-battle-state')]
  TTestXcomBattlescapeGame = class(TObject)
  strict private
    FScene: TXcomBattleScene;
    FSoldier: TXcomBattleUnit;
    function Ready: Boolean;
    procedure Open(const AOptions: TXcomBattleOptions); overload;
    procedure Open; overload;
    function HasWarning(const AText: string): Boolean;
    function FirstEnemy: TXcomBattleUnit;
    procedure KillAllAliens;
    procedure EndTurnsUntilTurn(ATurn: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRifiutareUnInterfacciaCheNonHa;
    [Test]
    procedure DovrebbeMettereUnaSolaFineDelTurnoEPassareAlTurnoSuccessivo;
    [Test]
    procedure DovrebbeFarEsplodereLeGranateAccese;
    [Test]
    procedure DovrebbeAbbandonareLaMissioneAlLimiteDiTurniSeForzatoAbbandono;
    [Test]
    procedure DovrebbeVincereLaMissioneAlLimiteDiTurniSeForzataVittoria;
    [Test]
    procedure DovrebbePerdereLaMissioneAlLimiteDiTurniSeForzataSconfitta;
    [Test]
    procedure DovrebbeFinireLaBattagliaSeGliObiettiviSonoDistrutti;
    [Test]
    procedure DovrebbeContareGliAlieniEISoldatiVivi;
    [Test]
    procedure DovrebbeFinireLaBattagliaDaSolaSeNonCiSonoPiuAlieni;
    [Test]
    procedure DovrebbeNonFinireLaBattagliaSeCiSonoAncoraAlieni;
    [Test]
    procedure DovrebbeRiservareLeUnitaDiTempoPerLoScattoAutomatico;
    [Test]
    procedure DovrebbeAvvisareSeIlTempoRiservatoNonBasta;
    [Test]
    procedure DovrebbeRiservareLeUnitaDiTempoPerInginocchiarsi;
    [Test]
    procedure DovrebbeRiservareUnaPercentualeDelTempoAgliAlieni;
    [Test]
    procedure DovrebbeLasciarePassareLUnitaDiUnAltroLato;
    [Test]
    procedure DovrebbeSalvareLeRiserveDelTempoELInginocchiamento;
    [Test]
    procedure DovrebbeAnnullareLAzioneInPreparazione;
    [Test]
    procedure DovrebbeToglierePerPrimoUnWaypointDelLanciamissili;
    [Test]
    procedure DovrebbeAnnullareLaConfermaDelTiroUnWaypointAllaVolta;
    [Test]
    procedure DovrebbeAnnullareLoStatoInCorsoSeCeNeUno;
    [Test]
    procedure DovrebbeAnnullareTutteLeAzioni;
    [Test]
    procedure DovrebbePrendereIWaypointDelLanciamissiliEPartire;
    [Test]
    procedure DovrebbeMostrareLaSchedaDiUnNemicoConLaSondaMentale;
    [Test]
    procedure DovrebbeAvvisareSeLaSondaMentaleNonHaIlTempoOLaLinea;
    [Test]
    procedure DovrebbePreparareUnAttaccoPsionicoSuUnNemicoVisibile;
    [Test]
    procedure DovrebbeAvvisareSeUnAttaccoPsionicoNonHaLaLineaDiTiro;
    [Test]
    procedure DovrebbeMarcareIlBersaglioSeLaConfermaDelTiroEAttiva;
    [Test]
    procedure DovrebbeSparareAlSecondoClicSeLaConfermaDelTiroEAttiva;
    [Test]
    procedure DovrebbeVoltarsiEPoiSpararePrimaDiUnTiroNormale;
    [Test]
    procedure DovrebbeSelezionareUnAltroSoldatoAlClic;
    [Test]
    procedure DovrebbeFareUnPassoSopraESotto;
    [Test]
    procedure DovrebbeRilasciareUnOggettoSulTerreno;
    [Test]
    procedure DovrebbeStordireUnUnitaSenzaSpawn;
    [Test]
    procedure DovrebbeDareLeOpzioniEIlNomeDelPasso;
    [Test]
    procedure DovrebbeGirarsiOApriretUnaPortaAlClicDestro;
    [Test]
    procedure DovrebbeAvvisareConIlTestoDelRisultatoDellAzione;
    [Test]
    procedure DovrebbeAccendereUnaGranataSpendendoITempi;
    [Test]
    procedure DovrebbeAvvisareSeNonHaITempiPerAccenderla;
    [Test]
    procedure DovrebbeColpireDalMenuSpendendoITempi;
    [Test]
    procedure DovrebbeAvvisareSeNonHaITempiPerColpire;
    [Test]
    procedure DovrebbeDareLUccisioneAChiHaControllatoLaMente;
    [Test]
    procedure DovrebbePreparareLAttaccoPsionicoDalPulsante;
  end;

implementation

function TTestXcomBattlescapeGame.Ready: Boolean;
begin
  Result := Assigned(FScene);
  if not Result then
    TTestSkip.Ignore('Senza i dati di TFTD la scena non si costruisce');
end;

procedure TTestXcomBattlescapeGame.Open(const AOptions: TXcomBattleOptions);
begin
  FreeAndNil(FScene);
  FScene := TXcomBattleScene.TryCreate('g03_2', AOptions);
  if Assigned(FScene) then
  begin
    FSoldier := FScene.FindWalker(FACTION_PLAYER);
    FScene.Battle.SelectedUnit := FSoldier;
    FScene.Battlescape.CurrentAction.Actor := FSoldier;
  end;
end;

procedure TTestXcomBattlescapeGame.Open;
begin
  Open(TXcomBattleOptions.Default);
end;

procedure TTestXcomBattlescapeGame.Setup;
begin
  Open;
end;

procedure TTestXcomBattlescapeGame.TearDown;
begin
  FreeAndNil(FScene);
end;

function TTestXcomBattlescapeGame.HasWarning(const AText: string): Boolean;
begin
  Result := FScene.View.Warnings.IndexOf(AText) >= 0;
end;

function TTestXcomBattlescapeGame.FirstEnemy: TXcomBattleUnit;
begin
  Result := FScene.FindWalker(FACTION_HOSTILE);
end;

procedure TTestXcomBattlescapeGame.KillAllAliens;
var
  LUnit: TXcomBattleUnit;
begin
  for LUnit in FScene.Battle.Units do
    if LUnit.OriginalFaction = FACTION_HOSTILE then
      LUnit.Damage(TXcomPosition.Make(0, 0, 0), 10000, 0, True);
  // the death steps make them out
  FScene.Battlescape.CheckForCasualties(nil, nil);
  FScene.RunStates;
end;

procedure TTestXcomBattlescapeGame.EndTurnsUntilTurn(ATurn: Integer);
var
  LGuard: Integer;
begin
  LGuard := 0;
  while (FScene.Battle.Turn < ATurn) and (LGuard < 8) do
  begin
    FScene.Battlescape.EndTurn;
    FScene.RunStates;
    Inc(LGuard);
  end;
end;

procedure TTestXcomBattlescapeGame.DovrebbeRifiutareUnInterfacciaCheNonHa;
var
  LObject: IInterface;
  LGuid: TGUID;
begin
  if not Ready then
    Exit;
  LGuid := StringToGUID('{11111111-2222-3333-4444-555555555555}');
  Assert.AreEqual(Integer(E_NOINTERFACE), Integer(FScene.Battlescape.QueryInterface(LGuid, LObject)));
  Assert.IsFalse(Assigned(LObject));
end;

procedure TTestXcomBattlescapeGame.DovrebbeMettereUnaSolaFineDelTurnoEPassareAlTurnoSuccessivo;
begin
  if not Ready then
    Exit;
  // a step is running: the end of the turn waits behind it
  FScene.Battlescape.StatePushBack(TXcomUnitFallState.Create(FScene.Battlescape));
  FScene.Battlescape.RequestEndTurn;
  FScene.Battlescape.RequestEndTurn;
  Assert.AreEqual('UnitFallBState', FScene.Battlescape.FrontStateName);
  Assert.IsTrue(FScene.Battlescape.IsBusy);
  Assert.IsTrue(FScene.RunStates);
  Assert.AreEqual(1, FScene.View.NextTurns, 'one request, one change of turn');
  Assert.AreEqual(FACTION_HOSTILE, FScene.Battle.Side);
  Assert.IsFalse(FScene.Battlescape.EndTurnRequested);
end;

procedure TTestXcomBattlescapeGame.DovrebbeFarEsplodereLeGranateAccese;
var
  LGrenade: TXcomBattleItem;
  LRules: TXcomRuleItem;
begin
  if not Ready then
    Exit;
  LRules := FScene.BestRules(TXcomRuleItem.BT_GRENADE);
  Assert.IsNotNull(LRules);
  LGrenade := FScene.DropOnGround(LRules, FSoldier.Position);
  LGrenade.FuseTimer := 0;
  FScene.Battlescape.EndTurn;
  Assert.IsTrue(Pos('ExplosionBState', FScene.Battlescape.FrontStateName) = 1, FScene.Battlescape.FrontStateName);
  Assert.IsTrue(FScene.RunStates);
end;

procedure TTestXcomBattlescapeGame.DovrebbeAbbandonareLaMissioneAlLimiteDiTurniSeForzatoAbbandono;
begin
  if not Ready then
    Exit;
  FScene.Battle.TurnLimit := 1;
  FScene.Battle.ChronoTrigger := FORCE_ABORT;
  EndTurnsUntilTurn(2);
  Assert.IsTrue(FScene.Battle.Aborted);
  Assert.IsTrue(FScene.View.Finished);
  Assert.IsTrue(FScene.View.Aborted);
end;

procedure TTestXcomBattlescapeGame.DovrebbeVincereLaMissioneAlLimiteDiTurniSeForzataVittoria;
begin
  if not Ready then
    Exit;
  FScene.Battle.TurnLimit := 1;
  FScene.Battle.ChronoTrigger := FORCE_WIN;
  EndTurnsUntilTurn(2);
  Assert.IsTrue(FScene.View.Finished);
  Assert.IsFalse(FScene.View.Aborted);
  Assert.IsFalse(FScene.Battle.Aborted);
end;

procedure TTestXcomBattlescapeGame.DovrebbePerdereLaMissioneAlLimiteDiTurniSeForzataSconfitta;
begin
  if not Ready then
    Exit;
  FScene.Battle.TurnLimit := 1;
  FScene.Battle.ChronoTrigger := FORCE_LOSE;
  EndTurnsUntilTurn(2);
  Assert.IsTrue(FScene.View.Finished);
  Assert.IsTrue(FScene.Battle.Aborted);
  Assert.AreEqual(0, FScene.View.InExitArea, 'nobody is counted as saved');
end;

procedure TTestXcomBattlescapeGame.DovrebbeFinireLaBattagliaSeGliObiettiviSonoDistrutti;
begin
  if not Ready then
    Exit;
  FScene.Battle.ObjectiveType := XCOM_TILE_SPECIAL_MUST_DESTROY;
  FScene.Battlescape.EndTurn;
  FScene.RunStates;
  Assert.AreEqual(FScene.Battle.AllObjectivesDestroyed, FScene.View.Finished);
end;

procedure TTestXcomBattlescapeGame.DovrebbeContareGliAlieniEISoldatiVivi;
var
  LAliens: Integer;
  LSoldiers: Integer;
  LAlive: Integer;
  LUnit: TXcomBattleUnit;
begin
  if not Ready then
    Exit;
  FScene.Battlescape.TallyUnits(LAliens, LSoldiers);
  LAlive := 0;
  for LUnit in FScene.Battle.Units do
    if (not LUnit.IsOut) and (LUnit.OriginalFaction = FACTION_HOSTILE) then
      Inc(LAlive);
  Assert.AreEqual(LAlive, LAliens);
  Assert.IsTrue(LSoldiers > 0);
end;

procedure TTestXcomBattlescapeGame.DovrebbeFinireLaBattagliaDaSolaSeNonCiSonoPiuAlieni;
var
  LOptions: TXcomBattleOptions;
begin
  LOptions := TXcomBattleOptions.Default;
  LOptions.BattleAutoEnd := True;
  Open(LOptions);
  if not Ready then
    Exit;
  KillAllAliens;
  FScene.Battlescape.AutoEndBattle;
  FScene.RunStates;
  // the turn ended with no one to fight: the next turn, or the end of the mission when the objective is gone
  Assert.IsTrue((FScene.View.NextTurns >= 1) or FScene.View.Finished);
  Assert.IsFalse(FScene.Battlescape.EndTurnRequested or FScene.Battlescape.IsBusy);
end;

procedure TTestXcomBattlescapeGame.DovrebbeNonFinireLaBattagliaSeCiSonoAncoraAlieni;
var
  LOptions: TXcomBattleOptions;
begin
  LOptions := TXcomBattleOptions.Default;
  LOptions.BattleAutoEnd := True;
  Open(LOptions);
  if not Ready then
    Exit;
  FScene.Battlescape.AutoEndBattle;
  Assert.IsNotNull(FScene.Battle.SelectedUnit);
  Assert.IsFalse(FScene.Battlescape.IsBusy);
end;

procedure TTestXcomBattlescapeGame.DovrebbeRiservareLeUnitaDiTempoPerLoScattoAutomatico;
var
  LWeapon: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  LWeapon := FSoldier.GetMainHandWeapon(False);
  Assert.IsNotNull(LWeapon, 'the soldier has a weapon');
  FScene.Battlescape.SetTuReserved(BA_SNAPSHOT);
  FSoldier.SetTimeUnits(FSoldier.GetActionTus(BA_SNAPSHOT, LWeapon) + 2);
  Assert.IsFalse(FScene.Battlescape.CheckReservedTu(FSoldier, 5), 'five more would eat the reserve');
  FSoldier.SetTimeUnits(100);
  Assert.IsTrue(FScene.Battlescape.CheckReservedTu(FSoldier, 5));
end;

procedure TTestXcomBattlescapeGame.DovrebbeAvvisareSeIlTempoRiservatoNonBasta;
var
  LAction: Integer;
  LWeapon: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  LWeapon := FSoldier.GetMainHandWeapon(False);
  Assert.IsNotNull(LWeapon);
  for LAction in [BA_SNAPSHOT, BA_AUTOSHOT, BA_AIMEDSHOT] do
  begin
    FScene.View.Warnings.Clear;
    FScene.Battlescape.SetTuReserved(LAction);
    FSoldier.SetTimeUnits(FSoldier.GetActionTus(LAction, LWeapon) + 1);
    if FSoldier.GetActionTus(LAction, LWeapon) = 0 then
      Continue;
    Assert.IsFalse(FScene.Battlescape.CheckReservedTu(FSoldier, 5), 'action ' + IntToStr(LAction));
  end;
  Assert.IsTrue(FScene.View.Warnings.Count > 0, 'a warning was shown');
end;

procedure TTestXcomBattlescapeGame.DovrebbeRiservareLeUnitaDiTempoPerInginocchiarsi;
begin
  if not Ready then
    Exit;
  FScene.Battlescape.SetKneelReserved(True);
  Assert.IsTrue(FScene.Battlescape.GetKneelReserved);
  FScene.Battlescape.SetTuReserved(BA_NONE);
  FSoldier.Kneel(False);
  FSoldier.SetTimeUnits(5);
  Assert.IsFalse(FScene.Battlescape.CheckReservedTu(FSoldier, 3));
  Assert.IsTrue(HasWarning('STR_TIME_UNITS_RESERVED_FOR_KNEELING') or
    HasWarning('STR_TIME_UNITS_RESERVED_FOR_KNEELING_AND_FIRING'));
end;

procedure TTestXcomBattlescapeGame.DovrebbeRiservareUnaPercentualeDelTempoAgliAlieni;
var
  LAlien: TXcomBattleUnit;
  LMode: Integer;
begin
  if not Ready then
    Exit;
  LAlien := FirstEnemy;
  Assert.IsNotNull(LAlien);
  FScene.Battle.EndTurn;
  Assert.AreEqual(FACTION_HOSTILE, FScene.Battle.Side);
  Assert.IsTrue(Assigned(LAlien.AI), 'the alien thinks');
  LAlien.SetTimeUnits(LAlien.Stats.TimeUnits);
  for LMode in [BA_SNAPSHOT, BA_AUTOSHOT, BA_AIMEDSHOT, BA_NONE] do
  begin
    (LAlien.AI as TXcomAIModule).ReserveMode := LMode;
    Assert.IsTrue(FScene.Battlescape.CheckReservedTu(LAlien, 1), 'a single time unit is always affordable');
    Assert.IsFalse(FScene.Battlescape.CheckReservedTu(LAlien, LAlien.Stats.TimeUnits + 1));
  end;
  (LAlien.AI as TXcomAIModule).ReserveMode := BA_AIMEDSHOT;
  Assert.IsFalse(FScene.Battlescape.CheckReservedTu(LAlien, LAlien.Stats.TimeUnits - 5), 'half the time units are kept');
end;

procedure TTestXcomBattlescapeGame.DovrebbeLasciarePassareLUnitaDiUnAltroLato;
begin
  if not Ready then
    Exit;
  // it is the turn of the player: a unit of the other side is not subject to the reservation
  FScene.Battlescape.SetTuReserved(BA_AIMEDSHOT);
  Assert.IsTrue(FScene.Battlescape.CheckReservedTu(FirstEnemy, 1));
end;

procedure TTestXcomBattlescapeGame.DovrebbeSalvareLeRiserveDelTempoELInginocchiamento;
begin
  if not Ready then
    Exit;
  FScene.Battlescape.SetTuReserved(BA_AUTOSHOT);
  Assert.AreEqual(BA_AUTOSHOT, FScene.Battle.TuReserved);
  FScene.Battlescape.SetKneelReserved(False);
  Assert.IsFalse(FScene.Battlescape.GetKneelReserved);
end;

procedure TTestXcomBattlescapeGame.DovrebbeAnnullareLAzioneInPreparazione;
begin
  if not Ready then
    Exit;
  Assert.IsFalse(FScene.Battlescape.CancelCurrentAction, 'nothing to cancel');
  FScene.Battlescape.CurrentAction.Targeting := True;
  FScene.Battlescape.CurrentAction.ActionType := BA_SNAPSHOT;
  Assert.IsTrue(FScene.Battlescape.CancelCurrentAction);
  Assert.IsFalse(FScene.Battlescape.CurrentAction.Targeting);
  Assert.AreEqual(BA_NONE, FScene.Battlescape.CurrentAction.ActionType);
end;

procedure TTestXcomBattlescapeGame.DovrebbeToglierePerPrimoUnWaypointDelLanciamissili;
begin
  if not Ready then
    Exit;
  FScene.Battlescape.CurrentAction.Targeting := True;
  FScene.Battlescape.CurrentAction.ActionType := BA_LAUNCH;
  FScene.Battlescape.CurrentAction.Waypoints.Add(TXcomPosition.Make(1, 1, 0));
  FScene.Battlescape.CurrentAction.Waypoints.Add(TXcomPosition.Make(2, 2, 0));
  Assert.IsTrue(FScene.Battlescape.CancelCurrentAction);
  Assert.AreEqual(1, FScene.Battlescape.CurrentAction.Waypoints.Count);
  Assert.IsTrue(FScene.Battlescape.CancelCurrentAction);
  Assert.AreEqual(0, FScene.Battlescape.CurrentAction.Waypoints.Count);
  Assert.IsTrue(FScene.Battlescape.CurrentAction.Targeting, 'the action itself is still there');
end;

procedure TTestXcomBattlescapeGame.DovrebbeAnnullareLaConfermaDelTiroUnWaypointAllaVolta;
var
  LOptions: TXcomBattleOptions;
begin
  LOptions := TXcomBattleOptions.Default;
  LOptions.ConfirmFireMode := True;
  Open(LOptions);
  if not Ready then
    Exit;
  FScene.Battlescape.CurrentAction.Targeting := True;
  FScene.Battlescape.CurrentAction.ActionType := BA_SNAPSHOT;
  FScene.Battlescape.CurrentAction.Waypoints.Add(TXcomPosition.Make(1, 1, 0));
  Assert.IsTrue(FScene.Battlescape.CancelCurrentAction);
  Assert.AreEqual(0, FScene.Battlescape.CurrentAction.Waypoints.Count);
  Assert.IsTrue(FScene.Battlescape.CurrentAction.Targeting);
  Assert.IsTrue(FScene.Battlescape.CancelCurrentAction);
  Assert.IsFalse(FScene.Battlescape.CurrentAction.Targeting);
end;

procedure TTestXcomBattlescapeGame.DovrebbeAnnullareLoStatoInCorsoSeCeNeUno;
begin
  if not Ready then
    Exit;
  FScene.Battlescape.StatePushBack(TXcomUnitFallState.Create(FScene.Battlescape));
  Assert.IsTrue(FScene.Battlescape.CancelCurrentAction, 'the running step was asked to stop');
  Assert.IsTrue(FScene.Battlescape.IsBusy);
end;

procedure TTestXcomBattlescapeGame.DovrebbeAnnullareTutteLeAzioni;
begin
  if not Ready then
    Exit;
  FScene.Battlescape.CurrentAction.Targeting := True;
  FScene.Battlescape.CurrentAction.ActionType := BA_LAUNCH;
  FScene.Battlescape.CurrentAction.Waypoints.Add(TXcomPosition.Make(1, 1, 0));
  FScene.Battlescape.CancelAllActions;
  Assert.AreEqual(0, FScene.Battlescape.CurrentAction.Waypoints.Count);
  Assert.IsFalse(FScene.Battlescape.CurrentAction.Targeting);
  Assert.AreEqual(BA_NONE, FScene.Battlescape.CurrentAction.ActionType);
end;

procedure TTestXcomBattlescapeGame.DovrebbePrendereIWaypointDelLanciamissiliEPartire;
var
  LLauncher: TXcomBattleItem;
  LAction: TXcomBattleAction;
begin
  if not Ready then
    Exit;
  LLauncher := FScene.Give(FScene.MakeRules('{type: T_LAUNCHER, battleType: 1, clipSize: 1, waypoints: 2, ' +
    'compatibleAmmo: [T_MISSILE]}'), FSoldier, 'STR_LEFT_HAND');
  LAction := FScene.Battlescape.CurrentAction;
  LAction.Targeting := True;
  LAction.ActionType := BA_LAUNCH;
  LAction.Weapon := LLauncher;
  FScene.Battlescape.PrimaryAction(TXcomPosition.Make(5, 5, 0));
  FScene.Battlescape.PrimaryAction(TXcomPosition.Make(6, 6, 0));
  FScene.Battlescape.PrimaryAction(TXcomPosition.Make(7, 7, 0));
  Assert.AreEqual(2, LAction.Waypoints.Count, 'the launcher takes two');
  FScene.Battlescape.LaunchAction;
  Assert.IsTrue(LAction.Target = TXcomPosition.Make(5, 5, 0));
  Assert.AreEqual(2, LAction.Waypoints.Count, 'the waypoints stay until the missile is gone');
end;

procedure TTestXcomBattlescapeGame.DovrebbeMostrareLaSchedaDiUnNemicoConLaSondaMentale;
var
  LEnemy: TXcomBattleUnit;
  LAction: TXcomBattleAction;
begin
  if not Ready then
    Exit;
  LEnemy := FirstEnemy;
  LEnemy.Visible := True;
  LAction := FScene.Battlescape.CurrentAction;
  LAction.Targeting := True;
  LAction.ActionType := BA_USE;
  LAction.Weapon := FScene.Give(FScene.MakeRules('{type: T_PROBE, battleType: 8, LOSRequired: false}'), FSoldier,
    'STR_LEFT_HAND');
  LAction.TimeUnits := 5;
  FSoldier.SetTimeUnits(50);
  FScene.Battlescape.PrimaryAction(LEnemy.Position);
  Assert.AreEqual(45, FSoldier.TimeUnits, 'the probe costs time units');
  Assert.AreEqual(0, FScene.View.Warnings.Count);
  Assert.IsFalse(LAction.Targeting, 'the action ended');
end;

procedure TTestXcomBattlescapeGame.DovrebbeAvvisareSeLaSondaMentaleNonHaIlTempoOLaLinea;
var
  LEnemy: TXcomBattleUnit;
  LAction: TXcomBattleAction;
begin
  if not Ready then
    Exit;
  LEnemy := FirstEnemy;
  LEnemy.Visible := True;
  LAction := FScene.Battlescape.CurrentAction;
  LAction.Targeting := True;
  LAction.ActionType := BA_USE;
  LAction.Weapon := FScene.Give(FScene.MakeRules('{type: T_PROBE, battleType: 8, LOSRequired: false}'), FSoldier,
    'STR_LEFT_HAND');
  LAction.TimeUnits := 99;
  FSoldier.SetTimeUnits(10);
  FScene.Battlescape.PrimaryAction(LEnemy.Position);
  Assert.IsTrue(HasWarning('STR_NOT_ENOUGH_TIME_UNITS'));
  LAction.Weapon := FScene.Give(FScene.MakeRules('{type: T_PROBE2, battleType: 8, LOSRequired: true}'), FSoldier,
    'STR_BACK_PACK');
  FSoldier.ClearVisibleUnits;
  FScene.Battlescape.PrimaryAction(LEnemy.Position);
  Assert.IsTrue(HasWarning('STR_NO_LINE_OF_FIRE'));
end;

procedure TTestXcomBattlescapeGame.DovrebbePreparareUnAttaccoPsionicoSuUnNemicoVisibile;
var
  LEnemy: TXcomBattleUnit;
  LAction: TXcomBattleAction;
begin
  if not Ready then
    Exit;
  LEnemy := FirstEnemy;
  LEnemy.Visible := True;
  LAction := FScene.Battlescape.CurrentAction;
  LAction.Targeting := True;
  LAction.ActionType := BA_PANIC;
  LAction.Weapon := FScene.Give(FScene.MakeRules('{type: T_PSI, battleType: 9, LOSRequired: false, tuUse: 20}'),
    FSoldier, 'STR_LEFT_HAND');
  FScene.Battlescape.PrimaryAction(LEnemy.Position);
  Assert.IsTrue(LAction.Target = LEnemy.Position);
  Assert.IsTrue(FScene.Battlescape.IsBusy, 'the attack started');
end;

procedure TTestXcomBattlescapeGame.DovrebbeAvvisareSeUnAttaccoPsionicoNonHaLaLineaDiTiro;
var
  LEnemy: TXcomBattleUnit;
  LAction: TXcomBattleAction;
begin
  if not Ready then
    Exit;
  LEnemy := FirstEnemy;
  LEnemy.Visible := True;
  FSoldier.ClearVisibleUnits;
  LAction := FScene.Battlescape.CurrentAction;
  LAction.Targeting := True;
  LAction.ActionType := BA_MINDCONTROL;
  LAction.Weapon := FScene.Give(FScene.MakeRules('{type: T_PSI, battleType: 9, LOSRequired: true, tuUse: 20}'),
    FSoldier, 'STR_LEFT_HAND');
  FScene.Battlescape.PrimaryAction(LEnemy.Position);
  Assert.IsTrue(HasWarning('STR_NO_LINE_OF_FIRE'));
  Assert.IsFalse(FScene.Battlescape.IsBusy);
end;

procedure TTestXcomBattlescapeGame.DovrebbeMarcareIlBersaglioSeLaConfermaDelTiroEAttiva;
var
  LOptions: TXcomBattleOptions;
  LAction: TXcomBattleAction;
begin
  LOptions := TXcomBattleOptions.Default;
  LOptions.ConfirmFireMode := True;
  Open(LOptions);
  if not Ready then
    Exit;
  LAction := FScene.Battlescape.CurrentAction;
  LAction.Targeting := True;
  LAction.ActionType := BA_SNAPSHOT;
  LAction.Weapon := FSoldier.GetMainHandWeapon;
  FScene.Battlescape.PrimaryAction(TXcomPosition.Make(10, 10, 0));
  Assert.AreEqual(1, LAction.Waypoints.Count, 'the first click only marks the target');
  Assert.IsFalse(FScene.Battlescape.IsBusy);
  FScene.Battlescape.PrimaryAction(TXcomPosition.Make(11, 11, 0));
  Assert.AreEqual(1, LAction.Waypoints.Count, 'another target replaces the first');
  Assert.IsTrue(LAction.Waypoints[0] = TXcomPosition.Make(11, 11, 0));
end;

procedure TTestXcomBattlescapeGame.DovrebbeSparareAlSecondoClicSeLaConfermaDelTiroEAttiva;
var
  LOptions: TXcomBattleOptions;
  LAction: TXcomBattleAction;
begin
  LOptions := TXcomBattleOptions.Default;
  LOptions.ConfirmFireMode := True;
  Open(LOptions);
  if not Ready then
    Exit;
  LAction := FScene.Battlescape.CurrentAction;
  LAction.Targeting := True;
  LAction.ActionType := BA_SNAPSHOT;
  LAction.Weapon := FSoldier.GetMainHandWeapon;
  FScene.Battlescape.PrimaryAction(TXcomPosition.Make(10, 10, 0));
  FScene.Battlescape.PrimaryAction(TXcomPosition.Make(10, 10, 0));
  Assert.AreEqual(0, LAction.Waypoints.Count);
  Assert.IsTrue(LAction.Target = TXcomPosition.Make(10, 10, 0));
end;

procedure TTestXcomBattlescapeGame.DovrebbeVoltarsiEPoiSpararePrimaDiUnTiroNormale;
var
  LAction: TXcomBattleAction;
begin
  if not Ready then
    Exit;
  LAction := FScene.Battlescape.CurrentAction;
  LAction.Targeting := True;
  LAction.ActionType := BA_SNAPSHOT;
  LAction.Weapon := FSoldier.GetMainHandWeapon;
  FScene.Battlescape.PrimaryAction(TXcomPosition.Make(10, 10, 0));
  Assert.IsTrue(LAction.Target = TXcomPosition.Make(10, 10, 0));
  Assert.AreEqual(0, LAction.Waypoints.Count);
end;

procedure TTestXcomBattlescapeGame.DovrebbeSelezionareUnAltroSoldatoAlClic;
var
  LOther: TXcomBattleUnit;
  LUnit: TXcomBattleUnit;
begin
  if not Ready then
    Exit;
  LOther := nil;
  for LUnit in FScene.Battle.Units do
    if (LUnit <> FSoldier) and (LUnit.Faction = FACTION_PLAYER) and (not LUnit.IsOut) then
    begin
      LOther := LUnit;
      Break;
    end;
  Assert.IsNotNull(LOther, 'the scenario has two soldiers');
  LOther.Visible := True;
  FScene.Battlescape.PrimaryAction(LOther.Position);
  Assert.AreSame(LOther, FScene.Battle.SelectedUnit);
  Assert.AreSame(LOther, FScene.Battlescape.CurrentAction.Actor);
end;

procedure TTestXcomBattlescapeGame.DovrebbeFareUnPassoSopraESotto;
begin
  if not Ready then
    Exit;
  FScene.Battle.SelectedUnit := FSoldier;
  FSoldier.Kneel(True);
  FScene.Battlescape.MoveUpDown(FSoldier, DIR_UP);
  Assert.AreEqual(FSoldier.Position.Z + 1, FScene.Battlescape.CurrentAction.Target.Z);
  FScene.Battlescape.MoveUpDown(FSoldier, DIR_DOWN);
  Assert.AreEqual(FSoldier.Position.Z - 1, FScene.Battlescape.CurrentAction.Target.Z);
  Assert.AreEqual('UnitWalkBState', FScene.Battlescape.FrontStateName);
end;

procedure TTestXcomBattlescapeGame.DovrebbeRilasciareUnOggettoSulTerreno;
var
  LItem: TXcomBattleItem;
begin
  if not Ready then
    Exit;
  LItem := FScene.Give(FScene.BestRules(TXcomRuleItem.BT_GRENADE), FSoldier, 'STR_BELT');
  FScene.Battlescape.DropItem(FSoldier.Position, LItem);
  Assert.AreEqual('STR_GROUND', LItem.Slot.Id);
  Assert.IsTrue(FScene.Battle.TileAt(FSoldier.Position).Inventory.IndexOf(LItem) >= 0);
end;

procedure TTestXcomBattlescapeGame.DovrebbeStordireUnUnitaSenzaSpawn;
var
  LAlien: TXcomBattleUnit;
begin
  if not Ready then
    Exit;
  LAlien := FirstEnemy;
  Assert.IsNotNull(LAlien);
  FScene.Battlescape.KnockOut(LAlien);
  Assert.IsTrue(LAlien.StunLevel >= LAlien.Health, 'the unit is out');
end;

procedure TTestXcomBattlescapeGame.DovrebbeDareLeOpzioniEIlNomeDelPasso;
begin
  if not Ready then
    Exit;
  Assert.AreEqual('', FScene.Battlescape.FrontStateName);
  Assert.IsFalse(FScene.Battlescape.IsBusy);
  Assert.AreEqual(30, FScene.Battlescape.Options.BattleXcomSpeed);
  Assert.IsTrue(FScene.Battlescape.PlayableUnitSelected);
  Assert.AreEqual(BA_NONE, FScene.Battlescape.CurrentActionType);
  Assert.IsTrue(FScene.Battlescape.PanicHandled);
end;

procedure TTestXcomBattlescapeGame.DovrebbeGirarsiOApriretUnaPortaAlClicDestro;
begin
  if not Ready then
    Exit;
  FScene.Battlescape.SecondaryAction(FSoldier.Position + TXcomPosition.Make(3, 0, 0));
  Assert.IsTrue(FScene.Battlescape.CurrentAction.Target = FSoldier.Position + TXcomPosition.Make(3, 0, 0));
  Assert.AreSame(FSoldier, FScene.Battlescape.CurrentAction.Actor);
  Assert.IsFalse(FScene.Battlescape.CurrentAction.Strafe);
end;

procedure TTestXcomBattlescapeGame.DovrebbeAvvisareConIlTestoDelRisultatoDellAzione;
begin
  if not Ready then
    Exit;
  FScene.Battlescape.CurrentAction.Targeting := False;
  FScene.Battlescape.CurrentAction.ResultText := 'STR_NO_LINE_OF_FIRE';
  FScene.Battlescape.HandleNonTargetAction;
  Assert.IsTrue(HasWarning('STR_NO_LINE_OF_FIRE'));
  Assert.AreEqual('', FScene.Battlescape.CurrentAction.ResultText, 'the text is spent');
end;

procedure TTestXcomBattlescapeGame.DovrebbeAccendereUnaGranataSpendendoITempi;
var
  LGrenade: TXcomBattleItem;
  LAction: TXcomBattleAction;
begin
  if not Ready then
    Exit;
  LGrenade := FScene.Give(FScene.BestRules(TXcomRuleItem.BT_GRENADE), FSoldier, 'STR_BELT');
  LAction := FScene.Battlescape.CurrentAction;
  LAction.Targeting := False;
  LAction.ActionType := BA_PRIME;
  LAction.Weapon := LGrenade;
  LAction.Value := 2;
  LAction.TimeUnits := 8;
  FSoldier.SetTimeUnits(30);
  FScene.Battlescape.HandleNonTargetAction;
  Assert.IsTrue(HasWarning('STR_GRENADE_IS_ACTIVATED'));
  Assert.AreEqual(2, LGrenade.FuseTimer);
  Assert.AreEqual(22, FSoldier.TimeUnits);
  Assert.AreEqual(BA_NONE, LAction.ActionType);
end;

procedure TTestXcomBattlescapeGame.DovrebbeAvvisareSeNonHaITempiPerAccenderla;
var
  LAction: TXcomBattleAction;
begin
  if not Ready then
    Exit;
  LAction := FScene.Battlescape.CurrentAction;
  LAction.Targeting := False;
  LAction.ActionType := BA_PRIME;
  LAction.Weapon := FScene.Give(FScene.BestRules(TXcomRuleItem.BT_GRENADE), FSoldier, 'STR_BELT');
  LAction.Value := 1;
  LAction.TimeUnits := 50;
  FSoldier.SetTimeUnits(5);
  FScene.Battlescape.HandleNonTargetAction;
  Assert.IsTrue(HasWarning('STR_NOT_ENOUGH_TIME_UNITS'));
  Assert.AreEqual(-1, LAction.Weapon.FuseTimer, 'not primed');
end;

procedure TTestXcomBattlescapeGame.DovrebbeColpireDalMenuSpendendoITempi;
var
  LAction: TXcomBattleAction;
begin
  if not Ready then
    Exit;
  LAction := FScene.Battlescape.CurrentAction;
  LAction.Targeting := False;
  LAction.ActionType := BA_HIT;
  LAction.TimeUnits := 10;
  FSoldier.SetTimeUnits(40);
  FScene.Battlescape.HandleNonTargetAction;
  Assert.AreEqual(30, FSoldier.TimeUnits);
  Assert.AreEqual(BA_HIT, LAction.ActionType, 'the melee step takes care of ending it');
end;

procedure TTestXcomBattlescapeGame.DovrebbeAvvisareSeNonHaITempiPerColpire;
var
  LAction: TXcomBattleAction;
begin
  if not Ready then
    Exit;
  LAction := FScene.Battlescape.CurrentAction;
  LAction.Targeting := False;
  LAction.ActionType := BA_HIT;
  LAction.TimeUnits := 90;
  FSoldier.SetTimeUnits(5);
  FScene.Battlescape.HandleNonTargetAction;
  Assert.IsTrue(HasWarning('STR_NOT_ENOUGH_TIME_UNITS'));
  Assert.AreEqual(5, FSoldier.TimeUnits);
end;

procedure TTestXcomBattlescapeGame.DovrebbeDareLUccisioneAChiHaControllatoLaMente;
var
  LSlave: TXcomBattleUnit;
  LVictim: TXcomBattleUnit;
  LUnit: TXcomBattleUnit;
  LKills: Integer;
begin
  if not Ready then
    Exit;
  LSlave := nil;
  LVictim := nil;
  for LUnit in FScene.Battle.Units do
    if (LUnit.OriginalFaction = FACTION_HOSTILE) and (not LUnit.IsOut) then
      if not Assigned(LSlave) then
        LSlave := LUnit
      else if not Assigned(LVictim) then
        LVictim := LUnit;
  Assert.IsNotNull(LVictim, 'the scenario has two aliens');
  LSlave.ConvertToFaction(FACTION_PLAYER);
  LSlave.MindControllerId := FSoldier.Id;
  LKills := FSoldier.Statistics.Kills.Count;
  LVictim.Damage(TXcomPosition.Make(0, 0, 0), 10000, 0, True);
  FScene.Battlescape.CheckForCasualties(nil, LSlave);
  Assert.AreEqual(LKills + 1, FSoldier.Statistics.Kills.Count, 'the kill is the soldier''s who controls the slave');
  Assert.AreEqual(FSoldier.Id, LVictim.MurdererId);
  Assert.AreEqual(1, FSoldier.Statistics.SlaveKills);
end;

procedure TTestXcomBattlescapeGame.DovrebbePreparareLAttaccoPsionicoDalPulsante;
var
  LUnit: TXcomBattleUnit;
  LPsi: TXcomBattleUnit;
begin
  if not Ready then
    Exit;
  LPsi := nil;
  for LUnit in FScene.Battle.Units do
    if (not LUnit.IsOut) and Assigned(LUnit.GetSpecialWeapon(TXcomRuleItem.BT_PSIAMP)) then
      LPsi := LUnit;
  if not Assigned(LPsi) then
  begin
    TTestSkip.Ignore('No unit of the scenario has a psi amplifier');
    Exit;
  end;
  FScene.Battle.SelectedUnit := LPsi;
  FScene.Battlescape.PsiButtonAction;
  Assert.IsTrue(FScene.Battlescape.CurrentAction.Targeting);
  Assert.AreEqual(BA_PANIC, FScene.Battlescape.CurrentAction.ActionType);
  Assert.IsTrue(FScene.Battlescape.CurrentAction.TimeUnits >= 0);
  // with waypoints set the button is ignored (a misclick with a blaster launcher)
  FScene.Battlescape.CurrentAction.ActionType := BA_LAUNCH;
  FScene.Battlescape.CurrentAction.Waypoints.Add(TXcomPosition.Make(1, 1, 0));
  FScene.Battlescape.PsiButtonAction;
  Assert.AreEqual(BA_LAUNCH, FScene.Battlescape.CurrentAction.ActionType);
end;

end.
