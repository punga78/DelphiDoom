{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idAI: spawn, activation and its scripts }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.h, AI.cpp, AI_events.cpp (idAI:    }
{  Spawn, Think, SetChatSound, Hide, Show, Activate, UpdateAIScript, Turn,    }
{  GetTalkState, the script variables). No perception, no AAS navigation, no  }
{  movement, no combat and no cinematics.                                     }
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
unit DelphiDoom.D3Game.AI;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Actor, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Animation.Intf, DelphiDoom.D3Game.AI.Turn;

type
  /// <summary>talkState_t, with the values the scripts give to <c>setTalkState</c></summary>
  TD3TalkState = (Never, Dead, Ok, Busy);

  /// <summary>
  ///   idAI: a monster or a character as a spawned, animated entity. It is hidden or visible and solid as the original
  ///   at the spawn. When visible or hidden it runs the script of its object (a hidden one without the animation
  ///   states), and a visible one turns toward its ideal yaw. Its senses, movement and combat are not ported.
  /// </summary>
  TD3AI = class(TD3Actor)
  strict private
    FNumCinematics: Integer;
    FActivated: Boolean;
    FChatTime: Integer;
    FAllowMovement: Boolean;
    FAllowJointMod: Boolean;
    FTurning: TD3AITurn;
    FTalkState: TD3TalkState;
    procedure SpawnAI;
    procedure ReadTurnAndTalk;
    procedure Turn;
    procedure SetTurnWeights(const AFraction: Single);
    procedure SetBodyContents;
    procedure SetChatSound;
    procedure StartAmbientSound;
    procedure EventActivate;
    procedure SetFlag(const AName: AnsiString; const AValue: Boolean);
    function GetFlag(const AName: AnsiString): Boolean;
    procedure UpdateAIScript;
    procedure ClearFrameFlags;
  public
    /// <summary>An AI facing yaw 0 that nobody can talk to until it is spawned</summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
      const AAnimation: ID3Animation);
    /// <summary>Frees the turning state</summary>
    destructor Destroy; override;
    /// <summary>idAI::Spawn (the classes above it have run)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The <c>EVENT</c> line of <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
    /// <summary>idAI::Think without the movement: the scripts, physics, the blink, animation, presentation</summary>
    procedure Think; override;
    /// <summary>idAI::Hide: not solid, no damage, silent</summary>
    procedure Hide; override;
    /// <summary>idAI::Show</summary>
    procedure Show; override;
    /// <summary>idAI::Event_CanBecomeSolid: nothing that takes damage stands where the body would be</summary>
    function CanBecomeSolid: Boolean;
    /// <summary>idAI::Event_BecomeSolid</summary>
    procedure BecomeSolid;
    /// <summary>idAI::StopMove( MOVE_STATUS_DONE ): the movement flags of the script object</summary>
    procedure StopMove;
    /// <summary>idAI::TurnToward( pos ): the ideal yaw toward a point of the world</summary>
    procedure TurnTowardPoint(const APoint: TIdVec3);
    /// <summary>idAI::Event_AnimTurn: an angle of 0 ends the animated turn and restores the blend weights</summary>
    procedure AnimTurn(const AAngles: Single);
    /// <summary>idAI::GetTalkState</summary>
    function GetTalkState: TD3TalkState;
    /// <summary>idAI::Event_SetTalkState; a value out of the range is an error of the game</summary>
    procedure SetTalkState(const AState: Integer);
    /// <summary>The current and ideal yaw and the turn rate</summary>
    property Turning: TD3AITurn read FTurning;
    /// <summary>idAI::allowMove</summary>
    property AllowMovement: Boolean read FAllowMovement write FAllowMovement;
    /// <summary>idAI::allowJointMod</summary>
    property AllowJointMod: Boolean read FAllowJointMod write FAllowJointMod;
    /// <summary>The <c>num_cinematics</c> key: the cinematics themselves are not played</summary>
    property NumCinematics: Integer read FNumCinematics;
    /// <summary>idAI::AI_ACTIVATED</summary>
    property Activated: Boolean read FActivated;
    /// <summary>idAI::chat_time: when the next idle sound would be, 0 if the AI has none</summary>
    property ChatTime: Integer read FChatTime;
  end;

