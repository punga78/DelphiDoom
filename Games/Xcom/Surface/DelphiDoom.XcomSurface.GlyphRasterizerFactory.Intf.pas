{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - the contract of who draws the characters  }
{  of a font of the system (GDI in the program, a fake in the tests)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.GlyphRasterizerFactory.Intf;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomSurface.Glyph.Types,
  DelphiDoom.XcomSurface.GlyphRasterizer.Intf;

type
  /// <summary>Opens the fonts of the system</summary>
  IXcomGlyphRasterizerFactory = interface
    ['{9C41E7A3-5D02-4B8F-A6E1-3B7F0D2C8A59}']
    /// <summary>
    ///   The rasterizer of a font, or nil with the reason when the font is not there. AScale multiplies the size:
    ///   1 for the 320 x 200 screen; a larger whole number gives the same characters for a screen that many times
    ///   larger (the text at the real resolution of the display, which the game does not draw yet)
    /// </summary>
    function CreateRasterizer(const AFace: TXcomFontFace; AScale: Integer; out AReason: string): IXcomGlyphRasterizer;
  end;

implementation

end.
