{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idMover                                   }
{                                                                              }
{  Port of Doom 3 (id Software): game\Mover.h, Mover.cpp (idMover, the class   }
{  of func_mover), reduced to the linear movement scripts ask for: moveTo,     }
{  moveToPos, move, speed, time, accelTime, decelTime, accelTo, decelTo,       }
{  stopMoving, isMoving, the rotations, bob, sway and the wait for the end of  }
{  the move (waitFor), the area portal and the damage of a blocked part        }
{  (Event_PartBlocked), the gui targets, the splines and their save.           }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Mover;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Angles, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.PhysicsParametric, DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.MoverGuiTargets;

type
  // stile-ok: S05 record di supporto usati solo da TD3Mover
  /// <summary>moveStage_t</summary>
  TD3MoveStage = (mvAcceleration, mvLinear, mvDeceleration, mvFinished);

  /// <summary>moverCommand_t</summary>
  TD3MoverCommand = (mcNone, mcRotating, mcMoving, mcSpline);

  /// <summary>The rotation in progress (<c>idMover::rot</c>): the stage, the times of the next ones and the angular velocity</summary>
  TD3RotationState = record
    Stage: TD3MoveStage;
    Acceleration: Integer;
    MoveTime: Integer;
    Deceleration: Integer;
    Rot: TIdAngles;
  end;

  /// <summary>The movement in progress (<c>idMover::move</c>): the stage and the times of the next ones</summary>
  TD3MoveState = record  // stile-ok: S05 record di supporto della sola classe
    Stage: TD3MoveStage;
    Acceleration: Integer;
    MoveTime: Integer;
    Deceleration: Integer;
    Dir: TIdVec3;
  end;

  // stile-ok: S05 la sola classe della unit: i record sopra sono di supporto
  /// <summary>
  ///   idMover: an entity a script moves to a position (<c>moveToPos</c>), to an entity (<c>moveTo</c>) or along a
  ///   direction (<c>move</c>), at a speed or in a time, with acceleration and deceleration. The move is made of up to
  ///   three stages; each stage ends with <c>&lt;reachedpos&gt;</c>, which starts the next, and the last one tells the
  ///   thread that waits for it (<c>sys.waitFor</c>).
  /// </summary>
  TD3Mover = class(TD3Entity)
  strict private
    FMove: TD3MoveState;
    FMoveThread: Integer;
    FAreaPortal: Integer;
    FDestPosition: TIdVec3;
    FMoveDelta: TIdVec3;
    FMoveSpeed: Single;
    FMoveTime: Integer;
    FDecelTime: Integer;
    FAccelTime: Integer;
    FLastCommand: TD3MoverCommand;
    FPhysicsObj: TD3PhysicsParametric;
    FRot: TD3RotationState;
    FRotateThread: Integer;
    FDestAngles: TIdAngles;
    FAngleDelta: TIdAngles;
    FStopRotation: Boolean;
    FDamage: Single;
    FGuiTargets: TD3MoverGuiTargets;
    FUseSplineAngles: Boolean;
    FSplineEnt: TD3EntityPtr;
    class procedure DeclareSplineEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
    procedure EventPostRestore(const AStart, ATotal, AAccelTime, ADecelTime: Integer; const AUseSplineAngles: Boolean);
    procedure EventPartBlocked(const ABlockingEntity: TD3Entity);
    procedure FindGuiTargets;
    procedure SetGuiState(const AKey, AValue: AnsiString);
    procedure EventUpdateRotation;
    procedure EventStopRotating;
    procedure EventRotateTo(const AAngles: TIdAngles);
    procedure EventRotate(const AAngles: TIdAngles);
    procedure EventRotateOnce(const AAngles: TIdAngles);
    procedure EventRotateAxisTo(const AAxis: Integer; const AAngle: Single; const AUp: Boolean);
    procedure EventIsRotating;
    procedure DoneRotating;
    procedure EventSetCallback;
    procedure EventUpdateMove;
    procedure EventStopMoving;
    procedure EventMoveTo(const AEntity: TD3Entity);
    procedure EventMoveDir(const AAngle, ADistance: Single);
    procedure EventMoveAccelerateTo(const ASpeed, ATime: Single);
    procedure EventMoveDecelerateTo(const ASpeed, ATime: Single);
    procedure EventBob(const ASpeed, APhase: Single; const ADepth: TIdVec3);
    procedure EventSway(const ASpeed, APhase: Single; const ADepth: TIdAngles);
    procedure EventSetMoveSpeed(const ASpeed: Single);
    procedure EventSetMoveTime(const ATime: Single);
    procedure EventSetAccelTime(const ATime: Single);
    procedure EventSetDecelTime(const ATime: Single);
    procedure EventIsMoving;
    function VectorForDir(const AAngle: Single): TIdVec3;
    procedure UpdateStageSound(const AStage: TD3MoveStage);
  protected
    /// <summary>idMover::DoneMoving: the body stops at the destination and the thread that waits is told</summary>
    procedure DoneMoving; virtual;
  public
    /// <summary>A mover that turns with the direction of its splines</summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller = nil);
    destructor Destroy; override;
    /// <summary>
    ///   idMover::Event_StartSpline: the mover follows the curve of the entity (<c>curve_</c> key) in its move time,
    ///   with its acceleration and deceleration. Nothing with no entity; an entity with no curve is only remembered.
    /// </summary>
    procedure StartSpline(const ASplineEntity: TD3Entity);
    /// <summary>idMover::Event_StopSpline: back to the destination of the last move (as the original)</summary>
    procedure StopSpline;
    /// <summary>
    ///   idMover::Event_RemoveInitialSplineAngles: takes the direction of the start of the curve out of the angles, so
    ///   that the mover keeps the orientation it was made with
    /// </summary>
    procedure RemoveInitialSplineAngles;
    /// <summary>Whether the next spline turns the mover (<c>enableSplineAngles</c>, <c>disableSplineAngles</c>)</summary>
    property UseSplineAngles: Boolean read FUseSplineAngles;
    /// <summary>
    ///   idMover::SetGuiStates: <c>movestate</c> in the guis of the gui targets (with the print of the original) and in
    ///   the guis of the mover itself
    /// </summary>
    procedure SetGuiStates(const AState: AnsiString);
    /// <summary>The entities of the <c>guiTarget</c> keys, found after the spawn of the map; nil before</summary>
    property GuiTargets: TD3MoverGuiTargets read FGuiTargets;
    /// <summary>idMover::Event_OpenPortal and Event_ClosePortal (idMover::SetPortalState): nothing with no portal</summary>
    procedure SetPortalState(const AOpen: Boolean);
    /// <summary>The area portal of the mover (areaPortal), found at spawn; 0 for none</summary>
    property AreaPortal: Integer read FAreaPortal;
    /// <summary>idMover::Spawn</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The EVENT lines of CLASS_DECLARATION( idEntity, idMover )</summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
    /// <summary>idMover::BeginMove: plans the stages from the destination, the speed or time, and the accel/decel times</summary>
    procedure BeginMove; virtual;
    /// <summary>
    ///   idMover::BeginRotation: plans the stages from the destination angles (<c>dest_angles</c>); the rotation uses the
    ///   move time of the mover, so that it takes as long as a move started before it
    /// </summary>
    procedure BeginRotation(const AStopWhenDone: Boolean);
    /// <summary>idMover::MoveToPos: the position is in world coordinates (converted to the master's space)</summary>
    procedure MoveToPos(const APos: TIdVec3);
    /// <summary>The rotation in progress</summary>
    property Rot: TD3RotationState read FRot;
    /// <summary>The angles the rotation goes to</summary>
    property DestAngles: TIdAngles read FDestAngles;
    /// <summary>The thread that waits for the end of the rotation, 0 for none</summary>
    property RotateThread: Integer read FRotateThread;
    /// <summary>Whether the rotation stops at the destination angles</summary>
    property StopRotation: Boolean read FStopRotation;
    /// <summary>The movement in progress</summary>
    property Move: TD3MoveState read FMove;
    /// <summary>The position the move goes to, in local coordinates</summary>
    property DestPosition: TIdVec3 read FDestPosition;
    /// <summary>Milliseconds of a move</summary>
    property MoveTime: Integer read FMoveTime;
    /// <summary>Units a second of a move, 0 to use the time</summary>
    property MoveSpeed: Single read FMoveSpeed;
    /// <summary>Milliseconds of the acceleration</summary>
    property AccelTime: Integer read FAccelTime;
    /// <summary>Milliseconds of the deceleration</summary>
    property DecelTime: Integer read FDecelTime;
    /// <summary>The last command not yet waited for</summary>
    property LastCommand: TD3MoverCommand read FLastCommand;
    /// <summary>The thread that waits for the end of the move, 0 for none</summary>
    property MoveThread: Integer read FMoveThread;
    /// <summary>The parametric physics of the mover</summary>
    property PhysicsObj: TD3PhysicsParametric read FPhysicsObj;
    /// <summary>The <c>damage</c> key: what a blocked part does to the entity that blocks it (<c>damage_moverCrush</c>)</summary>
    property CrushDamage: Single read FDamage;
    /// <summary>
    ///   idMover::Save (T33): the physics object, the move and the rotation in progress, the threads that wait, the
    ///   destinations, the times, the last command and the state of the area portal. The gui targets are not written
    ///   (the spawn of the map populated again finds them from the same keys). Of the spline, the entity that has the
    ///   curve and its times. The entity is written also when the mover is not on the curve: the original writes it
    ///   only with the times, and crashes for a mover saved before its <c>&lt;postrestore&gt;</c>.
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>
    ///   idMover::Restore into the physics the spawn function made; the portal gets its state back. The curve is made
    ///   again by <c>&lt;postrestore&gt;</c>, when every entity is restored: as in the original the mover spends the
    ///   first frame after the restore at the destination of its last move, for the entities think before the events.
    /// </summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   True for idMover itself (<c>func_mover</c> of <c>sys.spawn</c>): the move, the physics and the events are in
    ///   the save. The subclasses are not proven
    /// </summary>
    function RespawnsForRestore: Boolean; override;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Math, DelphiDoom.MathCore.Float.Conversions, DelphiDoom.MathCore.Float.Extrapolate,
  DelphiDoom.MathCore.Float.Curve.Spline, DelphiDoom.D3Game.EntitySpline, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.PhysicsTime, DelphiDoom.D3Game.Portals.Intf,
  DelphiDoom.D3Render.Types;

