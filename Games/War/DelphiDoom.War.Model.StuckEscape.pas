{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - a unit that the avoidance keeps still steps to    }
{  the nearest free tile                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Model.StuckEscape;

{$I DelphiDoom.War.inc}

{$R-}
{$Q-}

interface

uses
  DelphiDoom.War.Model.Types, DelphiDoom.War.Model.State.Types, DelphiDoom.War.Model.Context,
  DelphiDoom.War.Model.StateMachine;

const
  /// <summary>
  ///   Seconds of an adjusted velocity of at most 1 pixel per second before the step: after the 1.5 of the recovery of
  ///   the avoidance of the remake, before the 3 after which the move gives up
  /// </summary>
  WAR_ESCAPE_AFTER_TIME: Single = 2.0;
  /// <summary>
  ///   The longest step, in seconds. A move that does not get closer to its goal gives up 3 seconds after its last
  ///   progress, so most steps end with their move; a step that is progress goes on at most this long
  /// </summary>
  WAR_ESCAPE_MAX_TIME: Single = 1.5;
  /// <summary>How far, in tiles, a free tile is looked for</summary>
  WAR_ESCAPE_SEARCH_RADIUS = 2;

type
  /// <summary>
  ///   Rule of the port for the movement (issue #253, only with TWarModelContext.PortMovement): a moving worker
  ///   (peasant or peon; a soldier stands as in the remake) whose adjusted velocity has stayed at about zero for WAR_ESCAPE_AFTER_TIME seconds (Progress.LowVelocityTime: the
  ///   avoidance chose to stand between units that stand or march beside it) goes straight to the center of the nearest
  ///   free tile, past the avoidance. Nearest: the eight tiles around the tile of its center first, then the ones two
  ///   tiles away; among those of the same ring the one nearest to the next waypoint. Free: inside the map, empty for the
  ///   probe of the occupancy (no building, tree or unit that stands) and with the center of no other unit on it. The
  ///   count of the progress of the move goes on: a move that does not get closer to its goal gives up after 3 seconds
  ///   as before (and a follow that is in range then ends, TWarFollowState), from the tile where the step brought it.
  ///   The remake has no such rule: a unit stood until the move gave up and the follow pushed the same move again, for
  ///   minutes (docs\WAR1_DIFFERENZE.md, section 4, points 10, 11 and 13). The probe is asked only while a step is
  ///   looked for, not during it
  /// </summary>
  TWarStuckEscape = class
  strict private
    /// <summary>
    ///   The center of the free tile nearest to the tile of APosition and, in its ring, to AGoal (ties: the first in rows
    ///   from the top left); False if there is none within WAR_ESCAPE_SEARCH_RADIUS tiles
    /// </summary>
    class function TryFindTile(AContext: TWarModelContext; ASlot: Integer; const APosition, AGoal: TWarVec2;
      out ATarget: TWarVec2): Boolean; static;
    /// <summary>True if the center of a unit other than ASlot is on the tile</summary>
    class function HasUnitCenterOn(AContext: TWarModelContext; ASlot, ATileX, ATileY: Integer): Boolean; static;
    /// <summary>The step is over; another one needs WAR_ESCAPE_AFTER_TIME seconds of low velocity again</summary>
    class procedure Finish(AState: PWarStateMove); static;
  public
    /// <summary>
    ///   A pass of the move states, after the adjusted velocity: starts, goes on with or ends the step of a worker to the
    ///   nearest free tile, writing its adjusted velocity; the other units are left as they are
    /// </summary>
    class procedure Apply(AMachine: TWarStateMachine; ASlot: Integer; AState: PWarStateMove); static;
  end;

implementation

uses
  System.Generics.Collections, DelphiDoom.War.Level.Types, DelphiDoom.War.Map.PathGrid, DelphiDoom.War.Model.Math,
  DelphiDoom.War.Model.UnitClassifier, DelphiDoom.War.Model.UnitGeometry;

const
  TILE_WIDTH: Single = 16.0;
  HALF_TILE_WIDTH: Single = 8.0;
  // MOVE_EPSILON of the move state: closer than this the unit is on the center
  ARRIVAL_DISTANCE: Single = 0.5;

{ TWarStuckEscape }

class function TWarStuckEscape.HasUnitCenterOn(AContext: TWarModelContext; ASlot, ATileX, ATileY: Integer): Boolean;
var
  LUnits: TList<Integer>;
  LIndex: Integer;
  LOther: PWarEntity;
  LTile: TWarVec2;
begin
  Result := False;
  LUnits := AContext.Pool.OfType[WAR_ENTITY_UNIT];
  for LIndex := 0 to LUnits.Count - 1 do
  begin
    if LUnits[LIndex] = ASlot then
      Continue;
    LOther := AContext.Pool.Slots[LUnits[LIndex]];
    if not LOther^.HasUnit then
      Continue;
    LTile := TWarModelMath.MapToTile(TWarUnitGeometry.CenterPosition(LOther));
    if (Trunc(LTile.X) = ATileX) and (Trunc(LTile.Y) = ATileY) then
      Exit(True);
  end;
end;

class function TWarStuckEscape.TryFindTile(AContext: TWarModelContext; ASlot: Integer;
  const APosition, AGoal: TWarVec2; out ATarget: TWarVec2): Boolean;
var
  LTile: TWarVec2;
  LTileX: Integer;
  LTileY: Integer;
  LRing: Integer;
  LX: Integer;
  LY: Integer;
  LCenter: TWarVec2;
  LDistanceSqr: Single;
  LBestSqr: Single;
begin
  Result := False;
  ATarget := TWarModelMath.Vec(0, 0);
  LBestSqr := 0;
  LTile := TWarModelMath.MapToTile(APosition);
  LTileX := Trunc(LTile.X);
  LTileY := Trunc(LTile.Y);
  for LRing := 1 to WAR_ESCAPE_SEARCH_RADIUS do
  begin
    for LY := LTileY - LRing to LTileY + LRing do
      for LX := LTileX - LRing to LTileX + LRing do
      begin
        // only the border of the square: the inner tiles belong to a nearer ring
        if (Abs(LX - LTileX) <> LRing) and (Abs(LY - LTileY) <> LRing) then
          Continue;
        if not TWarPathGrid.IsInside(LX, LY) then
          Continue;
        LCenter.X := LX * TILE_WIDTH;
        LCenter.X := LCenter.X + HALF_TILE_WIDTH;
        LCenter.Y := LY * TILE_WIDTH;
        LCenter.Y := LCenter.Y + HALF_TILE_WIDTH;
        LDistanceSqr := TWarModelMath.DistanceSqr(AGoal, LCenter);
        if Result and not (LDistanceSqr < LBestSqr) then
          Continue;
        if not AContext.Probe.IsEmpty(LX, LY) then
          Continue;
        if HasUnitCenterOn(AContext, ASlot, LX, LY) then
          Continue;
        ATarget := LCenter;
        LBestSqr := LDistanceSqr;
        Result := True;
      end;
    if Result then
      Exit;
  end;
end;

class procedure TWarStuckEscape.Finish(AState: PWarStateMove);
begin
  AState^.Escaping := False;
  AState^.EscapeTime := 0;
  AState^.Progress.LowVelocityTime := 0;
end;

class procedure TWarStuckEscape.Apply(AMachine: TWarStateMachine; ASlot: Integer; AState: PWarStateMove);
var
  LContext: TWarModelContext;
  LEntity: PWarEntity;
  LPosition: TWarVec2;
  LToTarget: TWarVec2;
  LDistanceSqr: Single;
  LArrivalSqr: Single;
  LDistance: Single;
  LSpeed: Single;
  LStep: Single;
  LDeltaTime: Single;
  LInverse: Single;
begin
  if AState^.WaypointsIndex >= AState^.WaypointsCount - 1 then
    Exit;
  LContext := AMachine.Context;
  LEntity := LContext.Pool.Slots[ASlot];
  // only peasants and peons (decision of the user, issue #253): a soldier that stands keeps its place in the fight
  if not TWarUnitClassifier.IsWorker(LEntity^.UnitData.UnitType) then
    Exit;
  LPosition := TWarUnitGeometry.CenterPosition(LEntity);
  if not AState^.Escaping then
  begin
    if AState^.Progress.LowVelocityTime < WAR_ESCAPE_AFTER_TIME then
      Exit;
    if not TryFindTile(LContext, ASlot, LPosition, AState^.Waypoints[AState^.WaypointsIndex + 1],
      AState^.EscapeTarget) then
      Exit;
    AState^.Escaping := True;
    AState^.EscapeTime := 0;
  end;
  LToTarget := TWarModelMath.Sub(AState^.EscapeTarget, LPosition);
  LDistanceSqr := TWarModelMath.LengthSqr(LToTarget);
  LArrivalSqr := ARRIVAL_DISTANCE * ARRIVAL_DISTANCE;
  if (LDistanceSqr < LArrivalSqr) or not (AState^.EscapeTime < WAR_ESCAPE_MAX_TIME) then
  begin
    Finish(AState);
    Exit;
  end;
  LDeltaTime := LContext.Clock^.DeltaTime;
  AState^.EscapeTime := AState^.EscapeTime + LDeltaTime;
  LSpeed := LContext.UnitSpeed(LEntity^.UnitData.UnitType, LEntity^.UnitData.Speed);
  LDistance := Sqrt(LDistanceSqr);
  LStep := LSpeed * LDeltaTime;
  // the last step stops on the center instead of going past it
  if (LDeltaTime > 0) and (LStep > LDistance) then
  begin
    LInverse := 1 / LDeltaTime;
    AState^.RvoAdjustedVelocity := TWarModelMath.Scale(LToTarget, LInverse);
  end
  else
  begin
    LToTarget := TWarModelMath.Normalize(LToTarget);
    AState^.RvoAdjustedVelocity := TWarModelMath.Scale(LToTarget, LSpeed);
  end;
end;

end.
