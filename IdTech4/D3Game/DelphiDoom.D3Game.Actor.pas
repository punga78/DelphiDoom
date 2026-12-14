{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idActor, the spawn state only             }
{                                                                              }
{  Port of Doom 3 (id Software): game\Actor.h, Actor.cpp (idActor: Spawn,      }
{  FinishSetup, SetupBody, Hide, Show). The head, the attachments, the joints  }
{  copied to the head, the articulated figure, the IK, the vision, the pain,   }
{  the animation states and the script thread are not ported.                  }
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
unit DelphiDoom.D3Game.Actor;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.AFEntity.Gibbable;

type
  /// <summary>
  ///   idActor: an animated creature. It has the state that <c>Spawn</c> reads from its arguments, hides and shows
  ///   what is bound to it and gets the data of its script object. The script of the object does not run: its
  ///   constructor is for the state machine, which is not ported.
  /// </summary>
  TD3Actor = class(TD3AFEntityGibbable)
  strict private
    FRank: Integer;
    FTeam: Integer;
    FModelOffset: TIdVec3;
    FViewAxis: TIdMat3;
    FUseCombatBounds: Boolean;
    FFovDot: Single;
    FPainDelay: Integer;
    FPainThreshold: Integer;
    FFinalBoss: Boolean;
    procedure SpawnActor;
    procedure ReadSpawnState;
    procedure CheckSoundJoint;
    procedure WarnNotSpawned;
    procedure FinishSetup;
    procedure ShowBound(const AShow: Boolean);
  protected
    /// <summary>idActor::team; idAI reads it again with another default</summary>
    procedure SetTeam(const ATeam: Integer);
    /// <summary>idActor::rank; idAI reads it again</summary>
    procedure SetRank(const ARank: Integer);
  public
    /// <summary>idActor::Spawn (the classes above it have run)</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>idActor::Hide: the entity and what is bound to it, the lights off</summary>
    procedure Hide; override;
    /// <summary>idActor::Show</summary>
    procedure Show; override;
    /// <summary>The <c>rank</c> key</summary>
    property Rank: Integer read FRank;
    /// <summary>The <c>team</c> key</summary>
    property Team: Integer read FTeam;
    /// <summary>The <c>offsetModel</c> key</summary>
    property ModelOffset: TIdVec3 read FModelOffset;
    /// <summary>idActor::viewAxis: the axis of the physics at the spawn</summary>
    property ViewAxis: TIdMat3 read FViewAxis;
    /// <summary>The <c>use_combat_bbox</c> key</summary>
    property UseCombatBounds: Boolean read FUseCombatBounds;
    /// <summary>idActor::fovDot: the cosine of half the <c>fov</c></summary>
    property FovDot: Single read FFovDot;
    /// <summary>The <c>pain_delay</c> key, in milliseconds</summary>
    property PainDelay: Integer read FPainDelay;
    /// <summary>The <c>pain_threshold</c> key</summary>
    property PainThreshold: Integer read FPainThreshold;
    /// <summary>The <c>finalBoss</c> key</summary>
    property FinalBoss: Boolean read FFinalBoss;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Models.Anim.Animator, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Light;

const
  SScriptObjectMissing = 'Script object ''%s'' not found on entity ''%s''.';
  SHeadNotSpawned = 'idActor: the heads (''def_head'') are not spawned';
  SAttachmentsNotSpawned = 'idActor: the attachments (''def_attach'') are not spawned';
  SCannotFindSoundJoint = 'idAnimated ''%s'': cannot find joint ''%s'' for sound playback';
  MILLISECONDS_PER_SECOND = 1000;
  DEGREES_TO_RADIANS = Pi / 180;

class procedure TD3Actor.SpawnClass(const AInstance: TD3Class);
begin
  TD3Actor(AInstance).SpawnActor;
end;

procedure TD3Actor.SpawnActor;
var
  LTime: Integer;
