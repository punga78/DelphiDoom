{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - contracts Derived from OpenXcom (the     }
{  OpenXcom Developers), available under the GNU General Public License,       }
{  version 3 or (at your option) any later version; see                        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.Intf;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomSurface.Surface;

type
  /// <summary>Loads a picture of the game (a file of Language\, a .BMP, .PNG...) into a surface (Surface::loadImage)</summary>
  IXcomSurfaceLoader = interface
    ['{5E7F2A91-3C68-4B1D-A4E0-8F6D1B9C0A27}']
    /// <param name="AWidth">The size the surface is created with before the file is loaded</param>
    /// <summary>Loads an image as a surface of the given size.</summary>
    function LoadImage(const AName: string; AWidth, AHeight: Integer): TXcomSurface;
  end;

implementation

end.
