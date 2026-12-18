{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the interactions of the lights of a view  }
{                                                                              }
{  Port of idRenderWorldLocal::CreateLightDefInteractions (tr_light.cpp) and   }
{  of idInteraction::CreateInteraction, AddActiveInteraction,                  }
{  CullInteractionByViewFrustum, CalcInteractionScissorRectangle and           }
{  R_PotentiallyInsideInfiniteShadow (Interaction.cpp) of the Doom 3 GPL       }
{  Source Code, with the light and shadow triangles of the surfaces that have  }
{  them. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.     }
{  This unit is derived from the Doom 3 GPL source code and is                 }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.InteractionBuilder;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Render.LightDef, DelphiDoom.D3Render.AreaRefs,
  DelphiDoom.D3Render.Interaction, DelphiDoom.D3Render.Interactions, DelphiDoom.D3Render.DynamicModels,
  DelphiDoom.D3Render.FrustumAreas, DelphiDoom.D3Render.FrontendView, DelphiDoom.D3Render.ViewLight,
  DelphiDoom.D3Render.Material.Intf, DelphiDoom.D3Render.Geometry.Types, DelphiDoom.D3Render.ShadowVolumeBuilder;

type
  /// <summary>
  ///   Makes the interactions a view needs and decides, for every visible interaction, which surfaces the light
  ///   draws and which cast a shadow, linking them in the lists of the view light.
  ///   <para>With the triangles of the surface (ID3RenderModelGeometry) the light surface is R_CreateLightTris and
  ///   the shadow R_CreateShadowVolume: the turbo volume of the kind given (the vertex program one by default) or,
  ///   for the models wider than 3000 units, the clipped static volume; a surface left without light triangles or
  ///   volume is dropped. Without triangles the light surface stands for the whole surface and the shadow for a
  ///   surface that casts shadows and has silhouette edges (the decision of the second slice). Cvars at
  ///   their defaults: r_useInteractionTable 1, r_useInteractionCulling 1, r_useInteractionScissors 2,
  ///   r_useShadowCulling 1, r_useOptimizedShadows 1, r_skipSuppress 0; noDynamicInteractions, skins and the
  ///   global shader override are not ported. It owns the work buffers of the static volumes.</para>
  /// </summary>
  TD3InteractionBuilder = class
  strict private
    FRefs: TD3AreaReferences;
    FInteractions: TD3InteractionTable;
    FMaterials: ID3RenderMaterials;
    FDynamicModels: TD3DynamicModels;
    FFrustumAreas: TD3FrustumAreaFlood;
    FTurboKind: TD3TurboShadowKind;
    FShadowVolumes: TD3ShadowVolumeBuilder;
    class function IncludeBackFaces(const AInteraction: TD3Interaction;
      const AMaterial: ID3RenderMaterial): Boolean; static;
    procedure CreateSurfaceShadow(const AInteraction: TD3Interaction; const AIndex: Integer);
    procedure CreateInteraction(const AView: TD3FrontendView; const AInteraction: TD3Interaction;
      const AModel: ID3RenderModel);
    function CullInteractionByViewFrustum(const AView: TD3FrontendView; const AInteraction: TD3Interaction): Boolean;
    function CalcInteractionScissorRectangle(const AView: TD3FrontendView; const AInteraction: TD3Interaction;
      const AViewLight: TD3ViewLight): TD3ScreenRect;
    function PotentiallyInsideInfiniteShadow(const AView: TD3FrontendView; const AOccluder: TGeoBounds;
      const ALocalView, ALocalLight: TGeoVec3): Boolean;
    class function LightBox(const ALight: TD3RenderLightLocal): TGeoBounds; static;
  public
    /// <summary>Over the references, the interactions, the materials and the dynamic models of the world</summary>
    constructor Create(const ARefs: TD3AreaReferences; const AInteractions: TD3InteractionTable;
      const AMaterials: ID3RenderMaterials; const ADynamicModels: TD3DynamicModels;
      const AFrustumAreas: TD3FrustumAreaFlood;
      const ATurboKind: TD3TurboShadowKind = TD3TurboShadowKind.VertexProgram);
    /// <summary>Frees the work buffers of the static shadows</summary>
    destructor Destroy; override;
    /// <summary>
    ///   CreateLightDefInteractions: an interaction for every entity in the areas of the light that is in view or
    ///   may cast a shadow in view; the entities that touch the light get a view entity (for the shadows)
    /// </summary>
    procedure CreateLightDefInteractions(const AView: TD3FrontendView; const ALight: TD3RenderLightLocal);
    /// <summary>AddActiveInteraction: the light and shadow surfaces of the interaction to its light</summary>
    procedure AddActiveInteraction(const AView: TD3FrontendView; const AInteraction: TD3Interaction);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Types, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Box,
  DelphiDoom.Geometry.Frustum,
  DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.ModelSurfaces.Intf, DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Render.ModelGeometry.Intf,
  DelphiDoom.D3Render.EntityDef, DelphiDoom.D3Render.ViewEntity, DelphiDoom.D3Render.Transform,
  DelphiDoom.D3Render.LightScissor, DelphiDoom.D3Render.LightTrisBuilder, DelphiDoom.D3Render.TurboShadowBuilder,
  DelphiDoom.D3Render.SkinRemap, DelphiDoom.D3Render.MaterialRegisters.Intf;