const
  SSpeed = 'Cannot set speed less than or equal to 0.';
  STime = 'Cannot set time less than or equal to 0.';
  SAccelTime = 'Cannot set acceleration time less than 0.';
  SDecelTime = 'Cannot set deceleration time less than 0.';
  SEntityNotFound = 'Entity not found';
  SAccelToTime = 'idMover::Event_MoveAccelerateTo: cannot set acceleration time less than 0.';
  SAccelToStill = 'idMover::Event_MoveAccelerateTo: not moving.';
  SDecelToTime = 'idMover::Event_MoveDecelerateTo: cannot set deceleration time less than 0.';
  SDecelToStill = 'idMover::Event_MoveDecelerateTo: not moving.';
  SSwaySpeed = 'idMover::Event_Sway: the speed cannot be 0.';
  // the damage of idMover::Event_PartBlocked to what blocks the mover, on no joint
  SDamageMoverCrush = 'damage_moverCrush';
  INVALID_JOINT = -1;
  SSaveStage = 'idMover::Restore: bad move stage %d';
  SSaveCommand = 'idMover::Restore: bad mover command %d';
  SSavePortal = 'idMover::Restore: the area portal differs from the save';
  SGuiTargetKey = 'guiTarget';
  SSettingGuiState = 'Setting %s to %s'#10;
  SInvalidSplineEntity = 'Invalid spline entity during restore';

class procedure TD3Mover.SpawnClass(const AInstance: TD3Class);
var
  LSelf: TD3Mover;
  LHost: TD3PhysicsHost;
  LGame: ID3EntityGame;
  LPortals: ID3GamePortals;
  LOrigin: TIdVec3;
  LMins: TIdVec3;
  LMaxs: TIdVec3;
  LZero: TIdVec3;
  LZeroAngles: TIdAngles;
