{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the melee of idAI                         }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.cpp (idAI::TestMelee, AttackMelee, }
{  DirectDamage) and game\ai\AI_events.cpp (the trace of                       }
{  Event_MeleeAttackToJoint).                                                  }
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
unit DelphiDoom.D3Game.AI.Melee;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Missile.Intf,
  DelphiDoom.D3Game.AI.Melee.Intf;

type
  /// <summary>
  ///   The melee of an idAI: the test of the reach (the box of the monster grown by <c>melee_range</c> touches the
  ///   box of the enemy and the ray between the eyes reaches it), the attack of a melee entityDef with the saving
  ///   throw of a player under skill 2, the direct damage of a melee entityDef and the trace of an attack to a joint.
  ///   The sounds draw the random numbers of the game in the order of the original.
  /// </summary>
  TD3AIMelee = class
  strict private
    FWorld: ID3ShotWorld;
    FOwner: ID3MeleeOwner;
    FMeleeRange: Single;
    function FindMeleeDef(const ADefName: AnsiString; const AMessage: string): TIdDict;
    procedure StartDefSound(const ADef: TIdDict; const AKey: AnsiString);
    function GlobalKickDir(const ADef: TIdDict): TIdVec3;
    function ForceMiss(const AEnemy: TD3MeleeVictim; const ADef: TIdDict): Boolean;
  public
    /// <summary>The melee of the monster, in the world (both must be given)</summary>
    constructor Create(const AWorld: ID3ShotWorld; const AOwner: ID3MeleeOwner);
    /// <summary>
    ///   idAI::TestMelee: false with no enemy or no melee range; the box of the monster grown by the range (and by
    ///   4 units in height) must touch the box of the enemy, and the ray from the eyes to the eyes of the enemy hit
    ///   nothing or the enemy
    /// </summary>
    function TestMelee(const AEnemy: TObject): Boolean;
    /// <summary>
    ///   idAI::AttackMelee: the melee entityDef (an unknown one is an error of the game) on the enemy; no enemy, a
    ///   saving throw or a failed TestMelee is the <c>snd_miss</c> of the def; a hit is <c>snd_hit</c>, the damage
    ///   with <c>kickDir</c> turned as the monster looks and the time of the attack
    /// </summary>
    function AttackMelee(const AEnemy: TObject; const ADefName: AnsiString): Boolean;
    /// <summary>
    ///   idAI::DirectDamage: the melee entityDef (an unknown one is an error of the game) on any entity; one that
    ///   takes no damage is the <c>snd_miss</c> of the def (even an empty one is a sound); else <c>snd_hit</c>, the
    ///   damage and the end of the attack
    /// </summary>
    procedure DirectDamage(const ADefName: AnsiString; const AEntity: TObject);
    /// <summary>
    ///   The trace of idAI::Event_MeleeAttackToJoint: from the eyes to the joint (in the space of the model, moved by
    ///   the offset of the model and turned as the monster looks) against the entities; an actor hit gets the direct
    ///   damage and the result is true
    /// </summary>
    function MeleeAttackToJoint(const AJointOrigin, AModelOffset: TIdVec3; const ADefName: AnsiString): Boolean;
    /// <summary>
    ///   idAI::DamageFeedback: a monster hurt by its own projectile takes half of the damage (rounded up); true when
    ///   the victim is the enemy (<c>AI_HIT_ENEMY</c>)
    /// </summary>
    class function DamageFeedback(const AVictimIsSelf, AInflictorIsProjectile, AVictimIsEnemy: Boolean;
      var ADamage: Integer): Boolean; static;
    /// <summary>idAI::melee_range (the key <c>melee_range</c>, 64 by default)</summary>
    property MeleeRange: Single read FMeleeRange write FMeleeRange;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Geometry.Bounds, DelphiDoom.Collision.Types;

