{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the scene of the frontend as the view of the   }
{  backend                                                                     }
{                                                                              }
{  Port of what the frontend of Doom 3 leaves in viewDef_t for the backend     }
{  (tr_light.cpp: R_CreateAmbientCache, the cache of the light triangles of    }
{  R_LinkLightSurf, the frustum triangles of a fog light in R_AddLightSurfaces;}
{  tr_main.cpp: R_RenderView with the draw commands of the subviews before the }
{  view, R_RemoteRender, R_MirrorRender and R_XrayRender with                  }
{  CaptureRenderToImage), of the Doom 3 GPL Source Code. Copyright (C)         }
{  1999-2011 id Software LLC, a ZeniMax Media company. This unit is derived    }
{  from the Doom 3 GPL source code and is therefore available under the GNU    }
{  General Public License, version 3 or (at your option) any later version,   }
{  with the additional terms of the Doom 3 Source Code License                 }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.SceneAdapter;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Generics.Collections,
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Defs.Intf,
  DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.Materials.Intf,
  DelphiDoom.D3Backend.VertexCacheAllocator.Intf,
  DelphiDoom.D3Backend.SpaceMap.Intf,
  DelphiDoom.D3Backend.ShadowAdapter.Intf,
  DelphiDoom.D3Backend.DynamicStageImages.Intf;

type
  /// <summary>
  ///   The view of the backend made from a scene of the frontend (TD3SceneResult): projection, viewport, scissor,
  ///   mirror and clip plane of the view; one space for every view entity; the ambient surfaces with their material,
  ///   registers, scissor and vertexes in the vertex cache; every light with its material, registers, scissor,
  ///   projection, fog plane and frustum triangles (a fog light) and its three lists of lit surfaces, whose geometry
  ///   is the light triangles on the vertex cache of their ambient surface; the passes of TD3DrawViewPlan.
  ///   <para>The vertexes of a surface go into the cache once a frame (the same triangles in two views, or an ambient
  ///   surface and its light surfaces, share the handle until BeginFrame); a decal has its own vertexes in every view
  ///   (its colours are those of the view).</para>
  ///   <para>The shadows are the ID3BackendShadowAdapter given (slice 3): without one, a light with shadows is an
  ///   ED3BackendException. The guis of the view are not drawn (TD3SceneResult.GuiSurfaces are not draw surfaces of
  ///   the frontend: GuiSurfaces counts them). The model and weapon depth hacks stay off (not in the parameters of
  ///   the entities).</para>
  ///   <para>2026-12-20, slice 6: the dynamic texture coordinates of a sky surface (R_SkyboxTexGen,
  ///   R_WobbleskyTexGen of R_AddDrawSurf), the eye, the xray subview and the xray index of the entities, the falloff
  ///   image of the lights, and the world space of a view with a fog light.</para>
  ///   <para>2026-12-20, slice 8: RC_COPY_RENDER of a remote, mirror or xray stage copies the crop of its subview
  ///   into the image the stage takes (ID3BackendDynamicStageImages); the time of the cinematics.</para>
  /// </summary>
  TD3BackendSceneAdapter = class sealed
  strict private
    FMaterials: ID3BackendMaterials;
    FDefs: ID3RenderDefs;
    FCache: ID3VertexCacheAllocator;
    FShadows: ID3BackendShadowAdapter;
    FDynamicStages: ID3BackendDynamicStageImages;
    FAmbientCaches: TDictionary<NativeInt, Integer>;
    FKeptSurfaces: TList<ID3TriSurface>;
    FPartialSurfaces: Integer;
    FGuiSurfaces: Integer;
    function AmbientCache(const ASurface: ID3TriSurface): Integer;
    function Allocate(const AVerts: TArray<TD3DrawVert>): Integer;
    function AmbientSurface(const ASurface: TD3DrawSurf; const ASpaces: ID3BackendSpaceMap): TD3BackendSurface;
    function LightSurface(const ASurface: TD3DrawSurf; const ASpaces: ID3BackendSpaceMap): TD3BackendSurface;
    function LightSurfaces(const ASurfaces: TArray<TD3DrawSurf>;
      const ASpaces: ID3BackendSpaceMap): TArray<TD3BackendSurface>;
    function Light(const ASceneLight: TD3SceneLight; const ASpaces: ID3BackendSpaceMap): TD3BackendLight;
    function SkyTexCoords(const ASurface: TD3DrawSurf; const ABackendSurface: TD3BackendSurface;
      const ASpace: TD3BackendSpace; const AScene: TD3SceneResult): Integer;
    procedure AddCommands(const AScene: TD3SceneResult; const ACommands: TList<TD3BackendCommand>);
    function CopyRenderCommand(const ASubview: TD3SubviewRequest;
      const ASubviewScene: TD3SceneResult): TD3BackendCommand;
  public
    /// <summary>
    ///   The adapter on the materials of the backend, the definitions of the world of the frontend (the entities for
    ///   their model matrix, the lights for their shader and projection) and the vertex cache of the frame
    ///   (EArgumentNilException if one is nil); AShadows may be nil
    /// </summary>
    constructor Create(const AMaterials: ID3BackendMaterials; const ADefs: ID3RenderDefs;
      const ACache: ID3VertexCacheAllocator; const AShadows: ID3BackendShadowAdapter); overload;
    /// <summary>
    ///   The adapter with the images of the subview stages (slice 8): the copy of a remote, mirror or xray stage
    ///   goes into the image it gives; without them (the other constructor, or nil) such a copy is an
    ///   ED3BackendException
    /// </summary>
    constructor Create(const AMaterials: ID3BackendMaterials; const ADefs: ID3RenderDefs;
      const ACache: ID3VertexCacheAllocator; const AShadows: ID3BackendShadowAdapter;
      const ADynamicStages: ID3BackendDynamicStageImages); overload;
    destructor Destroy; override;
    /// <summary>
    ///   A new frame: the handles of the vertex cache of the frame before are forgotten (call it with
    ///   idVertexCache::EndFrame of the cache)
    /// </summary>
    procedure BeginFrame;
    /// <summary>The view of the backend of the scene (its own view only: not the subviews)</summary>
    function View(const AScene: TD3SceneResult): TD3BackendView;
    /// <summary>
    ///   The commands of the scene, as R_RenderView issues them: the commands of every subview with a view, in their
    ///   order and depth first (a stage that renders a view, remote, mirror or xray, then copies it into its image:
    ///   RC_COPY_RENDER, slice 8), then RC_DRAW_VIEW of the view
    /// </summary>
    function Commands(const AScene: TD3SceneResult): TArray<TD3BackendCommand>;
    /// <summary>The surfaces put in the cache with positions and texture coordinates only (no whole vertexes)</summary>
    property PartialSurfaces: Integer read FPartialSurfaces;
    /// <summary>The guis on the surfaces of the views adapted, which are not drawn</summary>
    property GuiSurfaces: Integer read FGuiSurfaces;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.ViewSetup,
  DelphiDoom.D3Render.LightDef,
  DelphiDoom.D3Render.DrawViewPlan,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.ViewSpaces,
  DelphiDoom.D3Backend.DrawVertConverter,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.LightMaterial.Intf,
  DelphiDoom.D3Backend.ShaderMaterial.Intf,
  DelphiDoom.D3Backend.SkyTexGen;

