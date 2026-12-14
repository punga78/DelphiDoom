{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idAI: spawn, activation and its scripts }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.h, AI.cpp, AI_events.cpp (idAI:    }
{  Spawn, Think, SetChatSound, Hide, Show, Activate, UpdateAIScript, the      }
{  script variables). No perception, no AAS navigation, no movement, no       }
{  combat and no cinematics.                                                  }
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
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Actor, DelphiDoom.D3Game.EntityEvents;

type
  /// <summary>
  ///   idAI: a monster or a character as a spawned, animated entity. It is hidden or visible and solid as the original
  ///   at the spawn. When visible or hidden it runs the script of its object (a hidden one without the animation
  ///   states). Its senses, movement and combat are not ported.
  /// </summary>
  TD3AI = class(TD3Actor)
  strict private
    FNumCinematics: Integer;
    FActivated: Boolean;
    FChatTime: Integer;
    FAllowMovement: Boolean;
    FAllowJointMod: Boolean;
    procedure SpawnAI;
    procedure SetBodyContents;
    procedure SetChatSound;
    procedure StartAmbientSound;
    procedure EventActivate;
    procedure SetFlag(const AName: AnsiString; const AValue: Boolean);
    function GetFlag(const AName: AnsiString): Boolean;
    procedure UpdateAIScript;
    procedure ClearFrameFlags;
  public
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
  System.SysUtils, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Vec3,
  DelphiDoom.Geometry.Bounds,
  DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.ClipConvert, DelphiDoom.Collision.Types,
  DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.ActorScripts.Intf,
  DelphiDoom.D3Game.Entity;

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
      // the movement of the original is here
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
