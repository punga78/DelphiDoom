{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the stencil shadows of a light                 }
{                                                                              }
{  Port of RB_StencilShadowPass and RB_T_Shadow (draw_common.cpp) and of       }
{  RB_DrawShadowElementsWithCounters (tr_render.cpp) of the Doom 3 GPL Source  }
{  Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.     }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source  }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.StencilShadowPass;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.D3Backend.DrawSettings.Intf,
  DelphiDoom.D3Backend.LightPassSettings.Intf,
  DelphiDoom.D3Backend.Images.Intf,
  DelphiDoom.D3Backend.ShadowCache.Intf,
  DelphiDoom.D3Backend.Shadow.Types,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.ViewState,
  DelphiDoom.D3Backend.SurfaceChain.Types,
  DelphiDoom.D3Backend.SurfaceChainRenderer;

type
  /// <summary>
  ///   The shadow volumes of a list of a light into the stencil buffer (the volumes face inside). The stencil test is
  ///   on and the stencil holds 128 where the light may reach. A volume the view may be inside of (not "external")
  ///   first preloads the stencil with the volumes clipped by the near or far plane (the patent-free work around:
  ///   decrement on the front faces, increment on the back faces where the depth test fails or passes), then every
  ///   volume is drawn depth-pass (increment on the front faces, decrement on the back faces). There is no two-sided
  ///   stencil: the GPL source draws the two faces in two calls whatever r_useTwoSidedStencil says
  /// </summary>
  TD3StencilShadowPass = class sealed
  strict private
    FDevice: ID3GlDevice;
    FState: ID3GlState;
    FDrawSettings: ID3BackendDrawSettings;
    FSettings: ID3LightPassSettings;
    FImages: ID3BackendImages;
    FShadowCache: ID3ShadowCache;
    FConfig: TD3GlConfig;
    FViewState: TD3BackendViewState;
    FChain: TD3SurfaceChainRenderer;
    function StencilIncrement: Cardinal;
    function StencilDecrement: Cardinal;
    function DepthBoundsTest: Boolean;
    procedure DrawShadowElements(const ATriangles: TD3BackendShadowTriangles; const ACount: Integer);
    procedure ShowShadow(const ASurface: TD3BackendShadowSurface; const AExternal: Boolean;
      const ACount: Integer);
    procedure DrawShadow(const ASurface: TD3BackendShadowSurface; const ALight: TD3BackendLight);
  public
    /// <summary>
    ///   EArgumentNilException if a dependency is nil; the view state and the chain are not owned
    /// </summary>
    constructor Create(const ADevice: ID3GlDevice; const AState: ID3GlState;
      const ADrawSettings: ID3BackendDrawSettings; const ASettings: ID3LightPassSettings;
      const AImages: ID3BackendImages; const AShadowCache: ID3ShadowCache; const AConfig: TD3GlConfig;
      const AViewState: TD3BackendViewState; const AChain: TD3SurfaceChainRenderer);
    /// <summary>
    ///   RB_StencilShadowPass: nothing with r_shadows off or no surface; otherwise the state of the shadows, every
    ///   surface with RB_T_Shadow (ALight is backEnd.vLight: the origin and viewInsideLight of its Parms, the shadow
    ///   plane bits of its Shadows) and the stencil test of the interactions (GL_GEQUAL 128)
    /// </summary>
    procedure Draw(const ASurfaces: TArray<TD3BackendShadowSurface>; const ALight: TD3BackendLight);
  end;

implementation

uses
  System.SysUtils,
  dglOpenGL,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Render.Transform;

resourcestring
  SShadowDeviceNil = 'The stencil shadows need a device';
  SShadowStateNil = 'The stencil shadows need the GL state';
  SShadowDrawSettingsNil = 'The stencil shadows need the settings of the drawing';
  SShadowSettingsNil = 'The stencil shadows need the settings of the light passes';
  SShadowImagesNil = 'The stencil shadows need the images';
  SShadowCacheNil = 'The stencil shadows need the shadow cache';
  SShadowViewStateNil = 'The stencil shadows need the state of the view';
  SShadowChainNil = 'The stencil shadows need the chain of the surfaces';

