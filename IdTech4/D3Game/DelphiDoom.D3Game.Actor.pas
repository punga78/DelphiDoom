{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idActor, the spawn state only             }
{                                                                              }
{  Port of Doom 3 (id Software): game\Actor.h, Actor.cpp (idActor: Spawn,      }
{  FinishSetup, SetupBody, SetupHead, Attach, Hide, Show, the destructor). The }
{  joints copied to the head, the articulated figure, the IK, the vision, the  }
{  pain, the animation states and the script thread are not ported.            }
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
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.AFEntity.Gibbable, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.AFAttachment;

type
  /// <summary>
  ///   idActor: an animated creature. It has the state that <c>Spawn</c> reads from its arguments, spawns its head
  ///   (<c>def_head</c>) and its attachments (<c>def_attach</c>) and binds them to its joints, hides and shows what is
  ///   bound to it and gets the data of its script object. The script of the object does not run: its constructor is
  ///   for the state machine, which is not ported.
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
    FHead: TD3EntityPtr;
    FAttachments: TArray<TD3EntityPtr>;
    procedure SpawnActor;
    procedure ReadSpawnState;
    procedure CheckSoundJoint;
    procedure SpawnAttachments;
    procedure SpawnAttachment(const AClassName: AnsiString);
    procedure Attach(const AEntity: TD3Entity);
    procedure SetupHead;
    procedure SetupHeadAnimations;
    function CurrentTime: Integer;
    procedure Warn(const AText: string);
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
    /// <summary>idActor::~idActor: the head and the attachments are removed, also the ones that are not bound</summary>
    destructor Destroy; override;
    /// <summary>The head of <c>def_head</c>; nil if there is none or it is gone</summary>
    function GetHead: TD3AFAttachment;
    /// <summary>The number of entities attached by <c>def_attach</c></summary>
    function NumAttachments: Integer;
    /// <summary>The attached entity of that place; nil if it is gone</summary>
    function GetAttachment(const AIndex: Integer): TD3Entity;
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
  System.SysUtils, DelphiDoom.MathCore.Float.Conversions, DelphiDoom.Scanner.IdDict, DelphiDoom.Models.Anim.Animator,
  DelphiDoom.Models.Anim.Types, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.AnimatedEntity,
  DelphiDoom.D3Game.Light;

const
  SScriptObjectMissing = 'Script object ''%s'' not found on entity ''%s''.';
  SCannotSpawnAttachment = 'Couldn''t spawn ''%s'' to attach to entity ''%s''';
  SAttachJointNotFound = 'Joint ''%s'' not found for attaching ''%s'' on ''%s''';
  SHeadJointNotFound = 'Joint ''%s'' not found for ''head_joint'' on ''%s''';
  SCannotSpawnHead = 'idActor: the head class is not declared, no head on ''%s''';
  SCannotFindSoundJoint = 'idAnimated ''%s'': cannot find joint ''%s'' for sound playback';
  SHeadClassName = 'idAFAttachment';
  SHeadSuffix = '_head';
  SAttachPrefix = 'def_attach';
  SSoundPrefix = 'snd_';
  SPoseAnim = 'ik_pose';
  SBlinkAnim = 'blink';
  SHeadAnim = 'def_head';
  MILLISECONDS_PER_SECOND = 1000;
  DEGREES_TO_RADIANS = Pi / 180;

class procedure TD3Actor.SpawnClass(const AInstance: TD3Class);
begin
  TD3Actor(AInstance).SpawnActor;
end;

procedure TD3Actor.SpawnActor;
begin
  ReadSpawnState;
  // the parts bind to the joints in the pose of the IK
  Animator.ClearAllAnims(CurrentTime, 0);
  Animator.SetFrame(ANIMCHANNEL_ALL, FindAnim(SPoseAnim), 0, 0, 0);
  SpawnAttachments;
  SetupHead;
  // clear the bind anim
  Animator.ClearAllAnims(CurrentTime, 0);
  SetupHeadAnimations;
  CheckSoundJoint;
  FFinalBoss := SpawnArgs.GetBool('finalBoss');
  FinishSetup;
  // idActor::SetupBody: the poses of the spawn are cleared
  Animator.ClearAllAnims(CurrentTime, 0);
  Animator.ClearAllJoints;
