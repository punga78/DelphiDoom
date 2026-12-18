{******************************************************************************}
{                                                                              }
{  DelphiDoom: video library - the contracts of the full screen pages           }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Video.PageDrawer.Intf;

interface

uses
  DelphiDoom.Video.TileGrid;

type
  /// <summary>
  ///   What the drawing of a full screen page (V_PageDrawer of Doom and Strife) needs from the engine: the lump
  ///   of the page, the external textures, the screens of the renderer. The engine gives it (the globals
  ///   screens[] and screendimentions[]); a fake gives it in the tests
  /// </summary>
  IVideoPageHost = interface
    ['{7D41A2C8-5B9E-4F13-A6D0-92E8C3B71F54}']
    /// <summary>
    ///   Draws the external texture of the page, when the game uses them in the current video mode, and
    ///   tells whether it did
    /// </summary>
    function TryDrawExternalTexture(const AName: string): Boolean;
    /// <summary>Loads the patch of the page and gives its size; the pointer is for the other calls</summary>
    function CachePatch(const AName: string; out AWidth, AHeight: Integer): Pointer;
    /// <summary>Lets the cache of the lumps take the patch back</summary>
    procedure ReleasePatch(const APatch: Pointer);
    /// <summary>The width of the screen of the game</summary>
    function GetScreenWidth: Integer;
    /// <summary>The height of the screen of the game</summary>
    function GetScreenHeight: Integer;
    /// <summary>Puts a new temporary screen of AWidth x AHeight in place of the usual one</summary>
    procedure OpenTemporaryPage(const AWidth, AHeight: Integer);
    /// <summary>Draws the patch at 0,0 on the temporary screen</summary>
    procedure DrawPatchOnTemporary(const APatch: Pointer);
    /// <summary>Scales the temporary screen from the size of the patch to the given one</summary>
    procedure ScaleTemporaryPage(const AWidth, AHeight, ANewWidth, ANewHeight: Integer);
    /// <summary>Copies the whole temporary screen (the size it has now) to the screen of the game</summary>
    procedure CopyTemporaryPageToScreen;
    /// <summary>Frees the temporary screen and brings back the usual one</summary>
    procedure CloseTemporaryPage;
    /// <summary>Copies the 320x200 usual temporary screen to the screen of the game</summary>
    procedure CopyStandardPageToScreen;
    /// <summary>Stretches the page to the monitor</summary>
    procedure StretchToScreen;

    /// <summary>The width of the screen of the game.</summary>
    property ScreenWidth: Integer read GetScreenWidth;
    /// <summary>The height of the screen of the game.</summary>
    property ScreenHeight: Integer read GetScreenHeight;
  end;

  /// <summary>Draws a full screen page: the cold sequence of V_PageDrawer</summary>
  IVideoPageDrawer = interface
    ['{E3A90B64-1C7D-4D28-8F5B-60A4D7C21E93}']
    /// <summary>
    ///   Draws the page named APageName. AStretchAlways is true for the games that stretch every page
    ///   (Strife), false for the ones that skip the patches that are already wide (Doom)
    /// </summary>
    procedure Draw(const APageName: string; const AStretchAlways: Boolean);
  end;

  /// <summary>
  ///   What the filling of a page with a flat or a patch (V_TileScreen8) needs from the engine: the lumps, the
  ///   flats, the screens and the overlay drawer of the scripts
  /// </summary>
  IVideoTileHost = interface
    ['{2B6F8E15-A370-49D4-B1C9-5D83E0A7F462}']
    /// <summary>The number of the lump AName, or -1 when there is none</summary>
    function CheckLump(const AName: string): Integer;
    /// <summary>The size in bytes of the lump number ALump.</summary>
    function LumpLength(const ALump: Integer): Integer;
    /// <summary>
    ///   Reduces the flat named AName (ASize bytes in the lump) to 64x64 in ADest (4096 bytes); false when the
    ///   lump is not a flat
    /// </summary>
    function ShrinkFlat(const AName: string; const ASize: Integer; const ADest: PByte): Boolean;
    /// <summary>Repeats the 64x64 flat over the 320x200 screen number AScreen</summary>
    procedure FillScreenWithFlat(const AFlat: PByte; const AScreen: Integer);
    /// <summary>
    ///   Loads the lump and gives the size and the offsets of the patch it holds; false when the lump is not a
    ///   valid patch image
    /// </summary>
    function DescribePatch(const ALump, ASize: Integer; out AWidth, AHeight, ALeftOffset, ATopOffset: Integer): Boolean;
    /// <summary>Draws the patch AName at every position on a 320x200 page and copies it to the screen AScreen</summary>
    procedure FillScreenWithPatch(const AName: string; const APositions: TArray<TVideoTilePosition>;
      const AScreen: Integer);
  end;

  /// <summary>Fills a screen with a flat or with a patch: the cold sequence of V_TileScreen8</summary>
  IVideoTileScreen = interface
    ['{9C07D5A3-4E18-4B62-A2F9-18B3E6D40C75}']
    /// <summary>Fills the screen AScreen with the flat or the patch named ALumpName; false when there is no such lump</summary>
    function Fill(const ALumpName: string; const AScreen: Integer): Boolean;
  end;

implementation

end.
