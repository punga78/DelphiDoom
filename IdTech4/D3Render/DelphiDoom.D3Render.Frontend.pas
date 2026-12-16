{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the frontend of the renderer              }
{                                                                              }
{  Port of R_RenderView, R_ConstrainViewFrustum (tr_main.cpp),                 }
{  R_AddLightSurfaces, R_AddModelSurfaces, R_AddAmbientDrawsurfs,              }
{  R_AddDrawSurf and R_RemoveUnecessaryViewLights (tr_light.cpp) of the Doom 3 }
{  GPL Source Code, up to the sorted list of the surfaces to draw: no vertex   }
{  cache, registers, deforms, guis, subviews or backend. Copyright (C)         }
{  1999-2011 id Software LLC, a ZeniMax Media company. This unit is derived    }
{  from the Doom 3 GPL source code and is therefore available under the GNU    }
{  General Public License, version 3 or (at your option) any later version,    }
{  with the additional terms of the Doom 3 Source Code License                 }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Frontend;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.Materials.Intf,
  DelphiDoom.D3Render.RenderState, DelphiDoom.D3Render.EntityDefs, DelphiDoom.D3Render.LightDefs,
  DelphiDoom.D3Render.Interactions, DelphiDoom.D3Render.ViewFinder, DelphiDoom.D3Render.DynamicModels,
  DelphiDoom.D3Render.InteractionBuilder, DelphiDoom.D3Render.FrontendView, DelphiDoom.D3Render.ViewEntity;

type
  /// <summary>
  ///   The frontend of the renderer (R_RenderView up to R_SortDrawSurfs): from a view it finds the areas,
  ///   entities and lights in view, drops the lights that are suppressed or add no light, cuts every light to its
  ///   scissor, makes the interactions the view needs, adds the visible surfaces of every entity as ambient
  ///   surfaces (with their sort), links the light and shadow surfaces of the interactions in the lists of their
  ///   lights, drops the shadows of the lights with no lit surface, shrinks the shadow scissors and sorts the
  ///   ambient surfaces.
  ///   <para>Every call is a frame and a view (tr.frameCount and tr.viewCount go up). Cvars at their defaults:
  ///   r_useEntityScissors 0, r_useLightScissors 1, r_useShadowSurfaceScissor 1, r_skipSuppress 0,
  ///   r_lightSourceRadius 0; no xray subview, time group, decal, overlay, gui, deform or vertex cache. Nothing
  ///   is owned.</para>
  /// </summary>
  TD3RenderFrontend = class
  strict private
    FFinder: TD3ViewFinder;
    FEntities: TD3EntityDefList;
    FLights: TD3LightDefList;
    FInteractions: TD3InteractionTable;
    FMaterials: ID3RenderMaterials;
    FState: TD3RenderState;
    FDynamicModels: TD3DynamicModels;
    FBuilder: TD3InteractionBuilder;
    procedure FindViewLightsAndEntities(const AView: TD3FrontendView; const ARenderView: TD3RenderView);
    procedure ConstrainViewFrustum(const AView: TD3FrontendView);
    procedure AddLightSurfaces(const AView: TD3FrontendView);
    procedure AddModelSurfaces(const AView: TD3FrontendView; var AResult: TD3SceneResult);
    procedure AddAmbientDrawsurfs(const AView: TD3FrontendView; const AViewEntity: TD3ViewEntity;
      const AModel: ID3RenderModel);
    procedure RemoveUnecessaryViewLights(const AView: TD3FrontendView);
    function MakeResult(const AView: TD3FrontendView; const ACounters: TD3SceneResult): TD3SceneResult;
  public
    /// <summary>A frontend over the parts of a world (not owned)</summary>
    constructor Create(const AFinder: TD3ViewFinder; const AEntities: TD3EntityDefList;
      const ALights: TD3LightDefList; const AInteractions: TD3InteractionTable; const AMaterials: ID3RenderMaterials;
      const AState: TD3RenderState; const ADynamicModels: TD3DynamicModels; const ABuilder: TD3InteractionBuilder);
    /// <summary>
    ///   R_RenderView without the backend: what the view draws. A viewport without width or height gives an empty
    ///   result and changes nothing
    /// </summary>
    function RenderView(const AView: TD3RenderView): TD3SceneResult;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Mat3, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Geometry.Plane, DelphiDoom.D3Render.ScreenRect, DelphiDoom.D3Render.Material.Intf,
  DelphiDoom.D3Render.ModelSurfaces.Intf, DelphiDoom.D3Render.EntityDef, DelphiDoom.D3Render.LightDef,
  DelphiDoom.D3Render.Interaction, DelphiDoom.D3Render.ViewLight, DelphiDoom.D3Render.Transform,
  DelphiDoom.D3Render.LightScissor, DelphiDoom.D3Render.DrawSurfSorter, DelphiDoom.D3Render.ShadowModel.Intf,
  DelphiDoom.D3Render.SkinRemap;

