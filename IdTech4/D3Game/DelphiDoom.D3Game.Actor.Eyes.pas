{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the eyes of the actors and of the player  }
{                                                                              }
{  Port of Doom 3 (id Software): game\Actor.cpp (the eye height of            }
{  idActor::SetupBody, idActor::EyeOffset, idActor::GetEyePosition) and       }
{  game\Player.cpp (idPlayer::GetEyePosition). The eyes of the idle animation  }
{  of SetupBody are not ported: without eye_height the eyes are 6 below the   }
{  top of the box, as the original does without an eye joint.                 }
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
unit DelphiDoom.D3Game.Actor.Eyes;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   Where an actor or the player has its eyes: <c>eyeOffset.z</c>, the gravity normal of its physics and the eye
  ///   position that the sight and the aim of the AIs use
  /// </summary>
  TD3ActorEyes = class sealed
  public
    /// <summary>
    ///   eyeOffset.z: the player's eye height of its view (pm_normalviewheight, crouched, dead); an actor's
    ///   <c>eye_height</c>, else 6 below the top of its box; 0 for another entity
    /// </summary>
    class function EyeHeight(const AEntity: TD3Entity): Single; static;
    /// <summary>GetPhysics()->GetGravityNormal(): that of the monster physics, else straight down</summary>
    class function GravityNormal(const AEntity: TD3Entity): TIdVec3; static;
    /// <summary>idActor::EyeOffset: the gravity normal times <c>-eyeOffset.z</c></summary>
    class function EyeOffset(const AEntity: TD3Entity): TIdVec3; static;
    /// <summary>idActor::GetEyePosition (idPlayer::GetEyePosition for the player): the origin plus the offset</summary>
    class function EyePosition(const AEntity: TD3Entity): TIdVec3; static;
  end;

implementation

uses
  DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Actor, DelphiDoom.D3Game.Player,
  DelphiDoom.D3Game.Physics.Monster;

const
  SEyeHeightKey = 'eye_height';
  // idActor::SetupBody: the eyes below the top of the box when there is no eye joint
  EYE_BELOW_TOP: Single = 6.0;

class function TD3ActorEyes.EyeHeight(const AEntity: TD3Entity): Single;
var
  LModel: TD3ClipModel;
begin
  Result := 0;
  if AEntity is TD3Player then
    Exit(TD3Player(AEntity).View.Bob.EyeHeight);
  if not (AEntity is TD3Actor) then
    Exit;
  if AEntity.SpawnArgs.GetFloat(SEyeHeightKey, '0', Result) then
    Exit;
  Result := 0;
  if AEntity.GetPhysics.GetNumClipModels = 0 then
    Exit;
  LModel := AEntity.GetPhysics.GetClipModel;
  if Assigned(LModel) then
    Result := LModel.Bounds.Maxs.Z - EYE_BELOW_TOP;
end;

class function TD3ActorEyes.GravityNormal(const AEntity: TD3Entity): TIdVec3;
var
  LPhysics: TObject;
begin
  LPhysics := AEntity.GetPhysics as TObject;
  if LPhysics is TD3PhysicsMonster then
    Result := TD3PhysicsMonster(LPhysics).GetGravityNormal
  else
    Result := TIdVec3.Create(0, 0, -1);
end;

class function TD3ActorEyes.EyeOffset(const AEntity: TD3Entity): TIdVec3;
begin
  Result := GravityNormal(AEntity) * -EyeHeight(AEntity);
end;

class function TD3ActorEyes.EyePosition(const AEntity: TD3Entity): TIdVec3;
begin
  Result := AEntity.GetPhysics.GetOrigin + EyeOffset(AEntity);
end;

end.
