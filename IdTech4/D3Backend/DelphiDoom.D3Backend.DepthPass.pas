{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the depth fill                                 }
{                                                                              }
{  Port of RB_T_FillDepthBuffer and RB_STD_FillDepthBuffer (draw_common.cpp)   }
{  of the Doom 3 GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a   }
{  ZeniMax Media company. This unit is derived from the Doom 3 GPL source      }
{  code and is therefore available under the GNU General Public License,       }
{  version 3 or (at your option) any later version, with the additional terms  }
{  of the Doom 3 Source Code License (Reference\doom3\COPYING.txt:             }
{  preservation of legal notices and trademarks, no use of the licensors'      }
{  names for publicity, warranty disclaimer). The repository as a whole is     }
{  GPL v2 or later.                                                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.DepthPass;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Logging.Intf,
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.D3Backend.DrawSettings.Intf,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.Images.Intf,
  DelphiDoom.D3Backend.VertexCache.Intf,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.ViewState,
  DelphiDoom.D3Backend.ElementsDrawer,
  DelphiDoom.D3Backend.SurfaceListRenderer,
  DelphiDoom.D3Backend.StageTexturing;

type
  /// <summary>
  ///   The FillDepth pass: the depth of every surface of the range, black (the subviews down-modulated by the
  ///   overbright), the perforated surfaces with the alpha test of their stages, the clip plane of a mirror subview
  ///   as the alpha notch texture on the second unit
  /// </summary>
  TD3DepthPass = class sealed
  strict private
    FDevice: ID3GlDevice;
    FState: ID3GlState;
    FSettings: ID3BackendDrawSettings;
    FImages: ID3BackendImages;
    FVertexCache: ID3VertexCache;
    FViewState: TD3BackendViewState;
    FSurfaceList: TD3SurfaceListRenderer;
    FElements: TD3ElementsDrawer;
    FStageTexturing: TD3StageTexturing;
    FLog: ILog;
    procedure SetClipPlane(const ASurface: TD3BackendSurface);
    procedure FillSurface(const ASurface: TD3BackendSurface);
  public
    /// <summary>
    ///   EArgumentNilException if a dependency is nil. The view state, the list, the draw of the elements and the
    ///   texturing of the stages are not owned
    /// </summary>
    constructor Create(const ADevice: ID3GlDevice; const AState: ID3GlState; const ASettings: ID3BackendDrawSettings;
      const AImages: ID3BackendImages; const AVertexCache: ID3VertexCache; const AViewState: TD3BackendViewState;
      const ASurfaceList: TD3SurfaceListRenderer; const AElements: TD3ElementsDrawer;
      const AStageTexturing: TD3StageTexturing; const ALog: ILog);
    /// <summary>
    ///   RB_STD_FillDepthBuffer of the surfaces of the pass (FirstSurface, NumSurfaces) of the view of the state;
    ///   nothing for a 2D view
    /// </summary>
    procedure Fill(const APass: TD3DrawPass);
  end;

implementation

uses
  System.SysUtils,
  dglOpenGL,
  DelphiDoom.Geometry.Plane,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Transform,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Material.Intf;

resourcestring
  SDepthDeviceNil = 'The depth fill needs a device';
  SDepthStateNil = 'The depth fill needs the GL state';
  SDepthSettingsNil = 'The depth fill needs the settings of the drawing';
  SDepthImagesNil = 'The depth fill needs the images';
  SDepthCacheNil = 'The depth fill needs the vertex cache';
  SDepthViewStateNil = 'The depth fill needs the state of the view';
  SDepthListNil = 'The depth fill needs the surface list';
  SDepthElementsNil = 'The depth fill needs the draw of the elements';
  SDepthTexturingNil = 'The depth fill needs the texturing of the stages';
  SDepthLogNil = 'The depth fill needs a log';
  SDepthStageImage = 'RB_T_FillDepthBuffer: the alpha tested stage %d of %s has no image';
  // the text of common->Printf in draw_common.cpp
  SDepthNoAmbientCache = 'RB_T_FillDepthBuffer: !tri->ambientCache';

{ TD3DepthPass }

constructor TD3DepthPass.Create(const ADevice: ID3GlDevice; const AState: ID3GlState;
  const ASettings: ID3BackendDrawSettings; const AImages: ID3BackendImages; const AVertexCache: ID3VertexCache;
  const AViewState: TD3BackendViewState; const ASurfaceList: TD3SurfaceListRenderer;
  const AElements: TD3ElementsDrawer; const AStageTexturing: TD3StageTexturing; const ALog: ILog);
begin
  inherited Create;
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SDepthDeviceNil);
  if not Assigned(AState) then
    raise EArgumentNilException.Create(SDepthStateNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SDepthSettingsNil);
  if not Assigned(AImages) then
    raise EArgumentNilException.Create(SDepthImagesNil);
  if not Assigned(AVertexCache) then
    raise EArgumentNilException.Create(SDepthCacheNil);
  if not Assigned(AViewState) then
    raise EArgumentNilException.Create(SDepthViewStateNil);
  if not Assigned(ASurfaceList) then
    raise EArgumentNilException.Create(SDepthListNil);
  if not Assigned(AElements) then
    raise EArgumentNilException.Create(SDepthElementsNil);
  if not Assigned(AStageTexturing) then
    raise EArgumentNilException.Create(SDepthTexturingNil);
  if not Assigned(ALog) then
    raise EArgumentNilException.Create(SDepthLogNil);
  FDevice := ADevice;
  FState := AState;
  FSettings := ASettings;
  FImages := AImages;
  FVertexCache := AVertexCache;
  FViewState := AViewState;
  FSurfaceList := ASurfaceList;
  FElements := AElements;
  FStageTexturing := AStageTexturing;
  FLog := ALog;
end;

procedure TD3DepthPass.SetClipPlane(const ASurface: TD3BackendSurface);
var
  LView: TD3BackendView;
  LLocal: TGeoPlane;
  LPlane: array[0..3] of Single;
begin
  FState.SelectTexture(1);

  LView := FViewState.View;
  LLocal := TD3Transform.GlobalPlaneToLocal(LView.Spaces[ASurface.Space].ModelMatrix, LView.ClipPlane);
  LPlane[0] := LLocal.A;
  LPlane[1] := LLocal.B;
  LPlane[2] := LLocal.C;
  // the notch is in the middle
  LPlane[3] := LLocal.D + 0.5;
  FDevice.TexGenfv(GL_S, GL_OBJECT_PLANE, @LPlane[0]);
  FState.SelectTexture(0);
end;

procedure TD3DepthPass.FillSurface(const ASurface: TD3BackendSurface);
var
  LShader: ID3BackendMaterial;
  LRegisters: TArray<Single>;
  LStageIndex: Integer;
  LStage: TMaterialStage;
  LColor: array[0..3] of Single;
  LVertices: PD3DrawVert;
  LDrawSolid: Boolean;
  LDidDraw: Boolean;
  LImage: ID3BackendImage;
begin
  LShader := ASurface.Material;

  // update the clip plane if needed
  if (FViewState.View.NumClipPlanes <> 0) and (ASurface.Space <> FViewState.CurrentSpace) then
    SetClipPlane(ASurface);

  if not LShader.IsDrawn then
    Exit;

  // some deforms may disable themselves by setting numIndexes = 0
  if Length(ASurface.Geometry.Indexes) = 0 then
    Exit;

  // translucent surfaces don't put anything in the depth buffer and don't
  // test against it, which makes them fail the mirror clip plane operation
  if LShader.Coverage = TMaterialCoverage.Translucent then
    Exit;

  if ASurface.Geometry.AmbientCache = D3_NO_VERTEX_CACHE then
  begin
    FLog.Info(SDepthNoAmbientCache);
    Exit;
  end;

  // get the expressions for conditionals / color / texcoords
  LRegisters := ASurface.ShaderRegisters;

  // if all stages of a material have been conditioned off, don't do anything
  LStageIndex := 0;
  while LStageIndex < LShader.NumStages do
  begin
    if LRegisters[LShader.Stage(LStageIndex).ConditionRegister] <> 0 then
      Break;
    Inc(LStageIndex);
  end;
  if LStageIndex = LShader.NumStages then
    Exit;

  // set polygon offset if necessary
  if LShader.TestMaterialFlag(MF_POLYGONOFFSET) then
  begin
    FDevice.Enable(GL_POLYGON_OFFSET_FILL);
    FDevice.PolygonOffset(FSettings.OffsetFactor, FSettings.OffsetUnits * LShader.PolygonOffset);
  end;

  // subviews will just down-modulate the color buffer by overbright
  if LShader.Sort = D3_SS_SUBVIEW then
  begin
    FState.State(GLS_SRCBLEND_DST_COLOR or GLS_DSTBLEND_ZERO or GLS_DEPTHFUNC_LESS);
    LColor[0] := 1.0 / FViewState.OverBright;
    LColor[1] := LColor[0];
    LColor[2] := LColor[0];
    LColor[3] := 1;
  end
  else
  begin
    // others just draw black
    LColor[0] := 0;
    LColor[1] := 0;
    LColor[2] := 0;
    LColor[3] := 1;
  end;

  LVertices := FVertexCache.Position(ASurface.Geometry.AmbientCache);
  FDevice.VertexPointer(3, GL_FLOAT, D3_DRAW_VERT_SIZE, @LVertices.Xyz[0]);
  FDevice.TexCoordPointer(2, GL_FLOAT, D3_DRAW_VERT_SIZE, @LVertices.St[0]);

  LDrawSolid := LShader.Coverage = TMaterialCoverage.Opaque;

  // we may have multiple alpha tested stages
  if LShader.Coverage = TMaterialCoverage.Perforated then
  begin
    // if the only alpha tested stages are condition register omitted,
    // draw a normal opaque surface
    LDidDraw := False;

    FDevice.Enable(GL_ALPHA_TEST);
    // perforated surfaces may have multiple alpha tested stages
    for LStageIndex := 0 to LShader.NumStages - 1 do
    begin
      LStage := LShader.Stage(LStageIndex);

      if not LStage.HasAlphaTest then
        Continue;

      // check the stage enable condition
      if LRegisters[LStage.ConditionRegister] = 0 then
        Continue;

      // if we at least tried to draw an alpha tested stage,
      // we won't draw the opaque surface
      LDidDraw := True;

      // set the alpha modulate
      LColor[3] := LRegisters[LStage.ColorRegisters[3]];

      // skip the entire stage if alpha would be black
      if LColor[3] <= 0 then
        Continue;
      FDevice.Color4fv(@LColor[0]);

      FDevice.AlphaFunc(GL_GREATER, LRegisters[LStage.AlphaTestRegister]);

      // bind the texture
      LImage := LShader.StageImage(LStageIndex);
      if not Assigned(LImage) then
        raise ED3BackendException.CreateFmt(SDepthStageImage, [LStageIndex, string(LShader.Name)]);
      LImage.Bind;

      // set texture matrix and texGens
      FStageTexturing.Prepare(LStage, ASurface, LVertices);

      // draw it
      FElements.Draw(ASurface.Geometry);

      FStageTexturing.Finish(LStage, ASurface, LVertices);
    end;
    FDevice.Disable(GL_ALPHA_TEST);
    if not LDidDraw then
      LDrawSolid := True;
  end;

  // draw the entire surface solid
  if LDrawSolid then
  begin
    FDevice.Color4fv(@LColor[0]);
    FImages.WhiteImage.Bind;

    // draw it
    FElements.Draw(ASurface.Geometry);
  end;

  // reset polygon offset
  if LShader.TestMaterialFlag(MF_POLYGONOFFSET) then
    FDevice.Disable(GL_POLYGON_OFFSET_FILL);

  // reset blending
  if LShader.Sort = D3_SS_SUBVIEW then
    FState.State(GLS_DEPTHFUNC_LESS);
end;

procedure TD3DepthPass.Fill(const APass: TD3DrawPass);
var
  LClipPlanes: Boolean;
begin
  // if we are just doing 2D rendering, no need to fill the depth buffer
  if not FViewState.View.HasViewEntities then
    Exit;

  LClipPlanes := FViewState.View.NumClipPlanes <> 0;

  // enable the second texture for mirror plane clipping if needed
  if LClipPlanes then
  begin
    FState.SelectTexture(1);
    FImages.AlphaNotchImage.Bind;
    FDevice.DisableClientState(GL_TEXTURE_COORD_ARRAY);
    FDevice.Enable(GL_TEXTURE_GEN_S);
    FDevice.TexCoord2f(1, 0.5);
  end;

  // the first texture will be used for alpha tested surfaces
  FState.SelectTexture(0);
  FDevice.EnableClientState(GL_TEXTURE_COORD_ARRAY);

  // decal surfaces may enable polygon offset
  FDevice.PolygonOffset(FSettings.OffsetFactor, FSettings.OffsetUnits);

  FState.State(GLS_DEPTHFUNC_LESS);

  // Enable stencil test if we are going to be using it for shadows.
  // If we didn't do this, it would be legal behavior to get z fighting
  // from the ambient pass and the light passes.
  FDevice.Enable(GL_STENCIL_TEST);
  FDevice.StencilFunc(GL_ALWAYS, 1, 255);

  FSurfaceList.RenderDrawSurfList(APass.FirstSurface, APass.NumSurfaces, FillSurface);

  if LClipPlanes then
  begin
    FState.SelectTexture(1);
    FImages.BindNull;
    FDevice.Disable(GL_TEXTURE_GEN_S);
    FState.SelectTexture(0);
  end;
end;

end.
