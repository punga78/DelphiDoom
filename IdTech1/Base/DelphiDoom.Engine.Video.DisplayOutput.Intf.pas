{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what the cold classes ask of the video of the game     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Video.DisplayOutput.Intf;

{$I Doom32.inc}

interface

uses
  d_delphi;

type
  /// <summary>
  ///   The video of the game (i_video.pas in the software renderer, gl_main.pas in OpenGL) as the
  ///   classes of the engine need it outside the drawing: the palette of the display, the copy of
  ///   the screen and the end of the graphics
  /// </summary>
  IEngineDisplayOutput = interface
    ['{5E1C7A92-0B4D-4F36-9A68-D2F3107B8C45}']
    /// <summary>Sets the palette of the display (I_SetPalette); 768 bytes, R, G, B</summary>
    procedure SetPalette(const APalette: PByteArray);
    /// <summary>
    ///   Copies the screen, 32 bits per pixel, to ADestination (I_ReadScreen32), which holds
    ///   SCREENWIDTH x SCREENHEIGHT pixels
    /// </summary>
    procedure ReadScreen32(const ADestination: Pointer);
    /// <summary>True if the first row given by ReadScreen32 is the bottom one of the picture</summary>
    function IsScreenBottomUp: Boolean;
    /// <summary>Shuts the graphics down (I_ShutDownGraphics)</summary>
    procedure ShutDownGraphics;
  end;

implementation

end.
