{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the damage effects                        }
{                                                                              }
{  Port of Doom 3 (id Software): game\Entity.cpp (idEntity::AddDamageEffect,  }
{  idAnimatedEntity::AddDamageEffect and AddLocalDamageEffect),                }
{  game\Game_local.cpp (idGameLocal::BloodSplat) and game\Projectile.cpp       }
{  (idProjectile::DefaultDamageEffect). The network messages of the server     }
{  are not ported; g_decals and g_bloodEffects are on.                         }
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
unit DelphiDoom.D3Game.DamageEffects;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Scanner.IdDict, DelphiDoom.Collision.Types,
  DelphiDoom.D3Game.DamageEffect.Intf;

type
  /// <summary>
  ///   The damage effects of Doom 3 over the game (<c>ID3DamageEffectGame</c>) and the entity that is hit
  ///   (<c>TD3DamageEffectTarget</c>): the keys are read, and the random numbers drawn, in the order of the original.
  ///   <para>Differences: a collision with no material is the type <c>none</c> where the original reads a null
  ///   pointer (<c>AddDamageEffect</c>, <c>AddLocalDamageEffect</c>); a joint the entity does not have is no effect
  ///   (the original reads past its joints).</para>
  /// </summary>
  TD3DamageEffects = class(TInterfacedObject, ID3DamageEffects)
  strict private
    FGame: ID3DamageEffectGame;
    function FirstKey(const ATarget: TD3DamageEffectTarget; const ADef: TIdDict; const AKey: AnsiString): AnsiString;
    function RandomKey(const ATarget: TD3DamageEffectTarget; const ADef: TIdDict; const AKey: AnsiString): AnsiString;
    procedure AddLocalDamageEffect(const ATarget: TD3DamageEffectTarget; const AJoint: Integer;
      const ALocalOrigin, ALocalNormal, ALocalDir: TIdVec3; const ADef: TIdDict;
      const AMaterial: TCollisionMaterial);
  public
    /// <summary>Over the game; an error if it is nil</summary>
    constructor Create(const AGame: ID3DamageEffectGame);
    /// <inheritdoc/>
    procedure EntityEffect(const ATarget: TD3DamageEffectTarget; const ACollision: TCollisionTrace;
      const AVelocity: TIdVec3; const ADamageDefName: AnsiString);
    /// <inheritdoc/>
    procedure AnimatedEffect(const ATarget: TD3DamageEffectTarget; const ACollision: TCollisionTrace;
      const AVelocity: TIdVec3; const ADamageDefName: AnsiString);
    /// <inheritdoc/>
    procedure BloodSplat(const AOrigin, ADir: TIdVec3; const ASize: Single; const AMaterial: AnsiString);
    /// <inheritdoc/>
    procedure DefaultEffect(const ASoundTarget: TD3DamageEffectTarget; const AProjectileDef: TIdDict;
      const ACollision: TCollisionTrace; const AVelocity: TIdVec3);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Decl.Material.Types, DelphiDoom.D3Game.Types,
  DelphiDoom.Geometry.Vec3, DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.SurfaceTypes;

const
  SGameRequired = 'TD3DamageEffects needs a game';
  SSoundKey = 'snd_';
  SWoundKey = 'mtr_wound_';
  SSplatKey = 'mtr_splat_';
  SBleedKey = 'smoke_wound_';
  SDetonateKey = 'mtr_detonate';
  SMetalSound = 'snd_metal';
  SImpactSound = 'snd_impact';
  SDecalSize = 'decal_size';
  SDefaultDecalSize = '6.0';
  WOUND_SIZE: Single = 20.0;
  SPLAT_SIZE: Single = 64.0;
  SPLAT_DISTANCE: Single = 64.0;
  DECAL_DEPTH: Single = 8.0;
  HALF: Single = 0.5;
  TWICE: Single = 2.0;

// CLIPMODEL_ID_TO_JOINT_HANDLE: the clip models of the joints have the ids -1, -2...
function JointOfClipModel(const AId: Integer): Integer;
begin
  if AId >= 0 then
    Result := D3_INVALID_JOINT
  else
    Result := -1 - AId;
