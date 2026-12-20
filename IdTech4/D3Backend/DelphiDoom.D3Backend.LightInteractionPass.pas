{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the light loop of the ARB2 path                }
{                                                                              }
{  Port of RB_ARB2_DrawInteractions (draw_arb2.cpp) of the Doom 3 GPL Source   }
{  Code, without RB_ARB2_CreateDrawInteractions (slice 5: a contract).         }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company. This unit }
{  is derived from the Doom 3 GPL source code and is therefore available under }
{  the GNU General Public License, version 3 or (at your option) any later     }
{  version, with the additional terms of the Doom 3 Source Code License        }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.LightInteractionPass;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Render.DrawPass.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.D3Backend.Settings.Intf,
  DelphiDoom.D3Backend.LightPassSettings.Intf,
  DelphiDoom.D3Backend.InteractionDrawer.Intf,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.ViewState,
  DelphiDoom.D3Backend.StencilShadowPass;

type
  /// <summary>
  ///   For each light the view draws (the BeginLight passes of TD3DrawViewPlan: not a fog or blend light, with
  ///   interactions), the stencil cleared to its scissor when it has shadows (otherwise the stencil test always
  ///   passes), the global shadows, the local interactions, the local shadows, the global interactions, and the
  ///   translucent interactions with GLS_DEPTHFUNC_LESS and no stencil test. With r_useShadowVertexProgram the shadow
  ///   program is enabled and bound before each shadow pass, even when the light has no shadows (as the original)
  /// </summary>
  TD3LightInteractionPass = class sealed
  strict private
    FDevice: ID3GlDevice;
    FState: ID3GlState;
    FBackendSettings: ID3BackendSettings;
    FSettings: ID3LightPassSettings;
    FViewState: TD3BackendViewState;
    FShadowPass: TD3StencilShadowPass;
    FInteractions: ID3BackendInteractionDrawer;
    procedure BindShadowProgram;
    procedure DrawLight(const AView: TD3BackendView; const ALightIndex: Integer);
  public
    /// <summary>
    ///   EArgumentNilException if a dependency is nil; the view state and the shadow pass are not owned
    /// </summary>
    constructor Create(const ADevice: ID3GlDevice; const AState: ID3GlState;
      const ABackendSettings: ID3BackendSettings; const ASettings: ID3LightPassSettings;
      const AViewState: TD3BackendViewState; const AShadowPass: TD3StencilShadowPass;
      const AInteractions: ID3BackendInteractionDrawer);
    /// <summary>
    ///   RB_ARB2_DrawInteractions of AView (backEnd.viewDef: the state of the view must have it) with the light
    ///   passes of its plan; ED3BackendException for a pass whose light is not in AView.Lights
    /// </summary>
    procedure Draw(const AView: TD3BackendView; const ALightPasses: TArray<TD3DrawPass>);
  end;

implementation

uses
  System.SysUtils,
  dglOpenGL,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Shadow.Types;

resourcestring
  SLightLoopDeviceNil = 'The light loop needs a device';
  SLightLoopStateNil = 'The light loop needs the GL state';
  SLightLoopBackendSettingsNil = 'The light loop needs the settings of the backend';
  SLightLoopSettingsNil = 'The light loop needs the settings of the light passes';
  SLightLoopViewStateNil = 'The light loop needs the state of the view';
  SLightLoopShadowsNil = 'The light loop needs the stencil shadows';
  SLightLoopInteractionsNil = 'The light loop needs the interactions';
  SLightLoopLightIndex = 'RB_ARB2_DrawInteractions: the light %d of a pass is not a light of the view (%d lights)';

{ TD3LightInteractionPass }

constructor TD3LightInteractionPass.Create(const ADevice: ID3GlDevice; const AState: ID3GlState;
  const ABackendSettings: ID3BackendSettings; const ASettings: ID3LightPassSettings;
  const AViewState: TD3BackendViewState; const AShadowPass: TD3StencilShadowPass;
  const AInteractions: ID3BackendInteractionDrawer);
begin
  inherited Create;
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SLightLoopDeviceNil);
  if not Assigned(AState) then
    raise EArgumentNilException.Create(SLightLoopStateNil);
  if not Assigned(ABackendSettings) then
    raise EArgumentNilException.Create(SLightLoopBackendSettingsNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SLightLoopSettingsNil);
  if not Assigned(AViewState) then
    raise EArgumentNilException.Create(SLightLoopViewStateNil);
  if not Assigned(AShadowPass) then
    raise EArgumentNilException.Create(SLightLoopShadowsNil);
  if not Assigned(AInteractions) then
    raise EArgumentNilException.Create(SLightLoopInteractionsNil);
  FDevice := ADevice;
  FState := AState;
  FBackendSettings := ABackendSettings;
  FSettings := ASettings;
  FViewState := AViewState;
  FShadowPass := AShadowPass;
  FInteractions := AInteractions;
