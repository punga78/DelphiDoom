{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the frontend of the renderer              }
{                                                                              }
{  Port of R_RenderView, R_ConstrainViewFrustum (tr_main.cpp),                 }
{  R_AddLightSurfaces, R_AddModelSurfaces, R_AddAmbientDrawsurfs,              }
{  R_AddDrawSurf and R_RemoveUnecessaryViewLights (tr_light.cpp) of the Doom 3 }
{  GPL Source Code, up to the sorted list of the surfaces to draw: no vertex   }
{  cache, registers, deforms or backend; guis as decisions; the views of the   }
{  subviews (R_GenerateSubViews, R_RemoteRender, R_MirrorRender,               }
{  R_XrayRender of tr_subview.cpp) in the same frame.                          }
{  Copyright (C)                                                               }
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
  System.Generics.Collections, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Render.Material.Intf,
  DelphiDoom.D3Render.RenderState, DelphiDoom.D3Render.EntityDefs, DelphiDoom.D3Render.LightDefs,
  DelphiDoom.D3Render.Interactions, DelphiDoom.D3Render.ViewFinder, DelphiDoom.D3Render.DynamicModels,
  DelphiDoom.D3Render.InteractionBuilder, DelphiDoom.D3Render.FrontendView, DelphiDoom.D3Render.ViewEntity,
  DelphiDoom.D3Render.RenderCrops;

type
  /// <summary>
  ///   The frontend of the renderer (R_RenderView up to R_SortDrawSurfs): from a view it finds the areas,
  ///   entities and lights in view, drops the lights that are suppressed or add no light, cuts every light to its
  ///   scissor, makes the interactions the view needs, adds the visible surfaces of every entity as ambient
  ///   surfaces (with their sort), links the light and shadow surfaces of the interactions in the lists of their
  ///   lights, drops the shadows of the lights with no lit surface, shrinks the shadow scissors and sorts the
  ///   ambient surfaces.
  ///   <para>Every call is a frame (tr.frameCount goes up once) and a view; the subviews its surfaces need (mirrors,
  ///   remote cameras, xray) are views of the same frame, made after the surfaces of their parent are sorted and
  ///   before its result is given (R_GenerateSubViews, recursively; a surface the view is already seen through makes
  ///   none, a stage renders once per frame, a stage pushes a render crop). Cvars at their defaults:
  ///   r_useEntityScissors 0, r_useLightScissors 1, r_useShadowSurfaceScissor 1, r_skipSuppress 0,
  ///   r_lightSourceRadius 0, r_skipSubviews 0, r_subviewOnly 0; no time group, deform or vertex cache; decals drawn,
  ///   guis decided. Owns only the render crops.</para>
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
    FCrops: TD3RenderCrops;
    procedure AddDrawSurf(const AView: TD3FrontendView; const AViewEntity: TD3ViewEntity;
      const AMaterial: ID3RenderMaterial; var ADrawSurf: TD3DrawSurf);
    function SurfaceRegisters(const AView: TD3FrontendView; const AViewEntity: TD3ViewEntity;
      const AMaterial: ID3RenderMaterial): TArray<Single>;
    procedure AddGuiSurface(const AView: TD3FrontendView; const AViewEntity: TD3ViewEntity;
      const AInfo: TD3MaterialInfo; const ADrawSurf: TD3DrawSurf);
    procedure AddDecalDrawSurfs(const AView: TD3FrontendView; const AViewEntity: TD3ViewEntity);
    procedure FindViewLightsAndEntities(const AView: TD3FrontendView; const ARenderView: TD3RenderView);
    procedure ConstrainViewFrustum(const AView: TD3FrontendView);
    procedure AddLightSurfaces(const AView: TD3FrontendView);
    procedure AddModelSurfaces(const AView: TD3FrontendView; var AResult: TD3SceneResult);
    procedure AddAmbientDrawsurfs(const AView: TD3FrontendView; const AViewEntity: TD3ViewEntity;
      const AModel: ID3RenderModel);
    procedure RemoveUnecessaryViewLights(const AView: TD3FrontendView);
    function MakeResult(const AView: TD3FrontendView; const ACounters: TD3SceneResult;
      const AChain: TArray<TD3SubviewSurfaceKey>): TD3SceneResult;
    function SubviewOf(const AParent: TD3RenderView; const ARequest: TD3SubviewRequest;
      out AView: TD3RenderView): Boolean;
    procedure GenerateSubviews(const AParent: TD3RenderView; const AChain: TArray<TD3SubviewSurfaceKey>;
      var AResult: TD3SceneResult);
    function RenderViewDef(const AView: TD3RenderView; const AChain: TArray<TD3SubviewSurfaceKey>;
      out AResult: TD3SceneResult): Boolean;
  public
    /// <summary>A frontend over the parts of a world (not owned)</summary>
    constructor Create(const AFinder: TD3ViewFinder; const AEntities: TD3EntityDefList;
      const ALights: TD3LightDefList; const AInteractions: TD3InteractionTable; const AMaterials: ID3RenderMaterials;
      const AState: TD3RenderState; const ADynamicModels: TD3DynamicModels; const ABuilder: TD3InteractionBuilder);
    destructor Destroy; override;
    /// <summary>
    ///   R_RenderView without the backend: what the view draws. A viewport without width or height gives an empty
    ///   result and changes nothing
    /// </summary>
    function RenderView(const AView: TD3RenderView): TD3SceneResult;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.Geometry.Plane, DelphiDoom.D3Render.ScreenRect, DelphiDoom.D3Render.MaterialRegisters.Intf,
  DelphiDoom.D3Render.ModelSurfaces.Intf, DelphiDoom.D3Render.EntityDef, DelphiDoom.D3Render.LightDef,
  DelphiDoom.D3Render.Interaction, DelphiDoom.D3Render.ViewLight, DelphiDoom.D3Render.Transform,
  DelphiDoom.D3Render.LightScissor, DelphiDoom.D3Render.DrawSurfSorter, DelphiDoom.D3Render.ShadowModel.Intf,
  DelphiDoom.D3Render.SkinRemap, DelphiDoom.D3Render.ModelGeometry.Intf, DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Render.RenderModelDecal, DelphiDoom.D3Render.PreciseCull, DelphiDoom.D3Render.SubviewPlanner;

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
  FCrops := TD3RenderCrops.Create;
