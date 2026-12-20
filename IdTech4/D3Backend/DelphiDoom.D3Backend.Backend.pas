{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the commands of a frame and the views          }
{                                                                              }
{  Port of RB_SetBuffer, RB_SwapBuffers, RB_ExecuteBackEndCommands             }
{  (tr_backend.cpp), RB_BeginDrawingView and RB_DrawView (tr_render.cpp),      }
{  RB_STD_DrawView (draw_common.cpp) and of the part of RB_RenderDebugTools    }
{  (tr_rendertools.cpp) that runs with the tools off, of the Doom 3 GPL        }
{  Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media       }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Backend;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.D3Backend.DrawSettings.Intf,
  DelphiDoom.D3Backend.ViewPasses.Intf,
  DelphiDoom.D3Backend.Window.Intf,
  DelphiDoom.D3Backend.DynamicImageSettings.Intf,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.ViewState,
  DelphiDoom.D3Backend.DepthPass;

type
  /// <summary>
  ///   The backend of a frame: the render commands in order, and for every view the passes of RB_STD_DrawView. The
  ///   depth fill is this slice; the passes after it are the ID3BackendViewPasses given. The subviews are draw
  ///   commands of their own, before the view (their SubviewView passes are not drawn by the view). RC_COPY_RENDER
  ///   (slice 8, 2026-12-20) copies the crop of a subview into the image of its stage
  /// </summary>
  TD3Backend = class sealed
  strict private
    FDevice: ID3GlDevice;
    FState: ID3GlState;
    FSettings: ID3BackendDrawSettings;
    FConfig: TD3GlConfig;
    FViewState: TD3BackendViewState;
    FDepthPass: TD3DepthPass;
    FViewPasses: ID3BackendViewPasses;
    FWindow: ID3BackendWindow;
    FDynamicSettings: ID3DynamicImageSettings;
    procedure SetBuffer(const ACommand: TD3BackendCommand);
    procedure SwapBuffers;
    procedure CopyRender(const ACommand: TD3BackendCommand);
    procedure DrawView(const ACommand: TD3BackendCommand);
    procedure DrawStandardView;
    procedure BeginDrawingView;
    procedure DetermineLightScale;
    procedure RenderDebugTools;
    function ClearColor(out ARed, AGreen, ABlue: Single): Boolean;
    class function LeadingFloat(const AText: string): Single; static;
    class function PassesOf(const APasses: TArray<TD3DrawPass>;
      const AKinds: TArray<TD3DrawPassKind>): TArray<TD3DrawPass>; static;
  public
    /// <summary>
    ///   EArgumentNilException if a dependency is nil. The view state and the depth pass are not owned (the factory
    ///   owns them)
    /// </summary>
    constructor Create(const ADevice: ID3GlDevice; const AState: ID3GlState; const ASettings: ID3BackendDrawSettings;
      const AConfig: TD3GlConfig; const AViewState: TD3BackendViewState; const ADepthPass: TD3DepthPass;
      const AViewPasses: ID3BackendViewPasses; const AWindow: ID3BackendWindow); overload;
    /// <summary>
    ///   The backend with the cvars of the copies (slice 8: r_skipCopyTexture, g_lowresFullscreenFX); the constructor
    ///   without them takes their defaults. EArgumentNilException if a dependency is nil
    /// </summary>
    constructor Create(const ADevice: ID3GlDevice; const AState: ID3GlState; const ASettings: ID3BackendDrawSettings;
      const AConfig: TD3GlConfig; const AViewState: TD3BackendViewState; const ADepthPass: TD3DepthPass;
      const AViewPasses: ID3BackendViewPasses; const AWindow: ID3BackendWindow;
      const ADynamicSettings: ID3DynamicImageSettings); overload;
    /// <summary>
    ///   RB_ExecuteBackEndCommands: nothing for a single RC_NOP; otherwise the default GL state, every command, and
    ///   the 2D texture of the first unit unbound
    /// </summary>
    procedure ExecuteCommands(const ACommands: TArray<TD3BackendCommand>);
  end;

implementation

uses
  System.SysUtils,
  dglOpenGL,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.CopyImage.Intf,
  DelphiDoom.D3Backend.DynamicImageSettings,
  DelphiDoom.D3Backend.LightScale;