implementation

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Models.Anim.Types, DelphiDoom.Models.Anim.Blend.Types,
  DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.ClipConvert, DelphiDoom.Collision.Types,
  DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.ActorScripts.Intf;

const
  SCinematicsNotPorted = 'idAI: the cinematics (''num_cinematics'') are not ported';
  SNoHealth = 'entity ''%s'' doesn''t have health set';
  SAmbientKey = 'snd_ambient';
  SActivated = 'AI_ACTIVATED';
  SDead = 'AI_DEAD';
  SPain = 'AI_PAIN';
  SSpecialDamage = 'AI_SPECIAL_DAMAGE';
  SPushed = 'AI_PUSHED';
  SMoveDone = 'AI_MOVE_DONE';
  SForward = 'AI_FORWARD';
  SDestinationUnreachable = 'AI_DEST_UNREACHABLE';
  SObstacleInPath = 'AI_OBSTACLE_IN_PATH';
  SBlocked = 'AI_BLOCKED';
  SInvalidTalkState = 'Invalid talk state (%d)';
  MASK_MONSTERSOLID = CONTENTS_SOLID or CONTENTS_MONSTERCLIP or CONTENTS_BODY;
  MILLISECONDS_PER_SECOND = 1000;

class procedure TD3AI.SpawnClass(const AInstance: TD3Class);
begin
  TD3AI(AInstance).SpawnAI;
end;

class procedure TD3AI.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AI(ATarget).EventActivate;
    end);
end;

constructor TD3AI.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
  const AAnimation: ID3Animation);
begin
  inherited Create(AWorld, AEventCanceller, AAnimation);
  FTurning := TD3AITurn.Create;
end;

destructor TD3AI.Destroy;
begin
  // the inherited destructors run the destroy script, which may still ask for the yaw
  inherited Destroy;
  FreeAndNil(FTurning);
end;

procedure TD3AI.ReadTurnAndTalk;
var
  LName: AnsiString;
begin
  FTurning.Reset(ViewAxis.Rows[0].ToYaw, SpawnArgs.GetFloat('turn_rate', '360'));
  // the key alone counts, also when it is empty
  if not SpawnArgs.GetString('npc_name', '', LName) then
    FTalkState := TD3TalkState.Never
  else if SpawnArgs.GetBool('talks') then
    FTalkState := TD3TalkState.Ok
  else
    FTalkState := TD3TalkState.Busy;
end;

procedure TD3AI.Turn;
var
  LFlags: TAnimFlags;
  LRotation: TIdMat3;
begin
  if FTurning.Rate = 0 then
    Exit;
  // the animator may have marked the animation as one that does not turn
  if (not Anims.Legs.Disabled) and (not Anims.Legs.AnimDone(0)) then
    LFlags := Anims.Legs.GetAnimFlags
  else
    LFlags := Anims.Torso.GetAnimFlags;
  if LFlags.AiNoTurn then
    Exit;
  if (FTurning.AnimAngles <> 0) and LFlags.AnimTurn and Assigned(Game) then
  begin
    // set the blend between no turn and full turn
    SetTurnWeights(FTurning.AnimFraction);
    // the total rotation from the start of the animation
    Animator.GetDeltaRotation(0, Game.GetTime, LRotation);
    FTurning.FollowAnim(LRotation.Rows[0].ToYaw);
  end
  else
    FTurning.Advance(D3_USERCMD_MSEC);
  SetViewYaw(FTurning.CurrentYaw);
end;

procedure TD3AI.SetTurnWeights(const AFraction: Single);
begin
  Animator.CurrentAnim(ANIMCHANNEL_LEGS).SetSyncedAnimWeight(0, 1 - AFraction);
  Animator.CurrentAnim(ANIMCHANNEL_LEGS).SetSyncedAnimWeight(1, AFraction);
  Animator.CurrentAnim(ANIMCHANNEL_TORSO).SetSyncedAnimWeight(0, 1 - AFraction);
  Animator.CurrentAnim(ANIMCHANNEL_TORSO).SetSyncedAnimWeight(1, AFraction);
end;

procedure TD3AI.TurnTowardPoint(const APoint: TIdVec3);
begin
  FTurning.TurnTowardDirection(APoint - GetPhysics.GetOrigin);
end;

