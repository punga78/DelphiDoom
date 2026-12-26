{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - the campaign missions in the scene   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.MissionScene;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, System.Classes, System.Types, DUnitX.TestFramework, DelphiDoom.War.Level.Types, DelphiDoom.War.Ui.Game,
  DelphiDoom.War.MapUi.Scene;

type
  /// <summary>
  ///   The missions of the two campaigns played by the scene of the map on the real DATA.WAR (ignored without it), with
  ///   the rules of the port (issue 253)
  /// </summary>
  [TestFixture]
  [Category('war')]
  TTestWarMissionScene = class(TObject)
  strict private
    FGame: TWarUiGame;
    procedure Start(const ACampaign: string; AMission: Integer);
    procedure Run(const ALines: array of string);
    function Scene: TWarMapScene;
    /// <summary>Removes the units of the players from AFirst to ALast, but the ones of the type AKeep</summary>
    procedure RemoveUnits(AFirst, ALast: Integer; AKeep: Integer = -1);
    function FindUnit(AUnitType, APlayer: Integer): Integer;
    function CountUnits(AUnitType, APlayer: Integer): Integer;
    procedure MoveToTile(ASlot, AX, AY: Integer);
    procedure MoveOnto(ASlot, ATarget: Integer);
    /// <summary>
    ///   True if a unit can walk from the first tile to a tile next to the second, on the grid of what is occupied (eight
    ///   directions, as the paths of the game); with ABreakingWalls the tiles of the walls, that the attack command
    ///   brings down, count as free
    /// </summary>
    function CanWalkBeside(AFromX, AFromY, AToX, AToY: Integer; ABreakingWalls: Boolean = False): Boolean;
    function TileOf(ASlot: Integer): TPoint;
  public
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeFarPartireOgniMissioneSenzaUnRisultato;
    [Test]
    procedure DovrebbeVincereLaMissioneCinqueDegliUmaniSenzaNemici;
    [Test]
    procedure DovrebbeVincereLaPrimaMissioneConSeiFattorieEUnaCaserma;
    [Test]
    procedure DovrebbePerdereLaMissioneDodiciDegliOrchiSenzaUnita;
    [Test]
    procedure DovrebbeVincereLaMissioneSeiDegliOrchiConLaSolaTorre;
    [Test]
    procedure DovrebbeVincereLaMissioneSetteDegliUmaniSoloConIContadiniLiberi;
    [Test]
    procedure DovrebbeVincereLaMissioneOttoDegliOrchiConGaronaAllUscita;
    [Test]
    procedure DovrebbeContinuareDopoLaSecondaMissioneInveceDiFinireLaDemo;
    [Test]
    procedure DovrebbePotersiArrivareAiPrigionieriEAllUscita;
    [Test]
    procedure DovrebbeDareLaRazzaDelleSueUnitaAlGiocatore;
    [Test]
    procedure DovrebbeTornareAlMenuDopoLUltimaMissioneDegliUmani;
    [Test]
    procedure DovrebbeTornareAlMenuDopoLUltimaMissioneDegliOrchi;
    [Test]
    [TestCase('umani', 'human,HFINALE')]
    [TestCase('orchi', 'orc,OFINALE')]
    procedure DovrebbeSuonareIlFinaleDopoLUltimaMissione(const ACampaign, AAnimation: string);
  end;

implementation

uses
  DelphiDoom.Tests.War.UiCinematics, DelphiDoom.War.Campaign.Types, DelphiDoom.War.Campaign.PortMissions, DelphiDoom.War.Model.Types,
  DelphiDoom.War.MapUi.Types, DelphiDoom.War.Ui.Types, DelphiDoom.Tests.War.RealData, DelphiDoom.Tests.War.UiRig;

{ TTestWarMissionScene }

procedure TTestWarMissionScene.Start(const ACampaign: string; AMission: Integer);
begin
  TWarRealData.RequireDataWar;
  FreeAndNil(FGame);
  FGame := TWarUiRig.CreateRealMapGame(TWarPortMissions.Create);
  Run([Format('campaign %s %d', [ACampaign, AMission]), 'move 190 100', 'run 10 1']);
end;

procedure TTestWarMissionScene.TearDown;
begin
  FreeAndNil(FGame);
end;

procedure TTestWarMissionScene.Run(const ALines: array of string);
var
  LLines: TArray<string>;
  LIndex: Integer;
  LOutput: TStringList;
begin
  SetLength(LLines, Length(ALines));
  for LIndex := 0 to High(ALines) do
    LLines[LIndex] := ALines[LIndex];
  LOutput := TWarUiRig.RunScript(FGame, LLines, nil);
  LOutput.Free;
end;

function TTestWarMissionScene.Scene: TWarMapScene;
begin
  Result := FGame.Manager.Scene as TWarMapScene;
end;

procedure TTestWarMissionScene.RemoveUnits(AFirst, ALast: Integer; AKeep: Integer);
var
  LSlots: TArray<Integer>;
  LIndex: Integer;
  LEntity: PWarEntity;
begin
  LSlots := Scene.Binding.World.Context.Pool.OfType[WAR_ENTITY_UNIT].ToArray;
  for LIndex := 0 to High(LSlots) do
  begin
    LEntity := Scene.Binding.World.Context.Pool.Slots[LSlots[LIndex]];
    if (LEntity^.UnitData.Player >= AFirst) and (LEntity^.UnitData.Player <= ALast) and
      (LEntity^.UnitData.UnitType <> AKeep) then
      Scene.Binding.World.Entities.RemoveEntityById(LEntity^.Id);
  end;
end;

function TTestWarMissionScene.CountUnits(AUnitType, APlayer: Integer): Integer;
var
  LSlots: TArray<Integer>;
  LIndex: Integer;
  LEntity: PWarEntity;
begin
  Result := 0;
  LSlots := Scene.Binding.World.Context.Pool.OfType[WAR_ENTITY_UNIT].ToArray;
  for LIndex := 0 to High(LSlots) do
  begin
    LEntity := Scene.Binding.World.Context.Pool.Slots[LSlots[LIndex]];
    if (LEntity^.UnitData.UnitType = AUnitType) and (LEntity^.UnitData.Player = APlayer) then
      Inc(Result);
  end;
end;

function TTestWarMissionScene.FindUnit(AUnitType, APlayer: Integer): Integer;
var
  LSlots: TArray<Integer>;
  LIndex: Integer;
  LEntity: PWarEntity;
begin
  LSlots := Scene.Binding.World.Context.Pool.OfType[WAR_ENTITY_UNIT].ToArray;
  for LIndex := 0 to High(LSlots) do
  begin
    LEntity := Scene.Binding.World.Context.Pool.Slots[LSlots[LIndex]];
    if (LEntity^.UnitData.UnitType = AUnitType) and (LEntity^.UnitData.Player = APlayer) then
      Exit(LSlots[LIndex]);
  end;
  Result := 0;
end;

procedure TTestWarMissionScene.MoveToTile(ASlot, AX, AY: Integer);
begin
  Scene.Binding.World.Context.Pool.Slots[ASlot]^.Position.X := AX * WAR_MODEL_MEGA_TILE;
  Scene.Binding.World.Context.Pool.Slots[ASlot]^.Position.Y := AY * WAR_MODEL_MEGA_TILE;
end;

procedure TTestWarMissionScene.MoveOnto(ASlot, ATarget: Integer);
begin
  // on the tile of the other: a unit that was walking goes on for a moment, and still touches it
  Scene.Binding.World.Context.Pool.Slots[ASlot]^.Position := Scene.Binding.World.Context.Pool.Slots[ATarget]^.Position;
end;

function TTestWarMissionScene.TileOf(ASlot: Integer): TPoint;
var
  LEntity: PWarEntity;
begin
  LEntity := Scene.Binding.World.Context.Pool.Slots[ASlot];
  Result := Point(Trunc(LEntity^.Position.X / WAR_MODEL_MEGA_TILE), Trunc(LEntity^.Position.Y / WAR_MODEL_MEGA_TILE));
end;

function TTestWarMissionScene.CanWalkBeside(AFromX, AFromY, AToX, AToY: Integer; ABreakingWalls: Boolean): Boolean;
var
  LSeen: array[0..63, 0..63] of Boolean;
  LQueue: array[0..4095] of TPoint;
  LHead: Integer;
  LTail: Integer;
  LTile: TPoint;
  LX: Integer;
  LY: Integer;
begin
  FillChar(LSeen, SizeOf(LSeen), 0);
  LSeen[AFromX, AFromY] := True;
  LQueue[0] := Point(AFromX, AFromY);
  LHead := 0;
  LTail := 1;
  while LHead < LTail do
  begin
    LTile := LQueue[LHead];
    Inc(LHead);
    if (Abs(LTile.X - AToX) <= 1) and (Abs(LTile.Y - AToY) <= 1) then
      Exit(True);
    for LX := LTile.X - 1 to LTile.X + 1 do
      for LY := LTile.Y - 1 to LTile.Y + 1 do
        if (LX >= 0) and (LX < 64) and (LY >= 0) and (LY < 64) and not LSeen[LX, LY] and
          (Scene.Map.Grid.IsEmpty(LX, LY) or (ABreakingWalls and Scene.Binding.World.Context.Walls.HasPieceAt(LX, LY))) then
        begin
          LSeen[LX, LY] := True;
          LQueue[LTail] := Point(LX, LY);
          Inc(LTail);
        end;
  end;
  Result := False;
end;

procedure TTestWarMissionScene.DovrebbePotersiArrivareAiPrigionieriEAllUscita;
var
  LSlots: TArray<Integer>;
  LIndex: Integer;
  LEntity: PWarEntity;
  LStart: TPoint;
  LTile: TPoint;
  LReport: string;
begin
  LReport := '';
  Start('human', 7);
  LStart := TileOf(FindUnit(WAR_UNIT_KNIGHT, 0));
  RemoveUnits(1, 3);
  Run(['run 30 30']);
  LSlots := Scene.Binding.World.Context.Pool.OfType[WAR_ENTITY_UNIT].ToArray;
  for LIndex := 0 to High(LSlots) do
  begin
    LEntity := Scene.Binding.World.Context.Pool.Slots[LSlots[LIndex]];
    if (LEntity^.UnitData.Player = 4) and (LEntity^.UnitData.UnitType = WAR_UNIT_PEASANT) then
    begin
      LTile := TileOf(LSlots[LIndex]);
      // the enclosure is closed, as the briefing says: it has to be brought down
      if CanWalkBeside(LStart.X, LStart.Y, LTile.X, LTile.Y) then
        LReport := LReport + Format(' umani7 contadino (%d,%d) gia'' raggiungibile', [LTile.X, LTile.Y]);
      if not CanWalkBeside(LStart.X, LStart.Y, LTile.X, LTile.Y, True) then
        LReport := LReport + Format(' umani7 contadino (%d,%d) irraggiungibile', [LTile.X, LTile.Y]);
    end;
  end;
  Start('orc', 8);
  LStart := TileOf(FindUnit(WAR_UNIT_RAIDER, 0));
  LTile := TileOf(FindUnit(WAR_UNIT_GARONA, 4));
  RemoveUnits(1, 3);
  Run(['run 30 30']);
  if not CanWalkBeside(LStart.X, LStart.Y, LTile.X, LTile.Y) then
    LReport := LReport + Format(' orchi8 Garona (%d,%d) da (%d,%d)', [LTile.X, LTile.Y, LStart.X, LStart.Y]);
  if not CanWalkBeside(LTile.X, LTile.Y, 33, 61) then
    LReport := LReport + ' orchi8 uscita';
  Assert.AreEqual('', LReport);
end;

procedure TTestWarMissionScene.DovrebbeFarPartireOgniMissioneSenzaUnRisultato;
const
  CAMPAIGNS: array[0..1] of string = ('human', 'orc');
var
  LCampaign: string;
  LMission: Integer;
begin
  for LCampaign in CAMPAIGNS do
    for LMission := 3 to WAR_CAMPAIGN_MISSIONS do
    begin
      Start(LCampaign, LMission);
      // past the first second, when the objectives are asked
      Run(['run 90 1']);
      Assert.IsTrue(Scene.Playing, Format('%s %d', [LCampaign, LMission]));
      Assert.IsTrue(Scene.Result = wlrNone, Format('%s %d', [LCampaign, LMission]));
    end;
end;

procedure TTestWarMissionScene.DovrebbeVincereLaMissioneCinqueDegliUmaniSenzaNemici;
begin
  Start('human', 5);
  RemoveUnits(1, 3);
  Run(['run 150 1']);
  Assert.IsFalse(Scene.Playing, 'la mappa e'' finita');
  Assert.IsTrue(Scene.Result = wlrWin);
  Assert.IsTrue(Scene.Menu.State = wmsGameOver);
end;

procedure TTestWarMissionScene.DovrebbeVincereLaPrimaMissioneConSeiFattorieEUnaCaserma;
const
  CAMPAIGNS: array[0..1] of string = ('human', 'orc');
  FARMS: array[0..1] of Integer = (WAR_UNIT_FARM_HUMANS, WAR_UNIT_FARM_ORCS);
  BARRACKS: array[0..1] of Integer = (WAR_UNIT_BARRACKS_HUMANS, WAR_UNIT_BARRACKS_ORCS);
var
  LCampaign: Integer;
  LIndex: Integer;
begin
  // the rule of the C (wcamp_checkMap01Objectives) through the scene with the rules of the port: the long games of
  // issue 253 did not get there by playing
  for LCampaign := 0 to 1 do
  begin
    Start(CAMPAIGNS[LCampaign], 1);
    Assert.IsTrue(FindUnit(BARRACKS[LCampaign], 0) = 0, 'la missione comincia senza caserma');
    // five farms with the ones the mission starts with
    for LIndex := CountUnits(FARMS[LCampaign], 0) to 4 do
      Assert.IsTrue(Scene.Binding.World.Entities.CreateBuilding(FARMS[LCampaign], 2 + 3 * LIndex, 2, 0, False) <> 0);
    Assert.AreEqual(5, CountUnits(FARMS[LCampaign], 0));
    Assert.IsTrue(Scene.Binding.World.Entities.CreateBuilding(BARRACKS[LCampaign], 2, 6, 0, False) <> 0);
    Run(['run 90 1']);
    Assert.IsTrue(Scene.Result = wlrNone, CAMPAIGNS[LCampaign] + ': cinque fattorie non bastano');
    Assert.IsTrue(Scene.Binding.World.Entities.CreateBuilding(FARMS[LCampaign], 17, 2, 0, False) <> 0);
    Run(['run 90 1']);
    Assert.IsTrue(Scene.Result = wlrWin, CAMPAIGNS[LCampaign]);
  end;
end;

procedure TTestWarMissionScene.DovrebbePerdereLaMissioneDodiciDegliOrchiSenzaUnita;
begin
  Start('orc', 12);
  RemoveUnits(0, 0);
  Run(['run 150 1']);
  Assert.IsTrue(Scene.Result = wlrLose);
end;

procedure TTestWarMissionScene.DovrebbeVincereLaMissioneSeiDegliOrchiConLaSolaTorre;
begin
  Start('orc', 6);
  Assert.IsTrue(FindUnit(WAR_UNIT_TOWER_HUMANS, 1) <> 0);
  RemoveUnits(1, 3, WAR_UNIT_TOWER_HUMANS);
  Run(['run 150 1']);
  Assert.IsTrue(Scene.Result = wlrWin);
end;

procedure TTestWarMissionScene.DovrebbeVincereLaMissioneSetteDegliUmaniSoloConIContadiniLiberi;
var
  LPeasant: Integer;
  LRescuer: Integer;
  LCount: Integer;
begin
  Start('human', 7);
  RemoveUnits(1, 3);
  Run(['run 150 1']);
  Assert.IsTrue(Scene.Result = wlrNone, 'i contadini sono ancora prigionieri');
  LRescuer := FindUnit(WAR_UNIT_KNIGHT, 0);
  Assert.IsTrue(LRescuer <> 0);
  LCount := 0;
  LPeasant := FindUnit(WAR_UNIT_PEASANT, 4);
  while (LPeasant <> 0) and (LCount < 20) do
  begin
    MoveOnto(LRescuer, LPeasant);
    Run(['run 1 1']);
    Inc(LCount);
    LPeasant := FindUnit(WAR_UNIT_PEASANT, 4);
  end;
  Run(['run 3 1']);
  Assert.IsTrue(Scene.Result = wlrWin);
end;

procedure TTestWarMissionScene.DovrebbeVincereLaMissioneOttoDegliOrchiConGaronaAllUscita;
var
  LGarona: Integer;
  LRescuer: Integer;
begin
  Start('orc', 8);
  LGarona := FindUnit(WAR_UNIT_GARONA, 4);
  Assert.IsTrue(LGarona <> 0, 'Garona prigioniera');
  RemoveUnits(1, 3);
  Run(['run 90 1']);
  Assert.IsTrue(Scene.Result = wlrNone, 'uccidere i nemici non basta');
  LRescuer := FindUnit(WAR_UNIT_RAIDER, 0);
  Assert.IsTrue(LRescuer <> 0, 'un raider del giocatore');
  MoveOnto(LRescuer, LGarona);
  Run(['run 2 1']);
  Assert.IsTrue(FindUnit(WAR_UNIT_GARONA, 0) = LGarona, 'Garona liberata');
  MoveToTile(LGarona, 33, 61);
  Run(['run 3 1']);
  Assert.IsTrue(Scene.Result = wlrWin, Format('Garona in (%.0f, %.0f), risultato %d', [
    Scene.Binding.World.Context.Pool.Slots[LGarona]^.Position.X / WAR_MODEL_MEGA_TILE,
    Scene.Binding.World.Context.Pool.Slots[LGarona]^.Position.Y / WAR_MODEL_MEGA_TILE, Ord(Scene.Result)]));
end;

procedure TTestWarMissionScene.DovrebbeContinuareDopoLaSecondaMissioneInveceDiFinireLaDemo;
begin
  Start('human', 2);
  RemoveUnits(1, 3);
  Run(['run 150 1']);
  Assert.IsTrue(Scene.Result = wlrWin);
  Assert.IsTrue(Scene.Menu.State = wmsGameOver);
end;

procedure TTestWarMissionScene.DovrebbeDareLaRazzaDelleSueUnitaAlGiocatore;
begin
  // human 6 (humans against humans) and orc 7 (orcs against orcs), that the C gives the other race
  Start('human', 6);
  Assert.IsTrue(Scene.Binding.World.Context.Players[0]^.Race = wraHumans);
  Assert.IsTrue(Scene.Binding.World.Context.Players[1]^.Race = wraHumans);
  Start('orc', 7);
  Assert.IsTrue(Scene.Binding.World.Context.Players[0]^.Race = wraOrcs);
  Assert.IsTrue(Scene.Binding.World.Context.Players[1]^.Race = wraOrcs);
end;

procedure TTestWarMissionScene.DovrebbeTornareAlMenuDopoLUltimaMissioneDegliUmani;
begin
  Start('human', 12);
  Scene.Conclude(wlrWin);
  Run(['run 3 1']);
  Scene.ContinueAfterGameOver;
  Run(['run 70 1']);
  Assert.IsTrue(FGame.Manager.Scene.GetSceneType = wstMainMenu);
end;

procedure TTestWarMissionScene.DovrebbeSuonareIlFinaleDopoLUltimaMissione(const ACampaign, AAnimation: string);
var
  LLog: TStringList;
begin
  TWarRealData.RequireDataWar;
  LLog := TStringList.Create;
  try
    FreeAndNil(FGame);
    FGame := TWarUiRig.CreateRealMapGame(TWarPortMissions.Create, nil, 1, TFakeDirector.Create(LLog));
    Run([Format('campaign %s 12', [ACampaign]), 'move 190 100', 'run 10 1']);
    Scene.Conclude(wlrWin);
    Run(['run 3 1']);
    Scene.ContinueAfterGameOver;
    // a second of black as after every other mission, then the first frame of the animation (issue #253)
    Run(['run 58 1']);
    Assert.AreEqual(-1, LLog.IndexOf(Format('update %s 0 False', [AAnimation])), 'ancora il nero: ' + LLog.CommaText);
    Run(['run 4 1']);
    Assert.AreEqual(Ord(wstCinematics), Ord(FGame.Manager.Scene.GetSceneType), LLog.CommaText);
    Assert.IsTrue(LLog.IndexOf('open ' + AAnimation) >= 0, LLog.CommaText);
    Assert.IsTrue(LLog.IndexOf(Format('update %s 0 False', [AAnimation])) >= 0, LLog.CommaText);
  finally
    // the game holds the fake director that writes to the log
    FreeAndNil(FGame);
    LLog.Free;
  end;
end;

procedure TTestWarMissionScene.DovrebbeTornareAlMenuDopoLUltimaMissioneDegliOrchi;
begin
  Start('orc', 12);
  Scene.Conclude(wlrWin);
  Run(['run 3 1']);
  Scene.ContinueAfterGameOver;
  Run(['run 70 1']);
  Assert.IsTrue(FGame.Manager.Scene.GetSceneType = wstMainMenu);
end;

end.
