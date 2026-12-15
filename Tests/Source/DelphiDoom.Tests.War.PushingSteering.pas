{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - a steering that pushes every moving  }
{  unit the same way                                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.PushingSteering;

{$I DelphiDoom.Tests.inc}

interface

uses
  DelphiDoom.War.Model.Types, DelphiDoom.War.Model.State.Types, DelphiDoom.War.Model.Intf,
  DelphiDoom.War.Model.StateMachine;

type
  /// <summary>
  ///   A steering that gives every moving unit the same adjusted velocity, whatever its waypoint: it stands for the
  ///   avoidance of the original, which pushes a unit sideways when others crowd its goal (issue #253: on the right
  ///   edge of the map of humans 2 a footman went to the tile 64)
  /// </summary>
  TPushingSteering = class(TInterfacedObject, IWarMovementSteering)
  strict private
    FMachine: TWarStateMachine;
    FVelocity: TWarVec2;
    procedure Push(AMachine: TWarStateMachine; ASlot: Integer; AState: PWarStateMove);
  public
    /// <summary>Every moving unit of AMachine gets AVelocity (pixels per second) as its adjusted velocity</summary>
    constructor Create(AMachine: TWarStateMachine; const AVelocity: TWarVec2);
    /// <summary>Nothing: the pushing is all in the adjusted velocity</summary>
    procedure UpdatePreferredVelocities;
    /// <summary>The velocity of the constructor to every unit whose active state is a move</summary>
    procedure UpdateAdjustedVelocities;
    /// <summary>Nothing: no flow fields</summary>
    procedure RefreshFlowField(const AGoalPosition: TWarVec2);
    /// <summary>Nothing: no flow fields</summary>
    procedure PlanMove(const ATargetPosition: TWarVec2);
  end;

implementation

uses
  DelphiDoom.War.Model.State.Move;

{ TPushingSteering }

constructor TPushingSteering.Create(AMachine: TWarStateMachine; const AVelocity: TWarVec2);
begin
  inherited Create;
  FMachine := AMachine;
  FVelocity := AVelocity;
end;

procedure TPushingSteering.Push(AMachine: TWarStateMachine; ASlot: Integer; AState: PWarStateMove);
begin
  AState^.RvoAdjustedVelocity := FVelocity;
end;

procedure TPushingSteering.UpdatePreferredVelocities;
begin
  // the pushing is all in the adjusted velocity
end;

procedure TPushingSteering.UpdateAdjustedVelocities;
begin
  TWarMoveState.ForEachActive(FMachine, Push);
end;

procedure TPushingSteering.RefreshFlowField(const AGoalPosition: TWarVec2);
begin
  // no flow fields
end;

procedure TPushingSteering.PlanMove(const ATargetPosition: TWarVec2);
begin
  // no flow fields
end;

end.