procedure TD3AI.AnimTurn(const AAngles: Single);
begin
  FTurning.BeginAnimTurn(AAngles);
  if AAngles = 0 then
    SetTurnWeights(0);
end;

function TD3AI.GetTalkState: TD3TalkState;
begin
  if (FTalkState <> TD3TalkState.Never) and GetFlag(SDead) then
    Exit(TD3TalkState.Dead);
  if IsHidden then
    Exit(TD3TalkState.Never);
  Result := FTalkState;
end;

procedure TD3AI.SetTalkState(const AState: Integer);
begin
  if (AState < Ord(Low(TD3TalkState))) or (AState > Ord(High(TD3TalkState))) then
    ScriptError(AnsiString(Format(SInvalidTalkState, [AState])))
  else
    FTalkState := TD3TalkState(AState);
end;

procedure TD3AI.SpawnAI;
var
  LOrigin: TIdVec3;
begin
  SetTeam(SpawnArgs.GetInt('team', '1'));
  SetRank(SpawnArgs.GetInt('rank', '0'));
  FNumCinematics := SpawnArgs.GetInt('num_cinematics', '0');
  TakeDamage := not SpawnArgs.GetBool('noDamage');
  Animator.SetRemoveOriginOffset(True);
  FAllowMovement := True;
  FAllowJointMod := True;
  ReadTurnAndTalk;

  SetBodyContents;
  // move up to make sure the monster is at least an epsilon above the floor
  LOrigin := GetPhysics.GetOrigin;
  LOrigin.Z := LOrigin.Z + CM_CLIP_EPSILON;
  SetOrigin(LOrigin);

  if (FNumCinematics <> 0) or SpawnArgs.GetBool('hide') or SpawnArgs.GetBool('teleport') or
    SpawnArgs.GetBool('trigger_anim') then
  begin
    TakeDamage := False;
    GetPhysics.SetContents(0);
    GetPhysics.UnlinkClip;
    Hide;
  end
  else
    StartAmbientSound;

  if Health <= 0 then
  begin
    if Assigned(Game) then
      Game.Warning(AnsiString(Format(SNoHealth, [string(GetName)])));
    ChangeHealth(1);
  end;

  SetChatSound;
  BecomeActive(D3_TH_THINK);
end;

procedure TD3AI.SetBodyContents;
begin
  if SpawnArgs.GetBool('big_monster') then
    GetPhysics.SetContents(0)
  else if UseCombatBounds then
    GetPhysics.SetContents(CONTENTS_BODY or CONTENTS_SOLID)
  else
    GetPhysics.SetContents(CONTENTS_BODY);
end;

procedure TD3AI.SetChatSound;
var
  LSound: AnsiString;
  LMinimum, LMaximum: Integer;
begin
  // idAI::SetChatSound with no enemy: only the time of the next sound, which draws a number of the game
  FChatTime := 0;
  if IsHidden or SpawnArgs.GetBool('no_idle_chatter') or not Assigned(Game) then
    Exit;
  if not (SpawnArgs.GetString('snd_chatter', '', LSound) and (Length(LSound) > 0)) then
    Exit;
  LMinimum := Trunc(SpawnArgs.GetFloat('chatter_min', '5') * MILLISECONDS_PER_SECOND);
  LMaximum := Trunc(SpawnArgs.GetFloat('chatter_max', '10') * MILLISECONDS_PER_SECOND);
  FChatTime := Trunc(Game.GetTime + LMinimum + Game.RandomFloat * (LMaximum - LMinimum));
end;

procedure TD3AI.StartAmbientSound;
var
  LLength: Integer;
begin
  StartSound(SAmbientKey, D3_SND_CHANNEL_AMBIENT, 0, LLength);
end;

procedure TD3AI.EventActivate;
begin
  // ignore it when it is dead
  if GetFlag(SDead) then
    Exit;
  // idAI::Activate: a cinematic AI plays its next animation and activates its targets at the end of the last one;
  // without the length of the animations that chain would run far earlier than in the original
  if FNumCinematics <> 0 then
  begin
    if Assigned(Game) then
      Game.Warning(SCinematicsNotPorted);
    Exit;
  end;
  FActivated := True;
  SetFlag(SActivated, True);
  // in a cinematic the script runs now, so that nothing starts a frame late
  if Cinematic then
  begin
    UpdateAIScript;
    Animator.ForceUpdate;
    UpdateAnimation;
    UpdateVisuals;
    Present;
  end;
