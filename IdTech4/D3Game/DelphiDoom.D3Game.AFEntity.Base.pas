{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idAFEntity_Base                           }
{                                                                              }
{  Port of Doom 3 (id Software): game\AFEntity.h, AFEntity.cpp                 }
{  (idAFEntity_Base: Spawn, LoadAF, Think, BodyForClipModelId,                 }
{  GetPhysicsToVisualTransform, UpdateAnimationControllers, Collide are the    }
{  defaults of the base class). The figure is the one of DelphiDoom.D3Game.AF; }
{  LoadFigure is the af.Load that idActor::LoadAF also uses.                   }
{  Not ported: Save, Restore, SaveState, LoadState,                            }
{  AddBindConstraints, GetImpactInfo/ApplyImpulse/AddForce of the entity (the  }
{  physics answers them), the combat model (SetCombatModel, LinkCombat), the   }
{  bouncing sounds, DropAFs, ShowEditingDialog, setConstraintPosition.         }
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
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.GravityCVar.Intf, DelphiDoom.D3Game.Figures.Intf, DelphiDoom.D3Game.AF,
  DelphiDoom.D3Game.AnimatedEntity;

type
  /// <summary>idAFEntity_Base: an animated entity that has an articulated figure when a class asks for it</summary>
  TD3AFEntityBase = class(TD3AnimatedEntity)
  strict private
    FAF: TD3AF;
    FFigures: ID3ArticulatedFigures;
    FGravity: ID3GravityCVar;
    FSpawnOrigin: TIdVec3;
    FSpawnAxis: TIdMat3;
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
    /// <summary>True when the composition root gave the declarations of the figures</summary>
    function HasFigureServices: Boolean;
    /// <summary>idAFEntity_Base::BodyForClipModelId</summary>
    function BodyForClipModelId(const AId: Integer): Integer;
    /// <summary>idAFEntity_Base::IsActiveAF: the figure is started</summary>
    function IsActiveAF: Boolean; override;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.MathCore.Float.Conversions, DelphiDoom.MathCore.Float.Rotation, DelphiDoom.D3Game.Types;

const
  SNoFigureServices = 'idAFEntity_Base::LoadAF: no declarations of articulated figures for entity ''%s''';
  SLoadFailed = 'idAFEntity_Base::LoadAF: Couldn''t load af file ''%s'' on entity ''%s''';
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

function TD3AFEntityBase.HasFigureServices: Boolean;
begin
  Result := Assigned(FFigures);
end;

function TD3AFEntityBase.IsActiveAF: Boolean;
begin
  Result := Assigned(FAF) and FAF.IsActive;
end;

function TD3AFEntityBase.BodyForClipModelId(const AId: Integer): Integer;
begin
  if Assigned(FAF) then
    Result := FAF.BodyForClipModelId(AId)
  else
    Result := -1;
end;

end.