{ TD3RenderFrontend }

constructor TD3RenderFrontend.Create(const AFinder: TD3ViewFinder; const AEntities: TD3EntityDefList;
  const ALights: TD3LightDefList; const AInteractions: TD3InteractionTable; const AMaterials: ID3RenderMaterials;
  const AState: TD3RenderState; const ADynamicModels: TD3DynamicModels; const ABuilder: TD3InteractionBuilder);
begin
  inherited Create;
  FFinder := AFinder;
  FEntities := AEntities;
  FLights := ALights;
  FInteractions := AInteractions;
  FMaterials := AMaterials;
  FState := AState;
  FDynamicModels := ADynamicModels;
  FBuilder := ABuilder;
end;

procedure TD3RenderFrontend.FindViewLightsAndEntities(const AView: TD3FrontendView;
  const ARenderView: TD3RenderView);
var
  LDef: TD3ViewDef;
begin
  AView.FindResult := FFinder.FindView(ARenderView);
  // the finder gives them in the order they were first reached, with the union of the scissors of their stacks
  for LDef in AView.FindResult.Entities do
    AView.SetEntityDefViewEntity(FEntities.Find(LDef.Handle)).ScissorRect := LDef.ScissorRect;
  for LDef in AView.FindResult.Lights do
    AView.SetLightDefViewLight(FLights.Find(LDef.Handle)).ScissorRect := LDef.ScissorRect;
end;

procedure TD3RenderFrontend.ConstrainViewFrustum(const AView: TD3FrontendView);
var
  LBounds: TGeoBounds;
  LIndex: Integer;
begin
  // constrain the view frustum to the total bounds of all visible lights and visible entities; the bounds of the
  // entities are those of their own space, as in the original
  LBounds.Clear;
  for LIndex := 0 to AView.NumLights - 1 do
    LBounds.AddBounds(AView.LightAt[LIndex].Def.FrustumBounds);
  for LIndex := 0 to AView.NumEntities - 1 do
    LBounds.AddBounds(AView.EntityAt[LIndex].Def.ReferenceBounds);
  AView.ViewFrustum.ConstrainToBounds(LBounds);
end;

procedure TD3RenderFrontend.AddLightSurfaces(const AView: TD3FrontendView);
var
  LIndex: Integer;
  LViewLight: TD3ViewLight;
  LLight: TD3RenderLightLocal;
  LInfo: TD3MaterialInfo;
  LShadow: TD3DrawSurf;
  LIdentity: TD3Matrix4;
  LShadowModel: ID3RenderShadowModel;
begin
  LIdentity := TD3Transform.AxisToModelMatrix(TGeoMat3.Identity, TGeoVec3.Make(0, 0, 0));
  // go through each visible light, possibly removing some from the list
  for LIndex := 0 to AView.NumLights - 1 do
  begin
    LViewLight := AView.LightAt[LIndex];
    LLight := LViewLight.Def;

    // see if we are suppressing the light in this view
    if ((LLight.Parms.SuppressLightInViewId <> 0) and
      (LLight.Parms.SuppressLightInViewId = AView.Setup.View.ViewId)) or
      ((LLight.Parms.AllowLightInViewId <> 0) and (LLight.Parms.AllowLightInViewId <> AView.Setup.View.ViewId)) then
    begin
      LViewLight.Removed := True;
      LLight.ViewCount := -1;
      Continue;
    end;

    // if this is a purely additive light and no stage in the light shader evaluates to a positive light value,
    // we can completely skip the light
    LInfo := LLight.LightShader.Info;
    if not LInfo.IsFogLight and not LInfo.IsBlendLight and
      not LLight.LightShader.AddsLight(LLight.Parms.ShaderParms, AView.Setup.View.Time * 0.001) then
    begin
      // so interaction generation doesn't think the light is visible and create a shadow for it
      LViewLight.Removed := True;
      LLight.ViewCount := -1;
      Continue;
    end;

    // calculate the screen area covered by the light frustum, intersected with the portal crossing scissor
    LViewLight.ScissorRect.Intersect(TD3LightScissor.CalcLightScissorRectangle(LLight, AView.Setup,
      AView.ViewFrustum));

    // create interactions with all entities the light may touch, and add viewEntities that may cast shadows,
    // even if they aren't directly visible
    FBuilder.CreateLightDefInteractions(AView, LLight);

    // add the prelight shadows for the static world geometry; these shadows all have valid bounds
    if Assigned(LLight.Parms.PrelightModel) and
      not TD3Transform.CullLocalBox(LLight.Parms.PrelightModel.Bounds, LIdentity, AView.Setup.FrustumPlaneArray, 5) then
    begin
      LShadow := Default(TD3DrawSurf);
      LShadow.EntityHandle := D3_WORLD_SPACE;
      LShadow.ScissorRect := LViewLight.ScissorRect;
      LShadow.ViewInsideShadow := True;
      if Supports(LLight.Parms.PrelightModel, ID3RenderShadowModel, LShadowModel) then
      begin
        LShadow.HasGeometry := True;
        LShadow.ShadowVolume := LShadowModel.ShadowVolume;
      end;
      LViewLight.GlobalShadows.Add(LShadow);
    end;
  end;
