{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the clip queries of a physics that idPush }
{  moves                                                                       }
{                                                                              }
{  Port of Doom 3 (id Software): game\physics\Physics_Actor.cpp and            }
{  Physics_RigidBody.cpp (ClipTranslation, ClipRotation: the same body in the  }
{  two classes), on the clip of the game.                                      }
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
unit DelphiDoom.D3Game.PushClip;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Rotation, DelphiDoom.Collision.Types, DelphiDoom.D3Game.Clip,
  DelphiDoom.D3Game.ClipModel, DelphiDoom.D3Game.Push.Intf;

type
  /// <summary>
  ///   ClipTranslation and ClipRotation of idPhysics_Actor and idPhysics_RigidBody: the clip model of the physics swept
  ///   against the clip model of the pusher only, or against everything but its own entity
  /// </summary>
  TD3PushClip = class sealed
  public
    /// <summary>
    ///   idPhysics_Actor::ClipTranslation: <c>AOwn</c> moved by <c>ATranslation</c> from where it is linked, against
    ///   <c>AModel</c> (the pusher) or, if nil, against the clip with <c>ASelf</c> skipped
    /// </summary>
    class procedure Translation(var AResults: TCollisionTrace; const AClip: TD3Clip; const AOwn: TD3ClipModel;
      const AClipMask: Integer; const ASelf: TObject; const ATranslation: TIdVec3;
      const AModel: ID3PushClipModel); static;
    /// <summary>idPhysics_Actor::ClipRotation, as Translation</summary>
    class procedure Rotation(var AResults: TCollisionTrace; const AClip: TD3Clip; const AOwn: TD3ClipModel;
      const AClipMask: Integer; const ASelf: TObject; const ARotation: TIdRotation;
      const AModel: ID3PushClipModel); static;
  end;

implementation

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.D3Game.ClipConvert;

class procedure TD3PushClip.Translation(var AResults: TCollisionTrace; const AClip: TD3Clip;
  const AOwn: TD3ClipModel; const AClipMask: Integer; const ASelf: TObject; const ATranslation: TIdVec3;
  const AModel: ID3PushClipModel);
var
  LOther: TD3ClipModel;
  LStart, LEnd: TGeoVec3;
begin
  LStart := AOwn.Origin;
  LEnd := TD3ClipConvert.ToGeo(TD3ClipConvert.ToId(LStart) + ATranslation);
  if Assigned(AModel) and Assigned(AModel.GetClipModel) then
  begin
    LOther := AModel.GetClipModel;
    AClip.TranslationModel(AResults, LStart, LEnd, AOwn, AOwn.Axis, AClipMask, LOther.Handle, LOther.Origin,
      LOther.Axis);
  end
  else
    AClip.Translation(AResults, LStart, LEnd, AOwn, AOwn.Axis, AClipMask, ASelf);
end;

class procedure TD3PushClip.Rotation(var AResults: TCollisionTrace; const AClip: TD3Clip; const AOwn: TD3ClipModel;
  const AClipMask: Integer; const ASelf: TObject; const ARotation: TIdRotation; const AModel: ID3PushClipModel);
var
  LOther: TD3ClipModel;
begin
  if Assigned(AModel) and Assigned(AModel.GetClipModel) then
  begin
    LOther := AModel.GetClipModel;
    AClip.RotationModel(AResults, AOwn.Origin, ARotation, AOwn, AOwn.Axis, AClipMask, LOther.Handle, LOther.Origin,
      LOther.Axis);
  end
  else
    AClip.Rotation(AResults, AOwn.Origin, ARotation, AOwn, AOwn.Axis, AClipMask, ASelf);
end;

end.