const
  // R_RenderView: parms->floatTime = parms->renderView.time * 0.001f
  D3_MILLISECONDS_TO_SECONDS: Single = 0.001;

resourcestring
  SSceneAdapterMaterialsNil = 'The scene adapter needs the materials of the backend';
  SSceneAdapterDefsNil = 'The scene adapter needs the definitions of the world';
  SSceneAdapterCacheNil = 'The scene adapter needs the vertex cache';
  SSceneAdapterNoLight = 'The view light %d is not a light of the world';
  SSceneAdapterWobbleSky = 'The wobble sky %s is not a material of the shader passes';
  SSceneAdapterNoShadows =
    'The light %d has shadows and the scene adapter has no shadow adapter (the stencil shadows are slice 3)';
  SSceneAdapterNoDynamicStages =
    'The stage %d of %s renders a subview and the scene adapter has no images of the subview stages';
  SSceneAdapterSubviewKind = 'The subview of the stage %d of %s is not of a stage';

{ TD3BackendSceneAdapter }

constructor TD3BackendSceneAdapter.Create(const AMaterials: ID3BackendMaterials; const ADefs: ID3RenderDefs;
  const ACache: ID3VertexCacheAllocator; const AShadows: ID3BackendShadowAdapter);
begin
  Create(AMaterials, ADefs, ACache, AShadows, nil);
end;

constructor TD3BackendSceneAdapter.Create(const AMaterials: ID3BackendMaterials; const ADefs: ID3RenderDefs;
  const ACache: ID3VertexCacheAllocator; const AShadows: ID3BackendShadowAdapter;
  const ADynamicStages: ID3BackendDynamicStageImages);
