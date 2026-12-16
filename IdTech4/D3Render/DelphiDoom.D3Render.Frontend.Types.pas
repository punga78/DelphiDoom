{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the types of the frontend                 }
{                                                                              }
{  Port of the parts of idMaterial, modelSurface_t, drawSurf_t, viewLight_t    }
{  and viewDef_t (Material.h, Model.h, tr_local.h) that the frontend of the    }
{  renderer decides on, without vertices, registers and caches, of the Doom 3  }
{  GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media   }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Frontend.Types;

{$I DelphiDoom.D3Render.inc}
{$SCOPEDENUMS ON}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Bounds, DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Geometry.Types, DelphiDoom.D3Render.TriSurface.Intf;

const
  /// <summary>The material of a point light without a shader (R_DeriveLightData)</summary>
  D3_DEFAULT_POINT_LIGHT = 'lights/defaultPointLight';
  /// <summary>The material of a projected light without a shader</summary>
  D3_DEFAULT_PROJECTED_LIGHT = 'lights/defaultProjectedLight';
  /// <summary>The sort of an opaque surface (SS_OPAQUE)</summary>
  D3_SS_OPAQUE = 0;
  /// <summary>The handle of the world space: a draw surface without an entity (the prelight shadows)</summary>
  D3_WORLD_SPACE = -1;

