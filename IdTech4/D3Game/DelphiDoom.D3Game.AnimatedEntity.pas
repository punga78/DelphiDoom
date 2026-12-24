{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idAnimatedEntity                          }
{                                                                              }
{  Port of Doom 3 (id Software): game\Entity.h, Entity.cpp (idAnimatedEntity:  }
{  Think, UpdateAnimation, SetModel, GetJointWorldTransform, the joint events) }
{  and the parts of idEntity::UpdateVisuals and Present that decide who thinks.}
{  AddDamageEffect, Save and Restore. The render model is not ported.          }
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
unit DelphiDoom.D3Game.AnimatedEntity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventRegistry, DelphiDoom.Models.Anim.Types,
  DelphiDoom.Models.Anim.Intf, DelphiDoom.Models.Anim.Blend.Types, DelphiDoom.Models.Anim.Animator,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.Animation.Intf, DelphiDoom.D3Game.DamageEffect.Intf, DelphiDoom.Collision.Types,
  DelphiDoom.D3Game.CombatModel, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idAnimatedEntity: an entity with an animator. Its model is a <c>model</c> declaration (md5mesh and anims); any
  ///   other model leaves the animator empty. There is no renderer: the joints are computed only when asked for.
  /// </summary>
  TD3AnimatedEntity = class(TD3Entity)
  strict private
    FAnimation: ID3Animation;
    FAnimator: TAnimator;
    FSink: IAnimatorEntity;
    FModelBounds: TGeoBounds;
    FCombatModel: TD3CombatModel;
    procedure CreateAnimator;
    function GameTime: Integer;
    function ReturnedJoint(const AJoint: Integer; out AOffset: TIdVec3; out AAxis: TIdMat3): Boolean;
    procedure EventSetJointPos(const AJoint, ATransform: Integer; const APos: TIdVec3);
    procedure EventSetJointAngle(const AJoint, ATransform: Integer; const AAngles: TIdVec3);
  protected
    /// <summary>The services the animator and the subclasses use</summary>
    property Animation: ID3Animation read FAnimation;
    /// <summary>idAnimatedEntity::Present: what thinks only to be presented leaves the active list</summary>
    procedure Present;
    /// <summary>idEntity::UpdateVisuals: the transform of the physics, to be presented</summary>
    procedure UpdateVisuals;
    /// <summary>idAnimatedEntity::UpdateAnimation: the frame commands of the last frame and the new bounds</summary>
    procedure UpdateAnimation;
    /// <inheritdoc/>
    function BeginBindPose(const AAnimName: AnsiString): Boolean; override;
    /// <inheritdoc/>
    procedure EndBindPose; override;
    /// <summary>
    ///   The entity with its joints (<c>renderEntity.joints</c>: the animator at the time of the game; none without a
    ///   model) and the default surface type of idAnimatedEntity, metal
    /// </summary>
    function DamageEffectTarget: TD3DamageEffectTarget; override;
  public
    /// <summary>An animator with no model</summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
      const AAnimation: ID3Animation);
    /// <summary>The animator goes first, as the member of the original</summary>
    destructor Destroy; override;
    /// <summary>idAnimatedEntity::SetModel</summary>
    procedure SetModel(const AModelName: AnsiString); override;
    /// <summary>idAnimatedEntity::Think: physics, animation, presentation</summary>
    procedure Think; override;
    /// <summary>
    ///   idAnimatedEntity::AddDamageEffect: the effect follows the joint of the clip model that was hit (the network
    ///   message of the server is not ported)
    /// </summary>
    procedure AddDamageEffect(const ACollision: TCollisionTrace; const AVelocity: TIdVec3;
      const ADamageDefName: AnsiString); override;
    /// <inheritdoc/>
    function HasSkeleton: Boolean; override;
    /// <inheritdoc/>
    function GetJointHandle(const AName: AnsiString): Integer; override;
    /// <inheritdoc/>
    function GetJointTransform(const AJoint, ATime: Integer; var AOrigin: TIdVec3; var AAxis: TIdMat3): Boolean; override;
    /// <summary>
    ///   idAnimator::GetAnim: the number of an animation of that name, 0 if none. A variant is picked with a number of
    ///   the game (<c>gameLocal.random</c>).
    /// </summary>
    function FindAnim(const AName: AnsiString): Integer;
    /// <summary>idAnimatedEntity::GetJointWorldTransform; false (outputs untouched) for no such joint</summary>
    function GetJointWorldTransform(const AJoint: Integer; var AOrigin: TIdVec3; var AAxis: TIdMat3): Boolean;
    /// <summary>The <c>EVENT</c> lines of the joints</summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const ADefinitions: TDoomScriptEventRegistry); static;
    /// <summary>The animator of the entity</summary>
    property Animator: TAnimator read FAnimator;
    /// <summary>renderEntity.bounds of the model</summary>
    property ModelBounds: TGeoBounds read FModelBounds;
    /// <summary>
    ///   combatModel of idActor and idAFAttachment: made at the first call (nil in a game with no clip), freed with the
    ///   entity; whoever presents the entity links it (TD3CombatLinkRunner)
    /// </summary>
    function CombatModel: TD3CombatModel;
    /// <summary>
    ///   idAnimatedEntity::Save (T33): the name of the model definition, the bounds of the model and the animator
    ///   (TD3AnimatorSave). The damage effects and the combat model are not saved (the presenter links it again).
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>
    ///   idAnimatedEntity::Restore: a model of another name than the one of the spawn is set first, then the animator
    ///   is read over it
    /// </summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.MathCore.Float.Angles, DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.AnimatorSink,
  DelphiDoom.D3Game.FrameCommands, DelphiDoom.D3Game.AnimatorSave;