const
  // really large models, like outside terrain meshes, use the more exactly culled static shadow path
  STATIC_SHADOW_WIDTH = 3000;

{ TD3InteractionBuilder }

constructor TD3InteractionBuilder.Create(const ARefs: TD3AreaReferences; const AInteractions: TD3InteractionTable;
  const AMaterials: ID3RenderMaterials; const ADynamicModels: TD3DynamicModels;
  const AFrustumAreas: TD3FrustumAreaFlood; const ATurboKind: TD3TurboShadowKind);
begin
  inherited Create;
  FRefs := ARefs;
  FInteractions := AInteractions;
  FMaterials := AMaterials;
  FDynamicModels := ADynamicModels;
  FFrustumAreas := AFrustumAreas;
  FTurboKind := ATurboKind;
  FShadowVolumes := TD3ShadowVolumeBuilder.Create;
end;

destructor TD3InteractionBuilder.Destroy;
begin
  FShadowVolumes.Free;
  inherited Destroy;
end;

class function TD3InteractionBuilder.IncludeBackFaces(const AInteraction: TD3Interaction;
  const AMaterial: ID3RenderMaterial): Boolean;
begin
  // it is debatable if non-shadowing lights should light back faces. we aren't at the moment (r_lightAllBackFaces 0;
  // the entity flag noSelfShadow is not ported)
  Result := AInteraction.Light.LightShader.Info.LightEffectsBackSides or
    AMaterial.Info.ReceivesLightingOnBackSides or AInteraction.Entity.Parms.NoShadow;
end;

procedure TD3InteractionBuilder.CreateSurfaceShadow(const AInteraction: TD3Interaction; const AIndex: Integer);
var
  LTri: ID3TriSurface;
  LEntity: TD3RenderEntityLocal;
  LMade: Boolean;
begin
  LTri := AInteraction.Surfaces[AIndex].Ambient;
  LEntity := AInteraction.Entity;
  // R_CreateShadowVolume: r_shadows 1; the dynamic path uses the turbo shadows (r_useTurboShadow 1)
  if (Length(LTri.SilEdges) = 0) or (LTri.NumIndexes = 0) or (LTri.NumVerts = 0) then
    LMade := False
  else if AInteraction.Surfaces[AIndex].StaticShadow then
    LMade := FShadowVolumes.CreateShadowVolume(LEntity.ModelMatrix, LTri, AInteraction.Light,
      AInteraction.Surfaces[AIndex].CullInfo, AInteraction.Surfaces[AIndex].ShadowVolume)
  else
    LMade := TD3TurboShadowBuilder.CreateVolume(FTurboKind, LEntity.ModelMatrix, LTri, AInteraction.Light,
      AInteraction.Surfaces[AIndex].CullInfo, AInteraction.Surfaces[AIndex].ShadowVolume);
  AInteraction.Surfaces[AIndex].HasShadow := LMade;
  if not LMade then
    Exit;
  // if any surface is a shadow-casting perforated or translucent surface, or the base surface is suppressed in the
  // view (world weapon shadows) we can't use the external shadow optimizations because we can see through some of
  // the faces
  if (AInteraction.Surfaces[AIndex].Material.Info.Coverage <> TD3MaterialCoverage.Opaque) or
    (LEntity.Parms.SuppressSurfaceInViewId <> 0) then
  begin
    AInteraction.Surfaces[AIndex].ShadowVolume.NumShadowIndexesNoCaps :=
      Length(AInteraction.Surfaces[AIndex].ShadowVolume.Indexes);
    AInteraction.Surfaces[AIndex].ShadowVolume.NumShadowIndexesNoFrontCaps :=
      Length(AInteraction.Surfaces[AIndex].ShadowVolume.Indexes);
  end;