begin
  LSelf := TD3Mover(AInstance);
  LGame := LSelf.Game;
  LSelf.FMoveThread := 0;
  LSelf.FRotateThread := 0;
  LSelf.FStopRotation := False;
  LSelf.FLastCommand := mcNone;
  LSelf.FAccelTime := Trunc(Single(1000.0) * LSelf.SpawnArgs.GetFloat('accel_time', '0'));
  LSelf.FDecelTime := Trunc(Single(1000.0) * LSelf.SpawnArgs.GetFloat('decel_time', '0'));
  // safe default value
  LSelf.FMoveTime := Trunc(Single(1000.0) * LSelf.SpawnArgs.GetFloat('move_time', '1'));
  LSelf.FMoveSpeed := LSelf.SpawnArgs.GetFloat('move_speed', '0');
  LSelf.SpawnArgs.GetFloat('damage', '0', LSelf.FDamage);
  LOrigin := LSelf.GetPhysics.GetOrigin;
  LSelf.FDestPosition := LOrigin;
  LMins := LSelf.GetPhysics.GetAbsBoundsMin - LOrigin;
  LMaxs := LSelf.GetPhysics.GetAbsBoundsMax - LOrigin;
  LSelf.FDestAngles := TIdRotationConversions.MatToAngles(LSelf.GetPhysics.GetAxis);
  LHost := LSelf.CreatePhysicsHost;
  LSelf.FPhysicsObj := TD3PhysicsParametric.CreateMoverPhysics(LHost, LSelf.GetPhysics, LMins, LMaxs,
    LGame.GetClip, LSelf);
  LSelf.FPhysicsObj.SetOrigin(LOrigin);
  LSelf.FPhysicsObj.SetAxis(LSelf.GetPhysics.GetAxis);
  if not LSelf.SpawnArgs.GetBool('solid', '1') then
    LSelf.FPhysicsObj.SetContents(0);
  // a mover with no render model is a pusher
  LSelf.FPhysicsObj.SetPusher;
  LZero.Zero;
  LZeroAngles.Zero;
  LSelf.FPhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_NONE, 0, 0, LSelf.FDestPosition, LZero, LZero);
  LSelf.FPhysicsObj.SetAngularExtrapolation(ID_EXTRAPOLATION_NONE, 0, 0, LSelf.FDestAngles, LZeroAngles, LZeroAngles);
  LSelf.SetPhysics(LSelf.FPhysicsObj);

  // see if we are on an areaportal
  if Assigned(LSelf.Game) and Supports(LSelf.Game, ID3GamePortals, LPortals) then
    LSelf.FAreaPortal := LPortals.FindPortal(LSelf.GetPhysics.GetAbsBoundsMin, LSelf.GetPhysics.GetAbsBoundsMax);

  if LSelf.SpawnArgs.MatchPrefix(SGuiTargetKey) >= 0 then
  begin
    if LGame.IsStartup then
      LSelf.PostEventMS(LGame.GetEvents.FindGuiTargets, 0)
    else
      // not during spawn, so it's ok to get the targets
      LSelf.FindGuiTargets;
  end;
end;

constructor TD3Mover.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller);
begin
  inherited Create(AWorld, AEventCanceller);
  FUseSplineAngles := True;
end;

destructor TD3Mover.Destroy;
begin
  FreeAndNil(FGuiTargets);
  inherited Destroy;
end;

procedure TD3Mover.FindGuiTargets;
begin
  if not Assigned(Game) then
    Exit;
  if not Assigned(FGuiTargets) then
    FGuiTargets := TD3MoverGuiTargets.Create(Game);
  FGuiTargets.Find(SpawnArgs);
end;

procedure TD3Mover.SetGuiState(const AKey, AValue: AnsiString);
begin
  Game.Printf(AnsiString(Format(SSettingGuiState, [string(AKey), string(AValue)])));
  FGuiTargets.SetGuiState(AKey, AValue);
end;

procedure TD3Mover.SetGuiStates(const AState: AnsiString);
begin
  if Assigned(FGuiTargets) and (FGuiTargets.Count > 0) then
    SetGuiState(D3_GUI_MOVE_STATE, AState);
  if Assigned(Guis) and Assigned(Game) then
    Guis.SetState(D3_GUI_MOVE_STATE, AState, Game.GetTime);
end;

procedure TD3Mover.SetPortalState(const AOpen: Boolean);
var
  LPortals: ID3GamePortals;
begin
  if (FAreaPortal = 0) or not Assigned(Game) or not Supports(Game, ID3GamePortals, LPortals) then
    Exit;
  if AOpen then
    LPortals.SetPortalState(FAreaPortal, D3_PS_BLOCK_NONE)
  else
    LPortals.SetPortalState(FAreaPortal, D3_PS_BLOCK_ALL);
end;

procedure TD3Mover.EventPartBlocked(const ABlockingEntity: TD3Entity);
var
  LZero: TIdVec3;
begin
  // idMover::Event_PartBlocked (the print of g_debugMover is not ported)
  if (FDamage > 0.0) and Assigned(ABlockingEntity) then
  begin
    LZero.Zero;
    ABlockingEntity.Damage(Self, Self, LZero, SDamageMoverCrush, FDamage, INVALID_JOINT);
  end;
end;

class procedure TD3Mover.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.TeamBlocked,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      // idMover::Event_TeamBlocked: only the print of g_debugMover, which is not ported
    end);
  AType.AddEvent(AEvents.PartBlocked,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventPartBlocked(TD3Mover(ATarget).EntityFromArg(AArgs[0]));
    end);
  AType.AddEvent(AEvents.FindGuiTargets,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).FindGuiTargets;
    end);
  AType.AddEvent(AEvents.InitGuiTargets,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).SetGuiStates(D3_GUI_MOVER_POS1);
    end);
  AType.AddEvent(AEvents.SetCallback,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventSetCallback;
    end);
  AType.AddEvent(AEvents.OpenPortal,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).SetPortalState(True);
    end);
  AType.AddEvent(AEvents.ClosePortal,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).SetPortalState(False);
    end);
  AType.AddEvent(AEvents.ReachedPos,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventUpdateMove;
    end);
  AType.AddEvent(AEvents.StopMoving,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventStopMoving;
    end);
  AType.AddEvent(AEvents.Speed,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventSetMoveSpeed(AArgs[0].FloatValue);
    end);
  AType.AddEvent(AEvents.Time,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventSetMoveTime(AArgs[0].FloatValue);
    end);
  AType.AddEvent(AEvents.AccelTime,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventSetAccelTime(AArgs[0].FloatValue);
    end);
  AType.AddEvent(AEvents.DecelTime,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventSetDecelTime(AArgs[0].FloatValue);
    end);
  AType.AddEvent(AEvents.MoveTo,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventMoveTo(TD3Mover(ATarget).EntityFromArg(AArgs[0]));
    end);
  AType.AddEvent(AEvents.MoveToPos,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).MoveToPos(AArgs[0].VectorValue);
    end);
  AType.AddEvent(AEvents.Move,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventMoveDir(AArgs[0].FloatValue, AArgs[1].FloatValue);
    end);
  AType.AddEvent(AEvents.MoveAccelerateTo,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventMoveAccelerateTo(AArgs[0].FloatValue, AArgs[1].FloatValue);
    end);
  AType.AddEvent(AEvents.MoveDecelerateTo,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventMoveDecelerateTo(AArgs[0].FloatValue, AArgs[1].FloatValue);
    end);
  AType.AddEvent(AEvents.Bob,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventBob(AArgs[0].FloatValue, AArgs[1].FloatValue, AArgs[2].VectorValue);
    end);
  AType.AddEvent(AEvents.Sway,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventSway(AArgs[0].FloatValue, AArgs[1].FloatValue,
        TIdAngles.FromVec3(AArgs[2].VectorValue));
    end);
  AType.AddEvent(AEvents.IsMoving,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventIsMoving;
    end);
  AType.AddEvent(AEvents.ReachedAng,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventUpdateRotation;
    end);
  AType.AddEvent(AEvents.StopRotating,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventStopRotating;
    end);
  AType.AddEvent(AEvents.RotateDownTo,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventRotateAxisTo(AArgs[0].IntValue, AArgs[1].FloatValue, False);
    end);
  AType.AddEvent(AEvents.RotateUpTo,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventRotateAxisTo(AArgs[0].IntValue, AArgs[1].FloatValue, True);
    end);
  AType.AddEvent(AEvents.RotateTo,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventRotateTo(TIdAngles.FromVec3(AArgs[0].VectorValue));
    end);
  AType.AddEvent(AEvents.Rotate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventRotate(TIdAngles.FromVec3(AArgs[0].VectorValue));
    end);
  AType.AddEvent(AEvents.RotateOnce,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventRotateOnce(TIdAngles.FromVec3(AArgs[0].VectorValue));
    end);
  AType.AddEvent(AEvents.IsRotating,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventIsRotating;
    end);
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      // idMover::Event_Activate
      TD3Mover(ATarget).Show;
      TD3Mover(ATarget).StartSpline(TD3Mover(ATarget));
    end);
  DeclareSplineEvents(AType, AEvents);