end;

constructor TD3DamageEffects.Create(const AGame: ID3DamageEffectGame);
begin
  inherited Create;
  if not Assigned(AGame) then
    raise EArgumentNilException.Create(SGameRequired);
  FGame := AGame;
end;

function TD3DamageEffects.FirstKey(const ATarget: TD3DamageEffectTarget; const ADef: TIdDict;
  const AKey: AnsiString): AnsiString;
begin
  Result := ATarget.SpawnArgs.GetString(AKey);
  if Result = '' then
    Result := ADef.GetString(AKey);
end;

function TD3DamageEffects.RandomKey(const ATarget: TD3DamageEffectTarget; const ADef: TIdDict;
  const AKey: AnsiString): AnsiString;
begin
  Result := FGame.RandomPrefix(ATarget.SpawnArgs, AKey);
  if Result = '' then
    Result := FGame.RandomPrefix(ADef, AKey);
end;

procedure TD3DamageEffects.EntityEffect(const ATarget: TD3DamageEffectTarget; const ACollision: TCollisionTrace;
  const AVelocity: TIdVec3; const ADamageDefName: AnsiString);
var
  LDef: TIdDict;
  LMaterialType, LSound, LDecal: AnsiString;
  LDir: TIdVec3;
begin
  LDef := FGame.FindDamageDef(ADamageDefName);
  if not Assigned(LDef) then
    Exit;

  LMaterialType := TD3SurfaceTypes.Name(TD3SurfaceTypes.OfMaterialOr(ACollision.C.Material, SURFTYPE_NONE));

  // start impact sound based on material type
  LSound := FirstKey(ATarget, LDef, SSoundKey + LMaterialType);
  if LSound <> '' then
    ATarget.StartSound(LSound);

  // place a wound overlay on the model
  LDecal := RandomKey(ATarget, LDef, SWoundKey + LMaterialType);
  if LDecal <> '' then
  begin
    LDir := AVelocity;
    LDir.Normalize;
    ATarget.ProjectOverlay(TD3ClipConvert.ToId(ACollision.C.Point), LDir, WOUND_SIZE, LDecal);
  end;
end;

procedure TD3DamageEffects.AnimatedEffect(const ATarget: TD3DamageEffectTarget; const ACollision: TCollisionTrace;
  const AVelocity: TIdVec3; const ADamageDefName: AnsiString);
var
  LDef: TIdDict;
  LJoint: Integer;
  LDir, LJointOrigin, LOrigin: TIdVec3;
  LJointAxis, LAxis, LTranspose: TIdMat3;
begin
  if not Assigned(ATarget.Joint) then
    Exit;

  LDef := FGame.FindDamageDef(ADamageDefName);
  if not Assigned(LDef) then
    Exit;

  LJoint := JointOfClipModel(ACollision.C.Id);
  if (LJoint = D3_INVALID_JOINT) or not ATarget.Joint(LJoint, LJointOrigin, LJointAxis) then
    Exit;

  LDir := AVelocity;
  LDir.Normalize;

  LAxis := LJointAxis * ATarget.RenderAxis;
  LOrigin := ATarget.RenderOrigin + LJointOrigin * ATarget.RenderAxis;
  LTranspose := LAxis.Transpose;

  AddLocalDamageEffect(ATarget, LJoint, (TD3ClipConvert.ToId(ACollision.C.Point) - LOrigin) * LTranspose,
    TD3ClipConvert.ToId(ACollision.C.Normal) * LTranspose, LDir * LTranspose, LDef, ACollision.C.Material);
end;

procedure TD3DamageEffects.AddLocalDamageEffect(const ATarget: TD3DamageEffectTarget; const AJoint: Integer;
  const ALocalOrigin, ALocalNormal, ALocalDir: TIdVec3; const ADef: TIdDict; const AMaterial: TCollisionMaterial);
var
  LJointOrigin, LOrigin, LDir: TIdVec3;
  LJointAxis, LAxis: TIdMat3;
  LType: Integer;
  LMaterialType, LSound, LSplat, LDecal, LBleed: AnsiString;
