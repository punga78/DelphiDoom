{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idMover_Binary                            }
{                                                                              }
{  Port of Doom 3 (id Software): game\Mover.h, Mover.cpp (idMover_Binary: the  }
{  base of doors and plats, a mover that goes between two positions) with its  }
{  area portal. Gui targets, buddies and pushing are not ported; the physics   }
{  is TD3PhysicsParametric.                                                    }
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
unit DelphiDoom.D3Game.MoverBinary;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef,
  DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.PhysicsParametric, DelphiDoom.D3Game.Portals.Intf, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.D3Game.MoverGuiTargets;

type
  /// <summary>moverState_t</summary>
  TD3MoverState = (msPos1, msPos2, ms1To2, ms2To1);

  /// <summary>
  ///   idMover_Binary: moves between two positions (<c>pos1</c> and <c>pos2</c>) in <c>duration</c> ms, with optional
  ///   acceleration and deceleration. Movers of the same <c>team</c> move together: the first one spawned is the move
  ///   master (it receives the activation) and the others are on its activate chain. When the motion ends the physics
  ///   posts <c>&lt;reachedpos&gt;</c> and the mover waits <c>wait</c> seconds before it returns (unless it toggles).
  /// </summary>
  TD3MoverBinary = class(TD3Entity)
  strict private
    FPos1: TIdVec3;
    FPos2: TIdVec3;
    FMoverState: TD3MoverState;
    FMoveMaster: TD3MoverBinary;
    FActivateChain: TD3MoverBinary;
    FWait: Single;
    FDuration: Integer;
    FAccelTime: Integer;
    FDecelTime: Integer;
    FActivatedBy: TD3EntityPtr;
    FStateStartTime: Integer;
    FTeam: AnsiString;
    FEnabled: Boolean;
    FMoveThread: Integer;
    FBlocked: Boolean;
    FPhysicsObj: TD3PhysicsParametric;
    FAreaPortal: Integer;
    FGuiTargets: TD3MoverGuiTargets;
    procedure EventSetCallback;
    procedure FindGuiTargets;
    procedure SetGuiState(const AKey, AValue: AnsiString);
    procedure EventInitGuiTargets;
    procedure UpdateMoverSound(const AState: TD3MoverState);
  protected
    /// <summary>idMover_Binary::PreBind: the two positions go from the master's space to the world's</summary>
    procedure PreBind; override;
    /// <summary>idMover_Binary::PostBind: and back into the (new) master's space</summary>
    procedure PostBind; override;
    procedure EventReachedBinaryMover; virtual;
    procedure EventUse(const AActivator: TD3Entity); virtual;
    /// <summary>idMover_Binary::Event_OpenPortal: opens the portal of every mover of the team that has one</summary>
    procedure OpenPortal; virtual;
    /// <summary>idMover_Binary::Event_ClosePortal: closes the portal of every visible mover of the team that has one</summary>
    procedure ClosePortal; virtual;
  public
    destructor Destroy; override;
    /// <summary>
    ///   idMover_Binary::SetGuiStates: <c>movestate</c> in the guis of the gui targets of this mover and of the movers
    ///   of its activate chain (not in the guis of the movers themselves)
    /// </summary>
    procedure SetGuiStates(const AState: AnsiString);
    /// <summary>The entities of the <c>guiTarget</c> keys, found after the spawn of the map; nil before</summary>
    property GuiTargets: TD3MoverGuiTargets read FGuiTargets;
    /// <summary>idMover_Binary::SetPortalState: the area portal open (PS_BLOCK_NONE) or closed (PS_BLOCK_ALL)</summary>
    procedure SetPortalState(const AOpen: Boolean);
    /// <summary>The portals of the game, nil with a game that has none</summary>
    function GamePortals: ID3GamePortals;
    /// <summary>idMover_Binary::Spawn: reads the team, makes the physics and joins the team</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The <c>EVENT</c> lines of idMover_Binary</summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
    /// <summary>idMover_Binary::GetMovedir: -1 is up, -2 is down, else the direction of the yaw</summary>
    class function GetMovedir(const AAngle: Single): TIdVec3; static;
    /// <summary>idMover_Binary::InitSpeed: pos1, pos2 and the speed give the duration (speed 0 is 100)</summary>
    procedure InitSpeed(const APos1, APos2: TIdVec3; const ASpeed, AAccelTime, ADecelTime: Single);
    /// <summary>idMover_Binary::InitTime</summary>
    procedure InitTime(const APos1, APos2: TIdVec3; const ATime, AAccelTime, ADecelTime: Single);
    /// <summary>idMover_Binary::SetMoverState</summary>
    procedure SetMoverState(const ANewState: TD3MoverState; const ATime: Integer);
    /// <summary>idMover_Binary::MatchActivateTeam: every mover of the team goes to the state at the same time</summary>
    procedure MatchActivateTeam(const ANewState: TD3MoverState; const ATime: Integer);
    /// <summary>Puts this mover on the activate chain of the master</summary>
    procedure JoinActivateTeam(const AMaster: TD3MoverBinary);
    /// <summary>idMover_Binary::Enable</summary>
    procedure Enable(const AValue: Boolean);
    /// <summary>idMover_Binary::GotoPosition1</summary>
    procedure GotoPosition1;
    /// <summary>idMover_Binary::GotoPosition2</summary>
    procedure GotoPosition2;
    /// <summary>idMover_Binary::Use_BinaryMover</summary>
    procedure UseBinaryMover(const AActivator: TD3Entity);
    /// <summary>idMover_Binary::SetBlocked: the whole team</summary>
    procedure SetBlocked(const AValue: Boolean);
    /// <summary>idMover_Binary::IsBlocked</summary>
    function IsBlocked: Boolean;
    /// <summary>idMover_Binary::GetActivator: who used the mover last</summary>
    function GetActivator: TD3Entity;
    /// <summary>The closed position</summary>
    property Pos1: TIdVec3 read FPos1 write FPos1;
    /// <summary>The open position</summary>
    property Pos2: TIdVec3 read FPos2 write FPos2;
    /// <summary>moverState</summary>
    property MoverState: TD3MoverState read FMoverState;
    /// <summary>The first mover of the team, which receives the activation</summary>
    property MoveMaster: TD3MoverBinary read FMoveMaster;
    /// <summary>The next mover of the team</summary>
    property ActivateChain: TD3MoverBinary read FActivateChain;
    /// <summary>The seconds at pos2 before the return; negative: never</summary>
    property Wait: Single read FWait write FWait;
    /// <summary>Milliseconds of the motion</summary>
    property Duration: Integer read FDuration;
    /// <summary>Milliseconds of the acceleration</summary>
    property AccelTime: Integer read FAccelTime;
    /// <summary>Milliseconds of the deceleration</summary>
    property DecelTime: Integer read FDecelTime;
    /// <summary>The time of the last change of state</summary>
    property StateStartTime: Integer read FStateStartTime;
    /// <summary>The <c>team</c> key</summary>
    property Team: AnsiString read FTeam;
    /// <summary>A disabled mover does not move</summary>
    property Enabled: Boolean read FEnabled write FEnabled;
    /// <summary>The script thread that waits for the mover, 0 for none</summary>
    property MoveThread: Integer read FMoveThread;
    /// <summary>The parametric physics of the mover</summary>
    property PhysicsObj: TD3PhysicsParametric read FPhysicsObj;
    /// <summary>The area portal of the mover (areaPortal), 0 for none; the door finds it at spawn</summary>
    property AreaPortal: Integer read FAreaPortal write FAreaPortal;
    /// <summary>
    ///   idMover_Binary::Save (T33): the two positions, the state, the team (as objects of the save), wait, the times,
    ///   who used it, the time of the state, the team name, enabled, the thread that waits, the physics object, the
    ///   state of the area portal and blocked. The sounds, damage, updateStatus and the buddies are not members of the
    ///   port; the gui targets are not written (the spawn of the map populated again finds them from the same keys).
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idMover_Binary::Restore into the physics the spawn function made; the portal gets its state back</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
  end;

