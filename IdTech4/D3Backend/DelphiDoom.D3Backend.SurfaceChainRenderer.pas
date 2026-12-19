{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - a chain of surfaces of a light with a function }
{                                                                              }
{  Port of RB_RenderDrawSurfChainWithFunction (tr_render.cpp) of the Doom 3    }
{  GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media   }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.SurfaceChainRenderer;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.Settings.Intf,
  DelphiDoom.D3Backend.SurfaceChain.Types,
  DelphiDoom.D3Backend.ViewState;

type
  /// <summary>
  ///   The function of a chain: draws the surface of index AIndex in the chain (triFunc_ of the original)
  /// </summary>
  TD3SurfaceChainFunction = reference to procedure(const AIndex: Integer);

  /// <summary>
  ///   Runs a function on a chain of surfaces of a light (the shadows, the interactions: drawSurf_t.nextOnLight), with
  ///   the modelview matrix of each space, the depth hacks and the scissor of each surface. The function reads
  ///   ViewState.CurrentSpace to know whether the space changed; it is updated after the function
  /// </summary>
  TD3SurfaceChainRenderer = class sealed
  strict private
    FDevice: ID3GlDevice;
    FSettings: ID3BackendSettings;
    FViewState: TD3BackendViewState;
  public
    /// <summary>EArgumentNilException if a dependency is nil; the view state is not owned</summary>
    constructor Create(const ADevice: ID3GlDevice; const ASettings: ID3BackendSettings;
      const AViewState: TD3BackendViewState);
    /// <summary>
    ///   RB_RenderDrawSurfChainWithFunction: the current space is none at the start (the first surface loads its
    ///   matrix), then AFunction for every link in order
    /// </summary>
    procedure RenderChain(const ALinks: TArray<TD3SurfaceChainLink>; const AFunction: TD3SurfaceChainFunction);
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Types,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.DepthHack;

resourcestring
  SSurfaceChainDeviceNil = 'The surface chain needs a device';
  SSurfaceChainSettingsNil = 'The surface chain needs the settings of the backend';
  SSurfaceChainStateNil = 'The surface chain needs the state of the view';

{ TD3SurfaceChainRenderer }

constructor TD3SurfaceChainRenderer.Create(const ADevice: ID3GlDevice; const ASettings: ID3BackendSettings;
  const AViewState: TD3BackendViewState);
begin
  inherited Create;
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SSurfaceChainDeviceNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SSurfaceChainSettingsNil);
  if not Assigned(AViewState) then
    raise EArgumentNilException.Create(SSurfaceChainStateNil);
  FDevice := ADevice;
  FSettings := ASettings;
  FViewState := AViewState;
end;

procedure TD3SurfaceChainRenderer.RenderChain(const ALinks: TArray<TD3SurfaceChainLink>;
  const AFunction: TD3SurfaceChainFunction);
var
  LView: TD3BackendView;
  LIndex: Integer;
  LSpace: TD3BackendSpace;
  LMatrix: TD3Matrix4;
  LScissor: TD3ScreenRect;
begin
  LView := FViewState.View;
  FViewState.CurrentSpace := D3_NO_SPACE;

  for LIndex := 0 to High(ALinks) do
  begin
    LSpace := LView.Spaces[ALinks[LIndex].Space];

    // change the matrix if needed
    if ALinks[LIndex].Space <> FViewState.CurrentSpace then
    begin
      LMatrix := LSpace.ModelViewMatrix;
      FDevice.LoadMatrixf(@LMatrix[0]);
    end;

    if LSpace.WeaponDepthHack then
      TD3DepthHack.EnterWeapon(FDevice, LView);

    if LSpace.ModelDepthHack <> 0 then
      TD3DepthHack.EnterModel(FDevice, LView, LSpace.ModelDepthHack);

    // change the scissor if needed
    if FSettings.UseScissor and not FViewState.CurrentScissor.Equals(ALinks[LIndex].ScissorRect) then
    begin
      LScissor := ALinks[LIndex].ScissorRect;
      FViewState.CurrentScissor := LScissor;
      FDevice.Scissor(LView.Viewport.X1 + LScissor.X1, LView.Viewport.Y1 + LScissor.Y1,
        LScissor.X2 + 1 - LScissor.X1, LScissor.Y2 + 1 - LScissor.Y1);
    end;

    // render it
    AFunction(LIndex);

    if LSpace.WeaponDepthHack or (LSpace.ModelDepthHack <> 0) then
      TD3DepthHack.Leave(FDevice, LView);

    FViewState.CurrentSpace := ALinks[LIndex].Space;
  end;
end;

end.
