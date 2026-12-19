{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the kill statistics of a unit (name or type, rank  }
{  and race of the victim by faction) on units made by hand                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomBattle.KillStatistics;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DUnitX.TestFramework, DelphiDoom.Yaml.Types, DelphiDoom.Yaml.Intf,
  DelphiDoom.Yaml.Factory, DelphiDoom.XcomMod.Random, DelphiDoom.XcomMod.Armor, DelphiDoom.XcomMod.RuleUnit,
  DelphiDoom.XcomMod.ModOffsets, DelphiDoom.XcomMod.RulesetSettings, DelphiDoom.XcomMod.UnitStats,
  DelphiDoom.XcomMod.Types, DelphiDoom.XcomSave.BattleUnitKills,
  DelphiDoom.XcomBattle.Types, DelphiDoom.XcomBattle.Intf, DelphiDoom.XcomBattle.Context, DelphiDoom.XcomBattle.Model,
  DelphiDoom.XcomBattle.Services.Intf, DelphiDoom.XcomBattle.KillStatistics;

type
  [TestFixture]
  [Category('xcom-battle')]
  TTestXcomKillStatistics = class
  strict private
    FArmors: TObjectList<TXcomArmor>;
    FUnitRules: TObjectList<TXcomRuleUnit>;
    FUnits: TObjectList<TXcomBattleUnit>;
    FKills: TObjectList<TXcomBattleUnitKills>;
    FOffsets: TXcomModOffsets;
    function Yaml(const AText: string): IYamlNode;
    /// <summary>A unit of the original faction; the rules have the rank and the race given (empty: none)</summary>
    function MakeUnit(AOriginalFaction: Integer; const ARank, ARace: string): TXcomBattleUnit;
    function NewKill: TXcomBattleUnitKills;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnaUnitaDeiGiocatoreSenzaGradoENazioneDovrebbeEssereUnVeicolo;
    [Test]
    procedure UnaUnitaDeiGiocatoreDovrebbeDareIlGradoELaRazzaDelleRegole;
    [Test]
    procedure UnNemicoSenzaGradoENazioneDovrebbeAvereIValoriDiRiserva;
    [Test]
    procedure UnNemicoDovrebbeDareIlGradoELaRazzaDelleRegole;
    [Test]
    procedure UnCivileSenzaGradoENazioneDovrebbeAvereIValoriDiRiserva;
    [Test]
    procedure UnCivileDovrebbeDareIlGradoELaRazzaDelleRegole;
    [Test]
    procedure UnaFazioneSconosciutaDovrebbeDareValoriSconosciuti;
    [Test]
    procedure LaCopiaDovrebbeAvereTuttiICampiDellOriginale;
  end;

implementation

type
  /// <summary>The sizes of the shared sets that the rules ask for</summary>
  TKillSharedResources = class(TInterfacedObject, IXcomSharedResources)
  public
    function MaxSharedSounds(const ASet: string): Integer;
    function MaxSharedFrames(const ASet: string): Integer;
  end;

function TKillSharedResources.MaxSharedSounds(const ASet: string): Integer;
begin
  Result := 20;
end;

function TKillSharedResources.MaxSharedFrames(const ASet: string): Integer;
begin
  Result := 30;
end;

function TTestXcomKillStatistics.Yaml(const AText: string): IYamlNode;
begin
  Result := TYamlFactory.CreateParser.Load(YamlStringToText(AText));
end;

procedure TTestXcomKillStatistics.Setup;
begin
  FArmors := TObjectList<TXcomArmor>.Create(True);
  FUnitRules := TObjectList<TXcomRuleUnit>.Create(True);
  FUnits := TObjectList<TXcomBattleUnit>.Create(True);
  FKills := TObjectList<TXcomBattleUnitKills>.Create(True);
  FOffsets := TXcomModOffsets.Create([TXcomModData.Make('master', 0, 1000)], 0, TKillSharedResources.Create);
end;

procedure TTestXcomKillStatistics.TearDown;
begin
  FreeAndNil(FKills);
  FreeAndNil(FUnits);
  FreeAndNil(FUnitRules);
  FreeAndNil(FArmors);
  FreeAndNil(FOffsets);
end;

function TTestXcomKillStatistics.NewKill: TXcomBattleUnitKills;
begin
  Result := TXcomBattleUnitKills.Create;
  FKills.Add(Result);
end;

function TTestXcomKillStatistics.MakeUnit(AOriginalFaction: Integer; const ARank, ARace: string): TXcomBattleUnit;
var
  LArmor: TXcomArmor;
  LRules: TXcomRuleUnit;
  LAdjustment: TXcomStatAdjustment;
  LText: string;
  LContext: IXcomBattleContext;
begin
  LArmor := TXcomArmor.Create('STR_TEST_ARMOR');
  LArmor.Load(Yaml('{type: A, frontArmor: 20, sideArmor: 15, rearArmor: 10, underArmor: 5, size: 1, weight: 10, ' +
    'deathFrames: 3, loftempsSet: [1], damageModifier: [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, ' +
    '1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0], stats: {tu: 0}}'));
  FArmors.Add(LArmor);
  LText := '{type: U, standHeight: 22, kneelHeight: 14, floatHeight: 0, value: 5, energyRecovery: 12, ' +
    'stats: {tu: 50, stamina: 60, health: 40, bravery: 30, reactions: 55, firing: 60, throwing: 50, strength: 30, ' +
    'psiStrength: 0, psiSkill: 0, melee: 40}';
  if ARank <> '' then
    LText := LText + ', rank: ' + ARank;
  if ARace <> '' then
    LText := LText + ', race: ' + ARace;
  LText := LText + '}';
  LRules := TXcomRuleUnit.Create('STR_TEST_UNIT');
  LRules.Load(Yaml(LText), FOffsets);
  FUnitRules.Add(LRules);
  FillChar(LAdjustment, SizeOf(LAdjustment), 0);
  LAdjustment.AimAndArmorMultiplier := 1.0;
  LContext := TXcomBattleContext.Create(TXcomRandom.Create(1));
  Result := TXcomBattleUnit.Create(LContext, LRules, FACTION_PLAYER, 1, LArmor,
    LAdjustment, 0);
  FUnits.Add(Result);
  Result.Load(Yaml(Format('{originalFaction: %d}', [AOriginalFaction])));
end;

procedure TTestXcomKillStatistics.UnaUnitaDeiGiocatoreSenzaGradoENazioneDovrebbeEssereUnVeicolo;
var
  LKill: TXcomBattleUnitKills;
begin
  LKill := NewKill;
  TXcomKillStatistics.Fill(LKill, MakeUnit(FACTION_PLAYER, '', ''));
  Assert.AreEqual('U', LKill.UnitType);
  Assert.AreEqual('', LKill.Name);
  Assert.AreEqual('STR_HWPS', LKill.Rank);
  Assert.AreEqual('STR_FRIENDLY', LKill.Race);
end;

procedure TTestXcomKillStatistics.UnaUnitaDeiGiocatoreDovrebbeDareIlGradoELaRazzaDelleRegole;
var
  LKill: TXcomBattleUnitKills;
begin
  LKill := NewKill;
  TXcomKillStatistics.Fill(LKill, MakeUnit(FACTION_PLAYER, 'STR_MEDIC', 'STR_AQUATOID'));
  Assert.AreEqual('STR_MEDIC', LKill.Rank);
  Assert.AreEqual('STR_AQUATOID', LKill.Race);
end;

procedure TTestXcomKillStatistics.UnNemicoSenzaGradoENazioneDovrebbeAvereIValoriDiRiserva;
var
  LKill: TXcomBattleUnitKills;
begin
  LKill := NewKill;
  TXcomKillStatistics.Fill(LKill, MakeUnit(FACTION_HOSTILE, '', ''));
  Assert.AreEqual('STR_LIVE_SOLDIER', LKill.Rank);
  Assert.AreEqual('STR_HOSTILE', LKill.Race);
end;

procedure TTestXcomKillStatistics.UnNemicoDovrebbeDareIlGradoELaRazzaDelleRegole;
var
  LKill: TXcomBattleUnitKills;
begin
  LKill := NewKill;
  TXcomKillStatistics.Fill(LKill, MakeUnit(FACTION_HOSTILE, 'STR_LIVE_COMMANDER', 'STR_SECTOID'));
  Assert.AreEqual('STR_LIVE_COMMANDER', LKill.Rank);
  Assert.AreEqual('STR_SECTOID', LKill.Race);
end;

procedure TTestXcomKillStatistics.UnCivileSenzaGradoENazioneDovrebbeAvereIValoriDiRiserva;
var
  LKill: TXcomBattleUnitKills;
begin
  LKill := NewKill;
  TXcomKillStatistics.Fill(LKill, MakeUnit(FACTION_NEUTRAL, '', ''));
  Assert.AreEqual('STR_CIVILIAN', LKill.Rank);
  Assert.AreEqual('STR_NEUTRAL', LKill.Race);
end;

procedure TTestXcomKillStatistics.UnCivileDovrebbeDareIlGradoELaRazzaDelleRegole;
var
  LKill: TXcomBattleUnitKills;
begin
  LKill := NewKill;
  TXcomKillStatistics.Fill(LKill, MakeUnit(FACTION_NEUTRAL, 'STR_SCIENTIST', 'STR_HUMAN'));
  Assert.AreEqual('STR_SCIENTIST', LKill.Rank);
  Assert.AreEqual('STR_HUMAN', LKill.Race);
end;

procedure TTestXcomKillStatistics.UnaFazioneSconosciutaDovrebbeDareValoriSconosciuti;
var
  LKill: TXcomBattleUnitKills;
begin
  LKill := NewKill;
  TXcomKillStatistics.Fill(LKill, MakeUnit(9, 'STR_MEDIC', 'STR_HUMAN'));
  Assert.AreEqual('STR_UNKNOWN', LKill.Rank);
  Assert.AreEqual('STR_UNKNOWN', LKill.Race);
end;

procedure TTestXcomKillStatistics.LaCopiaDovrebbeAvereTuttiICampiDellOriginale;
var
  LSource: TXcomBattleUnitKills;
  LCopy: TXcomBattleUnitKills;
begin
  LSource := NewKill;
  LSource.Name := 'Rossi';
  LSource.UnitType := 'STR_SOLDIER';
  LSource.Rank := 'STR_CAPTAIN';
  LSource.Race := 'STR_HUMAN';
  LSource.Weapon := 'STR_RIFLE';
  LSource.WeaponAmmo := 'STR_RIFLE_CLIP';
  LSource.Faction := 1;
  LSource.Status := 2;
  LSource.Mission := 3;
  LSource.Turn := 4;
  LSource.Id := 5;
  LSource.Side := 6;
  LSource.BodyPart := 7;
  LCopy := TXcomKillStatistics.Copy(LSource);
  FKills.Add(LCopy);
  Assert.AreNotSame(LSource, LCopy);
  Assert.AreEqual('Rossi', LCopy.Name);
  Assert.AreEqual('STR_SOLDIER', LCopy.UnitType);
  Assert.AreEqual('STR_CAPTAIN', LCopy.Rank);
  Assert.AreEqual('STR_HUMAN', LCopy.Race);
  Assert.AreEqual('STR_RIFLE', LCopy.Weapon);
  Assert.AreEqual('STR_RIFLE_CLIP', LCopy.WeaponAmmo);
  Assert.AreEqual(1, LCopy.Faction);
  Assert.AreEqual(2, LCopy.Status);
  Assert.AreEqual(3, LCopy.Mission);
  Assert.AreEqual(4, LCopy.Turn);
  Assert.AreEqual(5, LCopy.Id);
  Assert.AreEqual(6, LCopy.Side);
  Assert.AreEqual(7, LCopy.BodyPart);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomKillStatistics);

end.