implementation

uses
  DelphiDoom.IdLib.Text.Strings, DelphiDoom.Scanner.IdDict, DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.MathCore.Float.Conversions, DelphiDoom.MathCore.Float.Extrapolate,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.PhysicsTime,
  DelphiDoom.D3Render.Types;

const
  SBadMoverState = 'Event_Reached_BinaryMover: bad moverState';
  SSaveState = 'idMover_Binary::Restore: bad mover state %d';
  SSaveTeam = 'idMover_Binary::Restore: the team of the save is not a binary mover';
  SSavePortal = 'idMover_Binary::Restore: the area portal differs from the save';
  SGuiTargetKey = 'guiTarget';

destructor TD3MoverBinary.Destroy;
var
  LMover: TD3MoverBinary;
begin
  // if this is the mover master
  if Self = FMoveMaster then
  begin
    // make the next mover in the chain the move master
    LMover := FMoveMaster;
    while Assigned(LMover) do
    begin
      LMover.FMoveMaster := FActivateChain;
      LMover := LMover.FActivateChain;
    end;
  end
  else
  begin
    // remove mover from the activate chain
    LMover := FMoveMaster;
    while Assigned(LMover) do
    begin
      if LMover.FActivateChain = Self then
      begin
        LMover.FActivateChain := FActivateChain;
        Break;
      end;
      LMover := LMover.FActivateChain;
    end;
  end;
  FreeAndNil(FGuiTargets);
  inherited Destroy;