begin
  inherited Create;
  if not Assigned(AMaterials) then
    raise EArgumentNilException.Create(SSceneAdapterMaterialsNil);
  if not Assigned(ADefs) then
    raise EArgumentNilException.Create(SSceneAdapterDefsNil);
  if not Assigned(ACache) then
    raise EArgumentNilException.Create(SSceneAdapterCacheNil);
  FMaterials := AMaterials;
  FDefs := ADefs;
  FCache := ACache;
  FShadows := AShadows;
  FDynamicStages := ADynamicStages;
  FAmbientCaches :=TDictionary<NativeInt, Integer>.Create;
  FKeptSurfaces := TList<ID3TriSurface>.Create;
end;

destructor TD3BackendSceneAdapter.Destroy;
begin
  FKeptSurfaces.Free;
  FAmbientCaches.Free;
  inherited Destroy;
end;

procedure TD3BackendSceneAdapter.BeginFrame;
begin
  FAmbientCaches.Clear;
  FKeptSurfaces.Clear;
  if Assigned(FShadows) then
    FShadows.BeginFrame;
end;

function TD3BackendSceneAdapter.Allocate(const AVerts: TArray<TD3DrawVert>): Integer;
begin
  // the original gives no cache to a surface without vertexes
  if Length(AVerts) = 0 then
    Exit(D3_NO_VERTEX_CACHE);
  Result := FCache.AllocFrameTemp(AVerts);
end;

function TD3BackendSceneAdapter.AmbientCache(const ASurface: ID3TriSurface): Integer;
var
  LKey: NativeInt;
  LWhole: Boolean;
begin
  // R_CreateAmbientCache: once for the triangles (tri->ambientCache); the surface is kept until BeginFrame, so its
  // address names it for the whole frame
  LKey := NativeInt(Pointer(ASurface));
  if FAmbientCaches.TryGetValue(LKey, Result) then
    Exit;
  Result := Allocate(TD3DrawVertConverter.FromSurface(ASurface, LWhole));
  if not LWhole then
    Inc(FPartialSurfaces);
  FAmbientCaches.Add(LKey, Result);
  FKeptSurfaces.Add(ASurface);
end;

function TD3BackendSceneAdapter.AmbientSurface(const ASurface: TD3DrawSurf;
  const ASpaces: ID3BackendSpaceMap): TD3BackendSurface;
begin
  Result := Default(TD3BackendSurface);
  Result.Space := ASpaces.SpaceOf(ASurface.EntityHandle);
  Result.Material := FMaterials.FindMaterial(ASurface.MaterialName);
  Result.ShaderRegisters := ASurface.ShaderRegisters;
  Result.ScissorRect := ASurface.ScissorRect;
  if ASurface.IsDecal then
  begin
    // the colours of the decal are those of this view: its own vertexes
    Result.Geometry.NumVerts := Length(ASurface.DecalVerts);
    Result.Geometry.AmbientCache := Allocate(TD3DrawVertConverter.FromDecal(ASurface.DecalVerts));
    Result.Geometry.Indexes := ASurface.DecalIndexes;
  end
  else if Assigned(ASurface.Ambient) then
  begin
    Result.Geometry.NumVerts := ASurface.Ambient.NumVerts;
    Result.Geometry.AmbientCache := AmbientCache(ASurface.Ambient);
    Result.Geometry.Indexes := ASurface.Ambient.Indexes;
  end
  else
    Result.Geometry.AmbientCache := D3_NO_VERTEX_CACHE;
end;

function TD3BackendSceneAdapter.LightSurface(const ASurface: TD3DrawSurf;
  const ASpaces: ID3BackendSpaceMap): TD3BackendSurface;
begin
  Result := Default(TD3BackendSurface);
  Result.Space := ASpaces.SpaceOf(ASurface.EntityHandle);
  Result.Material := FMaterials.FindMaterial(ASurface.MaterialName);
  Result.ShaderRegisters := ASurface.ShaderRegisters;
  Result.ScissorRect := ASurface.ScissorRect;
  Result.Geometry.AmbientCache := D3_NO_VERTEX_CACHE;
  if ASurface.HasGeometry and Assigned(ASurface.Ambient) then
  begin
    // the light triangles share the vertexes of the ambient surface (lightTris->ambientCache = ambientTris->...)
    Result.Geometry.NumVerts := ASurface.Ambient.NumVerts;
    Result.Geometry.AmbientCache := AmbientCache(ASurface.Ambient);
    Result.Geometry.Indexes := ASurface.LightTris.Indexes;
  end;
