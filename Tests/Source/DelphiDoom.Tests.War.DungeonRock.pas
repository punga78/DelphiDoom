{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - the rock of the dungeon maps         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.DungeonRock;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.War.Intf, DelphiDoom.War.Archive.Intf,
  DelphiDoom.War.Level.Intf, DelphiDoom.War.LevelLoader.Intf, DelphiDoom.War.Ui.Game;

type
  /// <summary>
  ///   The cells 128 of the passable map of a dungeon are the rock of the cave, not trees (issue 253). The oracle is
  ///   the visual map of the levels of DATA.WAR, drawn by the original: on the forest and the swamp the tiles that the
  ///   rules of the trees give are (almost all) the ones of the level, on the dungeon none is. Needs DATA.WAR: ignored
  ///   when it is missing
  /// </summary>
  [TestFixture]
  [Category('war')]
  TTestWarDungeonRock = class(TObject)
  strict private
    FArchive: IWarArchive;
    FCatalog: IWarCatalog;
    FLoader: IWarLevelLoader;
    FGame: TWarUiGame;
    procedure OpenData;
    procedure RunScript(const ALines: array of string);
    /// <summary>
    ///   How many trees the rules of the trees make on the level, and how many have the tile of its visual map
    /// </summary>
    procedure CountTreeTiles(const ALevel: IWarLevel; out ATrees, ASame: Integer);
    function WoodCells(const ALevel: IWarLevel): Integer;
    function ForestCount(AIndex: Integer; ARockAsForests: Boolean): Integer;
  public
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareAgliAlberiLeTegoleDelLivelloNeiBoschiENellePaludi;
    [Test]
    procedure DovrebbeNonDareMaiLaTegolaDelLivelloAllaRocciaDelDungeon;
    [Test]
    procedure DovrebbeFareBoschiDellaRocciaComeIlCConIlCostruttorePredefinito;
    [Test]
    procedure DovrebbeNonFareBoschiDellaRocciaConLaRegolaDelPort;
    [Test]
    procedure DovrebbeLasciareLaRocciaComeNelLivelloNellaScena;
    [Test]
    procedure DovrebbeGiocareLeMappeDungeonSenzaErrori;
  end;

implementation

uses
  System.Classes, DelphiDoom.War.Types, DelphiDoom.War.Factory, DelphiDoom.War.Level.Factory,
  DelphiDoom.War.Level.Types, DelphiDoom.War.Autotile.Types, DelphiDoom.War.Autotile.Data, DelphiDoom.War.Map.Types,
  DelphiDoom.War.Map.PathGrid, DelphiDoom.War.Map.Forests, DelphiDoom.War.Map.Game, DelphiDoom.War.Map.Factory,
  DelphiDoom.War.Map.Builder, DelphiDoom.War.MapUi.Scene, DelphiDoom.War.Campaign.PortMissions,
  DelphiDoom.Tests.War.RealData, DelphiDoom.Tests.War.UiRig;

const
  // the campaign missions on the dungeon tileset (human and orc 4 and 8) and the dungeon maps of the custom games
  DUNGEON_LEVELS: array[0..17] of Integer = (123, 124, 131, 132, 161, 162, 163, 164, 165, 166, 167, 182, 183, 184,
    185, 186, 187, 188);
  // the orc mission 4
  ORC_DUNGEON_LEVEL = 124;
  WOOD_CELL = 128;

{ TTestWarDungeonRock }

procedure TTestWarDungeonRock.OpenData;
begin
  FCatalog := TWarFactory.CreateCatalog;
  FArchive := TWarFactory.OpenFile(TWarRealData.RequireDataWar, FCatalog);
  FLoader := TWarLevelFactory.CreateLevelLoader(FArchive, FCatalog);
end;

procedure TTestWarDungeonRock.TearDown;
begin
  FreeAndNil(FGame);
  FLoader := nil;
  FArchive := nil;
  FCatalog := nil;
end;

procedure TTestWarDungeonRock.RunScript(const ALines: array of string);
var
  LLines: TArray<string>;
  LIndex: Integer;
begin
  SetLength(LLines, Length(ALines));
  for LIndex := 0 to High(ALines) do
    LLines[LIndex] := ALines[LIndex];
  TWarUiRig.RunScript(FGame, LLines, nil).Free;
end;

procedure TTestWarDungeonRock.CountTreeTiles(const ALevel: IWarLevel; out ATrees, ASame: Integer);
var
  LGrid: TWarPathGrid;
  LForests: TWarMapForests;
  LNextId: Word;
  LForestIndex: Integer;
  LTree: TWarTree;
  LTile: Integer;
begin
  LGrid := TWarPathGrid.Create(ALevel.Passable);
  LForests := TWarMapForests.Create(LGrid, nil, nil, ALevel.Info.TilesetType);
  try
    LNextId := 0;
    LForests.CreateFromPassable(ALevel.Passable,
      function: Word
      begin
        Inc(LNextId);
        Result := LNextId;
      end);
    ATrees := 0;
    ASame := 0;
    for LForestIndex := 0 to LForests.Count - 1 do
      for LTree in LForests[LForestIndex].Trees do
      begin
        // the column renderForest writes: the forest one on the forest, the swamp one elsewhere
        if ALevel.Info.TilesetType = WAR_TILESET_FOREST then
          LTile := WAR_TREE_DATA[LTree.TileType].Forest
        else
          LTile := WAR_TREE_DATA[LTree.TileType].Swamp;
        Inc(ATrees);
        if LTile = ALevel.VisualAt(LTree.TileX, LTree.TileY) then
          Inc(ASame);
      end;
  finally
    LForests.Free;
    LGrid.Free;
  end;
end;

function TTestWarDungeonRock.WoodCells(const ALevel: IWarLevel): Integer;
var
  LCell: Word;
begin
  Result := 0;
  for LCell in ALevel.Passable do
    if LCell = WOOD_CELL then
      Inc(Result);
end;

function TTestWarDungeonRock.ForestCount(AIndex: Integer; ARockAsForests: Boolean): Integer;
var
  LLevel: IWarLevel;
  LBuilder: TWarMapBuilder;
  LMap: TWarGameMap;
  LX: Integer;
  LY: Integer;
begin
  LLevel := FLoader.Load(AIndex);
  LBuilder := TWarMapFactory.CreateBuilder;
  try
    LBuilder.DungeonRockAsForests := ARockAsForests;
    LMap := LBuilder.Build(LLevel, TWarFactory.CreateGraphics(FArchive, FCatalog).GetTileset(
      LLevel.Info.TilesetIndex).Pixels);
    try
      // the cells of wood or rock are never free, forest or not
      for LY := 0 to WAR_MAP_TILES_HEIGHT - 1 do
        for LX := 0 to WAR_MAP_TILES_WIDTH - 1 do
          if LLevel.PassableAt(LX, LY) = WOOD_CELL then
            Assert.IsFalse(LMap.Grid.IsEmpty(LX, LY), Format('cella %d,%d libera nel livello %d', [LX, LY, AIndex]));
      Result := LMap.Forests.Count;
    finally
      LMap.Free;
    end;
  finally
    LBuilder.Free;
  end;
end;

procedure TTestWarDungeonRock.DovrebbeDareAgliAlberiLeTegoleDelLivelloNeiBoschiENellePaludi;
var
  LPosition: Integer;
  LLevel: IWarLevel;
  LTrees: Integer;
  LSame: Integer;
  LChecked: Integer;
begin
  OpenData;
  LChecked := 0;
  for LPosition := 0 to FLoader.LevelCount - 1 do
  begin
    LLevel := FLoader.Load(FLoader.GetLevelIndex(LPosition));
    if LLevel.Info.TilesetType = WAR_TILESET_DUNGEON then
      Continue;
    CountTreeTiles(LLevel, LTrees, LSame);
    // the rules of the trees give the tile of the level to 93% to 100% of the trees (the rest are corners and the edges
    // of the map): the way of looking is right
    Assert.IsTrue(LTrees > 400, Format('livello %d: %d alberi', [LLevel.Info.Index, LTrees]));
    Assert.IsTrue(LSame * 100 >= LTrees * 90, Format('livello %d: %d su %d', [LLevel.Info.Index, LSame, LTrees]));
    Inc(LChecked);
  end;
  Assert.AreEqual(48, LChecked);
end;

procedure TTestWarDungeonRock.DovrebbeNonDareMaiLaTegolaDelLivelloAllaRocciaDelDungeon;
var
  LIndex: Integer;
  LLevel: IWarLevel;
  LTrees: Integer;
  LSame: Integer;
begin
  OpenData;
  for LIndex in DUNGEON_LEVELS do
  begin
    LLevel := FLoader.Load(LIndex);
    Assert.AreEqual<Integer>(WAR_TILESET_DUNGEON, LLevel.Info.TilesetType);
    CountTreeTiles(LLevel, LTrees, LSame);
    // more than a thousand cells of rock, and not one shows the tile the forest would write on it
    Assert.IsTrue(WoodCells(LLevel) > 1000, Format('livello %d', [LIndex]));
    Assert.IsTrue(LTrees > 1000, Format('livello %d', [LIndex]));
    Assert.AreEqual(0, LSame, Format('livello %d', [LIndex]));
  end;
end;

procedure TTestWarDungeonRock.DovrebbeFareBoschiDellaRocciaComeIlCConIlCostruttorePredefinito;
begin
  OpenData;
  // the forests of the rock and the one where the game plants trees (the golden file of the C has them)
  Assert.AreEqual(22, ForestCount(ORC_DUNGEON_LEVEL, True));
end;

procedure TTestWarDungeonRock.DovrebbeNonFareBoschiDellaRocciaConLaRegolaDelPort;
begin
  OpenData;
  // only the forest where the game plants trees; the rock stays fixed in the grid
  Assert.AreEqual(1, ForestCount(ORC_DUNGEON_LEVEL, False));
  // the forest and the swamp do not change
  Assert.AreEqual(ForestCount(117, True), ForestCount(117, False));
  Assert.AreEqual(ForestCount(118, True), ForestCount(118, False));
end;

procedure TTestWarDungeonRock.DovrebbeLasciareLaRocciaComeNelLivelloNellaScena;
var
  LLevel: IWarLevel;
  LScene: TWarMapScene;
  LX: Integer;
  LY: Integer;
  LRock: Integer;
  LChanged: Integer;
begin
  OpenData;
  LLevel := FLoader.Load(ORC_DUNGEON_LEVEL);
  FGame := TWarUiRig.CreateRealMapGame(TWarPortMissions.Create);
  // renderForest writes the tiles of the trees from the second frame drawn
  RunScript(['campaign orc 4', 'move 190 100', 'run 30 1']);
  LScene := FGame.Manager.Scene as TWarMapScene;
  LRock := 0;
  LChanged := 0;
  for LY := 0 to WAR_MAP_TILES_HEIGHT - 1 do
    for LX := 0 to WAR_MAP_TILES_WIDTH - 1 do
      if LLevel.PassableAt(LX, LY) = WOOD_CELL then
      begin
        Inc(LRock);
        if LScene.Map.Painter.GetTileIndex(LX, LY) <> LLevel.VisualAt(LX, LY) then
          Inc(LChanged);
      end;
  Assert.IsTrue(LRock > 1000);
  Assert.AreEqual(0, LChanged);
end;

procedure TTestWarDungeonRock.DovrebbeGiocareLeMappeDungeonSenzaErrori;
const
  CAMPAIGNS: array[0..3] of string = ('campaign human 4', 'campaign orc 4', 'campaign human 8', 'campaign orc 8');
var
  LLine: string;
  LIndex: Integer;
begin
  TWarRealData.RequireDataWar;
  // ten seconds of each map with the scene of the program: no exception (the C stops on an assert in all of them)
  for LLine in CAMPAIGNS do
  begin
    FreeAndNil(FGame);
    FGame := TWarUiRig.CreateRealMapGame(TWarPortMissions.Create);
    RunScript([LLine, 'move 190 100', 'run 600 600']);
    Assert.IsTrue(FGame.Manager.Scene is TWarMapScene, LLine);
  end;
  for LIndex := 4 to High(DUNGEON_LEVELS) do
  begin
    FreeAndNil(FGame);
    FGame := TWarUiRig.CreateRealMapGame;
    RunScript([Format('custom %d', [DUNGEON_LEVELS[LIndex]]), 'move 190 100', 'run 600 600']);
    Assert.IsTrue(FGame.Manager.Scene is TWarMapScene, Format('custom %d', [DUNGEON_LEVELS[LIndex]]));
  end;
end;

end.