end;

class procedure TD3MoverBinary.SpawnClass(const AInstance: TD3Class);
var
  LSelf: TD3MoverBinary;
  LEntity: TD3Entity;
  LHost: TD3PhysicsHost;
  LGame: ID3EntityGame;
  LOrigin: TIdVec3;
  LMins: TIdVec3;
  LMaxs: TIdVec3;
  LNeverMoves: TIdVec3;
  LNeverAngles: TIdAngles;
begin
  LSelf := TD3MoverBinary(AInstance);
  LGame := LSelf.Game;
  LSelf.FMoveThread := 0;
  LSelf.FEnabled := True;
  LSelf.FActivateChain := nil;
  LSelf.FActivatedBy := TD3EntityPtr.Make(LGame, LSelf);
  LSelf.SpawnArgs.GetFloat('wait', '0', LSelf.FWait);
  LSelf.FTeam := LSelf.SpawnArgs.GetString('team', '');

  if Length(LSelf.FTeam) = 0 then
    LEntity := LSelf
  else
  begin
    // find the first entity spawned on this team (which could be us)
    LEntity := LGame.GetSpawnedEntities.Next;
    while Assigned(LEntity) do
    begin
      if (LEntity is TD3MoverBinary) and
        (TIdStrings.Icmp(TD3MoverBinary(LEntity).FTeam, LSelf.FTeam) = 0) then
        Break;
      LEntity := LEntity.SpawnNode.Next;
    end;
    if not Assigned(LEntity) then
      LEntity := LSelf;
  end;
  LSelf.FMoveMaster := TD3MoverBinary(LEntity);

  // create a physics team for the binary mover parts
  if LEntity <> LSelf then
    LSelf.JoinTeam(LEntity);

  LOrigin := LSelf.GetPhysics.GetOrigin;
  LMins := LSelf.GetPhysics.GetAbsBoundsMin - LOrigin;
  LMaxs := LSelf.GetPhysics.GetAbsBoundsMax - LOrigin;
  LHost := LSelf.CreatePhysicsHost;
  LSelf.FPhysicsObj := TD3PhysicsParametric.CreateMoverPhysics(LHost, LSelf.GetPhysics, LMins, LMaxs,
    LGame.GetClip, LSelf);
  LSelf.FPhysicsObj.SetOrigin(LOrigin);
  LSelf.FPhysicsObj.SetAxis(LSelf.GetPhysics.GetAxis);
  if not LSelf.SpawnArgs.GetBool('solid', '1') then
    LSelf.FPhysicsObj.SetContents(0);
  if not LSelf.SpawnArgs.GetBool('nopush') then
    LSelf.FPhysicsObj.SetPusher;
  LNeverMoves.Zero;
  LNeverAngles.Zero;
  LSelf.FPhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_NONE, 0, 0, LOrigin, LNeverMoves, LNeverMoves);
  LSelf.FPhysicsObj.SetAngularExtrapolation(ID_EXTRAPOLATION_NONE, 0, 0,
    TIdRotationConversions.MatToAngles(LSelf.GetPhysics.GetAxis), LNeverAngles, LNeverAngles);
  LSelf.SetPhysics(LSelf.FPhysicsObj);

  if LSelf.FMoveMaster <> LSelf then
    LSelf.JoinActivateTeam(LSelf.FMoveMaster);

  if LSelf.SpawnArgs.MatchPrefix(SGuiTargetKey) >= 0 then
  begin
    if LGame.IsStartup then
      LSelf.PostEventMS(LGame.GetEvents.FindGuiTargets, 0)
    else
      // not during spawn, so it's ok to get the targets
      LSelf.FindGuiTargets;
  end;
end;

procedure TD3MoverBinary.FindGuiTargets;
begin
  if not Assigned(Game) then
    Exit;
  if not Assigned(FGuiTargets) then
    FGuiTargets := TD3MoverGuiTargets.Create(Game);
  FGuiTargets.Find(SpawnArgs);