end;

function TD3BackendSceneAdapter.LightSurfaces(const ASurfaces: TArray<TD3DrawSurf>;
  const ASpaces: ID3BackendSpaceMap): TArray<TD3BackendSurface>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(ASurfaces));
  for LIndex := 0 to High(ASurfaces) do
    Result[LIndex] := LightSurface(ASurfaces[LIndex], ASpaces);
end;

function TD3BackendSceneAdapter.Light(const ASceneLight: TD3SceneLight;
  const ASpaces: ID3BackendSpaceMap): TD3BackendLight;
var
  LParms: TD3RenderLightParms;
  LShader: AnsiString;
  LDefinition: TD3RenderLightLocal;
  LIndex: Integer;
  LLightMaterial: ID3BackendLightMaterial;
begin
  if not FDefs.GetRenderLight(ASceneLight.Handle, LParms) then
    raise ED3BackendException.CreateFmt(SSceneAdapterNoLight, [ASceneLight.Handle]);
  Result := Default(TD3BackendLight);

  // R_DeriveLightData: a light without a shader takes the default of its kind
  LShader := LParms.Shader;
  if LShader = '' then
    if LParms.PointLight then
      LShader := D3_DEFAULT_POINT_LIGHT
    else
      LShader := D3_DEFAULT_PROJECTED_LIGHT;
  Result.Material := FMaterials.FindMaterial(LShader);
  if Supports(Result.Material, ID3BackendLightMaterial, LLightMaterial) then
    Result.FalloffImage := LLightMaterial.LightFalloffImage;
  // R_DeriveLightData (2026-12-20): the falloff of the default shader of the kind of the light when its shader has none
  if not Assigned(Result.FalloffImage) then
  begin
    if LParms.PointLight then
      LShader := D3_DEFAULT_POINT_LIGHT
    else
      LShader := D3_DEFAULT_PROJECTED_LIGHT;
    if Supports(FMaterials.FindMaterial(LShader), ID3BackendLightMaterial, LLightMaterial) then
      Result.FalloffImage := LLightMaterial.LightFalloffImage;
  end;
  Result.ShaderRegisters := ASceneLight.ShaderRegisters;
  Result.LocalInteractions := LightSurfaces(ASceneLight.LocalInteractions, ASpaces);
  Result.GlobalInteractions := LightSurfaces(ASceneLight.GlobalInteractions, ASpaces);
  Result.TranslucentInteractions := LightSurfaces(ASceneLight.TranslucentInteractions, ASpaces);
  Result.HasInteractions := Length(Result.LocalInteractions) + Length(Result.GlobalInteractions) +
    Length(Result.TranslucentInteractions) > 0;

  Result.Parms.ScissorRect := ASceneLight.ScissorRect;
  Result.Parms.ViewInsideLight := ASceneLight.ViewInsideLight;
  Result.Parms.ViewSeesGlobalLightOrigin := ASceneLight.ViewSeesGlobalLightOrigin;
  Result.Parms.ProjectedLight := ASceneLight.ProjectedLight;
  Result.Parms.FogLight := ASceneLight.FogLight;
  Result.Parms.BlendLight := ASceneLight.BlendLight;
  Result.Parms.FogPlane := ASceneLight.FogPlane;
  // the projection and the origin are those of the definition (the frontend does not put them in the view light)
  LDefinition := TD3RenderLightLocal.Create(ASceneLight.Handle);
  try
    LDefinition.Parms := LParms;
    LDefinition.Derive;
    Result.Parms.GlobalLightOrigin := LDefinition.GlobalLightOrigin;
    for LIndex := 0 to 3 do
      Result.Parms.LightProject[LIndex] := LDefinition.LightProject[LIndex];
  finally
    LDefinition.Free;
  end;
  // fog lights will need to draw the light frustum triangles, so make sure they are in the vertex cache
  if ASceneLight.FogLight then
  begin
    Result.Parms.FrustumTrisNumVerts := Length(ASceneLight.FrustumVerts);
    Result.Parms.FrustumTrisCache := Allocate(TD3DrawVertConverter.FromPositions(ASceneLight.FrustumVerts));
    Result.Parms.FrustumTrisIndexes := ASceneLight.FrustumIndexes;
  end;

  if Assigned(FShadows) then
    FShadows.AdaptShadows(ASceneLight, ASpaces, Result)
  else if Length(ASceneLight.GlobalShadows) + Length(ASceneLight.LocalShadows) > 0 then
    raise ED3BackendException.CreateFmt(SSceneAdapterNoShadows, [ASceneLight.Handle]);
