{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - the rescue on the real level 123     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.RescueReal;

interface

uses
  DUnitX.TestFramework, DelphiDoom.War.Types, DelphiDoom.War.Intf, DelphiDoom.War.Archive.Intf,
  DelphiDoom.War.Level.Intf, DelphiDoom.War.LevelLoader.Intf, DelphiDoom.War.Graphics.Intf,
  DelphiDoom.War.Map.Game, DelphiDoom.War.Model.MapBinding, DelphiDoom.War.Model.Rescue,
  DelphiDoom.War.Sound.Intf, DelphiDoom.War.Sound.SeededRandom,
  DelphiDoom.War.Model.Rescue.Types;

type
  /// <summary>
  ///   The level 123 of DATA.WAR (human mission 4) with the rescue rule: the units of the level, the start, the cure, the
  ///   exit. Ignored if DATA.WAR is not on the machine
  /// </summary>
  [TestFixture]
  [Category('war')]
  TTestWarRescueReal = class(TObject)
  private
    FMap: TWarGameMap;
    FBinding: TWarMapBinding;
    FRescue: TWarRescue;
    FRules: TWarRescueRules;
    FRandom: TWarSeededRandom;
    FRandomIntf: IWarRandom;
    function SlotOfType(AUnitType: Integer; APlayer: Integer; AIndex: Integer): Integer;
    function CountOfType(AUnitType: Integer; APlayer: Integer): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeTrovareNelLivelloLotharEICinqueFeritiDelGiocatoreQuattro;
    [Test]
    procedure DovrebbeMettereATuttiAIFeritiCinqueDiVita;
    [Test]
    procedure DovrebbeLasciareINeutraliFraChiNonSiAttacca;
    [Test]
    procedure DovrebbeNonDareRisultatoAllInizio;
    [Test]
    procedure DovrebbeFarSoldatoUnFeritoCurato;
    [Test]
    procedure DovrebbeVincereConLotharCuratoALUscitaCheEVuota;
    [Test]
    procedure DovrebbePerdereSeLotharMuore;
    [Test]
    procedure DovrebbeNonUsareNumeriCasualiAlloStart;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.War.Level.Types, DelphiDoom.War.Campaign.Types, DelphiDoom.War.Campaign.PortMissions,
  DelphiDoom.War.Factory, DelphiDoom.War.Level.Factory, DelphiDoom.War.Map.Factory, DelphiDoom.War.Map.Builder,
  DelphiDoom.War.Model.Factory, DelphiDoom.War.Model.Types,
  DelphiDoom.Tests.War.RealData;

{ TTestWarRescueReal }

procedure TTestWarRescueReal.Setup;
var
  LCatalog: IWarCatalog;
  LArchive: IWarArchive;
  LLoader: IWarLevelLoader;
  LGraphics: IWarGraphics;
  LLevel: IWarLevel;
  LBuilder: TWarMapBuilder;
  LMissions: TWarPortMissions;
begin
  LCatalog := TWarFactory.CreateCatalog;
  LArchive := TWarFactory.OpenFile(TWarRealData.RequireDataWar, LCatalog);
  LLoader := TWarLevelFactory.CreateLevelLoader(LArchive, LCatalog);
  LGraphics := TWarFactory.CreateGraphics(LArchive, LCatalog);
  LLevel := LLoader.Load(WAR_CAMPAIGN_HUMANS_04);
  LBuilder := TWarMapFactory.CreateBuilder;
  try
    FMap := LBuilder.Build(LLevel, LGraphics.GetTileset(LLevel.Info.TilesetIndex).Pixels);
  finally
    LBuilder.Free;
  end;
  FRandom := TWarSeededRandom.Create(1);
  FRandomIntf := FRandom;
  FBinding := TWarModelFactory.CreateMapBinding(FMap, FRandomIntf);
  LMissions := TWarPortMissions.Create;
  try
    LMissions.TryGetRescueRules(WAR_CAMPAIGN_HUMANS_04, FRules);
  finally
    LMissions.Free;
  end;
  FRescue := TWarRescue.Create(FBinding.World.Context, FRules);
end;

procedure TTestWarRescueReal.TearDown;
begin
  FRescue.Free;
  FBinding.Free;
  FMap.Free;
  FRandomIntf := nil;
end;

function TTestWarRescueReal.SlotOfType(AUnitType: Integer; APlayer: Integer; AIndex: Integer): Integer;
var
  LSlots: TArray<Integer>;
  LIndex: Integer;
  LFound: Integer;
begin
  LSlots := FBinding.World.Context.Pool.OfType[WAR_ENTITY_UNIT].ToArray;
  LFound := 0;
  for LIndex := 0 to High(LSlots) do
    if (FBinding.World.Context.Pool.Slots[LSlots[LIndex]]^.UnitData.UnitType = AUnitType) and
      (FBinding.World.Context.Pool.Slots[LSlots[LIndex]]^.UnitData.Player = APlayer) then
    begin
      if LFound = AIndex then
        Exit(LSlots[LIndex]);
      Inc(LFound);
    end;
  Result := 0;
end;

function TTestWarRescueReal.CountOfType(AUnitType: Integer; APlayer: Integer): Integer;
begin
  Result := 0;
  while SlotOfType(AUnitType, APlayer, Result) <> 0 do
    Inc(Result);
end;

procedure TTestWarRescueReal.DovrebbeTrovareNelLivelloLotharEICinqueFeritiDelGiocatoreQuattro;
begin
  Assert.AreEqual<Integer>(1, CountOfType(WAR_UNIT_LOTHAR, 4));
  Assert.AreEqual<Integer>(5, CountOfType(WAR_UNIT_WOUNDED, 4));
  Assert.IsTrue(CountOfType(WAR_UNIT_FOOTMAN, 0) > 0, 'il giocatore ha dei soldati');
end;

procedure TTestWarRescueReal.DovrebbeMettereATuttiAIFeritiCinqueDiVita;
var
  LIndex: Integer;
  LSlot: Integer;
begin
  FRescue.Start;
  // Lothar is a wounded now: six of them, all with 5 hit points
  Assert.AreEqual<Integer>(6, CountOfType(WAR_UNIT_WOUNDED, 4));
  Assert.AreEqual<Integer>(0, CountOfType(WAR_UNIT_LOTHAR, 4));
  for LIndex := 0 to 5 do
  begin
    LSlot := SlotOfType(WAR_UNIT_WOUNDED, 4, LIndex);
    Assert.AreEqual<Integer>(5, FBinding.World.Context.Pool.Slots[LSlot]^.UnitData.Hp);
  end;
  Assert.AreNotEqual<Integer>(0, FRescue.LotharId);
end;

procedure TTestWarRescueReal.DovrebbeLasciareINeutraliFraChiNonSiAttacca;
begin
  // the units of the player 4 are nobody's enemies only if the race of that player is neutral (wu_areEnemies)
  Assert.AreEqual<Integer>(Ord(wraNeutral), Ord(FBinding.World.Context.Players[4]^.Race));
end;

procedure TTestWarRescueReal.DovrebbeNonDareRisultatoAllInizio;
begin
  FRescue.Start;
  Assert.IsTrue(FRescue.Check = wlrNone);
  FBinding.World.Tick(0.016666668);
  FRescue.Update;
  Assert.IsTrue(FRescue.Check = wlrNone);
end;

procedure TTestWarRescueReal.DovrebbeFarSoldatoUnFeritoCurato;
var
  LSlot: Integer;
begin
  FRescue.Start;
  LSlot := SlotOfType(WAR_UNIT_WOUNDED, 4, 1);
  FBinding.World.Context.Pool.Slots[LSlot]^.UnitData.Hp := 25;
  FRescue.Update;
  Assert.AreEqual<Integer>(WAR_UNIT_FOOTMAN, FBinding.World.Context.Pool.Slots[LSlot]^.UnitData.UnitType);
  Assert.AreEqual<Integer>(0, FBinding.World.Context.Pool.Slots[LSlot]^.UnitData.Player);
  // the others stay wounded; the ones next to the new soldier (the wounded are in pairs on the level) are touched by a unit
  // of the player and are rescued: they change player, not type
  Assert.AreEqual<Integer>(5, CountOfType(WAR_UNIT_WOUNDED, 4) + CountOfType(WAR_UNIT_WOUNDED, 0));
  Assert.IsTrue(CountOfType(WAR_UNIT_WOUNDED, 4) < 5, 'il soldato nuovo salva i feriti vicini');
end;

procedure TTestWarRescueReal.DovrebbeVincereConLotharCuratoALUscitaCheEVuota;
var
  LSlot: Integer;
begin
  // the exit of War1gus, tile (54, 2): free on the level (Lothar can stand there), and the player starts next to it
  Assert.IsTrue(FMap.Grid.IsEmpty(FRules.ExitTileX, FRules.ExitTileY), 'l''uscita e'' libera');
  FRescue.Start;
  LSlot := FBinding.World.Context.Pool.FindSlot(FRescue.LotharId);
  FBinding.World.Context.Pool.Slots[LSlot]^.UnitData.Hp := 30;
  FRescue.Update;
  Assert.AreEqual<Integer>(WAR_UNIT_LOTHAR, FBinding.World.Context.Pool.Slots[LSlot]^.UnitData.UnitType);
  FBinding.World.Context.Pool.Slots[LSlot]^.Position.X := FRules.ExitTileX * WAR_MODEL_MEGA_TILE;
  FBinding.World.Context.Pool.Slots[LSlot]^.Position.Y := FRules.ExitTileY * WAR_MODEL_MEGA_TILE;
  Assert.IsTrue(FRescue.Check = wlrWin);
end;

procedure TTestWarRescueReal.DovrebbePerdereSeLotharMuore;
var
  LSlot: Integer;
begin
  FRescue.Start;
  LSlot := FBinding.World.Context.Pool.FindSlot(FRescue.LotharId);
  FBinding.World.Context.Pool.Slots[LSlot]^.UnitData.Hp := 0;
  Assert.IsTrue(FRescue.Check = wlrLose);
end;

procedure TTestWarRescueReal.DovrebbeNonUsareNumeriCasualiAlloStart;
var
  LBefore: Cardinal;
begin
  // a saved game is the replay of the frames: the start must draw nothing, or the replay would differ from the game
  LBefore := FRandom.LastState;
  FRescue.Start;
  Assert.AreEqual<Cardinal>(LBefore, FRandom.LastState);
end;

end.