const
  SJointRange = 'Joint # %d out of range on entity ''%s''';
  SSaveModel = 'idAnimatedEntity::Restore: model ''%s'' of ''%s'' is not found';

constructor TD3AnimatedEntity.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
  const AAnimation: ID3Animation);
begin
  inherited Create(AWorld, AEventCanceller);
  FAnimation := AAnimation;
  FModelBounds.Clear;
  CreateAnimator;
end;

destructor TD3AnimatedEntity.Destroy;
begin
  // ~idActor: delete combatModel (out of the clip before the entity goes)
  FreeAndNil(FCombatModel);
  // FreeData of the animator tells the entity, which is still whole
  FreeAndNil(FAnimator);
  FSink := nil;
  inherited Destroy;
end;

procedure TD3AnimatedEntity.CreateAnimator;
var
  LSelf: TD3AnimatedEntity;
  LGame: ID3EntityGame;
  LRandom: TAnimRandomFloat;
begin
  // locals: a closure that captures the implicit Self is fragile at 64 bit
  LSelf := Self;
  LGame := Game;
  LRandom := nil;
  if Assigned(LGame) then
    LRandom :=
      function: Single
      begin
        Result := LGame.RandomFloat;
      end;

  FSink := TD3AnimatorSink.Create(
    procedure(const AFlags: Integer)
    begin
      LSelf.BecomeActive(AFlags);
    end,
    procedure(const AFlags: Integer)
    begin
      LSelf.BecomeInactive(AFlags);
    end,
    procedure(const AAnim: IAnim; const AFrame: Integer; const ACommand: TAnimFrameCommand)
    begin
      TD3FrameCommandRunner.Run(LSelf, LGame, LSelf.Animation, LSelf.Animator, AAnim, AFrame, ACommand);
    end);
  FAnimator := TAnimator.Create(FAnimation.GetLog, LRandom);
  FAnimator.SetEntity(FSink);
end;