resourcestring
  SBackendDeviceNil = 'The backend needs a device';
  SBackendStateNil = 'The backend needs the GL state';
  SBackendSettingsNil = 'The backend needs the settings of the drawing';
  SBackendViewStateNil = 'The backend needs the state of the view';
  SBackendDepthNil = 'The backend needs the depth pass';
  SBackendPassesNil = 'The backend needs the passes after the depth';
  SBackendWindowNil = 'The backend needs the window';
  SBackendDynamicSettingsNil = 'The backend needs the settings of the copies';
  SBackendCopyImage = 'RB_CopyRender: the image %s cannot receive a copy of the frame buffer';

{ TD3Backend }

constructor TD3Backend.Create(const ADevice: ID3GlDevice; const AState: ID3GlState;
  const ASettings: ID3BackendDrawSettings; const AConfig: TD3GlConfig; const AViewState: TD3BackendViewState;
  const ADepthPass: TD3DepthPass; const AViewPasses: ID3BackendViewPasses; const AWindow: ID3BackendWindow);
begin
  Create(ADevice, AState, ASettings, AConfig, AViewState, ADepthPass, AViewPasses, AWindow,
    TD3DynamicImageSettings.Create);
end;

constructor TD3Backend.Create(const ADevice: ID3GlDevice; const AState: ID3GlState;
  const ASettings: ID3BackendDrawSettings; const AConfig: TD3GlConfig; const AViewState: TD3BackendViewState;
  const ADepthPass: TD3DepthPass; const AViewPasses: ID3BackendViewPasses; const AWindow: ID3BackendWindow;
  const ADynamicSettings: ID3DynamicImageSettings);
begin
  inherited Create;
  if not Assigned(ADynamicSettings) then
    raise EArgumentNilException.Create(SBackendDynamicSettingsNil);
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SBackendDeviceNil);
  if not Assigned(AState) then
    raise EArgumentNilException.Create(SBackendStateNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SBackendSettingsNil);
  if not Assigned(AViewState) then
    raise EArgumentNilException.Create(SBackendViewStateNil);
  if not Assigned(ADepthPass) then
    raise EArgumentNilException.Create(SBackendDepthNil);
  if not Assigned(AViewPasses) then
    raise EArgumentNilException.Create(SBackendPassesNil);
  if not Assigned(AWindow) then
    raise EArgumentNilException.Create(SBackendWindowNil);
  FDevice := ADevice;
  FState := AState;
  FSettings := ASettings;
  FConfig := AConfig;
  FViewState := AViewState;
  FDepthPass := ADepthPass;
  FViewPasses := AViewPasses;
  FWindow := AWindow;
  FDynamicSettings := ADynamicSettings;
end;

class function TD3Backend.PassesOf(const APasses: TArray<TD3DrawPass>;
  const AKinds: TArray<TD3DrawPassKind>): TArray<TD3DrawPass>;
var
  LPass: TD3DrawPass;
  LKind: TD3DrawPassKind;
begin
  Result := nil;
  for LPass in APasses do
    for LKind in AKinds do
      if LPass.Kind = LKind then
      begin
        Result := Result + [LPass];
        Break;
      end;
end;

function TD3Backend.ClearColor(out ARed, AGreen, ABlue: Single): Boolean;
var
  LParts: TArray<string>;