end;

procedure TD3MoverBinary.SetGuiState(const AKey, AValue: AnsiString);
begin
  // the original of idMover_Binary does not print (the one of idMover does)
  if Assigned(FGuiTargets) then
    FGuiTargets.SetGuiState(AKey, AValue);
end;

procedure TD3MoverBinary.SetGuiStates(const AState: AnsiString);
var
  LMover: TD3MoverBinary;
begin
  LMover := Self;
  while Assigned(LMover) do
  begin
    if Assigned(LMover.FGuiTargets) and (LMover.FGuiTargets.Count > 0) then
      LMover.SetGuiState(D3_GUI_MOVE_STATE, AState);
    LMover := LMover.FActivateChain;
  end;
end;

procedure TD3MoverBinary.EventInitGuiTargets;
begin
  if Assigned(FGuiTargets) and (FGuiTargets.Count > 0) then
    SetGuiState(D3_GUI_MOVE_STATE, D3_GUI_MOVER_POS1);
end;

class procedure TD3MoverBinary.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.FindGuiTargets,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3MoverBinary(ATarget).FindGuiTargets;
    end);
  AType.AddEvent(AEvents.InitGuiTargets,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3MoverBinary(ATarget).EventInitGuiTargets;
    end);
  AType.AddEvent(AEvents.SetCallback,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3MoverBinary(ATarget).EventSetCallback;
    end);
  AType.AddEvent(AEvents.ReturnToPos1,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3MoverBinary(ATarget).MatchActivateTeam(ms2To1, TD3MoverBinary(ATarget).Game.GetTime);
    end);
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3MoverBinary(ATarget).EventUse(TD3MoverBinary(ATarget).EntityFromArg(AArgs[0]));
    end);
  AType.AddEvent(AEvents.ReachedPos,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3MoverBinary(ATarget).EventReachedBinaryMover;
    end);
  AType.AddEvent(AEvents.MatchTeam,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3MoverBinary(ATarget).MatchActivateTeam(TD3MoverState(AArgs[0].IntValue), AArgs[1].IntValue);
    end);
  AType.AddEvent(AEvents.Enable,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LSlave: TD3MoverBinary;
    begin
      // the original calls Enable( false ) here too (conserved)
      LSlave := TD3MoverBinary(ATarget).FMoveMaster;
      while Assigned(LSlave) do
      begin
        LSlave.Enable(False);
        LSlave := LSlave.FActivateChain;
      end;
    end);
  AType.AddEvent(AEvents.OpenPortal,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3MoverBinary(ATarget).OpenPortal;
    end);
  AType.AddEvent(AEvents.ClosePortal,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3MoverBinary(ATarget).ClosePortal;
    end);
  AType.AddEvent(AEvents.Disable,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LSlave: TD3MoverBinary;
    begin
      LSlave := TD3MoverBinary(ATarget).FMoveMaster;
      while Assigned(LSlave) do
      begin
        LSlave.Enable(False);
        LSlave := LSlave.FActivateChain;
      end;
    end);
end;

function TD3MoverBinary.GamePortals: ID3GamePortals;
begin
  if not Assigned(Game) or not Supports(Game, ID3GamePortals, Result) then
    Result := nil;
end;

procedure TD3MoverBinary.SetPortalState(const AOpen: Boolean);
var
  LPortals: ID3GamePortals;
begin
  LPortals := GamePortals;
  if not Assigned(LPortals) then
    Exit;
  if AOpen then
    LPortals.SetPortalState(FAreaPortal, D3_PS_BLOCK_NONE)
  else
    LPortals.SetPortalState(FAreaPortal, D3_PS_BLOCK_ALL);
end;

procedure TD3MoverBinary.OpenPortal;
var
  LSlave: TD3MoverBinary;
begin
  LSlave := FMoveMaster;
  while Assigned(LSlave) do
  begin
    if LSlave.FAreaPortal <> 0 then
      LSlave.SetPortalState(True);
    LSlave := LSlave.FActivateChain;
  end;
end;

procedure TD3MoverBinary.ClosePortal;
var
  LSlave: TD3MoverBinary;
begin
  LSlave := FMoveMaster;
  while Assigned(LSlave) do
  begin
    if not LSlave.IsHidden and (LSlave.FAreaPortal <> 0) then
      LSlave.SetPortalState(False);
    LSlave := LSlave.FActivateChain;
  end;
