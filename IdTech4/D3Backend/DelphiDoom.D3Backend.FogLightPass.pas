{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the fog and blend lights                       }
{                                                                              }
{  Port of RB_T_BlendLight, RB_BlendLight, RB_T_BasicFog, RB_FogPass and       }
{  RB_STD_FogAllLights (draw_common.cpp) and of RB_RenderTriangleSurface       }
{  (tr_render.cpp) of the Doom 3 GPL Source Code. Copyright (C) 1999-2011 id   }
{  Software LLC, a ZeniMax Media company. This unit is derived from the Doom 3 }
{  GPL source code and is therefore available under the GNU General Public    }
{  License, version 3 or (at your option) any later version, with the          }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and trademarks, }
{  no use of the licensors' names for publicity, warranty disclaimer). The     }
{  repository as a whole is GPL v2 or later.                                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.FogLightPass;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Geometry.Plane,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.D3Backend.ShaderPassSettings.Intf,
  DelphiDoom.D3Backend.Images.Intf,
  DelphiDoom.D3Backend.ShaderPassImages.Intf,
  DelphiDoom.D3Backend.VertexCache.Intf,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.ViewState,
  DelphiDoom.D3Backend.ElementsDrawer,
  DelphiDoom.D3Backend.SurfaceChainRenderer,
  DelphiDoom.D3Backend.StageTexturing;

type
  /// <summary>
  ///   The FogLight and BlendLight passes of a view: every fog light (the falloff and the entering fade of the fog
  ///   images on the lit surfaces, then the frustum of the light, back sided) and every blend light (its stages with
  ///   the falloff image, projected on the lit surfaces)
  /// </summary>
  TD3FogLightPass = class sealed
  strict private
    FDevice: ID3GlDevice;
    FState: ID3GlState;
    FSettings: ID3ShaderPassSettings;
    FImages: ID3BackendImages;
    FShaderImages: ID3BackendShaderPassImages;
    FVertexCache: ID3VertexCache;
    FViewState: TD3BackendViewState;
    FElements: TD3ElementsDrawer;
    FSurfaceChain: TD3SurfaceChainRenderer;
    FStageTexturing: TD3StageTexturing;
    // fogPlanes, static in the original: written by RB_FogPass, read by RB_T_BasicFog
    FFogPlanes: array[0..3] of TGeoPlane;
    // backEnd.vLight
    FLight: TD3BackendLight;
    procedure RenderTriangleSurface(const ATriangles: TD3BackendTriangles);
    procedure BasicFog(const ASurface: TD3BackendSurface);
    procedure BlendLightSurface(const ASurface: TD3BackendSurface);
    procedure RenderChain(const ASurfaces: TArray<TD3BackendSurface>; const AFog: Boolean);
    procedure BlendLight;
    procedure FogPass;
    function ShaderImages: ID3BackendShaderPassImages;
  public
    /// <summary>
    ///   EArgumentNilException if a dependency is nil, except AShaderImages (without them a fog light is an
    ///   ED3BackendException). The view state, the draw of the elements, the chain and the texturing are not owned
    /// </summary>
    constructor Create(const ADevice: ID3GlDevice; const AState: ID3GlState; const ASettings: ID3ShaderPassSettings;
      const AImages: ID3BackendImages; const AShaderImages: ID3BackendShaderPassImages;
      const AVertexCache: ID3VertexCache; const AViewState: TD3BackendViewState; const AElements: TD3ElementsDrawer;
      const ASurfaceChain: TD3SurfaceChainRenderer; const AStageTexturing: TD3StageTexturing);
    /// <summary>
    ///   RB_STD_FogAllLights: every light of the view whose shader is a fog or a blend light, in the order of the
    ///   view (r_skipFogLights and an xray subview draw nothing)
    /// </summary>
    procedure Draw;
  end;

implementation

uses
  System.SysUtils,
  dglOpenGL,
  DelphiDoom.IdLib.Math.Vec3,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Transform,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.SurfaceChain.Types;

const
  // tr_local.h
  D3_DEFAULT_FOG_DISTANCE: Single = 500.0;
  D3_FOG_ENTER_SIZE = 64;
  D3_FOG_ENTER: Single = (D3_FOG_ENTER_SIZE + 1.0) / (D3_FOG_ENTER_SIZE * 2);
  // the 0.001f of RB_FogPass: a float, not a double
  D3_FOG_PLANE_SCALE: Single = 0.001;
  D3_FOG_HALF: Single = -0.5;

resourcestring
  SFogDeviceNil = 'The fog lights need a device';
  SFogStateNil = 'The fog lights need the GL state';
  SFogSettingsNil = 'The fog lights need the settings of the shader passes';
  SFogImagesNil = 'The fog lights need the images of every view';
  SFogCacheNil = 'The fog lights need the vertex cache';
  SFogViewStateNil = 'The fog lights need the state of the view';
  SFogElementsNil = 'The fog lights need the draw of the elements';
  SFogChainNil = 'The fog lights need the surface chain';
  SFogTexturingNil = 'The fog lights need the texturing of the stages';
  SFogShaderImages = 'RB_FogPass: the fog of %s needs the images of the shader passes';
  SFogImmediate = 'RB_RenderTriangleSurface: a surface without vertex cache is drawn immediate (not ported)';
  SFogWorldSpace = 'RB_FogPass: the view of the fog light %s has no world space';
  SFogFalloff = 'RB_BlendLight: the blend light %s has no falloff image';
  SFogStageImage = 'RB_BlendLight: the stage %d of %s has no image';

{ TD3FogLightPass }

constructor TD3FogLightPass.Create(const ADevice: ID3GlDevice; const AState: ID3GlState;
  const ASettings: ID3ShaderPassSettings; const AImages: ID3BackendImages;
  const AShaderImages: ID3BackendShaderPassImages; const AVertexCache: ID3VertexCache;
  const AViewState: TD3BackendViewState; const AElements: TD3ElementsDrawer;
  const ASurfaceChain: TD3SurfaceChainRenderer; const AStageTexturing: TD3StageTexturing);
begin
  inherited Create;
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SFogDeviceNil);
  if not Assigned(AState) then
    raise EArgumentNilException.Create(SFogStateNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SFogSettingsNil);
  if not Assigned(AImages) then
    raise EArgumentNilException.Create(SFogImagesNil);
  if not Assigned(AVertexCache) then
    raise EArgumentNilException.Create(SFogCacheNil);
  if not Assigned(AViewState) then
    raise EArgumentNilException.Create(SFogViewStateNil);
  if not Assigned(AElements) then
    raise EArgumentNilException.Create(SFogElementsNil);
  if not Assigned(ASurfaceChain) then
    raise EArgumentNilException.Create(SFogChainNil);
  if not Assigned(AStageTexturing) then
    raise EArgumentNilException.Create(SFogTexturingNil);
  FDevice := ADevice;
  FState := AState;
  FSettings := ASettings;
  FImages := AImages;
  FShaderImages := AShaderImages;
  FVertexCache := AVertexCache;
  FViewState := AViewState;
  FElements := AElements;
  FSurfaceChain := ASurfaceChain;
  FStageTexturing := AStageTexturing;
end;

function TD3FogLightPass.ShaderImages: ID3BackendShaderPassImages;
begin
  if not Assigned(FShaderImages) then
    raise ED3BackendException.CreateFmt(SFogShaderImages, [string(FLight.Material.Name)]);
  Result := FShaderImages;
end;

procedure TD3FogLightPass.RenderTriangleSurface(const ATriangles: TD3BackendTriangles);
var
  LVertices: PD3DrawVert;
begin
  if ATriangles.AmbientCache = D3_NO_VERTEX_CACHE then
    raise ED3BackendException.Create(SFogImmediate);

  LVertices := FVertexCache.Position(ATriangles.AmbientCache);
  FDevice.VertexPointer(3, GL_FLOAT, D3_DRAW_VERT_SIZE, @LVertices.Xyz[0]);
  FDevice.TexCoordPointer(2, GL_FLOAT, D3_DRAW_VERT_SIZE, @LVertices.St[0]);

  FElements.Draw(ATriangles);
end;

procedure TD3FogLightPass.BasicFog(const ASurface: TD3BackendSurface);
var
  LMatrix: TD3Matrix4;
  LLocal: TGeoPlane;
  LPlane: array[0..3] of Single;
begin
  if FViewState.CurrentSpace <> ASurface.Space then
  begin
    LMatrix := FViewState.View.Spaces[ASurface.Space].ModelMatrix;

    FState.SelectTexture(0);

    LLocal := TD3Transform.GlobalPlaneToLocal(LMatrix, FFogPlanes[0]);
    LPlane[0] := LLocal.A;
    LPlane[1] := LLocal.B;
    LPlane[2] := LLocal.C;
    LPlane[3] := LLocal.D + 0.5;
    FDevice.TexGenfv(GL_S, GL_OBJECT_PLANE, @LPlane[0]);

    // the T plane of the original is commented out: a constant 0.5
    LPlane[0] := 0;
    LPlane[1] := 0;
    LPlane[2] := 0;
    LPlane[3] := 0.5;
    FDevice.TexGenfv(GL_T, GL_OBJECT_PLANE, @LPlane[0]);

    FState.SelectTexture(1);

    // GL_S is constant per viewer
    LLocal := TD3Transform.GlobalPlaneToLocal(LMatrix, FFogPlanes[2]);
    LPlane[0] := LLocal.A;
    LPlane[1] := LLocal.B;
    LPlane[2] := LLocal.C;
    LPlane[3] := LLocal.D + D3_FOG_ENTER;
    FDevice.TexGenfv(GL_T, GL_OBJECT_PLANE, @LPlane[0]);

    LLocal := TD3Transform.GlobalPlaneToLocal(LMatrix, FFogPlanes[3]);
    LPlane[0] := LLocal.A;
    LPlane[1] := LLocal.B;
    LPlane[2] := LLocal.C;
    LPlane[3] := LLocal.D;
    FDevice.TexGenfv(GL_S, GL_OBJECT_PLANE, @LPlane[0]);
  end;

  RenderTriangleSurface(ASurface.Geometry);
end;

procedure TD3FogLightPass.BlendLightSurface(const ASurface: TD3BackendSurface);
var
  LMatrix: TD3Matrix4;
  LIndex: Integer;
  LProject: array[0..3] of array[0..3] of Single;
  LLocal: TGeoPlane;
  LVertices: PD3DrawVert;
begin
  if FViewState.CurrentSpace <> ASurface.Space then
  begin
    LMatrix := FViewState.View.Spaces[ASurface.Space].ModelMatrix;
    for LIndex := 0 to 3 do
    begin
      LLocal := TD3Transform.GlobalPlaneToLocal(LMatrix, FLight.Parms.LightProject[LIndex]);
      LProject[LIndex][0] := LLocal.A;
      LProject[LIndex][1] := LLocal.B;
      LProject[LIndex][2] := LLocal.C;
      LProject[LIndex][3] := LLocal.D;
    end;

    FState.SelectTexture(0);
    FDevice.TexGenfv(GL_S, GL_OBJECT_PLANE, @LProject[0][0]);
    FDevice.TexGenfv(GL_T, GL_OBJECT_PLANE, @LProject[1][0]);
    FDevice.TexGenfv(GL_Q, GL_OBJECT_PLANE, @LProject[2][0]);

    FState.SelectTexture(1);
    FDevice.TexGenfv(GL_S, GL_OBJECT_PLANE, @LProject[3][0]);
  end;

  // this gets used for both blend lights and shadow draws (a lit surface has no shadow cache: without the
  // ambient cache the vertex pointer stays the one before, as the original with neither cache)
  if ASurface.Geometry.AmbientCache <> D3_NO_VERTEX_CACHE then
  begin
    LVertices := FVertexCache.Position(ASurface.Geometry.AmbientCache);
    FDevice.VertexPointer(3, GL_FLOAT, D3_DRAW_VERT_SIZE, @LVertices.Xyz[0]);
  end;

  FElements.Draw(ASurface.Geometry);
end;

procedure TD3FogLightPass.RenderChain(const ASurfaces: TArray<TD3BackendSurface>; const AFog: Boolean);
var
  LLinks: TArray<TD3SurfaceChainLink>;
  LIndex: Integer;
begin
  SetLength(LLinks, Length(ASurfaces));
  for LIndex := 0 to High(ASurfaces) do
    LLinks[LIndex] := TD3SurfaceChainLink.Make(ASurfaces[LIndex].Space, ASurfaces[LIndex].ScissorRect);
  FSurfaceChain.RenderChain(LLinks,
    procedure(const AIndex: Integer)
    begin
      if AFog then
        BasicFog(ASurfaces[AIndex])
      else
        BlendLightSurface(ASurfaces[AIndex]);
    end);
end;

procedure TD3FogLightPass.BlendLight;
var
  LShader: TD3BackendLight;
  LRegisters: TArray<Single>;
  LIndex: Integer;
  LStage: TMaterialStage;
  LImage: ID3BackendImage;
  LColor: array[0..3] of Single;
begin
  LShader := FLight;
  if Length(LShader.GlobalInteractions) = 0 then
    Exit;
  if FSettings.SkipBlendLights then
    Exit;

  LRegisters := LShader.ShaderRegisters;

  // texture 1 will get the falloff texture
  if not Assigned(LShader.FalloffImage) then
    raise ED3BackendException.CreateFmt(SFogFalloff, [string(LShader.Material.Name)]);
  FState.SelectTexture(1);
  FDevice.DisableClientState(GL_TEXTURE_COORD_ARRAY);
  FDevice.Enable(GL_TEXTURE_GEN_S);
  FDevice.TexCoord2f(0, 0.5);
  LShader.FalloffImage.Bind;

  // texture 0 will get the projected texture
  FState.SelectTexture(0);
  FDevice.DisableClientState(GL_TEXTURE_COORD_ARRAY);
  FDevice.Enable(GL_TEXTURE_GEN_S);
  FDevice.Enable(GL_TEXTURE_GEN_T);
  FDevice.Enable(GL_TEXTURE_GEN_Q);

  for LIndex := 0 to LShader.Material.NumStages - 1 do
  begin
    LStage := LShader.Material.Stage(LIndex);

    if LRegisters[LStage.ConditionRegister] = 0 then
      Continue;

    FState.State(GLS_DEPTHMASK or LStage.DrawStateBits or GLS_DEPTHFUNC_EQUAL);

    FState.SelectTexture(0);
    LImage := LShader.Material.StageImage(LIndex);
    if not Assigned(LImage) then
      raise ED3BackendException.CreateFmt(SFogStageImage, [LIndex, string(LShader.Material.Name)]);
    LImage.Bind;

    if LStage.Texture.HasMatrix then
      FStageTexturing.LoadShaderTextureMatrix(LRegisters, LStage.Texture);

    // get the modulate values from the light, including alpha, unlike normal lights
    LColor[0] := LRegisters[LStage.ColorRegisters[0]];
    LColor[1] := LRegisters[LStage.ColorRegisters[1]];
    LColor[2] := LRegisters[LStage.ColorRegisters[2]];
    LColor[3] := LRegisters[LStage.ColorRegisters[3]];
    FDevice.Color4fv(@LColor[0]);

    RenderChain(LShader.GlobalInteractions, False);
    RenderChain(LShader.LocalInteractions, False);

    if LStage.Texture.HasMatrix then
    begin
      FState.SelectTexture(0);
      FDevice.MatrixMode(GL_TEXTURE);
      FDevice.LoadIdentity;
      FDevice.MatrixMode(GL_MODELVIEW);
    end;
  end;

  FState.SelectTexture(1);
  FDevice.Disable(GL_TEXTURE_GEN_S);
  FImages.BindNull;

  FState.SelectTexture(0);
  FDevice.Disable(GL_TEXTURE_GEN_S);
  FDevice.Disable(GL_TEXTURE_GEN_T);
  FDevice.Disable(GL_TEXTURE_GEN_Q);
end;

procedure TD3FogLightPass.FogPass;
var
  LView: TD3BackendView;
  LStage: TMaterialStage;
  LRegisters: TArray<Single>;
  LColor: array[0..3] of Single;
  LFrustum: TD3BackendSurface;
  LWorld: TD3Matrix4;
  LFactor, LDot, LS: Single;
  LOrigin: TIdVec3;
begin
  LView := FViewState.View;

  // create a surface for the light frustom triangles, which are oriented drawn side out

  // if we ran out of vertex cache memory, skip it
  if FLight.Parms.FrustumTrisCache = D3_NO_VERTEX_CACHE then
    Exit;
  if not LView.HasWorldSpace then
    raise ED3BackendException.CreateFmt(SFogWorldSpace, [string(FLight.Material.Name)]);
  LFrustum := Default(TD3BackendSurface);
  LFrustum.Space := LView.WorldSpace;
  LFrustum.Geometry.NumVerts := FLight.Parms.FrustumTrisNumVerts;
  LFrustum.Geometry.AmbientCache := FLight.Parms.FrustumTrisCache;
  LFrustum.Geometry.Indexes := FLight.Parms.FrustumTrisIndexes;
  LFrustum.ScissorRect := LView.Scissor;
  LFrustum.Material := FLight.Material;

  // find the current color and density of the fog
  LRegisters := FLight.ShaderRegisters;
  // assume fog shaders have only a single stage
  LStage := FLight.Material.Stage(0);

  LColor[0] := LRegisters[LStage.ColorRegisters[0]];
  LColor[1] := LRegisters[LStage.ColorRegisters[1]];
  LColor[2] := LRegisters[LStage.ColorRegisters[2]];
  LColor[3] := LRegisters[LStage.ColorRegisters[3]];

  FDevice.Color3fv(@LColor[0]);

  // calculate the falloff planes

  // if they left the default value on, set a fog distance of 500
  if LColor[3] <= 1.0 then
    LFactor := D3_FOG_HALF / D3_DEFAULT_FOG_DISTANCE
  else
    // otherwise, distance = alpha color
    LFactor := D3_FOG_HALF / LColor[3];

  FState.State(GLS_DEPTHMASK or GLS_SRCBLEND_SRC_ALPHA or GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA or GLS_DEPTHFUNC_EQUAL);

  // texture 0 is the falloff image
  FState.SelectTexture(0);
  ShaderImages.FogImage.Bind;
  FDevice.DisableClientState(GL_TEXTURE_COORD_ARRAY);
  FDevice.Enable(GL_TEXTURE_GEN_S);
  FDevice.Enable(GL_TEXTURE_GEN_T);
  // make sure Q is set
  FDevice.TexCoord2f(0.5, 0.5);

  LWorld := LView.Spaces[LView.WorldSpace].ModelViewMatrix;
  FFogPlanes[0] := TGeoPlane.Make(LFactor * LWorld[2], LFactor * LWorld[6], LFactor * LWorld[10],
    LFactor * LWorld[14]);
  FFogPlanes[1] := TGeoPlane.Make(LFactor * LWorld[0], LFactor * LWorld[4], LFactor * LWorld[8],
    LFactor * LWorld[12]);

  // texture 1 is the entering plane fade correction
  FState.SelectTexture(1);
  ShaderImages.FogEnterImage.Bind;
  FDevice.DisableClientState(GL_TEXTURE_COORD_ARRAY);
  FDevice.Enable(GL_TEXTURE_GEN_S);
  FDevice.Enable(GL_TEXTURE_GEN_T);

  // T will get a texgen for the fade plane, which is always the "top" plane on unrotated lights
  FFogPlanes[2] := TGeoPlane.Make(D3_FOG_PLANE_SCALE * FLight.Parms.FogPlane.A,
    D3_FOG_PLANE_SCALE * FLight.Parms.FogPlane.B,
    D3_FOG_PLANE_SCALE * FLight.Parms.FogPlane.C, D3_FOG_PLANE_SCALE * FLight.Parms.FogPlane.D);

  // S is based on the view origin (idVec3 * idVec3 and the sum, each step a float)
  LOrigin := LView.ViewOrigin;
  LDot := LOrigin.X * FFogPlanes[2].A;
  LDot := LDot + LOrigin.Y * FFogPlanes[2].B;
  LDot := LDot + LOrigin.Z * FFogPlanes[2].C;
  LS := LDot + FFogPlanes[2].D;

  FFogPlanes[3] := TGeoPlane.Make(0, 0, 0, D3_FOG_ENTER + LS);

  FDevice.TexCoord2f(D3_FOG_ENTER + LS, D3_FOG_ENTER);

  // draw it
  RenderChain(FLight.GlobalInteractions, True);
  RenderChain(FLight.LocalInteractions, True);

  // the light frustum bounding planes aren't in the depth buffer, so use depthfunc_less instead
  // of depthfunc_equal
  FState.State(GLS_DEPTHMASK or GLS_SRCBLEND_SRC_ALPHA or GLS_DSTBLEND_ONE_MINUS_SRC_ALPHA or GLS_DEPTHFUNC_LESS);
  FState.Cull(TMaterialCullType.BackSided);
  RenderChain([LFrustum], True);
  FState.Cull(TMaterialCullType.FrontSided);

  FState.SelectTexture(1);
  FDevice.Disable(GL_TEXTURE_GEN_S);
  FDevice.Disable(GL_TEXTURE_GEN_T);
  FImages.BindNull;

  FState.SelectTexture(0);
  FDevice.Disable(GL_TEXTURE_GEN_S);
  FDevice.Disable(GL_TEXTURE_GEN_T);
end;

procedure TD3FogLightPass.Draw;
var
  LView: TD3BackendView;
  LIndex: Integer;
begin
  LView := FViewState.View;
  // r_showOverDraw is off
  if FSettings.SkipFogLights or LView.IsXraySubview then
    Exit;

  FDevice.Disable(GL_STENCIL_TEST);

  for LIndex := 0 to High(LView.Lights) do
  begin
    FLight := LView.Lights[LIndex];

    if not FLight.Parms.FogLight and not FLight.Parms.BlendLight then
      Continue;

    if FLight.Parms.FogLight then
      FogPass
    else if FLight.Parms.BlendLight then
      BlendLight;
    FDevice.Disable(GL_STENCIL_TEST);
  end;
  FLight := Default(TD3BackendLight);

  FDevice.Enable(GL_STENCIL_TEST);
end;

end.
