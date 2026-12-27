{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - roads, walls and ruins on dungeons   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.DungeonConstructs;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.War.Level.Types, DelphiDoom.War.LevelLoader.Intf,
  DelphiDoom.War.Model.Context, DelphiDoom.War.Ui.Game, DelphiDoom.War.MapUi.Scene;

type
  /// <summary>
  ///   Whether a game on the dungeon tileset can make a road, a wall or ruins (issue 289). The C stops on an assert
  ///   when it draws one, the port draws the tiles of War1gus (before issue 289 those of the swamp), and the levels have
  ///   none to compare with. These tests say from the levels of DATA.WAR and from the game of the program what makes
  ///   one: no level starts with one, the campaign dungeons allow no building and give no gold, the custom dungeons
  ///   give no building and one worker to the player (the C read it as a zero unit, corrected with the rules of the
  ///   port) and the computer does not build; and that the scene draws the pieces with the dungeon tiles.
  ///   Needs DATA.WAR: ignored when it is missing
  /// </summary>
  [TestFixture]
  [Category('war')]
  TTestWarDungeonConstructs = class(TObject)
  strict private
    FLoader: IWarLevelLoader;
    FGame: TWarUiGame;
    procedure OpenData;
    procedure CheckNoStartConstructs(AIndex: Integer);
    /// <summary>The buildings (not the gold mines), the gold mines and the workers of some starting units</summary>
    class procedure CountUnits(const AUnits: TArray<TWarLevelUnit>; APlayer: Integer; out ABuildings, AMines,
      AWorkers: Integer); static;
    class function IsNullUnit(const AUnit: TWarLevelUnit): Boolean; static;
    class function FeaturesAllowed(const AInfo: TWarLevelInfo): Integer; static;
    class function ContextOf(const AGame: TWarUiGame): TWarModelContext; static;
    class function WorkerCount(const AContext: TWarModelContext): Integer; static;
    class function FighterCount(const AContext: TWarModelContext): Integer; static;
    class function SceneOf(const AGame: TWarUiGame): TWarMapScene; static;
    /// <summary>The blits of a tile of the tileset in a trace</summary>
    class function CountTile(const ALines: TStrings; ATile: Integer): Integer; static;
  public
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeNonAvereStradeNeMuriDiPartenzaNeiDungeon;
    [Test]
    procedure DovrebbeNonPermettereNullaNeDareOroNeiDungeonDellaCampagna;
    [Test]
    procedure DovrebbeNonAvereEdificiNeMinieraNeiDungeonDellaCampagna;
    [Test]
    procedure DovrebbeDareAlGiocatoreUnLavoratoreSenzaEdificiNeiDungeonPersonalizzati;
    [Test]
    procedure DovrebbeNonCostruireNullaGiocandoIDungeonPersonalizzati;
    [Test]
    procedure DovrebbeDareAlGiocatoreLeUnitaDellaSuaPosizioneInOgniMappaPersonalizzata;
    [Test]
    procedure DovrebbeDareAlGiocatoreIlSuoLavoratoreSoloConLeRegoleDelPort;
    [Test]
    procedure DovrebbeDisegnareStradeMuriERovineConLeTegoleDelDungeon;
  end;

implementation

uses
  DelphiDoom.War.Intf, DelphiDoom.War.Archive.Intf, DelphiDoom.War.Factory,
  DelphiDoom.War.Level.Factory, DelphiDoom.War.Map.Types, DelphiDoom.War.Map.Intf, DelphiDoom.War.Map.Factory,
  System.IOUtils, DelphiDoom.War.Model.UnitClassifier, DelphiDoom.War.MapUi.CommandData.Data,
  DelphiDoom.War.Model.Construction.Types, DelphiDoom.War.Render.Transform, DelphiDoom.War.MapUi.ConstructTiles,
  DelphiDoom.War.Campaign.PortMissions, DelphiDoom.Tests.War.RealData, DelphiDoom.Tests.War.UiRig,
  DelphiDoom.Tests.War.TraceCollector, DelphiDoom.Tests.War.PngWriter;

const
  // the campaign missions on the dungeon tileset: human and orc 4 and 8
  CAMPAIGN_DUNGEONS: array[0..3] of Integer = (123, 124, 131, 132);
  // the dungeon maps of the custom games: one worker of the computer (161..167) or monsters (182..188)
  CUSTOM_DUNGEONS: array[0..13] of Integer = (161, 162, 163, 164, 165, 166, 167, 182, 183, 184, 185, 186, 187, 188);
  // the custom dungeons where the computer starts with a worker (all but 161 with 1000 gold and 400 lumber)
  WORKER_DUNGEONS: array[0..6] of Integer = (161, 162, 163, 164, 165, 166, 167);
  // the custom maps of DATA.WAR: forest, swamp and dungeon
  FIRST_CUSTOM_MAP = 147;
  LAST_CUSTOM_MAP = 188;
  PLAYER_HUMAN = 0;
  PLAYER_COMPUTER = 1;
  // twenty seconds of game: the computer asks for its town hall in the first frame
  PLAY_FRAMES = 1200;

{ TTestWarDungeonConstructs }

procedure TTestWarDungeonConstructs.OpenData;
var
  LCatalog: IWarCatalog;
  LArchive: IWarArchive;
begin
  LCatalog := TWarFactory.CreateCatalog;
  LArchive := TWarFactory.OpenFile(TWarRealData.RequireDataWar, LCatalog);
  FLoader := TWarLevelFactory.CreateLevelLoader(LArchive, LCatalog);
end;

procedure TTestWarDungeonConstructs.TearDown;
begin
  FreeAndNil(FGame);
  FLoader := nil;
end;

class procedure TTestWarDungeonConstructs.CountUnits(const AUnits: TArray<TWarLevelUnit>; APlayer: Integer;
  out ABuildings, AMines, AWorkers: Integer);
var
  LUnit: TWarLevelUnit;
begin
  ABuildings := 0;
  AMines := 0;
  AWorkers := 0;
  for LUnit in AUnits do
  begin
    // the gold mines belong to the player 4: they are counted for every player
    if LUnit.UnitType = WAR_UNIT_GOLDMINE then
      Inc(AMines)
    else if LUnit.Player <> APlayer then
      Continue
    else if TWarUnitClassifier.IsBuilding(LUnit.UnitType) then
      Inc(ABuildings)
    else if TWarUnitClassifier.IsWorker(LUnit.UnitType) then
      Inc(AWorkers);
  end;
end;

class function TTestWarDungeonConstructs.IsNullUnit(const AUnit: TWarLevelUnit): Boolean;
begin
  Result := (AUnit.X = 0) and (AUnit.Y = 0) and (AUnit.UnitType = 0) and (AUnit.Player = 0);
end;

class function TTestWarDungeonConstructs.FeaturesAllowed(const AInfo: TWarLevelInfo): Integer;
var
  LFeature: Byte;
begin
  Result := 0;
  for LFeature in AInfo.AllowedFeatures do
    if LFeature <> 0 then
      Inc(Result);
end;

procedure TTestWarDungeonConstructs.DovrebbeNonAvereStradeNeMuriDiPartenzaNeiDungeon;
var
  LIndex: Integer;
begin
  OpenData;
  for LIndex in CAMPAIGN_DUNGEONS do
    CheckNoStartConstructs(LIndex);
  for LIndex in CUSTOM_DUNGEONS do
    CheckNoStartConstructs(LIndex);
end;

procedure TTestWarDungeonConstructs.CheckNoStartConstructs(AIndex: Integer);
var
  LInfo: TWarLevelInfo;
begin
  LInfo := FLoader.Load(AIndex).Info;
  Assert.AreEqual<Integer>(WAR_TILESET_DUNGEON, LInfo.TilesetType, Format('livello %d', [AIndex]));
  Assert.AreEqual<Integer>(0, Length(LInfo.StartRoads), Format('strade del livello %d', [AIndex]));
  Assert.AreEqual<Integer>(0, Length(LInfo.StartWalls), Format('muri del livello %d', [AIndex]));
end;

procedure TTestWarDungeonConstructs.DovrebbeNonPermettereNullaNeDareOroNeiDungeonDellaCampagna;
var
  LIndex: Integer;
  LInfo: TWarLevelInfo;
begin
  OpenData;
  for LIndex in CAMPAIGN_DUNGEONS do
  begin
    LInfo := FLoader.Load(LIndex).Info;
    // the mask allows no building, no road and no wall (the two share a bit) and the player has nothing to pay with:
    // the peons freed in orc 8 cannot build either (the C offers the farm and the barracks without the mask)
    Assert.AreEqual(0, FeaturesAllowed(LInfo), Format('livello %d', [LIndex]));
    Assert.AreEqual<Byte>(0, LInfo.AllowedFeatures[WAR_FEATURE_UNIT_WALL div 2], Format('livello %d', [LIndex]));
    Assert.AreEqual<Cardinal>(0, LInfo.Gold[PLAYER_HUMAN], Format('oro del livello %d', [LIndex]));
    Assert.AreEqual<Cardinal>(0, LInfo.Lumber[PLAYER_HUMAN], Format('legna del livello %d', [LIndex]));
  end;
end;

procedure TTestWarDungeonConstructs.DovrebbeNonAvereEdificiNeMinieraNeiDungeonDellaCampagna;
var
  LIndex: Integer;
  LPlayer: Integer;
  LInfo: TWarLevelInfo;
  LBuildings: Integer;
  LMines: Integer;
  LWorkers: Integer;
begin
  OpenData;
  for LIndex in CAMPAIGN_DUNGEONS do
  begin
    LInfo := FLoader.Load(LIndex).Info;
    // no building of any player (none to leave ruins) and no gold mine (no gold to earn)
    for LPlayer := 0 to WAR_MAX_PLAYERS_COUNT - 1 do
    begin
      CountUnits(LInfo.StartEntities, LPlayer, LBuildings, LMines, LWorkers);
      Assert.AreEqual(0, LBuildings, Format('edifici del giocatore %d nel livello %d', [LPlayer, LIndex]));
      Assert.AreEqual(0, LMines, Format('miniere nel livello %d', [LIndex]));
    end;
    CountUnits(LInfo.StartEntities, PLAYER_HUMAN, LBuildings, LMines, LWorkers);
    Assert.AreEqual(0, LWorkers, Format('lavoratori del giocatore nel livello %d', [LIndex]));
  end;
end;

procedure TTestWarDungeonConstructs.DovrebbeDareAlGiocatoreUnLavoratoreSenzaEdificiNeiDungeonPersonalizzati;
var
  LIndex: Integer;
  LInfo: TWarLevelInfo;
  LConfiguration: TWarCustomMapConfiguration;
  LBuildings: Integer;
  LMines: Integer;
  LWorkers: Integer;
begin
  OpenData;
  for LIndex in CUSTOM_DUNGEONS do
  begin
    LInfo := FLoader.Load(LIndex).Info;
    Assert.IsTrue(LInfo.CustomMap, Format('livello %d', [LIndex]));
    Assert.IsTrue(Length(LInfo.StartConfigurations) > 0, Format('posizioni del livello %d', [LIndex]));
    Assert.AreEqual<Integer>(0, Length(LInfo.StartGoldmines), Format('miniere del livello %d', [LIndex]));
    for LConfiguration in LInfo.StartConfigurations do
    begin
      // the player has one worker and no building in every position (issue 289: the C read it as a zero unit), the
      // computer a worker (161..167) or monsters (182..188), no building
      CountUnits(LConfiguration.StartEntities, PLAYER_HUMAN, LBuildings, LMines, LWorkers);
      Assert.AreEqual(0, LBuildings, Format('edifici del giocatore nel livello %d', [LIndex]));
      Assert.AreEqual(1, LWorkers, Format('lavoratori del giocatore nel livello %d', [LIndex]));
      CountUnits(LConfiguration.StartEntities, PLAYER_COMPUTER, LBuildings, LMines, LWorkers);
      Assert.AreEqual(0, LBuildings, Format('edifici del computer nel livello %d', [LIndex]));
    end;
  end;
end;

procedure TTestWarDungeonConstructs.DovrebbeNonCostruireNullaGiocandoIDungeonPersonalizzati;
var
  LIndex: Integer;
  LContext: TWarModelContext;
  LType: Integer;
  LBuildings: Integer;
begin
  TWarRealData.RequireDataWar;
  for LIndex in WORKER_DUNGEONS do
  begin
    FreeAndNil(FGame);
    // the game of the program: the rules of the port and the computer that plays its script
    FGame := TWarUiRig.CreateRealMapGame(TWarPortMissions.Create);
    TWarUiRig.RunScript(FGame, [Format('custom %d', [LIndex]), 'move 190 100', Format('run %d %d', [PLAY_FRAMES,
      PLAY_FRAMES])], nil).Free;
    LContext := ContextOf(FGame);
    LBuildings := 0;
    for LType := 0 to WAR_UNIT_COUNT - 1 do
      if TWarUnitClassifier.IsBuilding(LType) then
        Inc(LBuildings, LContext.Pool.UnitsOfType[LType].Count);
    // the script of the computer asks for a town hall, which nothing produces (wu_getProducerUnitOfType gives -1 for
    // every building), so its worker stays a worker; the worker of the player (issue 289) has no orders here
    Assert.AreEqual(0, LBuildings, Format('edifici in custom %d', [LIndex]));
    Assert.AreEqual(0, LContext.Roads.Count, Format('strade in custom %d', [LIndex]));
    Assert.AreEqual(0, LContext.Walls.Count, Format('muri in custom %d', [LIndex]));
    Assert.AreEqual(0, LContext.Ruins.Count, Format('rovine in custom %d', [LIndex]));
    Assert.AreEqual(2, WorkerCount(LContext), Format('lavoratori in custom %d', [LIndex]));
  end;
end;

class function TTestWarDungeonConstructs.ContextOf(const AGame: TWarUiGame): TWarModelContext;
begin
  // the cast makes a reference to the scene that must die here, before the game is freed (the scene must not outlive
  // its game)
  Result := (AGame.Manager.Scene as TWarMapScene).Binding.World.Context;
end;

class function TTestWarDungeonConstructs.WorkerCount(const AContext: TWarModelContext): Integer;
begin
  Result := AContext.Pool.UnitsOfType[WAR_UNIT_PEASANT].Count + AContext.Pool.UnitsOfType[WAR_UNIT_PEON].Count;
end;

class function TTestWarDungeonConstructs.FighterCount(const AContext: TWarModelContext): Integer;
begin
  Result := AContext.Pool.UnitsOfType[WAR_UNIT_FOOTMAN].Count + AContext.Pool.UnitsOfType[WAR_UNIT_GRUNT].Count;
end;

procedure TTestWarDungeonConstructs.DovrebbeDareAlGiocatoreLeUnitaDellaSuaPosizioneInOgniMappaPersonalizzata;
var
  LIndex: Integer;
  LInfo: TWarLevelInfo;
  LConfiguration: TWarCustomMapConfiguration;
  LUnit: TWarLevelUnit;
  LUnits: IWarUnitCatalog;
  LData: TWarUnitData;
  LPlayerUnits: Integer;
begin
  OpenData;
  LUnits := TWarMapFactory.CreateUnitCatalog;
  for LIndex := FIRST_CUSTOM_MAP to LAST_CUSTOM_MAP do
  begin
    LInfo := FLoader.Load(LIndex).Info;
    Assert.IsTrue(LInfo.CustomMap, Format('livello %d', [LIndex]));
    for LConfiguration in LInfo.StartConfigurations do
    begin
      // the units of the player come first, read as those of the enemy: a town hall and a farm on the forest and the
      // swamp (the C called them placeholders), a worker on the dungeon; before the correction they were zero units
      LPlayerUnits := 0;
      for LUnit in LConfiguration.StartEntities do
      begin
        if LUnit.Player <> PLAYER_HUMAN then
          Continue;
        Inc(LPlayerUnits);
        Assert.IsFalse(IsNullUnit(LUnit), Format('unita'' nulla nel livello %d', [LIndex]));
        Assert.IsTrue(LUnits.TryGetData(LUnit.UnitType, LData), Format('tipo %d nel livello %d', [LUnit.UnitType,
          LIndex]));
        Assert.IsTrue((LUnit.X + LData.SizeX <= WAR_MAP_TILES_WIDTH) and
          (LUnit.Y + LData.SizeY <= WAR_MAP_TILES_HEIGHT),
          Format('unita'' fuori dalla mappa nel livello %d', [LIndex]));
      end;
      Assert.IsTrue(LPlayerUnits > 0, Format('unita'' del giocatore nel livello %d', [LIndex]));
    end;
  end;
end;

procedure TTestWarDungeonConstructs.DovrebbeDareAlGiocatoreIlSuoLavoratoreSoloConLeRegoleDelPort;
var
  LContext: TWarModelContext;
begin
  TWarRealData.RequireDataWar;
  // without the rules of the port the game is the one of the golden frames of the C: the zero unit is a fighter
  FGame := TWarUiRig.CreateRealMapGame(nil);
  TWarUiRig.RunScript(FGame, ['custom 161', 'run 120 120'], nil).Free;
  LContext := ContextOf(FGame);
  Assert.AreEqual(1, WorkerCount(LContext), 'lavoratori come il C');
  Assert.AreEqual(1, FighterCount(LContext), 'unita'' nulle come il C');
  FreeAndNil(FGame);
  // with them (as in Warcraft32) the player has its worker and no fighter
  FGame := TWarUiRig.CreateRealMapGame(TWarPortMissions.Create);
  TWarUiRig.RunScript(FGame, ['custom 161', 'run 120 120'], nil).Free;
  LContext := ContextOf(FGame);
  Assert.AreEqual(2, WorkerCount(LContext), 'lavoratori con le regole del port');
  Assert.AreEqual(0, FighterCount(LContext), 'unita'' nulle con le regole del port');
end;

class function TTestWarDungeonConstructs.SceneOf(const AGame: TWarUiGame): TWarMapScene;
begin
  // as ContextOf: the reference to the scene dies here, before the game is freed
  Result := AGame.Manager.Scene as TWarMapScene;
end;

class function TTestWarDungeonConstructs.CountTile(const ALines: TStrings; ATile: Integer): Integer;
var
  LPrefix: string;
  LLine: string;
begin
  // the lines of TTraceCollector: "T source-x source-y > destination-x destination-y a<alpha>"
  LPrefix := Format('T %d %d >', [(ATile mod 32) * 16, (ATile div 32) * 16]);
  Result := 0;
  for LLine in ALines do
    if LLine.StartsWith(LPrefix) then
      Inc(Result);
end;

procedure TTestWarDungeonConstructs.DovrebbeDisegnareStradeMuriERovineConLeTegoleDelDungeon;
const
  WALL_PIECES = 4;
  ROAD_PIECES = 4;
var
  LScene: TWarMapScene;
  LContext: TWarModelContext;
  LTrace: TTraceCollector;
  LTraceRef: IWarRenderTrace;
  LTileX: Integer;
  LTileY: Integer;
  LIndex: Integer;
  LWall: Integer;
  LBefore: array[0..3] of Integer;
  LFolder: string;
begin
  TWarRealData.RequireDataWar;
  // a custom dungeon of the program, all in sight; the pieces go in front of the camera (issue 289: the dungeon took the
  // tiles of the swamp)
  FGame := TWarUiRig.CreateRealMapGame(TWarPortMissions.Create);
  TWarUiRig.RunScript(FGame, ['custom 162', 'run 60 60'], nil).Free;
  LScene := SceneOf(FGame);
  LContext := LScene.Binding.World.Context;
  LScene.Map.Fog.Enabled := False;
  LTrace := TTraceCollector.Create;
  LTraceRef := LTrace;
  FGame.Canvas.Transform.Trace := LTraceRef;
  try
    TWarUiRig.RunScript(FGame, ['run 1 1'], nil).Free;
    LBefore[0] := CountTile(LTrace.Lines, WAR_DUNGEON_WALL_TILE);
    LBefore[1] := CountTile(LTrace.Lines, WAR_DUNGEON_DESTROYED_WALL_TILE);
    LBefore[2] := CountTile(LTrace.Lines, WAR_DUNGEON_ROAD_TILE);
    LBefore[3] := CountTile(LTrace.Lines, WAR_DUNGEON_RUIN_TILE);
    LTileX := Trunc(LScene.Camera.X / 16) + 2;
    LTileY := Trunc(LScene.Camera.Y / 16) + 2;
    // a wall whole, damaged, destroyed and whole; a road under it; ruins of a 2 x 2 building at its right
    for LIndex := 0 to WALL_PIECES - 1 do
    begin
      LWall := LContext.Walls.Add(LTileX + LIndex, LTileY, 0);
      LContext.Walls[LWall]^.MaxHp := WAR_WALL_MAX_HP;
      LContext.Walls[LWall]^.Hp := WAR_WALL_MAX_HP;
    end;
    LContext.Walls[LContext.Walls.Count - 3]^.Hp := WAR_WALL_MAX_HP div 3;
    LContext.Walls[LContext.Walls.Count - 2]^.Hp := 0;
    LContext.Walls.DetermineTypes;
    for LIndex := 0 to ROAD_PIECES - 1 do
      LContext.Roads.AddPiece(LTileX + LIndex, LTileY + 2, 0);
    LContext.Roads.DetermineTypes;
    LContext.Ruins.AddSquare(LTileX + WALL_PIECES + 1, LTileY, 2);
    LContext.Ruins.DetermineTypes;
    LTrace.Lines.Clear;
    TWarUiRig.RunScript(FGame, ['run 1 1'], nil).Free;
    LFolder := GetEnvironmentVariable('DELPHIDOOM_WAR_PNG_OUT');
    if LFolder <> '' then
    begin
      ForceDirectories(LFolder);
      TWarPngWriter.Save(TPath.Combine(LFolder, 'dungeon_constructs_162.png'), 320, 200,
        FGame.Canvas.Blitter.Pixels);
    end;
    // one blit of a dungeon tile for every piece, no tile of the swamp
    Assert.AreEqual(LBefore[0] + WALL_PIECES - 1, CountTile(LTrace.Lines, WAR_DUNGEON_WALL_TILE), 'muro');
    Assert.AreEqual(LBefore[1] + 1, CountTile(LTrace.Lines, WAR_DUNGEON_DESTROYED_WALL_TILE), 'muro distrutto');
    Assert.AreEqual(LBefore[2] + LContext.Roads.Count, CountTile(LTrace.Lines, WAR_DUNGEON_ROAD_TILE), 'strada');
    Assert.IsTrue(LContext.Ruins.Count > 0, 'pezzi delle rovine');
    Assert.AreEqual(LBefore[3] + LContext.Ruins.Count, CountTile(LTrace.Lines, WAR_DUNGEON_RUIN_TILE), 'rovine');
  finally
    FGame.Canvas.Transform.Trace := nil;
  end;
end;

end.
