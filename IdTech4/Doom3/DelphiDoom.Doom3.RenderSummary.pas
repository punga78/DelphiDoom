{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the render summary                    }
{                                                                              }
{  Renders eight views from the eye of the player in the render world of the   }
{  game (what the game presented to it) and counts what the frontend makes.    }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.RenderSummary;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.Materials.Intf,
  DelphiDoom.D3Game.Local,
  DelphiDoom.D3Game.RenderPresentation.Intf, DelphiDoom.Doom3.RenderSummary.Types, DelphiDoom.Doom3.SceneObserver;

type
  /// <summary>
  ///   The summary of the rendering of <c>Doom3 -headless</c>: eight views (fov 90, 640x480) from the eye of the
  ///   local player, every 45 degrees of yaw from 0, in the render world of the game with the definitions the game
  ///   presented (<c>TD3RenderPresenter</c>); it adds nothing to the world. The game and the presenter are not owned
  /// </summary>
  TD3RenderSummary = class
  strict private
    FGame: TD3GameLocal;
    FPresenter: ID3RenderPresentation;
    FMaterials: ID3RenderMaterials;
    FOnScene: TD3SceneObserver;
    procedure CountDefinitions(var AResult: TD3RenderSummaryResult);
    procedure CountDecals(var AResult: TD3RenderSummaryResult);
    procedure CountParticleEntities(var AResult: TD3RenderSummaryResult);
    procedure CountStaticFileEntities(var AResult: TD3RenderSummaryResult);
    function GetEntityDef(const AHandle: Integer; out AParms: TD3RenderEntityParms): Boolean;
    class procedure CountParticleSurface(const ASurface: TD3DrawSurf; var AResult: TD3RenderSummaryResult); static;
    procedure CountSubviews(const AScene: TD3SceneResult; const ADepth: Integer;
      var AResult: TD3RenderSummaryResult);
    class function LightShaderName(const AParms: TD3RenderLightParms): AnsiString; static;
  public
    /// <summary>
    ///   Over the game and its presenter (nil: no shadow is counted as of an MD5 model) and the materials of the world
    ///   (nil: every light with a prelight model is counted as flowing through the portals)
    /// </summary>
    constructor Create(const AGame: TD3GameLocal; const APresenter: ID3RenderPresentation;
      const AMaterials: ID3RenderMaterials = nil);
    /// <summary>Renders and counts; without a render world or a player the result is zero</summary>
    function Run: TD3RenderSummaryResult;
    /// <summary>Called with every view rendered by Run (the guis of the summary); nil: nobody</summary>
    property OnScene: TD3SceneObserver read FOnScene write FOnScene;
  end;

implementation

uses
  System.SysUtils, System.Math, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Material.Intf, DelphiDoom.D3Render.Defs.Intf, DelphiDoom.D3Render.Scenes.Intf,
  DelphiDoom.D3Render.DrawPass.Types, DelphiDoom.D3Render.DrawViewPlan, DelphiDoom.D3Render.Decal.Types,
  DelphiDoom.D3Render.Decals.Intf, DelphiDoom.D3Render.ParticleModel.Intf,
  DelphiDoom.D3Render.ParticleSurface.Intf, DelphiDoom.D3Render.ModelSurfaces.Intf,
  DelphiDoom.D3Render.StaticFileModel.Intf, DelphiDoom.D3Render.EntityHandles.Intf,
  DelphiDoom.D3Render.LightHandles.Intf;

const
  // pm_normalviewheight of the player
  EYE_HEIGHT = 68;
  NUM_VIEWS = 8;

{ TD3RenderSummary }

constructor TD3RenderSummary.Create(const AGame: TD3GameLocal; const APresenter: ID3RenderPresentation;
  const AMaterials: ID3RenderMaterials);
begin
  inherited Create;
  FGame := AGame;
  FPresenter := APresenter;
  FMaterials := AMaterials;
end;

