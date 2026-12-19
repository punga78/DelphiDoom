{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts of the user interface and of the    }
{  game around the levels                                                       }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.BufferedVideo.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.UserTypes, DelphiDoom.Keen.Intf, DelphiDoom.Keen.Video.Intf, DelphiDoom.Keen.WorkingMap.Intf;

type
  /// <summary>
  ///   The double buffered drawing of id_vw.c (VWB_*), the proportional font and the cursor. The coordinates are
  ///   pixels of the port; a drawing goes to the buffer page and shows at the next UpdateScreen
  /// </summary>
  IKeenBufferedVideo = interface
    /// <summary>Returns the underlying video.</summary>
    ['{5C91D3E7-2F04-4A86-B5D9-71E08C3A6F24}']
    function GetVideo: IKeenVideo;
    /// <summary>Returns the X coordinate of the text cursor.</summary>
    function GetPx: Integer;
    /// <summary>Sets the X coordinate of the text cursor.</summary>
    procedure SetPx(AValue: Integer);
    /// <summary>Returns the Y coordinate of the text cursor.</summary>
    function GetPy: Integer;
    /// <summary>Sets the Y coordinate of the text cursor.</summary>
    procedure SetPy(AValue: Integer);
    /// <summary>Returns the current font color.</summary>
    function GetFontColor: Integer;
    /// <summary>Sets the current font color.</summary>
    procedure SetFontColor(AValue: Integer);
    /// <summary>VW_MeasurePropString</summary>
    procedure MeasureString(const AText: AnsiString; out AWidth, AHeight: Integer);
    /// <summary>VWB_DrawPropString: the string at Px, Py, XORed in the planes of the font color</summary>
    procedure DrawString(const AText: AnsiString);
    /// <summary>Fills a rectangle with the given color.</summary>
    procedure Bar(AX, AY, AWidth, AHeight, AColor: Integer);
    /// <summary>Draws a single pixel with the given color.</summary>
    procedure Plot(AX, AY, AColor: Integer);
    /// <summary>Draws a horizontal line between the two X coordinates.</summary>
    procedure Hlin(AX1, AX2, AY, AColor: Integer);
    /// <summary>Draws a vertical line between the two Y coordinates.</summary>
    procedure Vlin(AY1, AY2, AX, AColor: Integer);
    /// <summary>Draws an 8x8 tile.</summary>
    procedure DrawTile8(AX, AY, ATile: Integer);
    /// <summary>Draws a masked 8x8 tile.</summary>
    procedure DrawTile8Masked(AX, AY, ATile: Integer);
    /// <summary>Draws the picture stored in the given chunk.</summary>
    procedure DrawPic(AX, AY, AChunk: Integer);
    /// <summary>Draws the masked picture stored in the given chunk.</summary>
    procedure DrawMaskedPic(AX, AY, AChunk: Integer);
    /// <summary>Draws the sprite stored in the given chunk.</summary>
    procedure DrawSprite(AX, AY, AChunk: Integer);
    /// <summary>VW_InitDoubleBuffer: the display starts at the page that is shown, without pel panning</summary>
    procedure InitDoubleBuffer;
    /// <summary>VW_FixRefreshBuffer: the page that is shown is copied to the buffer page</summary>
    procedure FixRefreshBuffer;
    /// <summary>VW_UpdateScreen: the cursor, the changed tiles to the display, the start of the display</summary>
    procedure UpdateScreen;
    /// <summary>VW_SetCursor: the sprite of the cursor</summary>
    procedure SetCursor(ASpriteChunk: Integer);
    /// <summary>Shows the cursor.</summary>
    procedure ShowCursor;
    /// <summary>Hides the cursor.</summary>
    procedure HideCursor;
    /// <summary>Moves the cursor to the given position.</summary>
    procedure MoveCursor(AX, AY: Integer);
    /// <summary>Marks a rectangle as needing update; returns whether it was marked.</summary>
    function MarkUpdateBlock(AX1, AY1, AX2, AY2: Integer): Boolean;
    /// <summary>VW_WaitVBL: waits ACount tics of the clock (a vertical blank of the EGA is a tic)</summary>
    procedure WaitVBL(ACount: Integer);
    /// <summary>What is called at the end of each UpdateScreen (the program shows the picture); nil for nothing</summary>
    procedure SetUpdateHook(const AHook: TProc);
    /// <summary>Underlying video.</summary>
    property Video: IKeenVideo read GetVideo;
    /// <summary>px and py: where the next string is drawn; a string moves Px on</summary>
    property Px: Integer read GetPx write SetPx;
    /// <summary>Y coordinate of the text cursor.</summary>
    property Py: Integer read GetPy write SetPy;
    /// <summary>Current font color.</summary>
    property FontColor: Integer read GetFontColor write SetFontColor;
  end;

implementation

end.
