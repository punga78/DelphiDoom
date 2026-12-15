{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - where a unit is                                   }
{                                                                              }
{  Port of war1 (acoto87/war1), the wu_getUnit*Position/Tile/Size/Center and   }
{  wu_setUnit*Position functions of war_units.c, (c) 2019 Alejandro Coto       }
{  Gutierrez, zlib License (see Games\War\LICENSE-war1.txt). This is an altered }
{  version, not the original.                                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Model.UnitGeometry;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.War.Level.Types, DelphiDoom.War.Map.Types, DelphiDoom.War.Model.Types, DelphiDoom.War.Model.Math;

type
  /// <summary>
  ///   The geometry of a unit: the position is the top left corner in pixels, the center is half the size of its
  ///   sprite (the size in tiles by 16) away. Static functions on the entity: the loops of the states use them
  /// </summary>
  TWarUnitGeometry = class
  public
    /// <summary>wu_getUnitSpriteSize: the size in pixels (the original does not read the frame of the sprite here)</summary>
    class function SpriteSize(AEntity: PWarEntity): TWarVec2; static;
    /// <summary>wu_getUnitTile: the tile of the top left corner</summary>
    class function Tile(AEntity: PWarEntity): TWarVec2; static;
    /// <summary>wu_getUnitCenterPosition</summary>
    class function CenterPosition(AEntity: PWarEntity): TWarVec2; static;
    /// <summary>wu_getUnitCenterTile</summary>
    class function CenterTile(AEntity: PWarEntity): TWarVec2; static;
    /// <summary>wu_setUnitCenterPosition</summary>
    class procedure SetCenterPosition(AEntity: PWarEntity; const APosition: TWarVec2); static;
    /// <summary>
    ///   The new center of a moving unit with each coordinate whose tile is outside the map put back to the one of
    ///   APrevious (whose tile is inside); APosition if its tile is inside. Not in the original (issue #253): there the
    ///   avoidance can push a moving unit past the edge and the next look at its tile (wpath_flowFieldSample) is an
    ///   assert, or a read of another tile without the asserts. Only the positions that the original cannot go on from
    ///   change: a game that went on before goes on the same
    /// </summary>
    class function KeepCenterTileInMap(const APrevious, APosition: TWarVec2): TWarVec2; static;
    /// <summary>wu_getUnitActionScale: 1 - speed * 0.1</summary>
    class function ActionScale(AEntity: PWarEntity): Single; static;
    /// <summary>wu_entityTileDistance: tiles from the center tile of the unit to a tile</summary>
    class function TileDistance(AEntity: PWarEntity; const ATargetTile: TWarVec2): Integer; static;
    /// <summary>wu_tileInRange</summary>
    class function TileInRange(AEntity: PWarEntity; const ATargetTile: TWarVec2; ARange: Integer): Boolean; static;
  end;

implementation

const
  // 0.1f of the original: the float, not the double 0.1
  SINGLE_TENTH: Single = 0.1;

{ TWarUnitGeometry }

class function TWarUnitGeometry.SpriteSize(AEntity: PWarEntity): TWarVec2;
begin
  Result.X := AEntity^.UnitData.SizeX * WAR_MEGA_TILE_SIZE;
  Result.Y := AEntity^.UnitData.SizeY * WAR_MEGA_TILE_SIZE;
end;

class function TWarUnitGeometry.Tile(AEntity: PWarEntity): TWarVec2;
begin
  Result := TWarModelMath.MapToTile(AEntity^.Position);
end;

class function TWarUnitGeometry.CenterPosition(AEntity: PWarEntity): TWarVec2;
begin
  Result := TWarModelMath.Add(AEntity^.Position, TWarModelMath.Half(SpriteSize(AEntity)));
end;

class function TWarUnitGeometry.CenterTile(AEntity: PWarEntity): TWarVec2;
begin
  Result := TWarModelMath.MapToTile(CenterPosition(AEntity));
end;

class procedure TWarUnitGeometry.SetCenterPosition(AEntity: PWarEntity; const APosition: TWarVec2);
begin
  AEntity^.Position := TWarModelMath.Sub(APosition, TWarModelMath.Half(SpriteSize(AEntity)));
end;

class function TWarUnitGeometry.KeepCenterTileInMap(const APrevious, APosition: TWarVec2): TWarVec2;
var
  LTile: TWarVec2;
begin
  Result := APosition;
  LTile := TWarModelMath.MapToTile(APosition);
  if (LTile.X < 0) or (LTile.X >= WAR_MAP_TILES_WIDTH) then
    Result.X := APrevious.X;
  if (LTile.Y < 0) or (LTile.Y >= WAR_MAP_TILES_HEIGHT) then
    Result.Y := APrevious.Y;
end;

class function TWarUnitGeometry.ActionScale(AEntity: PWarEntity): Single;
var
  LStep: Single;
begin
  LStep := AEntity^.UnitData.Speed * SINGLE_TENTH;
  Result := 1 - LStep;
end;

class function TWarUnitGeometry.TileDistance(AEntity: PWarEntity; const ATargetTile: TWarVec2): Integer;
begin
  Result := Trunc(TWarModelMath.DistanceInTiles(CenterTile(AEntity), ATargetTile));
end;

class function TWarUnitGeometry.TileInRange(AEntity: PWarEntity; const ATargetTile: TWarVec2;
  ARange: Integer): Boolean;
begin
  Result := TileDistance(AEntity, ATargetTile) <= ARange;
end;

end.