end;

function TD3Actor.CurrentTime: Integer;
begin
  if Assigned(Game) then
    Result := Game.GetTime
  else
    Result := 0;
end;

procedure TD3Actor.Warn(const AText: string);
begin
  if Assigned(Game) then
    Game.Warning(AnsiString(AText));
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

procedure TD3Actor.SpawnAttachments;
var
  LIndex: Integer;
  LClassNames: TArray<AnsiString>;
  LClassName: AnsiString;
  LPair: TIdKeyValue;
begin
  if not Assigned(Game) then
    Exit;
  LClassNames := nil;
  LIndex := SpawnArgs.MatchPrefix(SAttachPrefix);
  while LIndex >= 0 do
  begin
    if SpawnArgs.TryGetKeyVal(LIndex, LPair) then
      LClassNames := LClassNames + [LPair.Value];
    LIndex := SpawnArgs.MatchPrefix(SAttachPrefix, LIndex);
  end;
  for LClassName in LClassNames do
    SpawnAttachment(LClassName);
end;

procedure TD3Actor.SpawnAttachment(const AClassName: AnsiString);
var
  LArgs: TIdDict;
  LEntity: TD3Entity;
begin
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue('classname', AClassName);
    // make items non-touchable so the player can't take them out of the character's hands
    LArgs.SetValue('no_touch', '1');
    // don't let them drop to the floor
    LArgs.SetValue('dropToFloor', '0');
    // an error in the original; a warning here: the class of the attachment may be one that is not ported
    if Game.SpawnEntityDef(LArgs, LEntity) and Assigned(LEntity) then
      Attach(LEntity)
    else
      Warn(Format(SCannotSpawnAttachment, [string(AClassName), string(GetName)]));
  finally
    LArgs.Free;
  end;
end;

procedure TD3Actor.Attach(const AEntity: TD3Entity);
var
  LJointName: AnsiString;
  LJoint: Integer;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
begin
  LJointName := AEntity.SpawnArgs.GetString('joint');
  LJoint := Animator.GetJointHandle(LJointName);
  LOrigin.Zero;
  LAxis := TIdMat3.Identity;
  if not GetJointWorldTransform(LJoint, LOrigin, LAxis) then
  begin
    // an error in the original; here the entity is left out: the model of the actor may not have been loaded
    Warn(Format(SAttachJointNotFound, [string(LJointName), string(AEntity.GetClassname), string(GetName)]));
    AEntity.PostEventMS(Game.GetEvents.Remove, 0);
    Exit;
  end;
  FAttachments := FAttachments + [TD3EntityPtr.Make(Game, AEntity)];
  AEntity.SetOrigin(LOrigin + AEntity.SpawnArgs.GetVector('origin') * RenderAxis);
  AEntity.SetAxis(TIdRotationConversions.AnglesToMat(AEntity.SpawnArgs.GetAngles('angles')) * LAxis);
  // the entity takes the cinematic flag of the actor as it binds
  AEntity.BindToJoint(Self, LJoint, True);
end;

procedure TD3Actor.SetupHead;
var
  LModel, LJointName: AnsiString;
  LJoint, LIndex: Integer;
  LArgs: TIdDict;
  LHead: TD3Entity;
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
  LPair: TIdKeyValue;