end;

destructor TD3RenderFrontend.Destroy;
begin
  FCrops.Free;
  inherited Destroy;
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
  LLightRegisters: ID3RenderMaterialRegisters;
  LAddsLight: Boolean;
begin
  LIdentity := TD3Transform.AxisToModelMatrix(TIdMat3.Identity, TIdVec3.Create(0, 0, 0));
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
    // evaluate the light shader registers
    LInfo := LLight.LightShader.Info;
    if Supports(LLight.LightShader, ID3RenderMaterialRegisters, LLightRegisters) then
      LAddsLight := LLightRegisters.EvaluateLightRegisters(LLight.Parms.ShaderParms, AView.Setup.View.ShaderParms,
        AView.Setup.FloatTime, LViewLight.ShaderRegisters)
    else
      LAddsLight := LInfo.IsFogLight or LInfo.IsBlendLight or
        LLight.LightShader.AddsLight(LLight.Parms.ShaderParms, AView.Setup.View.Time * 0.001);
    if not LAddsLight then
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

procedure TD3RenderFrontend.AddGuiSurface(const AView: TD3FrontendView; const AViewEntity: TD3ViewEntity;
  const AInfo: TD3MaterialInfo; const ADrawSurf: TD3DrawSurf);
var
  LGui: TD3GuiSurface;
  LGuiNum, LVertex: Integer;
  LVerts: TArray<TIdVec3>;
  LIndexes: TArray<Integer>;
begin
  // check for gui surfaces: the gui of the entity the material names, otherwise the global gui of the material
  LGui := Default(TD3GuiSurface);
  LGuiNum := AInfo.EntityGui - 1;
  if (LGuiNum >= 0) and (LGuiNum < D3_MAX_RENDERENTITY_GUI) and (AViewEntity.Def.Parms.Guis[LGuiNum] <> '') then
  begin
    LGui.EntityGui := LGuiNum + 1;
    LGui.GuiName := AViewEntity.Def.Parms.Guis[LGuiNum];
  end
  else if AInfo.HasGlobalGui then
    LGui.GuiName := AInfo.GlobalGuiName
  else
    Exit;

  // the gui is drawn (R_RenderGuiSurf) only when the surface is not culled triangle by triangle; a surface decided
  // without its triangles keeps the gui with cleared bounds
  LGui.NdcBounds.Clear;
  if ADrawSurf.IsDecal then
  begin
    SetLength(LVerts, Length(ADrawSurf.DecalVerts));
    for LVertex := 0 to High(LVerts) do
      LVerts[LVertex] := ADrawSurf.DecalVerts[LVertex].Xyz;
    LIndexes := ADrawSurf.DecalIndexes;
  end
  else if Assigned(ADrawSurf.Ambient) then
  begin
    LVerts := ADrawSurf.Ambient.Verts;
    LIndexes := ADrawSurf.Ambient.Indexes;
  end;
  if (Length(LIndexes) > 0) and TD3PreciseCull.CullSurface(AView.Setup, AViewEntity.ModelMatrix, LVerts, LIndexes,
    LGui.NdcBounds) then
    Exit;
  LGui.EntityHandle := ADrawSurf.EntityHandle;
  LGui.SurfaceIndex := ADrawSurf.SurfaceIndex;
  LGui.MaterialName := ADrawSurf.MaterialName;
  AView.GuiSurfaces.Add(LGui);
