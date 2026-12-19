{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.MapSource.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes,
  DelphiDoom.Keen.Map.Intf, DelphiDoom.Keen.TileInfo.Intf;

type
  /// <summary>The maps of KDREAMS.MAP</summary>
  IKeenMapSource = interface
    /// <summary>Returns the RLEW compression tag of the map file.</summary>
    ['{D2B8460E-F917-4A3C-95E7-1C0B6A8D3F29}']
    function GetRlewTag: Word;
    /// <summary>Returns the tile information.</summary>
    function GetTileInfo: IKeenTileInfo;
    /// <summary>True if the slot has a map (an offset above 0)</summary>
    function HasMap(AIndex: Integer): Boolean;
    /// <summary>The numbers of the maps that are there, in order</summary>
    function MapNumbers: TArray<Integer>;
    /// <summary>Reads the header and the planes of a map (CA_CacheMap)</summary>
    function LoadMap(AIndex: Integer): IKeenMap;
    /// <summary>RLEW compression tag of the map file.</summary>
    property RlewTag: Word read GetRlewTag;
    /// <summary>Tile information.</summary>
    property TileInfo: IKeenTileInfo read GetTileInfo;
  end;

implementation

end.
