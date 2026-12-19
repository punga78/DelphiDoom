{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - the contracts of the text drawn at the    }
{  resolution of the display (issue 184): the finer characters of a font and    }
{  where a widget leaves the ink of its text                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.XcomFontDetail.Intf;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomSurface.Surface, DelphiDoom.XcomSurface.Ink.Types,
  DelphiDoom.XcomSurface.FontDetail.Intf;

type
  /// <summary>
  ///   The characters of a font of the game at the resolution of the display: a font that was laid over the
  ///   pictures of the game (a font of the system) can draw them again, finer, for the same cells
  /// </summary>
  IXcomFontDetail = interface
    ['{5E0C7A41-2B9D-4F83-9A16-184000000002}']
    /// <summary>How many pixels of the display a pixel of the game takes; less than 2: the text is not drawn finer</summary>
    function Scale: Integer;
    /// <summary>
    ///   The character at the current scale; false when the font of the system does not draw it (it is then the
    ///   picture of the game, enlarged)
    /// </summary>
    function TryGetGlyph(ACode: Cardinal; out AGlyph: TXcomDetailGlyph): Boolean;
    /// <summary>Where the ink goes</summary>
    function Layers: IXcomInkLayers;
  end;

implementation

end.