end;

procedure TD3AI.SetFlag(const AName: AnsiString; const AValue: Boolean);
var
  LScripts: ID3ActorScripts;
begin
  // a variable of the script object (idScriptBool): without it there is nothing to write
  if not Assigned(Game) then
    Exit;
  LScripts := Game.GetActorScripts;
  if Assigned(LScripts) then
    LScripts.SetBoolean(EntityNumber, AName, AValue);
end;

function TD3AI.GetFlag(const AName: AnsiString): Boolean;
var
  LScripts: ID3ActorScripts;
begin
  LScripts := nil;
  if Assigned(Game) then
    LScripts := Game.GetActorScripts;
  Result := Assigned(LScripts) and LScripts.GetBoolean(EntityNumber, AName);
end;

procedure TD3AI.UpdateAIScript;
begin
  UpdateScript;
  if not IsHidden then
    UpdateAnimState;
end;

procedure TD3AI.ClearFrameFlags;
var
  LScripts: ID3ActorScripts;
begin
  // so that the next run of the script sees what happens from now on
  if not Assigned(Game) then
    Exit;
  LScripts := Game.GetActorScripts;
  if not Assigned(LScripts) then
    Exit;
  LScripts.SetBoolean(EntityNumber, SPain, False);
  LScripts.SetFloat(EntityNumber, SSpecialDamage, 0);
  LScripts.SetBoolean(EntityNumber, SPushed, False);
end;

procedure TD3AI.Think;
begin
  if (ThinkFlags and D3_TH_THINK) <> 0 then
  begin
    // the cinematics are not played; a hidden AI only runs its script
    if FNumCinematics <> 0 then
      RunPhysics
    else if IsHidden then
      UpdateAIScript
    else
    begin
      UpdateAIScript;
      // the movement of the original is here, and it turns first
      if not GetFlag(SDead) then
        Turn;
      RunPhysics;
      CheckBlink;
    end;
    ClearFrameFlags;
  end
  else if (ThinkFlags and D3_TH_PHYSICS) <> 0 then
    RunPhysics;
  UpdateAnimation;
  Present;
end;

procedure TD3AI.Hide;
begin
  inherited Hide;
  TakeDamage := False;
  GetPhysics.SetContents(0);
  GetPhysics.UnlinkClip;
  StopSound(D3_SND_CHANNEL_AMBIENT);
  SetChatSound;
end;

function TD3AI.CanBecomeSolid: Boolean;
var
  LClip: TD3Clip;
  LBounds: TGeoBounds;
  LModels: TList<TD3ClipModel>;
  LModel: TD3ClipModel;
  LHit: TD3Entity;
begin
  Result := True;
  if not (Assigned(Game) and Assigned(Game.GetClip)) then
    Exit;
  LClip := Game.GetClip;
  LBounds.Mins := TD3ClipConvert.ToGeo(GetPhysics.GetAbsBoundsMin);
  LBounds.Maxs := TD3ClipConvert.ToGeo(GetPhysics.GetAbsBoundsMax);
  LModels := TList<TD3ClipModel>.Create;
  try
    LClip.ClipModelsTouchingBounds(LBounds, MASK_MONSTERSOLID, LModels, D3_MAX_GENTITIES);
    for LModel in LModels do
    begin
      LHit := TD3Entity(LModel.Entity);
      if (not Assigned(LHit)) or (LHit = Self) or (not LHit.TakeDamage) then
        Continue;
      if GetPhysics.ClipContents(LModel) <> 0 then
        Exit(False);
    end;
  finally
    LModels.Free;
  end;
end;

procedure TD3AI.BecomeSolid;
begin
  GetPhysics.EnableClip;
  SetBodyContents;
end;

procedure TD3AI.StopMove;
begin
  SetFlag(SMoveDone, True);
  SetFlag(SForward, False);
  SetFlag(SDestinationUnreachable, False);
  SetFlag(SObstacleInPath, False);
  SetFlag(SBlocked, False);
end;

procedure TD3AI.Show;
begin
  inherited Show;
  SetBodyContents;
  GetPhysics.LinkClip;
  TakeDamage := not SpawnArgs.GetBool('noDamage');
  SetChatSound;
  StartAmbientSound;
end;

end.
