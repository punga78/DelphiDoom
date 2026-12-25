{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the 2D drawing surface as v_video asks the renderer     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Surface.Intf;

{$I Doom32.inc}

interface

type
  /// <summary>
  ///   The part of v_video that depends on the renderer of the program (issue #252, slice 4): the
  ///   size of the surface the screens are made for, and the stretch of a 4:3 page over a wide
  ///   screen. Cold or once per frame: V_Init, and the finales, the intermissions and the pages that
  ///   stretch what they drew
  /// </summary>
  IEngineRendererSurface = interface
    ['{3D8B6F12-5A4C-4E97-B1D3-7C2E0A9F4B65}']
    /// <summary>
    ///   Prepares the surface of the screens of size AScreenWidth x AScreenHeight and gives its size:
    ///   the screen itself in software; in OpenGL the size of the texture of the 2D drawing, that it
    ///   writes into the GLDRAW* of v_data
    /// </summary>
    procedure PrepareSurface(const AScreenWidth, AScreenHeight: Integer; out AWidth, AHeight: Integer);
    /// <summary>
    ///   Stretches the page drawn on the foreground screen over a wide screen (V_FullScreenStretch):
    ///   on the 8 or 32 bit screen in software, on the 32 bit surface in OpenGL
    /// </summary>
    procedure StretchFullScreen;
  end;

implementation

end.
