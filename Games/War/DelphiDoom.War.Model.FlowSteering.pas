{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the units move around obstacles and each other    }
{                                                                              }
{  Port of war1 (acoto87/war1), war_state_machine_move.c (updatePreferred-     }
{  Velocity, updateAdjustedVelocity), war_rvo.c (wrvo_gatherNeighbours) and    }
{  the use of the flow fields of war_pathfinder.c, (c) 2019 Alejandro Coto     }
{  Gutierrez, zlib License (see Games\War\LICENSE-war1.txt). This is an        }
{  altered version, not the original.                                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Model.FlowSteering;

{$I DelphiDoom.War.inc}

{$R-}
{$Q-}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.War.Map.PathGrid, DelphiDoom.War.Model.Types, DelphiDoom.War.Model.State.Types,
  DelphiDoom.War.Model.Context, DelphiDoom.War.Model.StateMachine, DelphiDoom.War.Model.Intf,
  DelphiDoom.War.Model.Rvo, DelphiDoom.War.Path.FlowFields, DelphiDoom.War.Path.FlowField, DelphiDoom.War.Path.Intf;

type
  /// <summary>
  ///   IWarMovementSteering as the original does it: a unit that moves asks the flow field of the tile of its next waypoint
  ///   (made the first time it is asked and then kept) which way to go, and chooses its velocity among the 34 of
  ///   TWarRvo with the units that are within 5 tiles as obstacles. The static units (a unit that stands still, a
  ///   building, a tree) are in the grid of the flow field; the moving ones are the neighbors of the avoidance, taken
  ///   from the grid of the units of the tic before (Context.UnitGrid) with their position of now and the velocity that
  ///   their move state kept. The two passes loop over the moving units themselves (TWarMoveState.ForEachActive)
  /// </summary>
  TWarFlowSteering = class(TInterfacedObject, IWarMovementSteering, IWarFlowFieldSource, IWarSteeringState)
  strict private
    FMachine: TWarStateMachine;
    FContext: TWarModelContext;
    FFields: TWarFlowFields;
    FNeighbours: TWarRvoNeighbours;
    procedure PreferredPass(AMachine: TWarStateMachine; ASlot: Integer; AState: PWarStateMove);
    procedure AdjustedPass(AMachine: TWarStateMachine; ASlot: Integer; AState: PWarStateMove);
    procedure GatherNeighbours(ASelfId: Word; const ACentre: TWarVec2; ARadius: Single);
    /// <summary>
    ///   Rule of the port (issue 253): from a tile that the field does not reach (a static one), the unit vector
    ///   towards the center of the neighbor tile with the cheapest way to the goal. False on the goal tile and when no
    ///   neighbor is reached
    /// </summary>
    class function TryLeaveTile(const AField: TWarFlowField; ATileX, ATileY: Integer; const APosition: TWarVec2;
      out ADirection: TWarVec2): Boolean; static;
    /// <summary>
    ///   The tile of the goal of a flow field, inside the map. A difference of the port (issue 253): the point of a
    ///   target closest to the attacker (TWarTargetGeometry.PointOnTarget) is on the rectangle of the target, which
    ///   can stick out of the map by up to half a tile when its center is on the first row or column; the original
    ///   then asks for the field of tile -1 (an assert, or memory before the array), the port gave EWarException and
    ///   the program closed. Inside the map the tile is the one of the original
    /// </summary>
    class procedure GoalTile(const APosition: TWarVec2; out ATileX, ATileY: Integer); static;
  public
    /// <summary>
    ///   The machine gives the context and the states; the grid of what is occupied is the one of the flow fields (not
    ///   owned). The steering owns the flow fields
    /// </summary>
    constructor Create(const AMachine: TWarStateMachine; const AGrid: TWarPathGrid);
    destructor Destroy; override;
    /// <summary>IWarMovementSteering: the velocity that every moving unit wants, along its flow field</summary>
    procedure UpdatePreferredVelocities;
    /// <summary>IWarMovementSteering: the velocity that every moving unit gets with the other units around it</summary>
    procedure UpdateAdjustedVelocities;
    /// <summary>IWarMovementSteering: the field of the goal is made again from the grid of now</summary>
    procedure RefreshFlowField(const AGoalPosition: TWarVec2);
    /// <summary>IWarMovementSteering: the field of the target of a move command is made before the orders</summary>
    procedure PlanMove(const ATargetPosition: TWarVec2);
    /// <summary>IWarSteeringState: the flow fields (the neighbors of the avoidance are of the moment)</summary>
    procedure SaveTo(const AStream: TStream);
    /// <summary>IWarSteeringState: the flow fields are replaced with the saved ones</summary>
    procedure LoadFrom(const AStream: TStream);
    /// <summary>IWarFlowFieldSource: wpath_computeFlowField, for the debug drawing of the flow field</summary>
    function ComputeFlowField(ATileX, ATileY: Integer): TWarFlowField;
    /// <summary>
    ///   wrvo_gatherNeighbours for a unit at ACentre within ARadius pixels, in the order of the original (cells by row,
    ///   the last unit put in a cell first, at most 16); the result is the list that the avoidance gets
    /// </summary>
    procedure Neighbours(ASelfId: Word; const ACentre: TWarVec2; ARadius: Single; out AResult: TWarRvoNeighbours);
    /// <summary>The flow fields of the map (what the tests look at)</summary>
    property Fields: TWarFlowFields read FFields;
  end;

implementation

uses
  System.Math, DelphiDoom.War.Types, DelphiDoom.War.Level.Types, DelphiDoom.War.Path.Types, DelphiDoom.War.Map.Grid,
  DelphiDoom.War.Model.UnitGeometry,
  DelphiDoom.War.Model.Math, DelphiDoom.War.Model.State.Move;

const
  // MOVE_BASE_RVO_RADIUS_PX, MOVE_RECOVERY_RVO_RADIUS_PX (MEGA_TILE_WIDTH * 0.45f and * 0.60f), SEARCH_RADIUS_PX (* 5.0f)
  BASE_RADIUS: Single = 7.2;
  RECOVERY_RADIUS: Single = 9.6;
  SEARCH_RADIUS: Single = 80.0;
  // MEGA_TILE_WIDTH as a float
  TILE_WIDTH: Single = 16.0;
  HALF_TILE_WIDTH: Single = 8.0;
  // the flow field is zero where the unit has arrived: a vector shorter than this is no direction (0.0001f)
  NO_DIRECTION_LENGTH_SQR: Single = 0.0001;

{ TWarFlowSteering }

constructor TWarFlowSteering.Create(const AMachine: TWarStateMachine; const AGrid: TWarPathGrid);
begin
  inherited Create;
  FMachine := AMachine;
  FContext := AMachine.Context;
  FFields := TWarFlowFields.Create(AGrid);
end;

destructor TWarFlowSteering.Destroy;
begin
  FFields.Free;
  inherited;
end;

procedure TWarFlowSteering.SaveTo(const AStream: TStream);
begin
  FFields.SaveTo(AStream);
end;

procedure TWarFlowSteering.LoadFrom(const AStream: TStream);
begin
  FFields.LoadFrom(AStream);
end;

procedure TWarFlowSteering.UpdatePreferredVelocities;
begin
  TWarMoveState.ForEachActive(FMachine, PreferredPass);
end;

procedure TWarFlowSteering.UpdateAdjustedVelocities;
begin
  TWarMoveState.ForEachActive(FMachine, AdjustedPass);
end;

class procedure TWarFlowSteering.GoalTile(const APosition: TWarVec2; out ATileX, ATileY: Integer);
var
  LTile: TWarVec2;
begin
  LTile := TWarModelMath.MapToTile(APosition);
  ATileX := EnsureRange(Trunc(LTile.X), 0, WAR_MAP_TILES_WIDTH - 1);
  ATileY := EnsureRange(Trunc(LTile.Y), 0, WAR_MAP_TILES_HEIGHT - 1);
end;

procedure TWarFlowSteering.PlanMove(const ATargetPosition: TWarVec2);
var
  LTileX: Integer;
  LTileY: Integer;
begin
  GoalTile(ATargetPosition, LTileX, LTileY);
  FFields.Compute(LTileX, LTileY);
end;

function TWarFlowSteering.ComputeFlowField(ATileX, ATileY: Integer): TWarFlowField;
begin
  Result := FFields.Compute(ATileX, ATileY);
end;

procedure TWarFlowSteering.RefreshFlowField(const AGoalPosition: TWarVec2);
var
  LTileX: Integer;
  LTileY: Integer;
begin
  GoalTile(AGoalPosition, LTileX, LTileY);
  FFields.Compute(LTileX, LTileY);
end;

// updatePreferredVelocity
procedure TWarFlowSteering.PreferredPass(AMachine: TWarStateMachine; ASlot: Integer; AState: PWarStateMove);
var
  LEntity: PWarEntity;
  LPosition: TWarVec2;
  LTile: TWarVec2;
  LNext: TWarVec2;
  LNextTileX: Integer;
  LNextTileY: Integer;
  LField: TWarFlowField;
  LDirection: TWarVec2;
begin
  if AState^.WaypointsIndex >= AState^.WaypointsCount - 1 then
    Exit;
  LEntity := FContext.Pool.Slots[ASlot];
  LPosition := TWarUnitGeometry.CenterPosition(LEntity);
  LTile := TWarModelMath.MapToTile(LPosition);
  LNext := AState^.Waypoints[AState^.WaypointsIndex + 1];
  GoalTile(LNext, LNextTileX, LNextTileY);
  // the field of the tile of the next waypoint (made now if nobody asked for it before)
  LField := FFields.Ensure(LNextTileX, LNextTileY);
  LDirection := LField.Sample(Trunc(LTile.X), Trunc(LTile.Y));
  // a zero direction (the goal tile, or a tile that is not in the field): straight to the next waypoint; with the rule
  // of the port, out of a tile that the field does not reach towards the neighbor with the cheapest way (issue 253)
  if TWarModelMath.LengthSqr(LDirection) < NO_DIRECTION_LENGTH_SQR then
  begin
    if not (FContext.PortMovement and TryLeaveTile(LField, Trunc(LTile.X), Trunc(LTile.Y), LPosition,
      LDirection)) then
    begin
      LDirection := TWarModelMath.Sub(LNext, LPosition);
      LDirection := TWarModelMath.Normalize(LDirection);
    end;
  end;
  TWarMoveState.SetPreferredVelocity(FContext, LEntity, AState, LPosition, LDirection);
end;

class function TWarFlowSteering.TryLeaveTile(const AField: TWarFlowField; ATileX, ATileY: Integer;
  const APosition: TWarVec2; out ADirection: TWarVec2): Boolean;
var
  LBestCost: Integer;
  LBestX: Integer;
  LBestY: Integer;
  LDirectionIndex: Integer;
  LX: Integer;
  LY: Integer;
  LCost: Integer;
  LTarget: TWarVec2;
begin
  Result := False;
  // the goal tile (cost 0) has no direction because the unit is there: not a tile to leave
  if AField.Cost[ATileY * WAR_MAP_TILES_WIDTH + ATileX] <> WAR_FLOW_UNREACHED then
    Exit;
  LBestCost := WAR_FLOW_UNREACHED;
  LBestX := 0;
  LBestY := 0;
  for LDirectionIndex := 0 to WAR_PATH_DIRECTION_COUNT - 1 do
  begin
    LX := ATileX + WAR_PATH_DIR_X[LDirectionIndex];
    LY := ATileY + WAR_PATH_DIR_Y[LDirectionIndex];
    if not TWarPathGrid.IsInside(LX, LY) then
      Continue;
    LCost := AField.Cost[LY * WAR_MAP_TILES_WIDTH + LX];
    if LCost < LBestCost then
    begin
      LBestCost := LCost;
      LBestX := LX;
      LBestY := LY;
    end;
  end;
  if LBestCost = WAR_FLOW_UNREACHED then
    Exit;
  LTarget.X := LBestX * TILE_WIDTH;
  LTarget.X := LTarget.X + HALF_TILE_WIDTH;
  LTarget.Y := LBestY * TILE_WIDTH;
  LTarget.Y := LTarget.Y + HALF_TILE_WIDTH;
  ADirection := TWarModelMath.Sub(LTarget, APosition);
  ADirection := TWarModelMath.Normalize(ADirection);
  Result := TWarModelMath.LengthSqr(ADirection) >= NO_DIRECTION_LENGTH_SQR;
end;

// updateAdjustedVelocity
procedure TWarFlowSteering.AdjustedPass(AMachine: TWarStateMachine; ASlot: Integer; AState: PWarStateMove);
var
  LEntity: PWarEntity;
  LPosition: TWarVec2;
  LSpeed: Single;
  LRadius: Single;
begin
  LEntity := FContext.Pool.Slots[ASlot];
  LPosition := TWarUnitGeometry.CenterPosition(LEntity);
  LSpeed := FContext.UnitSpeed(LEntity^.UnitData.UnitType, LEntity^.UnitData.Speed);
  if AState^.Progress.RecoveryAttempt >= 2 then
    LRadius := RECOVERY_RADIUS
  else
    LRadius := BASE_RADIUS;
  GatherNeighbours(LEntity^.Id, LPosition, SEARCH_RADIUS);
  AState^.RvoAdjustedVelocity := TWarRvo.ComputeNewVelocity(AState^.RvoPreferredVelocity, LPosition,
    AState^.RvoVelocity, LRadius, LSpeed, FContext.Clock^.DeltaTime, FNeighbours);
  // what the debug drawing of the avoidance reads (rvoPosition and rvoNumCandidates; the candidates are always 34)
  AState^.RvoPosition := LPosition;
  AState^.RvoNumCandidates := WAR_RVO_MAX_CANDIDATES;
end;

procedure TWarFlowSteering.Neighbours(ASelfId: Word; const ACentre: TWarVec2; ARadius: Single;
  out AResult: TWarRvoNeighbours);
begin
  GatherNeighbours(ASelfId, ACentre, ARadius);
  AResult := FNeighbours;
end;

// wrvo_gatherNeighbours
procedure TWarFlowSteering.GatherNeighbours(ASelfId: Word; const ACentre: TWarVec2; ARadius: Single);
var
  LGrid: TWarMapGrid;
  LTile: TWarVec2;
  LReach: Single;
  LValue: Single;
  LXMin: Integer;
  LXMax: Integer;
  LYMin: Integer;
  LYMax: Integer;
  LGy: Integer;
  LGx: Integer;
  LSlot: Integer;
  LOther: PWarEntity;
  LPosition: TWarVec2;
  LDx: Single;
  LDy: Single;
  LDistanceSqr: Single;
  LRadiusSqr: Single;
  LState: PWarStateMove;
begin
  FNeighbours.Count := 0;
  LGrid := FContext.UnitGrid;
  if not Assigned(LGrid) then
    Exit;
  LTile := TWarModelMath.MapToTile(ACentre);
  LReach := ARadius / TILE_WIDTH;
  LValue := LTile.X - LReach;
  LValue := LValue / WAR_MAP_GRID_TILE_SIZE;
  LXMin := Max(0, Floor(LValue));
  LValue := LTile.X + LReach;
  LValue := LValue / WAR_MAP_GRID_TILE_SIZE;
  LXMax := Min(WAR_MAP_GRID_TILES_WIDTH - 1, Floor(LValue));
  LValue := LTile.Y - LReach;
  LValue := LValue / WAR_MAP_GRID_TILE_SIZE;
  LYMin := Max(0, Floor(LValue));
  LValue := LTile.Y + LReach;
  LValue := LValue / WAR_MAP_GRID_TILE_SIZE;
  LYMax := Min(WAR_MAP_GRID_TILES_HEIGHT - 1, Floor(LValue));
  LRadiusSqr := ARadius * ARadius;
  LGy := LYMin;
  while (LGy <= LYMax) and (FNeighbours.Count < WAR_RVO_MAX_NEIGHBOURS) do
  begin
    LGx := LXMin;
    while (LGx <= LXMax) and (FNeighbours.Count < WAR_RVO_MAX_NEIGHBOURS) do
    begin
      LSlot := LGrid.Head(LGy * WAR_MAP_GRID_TILES_WIDTH + LGx);
      while (LSlot >= 0) and (FNeighbours.Count < WAR_RVO_MAX_NEIGHBOURS) do
      begin
        // what is in the slot now, not what was when the grid was built
        LOther := FContext.Pool.Slots[LSlot];
        if (LOther^.Id <> ASelfId) and LOther^.HasUnit then
        begin
          LPosition := TWarUnitGeometry.CenterPosition(LOther);
          LDx := LPosition.X - ACentre.X;
          LDy := LPosition.Y - ACentre.Y;
          LDx := LDx * LDx;
          LDy := LDy * LDy;
          LDistanceSqr := LDx + LDy;
          if not (LDistanceSqr > LRadiusSqr) then
          begin
            // the last velocity of its move state (zero if it is not moving)
            FNeighbours.Items[FNeighbours.Count].Position := LPosition;
            FNeighbours.Items[FNeighbours.Count].Velocity.X := 0;
            FNeighbours.Items[FNeighbours.Count].Velocity.Y := 0;
            if LOther^.HasStateMachine then
            begin
              LState := PWarStateMove(FMachine.FindState(LSlot, WAR_STATE_MOVE));
              if Assigned(LState) then
                FNeighbours.Items[FNeighbours.Count].Velocity := LState^.RvoVelocity;
            end;
            FNeighbours.Items[FNeighbours.Count].Radius := BASE_RADIUS;
            Inc(FNeighbours.Count);
          end;
        end;
        LSlot := LGrid.Next(LSlot);
      end;
      Inc(LGx);
    end;
    Inc(LGy);
  end;
end;

end.