end;

procedure TD3MoverBinary.PreBind;
begin
  FPos1 := GetWorldCoordinates(FPos1);
  FPos2 := GetWorldCoordinates(FPos2);
end;

procedure TD3MoverBinary.PostBind;
begin
  FPos1 := GetLocalCoordinates(FPos1);
  FPos2 := GetLocalCoordinates(FPos2);
end;

class function TD3MoverBinary.GetMovedir(const AAngle: Single): TIdVec3;
begin
  if AAngle = -1 then
    Result.SetValues(0, 0, 1)
  else if AAngle = -2 then
    Result.SetValues(0, 0, -1)
  else
    Result := TIdAngles.Create(0, AAngle, 0).ToForward;
end;

procedure TD3MoverBinary.EventSetCallback;
var
  LThreads: ID3ScriptThreads;
begin
  LThreads := Game.GetScriptThreads;
  if not Assigned(LThreads) then
    Exit;
  if (FMoverState = ms1To2) or (FMoverState = ms2To1) then
  begin
    FMoveThread := LThreads.CurrentThreadNum;
    LThreads.ReturnInteger(1);
  end
  else
    LThreads.ReturnInteger(0);
end;

procedure TD3MoverBinary.InitSpeed(const APos1, APos2: TIdVec3; const ASpeed, AAccelTime, ADecelTime: Single);
var
  LMove: TIdVec3;
  LDistance: Single;
  LSpeed: Single;
  LZero: TIdVec3;
begin
  FPos1 := APos1;
  FPos2 := APos2;
  FAccelTime := TD3PhysicsTime.SnapToFrame(TDoomScriptConvert.SecToMs(AAccelTime));
  FDecelTime := TD3PhysicsTime.SnapToFrame(TDoomScriptConvert.SecToMs(ADecelTime));

  if ASpeed <> 0 then
    LSpeed := ASpeed
  else
    LSpeed := 100;

  // calculate time to reach second position from speed
  LMove := FPos2 - FPos1;
  LDistance := LMove.Length;
  FDuration := TD3PhysicsTime.SnapToFrame(Trunc(LDistance * 1000 / LSpeed));
  if FDuration <= 0 then
    FDuration := 1;

  FMoverState := msPos1;
  LZero.Zero;
  FPhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_NONE, 0, 0, FPos1, LZero, LZero);
  FPhysicsObj.SetLinearInterpolation(0, 0, 0, 0, LZero, LZero);
  SetOrigin(FPos1);

  PostEventMS(Game.GetEvents.InitGuiTargets, 0);
end;

procedure TD3MoverBinary.InitTime(const APos1, APos2: TIdVec3; const ATime, AAccelTime, ADecelTime: Single);
var
  LZero: TIdVec3;
begin
  FPos1 := APos1;
  FPos2 := APos2;
  FAccelTime := TD3PhysicsTime.SnapToFrame(TDoomScriptConvert.SecToMs(AAccelTime));
  FDecelTime := TD3PhysicsTime.SnapToFrame(TDoomScriptConvert.SecToMs(ADecelTime));
  FDuration := TD3PhysicsTime.SnapToFrame(TDoomScriptConvert.SecToMs(ATime));
  if FDuration <= 0 then
    FDuration := 1;

  FMoverState := msPos1;
  LZero.Zero;
  FPhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_NONE, 0, 0, FPos1, LZero, LZero);
  FPhysicsObj.SetLinearInterpolation(0, 0, 0, 0, LZero, LZero);
  SetOrigin(FPos1);

  PostEventMS(Game.GetEvents.InitGuiTargets, 0);
end;

procedure TD3MoverBinary.SetMoverState(const ANewState: TD3MoverState; const ATime: Integer);
const
  MOVER_SIGNALS: array [TD3MoverState] of Integer = (D3_SIG_MOVER_POS1, D3_SIG_MOVER_POS2, D3_SIG_MOVER_1TO2,
    D3_SIG_MOVER_2TO1);
var
  LZero: TIdVec3;
  LSpeed: TIdVec3;
  LDuration: Single;
