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
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.War.Level.Types, DelphiDoom.War.LevelLoader.Intf,
  DelphiDoom.War.Ui.Game;

type
  /// <summary>
  ///   Whether a game on the dungeon tileset can make a road, a wall or ruins (issue 289). The C stops on an assert
  ///   when it draws one, the port draws the tiles of the swamp, and the levels have none to compare with. These tests
  ///   say from the levels of DATA.WAR and from the game of the program that, without cheats, none is ever made: no
  ///   level starts with one, the campaign dungeons allow no building and give no gold, the custom dungeons give no
  ///   building and no worker to the player and the computer does not build. Needs DATA.WAR: ignored when it is missing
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
    procedure DovrebbeDareAlGiocatoreSoloUnitaNulleNeiDungeonPersonalizzati;
    [Test]
    procedure DovrebbeNonCostruireNullaGiocandoIDungeonPersonalizzati;
  end;

implementation

uses
  System.Classes, DelphiDoom.War.Intf, DelphiDoom.War.Archive.Intf, DelphiDoom.War.Factory,
  DelphiDoom.War.Level.Factory, DelphiDoom.War.Map.Types, DelphiDoom.War.Model.Context,
  DelphiDoom.War.Model.UnitClassifier, DelphiDoom.War.MapUi.CommandData.Data, DelphiDoom.War.MapUi.Scene,
  DelphiDoom.War.Campaign.PortMissions, DelphiDoom.Tests.War.RealData, DelphiDoom.Tests.War.UiRig;

const
  // the campaign missions on the dungeon tileset: human and orc 4 and 8
  CAMPAIGN_DUNGEONS: array[0..3] of Integer = (123, 124, 131, 132);
  // the dungeon maps of the custom games: one worker of the computer (161..167) or monsters (182..188)
  CUSTOM_DUNGEONS: array[0..13] of Integer = (161, 162, 163, 164, 165, 166, 167, 182, 183, 184, 185, 186, 187, 188);
  // the custom dungeons where the computer starts with a worker (all but 161 with 1000 gold and 400 lumber)
  WORKER_DUNGEONS: array[0..6] of Integer = (161, 162, 163, 164, 165, 166, 167);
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

procedure TTestWarDungeonConstructs.DovrebbeDareAlGiocatoreSoloUnitaNulleNeiDungeonPersonalizzati;
var
  LIndex: Integer;
  LInfo: TWarLevelInfo;
  LConfiguration: TWarCustomMapConfiguration;
  LUnit: TWarLevelUnit;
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
      // wres_loadCustomStartEntities (a defect of the C that is kept) leaves null units to the player: one unit of
      // type 0 in (0, 0), so the camera starts there; the computer has no building
      for LUnit in LConfiguration.StartEntities do
        if LUnit.Player = PLAYER_HUMAN then
          Assert.IsTrue(IsNullUnit(LUnit), Format('livello %d', [LIndex]));
      CountUnits(LConfiguration.StartEntities, PLAYER_COMPUTER, LBuildings, LMines, LWorkers);
      Assert.AreEqual(0, LBuildings, Format('edifici del computer nel livello %d', [LIndex]));
    end;
  end;
end;

procedure TTestWarDungeonConstructs.DovrebbeNonCostruireNullaGiocandoIDungeonPersonalizzati;
var
  LIndex: Integer;
  LScene: TWarMapScene;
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
    LScene := FGame.Manager.Scene as TWarMapScene;
    LContext := LScene.Binding.World.Context;
    LBuildings := 0;
    for LType := 0 to WAR_UNIT_COUNT - 1 do
      if TWarUnitClassifier.IsBuilding(LType) then
        Inc(LBuildings, LContext.Pool.UnitsOfType[LType].Count);
    // the script of the computer asks for a town hall, which nothing produces (wu_getProducerUnitOfType gives -1 for
    // every building), so its worker stays a worker; the player has one fighter and no worker
    Assert.AreEqual(0, LBuildings, Format('edifici in custom %d', [LIndex]));
    Assert.AreEqual(0, LContext.Roads.Count, Format('strade in custom %d', [LIndex]));
    Assert.AreEqual(0, LContext.Walls.Count, Format('muri in custom %d', [LIndex]));
    Assert.AreEqual(0, LContext.Ruins.Count, Format('rovine in custom %d', [LIndex]));
    Assert.AreEqual(1, LContext.Pool.UnitsOfType[WAR_UNIT_PEASANT].Count + LContext.Pool.UnitsOfType[
      WAR_UNIT_PEON].Count, Format('lavoratori in custom %d', [LIndex]));
  end;
end;

end.
