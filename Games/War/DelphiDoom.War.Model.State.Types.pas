{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the records of the states of the units            }
{                                                                              }
{  Port of war1 (acoto87/war1), war_state_machine.h, (c) 2019 Alejandro Coto   }
{  Gutierrez, zlib License (see Games\War\LICENSE-war1.txt). This is an altered }
{  version, not the original.                                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Model.State.Types;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.War.Level.Types, DelphiDoom.War.Model.Types;

type
  /// <summary>WarStateBase: the first member of every state (the storage reaches any state through it)</summary>
  TWarStateBase = record
    StateType: Integer;
    EntityId: Word;
    NextUpdateGameTime: Double;
    Delay: Single;
  end;

  PWarStateBase = ^TWarStateBase;

  TWarStateIdle = record
    Base: TWarStateBase;
    LookAround: Boolean;
  end;

  PWarStateIdle = ^TWarStateIdle;

  /// <summary>WarMoveProgress: how a move is going, to give up a unit that does not advance</summary>
  TWarMoveProgress = record
    BestDistanceSq: Single;
    NoProgressTime: Single;
    LowVelocityTime: Single;
    RecoveryAttempt: Byte;
  end;

  /// <summary>
  ///   WarStateMove. Of the debug fields of the avoidance only the position of the unit when it chose its velocity and the
  ///   number of candidates are kept (rvoPosition, rvoNumCandidates: the debug drawing of the avoidance draws the arrows
  ///   of the units that have candidates); the candidates themselves and their collisions are not kept
  /// </summary>
  TWarStateMove = record
    Base: TWarStateBase;
    WaypointsIndex: Integer;
    WaypointsCount: Integer;
    Waypoints: array[0..WAR_MODEL_MAX_WAYPOINTS - 1] of TWarVec2;
    CheckForAttacks: Boolean;
    RvoVelocity: TWarVec2;
    Progress: TWarMoveProgress;
    ProgressGoalPosition: TWarVec2;
    ProgressWaypointIndex: Integer;
    RvoPreferredVelocity: TWarVec2;
    RvoAdjustedVelocity: TWarVec2;
    /// <summary>rvoPosition: the center of the unit when the avoidance chose its velocity; zero when it did not</summary>
    RvoPosition: TWarVec2;
    /// <summary>rvoNumCandidates: the velocities tried by the avoidance this tic (0 when it did not run)</summary>
    RvoNumCandidates: Integer;
    /// <summary>
    ///   Of the port (issue #253, TWarStuckEscape): the avoidance kept the unit still and it is going to the center of the
    ///   nearest free tile, EscapeTarget, for EscapeTime seconds so far
    /// </summary>
    Escaping: Boolean;
    /// <summary>Of the port: the center of the free tile that the unit goes to while Escaping</summary>
    EscapeTarget: TWarVec2;
    /// <summary>Of the port: how long the unit has been going to EscapeTarget</summary>
    EscapeTime: Single;
  end;

  PWarStateMove = ^TWarStateMove;

  TWarStatePatrol = record
    Base: TWarStateBase;
    WaypointsIndex: Integer;
    WaypointsCount: Integer;
    Waypoints: array[0..WAR_MODEL_MAX_WAYPOINTS - 1] of TWarVec2;
    Dir: Integer;
  end;

  PWarStatePatrol = ^TWarStatePatrol;

  TWarStateFollow = record
    Base: TWarStateBase;
    TargetEntityId: Word;
    TargetPosition: TWarVec2;
    TargetDistance: Integer;
    /// <summary>
    ///   Of the port (issue #253): after a blocked move, being in range by tiles (TargetDistance div 16) is enough. Only
    ///   the repair asks for it; see TWarFollowState
    /// </summary>
    EnoughInRange: Boolean;
    /// <summary>Of the port (issue #253): the last move that the follow pushed ended blocked</summary>
    ChildBlocked: Boolean;
  end;

  PWarStateFollow = ^TWarStateFollow;

  TWarStateAttack = record
    Base: TWarStateBase;
    TargetEntityId: Word;
    TargetPosition: TWarVec2;
  end;

  PWarStateAttack = ^TWarStateAttack;

  TWarStateGold = record
    Base: TWarStateBase;
    GoldmineId: Word;
  end;

  PWarStateGold = ^TWarStateGold;

  TWarStateMining = record
    Base: TWarStateBase;
    GoldmineId: Word;
    MiningTime: Single;
  end;

  PWarStateMining = ^TWarStateMining;

  TWarStateWood = record
    Base: TWarStateBase;
    ForestId: Word;
    Position: TWarVec2;
  end;

  PWarStateWood = ^TWarStateWood;

  TWarStateChopping = record
    Base: TWarStateBase;
    ForestId: Word;
    Position: TWarVec2;
  end;

  PWarStateChopping = ^TWarStateChopping;

  TWarStateDeliver = record
    Base: TWarStateBase;
    TownHallId: Word;
    InsideBuilding: Boolean;
    Cycle: Boolean;
    SourceKind: TWarResourceKind;
    SourceId: Word;
    SourcePosition: TWarVec2;
  end;

  PWarStateDeliver = ^TWarStateDeliver;

  TWarStateDeath = record
    Base: TWarStateBase;
  end;

  PWarStateDeath = ^TWarStateDeath;

  TWarStateCollapse = record
    Base: TWarStateBase;
  end;

  /// <summary>Train, upgrade and build share the fields of a purchase that can be cancelled</summary>
  TWarStateTrain = record
    Base: TWarStateBase;
    /// <summary>The handle of the computer request that ordered this training (aiCommand of the original), 0 for none</summary>
    AiCommand: Cardinal;
    UnitToBuild: Integer;
    BuildTime: Single;
    TotalBuildTime: Single;
    GoldCost: Integer;
    WoodCost: Integer;
    TransactionApplied: Boolean;
    OutputCommitted: Boolean;
    Cancelled: Boolean;
    AlreadyRefunded: Boolean;
  end;

  PWarStateTrain = ^TWarStateTrain;

  TWarStateUpgrade = record
    Base: TWarStateBase;
    UpgradeToBuild: Integer;
    BuildTime: Single;
    TotalBuildTime: Single;
    GoldCost: Integer;
    WoodCost: Integer;
    TransactionApplied: Boolean;
    OutputCommitted: Boolean;
    Cancelled: Boolean;
    AlreadyRefunded: Boolean;
  end;

  PWarStateUpgrade = ^TWarStateUpgrade;

  TWarStateBuild = record
    Base: TWarStateBase;
    WorkerId: Word;
    BuildTime: Single;
    TotalBuildTime: Single;
    GoldCost: Integer;
    WoodCost: Integer;
    TransactionApplied: Boolean;
    OutputCommitted: Boolean;
    Cancelled: Boolean;
    AlreadyRefunded: Boolean;
  end;

  PWarStateBuild = ^TWarStateBuild;

  TWarStateRepair = record
    Base: TWarStateBase;
    BuildingId: Word;
  end;

  PWarStateRepair = ^TWarStateRepair;

  TWarStateRepairing = record
    Base: TWarStateBase;
    BuildingId: Word;
    InsideBuilding: Boolean;
  end;

  PWarStateRepairing = ^TWarStateRepairing;

  TWarStateCast = record
    Base: TWarStateBase;
    SpellType: Integer;
    TargetEntityId: Word;
    TargetPosition: TWarVec2;
  end;

  PWarStateCast = ^TWarStateCast;

  TWarStateWait = record
    Base: TWarStateBase;
    WaitEndGameTime: Double;
  end;

  PWarStateWait = ^TWarStateWait;

implementation

end.
