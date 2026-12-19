{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the combat model of an actor              }
{                                                                              }
{  Port of Doom 3 (id Software): game\Actor.cpp and game\AFEntity.cpp          }
{  (combatModel, SetCombatModel, LinkCombat, UnlinkCombat of idActor and       }
{  idAFAttachment) and game\physics\Clip.cpp (idClipModel( renderModelHandle   }
{  ), LoadModel( renderModelHandle ), Link with a render model).               }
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
unit DelphiDoom.D3Game.CombatModel;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Mat3, DelphiDoom.Geometry.Bounds, DelphiDoom.Collision.Intf,
  DelphiDoom.D3Game.Clip, DelphiDoom.D3Game.ClipModel;

type
  /// <summary>
  ///   combatModel: the clip model of an entity made from its render model (contents <c>CONTENTS_RENDERMODEL</c>, id 0):
  ///   the projectiles and the shots, whose masks have <c>CONTENTS_RENDERMODEL</c>, hit the triangles of the entity
  ///   definition. The entity owns it; freed with the entity (unlinked from the clip first).
  /// </summary>
  TD3CombatModel = class
  strict private
    FModel: TD3ClipModel;
  public
    /// <summary>new idClipModel( modelDefHandle ) before the entity is presented: no handle yet</summary>
    constructor Create(const AManager: ICollisionModelManager);
    /// <summary>Unlinks and frees the clip model</summary>
    destructor Destroy; override;
    /// <summary>
    ///   LoadModel( modelDefHandle ) and Link( clip, entity, 0, renderEntity.origin, renderEntity.axis,
    ///   modelDefHandle ): the bounds are those of the render entity; the owner is the body of an attachment (nil for
    ///   the actor itself)
    /// </summary>
    procedure Link(const AClip: TD3Clip; const AEntity, AOwner: TObject; const AHandle: Integer;
      const AOrigin: TGeoVec3; const AAxis: TGeoMat3; const ABounds: TGeoBounds);
    /// <summary>UnlinkCombat</summary>
    procedure Unlink;
    /// <summary>The clip model (owned)</summary>
    property ClipModel: TD3ClipModel read FModel;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Collision.Types;

constructor TD3CombatModel.Create(const AManager: ICollisionModelManager);
begin
  inherited Create;
  FModel := TD3ClipModel.Create(AManager);
  FModel.Contents := CONTENTS_RENDERMODEL;
  FModel.LoadRenderModel(-1, Default(TGeoBounds));
end;

destructor TD3CombatModel.Destroy;
begin
  FreeAndNil(FModel);
  inherited Destroy;
end;

procedure TD3CombatModel.Link(const AClip: TD3Clip; const AEntity, AOwner: TObject; const AHandle: Integer;
  const AOrigin: TGeoVec3; const AAxis: TGeoMat3; const ABounds: TGeoBounds);
begin
  FModel.Unlink;
  FModel.LoadRenderModel(AHandle, ABounds);
  FModel.Owner := AOwner;
  AClip.Link(FModel, AEntity, 0, AOrigin, AAxis);
end;

procedure TD3CombatModel.Unlink;
begin
  FModel.Unlink;
end;

end.
