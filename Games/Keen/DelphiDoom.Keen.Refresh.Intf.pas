{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.Refresh.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes,
  DelphiDoom.Keen.WorkingMap.Intf;

type
  /// <summary>
  ///   The tile refresh manager (id_rf.c and id_rf_a.asm): the scrolling of the map on three screens that
  ///   float in the video memory, the tiles that change and the sprites. The map is drawn tile by tile on
  ///   the master screen; each refresh copies to the page being drawn only the tiles that changed (the
  ///   update array) and then draws the sprites over them in priority order
  /// </summary>
  IKeenRefresh = interface
    /// <summary>Returns the number of tics elapsed in the current frame.</summary>
    ['{3C8F9A60-1E75-4D2B-B409-A6D5E3170C82}']
    function GetTics: Integer;
    /// <summary>How many times Refresh ran: a counter for the speed of the game (at most 70 / MINTICS a second)</summary>
    function GetRefreshCount: Integer;
    /// <summary>Returns the global X origin of the view.</summary>
    function GetOriginXGlobal: Integer;
    /// <summary>Returns the global Y origin of the view.</summary>
    function GetOriginYGlobal: Integer;
    /// <summary>Returns the X origin of the view in tiles.</summary>
    function GetOriginXTile: Integer;
    /// <summary>Returns the Y origin of the view in tiles.</summary>
    function GetOriginYTile: Integer;
    /// <summary>Returns the X origin of the view on the screen.</summary>
    function GetOriginXScreen: Integer;
    /// <summary>Returns the Y origin of the view on the screen.</summary>
    function GetOriginYScreen: Integer;
    /// <summary>Returns the master offset of the view in video memory.</summary>
    function GetMasterOfs: Integer;
    /// <summary>Returns the maximum X origin.</summary>
    function GetOriginXMax: Integer;
    /// <summary>Returns the maximum Y origin.</summary>
    function GetOriginYMax: Integer;
    /// <summary>Returns the minimum X origin.</summary>
    function GetOriginXMin: Integer;
    /// <summary>Returns the minimum Y origin.</summary>
    function GetOriginYMin: Integer;
    /// <summary>Returns the map width in tiles.</summary>
    function GetMapWidth: Integer;
    /// <summary>Returns the map height in tiles.</summary>
    function GetMapHeight: Integer;
    /// <summary>Returns the time counter value at the previous frame.</summary>
    function GetLastTimeCount: Integer;
    /// <summary>RF_NewMap: the map that is played (RF_MarkTileGraphics and RF_NewPosition come next)</summary>
    procedure NewMap(const AMap: IKeenWorkingMap);
    /// <summary>RF_MarkTileGraphics: the animation chains of the tiles of the map (what the C leaves in the info plane)</summary>
    procedure MarkTileGraphics;
    /// <summary>Places the view at the given position.</summary>
    procedure NewPosition(AX, AY: Integer);
    /// <summary>Scrolls the view by the given amounts.</summary>
    procedure Scroll(AX, AY: Integer);
    /// <summary>RF_PlaceSprite: the sprite is at the global coordinates (1/16 of a pixel)</summary>
    procedure PlaceSprite(var AUser: TKeenSpriteHandle; AGlobalX, AGlobalY, ASpriteChunk: Integer;
      ADraw: TKeenDrawType; APriority: Integer);
    /// <summary>Removes a sprite from the refresh list.</summary>
    procedure RemoveSprite(var AUser: TKeenSpriteHandle);
    /// <summary>Refreshes the screen.</summary>
    procedure Refresh;
    /// <summary>Forces a full refresh of the screen.</summary>
    procedure ForceRefresh;
    /// <summary>The function that Refresh calls before it shows the page (RF_SetRefreshHook); nil for none</summary>
    procedure SetRefreshHook(const AHook: TProc);
    /// <summary>The update array of the page being drawn: for the tests (what changes, what a sprite covers)</summary>
    function UpdateSnapshot(APage: Integer): TBytes;
    /// <summary>The page that Refresh draws next (otherpage) and the one that is shown (screenpage)</summary>
    function GetOtherPage: Integer;
    /// <summary>Returns the index of the displayed screen page.</summary>
    function GetScreenPage: Integer;
    /// <summary>Number of tics elapsed in the current frame.</summary>
    property Tics: Integer read GetTics;
    /// <summary>Number of refreshes done.</summary>
    property RefreshCount: Integer read GetRefreshCount;
    /// <summary>Global X origin of the view.</summary>
    property OriginXGlobal: Integer read GetOriginXGlobal;
    /// <summary>Global Y origin of the view.</summary>
    property OriginYGlobal: Integer read GetOriginYGlobal;
    /// <summary>X origin of the view in tiles.</summary>
    property OriginXTile: Integer read GetOriginXTile;
    /// <summary>Y origin of the view in tiles.</summary>
    property OriginYTile: Integer read GetOriginYTile;
    /// <summary>X origin of the view on the screen.</summary>
    property OriginXScreen: Integer read GetOriginXScreen;
    /// <summary>Y origin of the view on the screen.</summary>
    property OriginYScreen: Integer read GetOriginYScreen;
    /// <summary>Master offset of the view in video memory.</summary>
    property MasterOfs: Integer read GetMasterOfs;
    /// <summary>Minimum X origin.</summary>
    property OriginXMin: Integer read GetOriginXMin;
    /// <summary>Maximum X origin.</summary>
    property OriginXMax: Integer read GetOriginXMax;
    /// <summary>Minimum Y origin.</summary>
    property OriginYMin: Integer read GetOriginYMin;
    /// <summary>Maximum Y origin.</summary>
    property OriginYMax: Integer read GetOriginYMax;
    /// <summary>Map width in tiles.</summary>
    property MapWidth: Integer read GetMapWidth;
    /// <summary>Map height in tiles.</summary>
    property MapHeight: Integer read GetMapHeight;
    /// <summary>Index of the page not displayed.</summary>
    property OtherPage: Integer read GetOtherPage;
    /// <summary>Index of the displayed screen page.</summary>
    property ScreenPage: Integer read GetScreenPage;
    /// <summary>lasttimecount: the value of TimeCount at the last refresh (for the gravity of a frame)</summary>
    property LastTimeCount: Integer read GetLastTimeCount;
  end;

implementation

end.