type
  /// <summary>materialCoverage_t: what the surface hides behind it</summary>
  TD3MaterialCoverage = (Bad, Opaque, Perforated, Translucent);

  /// <summary>The flags and the sort of a material, as the frontend reads them (idMaterial)</summary>
  TD3MaterialInfo = record
    /// <summary>The name of the material</summary>
    Name: AnsiString;
    /// <summary>GetSort: the order of the ambient surfaces (SS_*)</summary>
    Sort: Single;
    Coverage: TD3MaterialCoverage;
    /// <summary>IsDrawn: the material has stages or a gui</summary>
    IsDrawn: Boolean;
    /// <summary>ReceivesLighting: it has diffuse, bump or specular stages</summary>
    ReceivesLighting: Boolean;
    SurfaceCastsShadow: Boolean;
    /// <summary>TestMaterialFlag(MF_NOSELFSHADOW)</summary>
    NoSelfShadow: Boolean;
    /// <summary>A surface is only lit by lights of the same spectrum ("invisible ink")</summary>
    Spectrum: Integer;
    /// <summary>LightCastsShadows (for a light material)</summary>
    LightCastsShadows: Boolean;
    IsFogLight: Boolean;
    IsBlendLight: Boolean;
    /// <summary>TestMaterialFlag(MF_NOPORTALFOG): a fog light that may not close the portals it encloses</summary>
    NoPortalFog: Boolean;
    /// <summary>ReceivesLightingOnBackSides: MF_NOSELFSHADOW or MF_NOSHADOWS (the light keeps the back faces)</summary>
    ReceivesLightingOnBackSides: Boolean;
    /// <summary>LightEffectsBackSides (for a light material): a fog, ambient or blend light</summary>
    LightEffectsBackSides: Boolean;
    /// <summary>
    ///   ShouldCreateBackSides: a two sided material that is lit; the static models get a reversed copy of every
    ///   surface with it (idRenderModelStatic::FinishSurfaces)
    /// </summary>
    ShouldCreateBackSides: Boolean;
    /// <summary>Deform: the material deforms its surfaces (a custom shader then maps them to nothing)</summary>
    HasDeform: Boolean;
  end;

  /// <summary>
  ///   A surface of a model as the frontend decides on it: the name of its material, the bounds of its vertices in
  ///   the space of the model, the number of indexes (0: nothing to draw) and whether it has silhouette edges (a
  ///   surface without them casts no shadow volume)
  /// </summary>
  TD3ModelSurface = record
    MaterialName: AnsiString;
    Bounds: TGeoBounds;
    NumIndexes: Integer;
    HasSilEdges: Boolean;
  end;

  /// <summary>dynamicModel_t: static, made once until the entity changes, or made again at every frame</summary>
  TD3DynamicModelKind = (StaticModel, CachedModel, ContinuousModel);

  /// <summary>
  ///   The light surface of a surface interaction: none, to be made when the ambient surface is in view
  ///   (LIGHT_TRIS_DEFERRED) or made
  /// </summary>
  TD3LightTrisState = (NoLightTris, DeferredLightTris, CreatedLightTris);

  /// <summary>The state of the frustum of the shadow of an interaction (frustumState)</summary>
  TD3InteractionFrustumState = (FrustumUninitialized, FrustumInvalid, FrustumValid, FrustumValidAreas);

  /// <summary>
  ///   A draw surface (drawSurf_t without the geometry and the registers): the entity it belongs to
  ///   (D3_WORLD_SPACE for a prelight shadow), the index of the surface in the model of the entity, the material
  ///   (empty for a shadow), the sort (ambient surfaces only), the scissor and, for a shadow, whether the view may
  ///   be inside the shadow volume (DSF_VIEW_INSIDE_SHADOW)
  /// </summary>
  TD3DrawSurf = record
    EntityHandle: Integer;
    SurfaceIndex: Integer;
    MaterialName: AnsiString;
    Sort: Single;
    ScissorRect: TD3ScreenRect;
    ViewInsideShadow: Boolean;
    /// <summary>
    ///   The surface has its triangles (a model with geometry): Ambient, then LightTris for a light surface or
    ///   ShadowVolume for a shadow; false when the frontend decided without them
    /// </summary>
    HasGeometry: Boolean;
    /// <summary>The triangles of the surface (the vertexes of a light surface and of a turbo shadow)</summary>
    Ambient: ID3TriSurface;
    /// <summary>The lit triangles (R_CreateLightTris), for a light surface</summary>
    LightTris: TD3LightTriangles;
    /// <summary>The shadow volume, for a shadow (also the prelight shadows, which have it from the file)</summary>
    ShadowVolume: TD3ShadowVolume;
  end;

  /// <summary>
  ///   A light of a view after the frontend (viewLight_t): its scissor, whether the eye is inside it and sees its
  ///   origin, and the five lists of surfaces it draws, each in the order of the original (the last linked first)
  /// </summary>
  TD3SceneLight = record
    Handle: Integer;
    ScissorRect: TD3ScreenRect;
    ViewInsideLight: Boolean;
    ViewSeesGlobalLightOrigin: Boolean;
    /// <summary>A projected light (its volume is the polytope of its projection)</summary>
    ProjectedLight: Boolean;
    /// <summary>The material of the light is a fog light or a blend light (no light vectors, no shadows)</summary>
    FogLight, BlendLight: Boolean;
    /// <summary>The far plane of the volume (fogPlane = frustum[5]): where a fog light is drawn up to</summary>
    FogPlane: TGeoPlane;
    /// <summary>The triangles of the volume (frustumTris), which a fog light draws: vertices and indexes</summary>
    FrustumVerts: TArray<TGeoVec3>;
    FrustumIndexes: TArray<Integer>;
    /// <summary>Lit surfaces of materials with MF_NOSELFSHADOW, for a light that casts shadows</summary>
    LocalInteractions: TArray<TD3DrawSurf>;
    /// <summary>The other lit opaque and perforated surfaces</summary>
    GlobalInteractions: TArray<TD3DrawSurf>;
    /// <summary>Lit translucent surfaces</summary>
    TranslucentInteractions: TArray<TD3DrawSurf>;
    /// <summary>Shadows of surfaces with MF_NOSELFSHADOW</summary>
    LocalShadows: TArray<TD3DrawSurf>;
    /// <summary>The other shadows, the prelight shadow of the static world first linked</summary>
    GlobalShadows: TArray<TD3DrawSurf>;
  end;

  /// <summary>
  ///   What the frontend makes of a view (viewDef_t ready for the backend): the result of the portal flow, the
  ///   entities of the view (viewEntitys: those seen and those that only cast shadows) and the lights (viewLights),
  ///   both in the order of the original lists (the last added first), the ambient surfaces sorted for drawing and
  ///   the counters of the entities with surfaces in view and of those kept only for shadows
  /// </summary>
  TD3SceneResult = record
    View: TD3ViewResult;
    ViewEntities: TArray<TD3ViewDef>;
    ViewLights: TArray<TD3SceneLight>;
    DrawSurfs: TArray<TD3DrawSurf>;
    NumVisibleEntities: Integer;
    NumShadowEntities: Integer;
  end;

implementation

end.