function TD3AnimatedEntity.CombatModel: TD3CombatModel;
begin
  if not Assigned(FCombatModel) and Assigned(Game) and Assigned(Game.GetClip) then
    FCombatModel := TD3CombatModel.Create(Game.GetClip.Manager);
  Result := FCombatModel;
end;

function TD3AnimatedEntity.GameTime: Integer;
begin
  if Assigned(Game) then
    Result := Game.GetTime
  else
    Result := 0;
end;

procedure TD3AnimatedEntity.SetModel(const AModelName: AnsiString);
begin
  if not FAnimator.SetModelDef(FAnimation.FindModelDef(AModelName)) then
  begin
    inherited SetModel(AModelName);
    Exit;
  end;
  FAnimator.GetBounds(GameTime, FModelBounds);
  UpdateVisuals;
end;

procedure TD3AnimatedEntity.UpdateVisuals;
begin
  UpdateModelTransform;
  BecomeActive(D3_TH_UPDATEVISUALS);
end;

procedure TD3AnimatedEntity.Present;
begin
  if (ThinkFlags and D3_TH_UPDATEVISUALS) <> 0 then
    BecomeInactive(D3_TH_UPDATEVISUALS);
end;

procedure TD3AnimatedEntity.UpdateAnimation;
var
  LModelDef: IModelDef;
begin
  if (ThinkFlags and D3_TH_ANIMATE) = 0 then
    Exit;
  LModelDef := FAnimator.ModelDef;
  if not Assigned(LModelDef) then
    Exit;

  if not IsHidden then
    FAnimator.ServiceAnims(Game.GetPreviousTime, Game.GetTime);

  if not FAnimator.FrameHasChanged(Game.GetTime) then
    Exit;

  FAnimator.GetBounds(Game.GetTime, FModelBounds);
  UpdateVisuals;
  FAnimator.ClearForceUpdate;
end;

function TD3AnimatedEntity.DamageEffectTarget: TD3DamageEffectTarget;
var
  LSelf: TD3AnimatedEntity;
  LModelDef: IModelDef;