begin
  LZero.Zero;
  FMoverState := ANewState;
  FMoveThread := 0;
  UpdateMoverSound(ANewState);
  FStateStartTime := ATime;
  LDuration := FDuration;

  Signal(MOVER_SIGNALS[ANewState]);
  case FMoverState of
    msPos1:
      FPhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_NONE, ATime, 0, FPos1, LZero, LZero);
    msPos2:
      FPhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_NONE, ATime, 0, FPos2, LZero, LZero);
    ms1To2:
      begin
        LSpeed := ((FPos2 - FPos1) * Single(1000.0)) / LDuration;
        FPhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_LINEAR, ATime, FDuration, FPos1, LSpeed, LZero);
        if (FAccelTime <> 0) or (FDecelTime <> 0) then
          FPhysicsObj.SetLinearInterpolation(ATime, FAccelTime, FDecelTime, FDuration, FPos1, FPos2)
        else
          FPhysicsObj.SetLinearInterpolation(0, 0, 0, 0, FPos1, FPos2);
      end;
    ms2To1:
      begin
        LSpeed := ((FPos1 - FPos2) * Single(1000.0)) / LDuration;
        FPhysicsObj.SetLinearExtrapolation(ID_EXTRAPOLATION_LINEAR, ATime, FDuration, FPos2, LSpeed, LZero);
        if (FAccelTime <> 0) or (FDecelTime <> 0) then
          FPhysicsObj.SetLinearInterpolation(ATime, FAccelTime, FDecelTime, FDuration, FPos2, FPos1)
        else
          FPhysicsObj.SetLinearInterpolation(0, 0, 0, 0, FPos1, FPos2);
      end;
  end;
end;

// idMover_Binary::UpdateMoverSound: only the master of the team sounds
procedure TD3MoverBinary.UpdateMoverSound(const AState: TD3MoverState);
begin
  if FMoveMaster <> Self then
    Exit;
  case AState of
    ms1To2:
      EmitSound('snd_open', D3_SND_CHANNEL_ANY);
    ms2To1:
      EmitSound('snd_close', D3_SND_CHANNEL_ANY);
  end;
end;

procedure TD3MoverBinary.MatchActivateTeam(const ANewState: TD3MoverState; const ATime: Integer);
var
  LSlave: TD3MoverBinary;
begin
  LSlave := Self;
  while Assigned(LSlave) do
  begin
    LSlave.SetMoverState(ANewState, ATime);
    LSlave := LSlave.FActivateChain;
  end;
end;

procedure TD3MoverBinary.JoinActivateTeam(const AMaster: TD3MoverBinary);
begin
  FActivateChain := AMaster.FActivateChain;
  AMaster.FActivateChain := Self;
end;

procedure TD3MoverBinary.Enable(const AValue: Boolean);
begin
  FEnabled := AValue;
end;

procedure TD3MoverBinary.EventReachedBinaryMover;
var
  LThreads: ID3ScriptThreads;
begin
  LThreads := Game.GetScriptThreads;
  if FMoverState = ms1To2 then
  begin
    // reached pos2
    if Assigned(LThreads) and (FMoveThread <> 0) then
      LThreads.ObjectMoveDone(FMoveThread, EntityNumber);
    FMoveThread := 0;
    if FMoveMaster = Self then
      EmitSound('snd_opened', D3_SND_CHANNEL_ANY);
    SetMoverState(msPos2, Game.GetTime);
    SetGuiStates(D3_GUI_MOVER_POS2);
    if FEnabled and (FWait >= 0) and (not SpawnArgs.GetBool('toggle')) then
      // return to pos1 after a delay
      PostEventSec(Game.GetEvents.ReturnToPos1, FWait);
    // fire targets
    ActivateTargets(FMoveMaster.GetActivator);
    SetBlocked(False);
  end
  else if FMoverState = ms2To1 then
  begin
    // reached pos1
    if Assigned(LThreads) and (FMoveThread <> 0) then
      LThreads.ObjectMoveDone(FMoveThread, EntityNumber);
    FMoveThread := 0;
    SetMoverState(msPos1, Game.GetTime);
    SetGuiStates(D3_GUI_MOVER_POS1);
    // close areaportals
    if FMoveMaster = Self then
      ClosePortal;
    if FEnabled and (FWait >= 0) and SpawnArgs.GetBool('continuous') then
      PostEventSec(Game.GetEvents.Activate, FWait, [EntityArg(Self)]);
    SetBlocked(False);
  end
  else
    World.Error(SBadMoverState);
end;

procedure TD3MoverBinary.GotoPosition1;
var
  LSlave: TD3MoverBinary;
  LPartial: Integer;
