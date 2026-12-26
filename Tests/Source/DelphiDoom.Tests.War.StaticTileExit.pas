{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - a worker on the tile of a building   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.StaticTileExit;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, System.Types, DUnitX.TestFramework, DelphiDoom.War.Ui.Game, DelphiDoom.War.MapUi.Scene,
  DelphiDoom.War.Model.Types, DelphiDoom.Tests.War.UiFakes;

type
  /// <summary>
  ///   A worker whose center is on a tile of a building (issue 253: the long games found workers that stood still for
  ///   minutes, 648 s in the human mission 11). The flow field has no direction on a static tile, the unit then goes
  ///   straight to its waypoint and the avoidance, which sees the buildings around as units that stand, finds no
  ///   velocity. The original keeps every unit out of the tiles of the buildings. Beside the hall a worker a pixel
  ///   out of the distance of its follow, between units that stand, stopped too. On the real DATA.WAR: ignored
  ///   without it
  /// </summary>
  [TestFixture]
  [Category('war')]
  TTestWarStaticTileExit = class(TObject)
  strict private
    FGame: TWarUiGame;
    FAudio: TFakeAudio;
    FAudioIntf: IInterface;
    /// <summary>The tiles a worker did not deliver from, for the message of the failure</summary>
    FFailedTiles: string;
    /// <summary>The trials in which the move of the worker took the step of the port to a free tile (TWarStuckEscape)</summary>
    FEscapes: Integer;
    procedure Start(const ACampaign: string; AMission: Integer; APortRules: Boolean);
    procedure Frames(ACount: Integer);
    function Scene: TWarMapScene;
    function Entity(ASlot: Integer): PWarEntity;
    function FindUnit(AUnitType, APlayer: Integer): Integer;
    procedure Select(ASlot: Integer);
    /// <summary>The types of the states on the stack of the unit, the active one last</summary>
    function StatesOf(ASlot: Integer): string;
    /// <summary>A farm of the player 0 at the tile, made if the level has none there</summary>
    procedure EnsureFarm(const ATile: TPoint);
    /// <summary>The two farms and the hall of the long game</summary>
    procedure PrepareHumanEleven(APortRules: Boolean; out AWorker, ATownHall: Integer);
    /// <summary>
    ///   The worker, carrying 100 gold, has its center at APosition and is ordered to deliver to the hall; the tiles of
    ///   the buildings stay static as the buildings made them (the idle state that the worker leaves frees its tile).
    ///   True if the gold arrives within 30 s. A trial in which the worker took the step of the port to a free tile
    ///   counts in FEscapes: that rule would hide the one of the static tiles that these tests are for
    /// </summary>
    function DeliversFrom(AWorker, ATownHall: Integer; const APosition: TWarVec2): Boolean;
    /// <summary>The static tiles of every building of the player 0, as the buildings made them</summary>
    procedure MarkBuildings;
    /// <summary>How many tiles of the buildings of the player 0 (but the hall) a worker does not deliver from</summary>
    function FailuresFromBuildings(const ACampaign: string; AMission: Integer; APortRules: Boolean;
      out ATrials: Integer): Integer;
  public
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeConsegnareDallaFattoriaTraDueFattorieComeInUmani11;
    [Test]
    procedure DovrebbeRestareFermoNellaFattoriaSenzaLeRegoleDelPort;
    [Test]
    [TestCase('umani 11', 'human,11')]
    [TestCase('umani 2', 'human,2')]
    [TestCase('orchi 2', 'orc,2')]
    procedure DovrebbeConsegnareDaOgniCasellaDegliEdifici(const ACampaign: string; AMission: Integer);
  end;

implementation

uses
  DelphiDoom.War.Level.Types, DelphiDoom.War.Campaign.PortMissions, DelphiDoom.War.Model.UnitClassifier,
  DelphiDoom.War.Model.UnitGeometry, DelphiDoom.War.Model.Math, DelphiDoom.War.Model.StateMachine,
  DelphiDoom.War.Model.State.Types, DelphiDoom.Tests.War.RealData, DelphiDoom.Tests.War.UiRig;

const
  FRAMES_PER_SECOND = 60;
  DELIVERY_SECONDS = 30;
  // the farm and the hall of the case of the long game (human mission 11, 252 s): two farms one over the other on the
  // left of the town hall, the worker in the lower row of the upper one, 0.3 pixels from another worker
  UPPER_FARM_TILE: TPoint = (X: 23; Y: 53);
  LOWER_FARM_TILE: TPoint = (X: 23; Y: 55);
  STUCK_CENTER: TWarVec2 = (X: 368.8; Y: 872.3);

{ TTestWarStaticTileExit }

procedure TTestWarStaticTileExit.TearDown;
begin
  FreeAndNil(FGame);
  FAudioIntf := nil;
end;

procedure TTestWarStaticTileExit.Start(const ACampaign: string; AMission: Integer; APortRules: Boolean);
var
  LOutput: TObject;
begin
  TWarRealData.RequireDataWar;
  FreeAndNil(FGame);
  FAudio := TFakeAudio.Create;
  FAudioIntf := FAudio;
  if APortRules then
    FGame := TWarUiRig.CreateRealMapGame(TWarPortMissions.Create, FAudio)
  else
    FGame := TWarUiRig.CreateRealMapGame(nil, FAudio);
  LOutput := TWarUiRig.RunScript(FGame, [Format('campaign %s %d', [ACampaign, AMission]), 'move 190 100', 'run 10 0'],
    nil);
  LOutput.Free;
  FGame.Canvas.Blitter.Drawing := False;
end;

procedure TTestWarStaticTileExit.Frames(ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    FGame.Manager.RunFrame(Single(1) / Single(60));
    FGame.Manager.BeginInputFrame;
  end;
end;

function TTestWarStaticTileExit.Scene: TWarMapScene;
begin
  Result := FGame.Manager.Scene as TWarMapScene;
end;

function TTestWarStaticTileExit.Entity(ASlot: Integer): PWarEntity;
begin
  Result := Scene.Binding.World.Context.Pool.Slots[ASlot];
end;

function TTestWarStaticTileExit.FindUnit(AUnitType, APlayer: Integer): Integer;
var
  LSlot: Integer;
begin
  for LSlot in Scene.Binding.World.Context.Pool.OfType[WAR_ENTITY_UNIT].ToArray do
    if (Entity(LSlot)^.UnitData.UnitType = AUnitType) and (Entity(LSlot)^.UnitData.Player = APlayer) and
      not Scene.Binding.World.Machine.IsDead(LSlot) then
      Exit(LSlot);
  Result := 0;
end;

procedure TTestWarStaticTileExit.Select(ASlot: Integer);
begin
  Scene.Binding.World.Context.Selection.Clear;
  Scene.Binding.World.Context.Selection.Add(Entity(ASlot)^.Id);
end;

function TTestWarStaticTileExit.StatesOf(ASlot: Integer): string;
var
  LDepth: Integer;
  LMove: PWarStateMove;
  LCenter: TWarVec2;
  LOther: Integer;
begin
  Result := '';
  for LDepth := 0 to Entity(ASlot)^.StateMachine.Depth - 1 do
    Result := Result + Format('%d/', [Entity(ASlot)^.StateMachine.Stack[LDepth].StateType]);
  LMove := PWarStateMove(Scene.Binding.World.Machine.FindState(ASlot, WAR_STATE_MOVE));
  if Assigned(LMove) and (LMove^.WaypointsCount > 1) then
    Result := Result + Format(' verso %.1f,%.1f preferita %.2f,%.2f scelta %.2f,%.2f', [
      LMove^.Waypoints[LMove^.WaypointsCount - 1].X, LMove^.Waypoints[LMove^.WaypointsCount - 1].Y,
      LMove^.RvoPreferredVelocity.X, LMove^.RvoPreferredVelocity.Y, LMove^.RvoAdjustedVelocity.X,
      LMove^.RvoAdjustedVelocity.Y]);
  // the units close enough to stop it
  LCenter := TWarUnitGeometry.CenterPosition(Entity(ASlot));
  for LOther in Scene.Binding.World.Context.Pool.OfType[WAR_ENTITY_UNIT].ToArray do
    if (LOther <> ASlot) and (TWarModelMath.DistanceSqr(TWarUnitGeometry.CenterPosition(Entity(LOther)),
      LCenter) < 40 * 40) then
      Result := Result + Format(' [vicino tipo %d in %.1f,%.1f stati %d]', [Entity(LOther)^.UnitData.UnitType,
        TWarUnitGeometry.CenterPosition(Entity(LOther)).X, TWarUnitGeometry.CenterPosition(Entity(LOther)).Y,
        Entity(LOther)^.StateMachine.Stack[Entity(LOther)^.StateMachine.Depth - 1].StateType]);
end;

procedure TTestWarStaticTileExit.MarkBuildings;
var
  LSlot: Integer;
  LEntity: PWarEntity;
begin
  for LSlot in Scene.Binding.World.Context.Pool.OfType[WAR_ENTITY_UNIT].ToArray do
  begin
    LEntity := Entity(LSlot);
    if (LEntity^.UnitData.Player = 0) and TWarUnitClassifier.IsBuilding(LEntity^.UnitData.UnitType) then
      Scene.Binding.World.Context.Occupancy.SetStaticEntity(Trunc(LEntity^.Position.X / WAR_MODEL_MEGA_TILE),
        Trunc(LEntity^.Position.Y / WAR_MODEL_MEGA_TILE), LEntity^.UnitData.SizeX, LEntity^.UnitData.SizeY,
        LEntity^.Id);
  end;
end;

function TTestWarStaticTileExit.DeliversFrom(AWorker, ATownHall: Integer; const APosition: TWarVec2): Boolean;
var
  LTile: TWarVec2;
  LGold: Integer;
  LFrame: Integer;
  LMove: PWarStateMove;
  LEscaped: Boolean;
begin
  // a worker that does nothing: the idle state has made its tile static
  Select(AWorker);
  Scene.Binding.Commands.Movement.Stop;
  Frames(2);
  LTile := TWarUnitGeometry.CenterTile(Entity(AWorker));
  Scene.Binding.World.Context.Occupancy.SetFreeTiles(Trunc(LTile.X), Trunc(LTile.Y), 1, 1);
  TWarUnitGeometry.SetCenterPosition(Entity(AWorker), APosition);
  Entity(AWorker)^.UnitData.Amount := 100;
  Entity(AWorker)^.UnitData.ResourceKind := wrkGold;
  LGold := Scene.Binding.World.Context.Players[0]^.Gold;
  Select(AWorker);
  Scene.Binding.Commands.Gather.Deliver(ATownHall);
  Frames(1);
  // the idle state that the worker has left freed the tile it stood on: the building is whole again, and so is the
  // flow field of the hall
  MarkBuildings;
  Scene.Binding.World.Context.Steering.RefreshFlowField(Entity(ATownHall)^.Position);
  LFrame := 0;
  LEscaped := False;
  while (LFrame < DELIVERY_SECONDS * FRAMES_PER_SECOND) and (Scene.Binding.World.Context.Players[0]^.Gold = LGold) do
  begin
    Frames(1);
    Inc(LFrame);
    LMove := PWarStateMove(Scene.Binding.World.Machine.FindState(AWorker, WAR_STATE_MOVE));
    if Assigned(LMove) and LMove^.Escaping then
      LEscaped := True;
  end;
  if LEscaped then
    Inc(FEscapes);
  Result := Scene.Binding.World.Context.Players[0]^.Gold > LGold;
  // out of the hall with nothing to do
  Frames(2 * FRAMES_PER_SECOND);
end;

function TTestWarStaticTileExit.FailuresFromBuildings(const ACampaign: string; AMission: Integer; APortRules: Boolean;
  out ATrials: Integer): Integer;
var
  LWorker: Integer;
  LTownHall: Integer;
  LBuildings: TArray<Integer>;
  LSlot: Integer;
  LEntity: PWarEntity;
  LX: Integer;
  LY: Integer;
  LLeft: Integer;
  LTop: Integer;
  LCenter: TWarVec2;
begin
  Start(ACampaign, AMission, APortRules);
  if ACampaign = 'orc' then
  begin
    LWorker := FindUnit(WAR_UNIT_PEON, 0);
    LTownHall := FindUnit(WAR_UNIT_TOWNHALL_ORCS, 0);
  end
  else
  begin
    LWorker := FindUnit(WAR_UNIT_PEASANT, 0);
    LTownHall := FindUnit(WAR_UNIT_TOWNHALL_HUMANS, 0);
  end;
  Assert.IsTrue((LWorker <> 0) and (LTownHall <> 0), 'un lavoratore e il municipio');
  LBuildings := Scene.Binding.World.Context.Pool.OfType[WAR_ENTITY_UNIT].ToArray;
  ATrials := 0;
  FFailedTiles := '';
  FEscapes := 0;
  Result := 0;
  for LSlot in LBuildings do
  begin
    LEntity := Entity(LSlot);
    if (LSlot = LTownHall) or (LEntity^.UnitData.Player <> 0) or
      not TWarUnitClassifier.IsBuilding(LEntity^.UnitData.UnitType) then
      Continue;
    LLeft := Trunc(LEntity^.Position.X / WAR_MODEL_MEGA_TILE);
    LTop := Trunc(LEntity^.Position.Y / WAR_MODEL_MEGA_TILE);
    for LY := LTop to LTop + LEntity^.UnitData.SizeY - 1 do
      for LX := LLeft to LLeft + LEntity^.UnitData.SizeX - 1 do
      begin
        Inc(ATrials);
        LCenter.X := LX * WAR_MODEL_MEGA_TILE + WAR_MODEL_MEGA_TILE div 2;
        LCenter.Y := LY * WAR_MODEL_MEGA_TILE + WAR_MODEL_MEGA_TILE div 2;
        if not DeliversFrom(LWorker, LTownHall, LCenter) then
        begin
          Inc(Result);
          FFailedTiles := FFailedTiles + Format(' %d,%d (tipo %d, ora in %.1f,%.1f, stati %s)', [LX, LY,
            LEntity^.UnitData.UnitType, Entity(LWorker)^.Position.X, Entity(LWorker)^.Position.Y,
            StatesOf(LWorker)]);
        end;
      end;
  end;
end;

procedure TTestWarStaticTileExit.EnsureFarm(const ATile: TPoint);
var
  LSlot: Integer;
begin
  for LSlot in Scene.Binding.World.Context.Pool.OfType[WAR_ENTITY_UNIT].ToArray do
    if TWarUnitClassifier.IsBuilding(Entity(LSlot)^.UnitData.UnitType) and
      (Trunc(Entity(LSlot)^.Position.X / WAR_MODEL_MEGA_TILE) = ATile.X) and
      (Trunc(Entity(LSlot)^.Position.Y / WAR_MODEL_MEGA_TILE) = ATile.Y) then
      Exit;
  Assert.IsTrue(Scene.Binding.World.Entities.CreateUnit(WAR_UNIT_FARM_HUMANS, ATile.X, ATile.Y, 0, wrkNone, 0,
    True) <> 0, 'fattoria');
end;

procedure TTestWarStaticTileExit.PrepareHumanEleven(APortRules: Boolean; out AWorker, ATownHall: Integer);
begin
  Start('human', 11, APortRules);
  AWorker := FindUnit(WAR_UNIT_PEASANT, 0);
  ATownHall := FindUnit(WAR_UNIT_TOWNHALL_HUMANS, 0);
  Assert.IsTrue((AWorker <> 0) and (ATownHall <> 0), 'un contadino e il municipio');
  Assert.IsTrue((Trunc(Entity(ATownHall)^.Position.X / WAR_MODEL_MEGA_TILE) = 25) and
    (Trunc(Entity(ATownHall)^.Position.Y / WAR_MODEL_MEGA_TILE) = 55), 'municipio in 25,55');
  EnsureFarm(UPPER_FARM_TILE);
  EnsureFarm(LOWER_FARM_TILE);
  Frames(2);
end;

procedure TTestWarStaticTileExit.DovrebbeConsegnareDallaFattoriaTraDueFattorieComeInUmani11;
var
  LWorker: Integer;
  LTownHall: Integer;
begin
  PrepareHumanEleven(True, LWorker, LTownHall);
  FEscapes := 0;
  Assert.IsTrue(DeliversFrom(LWorker, LTownHall, STUCK_CENTER), 'l''oro arriva al municipio');
  Assert.AreEqual(0, FEscapes,
    'esce dalla fattoria con la regola delle caselle fisse, non col passo verso una casella libera');
end;

procedure TTestWarStaticTileExit.DovrebbeRestareFermoNellaFattoriaSenzaLeRegoleDelPort;
var
  LWorker: Integer;
  LTownHall: Integer;
begin
  // the C (the golden files) has no rule for it: the worker stays where it is, as in the long game
  PrepareHumanEleven(False, LWorker, LTownHall);
  Assert.IsFalse(DeliversFrom(LWorker, LTownHall, STUCK_CENTER), 'senza le regole del port resta fermo come nel C');
end;

procedure TTestWarStaticTileExit.DovrebbeConsegnareDaOgniCasellaDegliEdifici(const ACampaign: string;
  AMission: Integer);
var
  LTrials: Integer;
  LFailures: Integer;
begin
  LFailures := FailuresFromBuildings(ACampaign, AMission, True, LTrials);
  Assert.IsTrue(LTrials > 0, 'caselle provate');
  Assert.AreEqual(0, LFailures, Format('%s %d: %d caselle su %d:%s', [ACampaign, AMission, LFailures, LTrials,
    FFailedTiles]));
  // here the step to a free tile is taken too (17 trials of 34 in human 11, 1 of 4 in orc 2, after the static tile,
  // beside the hall): the rule of the static tiles is guarded by the case of human 11 above
end;

end.
