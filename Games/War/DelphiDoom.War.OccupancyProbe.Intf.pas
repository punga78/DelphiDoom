{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - what building and training ask of the game         }
{                                                                              }
{  Port of war1 (acoto87/war1), (c) 2019 Alejandro Coto Gutierrez, zlib        }
{  License (see Games\War\LICENSE-war1.txt). This is an altered version.       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.OccupancyProbe.Intf;

{$I DelphiDoom.War.inc}

interface

type
  /// <summary>
  ///   What the model asks of the grid of the tiles besides marking and freeing them (IWarOccupancy): whether a tile is
  ///   free and the nearest free one (wpath_isEmpty and wpath_findEmptyTile). A grid that can answer implements it
  ///   together with IWarOccupancy; without it every tile is free and a unit appears where it was
  /// </summary>
  IWarOccupancyProbe = interface
    ['{5E92B7D4-0C3A-4F18-A6D9-17E4C8B3F052}']
    /// <summary>wpath_isEmpty</summary>
    function IsEmpty(ATileX, ATileY: Integer): Boolean;
    /// <summary>
    ///   wpath_findEmptyTile: the first empty tile in a breadth first search that starts at the tile (the tile itself if
    ///   it is empty, or if the whole map is full)
    /// </summary>
    procedure FindEmptyTile(ATileX, ATileY: Integer; out AFoundX, AFoundY: Integer);
  end;

implementation

end.