end;

function TD3BackendSceneAdapter.SkyTexCoords(const ASurface: TD3DrawSurf; const ABackendSurface: TD3BackendSurface;
  const ASpace: TD3BackendSpace; const AScene: TD3SceneResult): Integer;
var
  LTexgen: TMaterialTexgen;
  LIndex: Integer;
  LVertices: TArray<TD3DrawVert>;
  LWhole: Boolean;
  LShaderMaterial: ID3BackendShaderMaterial;
  LCoordinates: TArray<Single>;
begin
  Result := D3_NO_VERTEX_CACHE;
  // idMaterial::Texgen: the texgen of the first stage that has one
  LTexgen := TMaterialTexgen.Explicit;
  for LIndex := 0 to ABackendSurface.Material.NumStages - 1 do
    if ABackendSurface.Material.Stage(LIndex).Texture.Texgen <> TMaterialTexgen.Explicit then
    begin
      LTexgen := ABackendSurface.Material.Stage(LIndex).Texture.Texgen;
      Break;
    end;
  if not (LTexgen in [TMaterialTexgen.SkyboxCube, TMaterialTexgen.WobbleSkyCube]) then
    Exit;
  if ASurface.IsDecal then
    LVertices := TD3DrawVertConverter.FromDecal(ASurface.DecalVerts)
  else if Assigned(ASurface.Ambient) then
    LVertices := TD3DrawVertConverter.FromSurface(ASurface.Ambient, LWhole)
  else
    Exit;
  if LTexgen = TMaterialTexgen.SkyboxCube then
    LCoordinates := TD3SkyTexGen.Skybox(LVertices, ASpace.ModelMatrix, AScene.RenderView.ViewOrigin)
  else
  begin
    if not Supports(ABackendSurface.Material, ID3BackendShaderMaterial, LShaderMaterial) then
      raise ED3BackendException.CreateFmt(SSceneAdapterWobbleSky, [string(ABackendSurface.Material.Name)]);
    LCoordinates := TD3SkyTexGen.Wobblesky(LVertices, ASpace.ModelMatrix, AScene.RenderView.ViewOrigin,
      ABackendSurface.ShaderRegisters[LShaderMaterial.TexGenRegister(0)],
      ABackendSurface.ShaderRegisters[LShaderMaterial.TexGenRegister(1)],
      ABackendSurface.ShaderRegisters[LShaderMaterial.TexGenRegister(2)],
      AScene.RenderView.Time * D3_MILLISECONDS_TO_SECONDS);
  end;
  Result := Allocate(TD3SkyTexGen.Pack(LCoordinates));
end;

function TD3BackendSceneAdapter.View(const AScene: TD3SceneResult): TD3BackendView;
var
  LSetup: TD3ViewSetup;
  LSpacesObject: TD3BackendViewSpaces;
  LSpaces: ID3BackendSpaceMap;
  LIndex: Integer;