function TD3RenderSummary.Run: TD3RenderSummaryResult;
var
  LScenes: ID3RenderScenes;
  LPlayer: TD3Entity;
  LEye: TIdVec3;
  LView: TD3RenderView;
  LScene: TD3SceneResult;
  LLight: TD3SceneLight;
  LSurface: TD3DrawSurf;
  LGui: TD3GuiSurface;
  LSubview: TD3SubviewRequest;
  LPass: TD3DrawPass;
  LStep: Integer;
  LYaw, LSin, LCos: Single;
begin
  Result := Default(TD3RenderSummaryResult);
  LPlayer := FGame.GetLocalPlayer;
  if not Assigned(LPlayer) or not Supports(FGame.RenderWorld, ID3RenderScenes, LScenes) then
    Exit;
  LEye := TIdVec3.Create(LPlayer.GetPhysics.GetOrigin.X, LPlayer.GetPhysics.GetOrigin.Y,
    LPlayer.GetPhysics.GetOrigin.Z + EYE_HEIGHT);
  for LStep := 0 to NUM_VIEWS - 1 do
  begin
    LYaw := DegToRad(LStep * 360 / NUM_VIEWS);
    LSin := Sin(LYaw);
    LCos := Cos(LYaw);
    LView := Default(TD3RenderView);
    LView.ViewOrigin := LEye;
    LView.InitialViewAreaOrigin := LEye;
    // forward, left, up
    LView.ViewAxis := TIdMat3.Create(LCos, LSin, 0, -LSin, LCos, 0, 0, 0, 1);
    LView.FovX := 90;
    LView.FovY := 90;
    LView.Viewport := TD3ScreenRect.Make(0, 0, 639, 479);
    LView.ZNear := D3_DEFAULT_ZNEAR;
    LView.Time := FGame.GetTime;
    // idPlayer::CalculateRenderView: the view of the player suppresses its own body (viewID = clientNum + 1)
    LView.ViewId := LPlayer.EntityNumber + 1;
    LScene := LScenes.RenderScene(LView);
    if Assigned(FOnScene) then
      FOnScene(LView, LScene);
    Inc(Result.Views);
    for LPass in TD3DrawViewPlan.Plan(LScene) do
    begin
      Inc(Result.DrawPasses);
      case LPass.Kind of
        TD3DrawPassKind.BeginLight:
          Inc(Result.LightPasses);
        TD3DrawPassKind.FogLight:
          Inc(Result.FogPasses);
        TD3DrawPassKind.BlendLight:
          Inc(Result.BlendPasses);
      end;
    end;
    Inc(Result.AmbientSurfaces, Length(LScene.DrawSurfs));
    for LSurface in LScene.DrawSurfs do
    begin
      if LSurface.IsDecal then
        Inc(Result.DecalSurfaces);
      CountParticleSurface(LSurface, Result);
    end;
    Inc(Result.GuiSurfaces, Length(LScene.GuiSurfaces));
    for LGui in LScene.GuiSurfaces do
      if LGui.EntityGui > 0 then
        Inc(Result.EntityGuiSurfaces);
    Inc(Result.Subviews, Length(LScene.Subviews));
    CountSubviews(LScene, 0, Result);
    for LSubview in LScene.Subviews do
      if LSubview.Kind in [TD3SubviewKind.MirrorRender, TD3SubviewKind.MirrorSurface] then
        Inc(Result.MirrorSubviews);
    Inc(Result.ViewLights, Length(LScene.ViewLights));
    for LLight in LScene.ViewLights do
    begin
      if LLight.ProjectedLight then
        Inc(Result.ProjectedViewLights);
      if LLight.FogLight then
        Inc(Result.FogLights);
      if LLight.BlendLight then
        Inc(Result.BlendLights);
      for LSurface in LLight.GlobalInteractions + LLight.LocalInteractions + LLight.TranslucentInteractions do
      begin
        Inc(Result.LightSurfaces);
        if LLight.ProjectedLight then
          Inc(Result.ProjectedLightSurfaces);
        if LSurface.HasGeometry then
        begin
          Inc(Result.LightSurfacesWithTriangles);
          Inc(Result.LitIndexes, Length(LSurface.LightTris.Indexes));
        end;
      end;
      for LSurface in LLight.GlobalShadows + LLight.LocalShadows do
      begin
        Inc(Result.Shadows);
        if LLight.ProjectedLight then
          Inc(Result.ProjectedShadows);
        if Assigned(FPresenter) and (LSurface.EntityHandle <> D3_WORLD_SPACE) and
          FPresenter.IsMd5Handle(LSurface.EntityHandle) then
          Inc(Result.Md5Shadows);
        if not LSurface.HasGeometry then
          Continue;
        Inc(Result.ShadowVolumes);
        if LSurface.EntityHandle = D3_WORLD_SPACE then
          Inc(Result.PrelightShadows)
        else if LSurface.ShadowVolume.UsesAmbientVertexes then
          Inc(Result.TurboShadows)
        else
          Inc(Result.StaticShadows);
      end;
    end;
  end;
  Result.Interactions := LScenes.NumInteractions;
  CountDefinitions(Result);
  CountDecals(Result);
  CountParticleEntities(Result);
  CountStaticFileEntities(Result);
