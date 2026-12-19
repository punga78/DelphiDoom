{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - the contract of who draws the characters  }
{  of a font of the system (GDI in the program, a fake in the tests)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.GlyphRasterizer.Intf;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomSurface.Glyph.Types;

type
  /// <summary>Draws the characters of one font at one size: the only part of the fonts of the system that needs the system</summary>
  IXcomGlyphRasterizer = interface
    ['{2F6B9D14-8A3E-4C75-B0D2-71E5A9C3F846}']
    /// <summary>Whether the font itself has the character (a font that the system would take from another one does not)</summary>
    function HasGlyph(ACode: Cardinal): Boolean;
    /// <summary>
    ///   The pixels of the character that have ink and how much each is covered (0 to 255); false when the
    ///   character has no ink (a space) or cannot be drawn. Top is counted from the same row for every character
    /// </summary>
    function Rasterize(ACode: Cardinal; out AGlyph: TXcomGlyphBitmap): Boolean;
    /// <summary>
    ///   The row of the baseline of the font, counted as Top is: the same text drawn at another scale is lined
    ///   up on it
    /// </summary>
    function Baseline: Integer;
  end;

implementation

end.
