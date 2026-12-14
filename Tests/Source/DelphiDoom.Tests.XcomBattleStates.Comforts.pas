{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the next unit not moved and of the undo of the    }
{  last move in the battlescape (issue 210), on a battle of the repository     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomBattleStates.Comforts;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.Shared.Skip, DelphiDoom.XcomEngine.Types,
  DelphiDoom.XcomMod.MapBlock, DelphiDoom.XcomBattle.Types, DelphiDoom.XcomBattle.Model,
  DelphiDoom.XcomBattleStates.BattlescapeState, DelphiDoom.Tests.XcomBattleStates.Bench;

type
  [TestFixture]
  [Category('XcomBattleStates')]
  TTestXcomBattleComforts = class
  strict private
    FBench: TBattleBench;
    FState: TXcomBattlescapeState;
    function Ready: Boolean;
    /// <summary>The whole map already seen and the views computed: a walk next door shows nothing new</summary>
    procedure DiscoverAll;
    procedure PressKey(AKey: Integer);
    procedure WaitIdle;
    /// <summary>The selected soldier walks to a tile next to it</summary>
    procedure WalkOne(AUnit: TXcomBattleUnit);
  public
    [SetupFixture]
    procedure SetupFixture;
    [TearDownFixture]
    procedure TearDownFixture;
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlTastoDovrebbeScegliereUnSoldatoCheNonHaMosso;
    [Test]
    procedure IlTastoNonDovrebbeFarNullaSeTuttiHannoMosso;
    [Test]
    procedure IlTastoDovrebbeAnnullareIlCamminoCheNonHaMostratoNulla;
    [Test]
    procedure NonDovrebbeAnnullareSeIlCasoHaLavorato;
    [Test]
    procedure ConLOpzioneSpentaNonDovrebbeAnnullare;
  end;

implementation

uses
  DelphiDoom.XcomEngine.ComfortOptions;

procedure TTestXcomBattleComforts.SetupFixture;
begin
  FBench := TBattleBench.Create;
end;

procedure TTestXcomBattleComforts.TearDownFixture;
begin
  FBench.Free;
end;

procedure TTestXcomBattleComforts.Setup;
begin
  FState := nil;
  if FBench.Available then
  begin
    FBench.Start;
    TXcomComfortOptions.SetFlag(FBench.World.Game.Options, TXcomComfortOptions.UNDO_MOVE_ID, True);
    FState := FBench.PushBattlescape;
    DiscoverAll;
  end;
end;

procedure TTestXcomBattleComforts.TearDown;
begin
  FState := nil;
  FBench.Stop;
end;

function TTestXcomBattleComforts.Ready: Boolean;
begin
  Result := Assigned(FState);
  if not Result then
    TTestSkip.Ignore('the data of TFTD are not here');
end;

procedure TTestXcomBattleComforts.DiscoverAll;
var
  LIndex: Integer;
  LPart: Integer;
  LCount: Integer;
begin
  LCount := FBench.Session.Battle.MapSizeX * FBench.Session.Battle.MapSizeY * FBench.Session.Battle.MapSizeZ;
  for LIndex := 0 to LCount - 1 do
    for LPart := 0 to 2 do
      FBench.Session.Battle.TileByIndex(LIndex).SetDiscovered(True, LPart);
  FBench.Session.TileEngine.RecalculateFov;
end;

procedure TTestXcomBattleComforts.PressKey(AKey: Integer);
var
  LEvent: TXcomInputEvent;
begin
  LEvent := TXcomInputEvent.Make(ekKeyDown);
  LEvent.Key := AKey;
  FBench.World.Events.Enqueue(LEvent);
  FBench.World.Wait(20);
  LEvent.Kind := ekKeyUp;
  FBench.World.Events.Enqueue(LEvent);
  FBench.World.Wait(20);
end;

procedure TTestXcomBattleComforts.WaitIdle;
var
  LGuard: Integer;
begin
  LGuard := 0;
  repeat
    FBench.World.Wait(100);
    Inc(LGuard);
  until (not FState.Game.IsBusy) or (LGuard > 200);
  Assert.IsFalse(FState.Game.IsBusy, 'the battle never came back to idle');
  // one more think: the walk is noted as over
  FBench.World.Wait(100);
end;

procedure TTestXcomBattleComforts.WalkOne(AUnit: TXcomBattleUnit);
var
  LStart: TXcomPosition;
  LStep: Integer;
begin
  LStart := AUnit.Position;
  for LStep := 0 to 3 do
  begin
    case LStep of
      0: FBench.ClickTile(FState, LStart.X + 1, LStart.Y);
      1: FBench.ClickTile(FState, LStart.X, LStart.Y + 1);
      2: FBench.ClickTile(FState, LStart.X - 1, LStart.Y);
      3: FBench.ClickTile(FState, LStart.X, LStart.Y - 1);
    end;
    WaitIdle;
    if (FBench.Session.Battle.SelectedUnit = AUnit) and (AUnit.Position <> LStart) then
      Exit;
    // the click may have selected the soldier that stands there: back to ours
    FBench.Session.Battle.SelectedUnit := AUnit;
  end;
  Assert.Fail('the soldier did not walk');
end;

procedure TTestXcomBattleComforts.IlTastoDovrebbeScegliereUnSoldatoCheNonHaMosso;
var
  LFirst: TXcomBattleUnit;
  LOther: TXcomBattleUnit;
  LUnit: TXcomBattleUnit;
begin
  if not Ready then
    Exit;
  LFirst := FBench.Session.Battle.SelectedUnit;
  // every soldier but the selected one and the last selectable one has already acted
  LOther := nil;
  for LUnit in FBench.Session.Battle.Units do
    if (LUnit <> LFirst) and LUnit.IsSelectable(FACTION_PLAYER, True, False) then
      LOther := LUnit;
  Assert.IsNotNull(LOther, 'the scenario has one soldier only');
  for LUnit in FBench.Session.Battle.Units do
    if (LUnit <> LFirst) and (LUnit <> LOther) and (LUnit.Faction = FACTION_PLAYER) then
      LUnit.SetTimeUnits(0);
  LOther.SetTimeUnits(LOther.FreshTimeUnits);
  PressKey(TXcomComfortOptions.DEFAULT_NEXT_UNMOVED_KEY);
  Assert.IsTrue(FBench.Session.Battle.SelectedUnit = LOther);
end;

procedure TTestXcomBattleComforts.IlTastoNonDovrebbeFarNullaSeTuttiHannoMosso;
var
  LFirst: TXcomBattleUnit;
  LUnit: TXcomBattleUnit;
begin
  if not Ready then
    Exit;
  LFirst := FBench.Session.Battle.SelectedUnit;
  for LUnit in FBench.Session.Battle.Units do
    if LUnit.Faction = FACTION_PLAYER then
      LUnit.SetTimeUnits(0);
  PressKey(TXcomComfortOptions.DEFAULT_NEXT_UNMOVED_KEY);
  Assert.IsTrue(FBench.Session.Battle.SelectedUnit = LFirst);
end;

procedure TTestXcomBattleComforts.IlTastoDovrebbeAnnullareIlCamminoCheNonHaMostratoNulla;
var
  LUnit: TXcomBattleUnit;
  LStart: TXcomPosition;
  LTimeUnits: Integer;
  LEnergy: Integer;
begin
  if not Ready then
    Exit;
  LUnit := FBench.Session.Battle.SelectedUnit;
  LStart := LUnit.Position;
  LTimeUnits := LUnit.TimeUnits;
  LEnergy := LUnit.Energy;
  WalkOne(LUnit);
  PressKey(TXcomComfortOptions.DEFAULT_UNDO_MOVE_KEY);
  Assert.IsTrue(LUnit.Position = LStart, 'the soldier is not back');
  Assert.AreEqual(LTimeUnits, LUnit.TimeUnits);
  Assert.AreEqual(LEnergy, LUnit.Energy);
  Assert.IsTrue(FBench.Session.Battle.TileAt(LStart).CurrentUnit = LUnit);
end;

procedure TTestXcomBattleComforts.NonDovrebbeAnnullareSeIlCasoHaLavorato;
var
  LUnit: TXcomBattleUnit;
  LWalked: TXcomPosition;
begin
  if not Ready then
    Exit;
  LUnit := FBench.Session.Battle.SelectedUnit;
  WalkOne(LUnit);
  LWalked := LUnit.Position;
  // what a reaction fire does: a number is drawn
  FBench.Session.Battle.Random.Generate(0, 100);
  PressKey(TXcomComfortOptions.DEFAULT_UNDO_MOVE_KEY);
  Assert.IsTrue(LUnit.Position = LWalked);
end;

procedure TTestXcomBattleComforts.ConLOpzioneSpentaNonDovrebbeAnnullare;
var
  LUnit: TXcomBattleUnit;
  LWalked: TXcomPosition;
begin
  if not Ready then
    Exit;
  TXcomComfortOptions.SetFlag(FBench.World.Game.Options, TXcomComfortOptions.UNDO_MOVE_ID, False);
  LUnit := FBench.Session.Battle.SelectedUnit;
  WalkOne(LUnit);
  LWalked := LUnit.Position;
  PressKey(TXcomComfortOptions.DEFAULT_UNDO_MOVE_KEY);
  Assert.IsTrue(LUnit.Position = LWalked);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomBattleComforts);

end.