end;

function TD3RenderFrontend.SurfaceRegisters(const AView: TD3FrontendView; const AViewEntity: TD3ViewEntity;
  const AMaterial: ID3RenderMaterial): TArray<Single>;
var
  LRegisters, LReferenceRegisters: ID3RenderMaterialRegisters;
  LParms: TD3ShaderParms;
  LTime: Single;
begin
  Result := nil;
  if not Supports(AMaterial, ID3RenderMaterialRegisters, LRegisters) then
    Exit;
  // the time groups of the game are not ported: the time of the view
  LTime := AView.Setup.FloatTime;
  LParms := AViewEntity.Def.Parms.ShaderParms;
  // a reference shader will take the calculated stage color value from another shader and use that for the
  // parm0-parm3 of the current shader
  if (AViewEntity.Def.Parms.ReferenceShader <> '') and
    Supports(FMaterials.FindMaterial(AViewEntity.Def.Parms.ReferenceShader), ID3RenderMaterialRegisters,
    LReferenceRegisters) then
    LParms := LReferenceRegisters.ReferenceShaderParms(LParms, AView.Setup.View.ShaderParms, LTime);
  Result := LRegisters.EvaluateRegisters(LParms, AView.Setup.View.ShaderParms, LTime);
end;

procedure TD3RenderFrontend.AddDrawSurf(const AView: TD3FrontendView; const AViewEntity: TD3ViewEntity;
  const AMaterial: ID3RenderMaterial; var ADrawSurf: TD3DrawSurf);
var
  LInfo: TD3MaterialInfo;
begin
  // R_AddDrawSurf: the sort, the scissor of the entity, the registers, then the gui of the surface
  LInfo := AMaterial.Info;
  ADrawSurf.EntityHandle := AViewEntity.Def.Index;
  ADrawSurf.MaterialName := LInfo.Name;
  ADrawSurf.Sort := FState.NextSort(LInfo.Sort);
  ADrawSurf.ScissorRect := AViewEntity.ScissorRect;
  ADrawSurf.ShaderRegisters := SurfaceRegisters(AView, AViewEntity, AMaterial);
  AView.DrawSurfs.Add(ADrawSurf);
  if (LInfo.EntityGui <> 0) or LInfo.HasGlobalGui then
    AddGuiSurface(AView, AViewEntity, LInfo, ADrawSurf);
end;

procedure TD3RenderFrontend.AddDecalDrawSurfs(const AView: TD3FrontendView; const AViewEntity: TD3ViewEntity);
var
  LDecal: TD3RenderModelDecal;
  LDrawSurf: TD3DrawSurf;
  LBlock: Integer;
begin
  // add the lightweight decal surfaces (idRenderModelDecal::AddDecalDrawSurf)
  LBlock := 0;
  LDecal := AViewEntity.Def.Decals;
  while Assigned(LDecal) do
  begin
    LDrawSurf := Default(TD3DrawSurf);
    if LDecal.MakeDrawSurf(AView.Setup.View.Time, LDrawSurf) then
    begin
      LDrawSurf.SurfaceIndex := LBlock;
      AddDrawSurf(AView, AViewEntity, FMaterials.FindMaterial(LDecal.MaterialName), LDrawSurf);
    end;
    Inc(LBlock);
    LDecal := LDecal.Next;
  end;
end;

procedure TD3RenderFrontend.AddAmbientDrawsurfs(const AView: TD3FrontendView; const AViewEntity: TD3ViewEntity;
  const AModel: ID3RenderModel);
var
  LSurfaces: ID3RenderModelSurfaces;
  LGeometry: ID3RenderModelGeometry;
  LIndex: Integer;
  LSurface: TD3ModelSurface;
  LInfo: TD3MaterialInfo;
  LMaterial: ID3RenderMaterial;
  LDrawSurf: TD3DrawSurf;
  LFrustum: TArray<TGeoPlane>;