const
  SUnknownMelee = 'Unknown melee ''%s''';
  SUnknownDamageDef = 'Unknown damage def ''%s'' on ''%s''';
  SSavingThrow = 'Saving throw.' + #10;
  SHitKey = 'snd_hit';
  SMissKey = 'snd_miss';
  SKickDirKey = 'kickDir';
  // idDeclManagerLocal::FindType: the name of an empty one
  SEmptyName = '_emptyName';
  MASK_SHOT_BOUNDINGBOX = CONTENTS_SOLID or CONTENTS_BODY;
  // Player.h: maximum one "saving throw" every five seconds
  SAVING_THROW_TIME = 5000;
  SAVING_THROW_WINDOW = 1000;
  SAVING_THROW_SKILL = 2;
  MELEE_HEIGHT: Single = 4.0;

constructor TD3AIMelee.Create(const AWorld: ID3ShotWorld; const AOwner: ID3MeleeOwner);
begin
  inherited Create;
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  if not Assigned(AOwner) then
    raise EArgumentNilException.Create('AOwner');
  FWorld := AWorld;
  FOwner := AOwner;
  FMeleeRange := 64;
end;

function TD3AIMelee.FindMeleeDef(const ADefName: AnsiString; const AMessage: string): TIdDict;
begin
  Result := FWorld.FindEntityDefDict(ADefName);
  // the messages take the name of the def and of the monster (Format ignores an argument it has no place for)
  if not Assigned(Result) then
    FWorld.Error(AnsiString(Format(AMessage, [string(ADefName), string(FOwner.GetName)])));
end;

procedure TD3AIMelee.StartDefSound(const ADef: TIdDict; const AKey: AnsiString);
var
  LShader: AnsiString;
begin
  // the "p && *p" of the original: an empty key plays nothing
  LShader := ADef.GetString(AKey);
  if Length(LShader) > 0 then
    FOwner.StartDamageSound(LShader);
end;

function TD3AIMelee.GlobalKickDir(const ADef: TIdDict): TIdVec3;
var
  LKickDir: TIdVec3;
begin
  ADef.GetVector(SKickDirKey, '0 0 0', LKickDir);
  Result := (FOwner.GetViewAxis * FOwner.GetGravityAxis) * LKickDir;
end;

function TD3AIMelee.TestMelee(const AEnemy: TObject): Boolean;
var
  LEnemy: TD3MeleeVictim;
  LOrigin: TIdVec3;
  LBounds: TGeoBounds;
  LMins, LMaxs, LEnemyMins, LEnemyMaxs: TIdVec3;
  LTrace: TD3ShotTrace;
begin
  if (not Assigned(AEnemy)) or (FMeleeRange = 0) then
    Exit(False);
  // FIXME of the original: make work with gravity vector
  LOrigin := FOwner.GetOrigin;
  LBounds := FOwner.GetBounds;
  // expand the bounds out by our melee range
  LMins := TIdVec3.Create(-FMeleeRange, -FMeleeRange, LBounds.Mins.Z - MELEE_HEIGHT) + LOrigin;
  LMaxs := TIdVec3.Create(FMeleeRange, FMeleeRange, LBounds.Maxs.Z + MELEE_HEIGHT) + LOrigin;

  LEnemy := FOwner.DescribeVictim(AEnemy);
  LEnemyMins := TIdVec3.Create(LEnemy.Bounds.Mins.X, LEnemy.Bounds.Mins.Y, LEnemy.Bounds.Mins.Z) + LEnemy.Origin;
  LEnemyMaxs := TIdVec3.Create(LEnemy.Bounds.Maxs.X, LEnemy.Bounds.Maxs.Y, LEnemy.Bounds.Maxs.Z) + LEnemy.Origin;
  // idBounds::IntersectsBounds: touching boxes intersect
  if (LMaxs.X < LEnemyMins.X) or (LMaxs.Y < LEnemyMins.Y) or (LMaxs.Z < LEnemyMins.Z) or
    (LMins.X > LEnemyMaxs.X) or (LMins.Y > LEnemyMaxs.Y) or (LMins.Z > LEnemyMaxs.Z) then
    Exit(False);

  LTrace := FWorld.Translation(FOwner.GetEyePosition, LEnemy.EyePosition, nil, TIdMat3.Identity,
    MASK_SHOT_BOUNDINGBOX, FOwner.GetEntity);
  Result := (LTrace.Fraction = 1) or (LTrace.Entity = AEnemy);
end;

function TD3AIMelee.ForceMiss(const AEnemy: TD3MeleeVictim; const ADef: TIdDict): Boolean;
var
  LDamage, LArmor, LElapsed: Integer;
