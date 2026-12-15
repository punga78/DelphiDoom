{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - rules of missions the port adds      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.PortMissions;

{$I DelphiDoom.War.inc}

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>TWarPortMissions: which campaign maps have which rule of the port (issue 253)</summary>
  [TestFixture]
  [Category('war')]
  TTestWarPortMissions = class(TObject)
  public
    [Test]
    procedure DovrebbeDareLeRegoleDiWar1gusPerLaMissioneQuattroDegliUmani;
    [Test]
    procedure DovrebbeDareFalsoPerOgniAltraMappa;
    [Test]
    procedure DovrebbeLasciareLaTabellaDelCSenzaRegolaPerLaMissioneQuattro;
    [Test]
    procedure DovrebbeDareObiettiviAOgniMappaSenzaRegolaDelC;
    [Test]
    procedure DovrebbeDareGliObiettiviParticolari;
    [Test]
    procedure DovrebbeAlternareLeRazzeDelleMappeDellaCampagna;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.War.Level.Types, DelphiDoom.War.Campaign.Types, DelphiDoom.War.Campaign.Intf,
  DelphiDoom.War.Campaign.Catalog, DelphiDoom.War.Campaign.PortMissions, DelphiDoom.War.Model.Rescue.Types,
  DelphiDoom.War.Model.Rescue.Intf, DelphiDoom.War.Model.MissionGoals.Types;

{ TTestWarPortMissions }

procedure TTestWarPortMissions.DovrebbeDareLeRegoleDiWar1gusPerLaMissioneQuattroDegliUmani;
var
  LMissions: IWarPortMissions;
  LRules: TWarRescueRules;
begin
  LMissions := TWarPortMissions.Create;
  Assert.IsTrue(LMissions.TryGetRescueRules(123, LRules));
  Assert.AreEqual<Integer>(4, LRules.WoundedPlayer);
  Assert.AreEqual<Integer>(0, LRules.RescuePlayer);
  Assert.AreEqual<Integer>(WAR_UNIT_WOUNDED, LRules.WoundedType);
  Assert.AreEqual<Integer>(WAR_UNIT_LOTHAR, LRules.LotharType);
  Assert.AreEqual<Integer>(WAR_UNIT_FOOTMAN, LRules.HealedType);
  Assert.AreEqual<Integer>(5, LRules.StartHp);
  Assert.AreEqual<Integer>(20, LRules.HealedAboveHp);
  Assert.AreEqual<Integer>(54, LRules.ExitTileX);
  Assert.AreEqual<Integer>(2, LRules.ExitTileY);
end;

procedure TTestWarPortMissions.DovrebbeDareFalsoPerOgniAltraMappa;
var
  LMissions: IWarPortMissions;
  LRules: TWarRescueRules;
  LMapType: Integer;
begin
  LMissions := TWarPortMissions.Create;
  for LMapType := 100 to 150 do
    if LMapType <> WAR_CAMPAIGN_HUMANS_04 then
      Assert.IsFalse(LMissions.TryGetRescueRules(LMapType, LRules), 'mappa ' + IntToStr(LMapType));
  Assert.IsFalse(LMissions.TryGetRescueRules(-1, LRules));
end;

procedure TTestWarPortMissions.DovrebbeLasciareLaTabellaDelCSenzaRegolaPerLaMissioneQuattro;
var
  LCampaigns: IWarCampaigns;
begin
  // the table is the one of the C (its golden says the map has no function of objectives): the rule is next to it
  LCampaigns := TWarCampaigns.Create;
  Assert.IsTrue(LCampaigns.GetData(WAR_CAMPAIGN_HUMANS_04).Rule = worNone);
end;

procedure TTestWarPortMissions.DovrebbeDareObiettiviAOgniMappaSenzaRegolaDelC;
var
  LMissions: IWarPortMissions;
  LCampaigns: IWarCampaigns;
  LRules: TWarGoalRules;
  LRescue: TWarRescueRules;
  LMapType: Integer;
  LRuled: Boolean;
begin
  // a map of the campaign has one and only one rule: the one of the table of the C, the rescue or the goals
  LMissions := TWarPortMissions.Create;
  LCampaigns := TWarCampaigns.Create;
  for LMapType := WAR_CAMPAIGN_HUMANS_01 to WAR_CAMPAIGN_ORCS_12 do
  begin
    LRuled := (LCampaigns.GetData(LMapType).Rule <> worNone) or LMissions.TryGetRescueRules(LMapType, LRescue);
    Assert.AreEqual<Boolean>(not LRuled, LMissions.TryGetGoalRules(LMapType, LRules), 'mappa ' + IntToStr(LMapType));
  end;
  Assert.IsFalse(LMissions.TryGetGoalRules(WAR_CAMPAIGN_CUSTOM, LRules));
  Assert.IsFalse(LMissions.TryGetGoalRules(WAR_CAMPAIGN_HUMANS_01 - 1, LRules));
end;

procedure TTestWarPortMissions.DovrebbeDareGliObiettiviParticolari;
var
  LMissions: IWarPortMissions;
  LRules: TWarGoalRules;
begin
  LMissions := TWarPortMissions.Create;
  Assert.IsTrue(LMissions.TryGetGoalRules(121, LRules));
  Assert.IsTrue(LRules.Kind = wgkNoOpponents);
  Assert.AreEqual<Integer>(0, LRules.RescueDistance);
  Assert.IsTrue(LMissions.TryGetGoalRules(129, LRules));
  Assert.IsTrue(LRules.Kind = wgkNoOpponentsNorCaptives);
  Assert.AreEqual<Integer>(WAR_UNIT_PEASANT, LRules.CaptiveType);
  Assert.IsTrue(LMissions.TryGetGoalRules(128, LRules));
  Assert.IsTrue(LRules.Kind = wgkOnlyBuildingLeft);
  Assert.AreEqual<Integer>(WAR_UNIT_TOWER_HUMANS, LRules.KeptType);
  Assert.IsTrue(LMissions.TryGetGoalRules(132, LRules));
  Assert.IsTrue(LRules.Kind = wgkEscort);
  Assert.AreEqual<Integer>(WAR_UNIT_GARONA, LRules.CaptiveType);
  Assert.AreEqual<Integer>(33, LRules.ExitTileX);
  Assert.AreEqual<Integer>(61, LRules.ExitTileY);
end;

procedure TTestWarPortMissions.DovrebbeAlternareLeRazzeDelleMappeDellaCampagna;
var
  LMissions: IWarPortMissions;
  LRace: TWarRace;
begin
  LMissions := TWarPortMissions.Create;
  Assert.IsTrue(LMissions.TryGetPlayerRace(127, LRace));
  Assert.IsTrue(LRace = wraHumans);
  Assert.IsTrue(LMissions.TryGetPlayerRace(130, LRace));
  Assert.IsTrue(LRace = wraOrcs);
  Assert.IsFalse(LMissions.TryGetPlayerRace(WAR_CAMPAIGN_CUSTOM, LRace));
end;

end.
