{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idAFEntity_Base                           }
{                                                                              }
{  Port of Doom 3 (id Software): game\AFEntity.h, AFEntity.cpp                 }
{  (idAFEntity_Base: Spawn, LoadAF, Think, BodyForClipModelId,                 }
{  GetPhysicsToVisualTransform, UpdateAnimationControllers, Collide are the    }
{  defaults of the base class). The figure is the one of DelphiDoom.D3Game.AF; }
{  LoadFigure is the af.Load that idActor::LoadAF also uses.                   }
{  Save and Restore since T33. Not ported: SaveState, LoadState,              }
{  AddBindConstraints, GetImpactInfo and ApplyImpulse of the entity (the       }
{  physics answers them), the combat model (SetCombatModel, LinkCombat), the   }
{  bouncing sounds, the skin of DropAFs, ShowEditingDialog,                    }
{  setConstraintPosition.                                                      }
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
unit DelphiDoom.D3Game.AFEntity.Base;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.GravityCVar.Intf, DelphiDoom.D3Game.Figures.Intf, DelphiDoom.D3Game.AF,
  DelphiDoom.D3Game.AnimatedEntity, DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.Physics.AF;

type
  /// <summary>idAFEntity_Base: an animated entity that has an articulated figure when a class asks for it</summary>
  TD3AFEntityBase = class(TD3AnimatedEntity)
  strict private
    FAF: TD3AF;
    FFigures: ID3ArticulatedFigures;
    FGravity: ID3GravityCVar;
    FSpawnOrigin: TIdVec3;
    FSpawnAxis: TIdMat3;
    function DrivenByFigure: Boolean;
  protected
    /// <summary>
    ///   Whether the services that a figure needs are there (the declarations, a game with a clip); if not, a warning
    ///   and false
    /// </summary>
    function CanLoadFigure: Boolean;
    /// <summary>
    ///   af.SetAnimator + af.Load: creates the figure of the file in the space of the model, not started; false (with
    ///   a warning) when it cannot be loaded
    /// </summary>
    function LoadFigure(const AFileName: AnsiString): Boolean;
    /// <summary>
    ///   idAFEntity_Base::LoadAF: false when the entity has no <c>articulatedFigure</c>; the figure is started where
    ///   the entity is, a figure that does not load is an error of the game
    /// </summary>
    function LoadAF: Boolean; virtual;
    /// <summary>idAFEntity_Base::UpdateAnimationControllers</summary>
    function UpdateAnimationControllers: Boolean; override;
    /// <summary>idAFEntity_Base::GetPhysicsToVisualTransform</summary>
    function GetPhysicsToVisualTransform(out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean; override;
    /// <summary>The figure; nil until LoadAF</summary>
    property AF: TD3AF read FAF;
  public
    destructor Destroy; override;
    /// <summary>
    ///   The declarations of the figures and the gravity that LoadAF needs (the composition root gives them; without
    ///   them an entity with a figure cannot be loaded)
    /// </summary>
    procedure SetFigureServices(const AFigures: ID3ArticulatedFigures; const AGravity: ID3GravityCVar);
    /// <summary>idAFEntity_Base::Spawn</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>idAFEntity_Base::Think: physics, animation, presentation if there is something to present</summary>
    procedure Think; override;
    /// <summary>
    ///   idAFEntity_Base::AddForce: the force goes to the body of the clip model, in the pose of the animation if the
    ///   figure is not started; the physics of the entity takes it too until the figure is active
    /// </summary>
    procedure AddForce(const AId: Integer; const APoint, AForce: TIdVec3); override;
    /// <summary>True when the composition root gave the declarations of the figures</summary>
    function HasFigureServices: Boolean;
    /// <summary>idAFEntity_Base::BodyForClipModelId</summary>
    function BodyForClipModelId(const AId: Integer): Integer;
    /// <summary>
    ///   idAFEntity_Base::Save (T33): the figure (idAF::Save, when the entity has one), whether it drives the physics,
    ///   and the place of the spawn. combatModel and the contents of the body are not members of the port.
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>
    ///   idAFEntity_Base::Restore over the figure the restored map loaded (a figure that the save has and the map has
    ///   not, or the other way round, is an error)
    /// </summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   True: a figure dropped by DropAFs (a gib) is made by its spawn; what is done to it after (origin, axis, the
    ///   pose of the entity that dropped it, contents, clip mask, velocity, the time of death, the removal) is in the
    ///   save of the figure, of the animator, of the entity and of the event queue
    /// </summary>
    function RespawnsForRestore: Boolean; override;
    /// <summary>idAFEntity_Base::IsActiveAF: the figure is started</summary>
    function IsActiveAF: Boolean; override;
    /// <summary>idAFEntity_Base::GetAFPhysics: the physics of the figure; nil without a figure</summary>
    function GetAFPhysics: TD3PhysicsAF;
    /// <summary>
    ///   idAFEntity_Base::DropAFs: the figures of the keys <c>def_drop&lt;type&gt;AF...</c> of <c>AEntity</c> are
    ///   spawned where it is, in the pose of its animation (<c>SetupPose( ent, time )</c>), and added to
    ///   <c>AList</c> if given. The skin <c>skin_drop&lt;type&gt;</c> that hides them is not ported.
    /// </summary>
    class procedure DropAFs(const AGame: ID3EntityGame; const AEntity: TD3AnimatedEntity; const AType: AnsiString;
      const AList: TList<TD3Entity>); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.MathCore.Float.Conversions, DelphiDoom.MathCore.Float.Rotation, DelphiDoom.Scanner.IdDict,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Physics.Intf;

const
  SDropAFPrefix = 'def_drop%sAF';
  SNoFigureServices = 'idAFEntity_Base::LoadAF: no declarations of articulated figures for entity ''%s''';
  SLoadFailed = 'idAFEntity_Base::LoadAF: Couldn''t load af file ''%s'' on entity ''%s''';
  SSaveFigure = 'idAFEntity_Base::Restore: the articulated figure of ''%s'' differs from the save';
  D3_DEFAULT_GRAVITY: Single = 1066.0;

destructor TD3AFEntityBase.Destroy;
begin
  // the figure is a member of the original: it goes before the animator of the base class
  FreeAndNil(FAF);
  inherited Destroy;
end;

procedure TD3AFEntityBase.SetFigureServices(const AFigures: ID3ArticulatedFigures; const AGravity: ID3GravityCVar);
begin
  FFigures := AFigures;
  FGravity := AGravity;
end;

class procedure TD3AFEntityBase.SpawnClass(const AInstance: TD3Class);
var
  LSelf: TD3AFEntityBase;
begin
  LSelf := TD3AFEntityBase(AInstance);
  LSelf.FSpawnOrigin := LSelf.GetPhysics.GetOrigin;
  LSelf.FSpawnAxis := LSelf.GetPhysics.GetAxis;
end;

function TD3AFEntityBase.CanLoadFigure: Boolean;
begin
  Result := Assigned(FFigures) and Assigned(Game) and Assigned(Game.GetClip);
  if (not Result) and Assigned(Game) then
    Game.Warning(AnsiString(Format(SNoFigureServices, [string(GetName)])));
end;

function TD3AFEntityBase.LoadFigure(const AFileName: AnsiString): Boolean;
var
  LGravity: Single;
begin
  LGravity := D3_DEFAULT_GRAVITY;
  if Assigned(FGravity) then
    LGravity := FGravity.GetGravity;
  FreeAndNil(FAF);
  FAF := TD3AF.Create(Self, Animator, World, Game, Game.GetClip, FFigures, CreatePhysicsHost,
    TIdVec3.Create(0.0, 0.0, -LGravity));
  Result := FAF.Load(AFileName);
end;

function TD3AFEntityBase.LoadAF: Boolean;
var
  LFileName: AnsiString;
begin
  if not SpawnArgs.GetString('articulatedFigure', '*unknown*', LFileName) then
    Exit(False);
  if not CanLoadFigure then
    Exit(False);
  if not LoadFigure(LFileName) then
    World.Error(AnsiString(Format(SLoadFailed, [string(LFileName), string(GetName)])));
  FAF.Start;

  // the figure is in the space of the model: put it where the entity is
  FAF.Physics.Rotate(TIdRotationConversions.MatToRotation(FSpawnAxis));
  FAF.Physics.Translate(FSpawnOrigin);

  FAF.UpdateAnimation;
  Animator.CreateFrame(Game.GetTime, True);
  UpdateVisuals;
  Result := True;
end;

function TD3AFEntityBase.UpdateAnimationControllers: Boolean;
begin
  Result := Assigned(FAF) and FAF.IsActive and FAF.UpdateAnimation;
end;

function TD3AFEntityBase.GetPhysicsToVisualTransform(out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean;
begin
  if Assigned(FAF) and FAF.IsActive then
  begin
    FAF.GetPhysicsToVisualTransform(AOrigin, AAxis);
    Exit(True);
  end;
  Result := inherited GetPhysicsToVisualTransform(AOrigin, AAxis);
end;

procedure TD3AFEntityBase.Think;
begin
  RunPhysics;
  UpdateAnimation;
  // Present checks TH_UPDATEVISUALS itself; the combat model that would be linked here is not ported
  Present;
end;

procedure TD3AFEntityBase.AddForce(const AId: Integer; const APoint, AForce: TIdVec3);
begin
  if Assigned(FAF) and FAF.IsLoaded then
  begin
    // idAF::AddForce
    FAF.SetupPose(Game.GetTime);
    FAF.Physics.AddForce(BodyForClipModelId(AId), APoint, AForce);
  end;
  if not IsActiveAF then
    inherited AddForce(AId, APoint, AForce);
end;

function TD3AFEntityBase.HasFigureServices: Boolean;
begin
  Result := Assigned(FFigures);
end;

function TD3AFEntityBase.IsActiveAF: Boolean;
begin
  Result := Assigned(FAF) and FAF.IsActive;
end;

function TD3AFEntityBase.GetAFPhysics: TD3PhysicsAF;
begin
  Result := nil;
  if Assigned(FAF) then
    Result := FAF.Physics;
end;

class procedure TD3AFEntityBase.DropAFs(const AGame: ID3EntityGame; const AEntity: TD3AnimatedEntity;
  const AType: AnsiString; const AList: TList<TD3Entity>);
var
  LPrefix: AnsiString;
  LIndex: Integer;
  LPair: TIdKeyValue;
  LArgs: TIdDict;
  LNew: TD3Entity;
  LFigure: TD3AFEntityBase;
begin
  if not Assigned(AGame) or not Assigned(AEntity) then
    Exit;
  LPrefix := AnsiString(Format(SDropAFPrefix, [string(AType)]));
  // drop the articulated figures
  LIndex := AEntity.SpawnArgs.MatchPrefix(LPrefix);
  while LIndex >= 0 do
  begin
    if AEntity.SpawnArgs.TryGetKeyVal(LIndex, LPair) then
    begin
      LNew := nil;
      LArgs := TIdDict.Create;
      try
        LArgs.SetValue('classname', LPair.Value);
        if not AGame.SpawnEntityDef(LArgs, LNew) then
          LNew := nil;
      finally
        LArgs.Free;
      end;
      if LNew is TD3AFEntityBase then
      begin
        LFigure := TD3AFEntityBase(LNew);
        LFigure.GetPhysics.SetOrigin(AEntity.GetPhysics.GetOrigin);
        LFigure.GetPhysics.SetAxis(AEntity.GetPhysics.GetAxis);
        if Assigned(LFigure.FAF) then
          LFigure.FAF.SetupPoseFrom(AEntity, AEntity.Animator, AGame.GetTime);
        if Assigned(AList) then
          AList.Add(LFigure);
      end;
    end;
    LIndex := AEntity.SpawnArgs.MatchPrefix(LPrefix, LIndex);
  end;
  // the skin skin_drop<type> that hides the dropped figures is not ported (the entity has no skin to change)
end;

function TD3AFEntityBase.BodyForClipModelId(const AId: Integer): Integer;
begin
  if Assigned(FAF) then
    Result := FAF.BodyForClipModelId(AId)
  else
    Result := -1;
end;

function TD3AFEntityBase.DrivenByFigure: Boolean;
var
  LPhysics: ID3Physics;
  LObject: TObject;
begin
  LPhysics := GetPhysics;
  LObject := nil;
  if Assigned(LPhysics) then
    LObject := LPhysics as TObject;
  Result := Assigned(FAF) and (LObject = FAF.Physics);
end;

class procedure TD3AFEntityBase.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LEntity: TD3AFEntityBase;
begin
  LEntity := TD3AFEntityBase(AInstance);
  ASave.WriteBool(Assigned(LEntity.FAF));
  if Assigned(LEntity.FAF) then
    LEntity.FAF.SaveTo(ASave);
  ASave.WriteBool(LEntity.DrivenByFigure);
  ASave.WriteVec3(LEntity.FSpawnOrigin);
  ASave.WriteMat3(LEntity.FSpawnAxis);
end;

class procedure TD3AFEntityBase.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LEntity: TD3AFEntityBase;
begin
  LEntity := TD3AFEntityBase(AInstance);
  if ARestore.ReadBool <> Assigned(LEntity.FAF) then
    ARestore.Error(AnsiString(Format(SSaveFigure, [string(LEntity.GetName)])));
  if Assigned(LEntity.FAF) then
    LEntity.FAF.RestoreFrom(ARestore);
  // the physics the entity runs: the one of the figure (an active figure switched it in idAF::Restore), or another
  if ARestore.ReadBool <> LEntity.DrivenByFigure then
    ARestore.Error(AnsiString(Format(SSaveFigure, [string(LEntity.GetName)])));
  LEntity.FSpawnOrigin := ARestore.ReadVec3;
  LEntity.FSpawnAxis := ARestore.ReadMat3;
end;

function TD3AFEntityBase.RespawnsForRestore: Boolean;
begin
  Result := True;
end;

end.
