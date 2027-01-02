{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the events of the vagary                  }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI_Vagary.cpp                         }
{  (idAI_Vagary::Event_ChooseObjectToThrow,                                    }
{  idAI_Vagary::Event_ThrowObjectAtEnemy).                                     }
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
unit DelphiDoom.D3Game.AI.VagaryEvents;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.DoomScript.EventRegistry,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.AI;

type
  /// <summary>
  ///   The two events of <c>idAI_Vagary</c>, the boss that lifts the loose objects around it and throws them at its
  ///   enemy (<c>monster_boss_vagary</c>). The class has no member of its own: it is an <c>idAI</c> with these events
  /// </summary>
  TD3AIVagaryEvents = class sealed
  strict private
    class function TargetPosition(const AAI: TD3AI): TIdVec3; static;
    class function PredictThrow(const AGame: TD3GameLocal; const AObject, AEnemy: TD3Entity; const AFrom,
      ATarget: TIdVec3; const ASpeed: Single; out ADirection: TIdVec3): Boolean; static;
    class function IsThrowable(const AAI: TD3AI; const AGame: TD3GameLocal; const AObject: TD3Entity;
      const ASpeed, AMinDistance, AOffset: Single): Boolean; static;
  public
    /// <summary>The handlers on the type <c>idAI_Vagary</c>; call it before <c>TD3ClassSystem.Init</c></summary>
    class procedure Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
      const AGame: TD3GameLocal); static;
    /// <summary>
    ///   idAI_Vagary::Event_ChooseObjectToThrow: from a random one on, the first visible moveable that touches the
    ///   box around the AI, is at least <c>AMinDistance</c> from the eyes of the enemy where it was last seen, has not
    ///   the AI between it and them, and from <c>AOffset</c> above its place flies there freely; nil if there is none.
    ///   Difference: without an enemy the original goes on with a nil one (a crash), here the answer is nil
    /// </summary>
    class function ChooseObjectToThrow(const AAI: TD3AI; const AGame: TD3GameLocal; const ABox: TGeoBounds;
      const ASpeed, AMinDistance, AOffset: Single): TD3Entity; static;
    /// <summary>
    ///   idAI_Vagary::Event_ThrowObjectAtEnemy: the object flies to the eyes of the enemy where it was last seen, or
    ///   ahead of the AI without an enemy; a moveable does damage for the next 2.5 seconds
    /// </summary>
    class procedure ThrowObjectAtEnemy(const AAI: TD3AI; const AGame: TD3GameLocal; const AObject: TD3Entity;
      const ASpeed: Single); static;
  end;

implementation

uses
  System.Generics.Collections, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.Moveable, DelphiDoom.D3Game.PhysicsRigidBody,
  DelphiDoom.D3Game.Missile.Intf, DelphiDoom.D3Game.ShotWorld, DelphiDoom.D3Game.ActorShooter,
  DelphiDoom.D3Game.Actor.Eyes, DelphiDoom.D3Game.AI.Trajectory;

const
  // MAX_WORLD_SIZE of Lib.h: no limit to the height of the flight
  MAX_WORLD_SIZE: Single = 262144.0;
  ANY_CONTENTS = -1;
  NO_ENTITY = -1;
  THROW_DAMAGE_SECONDS: Single = 2.5;