begin
  // sscanf( r_clear.GetString(), "%f %f %f", ... ) == 3
  LParts := FSettings.ClearMode.Trim.Split([' ', #9], TStringSplitOptions.ExcludeEmpty);
  Result := (Length(LParts) >= 3) and TryStrToFloat(LParts[0], ARed, TFormatSettings.Invariant) and
    TryStrToFloat(LParts[1], AGreen, TFormatSettings.Invariant) and
    TryStrToFloat(LParts[2], ABlue, TFormatSettings.Invariant);
end;

class function TD3Backend.LeadingFloat(const AText: string): Single;
var
  LLength: Integer;
  LValue: Double;
  LText: string;
begin
  // atof: the longest number at the start (after blanks), 0 if none; r_clear is neither an integer nor a float
  // cvar, so GetFloat is (float)atof and GetInteger is (int)GetFloat
  LText := AText.TrimLeft;
  LLength := 0;
  while (LLength < Length(LText)) and CharInSet(LText[LLength + 1], ['0'..'9', '+', '-', '.', 'e', 'E']) do
    Inc(LLength);
  while LLength > 0 do
  begin
    if TryStrToFloat(Copy(LText, 1, LLength), LValue, TFormatSettings.Invariant) then
      Exit(LValue);
    Dec(LLength);
  end;
  Result := 0;
end;

procedure TD3Backend.SetBuffer(const ACommand: TD3BackendCommand);
var
  LMode: string;
  LValue: Single;
  LRed, LGreen, LBlue: Single;
begin
  FViewState.FrameCount := ACommand.FrameCount;

  FDevice.DrawBuffer(ACommand.Buffer);

  // clear screen for debugging (r_lockSurfaces, r_singleArea and r_showOverDraw are off)
  LMode := FSettings.ClearMode;
  LValue := LeadingFloat(LMode);
  if (LValue <> 0) or (Length(LMode) <> 1) then
  begin
    if ClearColor(LRed, LGreen, LBlue) then
      FDevice.ClearColor(LRed, LGreen, LBlue, 1)
    else if Trunc(LValue) = 2 then
      FDevice.ClearColor(0, 0, 0, 1)
    else
      FDevice.ClearColor(0.4, 0, 0.25, 1);
    FDevice.Clear(GL_COLOR_BUFFER_BIT);
  end;
end;

procedure TD3Backend.SwapBuffers;
begin
  // force a gl sync if requested (r_showImages is off)
  if FSettings.Finish then
    FDevice.Finish;

  // don't flip if drawing to front buffer
  if not FSettings.FrontBuffer then
    FWindow.SwapBuffers;
end;

procedure TD3Backend.CopyRender(const ACommand: TD3BackendCommand);
var
  LImage: ID3BackendCopyImage;
begin
  if FDynamicSettings.SkipCopyTexture then
    Exit;

  if Assigned(ACommand.CopyImage) then
  begin
    if not Supports(ACommand.CopyImage, ID3BackendCopyImage, LImage) then
      raise ED3BackendException.CreateFmt(SBackendCopyImage, [string(ACommand.CopyImage.Name)]);
    LImage.CopyFramebuffer(ACommand.CopyX, ACommand.CopyY, ACommand.CopyWidth, ACommand.CopyHeight, False,
      FDynamicSettings.LowResFullscreenFx);
  end;
end;

procedure TD3Backend.BeginDrawingView;
var
  LView: TD3BackendView;
  LMatrix: TD3Matrix4;
begin
  LView := FViewState.View;

  // set the modelview matrix for the viewer
  LMatrix := LView.ProjectionMatrix;
  FDevice.MatrixMode(GL_PROJECTION);
  FDevice.LoadMatrixf(@LMatrix[0]);
  FDevice.MatrixMode(GL_MODELVIEW);

  // set the window clipping
  FDevice.Viewport(FViewState.ViewportOffsetX + LView.Viewport.X1, FViewState.ViewportOffsetY + LView.Viewport.Y1,
    LView.Viewport.X2 + 1 - LView.Viewport.X1, LView.Viewport.Y2 + 1 - LView.Viewport.Y1);

  // the scissor may be smaller than the viewport for subviews
  FDevice.Scissor(FViewState.ViewportOffsetX + LView.Viewport.X1 + LView.Scissor.X1,
    FViewState.ViewportOffsetY + LView.Viewport.Y1 + LView.Scissor.Y1, LView.Scissor.X2 + 1 - LView.Scissor.X1,
    LView.Scissor.Y2 + 1 - LView.Scissor.Y1);
  FViewState.CurrentScissor := LView.Scissor;

  // ensures that depth writes are enabled for the depth clear
  FState.State(GLS_DEFAULT);

  // we don't have to clear the depth / stencil buffer for 2D rendering
  if LView.HasViewEntities then
  begin
    FDevice.StencilMask($FF);
    // some cards may have 7 bit stencil buffers, so don't assume this should be 128
    FDevice.ClearStencil(1 shl (FConfig.StencilBits - 1));
    FDevice.Clear(GL_DEPTH_BUFFER_BIT or GL_STENCIL_BUFFER_BIT);
    FDevice.Enable(GL_DEPTH_TEST);
  end
  else
  begin
    FDevice.Disable(GL_DEPTH_TEST);
    FDevice.Disable(GL_STENCIL_TEST);
  end;

  // force face culling to set next time
  FState.InvalidateCull;
  FState.Cull(TMaterialCullType.FrontSided);
end;

procedure TD3Backend.DetermineLightScale;
var
  LScales: TD3LightScale.TScales;
begin
  LScales := TD3LightScale.Determine(FViewState.View, FSettings.LightScale, D3_ARB2_MAX_LIGHT);
  FViewState.LightScale := LScales.LightScale;
  FViewState.OverBright := LScales.OverBright;
end;

procedure TD3Backend.RenderDebugTools;
var
  LView: TD3BackendView;
  LScissor: TD3ScreenRect;
begin
  LView := FViewState.View;
  // don't do anything if this was a 2D rendering
  if not LView.HasViewEntities then
    Exit;

  FState.State(GLS_DEFAULT);
  LScissor := LView.Scissor;
  FViewState.CurrentScissor := LScissor;
  FDevice.Scissor(LView.Viewport.X1 + LScissor.X1, LView.Viewport.Y1 + LScissor.Y1, LScissor.X2 + 1 - LScissor.X1,
    LScissor.Y2 + 1 - LScissor.Y1);
  // every tool (r_show*, r_testGamma, the debug lines, texts and polygons) is off
end;

procedure TD3Backend.DrawStandardView;
var
  LPasses: TArray<TD3DrawPass>;
  LPass: TD3DrawPass;
  LNumSurfaces, LProcessed: Integer;
begin
  FViewState.DepthFunc := GLS_DEPTHFUNC_EQUAL;
  LPasses := FViewState.View.Passes;

  // clear the z buffer, set the projection matrix, etc
  BeginDrawingView;

  // decide how much overbrighting we are going to do
  DetermineLightScale;

  // fill the depth buffer and clear color buffer to black except on subviews (no pass: a 2D view)
  for LPass in PassesOf(LPasses, [TD3DrawPassKind.FillDepth]) do
    FDepthPass.Fill(LPass);

  // main light renderer
  FViewPasses.DrawInteractions(FViewState.View, PassesOf(LPasses, [TD3DrawPassKind.BeginLight,
    TD3DrawPassKind.StencilShadows, TD3DrawPassKind.Interactions, TD3DrawPassKind.TranslucentInteractions]));

  // disable stencil shadow test
  FDevice.StencilFunc(GL_ALWAYS, 128, 255);

  // uplight the entire screen to crutch up not having better blending range
  FViewPasses.LightScale(FViewState.View, FViewState.LightScale, FViewState.OverBright);

  // now draw any non-light dependent shading passes (every surface: the number processed decides the second call,
  // not the passes of the plan)
  LNumSurfaces := Length(FViewState.View.DrawSurfs);
  LProcessed := FViewPasses.DrawShaderPasses(FViewState.View, 0, LNumSurfaces);

  // fob and blend lights
  FViewPasses.FogAllLights(FViewState.View, PassesOf(LPasses, [TD3DrawPassKind.FogLight,
    TD3DrawPassKind.BlendLight]));

  // now draw any post-processing effects using _currentRender
  if LProcessed < LNumSurfaces then
    FViewPasses.DrawShaderPasses(FViewState.View, LProcessed, LNumSurfaces - LProcessed);

  RenderDebugTools;
end;

procedure TD3Backend.DrawView(const ACommand: TD3BackendCommand);
begin
  FViewState.View := ACommand.View;
  FState.SetMirrorView(ACommand.View.IsMirror);

  // we will need to do a new copyTexSubImage of the screen
  // when a SS_POST_PROCESS material is used
  FViewState.CurrentRenderCopied := False;

  // if there aren't any drawsurfs, do nothing
  if Length(ACommand.View.DrawSurfs) = 0 then
    Exit;

  // skip render bypasses everything that has models, assuming
  // them to be 3D views, but leaves 2D rendering visible
  if FSettings.SkipRender and ACommand.View.HasViewEntities then
    Exit;

  // render the scene (r_skipRenderContext and r_showOverDraw are off)
  DrawStandardView;
end;

procedure TD3Backend.ExecuteCommands(const ACommands: TArray<TD3BackendCommand>);
var
  LCommand: TD3BackendCommand;
begin
  if (Length(ACommands) = 0) or ((Length(ACommands) = 1) and (ACommands[0].Kind = TD3BackendCommandKind.Nop)) then
    Exit;

  // needed for editor rendering
  FState.SetDefaultState;

  for LCommand in ACommands do
    case LCommand.Kind of
      TD3BackendCommandKind.Nop:
        ;
      TD3BackendCommandKind.DrawView:
        DrawView(LCommand);
      TD3BackendCommandKind.SetBuffer:
        SetBuffer(LCommand);
      TD3BackendCommandKind.SwapBuffers:
        SwapBuffers;
      TD3BackendCommandKind.CopyRender:
        CopyRender(LCommand);
    end;

  // go back to the default texture so the editor doesn't mess up a bound image
  FState.UnbindTexture2D;
end;

end.