const
  // the double constants of the colors of r_showShadows (0.1 of C is a double, not an Extended)
  CTenth: Double = 0.1;
  CSixTenths: Double = 0.6;
  CFourTenths: Double = 0.4;

{ TD3StencilShadowPass }

constructor TD3StencilShadowPass.Create(const ADevice: ID3GlDevice; const AState: ID3GlState;
  const ADrawSettings: ID3BackendDrawSettings; const ASettings: ID3LightPassSettings;
  const AImages: ID3BackendImages; const AShadowCache: ID3ShadowCache; const AConfig: TD3GlConfig;
  const AViewState: TD3BackendViewState; const AChain: TD3SurfaceChainRenderer);
begin
  inherited Create;
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SShadowDeviceNil);
  if not Assigned(AState) then
    raise EArgumentNilException.Create(SShadowStateNil);
  if not Assigned(ADrawSettings) then
    raise EArgumentNilException.Create(SShadowDrawSettingsNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SShadowSettingsNil);
  if not Assigned(AImages) then
    raise EArgumentNilException.Create(SShadowImagesNil);
  if not Assigned(AShadowCache) then
    raise EArgumentNilException.Create(SShadowCacheNil);
  if not Assigned(AViewState) then
    raise EArgumentNilException.Create(SShadowViewStateNil);
  if not Assigned(AChain) then
    raise EArgumentNilException.Create(SShadowChainNil);
  FDevice := ADevice;
  FState := AState;
  FDrawSettings := ADrawSettings;
  FSettings := ASettings;
  FImages := AImages;
  FShadowCache := AShadowCache;
  FConfig := AConfig;
  FViewState := AViewState;
  FChain := AChain;
end;

function TD3StencilShadowPass.StencilIncrement: Cardinal;
begin
  // tr.stencilIncr of R_CheckPortableExtensions
  if FConfig.StencilWrapAvailable then
    Result := GL_INCR_WRAP_EXT
  else
    Result := GL_INCR;
end;

function TD3StencilShadowPass.StencilDecrement: Cardinal;
begin
  if FConfig.StencilWrapAvailable then
    Result := GL_DECR_WRAP_EXT
  else
    Result := GL_DECR;
end;

function TD3StencilShadowPass.DepthBoundsTest: Boolean;
begin
  Result := FConfig.DepthBoundsTestAvailable and FSettings.UseDepthBoundsTest;
end;

procedure TD3StencilShadowPass.DrawShadowElements(const ATriangles: TD3BackendShadowTriangles;
  const ACount: Integer);
var
  LCount: Integer;
  LIndexes: Pointer;
begin
  // RB_DrawShadowElementsWithCounters without the index buffer (r_useIndexBuffers 0) and the counters: may not use
  // all the indexes of the surface if caps are skipped
  if FDrawSettings.SingleTriangle then
    LCount := 3
  else
    LCount := ACount;
  if Length(ATriangles.Indexes) > 0 then
    LIndexes := @ATriangles.Indexes[0]
  else
    LIndexes := nil;
  FDevice.DrawElements(GL_TRIANGLES, LCount, GL_UNSIGNED_INT, LIndexes);
end;

procedure TD3StencilShadowPass.ShowShadow(const ASurface: TD3BackendShadowSurface; const AExternal: Boolean;
  const ACount: Integer);
var
  LTriangles: TD3BackendShadowTriangles;
  LOne, LTenth, LSixTenths, LFourTenths: Single;