end;

class procedure TD3RenderSummary.CountParticleSurface(const ASurface: TD3DrawSurf;
  var AResult: TD3RenderSummaryResult);
var
  LParticles: ID3ParticleSurface;
begin
  if not Supports(ASurface.Ambient, ID3ParticleSurface, LParticles) then
    Exit;
  Inc(AResult.ParticleSurfaces);
  Inc(AResult.LiveParticles, LParticles.NumParticles);
  Inc(AResult.ParticleIndexes, ASurface.Ambient.NumIndexes);
end;

function TD3RenderSummary.GetEntityDef(const AHandle: Integer; out AParms: TD3RenderEntityParms): Boolean;
var
  LHandles: ID3RenderEntityHandles;
begin
  // a freed handle (the effects free their definitions) is skipped without the message of GetRenderEntity
  if Supports(FGame.RenderWorld, ID3RenderEntityHandles, LHandles) and not LHandles.IsEntityDef(AHandle) then
  begin
    AParms := Default(TD3RenderEntityParms);
    Exit(False);
  end;
  Result := FGame.RenderWorld.Defs.GetRenderEntity(AHandle, AParms);
end;

procedure TD3RenderSummary.CountParticleEntities(var AResult: TD3RenderSummaryResult);
var
  LDefs: ID3RenderDefs;
  LParms: TD3RenderEntityParms;
  LHandle: Integer;
begin
  LDefs := FGame.RenderWorld.Defs;
  for LHandle := 0 to LDefs.NumEntityDefs - 1 do
    if GetEntityDef(LHandle, LParms) and Supports(LParms.Model, ID3ParticleRenderModel) then
      Inc(AResult.ParticleEntities);
end;

procedure TD3RenderSummary.CountStaticFileEntities(var AResult: TD3RenderSummaryResult);
var
  LDefs: ID3RenderDefs;
  LParms: TD3RenderEntityParms;
  LSeen: TList<Pointer>;
  LModel: ID3StaticFileModel;
  LSurfaces: ID3RenderModelSurfaces;
  LHandle: Integer;
begin
  LDefs := FGame.RenderWorld.Defs;
  // the distinct models by their address (the resolver gives the same model for the same name)
  LSeen := TList<Pointer>.Create;
  try
    for LHandle := 0 to LDefs.NumEntityDefs - 1 do
    begin
      if not GetEntityDef(LHandle, LParms) or not Supports(LParms.Model, ID3StaticFileModel, LModel) then
        Continue;
      Inc(AResult.StaticFileEntities);
      if LSeen.Contains(Pointer(LModel)) then
        Continue;
      LSeen.Add(Pointer(LModel));
      Inc(AResult.StaticFileModels);
      if LModel.IsDefaultModel then
        Inc(AResult.StaticFileDefaultModels);
      if Supports(LModel, ID3RenderModelSurfaces, LSurfaces) then
        Inc(AResult.StaticFileSurfaces, LSurfaces.NumSurfaces);
      Inc(AResult.StaticFileVertexes, LModel.NumVertexes);
      Inc(AResult.StaticFileIndexes, LModel.NumIndexes);
    end;
  finally
    LSeen.Free;
  end;