end;

class function TD3InteractionBuilder.LightBox(const ALight: TD3RenderLightLocal): TGeoBounds;
begin
  Result := ALight.FrustumBounds;
end;

procedure TD3InteractionBuilder.CreateLightDefInteractions(const AView: TD3FrontendView;
  const ALight: TD3RenderLightLocal);
var
  LAreaIndex: Integer;
  LEntity: TD3RenderEntityLocal;
  LInteraction: TD3Interaction;
  LPlanes: array[0..5] of TGeoPlane;
  LIndex: Integer;
begin
  for LIndex := 0 to 5 do
    LPlanes[LIndex] := ALight.FrustumPlanes[LIndex];
  // the references of the light are linked at the head: the last area added first
  for LAreaIndex := ALight.Areas.Count - 1 downto 0 do
  begin
    // check all the models in this area
    for LEntity in FRefs.EntitiesOf(ALight.Areas[LAreaIndex]) do
    begin
      // if the entity isn't viewed
      if LEntity.ViewCount <> AView.ViewCount then
      begin
        // if the light doesn't cast shadows, skip
        if not ALight.LightCastsShadows then
          Continue;
        // if we are suppressing its shadow in this view, skip
        if (LEntity.Parms.SuppressShadowInViewId <> 0) and
          (LEntity.Parms.SuppressShadowInViewId = AView.Setup.View.ViewId) then
          Continue;
        if (LEntity.Parms.SuppressShadowInLightId <> 0) and
          (LEntity.Parms.SuppressShadowInLightId = ALight.Parms.LightId) then
          Continue;
      end;

      // if any of the edef's interaction match this light, we don't need to consider it
      LInteraction := FInteractions.Find(ALight, LEntity);
      if Assigned(LInteraction) then
      begin
        // if this entity wasn't in view already, the scissor rect will be empty, so it will only be used for
        // shadow casting
        if not LInteraction.IsEmpty then
          AView.SetEntityDefViewEntity(LEntity);
        Continue;
      end;

      // create a new interaction, but don't do any work other than bbox to frustum culling
      LInteraction := FInteractions.AllocAndLink(LEntity, ALight);

      // do a check of the entity reference bounds against the light frustum
      if TD3Transform.CullLocalBox(LEntity.ReferenceBounds, LEntity.ModelMatrix, LPlanes, 6) then
      begin
        FInteractions.MakeEmpty(LInteraction);
        Continue;
      end;

      // we will do a more precise per-surface check when we are checking the entity
      AView.SetEntityDefViewEntity(LEntity);
    end;
  end;
end;

procedure TD3InteractionBuilder.CreateInteraction(const AView: TD3FrontendView; const AInteraction: TD3Interaction;
  const AModel: ID3RenderModel);
var
  LBounds: TGeoBounds;
  LStaticShadow, LGenerated: Boolean;
  LSurfaces: ID3RenderModelSurfaces;
  LPlanes: array[0..5] of TGeoPlane;
  LIndex: Integer;
  LSurface: TD3ModelSurface;
  LMaterial: ID3RenderMaterial;
  LInfo: TD3MaterialInfo;
  LEntity: TD3RenderEntityLocal;
  LLight: TD3RenderLightLocal;
  LGeometry: ID3RenderModelGeometry;
  LTri: ID3TriSurface;
  LHasSilEdges: Boolean;
