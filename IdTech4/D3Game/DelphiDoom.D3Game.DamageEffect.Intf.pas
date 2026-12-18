{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the damage effects (contract)             }
{                                                                              }
{  What the damage effects of Doom 3 (idEntity::AddDamageEffect,               }
{  idAnimatedEntity::AddLocalDamageEffect, idGameLocal::BloodSplat,            }
{  idProjectile::DefaultDamageEffect) read of the entity that is hit and of    }
{  the game. Written for the repository.                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.DamageEffect.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Scanner.IdDict, DelphiDoom.Collision.Types;

type
  /// <summary>idEntity::StartSoundShader( shader, SND_CHANNEL_BODY, 0, false, NULL ) of the entity</summary>
  TD3DamageSoundProc = reference to procedure(const AShader: AnsiString);
  /// <summary>The virtual idEntity::ProjectOverlay of the entity (an actor also puts it on what is bound to it)</summary>
  TD3DamageOverlayProc = reference to procedure(const AOrigin, ADir: TIdVec3; const ASize: Single;
    const AMaterial: AnsiString);
  /// <summary>
  ///   <c>renderEntity.joints[ joint ]</c>: the joint in the space of the model; false if the entity has no such joint
  /// </summary>
  TD3DamageJointFunc = reference to function(const AJoint: Integer; out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean;
  /// <summary>A blood spurting wound (the <c>damageEffect_t</c> of <c>smoke_wound_*</c>), in the space of the joint</summary>
  TD3DamageBleedProc = reference to procedure(const AJoint: Integer; const ALocalOrigin, ALocalNormal: TIdVec3;
    const AParticle: AnsiString);

  /// <summary>
  ///   The entity a damage effect is put on: its spawn arguments, what it is, where its model is and what it does.
  ///   <c>Joint</c> nil is an entity with no joints (<c>renderEntity.joints == NULL</c>); <c>Bleed</c> nil drops the
  ///   wounds (the game keeps none: in the source they are never drawn). <c>DefaultSurfaceType</c> is
  ///   idAnimatedEntity::GetDefaultSurfaceType (metal; flesh for an actor), for a material with no type
  /// </summary>
  TD3DamageEffectTarget = record
    SpawnArgs: TIdDict;
    IsPlayer: Boolean;
    DefaultSurfaceType: Integer;
    RenderOrigin: TIdVec3;
    RenderAxis: TIdMat3;
    StartSound: TD3DamageSoundProc;
    ProjectOverlay: TD3DamageOverlayProc;
    Joint: TD3DamageJointFunc;
    Bleed: TD3DamageBleedProc;
  end;

  /// <summary>What the damage effects ask of the game</summary>
  // stile-ok: S05 il record dell'entita' colpita e i due contratti che lo usano sono un solo contratto
  ID3DamageEffectGame = interface
    ['{4F0B2C7E-91A3-4D58-B6E1-2A7C9F30D845}']
    /// <summary>gameLocal.FindEntityDef( name, false )->dict; nil if there is no such entityDef</summary>
    function FindDamageDef(const AName: AnsiString): TIdDict;
    /// <summary>idDict::RandomPrefix with gameLocal.random</summary>
    function RandomPrefix(const ADict: TIdDict; const APrefix: AnsiString): AnsiString;
    /// <summary>gameLocal.random.RandomFloat</summary>
    function RandomFloat: Single;
    /// <summary>idGameLocal::ProjectDecal</summary>
    procedure ProjectDecal(const AOrigin, ADir: TIdVec3; const ADepth: Single; const AParallel: Boolean;
      const ASize: Single; const AMaterial: AnsiString; const AAngle: Single);
    /// <summary>
    ///   The trace of idGameLocal::BloodSplat: a square polygon of half side <c>AHalfSize</c> in the plane x = 0
    ///   moved from <c>AStart</c> to <c>AEnd</c> against CONTENTS_SOLID; the end position
    /// </summary>
    function TraceSplat(const AStart, AEnd: TIdVec3; const AHalfSize: Single): TIdVec3;
    /// <summary>gameLocal.isMultiplayer</summary>
    function IsMultiplayer: Boolean;
  end;

  /// <summary>The damage effects of the game (g_decals and g_bloodEffects are on)</summary>
  ID3DamageEffects = interface
    ['{A2D51E84-37C9-4B06-8F1D-5E62B0C4A917}']
    /// <summary>
    ///   idEntity::AddDamageEffect: the impact sound of the surface type and a wound overlay. The surface type comes
    ///   from the material of the collision: like the original, a trace with no material is not allowed
    /// </summary>
    procedure EntityEffect(const ATarget: TD3DamageEffectTarget; const ACollision: TCollisionTrace;
      const AVelocity: TIdVec3; const ADamageDefName: AnsiString);
    /// <summary>
    ///   idAnimatedEntity::AddDamageEffect and AddLocalDamageEffect: the effect follows the joint of the clip model
    ///   that was hit (sound, blood splat on the surfaces around, wound overlay, spurting wound)
    /// </summary>
    procedure AnimatedEffect(const ATarget: TD3DamageEffectTarget; const ACollision: TCollisionTrace;
      const AVelocity: TIdVec3; const ADamageDefName: AnsiString);
    /// <summary>idGameLocal::BloodSplat: a decal of a random size on the first solid surface along the direction</summary>
    procedure BloodSplat(const AOrigin, ADir: TIdVec3; const ASize: Single; const AMaterial: AnsiString);
    /// <summary>
    ///   idProjectile::DefaultDamageEffect: the impact sound on <c>ASoundTarget</c> and the decal of the surface type
    ///   from the dictionary of the projectile
    /// </summary>
    procedure DefaultEffect(const ASoundTarget: TD3DamageEffectTarget; const AProjectileDef: TIdDict;
      const ACollision: TCollisionTrace; const AVelocity: TIdVec3);
  end;

implementation

end.
