{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - the goals of the campaign missions   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.MissionGoals;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.War.Model.MissionGoals,
  DelphiDoom.War.Model.MissionGoals.Types, DelphiDoom.Tests.War.CommandRig;

type
  /// <summary>TWarMissionGoals: victory, defeat and captives of the missions 3 to 12 (issue 253)</summary>
  [TestFixture]
  [Category('war')]
  TTestWarMissionGoals = class(TObject)
  strict private
    FRig: TCommandRig;
    FGoals: TWarMissionGoals;
    procedure UseGoalsOf(AMapType: Integer);
    procedure Remove(ASlot: Integer);
    procedure MoveToTile(ASlot, AX, AY: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeSollevareEccezioneSeIlContestoManca;
    [Test]
    procedure DovrebbeVincereSoloSenzaUnitaEdEdificiDeiTreNemici;
    [Test]
    procedure DovrebbeNonContareIlGiocatoreNeutrale;
    [Test]
    procedure DovrebbePerdereSenzaUnitaDelGiocatore;
    [Test]
    procedure DovrebbeNonVincereConContadiniAncoraPrigionieri;
    [Test]
    procedure DovrebbeLiberareIContadiniRaggiuntiDalGiocatore;
    [Test]
    procedure DovrebbeVincereAncheSeIPrigionieriSonoMorti;
    [Test]
    procedure DovrebbeLasciareAlNeutraleLaMinieraRaggiunta;
    [Test]
    procedure DovrebbeVincereQuandoAlNemicoRestaSoloLaTorre;
    [Test]
    procedure DovrebbePerdereSeLaTorreCade;
    [Test]
    procedure DovrebbeVincereConGaronaLiberataEPortataAllUscita;
    [Test]
    procedure DovrebbeNonVincereConGaronaPrigionieraAllUscita;
    [Test]
    procedure DovrebbePerdereSeGaronaMuore;
  end;

implementation

uses
  DelphiDoom.War.Level.Types, DelphiDoom.War.Campaign.Types, DelphiDoom.War.Campaign.PortMissions,
  DelphiDoom.War.Model.Rescue.Intf, DelphiDoom.War.Model.Types;

const
  MAP_PLAIN = WAR_CAMPAIGN_HUMANS_01 + 8;
  MAP_CAPTIVES = WAR_CAMPAIGN_HUMANS_01 + 12;
  MAP_TOWER = WAR_CAMPAIGN_ORCS_01 + 10;
  MAP_ESCORT = WAR_CAMPAIGN_ORCS_01 + 14;

{ TTestWarMissionGoals }

procedure TTestWarMissionGoals.Setup;
begin
  FRig := TCommandRig.Create;
  FGoals := nil;
end;

procedure TTestWarMissionGoals.TearDown;
begin
  FreeAndNil(FGoals);
  FreeAndNil(FRig);
end;

procedure TTestWarMissionGoals.UseGoalsOf(AMapType: Integer);
var
  LMissions: IWarPortMissions;
  LRules: TWarGoalRules;
begin
  LMissions := TWarPortMissions.Create;
  Assert.IsTrue(LMissions.TryGetGoalRules(AMapType, LRules));
  FreeAndNil(FGoals);
  FGoals := TWarMissionGoals.Create(FRig.Context, LRules);
end;

procedure TTestWarMissionGoals.Remove(ASlot: Integer);
begin
  FRig.World.Entities.RemoveEntityById(FRig.IdOf(ASlot));
end;

procedure TTestWarMissionGoals.MoveToTile(ASlot, AX, AY: Integer);
begin
  FRig.Entity(ASlot)^.Position.X := AX * WAR_MODEL_MEGA_TILE;
  FRig.Entity(ASlot)^.Position.Y := AY * WAR_MODEL_MEGA_TILE;
end;

procedure TTestWarMissionGoals.DovrebbeSollevareEccezioneSeIlContestoManca;
var
  LRules: TWarGoalRules;
begin
  LRules := Default(TWarGoalRules);
  Assert.WillRaise(
    procedure
    begin
      TWarMissionGoals.Create(nil, LRules).Free;
    end, EArgumentNilException);
end;

procedure TTestWarMissionGoals.DovrebbeVincereSoloSenzaUnitaEdEdificiDeiTreNemici;
var
  LFirst: Integer;
  LSecond: Integer;
  LThird: Integer;
begin
  FRig.AddDude(WAR_UNIT_FOOTMAN, 5, 5, 0);
  LFirst := FRig.AddDude(WAR_UNIT_GRUNT, 40, 10, 1);
  LSecond := FRig.AddBuilding(WAR_UNIT_FARM_ORCS, 40, 30, 2);
  LThird := FRig.AddDude(WAR_UNIT_GRUNT, 20, 40, 3);
  UseGoalsOf(MAP_PLAIN);
  Assert.IsTrue(FGoals.Check = wlrNone);
  Remove(LFirst);
  Assert.IsTrue(FGoals.Check = wlrNone, 'restano i giocatori 2 e 3');
  Remove(LThird);
  Assert.IsTrue(FGoals.Check = wlrNone, 'resta un edificio');
  Remove(LSecond);
  Assert.IsTrue(FGoals.Check = wlrWin);
end;

procedure TTestWarMissionGoals.DovrebbeNonContareIlGiocatoreNeutrale;
begin
  FRig.AddDude(WAR_UNIT_FOOTMAN, 5, 5, 0);
  FRig.AddMine(40, 40, 1000);
  UseGoalsOf(MAP_PLAIN);
  Assert.IsTrue(FGoals.Check = wlrWin);
end;

procedure TTestWarMissionGoals.DovrebbePerdereSenzaUnitaDelGiocatore;
begin
  FRig.AddDude(WAR_UNIT_GRUNT, 40, 10, 1);
  UseGoalsOf(MAP_PLAIN);
  Assert.IsTrue(FGoals.Check = wlrLose);
end;

procedure TTestWarMissionGoals.DovrebbeNonVincereConContadiniAncoraPrigionieri;
begin
  FRig.AddDude(WAR_UNIT_FOOTMAN, 5, 5, 0);
  FRig.AddDude(WAR_UNIT_PEASANT, 40, 40, 4);
  UseGoalsOf(MAP_CAPTIVES);
  FGoals.Update;
  Assert.IsTrue(FGoals.Check = wlrNone);
end;

procedure TTestWarMissionGoals.DovrebbeLiberareIContadiniRaggiuntiDalGiocatore;
var
  LFootman: Integer;
  LPeasant: Integer;
begin
  LFootman := FRig.AddDude(WAR_UNIT_FOOTMAN, 5, 5, 0);
  LPeasant := FRig.AddDude(WAR_UNIT_PEASANT, 40, 40, 4);
  UseGoalsOf(MAP_CAPTIVES);
  MoveToTile(LFootman, 38, 40);
  FGoals.Update;
  Assert.AreEqual<Integer>(4, FRig.UnitOf(LPeasant)^.Player, 'a due caselle non e'' raggiunto');
  MoveToTile(LFootman, 39, 40);
  FGoals.Update;
  Assert.AreEqual<Integer>(0, FRig.UnitOf(LPeasant)^.Player);
  Assert.IsTrue(FGoals.Check = wlrWin);
end;

procedure TTestWarMissionGoals.DovrebbeVincereAncheSeIPrigionieriSonoMorti;
var
  LPeasant: Integer;
begin
  FRig.AddDude(WAR_UNIT_FOOTMAN, 5, 5, 0);
  LPeasant := FRig.AddDude(WAR_UNIT_PEASANT, 40, 40, 4);
  UseGoalsOf(MAP_CAPTIVES);
  Remove(LPeasant);
  Assert.IsTrue(FGoals.Check = wlrWin);
end;

procedure TTestWarMissionGoals.DovrebbeLasciareAlNeutraleLaMinieraRaggiunta;
var
  LFootman: Integer;
  LMine: Integer;
begin
  LFootman := FRig.AddDude(WAR_UNIT_FOOTMAN, 5, 5, 0);
  LMine := FRig.AddMine(40, 40, 1000);
  UseGoalsOf(MAP_CAPTIVES);
  MoveToTile(LFootman, 39, 40);
  FGoals.Update;
  Assert.AreEqual<Integer>(4, FRig.UnitOf(LMine)^.Player);
end;

procedure TTestWarMissionGoals.DovrebbeVincereQuandoAlNemicoRestaSoloLaTorre;
var
  LPeasant: Integer;
begin
  FRig.AddDude(WAR_UNIT_GRUNT, 5, 5, 0);
  FRig.AddBuilding(WAR_UNIT_TOWER_HUMANS, 40, 30, 1);
  LPeasant := FRig.AddDude(WAR_UNIT_PEASANT, 20, 40, 1);
  UseGoalsOf(MAP_TOWER);
  Assert.IsTrue(FGoals.Check = wlrNone);
  Remove(LPeasant);
  Assert.IsTrue(FGoals.Check = wlrWin);
end;

procedure TTestWarMissionGoals.DovrebbePerdereSeLaTorreCade;
var
  LTower: Integer;
begin
  FRig.AddDude(WAR_UNIT_GRUNT, 5, 5, 0);
  LTower := FRig.AddBuilding(WAR_UNIT_TOWER_HUMANS, 40, 30, 1);
  UseGoalsOf(MAP_TOWER);
  // a collapsing building has no hit points and is still there
  FRig.UnitOf(LTower)^.Hp := 0;
  Assert.IsTrue(FGoals.Check = wlrLose);
  Remove(LTower);
  Assert.IsTrue(FGoals.Check = wlrLose);
end;

procedure TTestWarMissionGoals.DovrebbeVincereConGaronaLiberataEPortataAllUscita;
var
  LGrunt: Integer;
  LGarona: Integer;
begin
  LGrunt := FRig.AddDude(WAR_UNIT_GRUNT, 5, 5, 0);
  LGarona := FRig.AddDude(WAR_UNIT_GARONA, 53, 8, 4);
  UseGoalsOf(MAP_ESCORT);
  MoveToTile(LGrunt, 52, 8);
  FGoals.Update;
  Assert.AreEqual<Integer>(0, FRig.UnitOf(LGarona)^.Player);
  Assert.IsTrue(FGoals.Check = wlrNone, 'liberata ma lontana');
  MoveToTile(LGarona, 33, 59);
  Assert.IsTrue(FGoals.Check = wlrNone, 'a due caselle');
  MoveToTile(LGarona, 33, 60);
  Assert.IsTrue(FGoals.Check = wlrWin);
end;

procedure TTestWarMissionGoals.DovrebbeNonVincereConGaronaPrigionieraAllUscita;
begin
  FRig.AddDude(WAR_UNIT_GRUNT, 5, 5, 0);
  FRig.AddDude(WAR_UNIT_GARONA, 33, 61, 4);
  UseGoalsOf(MAP_ESCORT);
  Assert.IsTrue(FGoals.Check = wlrNone);
end;

procedure TTestWarMissionGoals.DovrebbePerdereSeGaronaMuore;
var
  LGarona: Integer;
begin
  FRig.AddDude(WAR_UNIT_GRUNT, 5, 5, 0);
  LGarona := FRig.AddDude(WAR_UNIT_GARONA, 53, 8, 4);
  UseGoalsOf(MAP_ESCORT);
  Remove(LGarona);
  Assert.IsTrue(FGoals.Check = wlrLose);
end;

end.