begin
  if not Supports(AModel, ID3RenderModelSurfaces, LSurfaces) then
    Exit;
  if not Supports(AModel, ID3RenderModelGeometry, LGeometry) then
    LGeometry := nil;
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
    // add the surface for drawing (R_AddDrawSurf); its triangles, when the model has them (precise cull)
    LDrawSurf := Default(TD3DrawSurf);
    LDrawSurf.SurfaceIndex := LIndex;
    if Assigned(LGeometry) then
      LDrawSurf.Ambient := LGeometry.SurfaceGeometry(LIndex);
    AddDrawSurf(AView, AViewEntity, LMaterial, LDrawSurf);
    // ambientViewCount is used to allow light interactions to be rejected if the ambient surface isn't visible
    AView.MarkSurfaceDrawn(AModel, LIndex);
  end;

  AddDecalDrawSurfs(AView, AViewEntity);
end;

procedure TD3RenderFrontend.AddModelSurfaces(const AView: TD3FrontendView; var AResult: TD3SceneResult);
var
  LIndex: Integer;
  LViewEntity: TD3ViewEntity;
  LModel: ID3RenderModel;
  LSurfaces: ID3RenderModelSurfaces;
  LInteraction, LNext: TD3Interaction;
  LXray: Boolean;
begin
  // go through each entity that is either visible to the view, or to any light that intersects the view (for
  // shadows)
  LXray := AView.Setup.View.IsXraySubview;
  for LIndex := 0 to AView.NumEntities - 1 do
  begin
    LViewEntity := AView.EntityAt[LIndex];

    // xrayIndex 1 is not in an xray view, 2 not in a normal one
    if (LXray and (LViewEntity.Def.Parms.XrayIndex = 1)) or
      (not LXray and (LViewEntity.Def.Parms.XrayIndex = 2)) then
      Continue;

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

    // in an xray view only the entities with xrayIndex 2 add their interactions
    if LXray and (LViewEntity.Def.Parms.XrayIndex <> 2) then
      Continue;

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

function TD3RenderFrontend.MakeResult(const AView: TD3FrontendView; const ACounters: TD3SceneResult;
  const AChain: TArray<TD3SubviewSurfaceKey>): TD3SceneResult;
var
  LIndex, LCount: Integer;
  LViewLight: TD3ViewLight;
begin
  Result := ACounters;
  Result.RenderView := AView.Setup.View;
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
  Result.GuiSurfaces := AView.GuiSurfaces.ToArray;
  // the subviews come after all the surfaces of the view (R_GenerateSubViews), because a subview changes the view
  // count; GenerateSubviews renders them
  Result.Subviews := TD3SubviewPlanner.Plan(AView.Setup, Result.DrawSurfs, FMaterials, FEntities, AChain);
end;

function TD3RenderFrontend.SubviewOf(const AParent: TD3RenderView; const ARequest: TD3SubviewRequest;
  out AView: TD3RenderView): Boolean;
var
  LDef: TD3RenderEntityLocal;
begin
  // a copy of the view (*tr.viewDef), shown to the player bodies (viewID 0)
  AView := AParent;
  AView.ViewId := 0;
  AView.IsSubview := True;
  AView.IsMirror := ARequest.IsMirror;
  case ARequest.Kind of
    TD3SubviewKind.RemoteRender:
      begin
        // the renderView of the camera replaces the one of the view; the rest of the viewDef stays the parent's
        LDef := FEntities.Find(ARequest.EntityHandle);
        if not Assigned(LDef) or not LDef.Parms.HasRemoteView then
          Exit(False);
        AView.ViewOrigin := LDef.Parms.RemoteView.ViewOrigin;
        AView.ViewAxis := LDef.Parms.RemoteView.ViewAxis;
        AView.FovX := LDef.Parms.RemoteView.FovX;
        AView.FovY := LDef.Parms.RemoteView.FovY;
        AView.Time := LDef.Parms.RemoteView.Time;
        AView.ZNear := LDef.Parms.RemoteView.ZNear;
        AView.CramZNear := LDef.Parms.RemoteView.CramZNear;
        AView.NoPortals := LDef.Parms.RemoteView.NoPortals;
        AView.InitialViewAreaOrigin := AView.ViewOrigin;
      end;
    TD3SubviewKind.XRayRender:
      AView.IsXraySubview := True;
  else
    begin
      // a mirror: the mirrored eye and axis, the flood from in front of the surface, the clip plane
      AView.ViewOrigin := ARequest.ViewOrigin;
      AView.ViewAxis := ARequest.ViewAxis;
      AView.InitialViewAreaOrigin := ARequest.InitialViewAreaOrigin;
      AView.HasClipPlane := True;
      AView.ClipPlane := ARequest.ClipPlane;
    end;
  end;
  Result := True;