begin
  ATarget.Joint(AJoint, LJointOrigin, LJointAxis);
  LAxis := LJointAxis * ATarget.RenderAxis;
  LOrigin := ATarget.RenderOrigin + LJointOrigin * ATarget.RenderAxis;

  LOrigin := LOrigin + ALocalOrigin * LAxis;
  LDir := ALocalDir * LAxis;

  LType := TD3SurfaceTypes.OfMaterialOr(AMaterial, SURFTYPE_NONE);
  if LType = SURFTYPE_NONE then
    LType := ATarget.DefaultSurfaceType;
  LMaterialType := TD3SurfaceTypes.Name(LType);

  // start impact sound based on material type
  LSound := FirstKey(ATarget, ADef, SSoundKey + LMaterialType);
  if LSound <> '' then
    ATarget.StartSound(LSound);

  // blood splats are thrown onto nearby surfaces
  LSplat := RandomKey(ATarget, ADef, SSplatKey + LMaterialType);
  if LSplat <> '' then
    BloodSplat(LOrigin, LDir, SPLAT_SIZE, LSplat);

  // can't see wounds on the player model in single player mode
  if not (ATarget.IsPlayer and not FGame.IsMultiplayer) then
  begin
    // place a wound overlay on the model
    LDecal := RandomKey(ATarget, ADef, SWoundKey + LMaterialType);
    if LDecal <> '' then
      ATarget.ProjectOverlay(LOrigin, LDir, WOUND_SIZE, LDecal);
  end;

  // a blood spurting wound is added
  LBleed := FirstKey(ATarget, ADef, SBleedKey + LMaterialType);
  if (LBleed <> '') and Assigned(ATarget.Bleed) then
    ATarget.Bleed(AJoint, ALocalOrigin, ALocalNormal, LBleed);
end;

procedure TD3DamageEffects.BloodSplat(const AOrigin, ADir: TIdVec3; const ASize: Single; const AMaterial: AnsiString);
var
  LHalfSize, LSize, LDepth: Single;
  LEnd: TIdVec3;
begin
  LHalfSize := ASize * HALF;
  // one expression, as the original: on the x87 the product is not rounded to a float before the sum
  LSize := LHalfSize + FGame.RandomFloat * LHalfSize;
  LEnd := AOrigin + ADir * SPLAT_DISTANCE;
  LEnd := FGame.TraceSplat(AOrigin, LEnd, LHalfSize);
  LDepth := TWICE * LSize;
  FGame.ProjectDecal(LEnd, ADir, LDepth, True, LSize, AMaterial, 0);
end;

procedure TD3DamageEffects.DefaultEffect(const ASoundTarget: TD3DamageEffectTarget; const AProjectileDef: TIdDict;
  const ACollision: TCollisionTrace; const AVelocity: TIdVec3);
var
  LTypeName, LSound, LDecal: AnsiString;
begin
  // get material type name
  LTypeName := TD3SurfaceTypes.Name(TD3SurfaceTypes.OfMaterialOr(ACollision.C.Material, SURFTYPE_METAL));

  // play impact sound
  LSound := AProjectileDef.GetString(SSoundKey + LTypeName);
  if LSound = '' then
    LSound := AProjectileDef.GetString(SMetalSound);
  if LSound = '' then
    LSound := AProjectileDef.GetString(SImpactSound);
  if LSound <> '' then
    ASoundTarget.StartSound(LSound);

  // project decal
  LDecal := AProjectileDef.GetString(SDetonateKey + '_' + LTypeName);
  if LDecal = '' then
    LDecal := AProjectileDef.GetString(SDetonateKey);
  if LDecal <> '' then
    FGame.ProjectDecal(TD3ClipConvert.ToId(ACollision.C.Point), -TD3ClipConvert.ToId(ACollision.C.Normal),
      DECAL_DEPTH, True, AProjectileDef.GetFloat(SDecalSize, SDefaultDecalSize), LDecal, 0);
end;

end.
