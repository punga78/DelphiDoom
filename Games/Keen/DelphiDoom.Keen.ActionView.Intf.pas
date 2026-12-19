{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.ActionView.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>What the actors need of the view: the tics of the frame, the time, the origin and the sprites (RF_PlaceSprite, RF_RemoveSprite)</summary>
  IKeenActionView = interface
    /// <summary>Returns the number of tics elapsed in the current frame.</summary>
    ['{93C0A1D5-4E78-4B26-8D3F-6A15E2B9C047}']
    function GetTics: Integer;
    /// <summary>Returns the time counter value at the previous frame.</summary>
    function GetLastTimeCount: Integer;
    /// <summary>Returns the current time counter value.</summary>
    function GetTimeCount: Integer;
    /// <summary>Returns the global X origin of the view.</summary>
    function GetOriginXGlobal: Integer;
    /// <summary>Returns the global Y origin of the view.</summary>
    function GetOriginYGlobal: Integer;
    /// <summary>Returns the X origin of the view in tiles.</summary>
    function GetOriginXTile: Integer;
    /// <summary>Returns the Y origin of the view in tiles.</summary>
    function GetOriginYTile: Integer;
    /// <summary>Returns the maximum X origin in tiles.</summary>
    function GetOriginXTileMax: Integer;
    /// <summary>Returns the maximum Y origin in tiles.</summary>
    function GetOriginYTileMax: Integer;
    /// <summary>RF_PlaceSprite with spritedraw</summary>
    procedure PlaceSprite(var AUser: TKeenSpriteHandle; AGlobalX, AGlobalY, ASpriteChunk, APriority: Integer);
    /// <summary>Removes a sprite from the refresh list.</summary>
    procedure RemoveSprite(var AUser: TKeenSpriteHandle);
    /// <summary>Number of tics elapsed in the current frame.</summary>
    property Tics: Integer read GetTics;
    /// <summary>Time counter value at the previous frame.</summary>
    property LastTimeCount: Integer read GetLastTimeCount;
    /// <summary>Current time counter value.</summary>
    property TimeCount: Integer read GetTimeCount;
    /// <summary>Global X origin of the view.</summary>
    property OriginXGlobal: Integer read GetOriginXGlobal;
    /// <summary>Global Y origin of the view.</summary>
    property OriginYGlobal: Integer read GetOriginYGlobal;
    /// <summary>X origin of the view in tiles.</summary>
    property OriginXTile: Integer read GetOriginXTile;
    /// <summary>Y origin of the view in tiles.</summary>
    property OriginYTile: Integer read GetOriginYTile;
    /// <summary>Maximum X origin in tiles.</summary>
    property OriginXTileMax: Integer read GetOriginXTileMax;
    /// <summary>Maximum Y origin in tiles.</summary>
    property OriginYTileMax: Integer read GetOriginYTileMax;
  end;

implementation

end.
