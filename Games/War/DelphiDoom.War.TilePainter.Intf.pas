{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - contracts of the game map                         }
{                                                                              }
{  Port of war1 (acoto87/war1), (c) 2019 Alejandro Coto Gutierrez, zlib        }
{  License (see Games\War\LICENSE-war1.txt). This is an altered version.       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.TilePainter.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.Level.Types, DelphiDoom.War.Map.Types;

type
  /// <summary>Where the game map writes the tile of the map that a change makes different (wmap_setMapTileIndex)</summary>
  IWarTilePainter = interface
    ['{A3D90E57-6B14-4C2F-8E71-F5B2C08D4A36}']
    /// <summary>Sets the tile of the visual map in the cell (X, Y) and updates its pixel of the minimap</summary>
    procedure SetTileIndex(AX, AY, ATile: Integer);
    /// <summary>wmap_getMapTileIndex</summary>
    function GetTileIndex(AX, AY: Integer): Integer;
    /// <summary>The 64 x 64 tiles of the visual map, row by row (a copy)</summary>
    function GetVisual: TArray<Word>;
  end;

implementation

end.