begin
  LModel := SpawnArgs.GetString('def_head', '');
  if (Length(LModel) = 0) or not Assigned(Game) then
    Exit;
  LJointName := SpawnArgs.GetString('head_joint');
  LJoint := Animator.GetJointHandle(LJointName);
  if LJoint = D3_INVALID_JOINT then
  begin
    // an error in the original: the model of the actor may not have been loaded
    Warn(Format(SHeadJointNotFound, [string(LJointName), string(GetName)]));
    Exit;
  end;
  // copy any sounds in case we have frame commands on the head
  LArgs := TIdDict.Create;
  try
    LIndex := SpawnArgs.MatchPrefix(SSoundPrefix);
    while LIndex >= 0 do
    begin
      if SpawnArgs.TryGetKeyVal(LIndex, LPair) then
        LArgs.SetValue(LPair.Key, LPair.Value);
      LIndex := SpawnArgs.MatchPrefix(SSoundPrefix, LIndex);
    end;
    LHead := Game.SpawnEntityClass(SHeadClassName, LArgs);
  finally
    LArgs.Free;
  end;
  if not (LHead is TD3AFAttachment) then
  begin
    Warn(Format(SCannotSpawnHead, [string(GetName)]));
    Exit;
  end;
  LHead.SetName(GetName + SHeadSuffix);
  // the damage groups are not ported: the damage of the head goes to its joint
  TD3AFAttachment(LHead).SetBody(Self, LModel, LJoint);
  FHead := TD3EntityPtr.Make(Game, LHead);

  LOrigin.Zero;
  LAxis := TIdMat3.Identity;
  Animator.GetJointTransform(LJoint, CurrentTime, LOrigin, LAxis);
  LHead.SetOrigin(RenderOrigin + (LOrigin + FModelOffset) * RenderAxis);
  LHead.SetAxis(RenderAxis);
  LHead.BindToJoint(Self, LJoint, True);
end;

procedure TD3Actor.SetupHeadAnimations;
var
  LHead: TD3AFAttachment;
  LTarget: TD3AnimatedEntity;
  LAnim: Integer;
begin
  LHead := GetHead;
  if Assigned(LHead) then
    LTarget := LHead
  else
    LTarget := Self;
  // the blinking is not ported: the look up draws a number of the game as the original does
  LTarget.FindAnim(SBlinkAnim);
  LAnim := LTarget.FindAnim(SHeadAnim);
  if LAnim = 0 then
    Exit;
  if Assigned(LHead) then
    LHead.Animator.CycleAnim(ANIMCHANNEL_ALL, LAnim, CurrentTime, 0)
  else
    Animator.CycleAnim(ANIMCHANNEL_HEAD, LAnim, CurrentTime, 0);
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

destructor TD3Actor.Destroy;
var
  LHead: TD3AFAttachment;
  LEntity: TD3Entity;
  LIndex: Integer;
begin
  if Assigned(Game) and Assigned(Game.GetEvents) then
  begin
    LHead := GetHead;
    if Assigned(LHead) then
    begin
      LHead.ClearBody;
      LHead.PostEventMS(Game.GetEvents.Remove, 0);
    end;
    // remove any attached entities
    for LIndex := 0 to High(FAttachments) do
    begin
      LEntity := FAttachments[LIndex].GetEntity(Game);
      if Assigned(LEntity) then
        LEntity.PostEventMS(Game.GetEvents.Remove, 0);
    end;
  end;
  inherited Destroy;
end;

function TD3Actor.GetHead: TD3AFAttachment;
begin
  Result := nil;
  if Assigned(Game) then
    Result := TD3AFAttachment(FHead.GetEntity(Game));
end;

function TD3Actor.NumAttachments: Integer;
begin
  Result := Length(FAttachments);
end;

function TD3Actor.GetAttachment(const AIndex: Integer): TD3Entity;
begin
  Result := nil;
  if Assigned(Game) and (AIndex >= 0) and (AIndex < Length(FAttachments)) then
    Result := FAttachments[AIndex].GetEntity(Game);
end;

procedure TD3Actor.Hide;
var
  LHead: TD3AFAttachment;
begin
  inherited Hide;
  // the head also when a script has unbound it
  LHead := GetHead;
  if Assigned(LHead) then
    LHead.Hide;
  ShowBound(False);
end;

procedure TD3Actor.Show;
var
  LHead: TD3AFAttachment;
begin
  inherited Show;
  LHead := GetHead;
  if Assigned(LHead) then
    LHead.Show;
  ShowBound(True);
end;

end.
