{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the light scale                                }
{                                                                              }
{  Port of RB_STD_LightScale (draw_common.cpp) of the Doom 3 GPL Source Code.  }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company. This unit }
{  is derived from the Doom 3 GPL source code and is therefore available under }
{  the GNU General Public License, version 3 or (at your option) any later     }
{  version, with the additional terms of the Doom 3 Source Code License        }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and trademarks, }
{  no use of the licensors' names for publicity, warranty disclaimer). The     }
{  repository as a whole is GPL v2 or later.                                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.LightScalePass;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.GlState.Intf,
  DelphiDoom.D3Backend.Settings.Intf,
  DelphiDoom.D3Backend.ShaderPassSettings.Intf,
  DelphiDoom.D3Backend.Images.Intf,
  DelphiDoom.D3Backend.ViewState;

type
  /// <summary>
  ///   The LightScale pass: full screen modulations of the color buffer until the overbright of the view is reached
  /// </summary>
  TD3LightScalePass = class sealed
  strict private
    FDevice: ID3GlDevice;
    FState: ID3GlState;
    FSettings: ID3BackendSettings;
    FShaderSettings: ID3ShaderPassSettings;
    FImages: ID3BackendImages;
    FViewState: TD3BackendViewState;
  public
    /// <summary>EArgumentNilException if a dependency is nil; the view state is not owned</summary>
    constructor Create(const ADevice: ID3GlDevice; const AState: ID3GlState; const ASettings: ID3BackendSettings;
      const AShaderSettings: ID3ShaderPassSettings; const AImages: ID3BackendImages;
      const AViewState: TD3BackendViewState);
    /// <summary>RB_STD_LightScale with the overbright of the view state (nothing when it is 1)</summary>
    procedure Draw;
  end;

implementation

uses
  System.SysUtils,
  dglOpenGL,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Backend.View.Types;

resourcestring
  SLightScaleDeviceNil = 'The light scale needs a device';
  SLightScaleStateNil = 'The light scale needs the GL state';
  SLightScaleSettingsNil = 'The light scale needs the settings of the backend';
  SLightScaleShaderSettingsNil = 'The light scale needs the settings of the shader passes';
  SLightScaleImagesNil = 'The light scale needs the images of every view';
  SLightScaleViewStateNil = 'The light scale needs the state of the view';

{ TD3LightScalePass }

constructor TD3LightScalePass.Create(const ADevice: ID3GlDevice; const AState: ID3GlState;
  const ASettings: ID3BackendSettings; const AShaderSettings: ID3ShaderPassSettings; const AImages: ID3BackendImages;
  const AViewState: TD3BackendViewState);
begin
  inherited Create;
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SLightScaleDeviceNil);
  if not Assigned(AState) then
    raise EArgumentNilException.Create(SLightScaleStateNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SLightScaleSettingsNil);
  if not Assigned(AShaderSettings) then
    raise EArgumentNilException.Create(SLightScaleShaderSettingsNil);
  if not Assigned(AImages) then
    raise EArgumentNilException.Create(SLightScaleImagesNil);
  if not Assigned(AViewState) then
    raise EArgumentNilException.Create(SLightScaleViewStateNil);
  FDevice := ADevice;
  FState := AState;
  FSettings := ASettings;
  FShaderSettings := AShaderSettings;
  FImages := AImages;
  FViewState := AViewState;
end;

procedure TD3LightScalePass.Draw;
var
  LView: TD3BackendView;
  LOverBright, LValue, LFactor: Single;
begin
  LOverBright := FViewState.OverBright;
  if LOverBright = 1.0 then
    Exit;

  if FShaderSettings.SkipLightScale then
    Exit;

  LView := FViewState.View;
  // the scissor may be smaller than the viewport for subviews
  if FSettings.UseScissor then
  begin
    FDevice.Scissor(LView.Viewport.X1 + LView.Scissor.X1, LView.Viewport.Y1 + LView.Scissor.Y1,
      LView.Scissor.X2 - LView.Scissor.X1 + 1, LView.Scissor.Y2 - LView.Scissor.Y1 + 1);
    FViewState.CurrentScissor := LView.Scissor;
  end;

  // full screen blends
  FDevice.LoadIdentity;
  FDevice.MatrixMode(GL_PROJECTION);
  FDevice.PushMatrix;
  FDevice.LoadIdentity;
  FDevice.Ortho(0, 1, 0, 1, -1, 1);

  FState.State(GLS_SRCBLEND_DST_COLOR or GLS_DSTBLEND_SRC_COLOR);
  // so mirror views also get it
  FState.Cull(TMaterialCullType.TwoSided);
  FImages.BindNull;
  FDevice.Disable(GL_DEPTH_TEST);
  FDevice.Disable(GL_STENCIL_TEST);

  LValue := 1;
  // a little extra slop
  while Abs(LValue - LOverBright) > 0.01 do
  begin
    LFactor := LOverBright / LValue;
    LFactor := LFactor / 2;
    if LFactor > 1 then
      LFactor := 1;
    FDevice.Color3f(LFactor, LFactor, LFactor);
    LValue := LValue * LFactor;
    LValue := LValue * 2;

    FDevice.BeginPrimitives(GL_QUADS);
    FDevice.Vertex2f(0, 0);
    FDevice.Vertex2f(0, 1);
    FDevice.Vertex2f(1, 1);
    FDevice.Vertex2f(1, 0);
    FDevice.EndPrimitives;
  end;

  FDevice.PopMatrix;
  FDevice.Enable(GL_DEPTH_TEST);
  FDevice.MatrixMode(GL_MODELVIEW);
  FState.Cull(TMaterialCullType.FrontSided);
end;

end.