begin
  Result := inherited DamageEffectTarget;
  if not Assigned(FAnimator) then
    Exit;
  LModelDef := FAnimator.ModelDef;
  if not Assigned(LModelDef) then
    Exit;
  LSelf := Self;
  Result.Joint :=
    function(const AJoint: Integer; out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean
    begin
      AOrigin.Zero;
      AAxis := TIdMat3.Identity;
      Result := LSelf.GetJointTransform(AJoint, LSelf.GameTime, AOrigin, AAxis);
    end;
end;

procedure TD3AnimatedEntity.AddDamageEffect(const ACollision: TCollisionTrace; const AVelocity: TIdVec3;
  const ADamageDefName: AnsiString);
var
  LEffects: ID3DamageEffects;
begin
  if not Assigned(Game) then
    Exit;
  LEffects := Game.GetDamageEffects;
  if Assigned(LEffects) then
    LEffects.AnimatedEffect(DamageEffectTarget, ACollision, AVelocity, ADamageDefName);
end;

function TD3AnimatedEntity.HasSkeleton: Boolean;
begin
  Result := True;
end;

function TD3AnimatedEntity.GetJointHandle(const AName: AnsiString): Integer;
begin
  // the animator is gone while the entity is being destroyed
  if Assigned(FAnimator) then
    Result := FAnimator.GetJointHandle(AName)
  else
    Result := D3_INVALID_JOINT;
end;

function TD3AnimatedEntity.GetJointTransform(const AJoint, ATime: Integer; var AOrigin: TIdVec3;
  var AAxis: TIdMat3): Boolean;
var
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
begin
  Result := Assigned(FAnimator) and FAnimator.GetJointTransform(AJoint, ATime, LOrigin, LAxis);
  if Result then
  begin
    AOrigin := LOrigin;
    AAxis := LAxis;
  end;
end;

function TD3AnimatedEntity.FindAnim(const AName: AnsiString): Integer;
var
  LGame: ID3EntityGame;
begin
  LGame := Game;
  Result := FAnimator.GetAnim(AName,
    function(const AMax: Integer): Integer
    begin
      if Assigned(LGame) then
        Result := LGame.RandomInt(AMax)
      else
        Result := 0;
    end);
end;

function TD3AnimatedEntity.BeginBindPose(const AAnimName: AnsiString): Boolean;
var
  LAnim: Integer;
begin
  LAnim := FindAnim(AAnimName);
  Result := LAnim <> 0;
  if not Result then
    Exit;
  // make sure the render origin has been set
  UpdateModelTransform;
  FAnimator.CreateFrame(GameTime, True);
  FAnimator.CreateAnimFrame(LAnim, 0);
end;

procedure TD3AnimatedEntity.EndBindPose;
begin
  FAnimator.ForceUpdate;
end;

procedure TD3AnimatedEntity.Think;
begin
  RunPhysics;
  UpdateAnimation;
  Present;
end;

function TD3AnimatedEntity.GetJointWorldTransform(const AJoint: Integer; var AOrigin: TIdVec3;
  var AAxis: TIdMat3): Boolean;
begin
  Result := GetJointTransform(AJoint, GameTime, AOrigin, AAxis);
  if not Result then
    Exit;
  // ConvertLocalToWorldTransform
  UpdateModelTransform;
  AOrigin := RenderOrigin + AOrigin * RenderAxis;
  AAxis := AAxis * RenderAxis;
end;

function TD3AnimatedEntity.ReturnedJoint(const AJoint: Integer; out AOffset: TIdVec3; out AAxis: TIdMat3): Boolean;
begin
  AOffset.Zero;
  AAxis := TIdMat3.Identity;
  Result := GetJointWorldTransform(AJoint, AOffset, AAxis);
  if (not Result) and Assigned(Game) then
    Game.Warning(AnsiString(Format(SJointRange, [AJoint, string(GetName)])));
end;

procedure TD3AnimatedEntity.EventSetJointPos(const AJoint, ATransform: Integer; const APos: TIdVec3);
begin
  if (ATransform >= Ord(Low(TAnimJointModTransform))) and (ATransform <= Ord(High(TAnimJointModTransform))) then
    FAnimator.SetJointPos(AJoint, TAnimJointModTransform(ATransform), APos);
end;

procedure TD3AnimatedEntity.EventSetJointAngle(const AJoint, ATransform: Integer; const AAngles: TIdVec3);
begin
  if (ATransform >= Ord(Low(TAnimJointModTransform))) and (ATransform <= Ord(High(TAnimJointModTransform))) then
    FAnimator.SetJointAxis(AJoint, TAnimJointModTransform(ATransform),
      TIdRotationConversions.AnglesToMat(TIdAngles.Create(AAngles.X, AAngles.Y, AAngles.Z)));
end;

class procedure TD3AnimatedEntity.DeclareEvents(const AType: TD3TypeInfo;
  const ADefinitions: TDoomScriptEventRegistry);
begin
  AType.AddEvent(ADefinitions.Define('getJointHandle', 's', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LEntity: TD3AnimatedEntity;
    begin
      LEntity := TD3AnimatedEntity(ATarget);
      if Assigned(LEntity.Game) and Assigned(LEntity.Game.GetScriptThreads) then
        LEntity.Game.GetScriptThreads.ReturnInteger(LEntity.Animator.GetJointHandle(AArgs[0].StringValue));
    end);
  AType.AddEvent(ADefinitions.Define('clearAllJoints'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AnimatedEntity(ATarget).Animator.ClearAllJoints;
    end);
  AType.AddEvent(ADefinitions.Define('clearJoint', 'd'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AnimatedEntity(ATarget).Animator.ClearJoint(AArgs[0].IntValue);
    end);
  AType.AddEvent(ADefinitions.Define('setJointPos', 'ddv'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AnimatedEntity(ATarget).EventSetJointPos(AArgs[0].IntValue, AArgs[1].IntValue, AArgs[2].VectorValue);
    end);
  AType.AddEvent(ADefinitions.Define('setJointAngle', 'ddv'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AnimatedEntity(ATarget).EventSetJointAngle(AArgs[0].IntValue, AArgs[1].IntValue, AArgs[2].VectorValue);
    end);
  AType.AddEvent(ADefinitions.Define('getJointPos', 'd', 'v'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LEntity: TD3AnimatedEntity;
      LOffset: TIdVec3;
      LAxis: TIdMat3;
    begin
      LEntity := TD3AnimatedEntity(ATarget);
      LEntity.ReturnedJoint(AArgs[0].IntValue, LOffset, LAxis);
      if Assigned(LEntity.Game) and Assigned(LEntity.Game.GetScriptThreads) then
        LEntity.Game.GetScriptThreads.ReturnVector(LOffset);
    end);
  AType.AddEvent(ADefinitions.Define('getJointAngle', 'd', 'v'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LEntity: TD3AnimatedEntity;
      LOffset: TIdVec3;
      LAxis: TIdMat3;
      LAngles: TIdAngles;
      LResult: TIdVec3;
    begin
      LEntity := TD3AnimatedEntity(ATarget);
      LEntity.ReturnedJoint(AArgs[0].IntValue, LOffset, LAxis);
      LAngles := TIdRotationConversions.MatToAngles(LAxis);
      LResult.X := LAngles.Pitch;
      LResult.Y := LAngles.Yaw;
      LResult.Z := LAngles.Roll;
      if Assigned(LEntity.Game) and Assigned(LEntity.Game.GetScriptThreads) then
        LEntity.Game.GetScriptThreads.ReturnVector(LResult);
    end);
end;

class procedure TD3AnimatedEntity.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LEntity: TD3AnimatedEntity;
  LModelDef: IModelDef;
begin
  LEntity := TD3AnimatedEntity(AInstance);
  // savefile->WriteModelDef( modelDef ) of idAnimator::Save
  LModelDef := LEntity.FAnimator.ModelDef;
  if Assigned(LModelDef) then
    ASave.WriteString(LModelDef.GetName)
  else
    ASave.WriteString('');
  ASave.WriteBounds(LEntity.FModelBounds);
  TD3AnimatorSave.SaveTo(LEntity.FAnimator, ASave);
end;

class procedure TD3AnimatedEntity.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LEntity: TD3AnimatedEntity;
  LName: AnsiString;
  LCurrent: AnsiString;
  LModelDef: IModelDef;
  LFlags: Integer;
begin
  LEntity := TD3AnimatedEntity(AInstance);
  LName := ARestore.ReadString;
  LModelDef := LEntity.FAnimator.ModelDef;
  LCurrent := '';
  if Assigned(LModelDef) then
    LCurrent := LModelDef.GetName;
  if LName <> LCurrent then
  begin
    // a model the game set after the spawn (the original reads the declaration by name)
    LModelDef := nil;
    if LName <> '' then
    begin
      LModelDef := LEntity.FAnimation.FindModelDef(LName);
      if not Assigned(LModelDef) then
        ARestore.Error(AnsiString(Format(SSaveModel, [string(LName), string(LEntity.GetName)])));
    end;
    // FreeData takes TH_ANIMATE away, after idEntity::Restore read the flags of the save: they are put back
    LFlags := LEntity.ThinkFlags;
    LEntity.FAnimator.SetModelDef(LModelDef);
    if (LFlags and D3_TH_ANIMATE) <> 0 then
      LEntity.BecomeActive(D3_TH_ANIMATE);
  end;
  LEntity.FModelBounds := ARestore.ReadBounds;
  TD3AnimatorSave.RestoreFrom(LEntity.FAnimator, ARestore);
end;

end.