begin
  Result := Default(TD3BackendView);
  LSetup := TD3ViewSetup.Create(AScene.RenderView);
  try
    Result.HasViewEntities := Length(AScene.ViewEntities) > 0;
    Result.IsMirror := AScene.RenderView.IsMirror;
    Result.Viewport := AScene.RenderView.Viewport;
    Result.Scissor := LSetup.Scissor;
    Result.ProjectionMatrix := LSetup.ProjectionMatrix;
    // the clock of the cinematics: floatTime + renderView.shaderParms[11]
    Result.FloatTime := LSetup.FloatTime;
    Result.CinematicTimeOffset := AScene.RenderView.ShaderParms[D3_SHADERPARM_CINEMATIC_TIME];
    if AScene.RenderView.HasClipPlane then
    begin
      Result.NumClipPlanes := 1;
      Result.ClipPlane := AScene.RenderView.ClipPlane;
    end;
    LSpacesObject := TD3BackendViewSpaces.Create(FDefs, AScene.ViewEntities, LSetup.ModelViewMatrix);
  finally
    LSetup.Free;
  end;
  LSpaces := LSpacesObject;

  SetLength(Result.DrawSurfs, Length(AScene.DrawSurfs));
  for LIndex := 0 to High(AScene.DrawSurfs) do
    Result.DrawSurfs[LIndex] := AmbientSurface(AScene.DrawSurfs[LIndex], LSpaces);
  SetLength(Result.Lights, Length(AScene.ViewLights));
  for LIndex := 0 to High(AScene.ViewLights) do
  begin
    Result.Lights[LIndex] := Light(AScene.ViewLights[LIndex], LSpaces);
    // RB_FogPass draws the frustum of a fog light in the world space
    if Result.Lights[LIndex].Parms.FogLight then
      LSpaces.SpaceOf(D3_WORLD_SPACE);
  end;
  // after the lights: a prelight shadow adds the world space
  Result.Spaces := LSpacesObject.Spaces;
  Result.WorldSpace := LSpacesObject.WorldSpace;
  Result.HasWorldSpace := Result.WorldSpace <> D3_NO_SPACE;
  Result.IsXraySubview := AScene.RenderView.IsXraySubview;
  Result.ViewOrigin := AScene.RenderView.ViewOrigin;
  // R_AddDrawSurf: the skies need their dynamic texture coordinates
  for LIndex := 0 to High(AScene.DrawSurfs) do
    Result.DrawSurfs[LIndex].DynamicTexCoords := SkyTexCoords(AScene.DrawSurfs[LIndex], Result.DrawSurfs[LIndex],
      Result.Spaces[Result.DrawSurfs[LIndex].Space], AScene);
  Result.Passes := TD3DrawViewPlan.Plan(AScene);
  Inc(FGuiSurfaces, Length(AScene.GuiSurfaces));
end;

procedure TD3BackendSceneAdapter.AddCommands(const AScene: TD3SceneResult;
  const ACommands: TList<TD3BackendCommand>);
var
  LSubview: TD3SubviewRequest;
begin
  // R_GenerateSubViews comes before R_AddDrawViewCmd: the subviews are drawn first
  for LSubview in AScene.Subviews do
  begin
    if LSubview.SceneIndex < 0 then
      Continue;
    AddCommands(AScene.SubviewScenes[LSubview.SceneIndex], ACommands);
    // R_RemoteRender, R_MirrorRender, R_XrayRender: CaptureRenderToImage of the image of the stage
    if LSubview.Kind <> TD3SubviewKind.MirrorSurface then
      ACommands.Add(CopyRenderCommand(LSubview, AScene.SubviewScenes[LSubview.SceneIndex]));
  end;
  ACommands.Add(TD3BackendCommand.MakeDrawView(View(AScene)));
end;

function TD3BackendSceneAdapter.CopyRenderCommand(const ASubview: TD3SubviewRequest;
  const ASubviewScene: TD3SceneResult): TD3BackendCommand;
var
  LKind: TMaterialDynamicImage;
  LViewport: TD3ScreenRect;
begin
  if not Assigned(FDynamicStages) then
    raise ED3BackendException.CreateFmt(SSceneAdapterNoDynamicStages, [ASubview.Stage.StageIndex,
      string(ASubview.MaterialName)]);
  case ASubview.Kind of
    TD3SubviewKind.RemoteRender:
      LKind := TMaterialDynamicImage.RemoteRender;
    TD3SubviewKind.MirrorRender:
      LKind := TMaterialDynamicImage.MirrorRender;
    TD3SubviewKind.XRayRender:
      LKind := TMaterialDynamicImage.XRayRender;
  else
    raise ED3BackendException.CreateFmt(SSceneAdapterSubviewKind, [ASubview.Stage.StageIndex,
      string(ASubview.MaterialName)]);
  end;
  // the crop of the subview is the whole viewport of its view (x and y of the crop are 0); the stage takes its
  // image now, before the view of the surface is drawn
  LViewport := ASubviewScene.RenderView.Viewport;
  Result := TD3BackendCommand.MakeCopyRender(0, 0, LViewport.X2 - LViewport.X1 + 1, LViewport.Y2 - LViewport.Y1 + 1,
    FDynamicStages.CaptureImage(FMaterials.FindMaterial(ASubview.MaterialName), ASubview.Stage.StageIndex, LKind));
end;

function TD3BackendSceneAdapter.Commands(const AScene: TD3SceneResult): TArray<TD3BackendCommand>;
var
  LCommands: TList<TD3BackendCommand>;
begin
  LCommands := TList<TD3BackendCommand>.Create;
  try
    AddCommands(AScene, LCommands);
    Result := LCommands.ToArray;
  finally
    LCommands.Free;
  end;
end;

end.