begin
  // the "saving throw" automatic melee miss on lethal blow
  Result := False;
  if not (AEnemy.IsPlayer and (FOwner.GetSkill < SAVING_THROW_SKILL)) then
    Exit;
  // the damage feedback of the monster runs here too (the FIXME of idAI::DamageFeedback)
  FOwner.CalcPlayerDamagePoints(AEnemy.Entity, ADef, LDamage, LArmor);
  if AEnemy.Health > LDamage then
    Exit;
  LElapsed := FWorld.GetTime - FOwner.GetSavingThrowTime(AEnemy.Entity);
  if LElapsed > SAVING_THROW_TIME then
  begin
    FOwner.SetSavingThrowTime(AEnemy.Entity, FWorld.GetTime);
    LElapsed := 0;
  end;
  if LElapsed < SAVING_THROW_WINDOW then
  begin
    FOwner.Printf(SSavingThrow);
    Result := True;
  end;
end;

function TD3AIMelee.AttackMelee(const AEnemy: TObject; const ADefName: AnsiString): Boolean;
var
  LDef: TIdDict;
  LEnemy: TD3MeleeVictim;
begin
  LDef := FindMeleeDef(ADefName, SUnknownMelee);
  if not Assigned(AEnemy) then
  begin
    StartDefSound(LDef, SMissKey);
    Exit(False);
  end;

  LEnemy := FOwner.DescribeVictim(AEnemy);
  // make sure the trace can actually hit the enemy
  if ForceMiss(LEnemy, LDef) or not TestMelee(AEnemy) then
  begin
    StartDefSound(LDef, SMissKey);
    Exit(False);
  end;

  StartDefSound(LDef, SHitKey);
  FOwner.Damage(AEnemy, GlobalKickDir(LDef), ADefName);
  FOwner.SetLastAttackTime(FWorld.GetTime);
  Result := True;
end;

procedure TD3AIMelee.DirectDamage(const ADefName: AnsiString; const AEntity: TObject);
var
  LDef: TIdDict;
  LVictim: TD3MeleeVictim;
  LShader: AnsiString;
begin
  LDef := FindMeleeDef(ADefName, SUnknownDamageDef);
  LVictim := FOwner.DescribeVictim(AEntity);
  if not LVictim.TakeDamage then
  begin
    // no "p && *p" here: the original asks the declarations for the sound of any name, even an empty one
    LShader := LDef.GetString(SMissKey);
    if Length(LShader) = 0 then
      LShader := SEmptyName;
    FOwner.StartDamageSound(LShader);
    Exit;
  end;
  StartDefSound(LDef, SHitKey);
  FOwner.Damage(AEntity, GlobalKickDir(LDef), ADefName);
  // end the attack if we're a multiframe attack
  FOwner.EndAttack;
end;

class function TD3AIMelee.DamageFeedback(const AVictimIsSelf, AInflictorIsProjectile, AVictimIsEnemy: Boolean;
  var ADamage: Integer): Boolean;
begin
  Result := False;
  if AVictimIsSelf and AInflictorIsProjectile then
    // monsters only get half damage from their own projectiles; round up so we don't do 0 damage
    ADamage := (ADamage + 1) div 2
  else if AVictimIsEnemy then
    Result := True;
end;

function TD3AIMelee.MeleeAttackToJoint(const AJointOrigin, AModelOffset: TIdVec3;
  const ADefName: AnsiString): Boolean;
var
  LStart, LEnd: TIdVec3;
  LTrace: TD3ShotTrace;
begin
  LEnd := FOwner.GetOrigin + (AJointOrigin + AModelOffset) * FOwner.GetViewAxis * FOwner.GetGravityAxis;
  LStart := FOwner.GetEyePosition;
  LTrace := FOwner.TranslationEntities(LStart, LEnd, MASK_SHOT_BOUNDINGBOX);
  Result := False;
  if (LTrace.Fraction < 1) and Assigned(LTrace.Entity) and FOwner.DescribeVictim(LTrace.Entity).IsActor then
  begin
    DirectDamage(ADefName, LTrace.Entity);
    Result := True;
  end;
end;

end.
