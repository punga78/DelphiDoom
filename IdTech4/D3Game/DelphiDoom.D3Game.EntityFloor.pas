{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idEntity::GetFloorPos                     }
{                                                                              }
{  Port of Doom 3 (id Software): game\Entity.cpp (idEntity::GetFloorPos) with  }
{  physics\Physics_Actor.cpp (idPhysics_Actor::ClipTranslation without a      }
{  model).                                                                     }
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
unit DelphiDoom.D3Game.EntityFloor;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   idEntity::GetFloorPos of an entity with the physics of an actor: the origin if the physics has ground
  ///   contacts (the ones it found in its last evaluation), else the end of the translation of its clip model along
  ///   the gravity, with the clip mask of the physics
  /// </summary>
  TD3EntityFloor = class
  public
    /// <summary>
    ///   True with the floor in <c>AFloorPos</c>; false with the origin if nothing is hit within
    ///   <c>AMaxDistance</c>. <c>AClip</c> is gameLocal.clip; <c>AGravityNormal</c> and <c>AClipMask</c> are the
    ///   ones of the physics. Without a clip or a clip model the translation hits nothing (a departure: the original
    ///   would clear the trace to zero).
    /// </summary>
    class function GetFloorPos(const AClip: TD3Clip; const AEntity: TD3Entity; const AGravityNormal: TIdVec3;
      const AClipMask: Integer; const AMaxDistance: Single; out AFloorPos: TIdVec3): Boolean; static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Vec3, DelphiDoom.Collision.Types, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.Physics.Intf;

class function TD3EntityFloor.GetFloorPos(const AClip: TD3Clip; const AEntity: TD3Entity;
  const AGravityNormal: TIdVec3; const AClipMask: Integer; const AMaxDistance: Single; out AFloorPos: TIdVec3): Boolean;
var
  LPhysics: ID3Physics;
  LGround: ID3GroundContacts;
  LModel: TD3ClipModel;
  LStart: TIdVec3;
  LTrace: TCollisionTrace;
begin
  LPhysics := AEntity.GetPhysics;
  AFloorPos := LPhysics.GetOrigin;
  if Supports(LPhysics, ID3GroundContacts, LGround) and LGround.HasGroundContacts then
    Exit(True);
  LTrace := Default(TCollisionTrace);
  LTrace.Fraction := 1.0;
  LModel := nil;
  if LPhysics.GetNumClipModels > 0 then
    LModel := LPhysics.GetClipModel;
  // idPhysics_Actor::ClipTranslation: from the origin of the clip model, with its axis
  if Assigned(AClip) and Assigned(LModel) then
  begin
    LStart := TD3ClipConvert.ToId(LModel.Origin);
    AClip.Translation(LTrace, LModel.Origin, TD3ClipConvert.ToGeo(LStart + AGravityNormal * AMaxDistance), LModel,
      LModel.Axis, AClipMask, AEntity);
  end;
  // without a clip (the rigs of the tests) nothing is hit: idPhysics_Base::ClipTranslation would give a trace
  // cleared to zero, that is the floor at the null vector
  Result := LTrace.Fraction < 1.0;
  if Result then
    AFloorPos := TD3ClipConvert.ToId(LTrace.EndPos);
end;

end.