end;

procedure TD3RenderFrontend.AddAmbientDrawsurfs(const AView: TD3FrontendView; const AViewEntity: TD3ViewEntity;
  const AModel: ID3RenderModel);
var
  LSurfaces: ID3RenderModelSurfaces;
  LIndex: Integer;
  LSurface: TD3ModelSurface;
  LInfo: TD3MaterialInfo;
  LMaterial: ID3RenderMaterial;
  LDrawSurf: TD3DrawSurf;
  LFrustum: TArray<TGeoPlane>;
begin
  if not Supports(AModel, ID3RenderModelSurfaces, LSurfaces) then
    Exit;
  LFrustum := AView.Setup.FrustumPlaneArray;
  // add all the surfaces
  for LIndex := 0 to LSurfaces.NumSurfaces - 1 do
  begin
    LSurface := LSurfaces.Surface(LIndex);
    if LSurface.NumIndexes = 0 then
      Continue;
    // the shader for this surface, possibly by skinning (the global shader override is not ported)
    LMaterial := TD3SkinRemap.ShaderFor(FMaterials, LSurface.MaterialName, AViewEntity.Def.Parms);
    if not Assigned(LMaterial) then
      Continue;
    LInfo := LMaterial.Info;
    if not LInfo.IsDrawn then
      Continue;
    if TD3Transform.CullLocalBox(LSurface.Bounds, AViewEntity.ModelMatrix, LFrustum, 5) then
      Continue;

    AViewEntity.Def.VisibleCount := AView.ViewCount;
    // add the surface for drawing (R_AddDrawSurf)
    LDrawSurf := Default(TD3DrawSurf);
    LDrawSurf.EntityHandle := AViewEntity.Def.Index;
    LDrawSurf.SurfaceIndex := LIndex;
    LDrawSurf.MaterialName := LInfo.Name;
    LDrawSurf.Sort := FState.NextSort(LInfo.Sort);
    LDrawSurf.ScissorRect := AViewEntity.ScissorRect;
    AView.DrawSurfs.Add(LDrawSurf);
    // ambientViewCount is used to allow light interactions to be rejected if the ambient surface isn't visible
    AView.MarkSurfaceDrawn(AModel, LIndex);
  end;
end;

procedure TD3RenderFrontend.AddModelSurfaces(const AView: TD3FrontendView; var AResult: TD3SceneResult);
var
  LIndex: Integer;
  LViewEntity: TD3ViewEntity;
  LModel: ID3RenderModel;
  LSurfaces: ID3RenderModelSurfaces;
  LInteraction, LNext: TD3Interaction;
begin
  // go through each entity that is either visible to the view, or to any light that intersects the view (for
  // shadows)
  for LIndex := 0 to AView.NumEntities - 1 do
  begin
    LViewEntity := AView.EntityAt[LIndex];

    // add the ambient surface if it has a visible rectangle
    if not LViewEntity.ScissorRect.IsEmpty then
    begin
      LModel := FDynamicModels.EntityDefDynamicModel(LViewEntity.Def);
      if not Assigned(LModel) or not Supports(LModel, ID3RenderModelSurfaces, LSurfaces) or
        (LSurfaces.NumSurfaces <= 0) then
        Continue;
      AddAmbientDrawsurfs(AView, LViewEntity, LModel);
      Inc(AResult.NumVisibleEntities);
    end
    else
      Inc(AResult.NumShadowEntities);

    // all empty interactions are at the end of the list so once the first is encountered all the remaining
    // interactions are empty
    LInteraction := FInteractions.FirstOfEntity(LViewEntity.Def);
    while Assigned(LInteraction) and not LInteraction.IsEmpty do
    begin
      LNext := LInteraction.EntityNext;
      // skip any lights that aren't currently visible: the lights that are turned off have already been removed
      // from the view and had their view count cleared
      if LInteraction.Light.ViewCount = AView.ViewCount then
        FBuilder.AddActiveInteraction(AView, LInteraction);
      LInteraction := LNext;
    end;
  end;
end;

procedure TD3RenderFrontend.RemoveUnecessaryViewLights(const AView: TD3FrontendView);
var
  LIndex, LSurf: Integer;
  LViewLight: TD3ViewLight;
  LSurfRect: TD3ScreenRect;
  LDrawSurf: TD3DrawSurf;
