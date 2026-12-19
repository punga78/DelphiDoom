{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - contracts Derived from OpenXcom (the     }
{  OpenXcom Developers), available under the GNU General Public License,       }
{  version 3 or (at your option) any later version; see                        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.ShadeFunction.Intf;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomSurface.Surface;

type
  /// <summary>
  ///   The function that ShaderDraw applies to every pixel of a shaded blit: it changes the destination pixel
  ///   using the source pixel (the color functions of Surface.cpp)
  /// </summary>
  IXcomShadeFunction = interface
    ['{C3A1D5E2-7B44-4F0A-9E16-2D8B5A7C91F3}']
    /// <param name="AShade">The shade to add to the low four bits of the pixel</param>
    /// <param name="ANewColor">The color group to use (already shifted by four bits); ignored by the standard shade</param>
    /// <summary>Computes a shaded destination pixel from the source pixel, the shade and the new color.</summary>
    procedure Apply(var ADest: Byte; ASource: Byte; AShade, ANewColor: Integer);
  end;

implementation

end.
