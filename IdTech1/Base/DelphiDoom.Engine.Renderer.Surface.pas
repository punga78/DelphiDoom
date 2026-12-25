{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the 2D drawing surface with the software renderer      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Surface;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.Surface.Intf;

type
  /// <summary>
  ///   IEngineRendererSurface of the software renderer: the text of the branches without OPENGL of
  ///   V_Init, V_CalcPreserveTables and V_FullScreenStretch (v_video.pas)
  /// </summary>
  TEngineRendererSurface = class(TInterfacedObject, IEngineRendererSurface)
  public
    /// <summary>The surface is the screen: AScreenWidth x AScreenHeight</summary>
    procedure PrepareSurface(const AScreenWidth, AScreenHeight: Integer; out AWidth, AHeight: Integer);
    /// <summary>V_FullScreenStretchSoftware of v_video</summary>
    procedure StretchFullScreen;
    /// <summary>
    ///   The video mode of r_hires is 32 bit (the text of the branches without OPENGL of
    ///   TEngineOverlayCanvas.Flash and TEngineVideoPageHost.TryDrawExternalTexture)
    /// </summary>
    function DrawsTrueColor: Boolean;
  end;

implementation

uses
  r_hires,
  v_video;

{ TEngineRendererSurface }

procedure TEngineRendererSurface.PrepareSurface(const AScreenWidth, AScreenHeight: Integer;
  out AWidth, AHeight: Integer);
begin
  AWidth := AScreenWidth;
  AHeight := AScreenHeight;
end;

procedure TEngineRendererSurface.StretchFullScreen;
begin
  TVideoRoutines.V_FullScreenStretchSoftware;
end;

function TEngineRendererSurface.DrawsTrueColor: Boolean;
begin
  Result := TRendererHires.videomode = vm32bit;
end;

end.