begin
  // only the master should control this
  if FMoveMaster <> Self then
  begin
    FMoveMaster.GotoPosition1;
    Exit;
  end;

  SetGuiStates(D3_GUI_MOVER_2TO1);

  if (FMoverState = msPos1) or (FMoverState = ms2To1) then
    // already there, or on the way
    Exit;

  if FMoverState = msPos2 then
  begin
    LSlave := Self;
    while Assigned(LSlave) do
    begin
      LSlave.CancelEvent(Game.GetEvents.ReturnToPos1);
      LSlave := LSlave.FActivateChain;
    end;
    if not SpawnArgs.GetBool('toggle') then
      ProcessEvent(Game.GetEvents.ReturnToPos1);
    Exit;
  end;

  // only partway up before reversing
  if FMoverState = ms1To2 then
  begin
    // use the physics times because this might be executed during the physics simulation
    LPartial := FPhysicsObj.GetLinearEndTime - FPhysicsObj.GetTime;
    if LPartial < 0 then
      LPartial := 0;
    MatchActivateTeam(ms2To1, FPhysicsObj.GetTime - LPartial);
    // if already at at position 1 (partial == duration) execute the reached event
    if LPartial >= FDuration then
      EventReachedBinaryMover;
  end;
end;

procedure TD3MoverBinary.GotoPosition2;
var
  LPartial: Integer;
begin
  // only the master should control this
  if FMoveMaster <> Self then
  begin
    FMoveMaster.GotoPosition2;
    Exit;
  end;

  SetGuiStates(D3_GUI_MOVER_1TO2);

  if (FMoverState = msPos2) or (FMoverState = ms1To2) then
    // already there, or on the way
    Exit;

  if FMoverState = msPos1 then
  begin
    MatchActivateTeam(ms1To2, Game.GetTime);
    // open areaportal
    OpenPortal;
    Exit;
  end;

  // only partway up before reversing
  if FMoverState = ms2To1 then
  begin
    // use the physics times because this might be executed during the physics simulation
    LPartial := FPhysicsObj.GetLinearEndTime - FPhysicsObj.GetTime;
    if LPartial < 0 then
      LPartial := 0;
    MatchActivateTeam(ms1To2, FPhysicsObj.GetTime - LPartial);
    // if already at at position 2 (partial == duration) execute the reached event
    if LPartial >= FDuration then
      EventReachedBinaryMover;
  end;
end;

procedure TD3MoverBinary.UseBinaryMover(const AActivator: TD3Entity);
var
  LSlave: TD3MoverBinary;
begin
  // only the master should be used
  if FMoveMaster <> Self then
  begin
    FMoveMaster.UseBinaryMover(AActivator);
    Exit;
  end;

  if not FEnabled then
    Exit;

  FActivatedBy := TD3EntityPtr.Make(Game, AActivator);

  if FMoverState = msPos1 then
  begin
    // FIXME: start moving USERCMD_MSEC later, because if this was player
    // triggered, gameLocal.time hasn't been advanced yet
    MatchActivateTeam(ms1To2, Game.GetTime + D3_USERCMD_MSEC);
    SetGuiStates(D3_GUI_MOVER_1TO2);
    // open areaportal
    OpenPortal;
    Exit;
  end;

  // if all the way up, just delay before coming down
  if FMoverState = msPos2 then
  begin
    if FWait = -1 then
      Exit;
    SetGuiStates(D3_GUI_MOVER_2TO1);
    LSlave := Self;
    while Assigned(LSlave) do
    begin
      LSlave.CancelEvent(Game.GetEvents.ReturnToPos1);
      if SpawnArgs.GetBool('toggle') then
        LSlave.PostEventSec(Game.GetEvents.ReturnToPos1, 0)
      else
        LSlave.PostEventSec(Game.GetEvents.ReturnToPos1, FWait);
      LSlave := LSlave.FActivateChain;
    end;
    Exit;
  end;

  // only partway down before reversing
  if FMoverState = ms2To1 then
  begin
    GotoPosition2;
    Exit;
  end;

  // only partway up before reversing
  if FMoverState = ms1To2 then
    GotoPosition1;
end;

procedure TD3MoverBinary.EventUse(const AActivator: TD3Entity);
begin
  UseBinaryMover(AActivator);
end;

procedure TD3MoverBinary.SetBlocked(const AValue: Boolean);
var
  LSlave: TD3MoverBinary;
  LIndex: Integer;
  LKeyValue: TIdKeyValue;
  LEntity: TD3Entity;
