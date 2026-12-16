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
  DelphiDoom.D3Game.Local, DelphiDoom.D3Game.RenderPresentation.Intf, DelphiDoom.Doom3.RenderSummary.Types;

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
  public
    /// <summary>Over the game and its presenter (nil: no shadow is counted as of an MD5 model)</summary>
    constructor Create(const AGame: TD3GameLocal; const APresenter: ID3RenderPresentation);
    /// <summary>Renders and counts; without a render world or a player the result is zero</summary>
    function Run: TD3RenderSummaryResult;
  end;

implementation

uses
  System.SysUtils, System.Math, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Mat3, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Render.Types, DelphiDoom.D3Render.ScreenRect, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Scenes.Intf;

const
  // pm_normalviewheight of the player
  EYE_HEIGHT = 68;
  NUM_VIEWS = 8;

{ TD3RenderSummary }

constructor TD3RenderSummary.Create(const AGame: TD3GameLocal; const APresenter: ID3RenderPresentation);
begin
  inherited Create;
  FGame := AGame;
  FPresenter := APresenter;
end;

function TD3RenderSummary.Run: TD3RenderSummaryResult;
var
  LScenes: ID3RenderScenes;
  LPlayer: TD3Entity;
  LEye: TGeoVec3;
  LView: TD3RenderView;
  LScene: TD3SceneResult;
  LLight: TD3SceneLight;
  LSurface: TD3DrawSurf;
  LStep: Integer;
  LYaw, LSin, LCos: Single;
begin
  Result := Default(TD3RenderSummaryResult);
  LPlayer := FGame.GetLocalPlayer;
  if not Assigned(LPlayer) or not Supports(FGame.RenderWorld, ID3RenderScenes, LScenes) then
    Exit;
  LEye := TGeoVec3.Make(LPlayer.GetPhysics.GetOrigin.X, LPlayer.GetPhysics.GetOrigin.Y,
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
    LView.ViewAxis := TGeoMat3.Make(LCos, LSin, 0, -LSin, LCos, 0, 0, 0, 1);
    LView.FovX := 90;
    LView.FovY := 90;
    LView.Viewport := TD3ScreenRect.Make(0, 0, 639, 479);
    LView.ZNear := D3_DEFAULT_ZNEAR;
    LView.Time := FGame.GetTime;
    LScene := LScenes.RenderScene(LView);
    Inc(Result.Views);
    Inc(Result.AmbientSurfaces, Length(LScene.DrawSurfs));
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
end;

end.