begin
  LTriangles := ASurface.Geometry;
  // 1/overBright is a float division, 0.1/overBright a double one made a float
  LOne := 1 / FViewState.OverBright;
  LTenth := CTenth / FViewState.OverBright;
  LSixTenths := CSixTenths / FViewState.OverBright;
  LFourTenths := CFourTenths / FViewState.OverBright;
  if FSettings.ShowShadows = 3 then
  begin
    if AExternal then
      FDevice.Color3f(LTenth, LOne, LTenth)
    else
      // these are the surfaces that require the reverse
      FDevice.Color3f(LOne, LTenth, LTenth);
  end
  else if (LTriangles.ShadowCapPlaneBits and D3_SHADOW_CAP_INFINITE) <> 0 then
  begin
    // draw different color for turboshadows
    if ACount = Length(LTriangles.Indexes) then
      FDevice.Color3f(LOne, LTenth, LTenth)
    else
      FDevice.Color3f(LOne, LFourTenths, LTenth);
  end
  else if ACount = Length(LTriangles.Indexes) then
    FDevice.Color3f(LTenth, LOne, LTenth)
  else if ACount = LTriangles.NumShadowIndexesNoFrontCaps then
    FDevice.Color3f(LTenth, LOne, LSixTenths)
  else
    FDevice.Color3f(LSixTenths, LOne, LTenth);

  FDevice.StencilOp(GL_KEEP, GL_KEEP, GL_KEEP);
  FDevice.Disable(GL_STENCIL_TEST);
  FState.Cull(TMaterialCullType.TwoSided);
  DrawShadowElements(LTriangles, ACount);
  FState.Cull(TMaterialCullType.FrontSided);
  FDevice.Enable(GL_STENCIL_TEST);
end;

procedure TD3StencilShadowPass.DrawShadow(const ASurface: TD3BackendShadowSurface;
  const ALight: TD3BackendLight);
var
  LLocalLight: TIdVec3;
  LParameter: array[0..3] of Single;
  LTriangles: TD3BackendShadowTriangles;
  LCount: Integer;
  LExternal: Boolean;
begin
  // set the light position if we are using a vertex program to project the rear surfaces (ARB2 has them)
  if FSettings.UseShadowVertexProgram and (ASurface.Space <> FViewState.CurrentSpace) then
  begin
    LLocalLight := TD3Transform.GlobalPointToLocal(FViewState.View.Spaces[ASurface.Space].ModelMatrix,
      ALight.Parms.GlobalLightOrigin);
    LParameter[0] := LLocalLight.X;
    LParameter[1] := LLocalLight.Y;
    LParameter[2] := LLocalLight.Z;
    LParameter[3] := 0;
    FDevice.ProgramEnvParameter4fv(GL_VERTEX_PROGRAM_ARB, D3_PP_LIGHT_ORIGIN, @LParameter[0]);
  end;

  LTriangles := ASurface.Geometry;
  if LTriangles.ShadowCache = D3_NO_SHADOW_CACHE then
    Exit;

  FDevice.VertexPointer(4, GL_FLOAT, D3_SHADOW_CACHE_VERTEX_SIZE, FShadowCache.Position(LTriangles.ShadowCache));

  // we always draw the sil planes, but we may not need to draw the front or rear caps
  LExternal := False;
  if FSettings.UseExternalShadows = 0 then
    LCount := Length(LTriangles.Indexes)
  else if FSettings.UseExternalShadows = 2 then
    // force to no caps for testing
    LCount := LTriangles.NumShadowIndexesNoCaps
  else if not ASurface.ViewInsideShadow then
  begin
    // if we aren't inside the shadow projection, no caps are ever needed
    LCount := LTriangles.NumShadowIndexesNoCaps;
    LExternal := True;
  end
  else if not ALight.Parms.ViewInsideLight and ((LTriangles.ShadowCapPlaneBits and D3_SHADOW_CAP_INFINITE) = 0) then
  begin
    // inside the shadow projection but outside the light, a non-infinite shadow: some caps can be skipped
    if (ALight.Shadows.ViewSeesShadowPlaneBits and LTriangles.ShadowCapPlaneBits) <> 0 then
      // we can see through a rear cap, so we need to draw it, but we can skip the caps on the actual surface
      LCount := LTriangles.NumShadowIndexesNoFrontCaps
    else
      // we don't need to draw any caps
      LCount := LTriangles.NumShadowIndexesNoCaps;
    LExternal := True;
  end
  else
    // must draw everything
    LCount := Length(LTriangles.Indexes);

  // set depth bounds
  if DepthBoundsTest then
    FDevice.DepthBounds(ASurface.ScissorRect.ZMin, ASurface.ScissorRect.ZMax);

  // debug visualization
  if FSettings.ShowShadows <> 0 then
  begin
    ShowShadow(ASurface, LExternal, LCount);
    Exit;
  end;

  // patent-free work around
  if not LExternal then
  begin
    // "preload" the stencil buffer with the number of volumes that get clipped by the near or far clip plane
    FDevice.StencilOp(GL_KEEP, StencilDecrement, StencilDecrement);
    FState.Cull(TMaterialCullType.FrontSided);
    DrawShadowElements(LTriangles, LCount);
    FDevice.StencilOp(GL_KEEP, StencilIncrement, StencilIncrement);
    FState.Cull(TMaterialCullType.BackSided);
    DrawShadowElements(LTriangles, LCount);
  end;

  // traditional depth-pass stencil shadows
  FDevice.StencilOp(GL_KEEP, GL_KEEP, StencilIncrement);
  FState.Cull(TMaterialCullType.FrontSided);
  DrawShadowElements(LTriangles, LCount);

  FDevice.StencilOp(GL_KEEP, GL_KEEP, StencilDecrement);
  FState.Cull(TMaterialCullType.BackSided);
  DrawShadowElements(LTriangles, LCount);