begin
  LEntity := AInteraction.Entity;
  LLight := AInteraction.Light;
  for LIndex := 0 to 5 do
    LPlanes[LIndex] := LLight.FrustumPlanes[LIndex];

  LBounds := AModel.Bounds;
  // if it doesn't contact the light frustum, none of the surfaces will
  if TD3Transform.CullLocalBox(LBounds, LEntity.ModelMatrix, LPlanes, 6) then
  begin
    FInteractions.MakeEmpty(AInteraction);
    Exit;
  end;

  // really large models should use the more exactly culled static shadow path instead of the turbo shadow path
  LStaticShadow := LBounds.Maxs.X - LBounds.Mins.X > STATIC_SHADOW_WIDTH;

  // create slots for each of the model's surfaces
  if not Supports(AModel, ID3RenderModelSurfaces, LSurfaces) then
    LSurfaces := nil;
  if Assigned(LSurfaces) then
    AInteraction.NumSurfaces := LSurfaces.NumSurfaces
  else
    AInteraction.NumSurfaces := 0;
  SetLength(AInteraction.Surfaces, AInteraction.NumSurfaces);
  if not Supports(AModel, ID3RenderModelGeometry, LGeometry) then
    LGeometry := nil;

  LGenerated := False;
  // check each surface in the model
  for LIndex := 0 to AInteraction.NumSurfaces - 1 do
  begin
    LSurface := LSurfaces.Surface(LIndex);
    // determine the shader for this surface, possibly by skinning
    LMaterial := TD3SkinRemap.ShaderFor(FMaterials, LSurface.MaterialName, LEntity.Parms);
    if not Assigned(LMaterial) then
      Continue;
    LInfo := LMaterial.Info;

    // try to cull each surface
    if TD3Transform.CullLocalBox(LSurface.Bounds, LEntity.ModelMatrix, LPlanes, 6) then
      Continue;

    AInteraction.Surfaces[LIndex].Material := LMaterial;
    // save the ambient surface so we can reject light interactions when it isn't in view
    AInteraction.Surfaces[LIndex].HasAmbient := True;
    AInteraction.Surfaces[LIndex].Bounds := LSurface.Bounds;
    if Assigned(LGeometry) then
      AInteraction.Surfaces[LIndex].Ambient := LGeometry.SurfaceGeometry(LIndex);
    LTri := AInteraction.Surfaces[LIndex].Ambient;

    // "invisible ink" lights and shaders
    if LInfo.Spectrum <> LLight.LightShader.Info.Spectrum then
      Continue;

    // generate a lighted surface and add it
    if LInfo.ReceivesLighting then
    begin
      if not AView.SurfaceDrawn(AModel, LIndex) then
        // this will be calculated when the ambient surface is actually in view
        AInteraction.Surfaces[LIndex].LightTris := TD3LightTrisState.DeferredLightTris
      else if not Assigned(LTri) then
        AInteraction.Surfaces[LIndex].LightTris := TD3LightTrisState.CreatedLightTris
      else if TD3LightTrisBuilder.CreateLightTris(LEntity.ModelMatrix, LTri, LLight,
        IncludeBackFaces(AInteraction, LMaterial), AInteraction.Surfaces[LIndex].CullInfo,
        AInteraction.Surfaces[LIndex].LightTriangles) then
        AInteraction.Surfaces[LIndex].LightTris := TD3LightTrisState.CreatedLightTris;
      LGenerated := True;
    end;

    // if the interaction has shadows and this surface casts a shadow
    if Assigned(LTri) then
      LHasSilEdges := Length(LTri.SilEdges) > 0
    else
      LHasSilEdges := LSurface.HasSilEdges;
    if AInteraction.HasShadows and LInfo.SurfaceCastsShadow and LHasSilEdges then
    begin
      // if the light has an optimized shadow volume, don't create shadows for any models that are part of the
      // base areas
      if not Assigned(LLight.Parms.PrelightModel) or not AModel.IsStaticWorldModel then
      begin
        AInteraction.Surfaces[LIndex].StaticShadow := LStaticShadow;
        if Assigned(LTri) then
          // this is the only place during gameplay that a shadow volume is made
          CreateSurfaceShadow(AInteraction, LIndex)
        else
          AInteraction.Surfaces[LIndex].HasShadow := True;
        LGenerated := True;
      end;
    end;

    // free the cull information when it's no longer needed
    if AInteraction.Surfaces[LIndex].LightTris <> TD3LightTrisState.DeferredLightTris then
      AInteraction.Surfaces[LIndex].CullInfo.Clear;
  end;

  // if none of the surfaces generated anything, don't even bother checking
  if not LGenerated then
    FInteractions.MakeEmpty(AInteraction);