end;

class procedure TD3Mover.DeclareSplineEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.PostRestore,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).EventPostRestore(AArgs[0].IntValue, AArgs[1].IntValue, AArgs[2].IntValue, AArgs[3].IntValue,
        AArgs[4].IntValue <> 0);
    end);
  AType.AddEvent(AEvents.EnableSplineAngles,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).FUseSplineAngles := True;
    end);
  AType.AddEvent(AEvents.DisableSplineAngles,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).FUseSplineAngles := False;
    end);
  AType.AddEvent(AEvents.RemoveInitialSplineAngles,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).RemoveInitialSplineAngles;
    end);
  AType.AddEvent(AEvents.StartSpline,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).StartSpline(TD3Mover(ATarget).EntityFromArg(AArgs[0]));
    end);
  AType.AddEvent(AEvents.StopSpline,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Mover(ATarget).StopSpline;
    end);
end;

procedure TD3Mover.StartSpline(const ASplineEntity: TD3Entity);
var
  LSpline: TIdCurveSpline<TIdVec3>;
  LZero: TIdVec3;
begin
  if not Assigned(ASplineEntity) then
    Exit;
  // needed for savegames
  FSplineEnt := TD3EntityPtr.Make(Game, ASplineEntity);
  LSpline := TD3EntitySpline.CreateFrom(ASplineEntity.SpawnArgs);
  if not Assigned(LSpline) then
    Exit;

  FLastCommand := mcSpline;
  FMoveThread := 0;
  if FAccelTime + FDecelTime > FMoveTime then
  begin
    FAccelTime := FMoveTime div 2;
    FDecelTime := FMoveTime - FAccelTime;
  end;
  FMove.Stage := mvFinished;
  FMove.Acceleration := FAccelTime;
  FMove.MoveTime := FMoveTime;
  FMove.Deceleration := FDecelTime;

  LSpline.MakeUniform(FMoveTime);
  LSpline.ShiftTime(Game.GetTime - LSpline.GetTime(0));
  LZero.Zero;
  FPhysicsObj.SetSpline(LSpline, FMove.Acceleration, FMove.Deceleration, FUseSplineAngles);
  FPhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_NONE, 0, 0, FDestPosition, LZero, LZero);
end;

procedure TD3Mover.StopSpline;
begin
  FPhysicsObj.SetSpline(nil, 0, 0, FUseSplineAngles);
  FSplineEnt := TD3EntityPtr.Make(Game, nil);
end;

procedure TD3Mover.RemoveInitialSplineAngles;
var
  LSpline: TIdCurveSpline<TIdVec3>;
  LAngles: TIdAngles;
  LZero: TIdAngles;
begin
  LSpline := FPhysicsObj.GetSpline;
  if not Assigned(LSpline) then
    Exit;
  LSpline.GetCurrentFirstDerivative(0).ToAngles(LAngles.Pitch, LAngles.Yaw, LAngles.Roll);
  LZero.Zero;
  FPhysicsObj.SetAngularExtrapolation(ID_EXTRAPOLATION_NONE, 0, 0, -LAngles, LZero, LZero);
end;

procedure TD3Mover.EventPostRestore(const AStart, ATotal, AAccelTime, ADecelTime: Integer;
  const AUseSplineAngles: Boolean);
var
  LEntity: TD3Entity;
  LSpline: TIdCurveSpline<TIdVec3>;
  LZero: TIdVec3;
begin
  LEntity := FSplineEnt.GetEntity(Game);
  LSpline := nil;
  if Assigned(LEntity) then
    LSpline := TD3EntitySpline.CreateFrom(LEntity.SpawnArgs);
  // the original dereferences the curve of an entity that has none any more
  if not Assigned(LSpline) then
  begin
    Game.Warning(SInvalidSplineEntity);
    Exit;
  end;
  LSpline.MakeUniform(ATotal);
  LSpline.ShiftTime(AStart - LSpline.GetTime(0));
  LZero.Zero;
  FPhysicsObj.SetSpline(LSpline, AAccelTime, ADecelTime, AUseSplineAngles);
  FPhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_NONE, 0, 0, FDestPosition, LZero, LZero);
end;

procedure TD3Mover.EventSetCallback;
var
  LThreads: ID3ScriptThreads;
begin
  LThreads := Game.GetScriptThreads;
  if not Assigned(LThreads) then
    Exit;
  if (FLastCommand = mcRotating) and (FRotateThread = 0) then
  begin
    FLastCommand := mcNone;
    FRotateThread := LThreads.CurrentThreadNum;
    LThreads.ReturnInteger(1);
  end
  else if ((FLastCommand = mcMoving) or (FLastCommand = mcSpline)) and (FMoveThread = 0) then
  begin
    FLastCommand := mcNone;
    FMoveThread := LThreads.CurrentThreadNum;
    LThreads.ReturnInteger(1);
  end
  else
    LThreads.ReturnInteger(0);
end;

procedure TD3Mover.EventStopRotating;
var
  LZero: TIdAngles;
begin
  FDestAngles := FPhysicsObj.GetLocalAngles;
  LZero.Zero;
  FPhysicsObj.SetAngularExtrapolation(ID_EXTRAPOLATION_NONE, 0, 0, FDestAngles, LZero, LZero);
  DoneRotating;
end;

procedure TD3Mover.DoneRotating;
var
  LThreads: ID3ScriptThreads;
begin
  FLastCommand := mcNone;
  LThreads := Game.GetScriptThreads;
  if Assigned(LThreads) and (FRotateThread <> 0) then
    LThreads.ObjectMoveDone(FRotateThread, EntityNumber);
  FRotateThread := 0;
  StopSound(D3_SND_CHANNEL_BODY);
end;

procedure TD3Mover.EventUpdateRotation;
var
  LAngles: TIdAngles;
  LZero: TIdAngles;
