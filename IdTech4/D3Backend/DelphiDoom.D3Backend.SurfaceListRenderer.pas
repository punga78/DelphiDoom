{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - a list of surfaces with a function            }
{                                                                              }
{  Port of RB_EnterWeaponDepthHack, RB_EnterModelDepthHack, RB_LeaveDepthHack  }
{  and RB_RenderDrawSurfListWithFunction (tr_render.cpp) of the Doom 3 GPL     }
{  Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media       }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.SurfaceListRenderer;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.Settings.Intf,
  DelphiDoom.D3Backend.View.Types,
  DelphiDoom.D3Backend.ViewState;

type
  /// <summary>The function of a list: draws one surface (triFunc_ of the original)</summary>
  TD3SurfaceFunction = reference to procedure(const ASurface: TD3BackendSurface);

  /// <summary>
  ///   Runs a function on a range of the surfaces of the view, with the modelview matrix of each space, the depth
  ///   hacks and the scissor of each surface. The function reads ViewState.CurrentSpace to know whether the space
  ///   changed; it is updated after the function
  /// </summary>
  TD3SurfaceListRenderer = class sealed
  strict private
    FDevice: ID3GlDevice;
    FSettings: ID3BackendSettings;
    FViewState: TD3BackendViewState;
    procedure EnterWeaponDepthHack(const AView: TD3BackendView);
    procedure EnterModelDepthHack(const AView: TD3BackendView; const ADepth: Single);
    procedure LeaveDepthHack(const AView: TD3BackendView);
  public
    /// <summary>EArgumentNilException if a dependency is nil; the view state is not owned</summary>
    constructor Create(const ADevice: ID3GlDevice; const ASettings: ID3BackendSettings;
      const AViewState: TD3BackendViewState);
    /// <summary>
    ///   RB_RenderDrawSurfListWithFunction of ACount surfaces of the view from AFirst: the current space is none at
    ///   the start (the first surface loads its matrix)
    /// </summary>
    procedure RenderDrawSurfList(const AFirst, ACount: Integer; const AFunction: TD3SurfaceFunction);
  end;

implementation

uses
  System.SysUtils,
  dglOpenGL,
  DelphiDoom.D3Render.ScreenRect,
  DelphiDoom.D3Render.Types;

resourcestring
  SSurfaceListDeviceNil = 'The surface list needs a device';
  SSurfaceListSettingsNil = 'The surface list needs the settings of the backend';
  SSurfaceListStateNil = 'The surface list needs the state of the view';

{ TD3SurfaceListRenderer }

constructor TD3SurfaceListRenderer.Create(const ADevice: ID3GlDevice; const ASettings: ID3BackendSettings;
  const AViewState: TD3BackendViewState);
begin
  inherited Create;
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SSurfaceListDeviceNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SSurfaceListSettingsNil);
  if not Assigned(AViewState) then
    raise EArgumentNilException.Create(SSurfaceListStateNil);
  FDevice := ADevice;
  FSettings := ASettings;
  FViewState := AViewState;
end;

procedure TD3SurfaceListRenderer.EnterWeaponDepthHack(const AView: TD3BackendView);
var
  LMatrix: TD3Matrix4;
begin
  FDevice.DepthRange(0, 0.5);

  LMatrix := AView.ProjectionMatrix;
  LMatrix[14] := LMatrix[14] * 0.25;

  FDevice.MatrixMode(GL_PROJECTION);
  FDevice.LoadMatrixf(@LMatrix[0]);
  FDevice.MatrixMode(GL_MODELVIEW);
end;

procedure TD3SurfaceListRenderer.EnterModelDepthHack(const AView: TD3BackendView; const ADepth: Single);
var
  LMatrix: TD3Matrix4;
begin
  FDevice.DepthRange(0, 1);

  LMatrix := AView.ProjectionMatrix;
  LMatrix[14] := LMatrix[14] - ADepth;

  FDevice.MatrixMode(GL_PROJECTION);
  FDevice.LoadMatrixf(@LMatrix[0]);
  FDevice.MatrixMode(GL_MODELVIEW);
end;

procedure TD3SurfaceListRenderer.LeaveDepthHack(const AView: TD3BackendView);
var
  LMatrix: TD3Matrix4;
begin
  FDevice.DepthRange(0, 1);

  LMatrix := AView.ProjectionMatrix;
  FDevice.MatrixMode(GL_PROJECTION);
  FDevice.LoadMatrixf(@LMatrix[0]);
  FDevice.MatrixMode(GL_MODELVIEW);
end;

procedure TD3SurfaceListRenderer.RenderDrawSurfList(const AFirst, ACount: Integer;
  const AFunction: TD3SurfaceFunction);
var
  LView: TD3BackendView;
  LIndex: Integer;
  LSurface: TD3BackendSurface;
  LSpace: TD3BackendSpace;
  LMatrix: TD3Matrix4;
  LScissor: TD3ScreenRect;
begin
  LView := FViewState.View;
  FViewState.CurrentSpace := D3_NO_SPACE;

  for LIndex := AFirst to AFirst + ACount - 1 do
  begin
    LSurface := LView.DrawSurfs[LIndex];
    LSpace := LView.Spaces[LSurface.Space];

    // change the matrix if needed
    if LSurface.Space <> FViewState.CurrentSpace then
    begin
      LMatrix := LSpace.ModelViewMatrix;
      FDevice.LoadMatrixf(@LMatrix[0]);
    end;

    if LSpace.WeaponDepthHack then
      EnterWeaponDepthHack(LView);

    if LSpace.ModelDepthHack <> 0 then
      EnterModelDepthHack(LView, LSpace.ModelDepthHack);

    // change the scissor if needed
    if FSettings.UseScissor and not FViewState.CurrentScissor.Equals(LSurface.ScissorRect) then
    begin
      LScissor := LSurface.ScissorRect;
      FViewState.CurrentScissor := LScissor;
      FDevice.Scissor(LView.Viewport.X1 + LScissor.X1, LView.Viewport.Y1 + LScissor.Y1,
        LScissor.X2 + 1 - LScissor.X1, LScissor.Y2 + 1 - LScissor.Y1);
    end;

    // render it
    AFunction(LSurface);

    if LSpace.WeaponDepthHack or (LSpace.ModelDepthHack <> 0) then
      LeaveDepthHack(LView);

    FViewState.CurrentSpace := LSurface.Space;
  end;
end;

end.
