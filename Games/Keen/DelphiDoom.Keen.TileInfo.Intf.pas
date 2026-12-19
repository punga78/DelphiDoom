{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.TileInfo.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>The table that says what every tile is (the bytes of MAPHEAD after the first 502)</summary>
  IKeenTileInfo = interface
    ['{07A3E9D4-5C61-4B28-8F10-D6B24C9E7A53}']
    /// <summary>The table as it is in the file</summary>
    function GetBytes: TBytes;
    /// <summary>How many tics a background tile stays before the next of its animation</summary>
    function Speed(ATile: Integer): Byte;
    /// <summary>How far the next tile of the animation of a background tile is (signed char); 0 = no animation</summary>
    function Animation(ATile: Integer): ShortInt;
    /// <summary>Returns the north wall property of the tile.</summary>
    function NorthWall(ATile: Integer): Byte;
    /// <summary>Returns the east wall property of the tile.</summary>
    function EastWall(ATile: Integer): Byte;
    /// <summary>Returns the south wall property of the tile.</summary>
    function SouthWall(ATile: Integer): Byte;
    /// <summary>Returns the west wall property of the tile.</summary>
    function WestWall(ATile: Integer): Byte;
    /// <summary>The same as Animation for a masked (foreground) tile</summary>
    function MaskedAnimation(ATile: Integer): ShortInt;
    /// <summary>Returns the inside property of the tile.</summary>
    function InTile(ATile: Integer): Byte;
    /// <summary>Returns the masked tile speed property of the tile.</summary>
    function MaskedSpeed(ATile: Integer): Byte;
    /// <summary>Raw tile info bytes.</summary>
    property Bytes: TBytes read GetBytes;
  end;

implementation

end.