begin
  LAngles := FPhysicsObj.GetLocalAngles;
  LZero.Zero;
  UpdateStageSound(FRot.Stage);
  case FRot.Stage of
    mvAcceleration:
      begin
        FPhysicsObj.SetAngularExtrapolation(ID_EXTRAPOLATION_ACCELLINEAR, Game.GetTime, FRot.Acceleration, LAngles,
          FRot.Rot, LZero);
        if FRot.MoveTime > 0 then
          FRot.Stage := mvLinear
        else if FRot.Deceleration > 0 then
          FRot.Stage := mvDeceleration
        else
          FRot.Stage := mvFinished;
      end;
    mvLinear:
      begin
        if (not FStopRotation) and (FRot.Deceleration = 0) then
          FPhysicsObj.SetAngularExtrapolation(ID_EXTRAPOLATION_LINEAR or ID_EXTRAPOLATION_NOSTOP, Game.GetTime,
            FRot.MoveTime, LAngles, FRot.Rot, LZero)
        else
          FPhysicsObj.SetAngularExtrapolation(ID_EXTRAPOLATION_LINEAR, Game.GetTime, FRot.MoveTime, LAngles,
            FRot.Rot, LZero);
        if FRot.Deceleration <> 0 then
          FRot.Stage := mvDeceleration
        else
          FRot.Stage := mvFinished;
      end;
    mvDeceleration:
      begin
        FPhysicsObj.SetAngularExtrapolation(ID_EXTRAPOLATION_DECELLINEAR, Game.GetTime, FRot.Deceleration, LAngles,
          FRot.Rot, LZero);
        FRot.Stage := mvFinished;
      end;
    mvFinished:
      begin
        FLastCommand := mcNone;
        if FStopRotation then
        begin
          // set our final angles so that we get rid of any numerical inaccuracy
          FDestAngles.Normalize360;
          FPhysicsObj.SetAngularExtrapolation(ID_EXTRAPOLATION_NONE, 0, 0, FDestAngles, LZero, LZero);
          FStopRotation := False;
        end
        else if FPhysicsObj.GetAngularExtrapolationType = ID_EXTRAPOLATION_ACCELLINEAR then
          // keep our angular velocity constant
          FPhysicsObj.SetAngularExtrapolation(ID_EXTRAPOLATION_LINEAR or ID_EXTRAPOLATION_NOSTOP, Game.GetTime, 0,
            LAngles, FRot.Rot, LZero);
        DoneRotating;
      end;
  end;
end;

procedure TD3Mover.BeginRotation(const AStopWhenDone: Boolean);
var
  LStage: TD3MoveStage;
  LAngles: TIdAngles;
  LZero: TIdAngles;
  LAt: Integer;
  LDt: Integer;
begin
  FLastCommand := mcRotating;
  FRotateThread := 0;

  // rotation always uses move_time so that if a move was started before the rotation, the rotation will take the same
  // amount of time as the move. If no move has been started and no time is set, the rotation takes 1 second.
  if FMoveTime = 0 then
    FMoveTime := 1;

  LAngles := FPhysicsObj.GetLocalAngles;
  FAngleDelta := FDestAngles - LAngles;
  LZero.Zero;
  if FAngleDelta = LZero then
  begin
    // set our final angles so that we get rid of any numerical inaccuracy
    FDestAngles.Normalize360;
    FPhysicsObj.SetAngularExtrapolation(ID_EXTRAPOLATION_NONE, 0, 0, FDestAngles, LZero, LZero);
    FStopRotation := False;
    DoneRotating;
    Exit;
  end;

  // scale times up to whole physics frames
  LAt := TD3PhysicsTime.SnapToFrame(FAccelTime);
  Inc(FMoveTime, LAt - FAccelTime);
  FAccelTime := LAt;
  LDt := TD3PhysicsTime.SnapToFrame(FDecelTime);
  Inc(FMoveTime, LDt - FDecelTime);
  FDecelTime := LDt;
  FMoveTime := TD3PhysicsTime.SnapToFrame(FMoveTime);

  if FAccelTime <> 0 then
    LStage := mvAcceleration
  else if FMoveTime <= FDecelTime then
    LStage := mvDeceleration
  else
    LStage := mvLinear;

  LAt := FAccelTime;
  LDt := FDecelTime;
  if LAt + LDt > FMoveTime then
  begin
    // there's no real correct way to handle this, so we just scale the times to fit into the move time in the same
    // proportions
    LAt := TD3PhysicsTime.SnapToFrame(LAt * FMoveTime div (LAt + LDt));
    LDt := FMoveTime - LAt;
  end;

  FAngleDelta := FAngleDelta * (Single(1000.0) / (Single(FMoveTime) - (LAt + LDt) * Single(0.5)));

  FStopRotation := AStopWhenDone or (LDt <> 0);

  FRot.Stage := LStage;
  FRot.Acceleration := LAt;
  FRot.MoveTime := FMoveTime - LAt - LDt;
  FRot.Deceleration := LDt;
  FRot.Rot := FAngleDelta;

  ProcessEvent(Game.GetEvents.ReachedAng);
end;

procedure TD3Mover.EventRotateTo(const AAngles: TIdAngles);
begin
  FDestAngles := AAngles;
  BeginRotation(True);
end;

procedure TD3Mover.EventRotate(const AAngles: TIdAngles);
var
  LAngles: TIdAngles;
begin
  if FRotateThread <> 0 then
    DoneRotating;
  LAngles := FPhysicsObj.GetLocalAngles;
  FDestAngles := LAngles + AAngles * (FMoveTime - (FAccelTime + FDecelTime) div 2) * Single(0.001);
  BeginRotation(False);
end;

procedure TD3Mover.EventRotateOnce(const AAngles: TIdAngles);
begin
  if FRotateThread <> 0 then
    DoneRotating;
  FDestAngles := FPhysicsObj.GetLocalAngles + AAngles;
  BeginRotation(True);
end;

procedure TD3Mover.EventRotateAxisTo(const AAxis: Integer; const AAngle: Single; const AUp: Boolean);
var
  LAngles: TIdAngles;
begin
  if (AAxis < 0) or (AAxis > 2) then
    World.Error('Invalid axis');
  LAngles := FPhysicsObj.GetLocalAngles;
  FDestAngles[AAxis] := AAngle;
  if AUp then
  begin
    if FDestAngles[AAxis] < LAngles[AAxis] then
      FDestAngles[AAxis] := FDestAngles[AAxis] + 360;
  end
  else if FDestAngles[AAxis] > LAngles[AAxis] then
    FDestAngles[AAxis] := FDestAngles[AAxis] - 360;
  BeginRotation(True);
end;

procedure TD3Mover.EventIsRotating;
var
  LThreads: ID3ScriptThreads;
begin
  LThreads := Game.GetScriptThreads;
  if Assigned(LThreads) then
    LThreads.ReturnInteger(Ord(FPhysicsObj.GetAngularExtrapolationType <> ID_EXTRAPOLATION_NONE));
end;

procedure TD3Mover.EventStopMoving;
begin
  FDestPosition := FPhysicsObj.GetLocalOrigin;
  DoneMoving;
end;