begin
  ReadSpawnState;
  WarnNotSpawned;
  CheckSoundJoint;
  FFinalBoss := SpawnArgs.GetBool('finalBoss');
  FinishSetup;
  // idActor::SetupBody: the poses of the spawn are cleared. The look ups of those poses (ik_pose, blink, def_head),
  // which draw a random number each, are not made
  LTime := 0;
  if Assigned(Game) then
    LTime := Game.GetTime;
  Animator.ClearAllAnims(LTime, 0);
  Animator.ClearAllJoints;
end;

procedure TD3Actor.ReadSpawnState;
var
  LFieldOfView: Single;
begin
  FRank := SpawnArgs.GetInt('rank', '0');
  FTeam := SpawnArgs.GetInt('team', '0');
  SpawnArgs.GetVector('offsetModel', '0 0 0', FModelOffset);
  FUseCombatBounds := SpawnArgs.GetBool('use_combat_bbox', '0');
  FViewAxis := GetPhysics.GetAxis;
  LFieldOfView := SpawnArgs.GetFloat('fov', '90');
  FFovDot := Cos(LFieldOfView * 0.5 * DEGREES_TO_RADIANS);
  FPainDelay := Trunc(SpawnArgs.GetFloat('pain_delay') * MILLISECONDS_PER_SECOND);
  FPainThreshold := SpawnArgs.GetInt('pain_threshold');
end;

procedure TD3Actor.WarnNotSpawned;
var
  LHead: AnsiString;
begin
  if not Assigned(Game) then
    Exit;
  // idActor::SetupHead and the attachments make entities and bind them to joints: none of the two is ported
  if SpawnArgs.GetString('def_head', '', LHead) and (Length(LHead) > 0) then
    Game.Warning(SHeadNotSpawned);
  if SpawnArgs.MatchPrefix('def_attach') >= 0 then
    Game.Warning(SAttachmentsNotSpawned);
end;

procedure TD3Actor.CheckSoundJoint;
var
  LJoint: AnsiString;
begin
  if SpawnArgs.GetString('sound_bone', '', LJoint) and (Length(LJoint) > 0) and
    (Animator.GetJointHandle(LJoint) < 0) and Assigned(Game) then
    Game.Warning(AnsiString(Format(SCannotFindSoundJoint, [string(GetName), string(LJoint)])));
end;

procedure TD3Actor.FinishSetup;
var
  LType: AnsiString;
  LObjects: ID3ScriptObjects;
begin
  if not (SpawnArgs.GetString('scriptobject', '', LType) and (Length(LType) > 0) and Assigned(Game)) then
    Exit;
  LObjects := Game.GetScriptObjects;
  // the data of the object only: the thread that would run its constructor belongs to the state machine
  if Assigned(LObjects) and not LObjects.SetType(EntityNumber, LType) then
    World.Error(AnsiString(Format(SScriptObjectMissing, [string(LType), string(GetName)])));
end;

procedure TD3Actor.SetTeam(const ATeam: Integer);
begin
  FTeam := ATeam;
end;

procedure TD3Actor.SetRank(const ARank: Integer);
begin
  FRank := ARank;
end;

procedure TD3Actor.ShowBound(const AShow: Boolean);
var
  LEntity, LNext: TD3Entity;
begin
  LEntity := GetNextTeamEntity;
  while Assigned(LEntity) do
  begin
    LNext := LEntity.GetNextTeamEntity;
    if LEntity.GetBindMaster = Self then
    begin
      if AShow then
        LEntity.Show
      else
        LEntity.Hide;
      if LEntity is TD3Light then
        if AShow then
          TD3Light(LEntity).SwitchOn
        else
          TD3Light(LEntity).SwitchOff;
    end;
    LEntity := LNext;
  end;
end;

procedure TD3Actor.Hide;
begin
  inherited Hide;
  ShowBound(False);
end;

procedure TD3Actor.Show;
begin
  inherited Show;
  ShowBound(True);
end;

end.