end;

function TD3InteractionBuilder.CullInteractionByViewFrustum(const AView: TD3FrontendView;
  const AInteraction: TD3Interaction): Boolean;
var
  LEntity: TD3RenderEntityLocal;
  LLight: TD3RenderLightLocal;
begin
  if AInteraction.FrustumState = TD3InteractionFrustumState.FrustumInvalid then
    Exit(False);

  if AInteraction.FrustumState = TD3InteractionFrustumState.FrustumUninitialized then
  begin
    LEntity := AInteraction.Entity;
    LLight := AInteraction.Light;
    AInteraction.Frustum := TGeoFrustum.Make;
    AInteraction.Frustum.FromProjection(TGeoBox.Make(LEntity.ReferenceBounds, LEntity.Parms.Origin,
      LEntity.Parms.Axis), LLight.GlobalLightOrigin, MAX_WORLD_SIZE);
    if not AInteraction.Frustum.IsValid then
    begin
      AInteraction.FrustumState := TD3InteractionFrustumState.FrustumInvalid;
      Exit(False);
    end;
    if LLight.Parms.PointLight then
      AInteraction.Frustum.ConstrainToBox(TGeoBox.Make(LLight.Parms.Origin, LLight.Parms.LightRadius,
        LLight.Parms.Axis))
    else
      AInteraction.Frustum.ConstrainToBox(TGeoBox.Make(LightBox(LLight)));
    AInteraction.FrustumState := TD3InteractionFrustumState.FrustumValid;
  end;

  Result := not AView.ViewFrustum.IntersectsFrustum(AInteraction.Frustum);
end;

function TD3InteractionBuilder.CalcInteractionScissorRectangle(const AView: TD3FrontendView;
  const AInteraction: TD3Interaction; const AViewLight: TD3ViewLight): TD3ScreenRect;
var
  LPortalRect, LScissor: TD3ScreenRect;
  LProjectionBounds: TGeoBounds;
  LAreas: TArray<Integer>;
  LIndex, LArea: Integer;
  LLight: TD3RenderLightLocal;
  LEntity: TD3RenderEntityLocal;
begin
  // frustum must be initialized and valid
  if AInteraction.FrustumState in [TD3InteractionFrustumState.FrustumUninitialized,
    TD3InteractionFrustumState.FrustumInvalid] then
    Exit(AViewLight.ScissorRect);

  LLight := AInteraction.Light;
  LEntity := AInteraction.Entity;
  // calculate scissors for the portals through which the interaction is visible
  if AInteraction.FrustumState = TD3InteractionFrustumState.FrustumValid then
  begin
    // retrieve all the areas the interaction frustum touches: the references of the entity are linked at the
    // head and every area is put at the head of the list, so the list has them in the order they were added
    SetLength(LAreas, LEntity.Areas.Count);
    for LIndex := 0 to LEntity.Areas.Count - 1 do
      LAreas[LIndex] := LEntity.Areas[LIndex];
    AInteraction.FrustumAreas := FFrustumAreas.FloodFrustumAreas(AInteraction.Frustum, LAreas);
    AInteraction.FrustumState := TD3InteractionFrustumState.FrustumValidAreas;
  end;

  LPortalRect.Clear;
  for LArea in AInteraction.FrustumAreas do
    LPortalRect.Union(AView.FindResult.AreaScreenRects[LArea]);
  LPortalRect.Intersect(AViewLight.ScissorRect);

  // early out if the interaction is not visible through any portals
  if LPortalRect.IsEmpty then
    Exit(LPortalRect);

  // calculate bounds of the interaction frustum projected into the view frustum
  if LLight.Parms.PointLight then
    AView.ViewFrustum.ClippedProjectionBounds(AInteraction.Frustum, TGeoBox.Make(LLight.Parms.Origin,
      LLight.Parms.LightRadius, LLight.Parms.Axis), LProjectionBounds)
  else
    AView.ViewFrustum.ClippedProjectionBounds(AInteraction.Frustum, TGeoBox.Make(LightBox(LLight)),
      LProjectionBounds);

  if LProjectionBounds.IsCleared then
    Exit(LPortalRect);

  // derive a scissor rectangle from the projection bounds
  LScissor := TD3LightScissor.ScreenRectFromViewFrustumBounds(LProjectionBounds, AView.Setup.View.Viewport);
  // intersect with the portal crossing scissor rectangle
  LScissor.Intersect(LPortalRect);
  Result := LScissor;