procedure TD3Mover.DoneMoving;
var
  LZero: TIdVec3;
  LThreads: ID3ScriptThreads;
begin
  if FLastCommand <> mcSpline then
  begin
    // set our final position so that we get rid of any numerical inaccuracy
    LZero.Zero;
    FPhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_NONE, 0, 0, FDestPosition, LZero, LZero);
  end;
  FLastCommand := mcNone;
  LThreads := Game.GetScriptThreads;
  if Assigned(LThreads) and (FMoveThread <> 0) then
    LThreads.ObjectMoveDone(FMoveThread, EntityNumber);
  FMoveThread := 0;
  StopSound(D3_SND_CHANNEL_BODY);
end;

// idMover::UpdateMoveSound and UpdateRotationSound, which have the same body
procedure TD3Mover.UpdateStageSound(const AStage: TD3MoveStage);
begin
  case AStage of
    mvAcceleration:
      begin
        EmitSound('snd_accel', D3_SND_CHANNEL_BODY2);
        EmitSound('snd_move', D3_SND_CHANNEL_BODY);
      end;
    mvLinear:
      EmitSound('snd_move', D3_SND_CHANNEL_BODY);
    mvDeceleration:
      begin
        StopSound(D3_SND_CHANNEL_BODY);
        EmitSound('snd_decel', D3_SND_CHANNEL_BODY2);
      end;
    mvFinished:
      StopSound(D3_SND_CHANNEL_BODY);
  end;
end;

procedure TD3Mover.EventUpdateMove;
var
  LOrg: TIdVec3;
  LZero: TIdVec3;
begin
  LOrg := FPhysicsObj.GetLocalOrigin;
  LZero.Zero;
  UpdateStageSound(FMove.Stage);
  case FMove.Stage of
    mvAcceleration:
      begin
        FPhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_ACCELLINEAR, Game.GetTime, FMove.Acceleration, LOrg,
          FMove.Dir, LZero);
        if FMove.MoveTime > 0 then
          FMove.Stage := mvLinear
        else if FMove.Deceleration > 0 then
          FMove.Stage := mvDeceleration
        else
          FMove.Stage := mvFinished;
      end;
    mvLinear:
      begin
        FPhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_LINEAR, Game.GetTime, FMove.MoveTime, LOrg, FMove.Dir,
          LZero);
        if FMove.Deceleration <> 0 then
          FMove.Stage := mvDeceleration
        else
          FMove.Stage := mvFinished;
      end;
    mvDeceleration:
      begin
        FPhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_DECELLINEAR, Game.GetTime, FMove.Deceleration, LOrg,
          FMove.Dir, LZero);
        FMove.Stage := mvFinished;
      end;
    mvFinished:
      DoneMoving;
  end;
end;

procedure TD3Mover.BeginMove;
var
  LStage: TD3MoveStage;
  LOrg: TIdVec3;
  LDist: Single;
  LAccelDist: Single;
  LTotalAccelTime: Integer;
  LAt: Integer;
  LDt: Integer;
  LZero: TIdVec3;
begin
  FLastCommand := mcMoving;
  FMoveThread := 0;

  LOrg := FPhysicsObj.GetLocalOrigin;
  FMoveDelta := FDestPosition - LOrg;
  LZero.Zero;
  if FMoveDelta = LZero then
  begin
    DoneMoving;
    Exit;
  end;

  // scale times up to whole physics frames
  LAt := TD3PhysicsTime.SnapToFrame(FAccelTime);
  Inc(FMoveTime, LAt - FAccelTime);
  FAccelTime := LAt;
  LDt := TD3PhysicsTime.SnapToFrame(FDecelTime);
  Inc(FMoveTime, LDt - FDecelTime);
  FDecelTime := LDt;

  // if we're moving at a specific speed, we need to calculate the move time
  if FMoveSpeed <> 0 then
  begin
    LDist := FMoveDelta.Length;
    LTotalAccelTime := FAccelTime + FDecelTime;
    // calculate the distance we'll move during acceleration and deceleration
    LAccelDist := LTotalAccelTime * Single(0.5) * Single(0.001) * FMoveSpeed;
    if LAccelDist >= LDist then
      // going too slow for this distance to move at a constant speed
      FMoveTime := LTotalAccelTime
    else
      // calculate move time taking acceleration into account
      FMoveTime := Trunc(LTotalAccelTime + Single(1000.0) * (LDist - LAccelDist) / FMoveSpeed);
  end;

  // scale time up to a whole physics frames
  FMoveTime := TD3PhysicsTime.SnapToFrame(FMoveTime);

  if FAccelTime <> 0 then
    LStage := mvAcceleration
  else if FMoveTime <= FDecelTime then
    LStage := mvDeceleration
  else
    LStage := mvLinear;

  LAt := FAccelTime;
  LDt := FDecelTime;
  if LAt + LDt > FMoveTime then
  begin
    // there's no real correct way to handle this, so we just scale
    // the times to fit into the move time in the same proportions
    LAt := TD3PhysicsTime.SnapToFrame(LAt * FMoveTime div (LAt + LDt));
    LDt := FMoveTime - LAt;
  end;

  FMoveDelta := FMoveDelta * (Single(1000.0) / (Single(FMoveTime) - (LAt + LDt) * Single(0.5)));

  FMove.Stage := LStage;
  FMove.Acceleration := LAt;
  FMove.MoveTime := FMoveTime - LAt - LDt;
  FMove.Deceleration := LDt;
  FMove.Dir := FMoveDelta;

  ProcessEvent(Game.GetEvents.ReachedPos);
end;

procedure TD3Mover.MoveToPos(const APos: TIdVec3);
begin
  FDestPosition := GetLocalCoordinates(APos);
  BeginMove;
end;

procedure TD3Mover.EventMoveTo(const AEntity: TD3Entity);
begin
  if not Assigned(AEntity) then
  begin
    // the original goes on to dereference it
    Game.Warning(SEntityNotFound);
    Exit;
  end;
  FDestPosition := GetLocalCoordinates(AEntity.GetPhysics.GetOrigin);
  BeginMove;
end;

function TD3Mover.VectorForDir(const AAngle: Single): TIdVec3;
var
  LAngles: TIdAngles;
  LForward: TIdVec3;
  LRight: TIdVec3;
  LUp: TIdVec3;
begin
  case Trunc(AAngle) of
    -1, -7: Result.SetValues(0, 0, 1);
    -2, -8: Result.SetValues(0, 0, -1);
    -3, -4, -5, -6:
      begin
        // left, right, forward and back: the yaw of the local angles
        LAngles := FPhysicsObj.GetLocalAngles;
        LAngles.Pitch := 0;
        LAngles.Roll := 0;
        case Trunc(AAngle) of
          -3: LAngles.Yaw := LAngles.Yaw + 90;
          -4: LAngles.Yaw := LAngles.Yaw - 90;
          -6: LAngles.Yaw := LAngles.Yaw + 180;
        end;
        Result := LAngles.ToForward;
      end;
    -9, -10:
      begin
        LAngles := FPhysicsObj.GetLocalAngles;
        LAngles.ToVectors(LForward, LRight, LUp);
        if Trunc(AAngle) = -9 then
          Result := LRight * Single(-1)
        else
          Result := LRight;
      end;
    -11: Result := FPhysicsObj.GetLocalAngles.ToForward;
    -12: Result := FPhysicsObj.GetLocalAngles.ToForward * Single(-1);
  else
    Result := GetWorldVector(TIdAngles.Create(0, AAngle, 0).ToForward);
  end;
