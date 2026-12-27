{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - the tile of a road, wall or ruin     }
{  piece by tileset                                                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.MapUiConstructTiles;

{$I DelphiDoom.War.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>
  ///   TWarConstructTiles: the forest and the swamp give the tiles of the tables of the remake (the golden frames of
  ///   the C do not change), the dungeon the tiles of War1gus, one for every piece (issue 289)
  /// </summary>
  [TestFixture]
  [Category('war')]
  TTestWarMapUiConstructTiles = class(TObject)
  public
    [Test]
    procedure DovrebbeDareLeTegoleDelRemakePerForestaEPalude;
    [Test]
    procedure DovrebbeDareUnaSolaTegolaPerOgniPezzoDiStradaNelDungeon;
    [Test]
    procedure DovrebbeDareIlMuroIntegroAncheDanneggiatoNelDungeon;
    [Test]
    procedure DovrebbeDareIlMuroDistruttoAZeroPuntiNelDungeon;
    [Test]
    procedure DovrebbeDareIlPavimentoPerOgniPezzoDelleRovineNelDungeon;
    [Test]
    procedure DovrebbeNonDareMaiNelDungeonLeTegoleDellaPalude;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.War.Map.Types, DelphiDoom.War.Autotile.Data, DelphiDoom.War.MapUi.ConstructTiles;

const
  // the percents that pick the three tiles of a wall, with the edges (0 destroyed, 49 damaged, 50 whole)
  WALL_PERCENTS: array[0..6] of Integer = (-10, 0, 1, 49, 50, 99, 100);
  ROAD_PIECES = 15;
  FIRST_RUIN_PIECE = 1;
  LAST_RUIN_PIECE = 15;

{ TTestWarMapUiConstructTiles }

procedure TTestWarMapUiConstructTiles.DovrebbeDareLeTegoleDelRemakePerForestaEPalude;
var
  LPiece: Integer;
  LPercent: Integer;
  LForest: Integer;
  LSwamp: Integer;
begin
  for LPiece := 0 to ROAD_PIECES - 1 do
  begin
    Assert.AreEqual(WAR_ROAD_DATA[LPiece].Forest, TWarConstructTiles.RoadTile(WAR_TILESET_FOREST, LPiece));
    Assert.AreEqual(WAR_ROAD_DATA[LPiece].Swamp, TWarConstructTiles.RoadTile(WAR_TILESET_SWAMP, LPiece));
    for LPercent in WALL_PERCENTS do
    begin
      if LPercent <= 0 then
      begin
        LForest := WAR_WALL_DATA[LPiece].DestroyedForest;
        LSwamp := WAR_WALL_DATA[LPiece].DestroyedSwamp;
      end
      else if LPercent < 50 then
      begin
        LForest := WAR_WALL_DATA[LPiece].DamagedForest;
        LSwamp := WAR_WALL_DATA[LPiece].DamagedSwamp;
      end
      else
      begin
        LForest := WAR_WALL_DATA[LPiece].Forest;
        LSwamp := WAR_WALL_DATA[LPiece].Swamp;
      end;
      Assert.AreEqual(LForest, TWarConstructTiles.WallTile(WAR_TILESET_FOREST, LPiece, LPercent),
        Format('muro %d al %d%% nella foresta', [LPiece, LPercent]));
      Assert.AreEqual(LSwamp, TWarConstructTiles.WallTile(WAR_TILESET_SWAMP, LPiece, LPercent),
        Format('muro %d al %d%% nella palude', [LPiece, LPercent]));
    end;
  end;
  for LPiece := FIRST_RUIN_PIECE to LAST_RUIN_PIECE do
  begin
    Assert.AreEqual(WAR_RUIN_DATA[LPiece].Forest, TWarConstructTiles.RuinTile(WAR_TILESET_FOREST, LPiece));
    Assert.AreEqual(WAR_RUIN_DATA[LPiece].Swamp, TWarConstructTiles.RuinTile(WAR_TILESET_SWAMP, LPiece));
  end;
end;

procedure TTestWarMapUiConstructTiles.DovrebbeDareUnaSolaTegolaPerOgniPezzoDiStradaNelDungeon;
var
  LPiece: Integer;
begin
  // War1gus dungeon-road: the tile 81 in the 16 directions
  Assert.AreEqual(81, WAR_DUNGEON_ROAD_TILE);
  for LPiece := 0 to ROAD_PIECES - 1 do
    Assert.AreEqual(WAR_DUNGEON_ROAD_TILE, TWarConstructTiles.RoadTile(WAR_TILESET_DUNGEON, LPiece));
end;

procedure TTestWarMapUiConstructTiles.DovrebbeDareIlMuroIntegroAncheDanneggiatoNelDungeon;
var
  LPiece: Integer;
begin
  // War1gus dungeon-wall: the tile 66 in the 16 directions, and no damaged tile for any tileset
  Assert.AreEqual(66, WAR_DUNGEON_WALL_TILE);
  for LPiece := 0 to ROAD_PIECES - 1 do
  begin
    Assert.AreEqual(WAR_DUNGEON_WALL_TILE, TWarConstructTiles.WallTile(WAR_TILESET_DUNGEON, LPiece, 100));
    Assert.AreEqual(WAR_DUNGEON_WALL_TILE, TWarConstructTiles.WallTile(WAR_TILESET_DUNGEON, LPiece, 49));
    Assert.AreEqual(WAR_DUNGEON_WALL_TILE, TWarConstructTiles.WallTile(WAR_TILESET_DUNGEON, LPiece, 1));
  end;
end;

procedure TTestWarMapUiConstructTiles.DovrebbeDareIlMuroDistruttoAZeroPuntiNelDungeon;
var
  LPiece: Integer;
begin
  // War1gus dungeon-wall-construction: 22 (34 in the forest, a tile of the destroyed forest wall of the remake)
  Assert.AreEqual(22, WAR_DUNGEON_DESTROYED_WALL_TILE);
  Assert.AreEqual(34, WAR_WALL_DATA[1].DestroyedForest);
  for LPiece := 0 to ROAD_PIECES - 1 do
  begin
    Assert.AreEqual(WAR_DUNGEON_DESTROYED_WALL_TILE, TWarConstructTiles.WallTile(WAR_TILESET_DUNGEON, LPiece, 0));
    Assert.AreEqual(WAR_DUNGEON_DESTROYED_WALL_TILE, TWarConstructTiles.WallTile(WAR_TILESET_DUNGEON, LPiece, -1));
  end;
end;

procedure TTestWarMapUiConstructTiles.DovrebbeDareIlPavimentoPerOgniPezzoDelleRovineNelDungeon;
var
  LPiece: Integer;
begin
  // War1gus dungeon-ruins4x4..1x1: the tile 83 for every part
  Assert.AreEqual(83, WAR_DUNGEON_RUIN_TILE);
  for LPiece := FIRST_RUIN_PIECE to LAST_RUIN_PIECE do
    Assert.AreEqual(WAR_DUNGEON_RUIN_TILE, TWarConstructTiles.RuinTile(WAR_TILESET_DUNGEON, LPiece));
end;

procedure TTestWarMapUiConstructTiles.DovrebbeNonDareMaiNelDungeonLeTegoleDellaPalude;
var
  LPiece: Integer;
begin
  // before issue 289 the dungeon took the column of the swamp
  for LPiece := 0 to ROAD_PIECES - 1 do
  begin
    Assert.AreNotEqual(WAR_ROAD_DATA[LPiece].Swamp, TWarConstructTiles.RoadTile(WAR_TILESET_DUNGEON, LPiece));
    Assert.AreNotEqual(WAR_WALL_DATA[LPiece].Swamp, TWarConstructTiles.WallTile(WAR_TILESET_DUNGEON, LPiece, 100));
    Assert.AreNotEqual(WAR_WALL_DATA[LPiece].DestroyedSwamp,
      TWarConstructTiles.WallTile(WAR_TILESET_DUNGEON, LPiece, 0));
  end;
  for LPiece := FIRST_RUIN_PIECE to LAST_RUIN_PIECE do
    Assert.AreNotEqual(WAR_RUIN_DATA[LPiece].Swamp, TWarConstructTiles.RuinTile(WAR_TILESET_DUNGEON, LPiece));
end;

end.