end;

procedure TD3RenderFrontend.GenerateSubviews(const AParent: TD3RenderView;
  const AChain: TArray<TD3SubviewSurfaceKey>; var AResult: TD3SceneResult);
var
  LIndex: Integer;
  LRequest: TD3SubviewRequest;
  LView: TD3RenderView;
  LStageKey: AnsiString;
  LChain: TArray<TD3SubviewSurfaceKey>;
  LScene: TD3SceneResult;
  LMade: Boolean;
begin
  for LIndex := 0 to High(AResult.Subviews) do
  begin
    LRequest := AResult.Subviews[LIndex];
    if not LRequest.HasView or not SubviewOf(AParent, LRequest, LView) then
      Continue;
    LChain := AChain + [LRequest.Surface];
    if LRequest.Kind = TD3SubviewKind.MirrorSurface then
    begin
      // the view is drawn in the scissor of the surface, in the viewport of the parent
      LView.HasScissor := True;
      LView.Scissor := LRequest.ScissorRect;
      LMade := RenderViewDef(LView, LChain, LScene);
    end
    else
    begin
      // remote views can be reused in a single frame
      LStageKey := TD3SubviewPlanner.StageKey(LRequest.MaterialName, LRequest.Stage.StageIndex);
      if FState.StageRenderedThisFrame(LStageKey) then
        Continue;
      // a view of the whole virtual screen in a crop of the size of the image of the stage
      if (LRequest.Stage.Width > 0) and (LRequest.Stage.Height > 0) then
        FCrops.Push(LRequest.Stage.Width, LRequest.Stage.Height)
      else
        FCrops.Push(D3_SCREEN_WIDTH, D3_SCREEN_HEIGHT);
      try
        LView.Viewport := FCrops.FullViewport;
        LView.HasScissor := False;
        LMade := RenderViewDef(LView, LChain, LScene);
        // copy this rendering to the image (the capture is the backend's)
        FState.MarkStageRendered(LStageKey);
      finally
        FCrops.Pop;
      end;
    end;
    // a view whose viewport is empty is not made (R_RenderView returns)
    if not LMade then
      Continue;
    AResult.SubviewScenes := AResult.SubviewScenes + [LScene];
    AResult.Subviews[LIndex].SceneIndex := High(AResult.SubviewScenes);
  end;
end;

function TD3RenderFrontend.RenderView(const AView: TD3RenderView): TD3SceneResult;
var
  LView: TD3RenderView;
  LCross: TIdVec3;
begin
  Result := Default(TD3SceneResult);
  if (AView.Viewport.X2 - AView.Viewport.X1 <= 0) or (AView.Viewport.Y2 - AView.Viewport.Y1 <= 0) then
    Exit;

  FState.BeginFrame;
  LView := AView;
  LView.IsSubview := False;
  // see if the view needs to reverse the culling sense in mirrors or environment cube sides
  LCross := LView.ViewAxis.Rows[1].Cross(LView.ViewAxis.Rows[2]);
  LView.IsMirror := not ((LCross * LView.ViewAxis.Rows[0]) > 0);
  // the window is the viewport of the view (headless: no glConfig)
  FCrops.Reset(AView.Viewport.X2 - AView.Viewport.X1 + 1, AView.Viewport.Y2 - AView.Viewport.Y1 + 1);
  RenderViewDef(LView, nil, Result);
end;

function TD3RenderFrontend.RenderViewDef(const AView: TD3RenderView; const AChain: TArray<TD3SubviewSurfaceKey>;
  out AResult: TD3SceneResult): Boolean;
var
  LView: TD3FrontendView;
  LCounters: TD3SceneResult;
begin
  AResult := Default(TD3SceneResult);
  AResult.RenderView := AView;
  if (AView.Viewport.X2 - AView.Viewport.X1 <= 0) or (AView.Viewport.Y2 - AView.Viewport.Y1 <= 0) then
    Exit(False);

  FState.BeginView;
  // the dynamic models that read the view (particles) are made for this one
  FDynamicModels.BeginView(AView);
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
    // sort all the ambient surfaces for translucency ordering, decide the subviews
    AResult := MakeResult(LView, LCounters, AChain);
  finally
    FDynamicModels.EndView;
    LView.Free;
  end;
  // generate any subviews (mirrors, cameras, etc) before adding this view
  GenerateSubviews(AView, AChain, AResult);
  Result := True;
end;

end.
