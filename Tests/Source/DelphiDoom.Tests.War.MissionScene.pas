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
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.War.Level.Types, DelphiDoom.War.Ui.Game,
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
    procedure MoveToTile(ASlot, AX, AY: Integer);
    procedure MoveOnto(ASlot, ATarget: Integer);
  public
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeFarPartireOgniMissioneSenzaUnRisultato;
    [Test]
    procedure DovrebbeVincereLaMissioneCinqueDegliUmaniSenzaNemici;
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
    procedure DovrebbeDareLaRazzaDelleSueUnitaAlGiocatore;
    [Test]
    procedure DovrebbeTornareAlMenuDopoLUltimaMissioneDegliUmani;
    [Test]
    procedure DovrebbeTornareAlMenuDopoLUltimaMissioneDegliOrchi;
  end;

implementation

uses
  DelphiDoom.War.Campaign.Types, DelphiDoom.War.Campaign.PortMissions, DelphiDoom.War.Model.Types,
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
