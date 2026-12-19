{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.Map.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>One map of the game: its name, its size and its 3 planes of tiles (background, foreground, info)</summary>
  IKeenMap = interface
    /// <summary>Returns the map number.</summary>
    ['{91C5F7B2-3E08-4D6A-A4B1-F2D70E39C85A}']
    function GetNumber: Integer;
    /// <summary>Returns the map name.</summary>
    function GetName: string;
    /// <summary>Returns the map width in tiles.</summary>
    function GetWidth: Integer;
    /// <summary>Returns the map height in tiles.</summary>
    function GetHeight: Integer;
    /// <summary>Returns the map header.</summary>
    function GetHeader: TKeenMapHeader;
    /// <summary>The planes are Width * Height words, row after row</summary>
    function GetPlane(APlane: Integer): TArray<Word>;
    /// <summary>The word of a plane at the tile (X, Y)</summary>
    function GetTile(APlane, AX, AY: Integer): Word;
    /// <summary>Map number.</summary>
    property Number: Integer read GetNumber;
    /// <summary>Map name.</summary>
    property Name: string read GetName;
    /// <summary>Map width in tiles.</summary>
    property Width: Integer read GetWidth;
    /// <summary>Map height in tiles.</summary>
    property Height: Integer read GetHeight;
    /// <summary>Map header.</summary>
    property Header: TKeenMapHeader read GetHeader;
    /// <summary>Tile data of the given plane.</summary>
    property Planes[APlane: Integer]: TArray<Word> read GetPlane;
  end;

implementation

end.