begin
  // if the light didn't have any lit surfaces visible, there is no need to draw any of the shadows
  for LIndex := 0 to AView.NumLights - 1 do
  begin
    LViewLight := AView.LightAt[LIndex];
    if LViewLight.Removed then
      Continue;
    if (LViewLight.LocalInteractions.Count = 0) and (LViewLight.GlobalInteractions.Count = 0) and
      (LViewLight.TranslucentInteractions.Count = 0) then
    begin
      LViewLight.LocalShadows.Clear;
      LViewLight.GlobalShadows.Clear;
    end;
  end;

  // shrink the light scissor rect to only intersect the surfaces that will actually be drawn
  for LIndex := 0 to AView.NumLights - 1 do
  begin
    LViewLight := AView.LightAt[LIndex];
    if LViewLight.Removed or not LViewLight.Def.LightCastsShadows then
      Continue;
    LSurfRect.Clear;
    for LDrawSurf in LViewLight.GlobalInteractions do
      LSurfRect.Union(LDrawSurf.ScissorRect);
    for LSurf := 0 to LViewLight.LocalShadows.Count - 1 do
    begin
      LDrawSurf := LViewLight.LocalShadows[LSurf];
      LDrawSurf.ScissorRect.Intersect(LSurfRect);
      LViewLight.LocalShadows[LSurf] := LDrawSurf;
    end;
    for LDrawSurf in LViewLight.LocalInteractions do
      LSurfRect.Union(LDrawSurf.ScissorRect);
    for LSurf := 0 to LViewLight.GlobalShadows.Count - 1 do
    begin
      LDrawSurf := LViewLight.GlobalShadows[LSurf];
      LDrawSurf.ScissorRect.Intersect(LSurfRect);
      LViewLight.GlobalShadows[LSurf] := LDrawSurf;
    end;
    for LDrawSurf in LViewLight.TranslucentInteractions do
      LSurfRect.Union(LDrawSurf.ScissorRect);
    LViewLight.ScissorRect.Intersect(LSurfRect);
  end;
end;

function TD3RenderFrontend.MakeResult(const AView: TD3FrontendView; const ACounters: TD3SceneResult): TD3SceneResult;
var
  LIndex, LCount: Integer;
  LViewLight: TD3ViewLight;
begin
  Result := ACounters;
  Result.View := AView.FindResult;
  SetLength(Result.ViewEntities, AView.NumEntities);
  for LIndex := 0 to AView.NumEntities - 1 do
  begin
    Result.ViewEntities[LIndex].Handle := AView.EntityAt[LIndex].Def.Index;
    Result.ViewEntities[LIndex].ScissorRect := AView.EntityAt[LIndex].ScissorRect;
  end;
  SetLength(Result.ViewLights, AView.NumLights);
  LCount := 0;
  for LIndex := 0 to AView.NumLights - 1 do
  begin
    LViewLight := AView.LightAt[LIndex];
    if LViewLight.Removed then
      Continue;
    Result.ViewLights[LCount] := LViewLight.ToScene;
    Inc(LCount);
  end;
  SetLength(Result.ViewLights, LCount);
  // sort all the ambient surfaces for translucency ordering
  Result.DrawSurfs := TD3DrawSurfSorter.Sort(AView.DrawSurfs.ToArray);
end;

function TD3RenderFrontend.RenderView(const AView: TD3RenderView): TD3SceneResult;
var
  LView: TD3FrontendView;
  LCounters: TD3SceneResult;
begin
  Result := Default(TD3SceneResult);
  if (AView.Viewport.X2 - AView.Viewport.X1 <= 0) or (AView.Viewport.Y2 - AView.Viewport.Y1 <= 0) then
    Exit;

  FState.BeginFrame;
  FState.BeginView;
  LView := TD3FrontendView.Create(AView, FState.ViewCount);
  try
    // identify all the visible portalAreas, and the entityDefs and lightDefs that are in them and pass culling
    FindViewLightsAndEntities(LView, AView);
    // constrain the view frustum to the view lights and entities
    ConstrainViewFrustum(LView);
    // make sure that interactions exist for all light / entity combinations that are visible, add any
    // pre-generated light shadows, and calculate the light shader values
    AddLightSurfaces(LView);
    // adds ambient surfaces and create any necessary interaction surfaces to add to the light lists
    LCounters := Default(TD3SceneResult);
    AddModelSurfaces(LView, LCounters);
    // any viewLight that didn't have visible surfaces can have it's shadows removed
    RemoveUnecessaryViewLights(LView);
    Result := MakeResult(LView, LCounters);
  finally
    LView.Free;
  end;
end;

end.