begin
  LSlave := FMoveMaster;
  while Assigned(LSlave) do
  begin
    LSlave.FBlocked := AValue;
    if AValue then
    begin
      LIndex := LSlave.SpawnArgs.MatchPrefix('triggerBlocked');
      while LIndex >= 0 do
      begin
        if LSlave.SpawnArgs.TryGetKeyVal(LIndex, LKeyValue) then
        begin
          LEntity := Game.FindEntity(LKeyValue.Value);
          if Assigned(LEntity) then
            LEntity.PostEventMS(Game.GetEvents.Activate, 0, [EntityArg(FMoveMaster.GetActivator)]);
        end;
        LIndex := LSlave.SpawnArgs.MatchPrefix('triggerBlocked', LIndex);
      end;
    end;
    LSlave := LSlave.FActivateChain;
  end;
end;

function TD3MoverBinary.IsBlocked: Boolean;
begin
  Result := FBlocked;
end;

function TD3MoverBinary.GetActivator: TD3Entity;
begin
  Result := FActivatedBy.GetEntity(Game);
end;

class procedure TD3MoverBinary.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LMover: TD3MoverBinary;
  LPortals: ID3GamePortals;
begin
  LMover := TD3MoverBinary(AInstance);
  ASave.WriteVec3(LMover.FPos1);
  ASave.WriteVec3(LMover.FPos2);
  ASave.WriteInt(Ord(LMover.FMoverState));
  ASave.WriteObject(LMover.FMoveMaster);
  ASave.WriteObject(LMover.FActivateChain);
  ASave.WriteFloat(LMover.FWait);
  ASave.WriteInt(LMover.FDuration);
  ASave.WriteInt(LMover.FAccelTime);
  ASave.WriteInt(LMover.FDecelTime);
  ASave.WriteInt(LMover.FActivatedBy.Value);
  ASave.WriteInt(LMover.FStateStartTime);
  ASave.WriteString(LMover.FTeam);
  ASave.WriteBool(LMover.FEnabled);
  ASave.WriteInt(LMover.FMoveThread);
  LMover.FPhysicsObj.SaveTo(ASave);
  ASave.WriteInt(LMover.FAreaPortal);
  if LMover.FAreaPortal <> 0 then
  begin
    LPortals := LMover.GamePortals;
    if Assigned(LPortals) then
      ASave.WriteInt(LPortals.GetPortalState(LMover.FAreaPortal))
    else
      ASave.WriteInt(0);
  end;
  ASave.WriteBool(LMover.FBlocked);
end;

class procedure TD3MoverBinary.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LMover: TD3MoverBinary;
  LPortals: ID3GamePortals;
  LState: Integer;
  LObject: TObject;

  function ReadMover: TD3MoverBinary;
  begin
    LObject := ARestore.ReadObject;
    if Assigned(LObject) and not (LObject is TD3MoverBinary) then
      ARestore.Error(SSaveTeam);
    Result := TD3MoverBinary(LObject);
  end;

begin
  LMover := TD3MoverBinary(AInstance);
  LMover.FPos1 := ARestore.ReadVec3;
  LMover.FPos2 := ARestore.ReadVec3;
  LState := ARestore.ReadInt;
  if (LState < Ord(Low(TD3MoverState))) or (LState > Ord(High(TD3MoverState))) then
    ARestore.Error(AnsiString(Format(SSaveState, [LState])));
  LMover.FMoverState := TD3MoverState(LState);
  LMover.FMoveMaster := ReadMover;
  LMover.FActivateChain := ReadMover;
  LMover.FWait := ARestore.ReadFloat;
  LMover.FDuration := ARestore.ReadInt;
  LMover.FAccelTime := ARestore.ReadInt;
  LMover.FDecelTime := ARestore.ReadInt;
  LMover.FActivatedBy := TD3EntityPtr.FromValue(ARestore.ReadInt);
  LMover.FStateStartTime := ARestore.ReadInt;
  LMover.FTeam := ARestore.ReadString;
  LMover.FEnabled := ARestore.ReadBool;
  LMover.FMoveThread := ARestore.ReadInt;
  LMover.FPhysicsObj.RestoreFrom(ARestore);
  // the portal is the one the spawn found on the same map
  if ARestore.ReadInt <> LMover.FAreaPortal then
    ARestore.Error(SSavePortal);
  if LMover.FAreaPortal <> 0 then
  begin
    LState := ARestore.ReadInt;
    LPortals := LMover.GamePortals;
    if Assigned(LPortals) then
      LPortals.SetPortalState(LMover.FAreaPortal, LState);
  end;
  LMover.FBlocked := ARestore.ReadBool;
end;

end.
