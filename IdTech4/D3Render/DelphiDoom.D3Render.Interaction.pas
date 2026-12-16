{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - an interaction of a light and an entity   }
{                                                                              }
{  Port of the state of idInteraction and surfaceInteraction_t                 }
{  (Interaction.h, Interaction.cpp: FreeSurfaces, IsEmpty, IsDeferred,         }
{  HasShadows) of the Doom 3 GPL Source Code, without the triangles of the     }
{  light and shadow surfaces. Copyright (C) 1999-2011 id Software LLC, a       }
{  ZeniMax Media company. This unit is derived from the Doom 3 GPL source      }
{  code and is therefore available under the GNU General Public License,       }
{  version 3 or (at your option) any later version, with the additional terms  }
{  of the Doom 3 Source Code License (Reference\doom3\COPYING.txt:             }
{  preservation of legal notices and trademarks, no use of the licensors'      }
{  names for publicity, warranty disclaimer). The repository as a whole is     }
{  GPL v2 or later.                                                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Interaction;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Bounds, DelphiDoom.Geometry.Frustum, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Geometry.Types, DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Render.Material.Intf, DelphiDoom.D3Render.EntityDef, DelphiDoom.D3Render.LightDef;

type
  /// <summary>
  ///   A light and an entity that share an area (idInteraction). <c>NumSurfaces</c> is -1 while the surfaces have
  ///   not been checked, 0 when they do not interact. The interaction is linked in the chain of its entity and in
  ///   the chain of its light; the table of the world owns it and keeps the chains (the links are public fields for
  ///   the table, as the members of the original)
  /// </summary>
  TD3Interaction = class
  public
    type
      /// <summary>
      ///   What the interaction decided for one surface of the model (surfaceInteraction_t without the triangles):
      ///   whether the surface touches the light (<c>HasAmbient</c>, ambientTris), its material, its light surface
      ///   and whether it casts a shadow volume (<c>HasShadow</c>, shadowTris; <c>StaticShadow</c> for the exactly
      ///   culled path of the large models). <c>Bounds</c> are those of the surface, which stand for the bounds of
      ///   the light triangles (the original keeps only the triangles that face the light)
      /// </summary>
      TSurface = record
        HasAmbient: Boolean;
        Material: ID3RenderMaterial;
        Bounds: TGeoBounds;
        LightTris: TD3LightTrisState;
        HasShadow: Boolean;
        StaticShadow: Boolean;
        /// <summary>The triangles of the surface (ambientTris); nil: the surface is decided on without them</summary>
        Ambient: ID3TriSurface;
        /// <summary>
        ///   The facing and cull bits of the surface for the light, kept while the light triangles are deferred
        ///   (the shadow may have changed the facing)
        /// </summary>
        CullInfo: TD3CullInfo;
        /// <summary>The light triangles, when LightTris is CreatedLightTris and the surface has its triangles</summary>
        LightTriangles: TD3LightTriangles;
        /// <summary>The shadow volume, when HasShadow and the surface has its triangles</summary>
        ShadowVolume: TD3ShadowVolume;
      end;
  strict private
    FEntity: TD3RenderEntityLocal;
    FLight: TD3RenderLightLocal;
  public
    /// <summary>numSurfaces: -1 untested, 0 empty</summary>
    NumSurfaces: Integer;
    /// <summary>One for each surface of the model, NumSurfaces of them</summary>
    Surfaces: TArray<TSurface>;
    /// <summary>The next interaction of the entity (entityNext)</summary>
    EntityNext: TD3Interaction;
    /// <summary>entityPrev</summary>
    EntityPrev: TD3Interaction;
    /// <summary>The next interaction of the light (lightNext)</summary>
    LightNext: TD3Interaction;
    /// <summary>lightPrev</summary>
    LightPrev: TD3Interaction;
    /// <summary>The frame of the dynamic model the surfaces were made from</summary>
    DynamicModelFrameCount: Integer;
    /// <summary>frustumState</summary>
    FrustumState: TD3InteractionFrustumState;
    /// <summary>The frustum from the light through the entity, constrained to the light</summary>
    Frustum: TGeoFrustum;
    /// <summary>The areas the frustum touches (frustumAreas), the head of the list first</summary>
    FrustumAreas: TArray<Integer>;
    /// <summary>A new interaction, untested (AllocAndLink without the links)</summary>
    constructor Create(const AEntity: TD3RenderEntityLocal; const ALight: TD3RenderLightLocal);
    /// <summary>The entity (entityDef)</summary>
    property Entity: TD3RenderEntityLocal read FEntity;
    /// <summary>The light (lightDef)</summary>
    property Light: TD3RenderLightLocal read FLight;
    /// <summary>The light and the entity do not interact</summary>
    function IsEmpty: Boolean;
    /// <summary>The surfaces have not been checked yet</summary>
    function IsDeferred: Boolean;
    /// <summary>
    ///   HasShadows: the light casts shadows (its parameters and its material) and the entity is not noShadow
    /// </summary>
    function HasShadows: Boolean;
    /// <summary>FreeSurfaces: the surfaces go, the interaction stays linked and is checked again (-1)</summary>
    procedure FreeSurfaces;
  end;

implementation

{ TD3Interaction }

constructor TD3Interaction.Create(const AEntity: TD3RenderEntityLocal; const ALight: TD3RenderLightLocal);
begin
  inherited Create;
  FEntity := AEntity;
  FLight := ALight;
  // not checked yet
  NumSurfaces := -1;
  FrustumState := TD3InteractionFrustumState.FrustumUninitialized;
end;

function TD3Interaction.IsEmpty: Boolean;
begin
  Result := NumSurfaces = 0;
end;

function TD3Interaction.IsDeferred: Boolean;
begin
  Result := NumSurfaces = -1;
end;

function TD3Interaction.HasShadows: Boolean;
begin
  Result := not FLight.Parms.NoShadows and not FEntity.Parms.NoShadow and FLight.LightCastsShadows;
end;

procedure TD3Interaction.FreeSurfaces;
begin
  Surfaces := nil;
  NumSurfaces := -1;
end;

end.