end;

procedure TD3Mover.EventMoveDir(const AAngle, ADistance: Single);
var
  LDir: TIdVec3;
  LOrg: TIdVec3;
begin
  LOrg := FPhysicsObj.GetLocalOrigin;
  LDir := VectorForDir(AAngle);
  FDestPosition := LOrg + LDir * ADistance;
  BeginMove;
end;

procedure TD3Mover.EventMoveAccelerateTo(const ASpeed, ATime: Single);
var
  LDir: TIdVec3;
  LOrg: TIdVec3;
  LVelocity: Single;
  LAt: Integer;
begin
  if ATime < 0 then
    World.Error(SAccelToTime);
  LDir := FPhysicsObj.GetLinearVelocity;
  LVelocity := LDir.Normalize;
  // if not moving already
  if LVelocity = 0 then
    World.Error(SAccelToStill);
  // if already moving faster than the desired speed
  if LVelocity >= ASpeed then
    Exit;

  LAt := TD3PhysicsTime.SnapToFrame(TDoomScriptConvert.SecToMs(ATime));
  FLastCommand := mcMoving;
  LOrg := FPhysicsObj.GetLocalOrigin;

  // the direction and the destination of the move are not updated (as the original): when the ramp ends the stage is
  // run again with the old direction, and the move ends by snapping to the old destination
  FMove.Stage := mvAcceleration;
  FMove.Acceleration := LAt;
  FMove.MoveTime := 0;
  FMove.Deceleration := 0;

  EmitSound('snd_accel', D3_SND_CHANNEL_BODY2);
  EmitSound('snd_move', D3_SND_CHANNEL_BODY);
  FPhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_ACCELLINEAR, Game.GetTime, FMove.Acceleration, LOrg,
    LDir * (ASpeed - LVelocity), LDir * LVelocity);
end;

procedure TD3Mover.EventMoveDecelerateTo(const ASpeed, ATime: Single);
var
  LDir: TIdVec3;
  LOrg: TIdVec3;
  LVelocity: Single;
  LDt: Integer;
begin
  if ATime < 0 then
    World.Error(SDecelToTime);
  LDir := FPhysicsObj.GetLinearVelocity;
  LVelocity := LDir.Normalize;
  // if not moving already
  if LVelocity = 0 then
    World.Error(SDecelToStill);
  // if already moving slower than the desired speed
  if LVelocity <= ASpeed then
    Exit;

  LDt := TD3PhysicsTime.SnapToFrame(TDoomScriptConvert.SecToMs(ATime));
  FLastCommand := mcMoving;
  LOrg := FPhysicsObj.GetLocalOrigin;

  FMove.Stage := mvDeceleration;
  FMove.Acceleration := 0;
  FMove.MoveTime := 0;
  FMove.Deceleration := LDt;

  EmitSound('snd_decel', D3_SND_CHANNEL_BODY2);
  EmitSound('snd_move', D3_SND_CHANNEL_BODY);
  FPhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_DECELLINEAR, Game.GetTime, FMove.Deceleration, LOrg,
    LDir * (LVelocity - ASpeed), LDir * ASpeed);
end;

procedure TD3Mover.EventBob(const ASpeed, APhase: Single; const ADepth: TIdVec3);
var
  LStart: Single;
  LDuration: Single;
  LZero: TIdVec3;
begin
  LStart := ASpeed * 1000;
  LStart := LStart * APhase;
  LDuration := ASpeed * 500;
  LZero.Zero;
  // no end: no <reachedpos> is posted and the body never rests
  FPhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_DECELSINE or ID_EXTRAPOLATION_NOSTOP, Trunc(LStart),
    Trunc(LDuration), FPhysicsObj.GetLocalOrigin, ADepth * Single(2.0), LZero);
end;

procedure TD3Mover.EventSway(const ASpeed, APhase: Single; const ADepth: TIdAngles);
var
  LAngles: TIdAngles;
  LAngularSpeed: TIdAngles;
  LZero: TIdAngles;
  LSquare: Single;
  LDuration: Single;
  LDivisor: Single;
  LStart: Single;
  LLength: Single;
begin
  // the original only asserts speed > 0: with 0 the times would not be numbers
  if ASpeed = 0 then
    World.Error(SSwaySpeed);
  LAngles := FPhysicsObj.GetLocalAngles;
  LSquare := ADepth.Pitch * ADepth.Pitch + ADepth.Yaw * ADepth.Yaw + ADepth.Roll * ADepth.Roll;
  LDuration := TIdMath.Sqrt(LSquare) / ASpeed;
  LDivisor := LDuration * ID_SQRT_1OVER2;
  LZero.Zero;
  // with no depth the duration is 0 and the speed (not a number in the original) is never read
  if LDivisor <> 0 then
    LAngularSpeed := ADepth / LDivisor
  else
    LAngularSpeed := LZero;
  LStart := LDuration * 1000;
  LStart := LStart * APhase;
  LLength := LDuration * 1000;
  FPhysicsObj.SetAngularExtrapolation(ID_EXTRAPOLATION_DECELSINE or ID_EXTRAPOLATION_NOSTOP, Trunc(LStart),
    Trunc(LLength), LAngles, LAngularSpeed, LZero);
end;

procedure TD3Mover.EventSetMoveSpeed(const ASpeed: Single);
begin
  if ASpeed <= 0 then
    World.Error(SSpeed);
  FMoveSpeed := ASpeed;
  // move_time is calculated for each move when move_speed is non-0
  FMoveTime := 0;
end;

procedure TD3Mover.EventSetMoveTime(const ATime: Single);
begin
  if ATime <= 0 then
    World.Error(STime);
  FMoveSpeed := 0;
  FMoveTime := TDoomScriptConvert.SecToMs(ATime);
end;

procedure TD3Mover.EventSetAccelTime(const ATime: Single);
begin
  if ATime < 0 then
    World.Error(SAccelTime);
  FAccelTime := TDoomScriptConvert.SecToMs(ATime);
end;

procedure TD3Mover.EventSetDecelTime(const ATime: Single);
begin
  if ATime < 0 then
    World.Error(SDecelTime);
  FDecelTime := TDoomScriptConvert.SecToMs(ATime);
end;

procedure TD3Mover.EventIsMoving;
var
  LThreads: ID3ScriptThreads;