end;

procedure TD3RenderSummary.CountDecals(var AResult: TD3RenderSummaryResult);
var
  LDecals: ID3RenderDecals;
  LDefs: ID3RenderDefs;
  LParms: TD3RenderEntityParms;
  LStats: TD3DecalStats;
  LHandle: Integer;
begin
  AResult.GameDecals := FGame.ProjectedDecals;
  AResult.GameOverlays := FGame.ProjectedOverlays;
  if not Supports(FGame.RenderWorld, ID3RenderDecals, LDecals) then
    Exit;
  LDefs := FGame.RenderWorld.Defs;
  for LHandle := 0 to LDefs.NumEntityDefs - 1 do
  begin
    if not GetEntityDef(LHandle, LParms) then
      Continue;
    LStats := LDecals.DecalStats(LHandle);
    if LStats.Indexes > 0 then
    begin
      Inc(AResult.DecalEntities);
      Inc(AResult.DecalBlocks, LStats.Blocks);
      Inc(AResult.DecalTriangles, LStats.Indexes div 3);
    end;
    if LStats.OverlaySurfaces > 0 then
      Inc(AResult.OverlayEntities);
  end;
end;

procedure TD3RenderSummary.CountSubviews(const AScene: TD3SceneResult; const ADepth: Integer;
  var AResult: TD3RenderSummaryResult);
var
  LSubScene: TD3SceneResult;
begin
  for LSubScene in AScene.SubviewScenes do
  begin
    Inc(AResult.SubviewScenes);
    AResult.SubviewDepth := Max(AResult.SubviewDepth, ADepth + 1);
    CountSubviews(LSubScene, ADepth + 1, AResult);
  end;
end;

procedure TD3RenderSummary.CountDefinitions(var AResult: TD3RenderSummaryResult);
var
  LDefs: ID3RenderDefs;
  LLight: TD3RenderLightParms;
  LAreas: TArray<Integer>;
  LSeen: TList<Integer>;
  LHandle, LArea: Integer;
  LMaterial: ID3RenderMaterial;
  LDuplicate: Boolean;
  LLightHandles: ID3RenderLightHandles;
begin
  LDefs := FGame.RenderWorld.Defs;
  // a freed light (the muzzle flash of a weapon) is skipped without the message of GetRenderLight
  if not Supports(FGame.RenderWorld, ID3RenderLightHandles, LLightHandles) then
    LLightHandles := nil;
  LSeen := TList<Integer>.Create;
  try
    LHandle := 0;
    while LHandle < LDefs.NumLightDefs do
    begin
      if ((not Assigned(LLightHandles)) or LLightHandles.IsLightDef(LHandle)) and LDefs.GetRenderLight(LHandle,
        LLight) then
      begin
        Inc(AResult.LightDefs);
        LAreas := LDefs.LightAreas(LHandle);
        Inc(AResult.LightRefs, Length(LAreas));
        LMaterial := nil;
        if Assigned(FMaterials) then
          LMaterial := FMaterials.FindMaterial(LightShaderName(LLight));
        if Assigned(LLight.PrelightModel) and (not Assigned(LMaterial) or LMaterial.Info.LightCastsShadows) then
        begin
          Inc(AResult.FlowLights);
          Inc(AResult.FlowRefs, Length(LAreas));
          LSeen.Clear;
          LDuplicate := False;
          for LArea in LAreas do
            if LSeen.Contains(LArea) then
              LDuplicate := True
            else
              LSeen.Add(LArea);
          if LDuplicate then
            Inc(AResult.FlowDuplicateLights);
        end;
      end;
      Inc(LHandle);
    end;
  finally
    LSeen.Free;
  end;
end;

class function TD3RenderSummary.LightShaderName(const AParms: TD3RenderLightParms): AnsiString;
begin
  Result := AParms.Shader;
  if Result <> '' then
    Exit;
  if AParms.PointLight then
    Result := D3_DEFAULT_POINT_LIGHT
  else
    Result := D3_DEFAULT_PROJECTED_LIGHT;
end;

end.
