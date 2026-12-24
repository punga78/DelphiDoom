{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the follow state                                  }
{                                                                              }
{  Port of war1 (acoto87/war1), war_state_machine_follow.c, (c) 2019 Alejandro }
{  Coto Gutierrez, zlib License (see Games\War\LICENSE-war1.txt). This is an   }
{  altered version, not the original.                                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Model.State.Follow;

{$I DelphiDoom.War.inc}

{$R-}
{$Q-}

interface

uses
  DelphiDoom.War.Model.Types, DelphiDoom.War.Model.State.Types, DelphiDoom.War.Model.StateMachine;

type
  /// <summary>
  ///   A unit that goes after a unit (or a point, with no target id) until it is within a distance in pixels. Each update
  ///   it pushes a move to where the target is now (a point of the target that is closest, for a unit); within the
  ///   distance, or with the target gone, it ends (the target gone is TARGET_INVALID)
  /// </summary>
  TWarFollowState = class
    strict private
      class procedure UpdateOne(AMachine: TWarStateMachine; ASlot: Integer; AState: PWarStateFollow); static;
  public
    /// <summary>wst_updateFollowStates</summary>
    class procedure UpdateAll(AMachine: TWarStateMachine); static;
    /// <summary>
    ///   Of the port (issue #253): the active state of the unit (a move) ends without getting there; if the state under
    ///   it is a follow, the follow knows it at its next update. Called by the move while it leaves, before the pop
    /// </summary>
    class procedure ChildFailed(AMachine: TWarStateMachine; ASlot: Integer); static;
  end;

implementation

uses
  DelphiDoom.War.Model.Context, DelphiDoom.War.Model.Math, DelphiDoom.War.Model.UnitGeometry,
  DelphiDoom.War.Model.TargetGeometry, DelphiDoom.War.Model.StateStorage;

class procedure TWarFollowState.UpdateOne(AMachine: TWarStateMachine; ASlot: Integer; AState: PWarStateFollow);
var
  LContext: TWarModelContext;
  LEntity: PWarEntity;
  LTarget: PWarEntity;
  LStart: TWarVec2;
  LEnd: TWarVec2;
  LDistanceSqr: Single;
  LLimit: Single;
  LMove: PWarStateMove;
begin
  LContext := AMachine.Context;
  LEntity := LContext.Pool.Slots[ASlot];
  LStart := TWarUnitGeometry.CenterPosition(LEntity);
  LEnd := AState^.TargetPosition;
  LTarget := nil;
  if AState^.TargetEntityId <> 0 then
  begin
    LTarget := LContext.Pool.Slots[LContext.Pool.FindSlot(AState^.TargetEntityId)];
    if LTarget^.Id = 0 then
    begin
      // the target does not exist any more: resume what was before, or idle
      AMachine.PopState(ASlot, WAR_CAUSE_COMPLETION, WAR_RESULT_TARGET_INVALID);
      Exit;
    end;
    if LTarget^.EntityType = WAR_ENTITY_UNIT then
      LEnd := TWarTargetGeometry.PointOnTarget(LEntity, LTarget)
    else if LTarget^.HasUnit then
      LEnd := TWarUnitGeometry.CenterPosition(LTarget)
    else
      LEnd := LTarget^.Position;
  end;
  LDistanceSqr := TWarModelMath.DistanceSqr(LStart, LEnd);
  // already in distance: resume what was before
  LLimit := AState^.TargetDistance * AState^.TargetDistance;
  if LDistanceSqr <= LLimit then
  begin
    AMachine.PopState(ASlot, WAR_CAUSE_COMPLETION, WAR_RESULT_SUCCESS);
    Exit;
  end;
  // a difference of the port (issue #253): the repair asks for the range in tiles, the follow for the distance in
  // pixels to the closest point; on a tile next to a corner of a building a worker can be in range and farther than the
  // distance, and when the avoidance keeps it there the original pushes a new move for ever (the building never
  // starts). After a blocked move, being in range is enough for a follow that asks for it: the repair, and with the
  // rules of the port for the movement the delivery and the gathering of gold (the same pixel kept workers beside the
  // hall or the mine for minutes); the other follows (attack, the orders) keep the behaviour of the original, which the
  // parity tests on the C fix
  if AState^.EnoughInRange and AState^.ChildBlocked and Assigned(LTarget) and
    (LTarget^.EntityType = WAR_ENTITY_UNIT) and
    TWarTargetGeometry.UnitInRange(LEntity, LTarget, AState^.TargetDistance div WAR_MODEL_MEGA_TILE) then
  begin
    AMachine.PopState(ASlot, WAR_CAUSE_COMPLETION, WAR_RESULT_SUCCESS);
    Exit;
  end;
  AState^.ChildBlocked := False;
  LMove := AMachine.CreateMove(ASlot, [LStart, LEnd], False);
  AMachine.PushState(ASlot, PWarStateBase(LMove), WAR_CAUSE_COMPLETION);
end;

{ TWarFollowState }

class procedure TWarFollowState.ChildFailed(AMachine: TWarStateMachine; ASlot: Integer);
var
  LMachine: PWarStateMachineComponent;
  LParent: PWarStateBase;
begin
  LMachine := @AMachine.Context.Pool.Slots[ASlot]^.StateMachine;
  if LMachine^.Depth < 2 then
    Exit;
  if LMachine^.Stack[LMachine^.Depth - 2].StateType <> WAR_STATE_FOLLOW then
    Exit;
  LParent := AMachine.Context.Storage.Deref(LMachine^.Stack[LMachine^.Depth - 2]);
  if Assigned(LParent) then
    PWarStateFollow(LParent)^.ChildBlocked := True;
end;

class procedure TWarFollowState.UpdateAll(AMachine: TWarStateMachine);
var
  LContext: TWarModelContext;
  LIndex: Integer;
  LState: PWarStateBase;
  LSlot: Integer;
begin
  LContext := AMachine.Context;
  for LIndex := 0 to WAR_MODEL_MAX_STATES_PER_TYPE - 1 do
  begin
    if not LContext.Storage.Occupied[WAR_STATE_FOLLOW, LIndex] then
      Continue;
    LState := LContext.Storage.StateAt(WAR_STATE_FOLLOW, LIndex);
    LSlot := LContext.Pool.FindSlot(LState^.EntityId);
    if LSlot = 0 then
      Continue;
    if AMachine.ActiveState(LSlot) <> LState then
      Continue;
    if not AMachine.IsNextUpdateTime(LState) then
      Continue;
    UpdateOne(AMachine, LSlot, PWarStateFollow(LState));
  end;
end;

end.
