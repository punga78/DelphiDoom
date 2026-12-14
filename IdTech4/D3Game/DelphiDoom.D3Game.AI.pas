{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idAI, spawn state and activation only     }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.h, AI.cpp, AI_events.cpp (idAI:    }
{  Spawn, Think, SetChatSound, Hide, Show, Activate). No perception, no AAS    }
{  navigation, no movement, no combat, no script and no cinematics.            }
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
  ///   at the spawn and remembers that it was activated. Its mind (script, senses, movement, combat) is not ported.
  /// </summary>
  TD3AI = class(TD3Actor)
  strict private
    FNumCinematics: Integer;
    FActivated: Boolean;
    FChatTime: Integer;
    procedure SpawnAI;
    procedure SetBodyContents;
    procedure SetChatSound;
    procedure StartAmbientSound;
    procedure EventActivate;
  public
    /// <summary>idAI::Spawn (the classes above it have run)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The <c>EVENT</c> line of <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
    /// <summary>idAI::Think without the script and the movement: physics, animation, presentation</summary>
    procedure Think; override;
    /// <summary>idAI::Hide: not solid, no damage, silent</summary>
    procedure Hide; override;
    /// <summary>idAI::Show</summary>
    procedure Show; override;
    /// <summary>The <c>num_cinematics</c> key: the cinematics themselves are not played</summary>
    property NumCinematics: Integer read FNumCinematics;
    /// <summary>idAI::AI_ACTIVATED</summary>
    property Activated: Boolean read FActivated;
    /// <summary>idAI::chat_time: when the next idle sound would be, 0 if the AI has none</summary>
    property ChatTime: Integer read FChatTime;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Collision.Types, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types,
  DelphiDoom.D3Game.Entity;

const
  SCinematicsNotPorted = 'idAI: the cinematics (''num_cinematics'') are not ported';
  SNoHealth = 'entity ''%s'' doesn''t have health set';
  SAmbientKey = 'snd_ambient';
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
  // idAI::Activate: a cinematic AI plays its next animation and activates its targets at the end of the last one;
  // without the length of the animations that chain would run far earlier than in the original
  if FNumCinematics <> 0 then
  begin
    if Assigned(Game) then
      Game.Warning(SCinematicsNotPorted);
    Exit;
  end;
  FActivated := True;
end;

procedure TD3AI.Think;
begin
  if (ThinkFlags and D3_TH_THINK) <> 0 then
  begin
    // the script and the movement of the original are here: a hidden AI that is in no cinematic only runs the script
    if (FNumCinematics <> 0) or not IsHidden then
      RunPhysics;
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