end;

procedure TD3LightInteractionPass.BindShadowProgram;
begin
  FDevice.Enable(GL_VERTEX_PROGRAM_ARB);
  FDevice.BindProgram(GL_VERTEX_PROGRAM_ARB, D3_VPROG_STENCIL_SHADOW);
end;

procedure TD3LightInteractionPass.DrawLight(const AView: TD3BackendView; const ALightIndex: Integer);
var
  LScissor: TD3ScreenRect;
begin
  // clear the stencil buffer if needed
  if AView.Lights[ALightIndex].Shadows.HasShadows then
  begin
    LScissor := AView.Lights[ALightIndex].Parms.ScissorRect;
    FViewState.CurrentScissor := LScissor;
    if FBackendSettings.UseScissor then
      FDevice.Scissor(AView.Viewport.X1 + LScissor.X1, AView.Viewport.Y1 + LScissor.Y1,
        LScissor.X2 + 1 - LScissor.X1, LScissor.Y2 + 1 - LScissor.Y1);
    FDevice.Clear(GL_STENCIL_BUFFER_BIT);
  end
  else
    // no shadows, so no need to read or write the stencil buffer
    FDevice.StencilFunc(GL_ALWAYS, 128, 255);

  if FSettings.UseShadowVertexProgram then
  begin
    BindShadowProgram;
    FShadowPass.Draw(AView.Lights[ALightIndex].Shadows.GlobalShadows, AView.Lights[ALightIndex]);
    FInteractions.CreateDrawInteractions(AView, ALightIndex, TD3DrawPassList.LocalInteractions);
    BindShadowProgram;
    FShadowPass.Draw(AView.Lights[ALightIndex].Shadows.LocalShadows, AView.Lights[ALightIndex]);
    FInteractions.CreateDrawInteractions(AView, ALightIndex, TD3DrawPassList.GlobalInteractions);
    // if there weren't any globalInteractions, it would have stayed on
    FDevice.Disable(GL_VERTEX_PROGRAM_ARB);
  end
  else
  begin
    FShadowPass.Draw(AView.Lights[ALightIndex].Shadows.GlobalShadows, AView.Lights[ALightIndex]);
    FInteractions.CreateDrawInteractions(AView, ALightIndex, TD3DrawPassList.LocalInteractions);
    FShadowPass.Draw(AView.Lights[ALightIndex].Shadows.LocalShadows, AView.Lights[ALightIndex]);
    FInteractions.CreateDrawInteractions(AView, ALightIndex, TD3DrawPassList.GlobalInteractions);
  end;

  // translucent surfaces never get stencil shadowed
  if FSettings.SkipTranslucent then
    Exit;

  FDevice.StencilFunc(GL_ALWAYS, 128, 255);

  FViewState.DepthFunc := GLS_DEPTHFUNC_LESS;
  FInteractions.CreateDrawInteractions(AView, ALightIndex, TD3DrawPassList.TranslucentInteractions);

  FViewState.DepthFunc := GLS_DEPTHFUNC_EQUAL;
end;

procedure TD3LightInteractionPass.Draw(const AView: TD3BackendView; const ALightPasses: TArray<TD3DrawPass>);
var
  LPass: TD3DrawPass;
begin
  FState.SelectTexture(0);
  FDevice.DisableClientState(GL_TEXTURE_COORD_ARRAY);

  // for each light, perform adding and shadowing: the plan has a BeginLight pass for the lights the original does
  // not skip (fog and blend lights are drawn later, a light without interactions not at all)
  for LPass in ALightPasses do
  begin
    if LPass.Kind <> TD3DrawPassKind.BeginLight then
      Continue;
    if (LPass.LightIndex < 0) or (LPass.LightIndex > High(AView.Lights)) then
      raise ED3BackendException.CreateFmt(SLightLoopLightIndex, [LPass.LightIndex, Length(AView.Lights)]);
    DrawLight(AView, LPass.LightIndex);
  end;

  // disable stencil shadow test
  FDevice.StencilFunc(GL_ALWAYS, 128, 255);

  FState.SelectTexture(0);
  FDevice.EnableClientState(GL_TEXTURE_COORD_ARRAY);
end;

end.
