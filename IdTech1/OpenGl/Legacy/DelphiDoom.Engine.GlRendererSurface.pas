{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the 2D drawing surface with the OpenGL renderer        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlRendererSurface;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.Surface.Intf;

type
  /// <summary>
  ///   IEngineRendererSurface of the OpenGL renderer: the text of the branches with OPENGL of
  ///   V_Init, V_CalcPreserveTables and V_FullScreenStretch (v_video.pas)
  /// </summary>
  TEngineGlRendererSurface = class(TInterfacedObject, IEngineRendererSurface)
  public
    /// <summary>
    ///   The size of the texture of the 2D drawing for the screen (TVideoScreenLayout.GlDrawSize),
    ///   kept in the GLDRAW* of v_data: the surface is GLDRAWWIDTH x GLDRAWHEIGHT
    /// </summary>
    procedure PrepareSurface(const AScreenWidth, AScreenHeight: Integer; out AWidth, AHeight: Integer);
    /// <summary>V_FullScreenStretchGl of v_video</summary>
    procedure StretchFullScreen;
    /// <summary>
    ///   Always True: the 2D drawing of OpenGL goes to screen32 (the text of the branches with OPENGL
    ///   of TEngineOverlayCanvas.Flash and TEngineVideoPageHost.TryDrawExternalTexture)
    /// </summary>
    function DrawsTrueColor: Boolean;
  end;

implementation

uses
  DelphiDoom.Video.ScreenLayout,
  v_data,
  v_video;

{ TEngineGlRendererSurface }

procedure TEngineGlRendererSurface.PrepareSurface(const AScreenWidth, AScreenHeight: Integer;
  out AWidth, AHeight: Integer);
var
  LSize: TVideoGlDrawSize;
begin
  LSize := TVideoScreenLayout.GlDrawSize(AScreenWidth, AScreenHeight);
  TVideoDataRoutines.GLDRAWWIDTH := LSize.Width;
  TVideoDataRoutines.GLDRAWHEIGHT := LSize.Height;
  TVideoDataRoutines.GLDRAWTEXWIDTH := LSize.TextureWidth;
  TVideoDataRoutines.GLDRAWTEXHEIGHT := LSize.TextureHeight;
  AWidth := TVideoDataRoutines.GLDRAWWIDTH;
  AHeight := TVideoDataRoutines.GLDRAWHEIGHT;
end;

procedure TEngineGlRendererSurface.StretchFullScreen;
begin
  TVideoRoutines.V_FullScreenStretchGl;
end;

function TEngineGlRendererSurface.DrawsTrueColor: Boolean;
begin
  Result := True;
end;

end.