class procedure TD3AIVagaryEvents.Declare(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
begin
  LGame := AGame;
  AType.AddEvent(ARegistry.Define('vagary_ChooseObjectToThrow', 'vvfff', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    var
      LThreads: ID3ScriptThreads;
      LObject: TD3Entity;
    begin
      LObject := ChooseObjectToThrow(TD3AI(ATarget), LGame, TGeoBounds.Make(AArgs[0].VectorValue,
        AArgs[1].VectorValue), AArgs[2].FloatValue, AArgs[3].FloatValue, AArgs[4].FloatValue);
      LThreads := LGame.GetScriptThreads;
      if not Assigned(LThreads) then
        Exit;
      if Assigned(LObject) then
        LThreads.ReturnEntity(LObject.EntityNumber)
      else
        LThreads.ReturnEntity(NO_ENTITY);
    end);
  AType.AddEvent(ARegistry.Define('vagary_ThrowObjectAtEnemy', 'ef'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      ThrowObjectAtEnemy(TD3AI(ATarget), LGame, TD3AI(ATarget).EntityFromArg(AArgs[0]), AArgs[1].FloatValue);
    end);
end;

class function TD3AIVagaryEvents.TargetPosition(const AAI: TD3AI): TIdVec3;
begin
  Result := AAI.Enemy.LastVisibleEnemyPos + AAI.Enemy.LastVisibleEnemyEyeOffset;
end;

class function TD3AIVagaryEvents.PredictThrow(const AGame: TD3GameLocal; const AObject, AEnemy: TD3Entity;
  const AFrom, ATarget: TIdVec3; const ASpeed: Single; out ADirection: TIdVec3): Boolean;
var
  LWorld: ID3ShotWorld;
  LBody: TD3PhysicsRigidBody;
begin
  LWorld := TD3GameShotWorld.Create(AGame, AGame);
  LBody := TD3Moveable(AObject).Body;
  // as in the original no entity is ignored, not even the object itself
  Result := TD3AITrajectory.PredictTrajectory(LWorld, AFrom, ATarget, ASpeed, LBody.GetGravity, LBody.GetClipModel,
    LBody.GetBounds, LBody.GetClipMask, MAX_WORLD_SIZE, nil, LWorld.DescribeTarget(AEnemy).AbsBounds,
    AEnemy, ADirection);
end;

class function TD3AIVagaryEvents.IsThrowable(const AAI: TD3AI; const AGame: TD3GameLocal; const AObject: TD3Entity;
  const ASpeed, AMinDistance, AOffset: Single): Boolean;
var
  LBody: TD3PhysicsRigidBody;
  LOrigin, LEyes, LDirection: TIdVec3;
  LBounds: TGeoBounds;
begin
  // don't throw hidden objects
  if not (AObject is TD3Moveable) or AObject.IsHidden then
    Exit(False);
  LBody := TD3Moveable(AObject).Body;
  LOrigin := LBody.GetOrigin;
  LEyes := TargetPosition(AAI);
  if (LOrigin - LEyes).LengthFast < AMinDistance then
    Exit(False);
  LBounds := TGeoBounds.Make(AAI.GetPhysics.GetAbsBoundsMin, AAI.GetPhysics.GetAbsBoundsMax);
  // ignore objects that are behind us
  if LBounds.Expand(LBody.GetBounds.GetRadius).LineIntersection(LOrigin, LEyes) then
    Exit(False);
  Result := PredictThrow(AGame, AObject, AAI.EnemyOf, LOrigin + TIdVec3.Create(0, 0, AOffset), LEyes, ASpeed,
    LDirection);
end;

class function TD3AIVagaryEvents.ChooseObjectToThrow(const AAI: TD3AI; const AGame: TD3GameLocal;
  const ABox: TGeoBounds; const ASpeed, AMinDistance, AOffset: Single): TD3Entity;
var
  LEntities: TList<TObject>;
  LEnemy: TD3Entity;
  LClip: TD3Clip;
  LCount, LFirst, LStep: Integer;
  LObject: TObject;
begin
  Result := nil;
  LEnemy := AAI.EnemyOf;
  LClip := AGame.GetClip;
  if not Assigned(LEnemy) or not Assigned(LClip) then
    Exit;
  LEntities := TList<TObject>.Create;
  try
    LCount := LClip.EntitiesTouchingBounds(ABox.Translate(AAI.GetPhysics.GetOrigin), ANY_CONTENTS, LEntities,
      D3_MAX_GENTITIES);
    LFirst := AGame.RandomInt(LCount);
    for LStep := 0 to LCount - 1 do
    begin
      LObject := LEntities[(LFirst + LStep) mod LCount];
      if (LObject is TD3Entity) and IsThrowable(AAI, AGame, TD3Entity(LObject), ASpeed, AMinDistance, AOffset) then
        Exit(TD3Entity(LObject));
    end;
  finally
    LEntities.Free;
  end;
end;

class procedure TD3AIVagaryEvents.ThrowObjectAtEnemy(const AAI: TD3AI; const AGame: TD3GameLocal;
  const AObject: TD3Entity; const ASpeed: Single);
var
  LEnemy: TD3Entity;
  LVelocity: TIdVec3;
begin
  // the object may be gone while the script lifts it (the original dereferences it); only moveables are chosen
  if not (AObject is TD3Moveable) then
    Exit;
  LEnemy := AAI.EnemyOf;
  if Assigned(LEnemy) then
    // the direction is the answer also when there is no free trajectory
    PredictThrow(AGame, AObject, LEnemy, AObject.GetPhysics.GetOrigin, TargetPosition(AAI), ASpeed, LVelocity)
  else
    LVelocity := AAI.ViewAxis.Rows[0] * TD3ActorShooter.GravityAxis(TD3ActorEyes.GravityNormal(AAI));
  TD3Moveable(AObject).Body.SetLinearVelocity(LVelocity * ASpeed);
  TD3Moveable(AObject).EnableDamage(True, THROW_DAMAGE_SECONDS);
end;

end.