begin
  LThreads := Game.GetScriptThreads;
  if Assigned(LThreads) then
    LThreads.ReturnInteger(Ord(FPhysicsObj.GetLinearExtrapolationType <> ID_EXTRAPOLATION_NONE));
end;

function TD3Mover.RespawnsForRestore: Boolean;
begin
  Result := ClassType = TD3Mover;
end;

class procedure TD3Mover.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LMover: TD3Mover;
  LPortals: ID3GamePortals;
  LSpline: TIdCurveSpline<TIdVec3>;
begin
  LMover := TD3Mover(AInstance);
  LMover.FPhysicsObj.SaveTo(ASave);
  ASave.WriteInt(Ord(LMover.FMove.Stage));
  ASave.WriteInt(LMover.FMove.Acceleration);
  ASave.WriteInt(LMover.FMove.MoveTime);
  ASave.WriteInt(LMover.FMove.Deceleration);
  ASave.WriteVec3(LMover.FMove.Dir);
  ASave.WriteInt(Ord(LMover.FRot.Stage));
  ASave.WriteInt(LMover.FRot.Acceleration);
  ASave.WriteInt(LMover.FRot.MoveTime);
  ASave.WriteInt(LMover.FRot.Deceleration);
  ASave.WriteAngles(LMover.FRot.Rot);
  ASave.WriteInt(LMover.FMoveThread);
  ASave.WriteInt(LMover.FRotateThread);
  ASave.WriteAngles(LMover.FDestAngles);
  ASave.WriteAngles(LMover.FAngleDelta);
  ASave.WriteVec3(LMover.FDestPosition);
  ASave.WriteVec3(LMover.FMoveDelta);
  ASave.WriteFloat(LMover.FMoveSpeed);
  ASave.WriteInt(LMover.FMoveTime);
  ASave.WriteInt(LMover.FDecelTime);
  ASave.WriteInt(LMover.FAccelTime);
  ASave.WriteBool(LMover.FStopRotation);
  ASave.WriteBool(LMover.FUseSplineAngles);
  ASave.WriteInt(Ord(LMover.FLastCommand));
  ASave.WriteInt(LMover.FAreaPortal);
  if LMover.FAreaPortal > 0 then
  begin
    LPortals := nil;
    if Assigned(LMover.Game) then
      Supports(LMover.Game, ID3GamePortals, LPortals);
    if Assigned(LPortals) then
      ASave.WriteInt(LPortals.GetPortalState(LMover.FAreaPortal))
    else
      ASave.WriteInt(0);
  end;
  ASave.WriteInt(LMover.FSplineEnt.Value);
  LSpline := LMover.FPhysicsObj.GetSpline;
  ASave.WriteBool(Assigned(LSpline));
  if Assigned(LSpline) then
  begin
    ASave.WriteInt(Trunc(LSpline.GetTime(0)));
    ASave.WriteInt(Trunc(LSpline.GetTime(LSpline.GetNumValues - 1) - LSpline.GetTime(0)));
    ASave.WriteInt(LMover.FPhysicsObj.GetSplineAcceleration);
    ASave.WriteInt(LMover.FPhysicsObj.GetSplineDeceleration);
    ASave.WriteInt(Ord(LMover.FPhysicsObj.UsingSplineAngles));
  end;
end;

class procedure TD3Mover.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LMover: TD3Mover;
  LPortals: ID3GamePortals;
  LState: Integer;
  LCommand: Integer;
  LStart: Integer;
  LTotal: Integer;
  LAccelTime: Integer;
  LDecelTime: Integer;
  LUseAngles: Integer;

  function ReadStage: TD3MoveStage;
  var
    LValue: Integer;
  begin
    LValue := ARestore.ReadInt;
    if (LValue < Ord(Low(TD3MoveStage))) or (LValue > Ord(High(TD3MoveStage))) then
      ARestore.Error(AnsiString(Format(SSaveStage, [LValue])));
    Result := TD3MoveStage(LValue);
  end;

begin
  LMover := TD3Mover(AInstance);
  LMover.FPhysicsObj.RestoreFrom(ARestore);
  LMover.FMove.Stage := ReadStage;
  LMover.FMove.Acceleration := ARestore.ReadInt;
  LMover.FMove.MoveTime := ARestore.ReadInt;
  LMover.FMove.Deceleration := ARestore.ReadInt;
  LMover.FMove.Dir := ARestore.ReadVec3;
  LMover.FRot.Stage := ReadStage;
  LMover.FRot.Acceleration := ARestore.ReadInt;
  LMover.FRot.MoveTime := ARestore.ReadInt;
  LMover.FRot.Deceleration := ARestore.ReadInt;
  LMover.FRot.Rot := ARestore.ReadAngles;
  LMover.FMoveThread := ARestore.ReadInt;
  LMover.FRotateThread := ARestore.ReadInt;
  LMover.FDestAngles := ARestore.ReadAngles;
  LMover.FAngleDelta := ARestore.ReadAngles;
  LMover.FDestPosition := ARestore.ReadVec3;
  LMover.FMoveDelta := ARestore.ReadVec3;
  LMover.FMoveSpeed := ARestore.ReadFloat;
  LMover.FMoveTime := ARestore.ReadInt;
  LMover.FDecelTime := ARestore.ReadInt;
  LMover.FAccelTime := ARestore.ReadInt;
  LMover.FStopRotation := ARestore.ReadBool;
  LMover.FUseSplineAngles := ARestore.ReadBool;
  LCommand := ARestore.ReadInt;
  if (LCommand < Ord(Low(TD3MoverCommand))) or (LCommand > Ord(High(TD3MoverCommand))) then
    ARestore.Error(AnsiString(Format(SSaveCommand, [LCommand])));
  LMover.FLastCommand := TD3MoverCommand(LCommand);
  // the portal is the one the spawn found on the same map
  if ARestore.ReadInt <> LMover.FAreaPortal then
    ARestore.Error(SSavePortal);
  if LMover.FAreaPortal > 0 then
  begin
    LState := ARestore.ReadInt;
    if Assigned(LMover.Game) and Supports(LMover.Game, ID3GamePortals, LPortals) then
      LPortals.SetPortalState(LMover.FAreaPortal, LState);
  end;
  LMover.FSplineEnt := TD3EntityPtr.FromValue(ARestore.ReadInt);
  if ARestore.ReadBool then
  begin
    LStart := ARestore.ReadInt;
    LTotal := ARestore.ReadInt;
    LAccelTime := ARestore.ReadInt;
    LDecelTime := ARestore.ReadInt;
    LUseAngles := ARestore.ReadInt;
    LMover.PostEventMS(LMover.Game.GetEvents.PostRestore, 0, [TDoomScriptConvert.IntArg(LStart),
      TDoomScriptConvert.IntArg(LTotal), TDoomScriptConvert.IntArg(LAccelTime),
      TDoomScriptConvert.IntArg(LDecelTime), TDoomScriptConvert.IntArg(LUseAngles)]);
  end;
end;

end.
