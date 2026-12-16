{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the palette of the display as the renderer sets it     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.Palette.Intf;

{$I Doom32.inc}

interface

uses
  d_delphi;

type
  /// <summary>
  ///   The part of the change of palette that depends on the renderer of the program (issue #252,
  ///   slice 4): the status bars, the finales, the intermissions, the menus, D_Display and the
  ///   palette flashes of the weapons of Hexen call it (through TVideoRoutines) where they had a
  ///   branch of the define OPENGL. Tepid: it runs when the palette changes, never per pixel
  /// </summary>
  IEngineRendererPalette = interface
    ['{4B7D2E19-8A6C-4F03-B5E1-C92D6A0F3E74}']
    /// <summary>
    ///   Sets the palette of the display (I_SetPalette of i_video or of gl_main); 768 bytes, R, G, B
    /// </summary>
    procedure SetPalette(const APalette: PByteArray);
    /// <summary>
    ///   Selects the palette AIndex of PLAYPAL (damage, bonus, radiation suit) in the renderer:
    ///   R_SetPalette of r_hires in software, gld_SetPalette of gl_render in OpenGL
    /// </summary>
    procedure SelectPalette(const AIndex: Integer);
  end;

implementation

end.