end;

function TD3InteractionBuilder.PotentiallyInsideInfiniteShadow(const AView: TD3FrontendView;
  const AOccluder: TGeoBounds; const ALocalView, ALocalLight: TGeoVec3): Boolean;
var
  LExpanded: TGeoBounds;
  LZNear, LStretch, LDistance, LFraction: Single;
  LRay, LHit: TGeoVec3;
  LAxis: Integer;
begin
  // expand the bounds to account for the near clip plane, because the view could be mathematically outside, but
  // if the near clip plane chops a volume edge, the zpass rendering would fail
  LZNear := AView.Setup.View.ZNear;
  if AView.Setup.View.CramZNear then
    LZNear := LZNear * 0.25;
  // in theory, should vary with FOV
  LStretch := LZNear * 2;
  LExpanded.Mins.X := AOccluder.Mins.X - LStretch;
  LExpanded.Mins.Y := AOccluder.Mins.Y - LStretch;
  LExpanded.Mins.Z := AOccluder.Mins.Z - LStretch;
  LExpanded.Maxs.X := AOccluder.Maxs.X + LStretch;
  LExpanded.Maxs.Y := AOccluder.Maxs.Y + LStretch;
  LExpanded.Maxs.Z := AOccluder.Maxs.Z + LStretch;

  if LExpanded.ContainsPoint(ALocalView) or LExpanded.ContainsPoint(ALocalLight) then
    Exit(True);

  // if the ray from localLight to localView intersects a face of the expanded bounds, we will be inside the
  // projection
  LRay := ALocalView - ALocalLight;
  // intersect the ray from the view to the light with the near side of the bounds
  for LAxis := 0 to 2 do
  begin
    if ALocalLight[LAxis] < LExpanded.Mins[LAxis] then
    begin
      if ALocalView[LAxis] < LExpanded.Mins[LAxis] then
        Continue;
      LDistance := LExpanded.Mins[LAxis] - ALocalLight[LAxis];
      LFraction := LDistance / LRay[LAxis];
      LHit := ALocalLight + LFraction * LRay;
      LHit[LAxis] := LExpanded.Mins[LAxis];
    end
    else if ALocalLight[LAxis] > LExpanded.Maxs[LAxis] then
    begin
      if ALocalView[LAxis] > LExpanded.Maxs[LAxis] then
        Continue;
      LDistance := LExpanded.Maxs[LAxis] - ALocalLight[LAxis];
      LFraction := LDistance / LRay[LAxis];
      LHit := ALocalLight + LFraction * LRay;
      LHit[LAxis] := LExpanded.Maxs[LAxis];
    end
    else
      Continue;

    if LExpanded.ContainsPoint(LHit) then
      Exit(True);
  end;

  // the view is definitely not inside the projected shadow
  Result := False;
end;

procedure TD3InteractionBuilder.AddActiveInteraction(const AView: TD3FrontendView;
  const AInteraction: TD3Interaction);
var
  LViewLight: TD3ViewLight;
  LViewEntity: TD3ViewEntity;
  LEntity: TD3RenderEntityLocal;
  LLight: TD3RenderLightLocal;
  LShadowScissor, LLightScissor: TD3ScreenRect;
  LModel: ID3RenderModel;
  LSurfaces: ID3RenderModelSurfaces;
  LLocalLight, LLocalView: TGeoVec3;
  LLightScissorsEmpty: Boolean;
  LIndex: Integer;
  LSurface: TD3Interaction.TSurface;
  LDrawSurf: TD3DrawSurf;
  LInfo: TD3MaterialInfo;
  LFrustum: TArray<TGeoPlane>;
  LLightBounds: TGeoBounds;
  LRegisters: ID3RenderMaterialRegisters;
