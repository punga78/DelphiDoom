{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - the contracts of the composition of the   }
{  frame in true color (issue 183): the content of the game stays at 8 bits,   }
{  the last step of the screen can make a picture of colors Derived from       }
{  OpenXcom (the OpenXcom Developers), available under the GNU General Public  }
{  License, version 3 or (at your option) any later version; see               }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomEngine.TrueColor.Intf;

interface

uses
  System.SysUtils, DelphiDoom.XcomSurface.Surface, DelphiDoom.XcomEngine.Types, DelphiDoom.XcomEngine.Intf;

type
  /// <summary>A frame of colors: one $FFRRGGBB value per pixel, rows from the top</summary>
  TXcomTrueColorPixels = TArray<Cardinal>;

  /// <summary>
  ///   What a display that shows a picture of colors also does (an optional interface of the device, as
  ///   IXcomWindowStyle): the picture has the size of the display, nothing is left to scale or to convert
  /// </summary>
  IXcomTrueColorDisplay = interface
    ['{7F3B1C90-5A2E-4D67-8B14-183000000001}']
    /// <summary>False when the device cannot show it (the screen then presents the 8 bit picture as before)</summary>
    function PresentTrueColor(const APixels: TXcomTrueColorPixels; AWidth, AHeight: Integer): Boolean;
  end;

  /// <summary>
  ///   Where a widget that can draw itself finer than the game picture leaves that drawing. The game picture
  ///   (the base surface, 8 bits) is shown DetailScale times larger; a widget that draws vectors (the globe)
  ///   also draws them on a surface of its own DetailScale times larger, with the same palette indexes, and
  ///   brackets its blit on the base surface with BeginLayer and EndLayer. When the frame is composed, the pixels
  ///   of the base surface that still are the ones the widget left take the detail; the ones that something drawn
  ///   later covered do not. The order of the blits of the game is therefore kept
  /// </summary>
  // stile-ok: S05 contract unit: the small interfaces of the composition in true color live together
  IXcomDetailLayers = interface
    ['{7F3B1C90-5A2E-4D67-8B14-183000000002}']
    /// <summary>How many pixels of the display a pixel of the game picture takes on each side; 1: no detail is used</summary>
    function DetailScale: Integer;
    /// <summary>Before the widget blits: the rectangle of the base surface (in its pixels) it is going to draw on</summary>
    procedure BeginLayer(ABase: TXcomSurface; AX, AY, AWidth, AHeight: Integer);
    /// <summary>
    ///   After the widget has blitted. ADetail is DetailScale times the rectangle, color 0 where the widget draws
    ///   nothing; it is not owned and must live until the frame is flipped
    /// </summary>
    procedure EndLayer(ABase, ADetail: TXcomSurface);
  end;

  /// <summary>
  ///   Where a widget leaves the colors of its pixels that are no color of the palette (a veil of smoke over what
  ///   is behind it: a blend). An optional interface of the composer; it works at every scale, 1 too. The widget
  ///   calls it right after it blitted on the base surface: the pixels that still are the ones it left when the
  ///   frame is composed take the color given, the ones something drawn later covered do not. The layers are of
  ///   one frame
  /// </summary>
  IXcomBlendLayers = interface
    ['{7F3B1C90-5A2E-4D67-8B14-183000000004}']
    /// <summary>Leaves the colors of the blends of a rectangle of the base surface</summary>
    /// <param name="AX">The rectangle of the base surface (in its pixels) the widget blitted on</param>
    /// <param name="AValid">Row after row from the top left corner of the rectangle, AStride bytes a row: not 0
    /// where the pixel has a color of its own</param>
    /// <param name="AColors">The colors ($FFRRGGBB) of those pixels, laid out as AValid</param>
    procedure AddBlendLayer(ABase: TXcomSurface; AX, AY, AWidth, AHeight: Integer; const AValid: TBytes;
      const AColors: TXcomTrueColorPixels; AStride: Integer);
  end;

  /// <summary>
  ///   Where a widget asks for its pixels to be enlarged with smooth edges instead of by the nearest pixel (issue
  ///   207: the sprites and the tiles of the battle). An optional interface of the composer; it works at a whole
  ///   scale of 2, 3 or 4 without bands, at the others nothing changes. The widget calls it right after it blitted
  ///   on the base surface: the pixels that still are the ones it left when the frame is composed are enlarged
  ///   looking at each other, the ones something drawn later covered stay as they are and are not looked at. The
  ///   layers are of one frame
  /// </summary>
  IXcomSmoothLayers = interface
    ['{7F3B1C90-5A2E-4D67-8B14-183000000006}']
    /// <summary>Asks for the pixels of a rectangle to be enlarged with smooth edges</summary>
    /// <param name="AX">The rectangle of the base surface (in its pixels) the widget blitted on</param>
    procedure AddSmoothLayer(ABase: TXcomSurface; AX, AY, AWidth, AHeight: Integer);
  end;

  /// <summary>
  ///   Where a widget leaves a veil of colors to be laid over its pixels once everything else is composed (issue
  ///   212: the atmosphere, the clouds and the lights of the cities over the globe). Unlike the blends, which
  ///   replace the color of a pixel of the game picture and go under the detail layers, a tint is mixed over the
  ///   frame at the resolution of the display, so it also covers the finer drawing of the widget. An optional
  ///   interface of the composer. The widget calls it right after it blitted on the base surface: the pixels of the
  ///   base surface that still are the ones it left when the frame is composed take the tint, the ones something
  ///   drawn later covered do not. The layers are of one frame
  /// </summary>
  // stile-ok: S05 contract unit: the small interfaces of the composition in true color live together
  IXcomTintLayers = interface
    ['{7F3B1C90-5A2E-4D67-8B14-183000000007}']
    /// <summary>
    ///   How many pixels of tint a pixel of the game picture takes on each side: the whole scale of the display
    ///   (2 or more) or 1 (a pixel of the picture takes one pixel of tint, whatever the size of the display)
    /// </summary>
    function TintScale: Integer;
    /// <summary>Leaves the veil of a rectangle of the base surface</summary>
    /// <param name="AX">The rectangle of the base surface (in its pixels) the widget blitted on</param>
    /// <param name="ATints">
    ///   AWidth x TintScale by AHeight x TintScale pixels, rows from the top: the color ($00RRGGBB) and, in the top
    ///   byte, the opacity (0 nothing, 255 the color). Not copied: it must live, and not change, until the frame
    ///   is flipped
    /// </param>
    /// <param name="AVersion">
    ///   Changes whenever ATints does: a frame whose tint has the same version as the one before does not look at
    ///   its pixels
    /// </param>
    /// <param name="AUnderInk">
    ///   The ink of the texts goes over the veil: for a veil that replaces the picture of the widget (the HD sprites
    ///   of issue 217), so that a text written over the widget keeps the edges of its characters
    /// </param>
    procedure AddTintLayer(ABase: TXcomSurface; AX, AY, AWidth, AHeight: Integer; const ATints: TXcomTrueColorPixels;
      AVersion: Integer; AUnderInk: Boolean = False);
  end;

  /// <summary>
  ///   The strategy the screen flips with when it is given one: it makes the final frame of colors from the base
  ///   surface and the palette (applied here, at the composition) and shows it. Without one the screen scales the
  ///   indexes and gives them to the device with the palette, as OpenXcom does
  /// </summary>
  IXcomFrameComposer = interface
    ['{7F3B1C90-5A2E-4D67-8B14-183000000003}']
    /// <summary>Screen::resetDisplay: the sizes of the game picture and of the display, and the bands around the picture</summary>
    procedure SetGeometry(ABaseWidth, ABaseHeight, ADisplayWidth, ADisplayHeight: Integer;
      const ABands: TXcomBlackBands);
    /// <summary>Composes and shows the frame; false when it could not (the screen goes on as without a composer)</summary>
    function Present(ABase: TXcomSurface; const APalette: TXcomColors): Boolean;
    /// <summary>Where the widgets leave their finer drawings</summary>
    function DetailLayers: IXcomDetailLayers;
  end;

  /// <summary>
  ///   An optional interface of the composer: the last frame of colors it made (the size of the display), for the
  ///   screenshot key
  /// </summary>
  IXcomLastFrame = interface
    ['{7F3B1C90-5A2E-4D67-8B14-183000000005}']
    /// <summary>The frame and its size</summary>
    function LastFrame(out AWidth, AHeight: Integer): TXcomTrueColorPixels;
  end;

  /// <summary>
  ///   Gives the screen its composer each time the display is reset (the options can turn the composition in true
  ///   color on and off while the game runs); nil: the 8 bit path
  /// </summary>
  TXcomFrameComposerSource = reference to function: IXcomFrameComposer;

implementation

end.