end;

procedure TD3StencilShadowPass.Draw(const ASurfaces: TArray<TD3BackendShadowSurface>;
  const ALight: TD3BackendLight);
var
  LLinks: TArray<TD3SurfaceChainLink>;
  LIndex: Integer;
  LSurfaces: TArray<TD3BackendShadowSurface>;
  LLight: TD3BackendLight;
begin
  if not FSettings.Shadows then
    Exit;
  if Length(ASurfaces) = 0 then
    Exit;

  FImages.BindNull;
  FDevice.DisableClientState(GL_TEXTURE_COORD_ARRAY);

  // for visualizing the shadows
  if FSettings.ShowShadows <> 0 then
  begin
    if FSettings.ShowShadows = 2 then
      // draw filled in
      FState.State(GLS_DEPTHMASK or GLS_SRCBLEND_ONE or GLS_DSTBLEND_ONE or GLS_DEPTHFUNC_LESS)
    else
      // draw as lines, filling the depth buffer
      FState.State(GLS_SRCBLEND_ONE or GLS_DSTBLEND_ZERO or GLS_POLYMODE_LINE or GLS_DEPTHFUNC_ALWAYS);
  end
  else
    // don't write to the color buffer, just the stencil buffer
    FState.State(GLS_DEPTHMASK or GLS_COLORMASK or GLS_ALPHAMASK or GLS_DEPTHFUNC_LESS);

  if (FSettings.ShadowPolygonFactor <> 0) or (FSettings.ShadowPolygonOffset <> 0) then
  begin
    FDevice.PolygonOffset(FSettings.ShadowPolygonFactor, -FSettings.ShadowPolygonOffset);
    FDevice.Enable(GL_POLYGON_OFFSET_FILL);
  end;

  FDevice.StencilFunc(GL_ALWAYS, 1, 255);

  if DepthBoundsTest then
    FDevice.Enable(GL_DEPTH_BOUNDS_TEST_EXT);

  SetLength(LLinks, Length(ASurfaces));
  for LIndex := 0 to High(ASurfaces) do
    LLinks[LIndex] := TD3SurfaceChainLink.Make(ASurfaces[LIndex].Space, ASurfaces[LIndex].ScissorRect);
  LSurfaces := ASurfaces;
  LLight := ALight;
  FChain.RenderChain(LLinks,
    procedure(const AIndex: Integer)
    begin
      DrawShadow(LSurfaces[AIndex], LLight);
    end);

  FState.Cull(TMaterialCullType.FrontSided);

  if (FSettings.ShadowPolygonFactor <> 0) or (FSettings.ShadowPolygonOffset <> 0) then
    FDevice.Disable(GL_POLYGON_OFFSET_FILL);

  if DepthBoundsTest then
    FDevice.Disable(GL_DEPTH_BOUNDS_TEST_EXT);

  FDevice.EnableClientState(GL_TEXTURE_COORD_ARRAY);

  FDevice.StencilFunc(GL_GEQUAL, 128, 255);
  FDevice.StencilOp(GL_KEEP, GL_KEEP, GL_KEEP);
end;

end.