begin
  LEntity := AInteraction.Entity;
  LLight := AInteraction.Light;
  LViewLight := AView.ViewLightOf(LLight);
  LViewEntity := AView.ViewEntityOf(LEntity);

  // do not waste time culling the interaction frustum if there will be no shadows
  if not AInteraction.HasShadows then
    // use the entity scissor rectangle
    LShadowScissor := LViewEntity.ScissorRect
  // culling does not seem to be worth it for static world models
  else if LEntity.Parms.Model.IsStaticWorldModel then
    // use the light scissor rectangle
    LShadowScissor := LViewLight.ScissorRect
  else
  begin
    // try to cull the interaction; this will also cull the case where the light origin is inside the view frustum
    // and the entity bounds are outside the view frustum
    if CullInteractionByViewFrustum(AView, AInteraction) then
      Exit;
    // calculate the shadow scissor rectangle
    LShadowScissor := CalcInteractionScissorRectangle(AView, AInteraction, LViewLight);
  end;

  // get out before making the dynamic model if the shadow scissor rectangle is empty
  if LShadowScissor.IsEmpty then
    Exit;

  // we will need the dynamic surface created to make interactions, even if the model itself wasn't visible
  LModel := FDynamicModels.EntityDefDynamicModel(LEntity);
  if not Assigned(LModel) or not Supports(LModel, ID3RenderModelSurfaces, LSurfaces) or
    (LSurfaces.NumSurfaces <= 0) then
    Exit;

  // the dynamic model may have changed since we built the surface list
  if not AInteraction.IsDeferred and (LEntity.DynamicModelFrameCount <> AInteraction.DynamicModelFrameCount) then
    AInteraction.FreeSurfaces;
  AInteraction.DynamicModelFrameCount := LEntity.DynamicModelFrameCount;

  // actually create the interaction if needed, building light and shadow surfaces as needed
  if AInteraction.IsDeferred then
    CreateInteraction(AView, AInteraction, LModel);

  LLocalLight := TD3Transform.GlobalPointToLocal(LViewEntity.ModelMatrix, LLight.GlobalLightOrigin);
  LLocalView := TD3Transform.GlobalPointToLocal(LViewEntity.ModelMatrix, AView.Setup.View.ViewOrigin);

  // calculate the scissor as the intersection of the light and model rects; this is used for light triangles,
  // but not for shadow triangles
  LLightScissor := LViewLight.ScissorRect;
  LLightScissor.Intersect(LViewEntity.ScissorRect);
  LLightScissorsEmpty := LLightScissor.IsEmpty;
  LFrustum := AView.Setup.FrustumPlaneArray;

  // for each surface of this entity / light interaction
  for LIndex := 0 to AInteraction.NumSurfaces - 1 do
  begin
    LSurface := AInteraction.Surfaces[LIndex];

    // see if the base surface is visible, we may still need to add shadows even if empty
    if not LLightScissorsEmpty and LSurface.HasAmbient and AView.SurfaceDrawn(LModel, LIndex) then
    begin
      // make sure we have created this interaction, which may have been deferred on a previous use that only
      // needed the shadow
      if LSurface.LightTris = TD3LightTrisState.DeferredLightTris then
      begin
        if not Assigned(LSurface.Ambient) then
          AInteraction.Surfaces[LIndex].LightTris := TD3LightTrisState.CreatedLightTris
        else if TD3LightTrisBuilder.CreateLightTris(LEntity.ModelMatrix, LSurface.Ambient, LLight,
          IncludeBackFaces(AInteraction, LSurface.Material), AInteraction.Surfaces[LIndex].CullInfo,
          AInteraction.Surfaces[LIndex].LightTriangles) then
          AInteraction.Surfaces[LIndex].LightTris := TD3LightTrisState.CreatedLightTris
        else
          AInteraction.Surfaces[LIndex].LightTris := TD3LightTrisState.NoLightTris;
        AInteraction.Surfaces[LIndex].CullInfo.Clear;
        LSurface := AInteraction.Surfaces[LIndex];
      end;

      // the light triangles may be cropped somewhat more than the surface
      if Assigned(LSurface.Ambient) then
        LLightBounds := LSurface.LightTriangles.Bounds
      else
        LLightBounds := LSurface.Bounds;
      // try to cull before adding
      if (LSurface.LightTris = TD3LightTrisState.CreatedLightTris) and
        not TD3Transform.CullLocalBox(LLightBounds, LViewEntity.ModelMatrix, LFrustum, 5) then
      begin
        LInfo := LSurface.Material.Info;
        LDrawSurf := Default(TD3DrawSurf);
        LDrawSurf.EntityHandle := LEntity.Index;
        LDrawSurf.SurfaceIndex := LIndex;
        LDrawSurf.MaterialName := LInfo.Name;
        LDrawSurf.ScissorRect := LLightScissor;
        // process the shader expressions for conditionals / color / texcoords (R_LinkLightSurf)
        if Supports(LSurface.Material, ID3RenderMaterialRegisters, LRegisters) then
          LDrawSurf.ShaderRegisters := LRegisters.EvaluateRegisters(LEntity.Parms.ShaderParms,
            AView.Setup.View.ShaderParms, AView.Setup.FloatTime);
        if Assigned(LSurface.Ambient) then
        begin
          LDrawSurf.HasGeometry := True;
          LDrawSurf.Ambient := LSurface.Ambient;
          LDrawSurf.LightTris := LSurface.LightTriangles;
        end;
        // there will only be localSurfaces if the light casts shadows and there are surfaces with NOSELFSHADOW
        if LInfo.Coverage = TD3MaterialCoverage.Translucent then
          LViewLight.TranslucentInteractions.Add(LDrawSurf)
        else if not LLight.Parms.NoShadows and LInfo.NoSelfShadow then
          LViewLight.LocalInteractions.Add(LDrawSurf)
        else
          LViewLight.GlobalInteractions.Add(LDrawSurf);
      end;
    end;

    // the shadows will always have to be added, unless we can tell they are from a surface in an unconnected area
    if LSurface.HasShadow then
    begin
      // check for view specific shadow suppression (player shadows, etc)
      if (LEntity.Parms.SuppressShadowInViewId <> 0) and
        (LEntity.Parms.SuppressShadowInViewId = AView.Setup.View.ViewId) then
        Continue;
      if (LEntity.Parms.SuppressShadowInLightId <> 0) and
        (LEntity.Parms.SuppressShadowInLightId = LLight.Parms.LightId) then
        Continue;

      // cull static shadows that have a non-empty bounds (r_useShadowCulling 1); dynamic shadows that use the
      // turboshadow code will not have valid bounds, because the perspective projection extends them to infinity,
      // and the volumes made by R_CreateShadowVolume have cleared bounds too
      if Assigned(LSurface.Ambient) and not LSurface.ShadowVolume.Bounds.IsCleared and
        TD3Transform.CullLocalBox(LSurface.ShadowVolume.Bounds, LViewEntity.ModelMatrix, LFrustum, 5) then
        Continue;

      LDrawSurf := Default(TD3DrawSurf);
      LDrawSurf.EntityHandle := LEntity.Index;
      LDrawSurf.SurfaceIndex := LIndex;
      LDrawSurf.ScissorRect := LShadowScissor;
      if Assigned(LSurface.Ambient) then
      begin
        LDrawSurf.HasGeometry := True;
        LDrawSurf.Ambient := LSurface.Ambient;
        LDrawSurf.ShadowVolume := LSurface.ShadowVolume;
      end;
      // see if we can avoid using the shadow volume caps
      LDrawSurf.ViewInsideShadow := PotentiallyInsideInfiniteShadow(AView, LSurface.Bounds, LLocalView,
        LLocalLight);
      if LSurface.Material.Info.NoSelfShadow then
        LViewLight.LocalShadows.Add(LDrawSurf)
      else
        LViewLight.GlobalShadows.Add(LDrawSurf);
    end;
  end;
end;

end.
