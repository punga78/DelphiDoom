{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - rules of missions the port adds      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.PortMissions;

interface

uses
  DUnitX.TestFramework;

type
  /// <summary>TWarPortMissions: the rescue of Lothar is for the human mission 4 and no other map (issue 253)</summary>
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
  end;

implementation

uses
  System.SysUtils, DelphiDoom.War.Level.Types, DelphiDoom.War.Campaign.Types, DelphiDoom.War.Campaign.Intf,
  DelphiDoom.War.Campaign.Catalog, DelphiDoom.War.Campaign.PortMissions, DelphiDoom.War.Model.Rescue.Types,
  DelphiDoom.War.Model.Rescue.Intf;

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

end.
