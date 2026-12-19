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
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Mat3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Bounds,
  DelphiDoom.D3Render.ScreenRect,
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

  /// <summary>The sort of a mirror material (SS_SUBVIEW)</summary>
  D3_SS_SUBVIEW = -3;

type
  /// <summary>materialCoverage_t: what the surface hides behind it</summary>
  TD3MaterialCoverage = (Bad, Opaque, Perforated, Translucent);

  /// <summary>
  ///   The view a subview stage renders (dynamicidImage_t without DI_STATIC, DI_SCRATCH and DI_CUBE_RENDER, which make
  ///   no view): DI_REMOTE_RENDER, DI_MIRROR_RENDER, DI_XRAY_RENDER; MirrorSurface is the mirror of a material with
  ///   SS_SUBVIEW (R_MirrorViewBySurface without a stage)
  /// </summary>
  TD3SubviewKind = (RemoteRender, MirrorRender, XRayRender, MirrorSurface);

  /// <summary>
  ///   A stage that renders a view (textureStage_t of a remoteRenderMap, mirrorRenderMap or xrayRenderMap): the
  ///   kind, the index of the stage in the material and the size of its image (width and height of the map; 0 when
  ///   not known: the view keeps the size of the crop it is in)
  /// </summary>
  TD3SubviewStage = record
    Kind: TD3SubviewKind;
    StageIndex: Integer;
    Width, Height: Integer;
    /// <summary>A stage of the kind, with the size of its image</summary>
    class function Make(const AKind: TD3SubviewKind; const AStageIndex, AWidth, AHeight: Integer): TD3SubviewStage;
      static;
  end;

  /// <summary>
  ///   A surface a view is made through (subviewSurface: the geometry and the entity): the entity, the surface (the
  ///   block for a decal) and whether it is a decal block
  /// </summary>
  TD3SubviewSurfaceKey = record
    EntityHandle: Integer;
    SurfaceIndex: Integer;
    IsDecal: Boolean;
  end;

  /// <summary>A vertex of a decal (idDrawVert as the decal fills it: position, texture coordinates, color)</summary>
  TD3DecalVertex = record
    Xyz: TGeoVec3;
    S, T: Single;
    Color: array[0..3] of Byte;
  end;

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
    /// <summary>
    ///   UseUnsmoothedTangents (ninth slice): the tangents of a deformed surface come from the dominant triangle of
    ///   each vertex (R_BuildDeformInfo makes them on the reference pose)
    /// </summary>
    UseUnsmoothedTangents: Boolean;
    /// <summary>Deform: the material deforms its surfaces (a custom shader then maps them to nothing)</summary>
    HasDeform: Boolean;
    /// <summary>
    ///   AllowOverlays: decals and overlays may be put on surfaces of this material (seventh slice: false for a
    ///   material that is not drawn, a translucent one or one with MF_NOOVERLAYS)
    /// </summary>
    AllowOverlays: Boolean;
    /// <summary>GetEntityGui: 1 .. 3 draws the gui of the entity with that number (guisurf entity .. entity3)</summary>
    EntityGui: Integer;
    /// <summary>GlobalGui: the material names a gui of its own (guisurf with a file name)</summary>
    HasGlobalGui: Boolean;
    /// <summary>The name of the global gui (GlobalGui of a material with HasGlobalGui)</summary>
    GlobalGuiName: AnsiString;
    /// <summary>
    ///   HasSubview: the sort is SS_SUBVIEW (a mirror) or a stage renders a dynamic image (remote camera, mirror or
    ///   xray render map)
    /// </summary>
    HasSubview: Boolean;
    /// <summary>Every stage that renders a view (its dynamic image and size), in the order of the stages</summary>
    SubviewStages: TArray<TD3SubviewStage>;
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
    /// <summary>
    ///   A decal surface of the entity (idRenderModelDecal::AddDecalDrawSurf, seventh slice): SurfaceIndex is the
    ///   number of the decal in the chain of the entity, the triangles are those below with the colors of the time
    ///   of the view
    /// </summary>
    IsDecal: Boolean;
    DecalVerts: TArray<TD3DecalVertex>;
    DecalIndexes: TArray<Integer>;
    /// <summary>
    ///   shaderRegisters (ninth slice): the registers of the material evaluated for this surface (R_AddDrawSurf for
    ///   an ambient or decal surface, R_LinkLightSurf for a light surface): the parameters of the entity (or those
    ///   of its reference shader), the time and the globals of the view; empty for a material with no registers
    ///   (and for the shadows, which have no material)
    /// </summary>
    ShaderRegisters: TArray<Single>;
  end;

  /// <summary>
  ///   A gui drawn on a surface of the view (the gui part of R_AddDrawSurf, seventh slice, without drawing it): the
  ///   draw surface (its index in the order of R_AddDrawSurf, before the sort), the gui of the entity (1 .. 3) or 0
  ///   for the global gui of the material, its name, and the bounds of the visible triangles in normalized device
  ///   coordinates (R_PreciseCullSurface)
  /// </summary>
  TD3GuiSurface = record
    EntityHandle: Integer;
    SurfaceIndex: Integer;
    MaterialName: AnsiString;
    EntityGui: Integer;
    GuiName: AnsiString;
    NdcBounds: TGeoBounds;
  end;

  /// <summary>
  ///   A view that a surface of the view needs (R_GenerateSurfaceSubview, seventh slice, decided and not rendered):
  ///   the surface, the kind of view, the scissor cropped by the precise cull and, for a mirror, the mirrored eye,
  ///   axis, clip plane and the origin the portal flow starts from (initialViewAreaOrigin); a remote view has the
  ///   camera of the entity (RemoteViewOrigin, RemoteViewAxis), when it has one
  /// </summary>
  TD3SubviewRequest = record
    EntityHandle: Integer;
    SurfaceIndex: Integer;
    MaterialName: AnsiString;
    Kind: TD3SubviewKind;
    ScissorRect: TD3ScreenRect;
    ViewOrigin: TGeoVec3;
    ViewAxis: TGeoMat3;
    ClipPlane: TGeoPlane;
    InitialViewAreaOrigin: TGeoVec3;
    /// <summary>The mirror flag of the subview (isMirror of the parent xor the subview's own)</summary>
    IsMirror: Boolean;
    /// <summary>
    ///   The view fields are set (false for a remote camera of an entity without remoteRenderView: the original then
    ///   makes no view; for a remote camera with one, the fields are those of the camera)
    /// </summary>
    HasView: Boolean;
    /// <summary>The surface the view is made through (the key of the superView chain)</summary>
    Surface: TD3SubviewSurfaceKey;
    /// <summary>For a stage: the stage (kind, index, size of the image); for MirrorSurface the kind only</summary>
    Stage: TD3SubviewStage;
    /// <summary>
    ///   The index of the view made for it in <c>TD3SceneResult.SubviewScenes</c> (eighth slice); -1 if none was made
    ///   (no view, the stage was already rendered in this frame, the viewport is empty)
    /// </summary>
    SceneIndex: Integer;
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
    /// <summary>
    ///   viewSeesShadowPlaneBits: the planes 5 of the shadow frustums that the eye is closer to than 32 units, when it
    ///   is outside the light (63 inside: never read then); the backend skips the caps of a static shadow with them
    /// </summary>
    ViewSeesShadowPlaneBits: Integer;
    /// <summary>
    ///   globalLightOrigin: where the shadows are projected from (the backend gives it to the shadow program)
    /// </summary>
    GlobalLightOrigin: TGeoVec3;
    /// <summary>A projected light (its volume is the polytope of its projection)</summary>
    ProjectedLight: Boolean;
    /// <summary>
    ///   The registers of the light material (vLight->shaderRegisters, ninth slice), with the colours below 0.001 of
    ///   the stages tested by R_AddLightSurfaces set to 0; empty for a material with no registers
    /// </summary>
    ShaderRegisters: TArray<Single>;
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
    /// <summary>The guis on the drawn surfaces, in the order of R_AddDrawSurf (seventh slice)</summary>
    GuiSurfaces: TArray<TD3GuiSurface>;
    /// <summary>The subviews the sorted surfaces need, in their order (R_GenerateSubViews, seventh slice)</summary>
    Subviews: TArray<TD3SubviewRequest>;
    /// <summary>
    ///   The views made for the subviews (R_RenderView of a subview, eighth slice), in the order they were made (the
    ///   draw command of each comes before the one of this view); each has its own subviews
    /// </summary>
    SubviewScenes: TArray<TD3SceneResult>;
    /// <summary>The view this result is of (eye, axis, viewport, scissor, subview, mirror, xray, clip plane)</summary>
    RenderView: TD3RenderView;
  end;

implementation

{ TD3SubviewStage }

class function TD3SubviewStage.Make(const AKind: TD3SubviewKind; const AStageIndex, AWidth,
  AHeight: Integer): TD3SubviewStage;
begin
  Result.Kind := AKind;
  Result.StageIndex := AStageIndex;
  Result.Width := AWidth;
  Result.Height := AHeight;
end;

end.
