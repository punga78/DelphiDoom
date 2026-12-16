{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom battlescape library - the step of a       }
{  unit that walks along the path (UnitWalkBState), on a saved battle of the    }
{  scenarios                                                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomBattle.UnitWalkState;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Tests.Shared.Skip, DelphiDoom.XcomMod.MapBlock,
  DelphiDoom.XcomBattle.Types, DelphiDoom.XcomBattle.Model, DelphiDoom.XcomBattle.Action,
  DelphiDoom.XcomBattle.State.Intf, DelphiDoom.XcomBattle.UnitWalkState, DelphiDoom.Tests.XcomBattle.Scene;

type
  [TestFixture]
  [Category('xcom-battle')]
  [Category('xcom-battle-state')]
  TTestXcomUnitWalkState = class(TObject)
  strict private
    FScene: TXcomBattleScene;
    FSoldier: TXcomBattleUnit;
    FAction: TXcomBattleAction;
    FTarget: TXcomPosition;
    function Ready: Boolean;
    function FindPath: Boolean;
    function Walk: IXcomBattleState;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeArrivareAllaDestinazione;
    [Test]
    procedure DovrebbeDareIlNomeDelPasso;
    [Test]
    procedure DovrebbeAlzarsiPrimaDiCamminareSeInGinocchio;
    [Test]
    procedure DovrebbeAvvisareSeInGinocchioNonHaIlTempo;
    [Test]
    procedure DovrebbeRinunciareSeLUnitaEFuoriGioco;
    [Test]
    procedure DovrebbeAbbandonareIlPercorsoSeAnnullato;
    [Test]
    procedure DovrebbeFermarsiSeLaTegolaDiDestinazioneEOccupata;
    [Test]
    procedure DovrebbeFermarsiSeNonHaPiuTempo;
  end;

implementation

function TTestXcomUnitWalkState.Ready: Boolean;
begin
  Result := Assigned(FScene);
  if not Result then
    TTestSkip.Ignore('Senza i dati di TFTD la scena non si costruisce');
end;

procedure TTestXcomUnitWalkState.Setup;
begin
  FScene := TXcomBattleScene.TryCreate('g03_2');
  if not Assigned(FScene) then
    Exit;
  FSoldier := FScene.FindWalker(FACTION_PLAYER);
  FScene.Battle.SelectedUnit := FSoldier;
  FSoldier.SetTimeUnits(100);
  FAction := TXcomBattleAction.Create;
  FAction.Actor := FSoldier;
end;

procedure TTestXcomUnitWalkState.TearDown;
begin
  FAction.Free;
  FreeAndNil(FScene);
end;

function TTestXcomUnitWalkState.FindPath: Boolean;
var
  LX: Integer;
  LY: Integer;
begin
  for LX := 2 to 4 do
    for LY := -3 to 3 do
    begin
      FTarget := FSoldier.Position + TXcomPosition.Make(LX, LY, 0);
      if not Assigned(FScene.Battle.TileAt(FTarget)) then
        Continue;
      FScene.Pathfinding.Calculate(FSoldier, FTarget);
      if FScene.Pathfinding.GetStartDirection <> -1 then
        Exit(True);
    end;
  Result := False;
end;

function TTestXcomUnitWalkState.Walk: IXcomBattleState;
begin
  FAction.Target := FTarget;
  Result := TXcomUnitWalkState.Create(FScene.Battlescape, FAction);
  FScene.Battlescape.StatePushBack(Result);
end;

procedure TTestXcomUnitWalkState.DovrebbeArrivareAllaDestinazione;
begin
  if not Ready then
    Exit;
  Assert.IsTrue(FindPath, 'the scenario has a walkable path');
  Walk;
  Assert.IsTrue(FScene.RunStates, 'the walk ended');
  Assert.IsTrue(FSoldier.Position = FTarget, 'the unit is at the destination');
  Assert.IsTrue(FSoldier.TimeUnits < 100, 'the walk costs time units');
  Assert.AreSame(FSoldier, FScene.Battle.TileAt(FTarget).CurrentUnit);
end;

procedure TTestXcomUnitWalkState.DovrebbeDareIlNomeDelPasso;
begin
  if not Ready then
    Exit;
  Assert.AreEqual('UnitWalkBState', TXcomUnitWalkState.Create(FScene.Battlescape, FAction).StateName);
end;

procedure TTestXcomUnitWalkState.DovrebbeAlzarsiPrimaDiCamminareSeInGinocchio;
begin
  if not Ready then
    Exit;
  Assert.IsTrue(FindPath);
  FSoldier.Kneel(True);
  Walk;
  Assert.IsTrue(FScene.RunStates);
  Assert.IsFalse(FSoldier.IsKneeled, 'it stood up');
  Assert.IsTrue(FSoldier.Position = FTarget);
end;

procedure TTestXcomUnitWalkState.DovrebbeAvvisareSeInGinocchioNonHaIlTempo;
var
  LState: IXcomBattleState;
begin
  if not Ready then
    Exit;
  Assert.IsTrue(FindPath);
  FSoldier.Kneel(True);
  FSoldier.SetTimeUnits(1);
  LState := Walk;
  Assert.IsTrue(FScene.RunStates);
  Assert.AreEqual('STR_NOT_ENOUGH_TIME_UNITS', LState.Action.ResultText);
  Assert.IsFalse(FSoldier.Position = FTarget);
end;

procedure TTestXcomUnitWalkState.DovrebbeRinunciareSeLUnitaEFuoriGioco;
begin
  if not Ready then
    Exit;
  Assert.IsTrue(FindPath);
  FSoldier.Damage(TXcomPosition.Make(0, 0, 0), 10000, 0, True);
  FScene.Battlescape.CheckForCasualties(nil, nil);
  FScene.RunStates;
  Walk;
  Assert.IsTrue(FScene.RunStates);
  Assert.IsFalse(FSoldier.Position = FTarget);
end;

procedure TTestXcomUnitWalkState.DovrebbeAbbandonareIlPercorsoSeAnnullato;
var
  LState: IXcomBattleState;
begin
  if not Ready then
    Exit;
  Assert.IsTrue(FindPath);
  LState := Walk;
  LState.Cancel;
  Assert.AreEqual(-1, FScene.Pathfinding.GetStartDirection, 'the path was dropped');
end;

procedure TTestXcomUnitWalkState.DovrebbeFermarsiSeLaTegolaDiDestinazioneEOccupata;
var
  LAlien: TXcomBattleUnit;
  LBlocker: TXcomTile;
  LOld: TXcomTile;
begin
  if not Ready then
    Exit;
  Assert.IsTrue(FindPath);
  LAlien := FScene.FindWalker(FACTION_HOSTILE);
  Walk;
  // one step is taken, then someone stands where the unit was going
  FScene.Battlescape.HandleState;
  LBlocker := FScene.Battle.TileAt(FSoldier.Destination);
  if (LBlocker <> FScene.Battle.TileAt(FSoldier.Position)) and not Assigned(LBlocker.CurrentUnit) then
  begin
    LOld := LAlien.Tile;
    if Assigned(LOld) and (LOld.CurrentUnit = LAlien) then
      LOld.SetUnit(nil);
    LAlien.SetPosition(LBlocker.Position);
    LBlocker.SetUnit(LAlien, nil);
  end;
  FScene.RunStates;
  Assert.IsFalse(FScene.Battlescape.IsBusy);
end;

procedure TTestXcomUnitWalkState.DovrebbeFermarsiSeNonHaPiuTempo;
begin
  if not Ready then
    Exit;
  Assert.IsTrue(FindPath);
  FSoldier.SetTimeUnits(2);
  Walk;
  Assert.IsTrue(FScene.RunStates);
  Assert.IsFalse(FSoldier.Position = FTarget, 'not enough time units to get there');
end;

end.
