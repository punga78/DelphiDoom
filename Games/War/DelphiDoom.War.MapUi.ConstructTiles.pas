{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the tile of a road, wall or ruin piece by tileset }
{                                                                              }
{  The forest and the swamp use the tables of the remake (roadsData[],         }
{  wallsData[], ruinsData[] of war1, DelphiDoom.War.Autotile.Data). The tile   }
{  numbers of the dungeon are read from war1tool.cpp of War1gus (GPL v2,       }
{  TilesetUnitDirections[] and TilesetRuinParts[]): only the numbers, no code. }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.MapUi.ConstructTiles;

{$I DelphiDoom.War.inc}

interface

const
  /// <summary>
  ///   The road of the dungeon (War1gus dungeon-road): one tile for the 15 pieces, stones on the floor of the cave.
  ///   War1gus extracts it from DATA.WAR but draws a contributed image instead (not in DATA.WAR, not used here)
  /// </summary>
  WAR_DUNGEON_ROAD_TILE = 81;
  /// <summary>The wall of the dungeon (War1gus dungeon-wall): one tile for the 15 pieces, whole and damaged</summary>
  WAR_DUNGEON_WALL_TILE = 66;
  /// <summary>
  ///   The destroyed wall of the dungeon: War1gus dungeon-wall-construction. In the forest the same entry is the tile 34,
  ///   which the remake draws for a destroyed forest wall
  /// </summary>
  WAR_DUNGEON_DESTROYED_WALL_TILE = 22;
  /// <summary>
  ///   The ruins of the dungeon (War1gus dungeon-ruins4x4..1x1): one tile for every piece, the floor of the cave
  ///   (unseen on the floor, it covers the edge of the cave where a piece lies on it)
  /// </summary>
  WAR_DUNGEON_RUIN_TILE = 83;

type
  /// <summary>
  ///   The tile renderRoad, renderWall and renderRuin draw for a piece. The remake has an assert for every tileset but
  ///   the forest and the swamp; the port gives the dungeon the tiles of War1gus (issue 289), one for every piece, with
  ///   no joins (as War1gus). Static functions with no state: the renderer calls one for each piece it draws
  /// </summary>
  TWarConstructTiles = class sealed
  public
    /// <summary>The tile of a road piece (0..14) on the tileset (WAR_TILESET_*)</summary>
    class function RoadTile(ATilesetType: Integer; APieceType: Integer): Integer; static;
    /// <summary>
    ///   The tile of a wall piece (0..14) with this percent of its hit points: destroyed at 0 or less, damaged under 50,
    ///   whole otherwise
    /// </summary>
    class function WallTile(ATilesetType: Integer; APieceType: Integer; APercent: Integer): Integer; static;
    /// <summary>The tile of a ruin piece (1..15; the piece 0 has no tile and is never drawn)</summary>
    class function RuinTile(ATilesetType: Integer; APieceType: Integer): Integer; static;
  end;

implementation

uses
  DelphiDoom.War.Map.Types, DelphiDoom.War.Autotile.Data;

{ TWarConstructTiles }

class function TWarConstructTiles.RoadTile(ATilesetType: Integer; APieceType: Integer): Integer;
begin
  case ATilesetType of
    WAR_TILESET_FOREST:
      Result := WAR_ROAD_DATA[APieceType].Forest;
    WAR_TILESET_DUNGEON:
      Result := WAR_DUNGEON_ROAD_TILE;
  else
    Result := WAR_ROAD_DATA[APieceType].Swamp;
  end;
end;

class function TWarConstructTiles.WallTile(ATilesetType: Integer; APieceType: Integer; APercent: Integer): Integer;
begin
  case ATilesetType of
    WAR_TILESET_FOREST:
      if APercent <= 0 then
        Result := WAR_WALL_DATA[APieceType].DestroyedForest
      else if APercent < 50 then
        Result := WAR_WALL_DATA[APieceType].DamagedForest
      else
        Result := WAR_WALL_DATA[APieceType].Forest;
    WAR_TILESET_DUNGEON:
      // War1gus has no damaged wall: a damaged piece keeps the whole tile
      if APercent <= 0 then
        Result := WAR_DUNGEON_DESTROYED_WALL_TILE
      else
        Result := WAR_DUNGEON_WALL_TILE;
  else
    if APercent <= 0 then
      Result := WAR_WALL_DATA[APieceType].DestroyedSwamp
    else if APercent < 50 then
      Result := WAR_WALL_DATA[APieceType].DamagedSwamp
    else
      Result := WAR_WALL_DATA[APieceType].Swamp;
  end;
end;

class function TWarConstructTiles.RuinTile(ATilesetType: Integer; APieceType: Integer): Integer;
begin
  case ATilesetType of
    WAR_TILESET_FOREST:
      Result := WAR_RUIN_DATA[APieceType].Forest;
    WAR_TILESET_DUNGEON:
      Result := WAR_DUNGEON_RUIN_TILE;
  else
    Result := WAR_RUIN_DATA[APieceType].Swamp;
  end;
end;

end.
