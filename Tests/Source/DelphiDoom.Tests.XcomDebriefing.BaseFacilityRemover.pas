{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the xcom debriefing library - the removal of a    }
{  facility from a base and the facilities that the lift no longer reaches,    }
{  on a ruleset made here                                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)              }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.Tests.XcomDebriefing.BaseFacilityRemover;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomMod.Ruleset, DelphiDoom.XcomSave.Base,
  DelphiDoom.XcomSave.SavedGame, DelphiDoom.XcomSave.RulesetRules, DelphiDoom.XcomDebriefing.BaseFacilityRemover;

type
  [TestFixture]
  [Category('xcom-debriefing')]
  TTestXcomBaseFacilityRemover = class(TObject)
  strict private
    FRuleset: TXcomRuleset;
    FRules: TXcomRulesetRules;
    FGame: TXcomSavedGame;
    FBase: TXcomBase;
    FRemover: TXcomBaseFacilityRemover;
    function Build(const AType: string; AX, AY: Integer; ABuildTime: Integer = 0): Integer;
    procedure AddProduction(const AName: string; AAmount, AEngineers: Integer);
    procedure AddResearch(AAssigned: Integer);
  public
    /// <summary>A base with a lift at the top left corner</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the remover, the game and the ruleset</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>The engineers of a workshop that is gone leave the production that has too many</summary>
    [Test]
    procedure DovrebbeTogliereGliIngegneriInEccessoDaUnaProduzione;
    /// <summary>When the places are not enough for the first production it is cancelled</summary>
    [Test]
    procedure DovrebbeAnnullareLaProduzioneSeIPostiNonBastano;
    /// <summary>The scientists of a laboratory that is gone leave the project that has too many</summary>
    [Test]
    procedure DovrebbeTogliereGliScienziatiInEccessoDaUnaRicerca;
    /// <summary>The scientists leave more than one project when one is not enough</summary>
    [Test]
    procedure DovrebbeTogliereGliScienziatiDaPiuRicerche;
    /// <summary>The craft that nobody can hold any more leaves the transfers</summary>
    [Test]
    procedure DovrebbeAnnullareIlTrasferimentoDelVelivoloSenzaHangar;
    /// <summary>A craft in production without a hangar is cancelled and its engineers are free</summary>
    [Test]
    procedure DovrebbeAnnullareLaProduzioneDelVelivoloSenzaHangar;
    /// <summary>The items in transit that do not fit the stores are cancelled</summary>
    [Test]
    procedure DovrebbeAnnullareGliOggettiInTransitoSenzaMagazzino;
    /// <summary>The workers in transit that do not fit the quarters are cancelled</summary>
    [Test]
    procedure DovrebbeAnnullareIPersonaleInTransitoSenzaAlloggi;
    /// <summary>The facility that leaves is freed and leaves the list</summary>
    [Test]
    procedure DovrebbeTogliereLaStrutturaDallaBase;
    /// <summary>A facility that no built facility touches is not reached by the lift</summary>
    [Test]
    procedure DovrebbeTrovareLeStruttureNonRaggiunteDalMontacarichi;
    /// <summary>A facility under construction stops the way to the ones behind it</summary>
    [Test]
    procedure DovrebbeFermareIlPassaggioAlleStruttureInCostruzione;
    /// <summary>Without the lift nothing can be said to be disconnected</summary>
    [Test]
    procedure NonDovrebbeTrovareNullaSenzaMontacarichi;
    /// <summary>Taking the lift away disconnects every other facility</summary>
    [Test]
    procedure DovrebbeScollegareTuttoSeSiTogliLoMontacarichi;
    /// <summary>The disconnected facilities are destroyed, the last first</summary>
    [Test]
    procedure DovrebbeDistruggereLeStruttureScollegate;
  end;

implementation

uses
  System.Types, DelphiDoom.Yaml.Factory, DelphiDoom.XcomMod.Types, DelphiDoom.XcomMod.ModOffsets,
  DelphiDoom.XcomMod.RuleBaseFacility, DelphiDoom.XcomSave.BaseFacility, DelphiDoom.XcomSave.Production,
  DelphiDoom.XcomSave.ResearchProject, DelphiDoom.XcomSave.Transfer, DelphiDoom.XcomSave.Craft;

type
  /// <summary>The sizes of the shared sets that a ruleset asks for (none of the rules of the test uses them)</summary>
  TRemoverShared = class(TInterfacedObject, IXcomSharedResources)
  public
    function MaxSharedSounds(const ASet: string): Integer;
    function MaxSharedFrames(const ASet: string): Integer;
  end;

const
  RULES =
    'facilities: [' +
    '{type: STR_LIFT, lift: true, size: 1, buildTime: 1}, ' +
    '{type: STR_WORKSHOP, size: 1, buildTime: 1, workshops: 10}, ' +
    '{type: STR_LAB, size: 1, buildTime: 1, labs: 5}, ' +
    '{type: STR_STORE, size: 1, buildTime: 1, storage: 50}, ' +
    '{type: STR_QUARTERS, size: 1, buildTime: 1, personnel: 20}, ' +
    '{type: STR_HANGAR, size: 1, buildTime: 1, crafts: 1}], ' +
    'items: [{type: STR_METAL, size: 0.1}], ' +
    'crafts: [{type: STR_BOAT}], ' +
    'research: [{name: STR_FIRST, cost: 100}, {name: STR_SECOND, cost: 100}], ' +
    'manufacture: [{name: STR_WIDGET, space: 3, time: 10, cost: 100}, ' +
    '{name: STR_NEW_BOAT, category: STR_CRAFT, space: 1, time: 10, cost: 100, producedItems: {STR_BOAT: 1}}]';

{ TRemoverShared }

function TRemoverShared.MaxSharedSounds(const ASet: string): Integer;
begin
  Result := 20;
end;

function TRemoverShared.MaxSharedFrames(const ASet: string): Integer;
begin
  Result := 100;
end;

{ TTestXcomBaseFacilityRemover }

procedure TTestXcomBaseFacilityRemover.Setup;
begin
  FRuleset := TXcomRuleset.Create(TRemoverShared.Create);
  FRuleset.SetMods(TArray<TXcomModData>.Create(TXcomModData.Make('master', 0, 1000)), 0);
  FRuleset.LoadFile(TYamlFactory.CreateParser.Load(TEncoding.UTF8.GetBytes('{' + RULES + '}')));
  FRules := TXcomRulesetRules.Create(FRuleset);
  FGame := TXcomSavedGame.Create;
  FBase := TXcomBase.Create;
  FGame.Bases.Add(FBase);
  FRemover := TXcomBaseFacilityRemover.Create(FRuleset);
  Build('STR_LIFT', 0, 0);
end;

procedure TTestXcomBaseFacilityRemover.TearDown;
begin
  FRemover.Free;
  FGame.Free;
  FRules.Free;
  FRuleset.Free;
end;

function TTestXcomBaseFacilityRemover.Build(const AType: string; AX, AY, ABuildTime: Integer): Integer;
var
  LFacility: TXcomBaseFacility;
begin
  LFacility := TXcomBaseFacility.Create(FRules.Facility(AType));
  LFacility.X := AX;
  LFacility.Y := AY;
  LFacility.BuildTime := ABuildTime;
  FBase.Facilities.Add(LFacility);
  Result := FBase.Facilities.Count - 1;
end;

procedure TTestXcomBaseFacilityRemover.AddProduction(const AName: string; AAmount, AEngineers: Integer);
var
  LProduction: TXcomProduction;
begin
  LProduction := TXcomProduction.Create(FRuleset.Manufacture.Find(AName), AAmount);
  LProduction.AssignedEngineers := AEngineers;
  FBase.Productions.Add(LProduction);
end;

procedure TTestXcomBaseFacilityRemover.AddResearch(AAssigned: Integer);
var
  LProject: TXcomResearchProject;
begin
  if FBase.Research.Count = 0 then
    LProject := TXcomResearchProject.Create(FRuleset.Research.Find('STR_FIRST'), 100)
  else
    LProject := TXcomResearchProject.Create(FRuleset.Research.Find('STR_SECOND'), 100);
  LProject.Assigned := AAssigned;
  FBase.Research.Add(LProject);
end;

procedure TTestXcomBaseFacilityRemover.DovrebbeTogliereGliIngegneriInEccessoDaUnaProduzione;
var
  LIndex: Integer;
begin
  Build('STR_WORKSHOP', 1, 0);
  LIndex := Build('STR_WORKSHOP', 2, 0);
  AddProduction('STR_WIDGET', 1, 15);
  FRemover.DestroyFacility(FBase, LIndex);
  // 20 places, 18 used: 8 of the engineers have no place after the workshop is gone
  Assert.AreEqual(7, FBase.Productions[0].AssignedEngineers);
  Assert.AreEqual(8, FBase.Engineers);
end;

procedure TTestXcomBaseFacilityRemover.DovrebbeAnnullareLaProduzioneSeIPostiNonBastano;
var
  LIndex: Integer;
begin
  LIndex := Build('STR_WORKSHOP', 1, 0);
  AddProduction('STR_WIDGET', 1, 8);
  FRemover.DestroyFacility(FBase, LIndex);
  Assert.AreEqual(0, Integer(FBase.Productions.Count));
  Assert.AreEqual(8, FBase.Engineers);
end;

procedure TTestXcomBaseFacilityRemover.DovrebbeTogliereGliScienziatiInEccessoDaUnaRicerca;
var
  LIndex: Integer;
begin
  Build('STR_LAB', 1, 0);
  LIndex := Build('STR_LAB', 2, 0);
  AddResearch(8);
  FRemover.DestroyFacility(FBase, LIndex);
  Assert.AreEqual(5, FBase.Research[0].Assigned);
  Assert.AreEqual(3, FBase.Scientists);
end;

procedure TTestXcomBaseFacilityRemover.DovrebbeTogliereGliScienziatiDaPiuRicerche;
var
  LIndex: Integer;
begin
  LIndex := Build('STR_LAB', 1, 0);
  AddResearch(3);
  AddResearch(4);
  FRemover.DestroyFacility(FBase, LIndex);
  Assert.AreEqual(0, FBase.Research[0].Assigned);
  Assert.AreEqual(0, FBase.Research[1].Assigned);
  Assert.AreEqual(7, FBase.Scientists);
end;

procedure TTestXcomBaseFacilityRemover.DovrebbeAnnullareIlTrasferimentoDelVelivoloSenzaHangar;
var
  LIndex: Integer;
  LTransfer: TXcomTransfer;
begin
  LIndex := Build('STR_HANGAR', 1, 0);
  LTransfer := TXcomTransfer.Create(5);
  LTransfer.Craft := TXcomCraft.Create(FRuleset.Crafts.Find('STR_BOAT'), FBase, 1);
  FBase.Transfers.Add(LTransfer);
  FRemover.DestroyFacility(FBase, LIndex);
  Assert.AreEqual(0, Integer(FBase.Transfers.Count));
end;

procedure TTestXcomBaseFacilityRemover.DovrebbeAnnullareLaProduzioneDelVelivoloSenzaHangar;
var
  LIndex: Integer;
begin
  LIndex := Build('STR_HANGAR', 1, 0);
  AddProduction('STR_NEW_BOAT', 1, 6);
  FRemover.DestroyFacility(FBase, LIndex);
  Assert.AreEqual(0, Integer(FBase.Productions.Count));
  Assert.AreEqual(6, FBase.Engineers);
end;

procedure TTestXcomBaseFacilityRemover.DovrebbeAnnullareGliOggettiInTransitoSenzaMagazzino;
var
  LIndex: Integer;
  LTransfer: TXcomTransfer;
begin
  LIndex := Build('STR_STORE', 1, 0);
  LTransfer := TXcomTransfer.Create(5);
  LTransfer.SetItems('STR_METAL', 1000);
  FBase.Transfers.Add(LTransfer);
  FRemover.DestroyFacility(FBase, LIndex);
  Assert.AreEqual(0, Integer(FBase.Transfers.Count));
end;

procedure TTestXcomBaseFacilityRemover.DovrebbeAnnullareIPersonaleInTransitoSenzaAlloggi;
var
  LIndex: Integer;
  LTransfer: TXcomTransfer;
begin
  LIndex := Build('STR_QUARTERS', 1, 0);
  FBase.Engineers := 15;
  LTransfer := TXcomTransfer.Create(5);
  LTransfer.Engineers := 10;
  FBase.Transfers.Add(LTransfer);
  FRemover.DestroyFacility(FBase, LIndex);
  Assert.AreEqual(0, Integer(FBase.Transfers.Count));
end;

procedure TTestXcomBaseFacilityRemover.DovrebbeTogliereLaStrutturaDallaBase;
var
  LIndex: Integer;
begin
  LIndex := Build('STR_STORE', 1, 0);
  FRemover.DestroyFacility(FBase, LIndex);
  Assert.AreEqual(1, Integer(FBase.Facilities.Count), 'only the lift is left');
end;

procedure TTestXcomBaseFacilityRemover.DovrebbeTrovareLeStruttureNonRaggiunteDalMontacarichi;
var
  LFound: TArray<Integer>;
begin
  Build('STR_QUARTERS', 1, 0);
  Build('STR_STORE', 5, 5);
  LFound := FRemover.DisconnectedFacilities(FBase);
  Assert.AreEqual(1, Integer(Length(LFound)));
  Assert.AreEqual(2, LFound[0]);
end;

procedure TTestXcomBaseFacilityRemover.DovrebbeFermareIlPassaggioAlleStruttureInCostruzione;
var
  LFound: TArray<Integer>;
begin
  Build('STR_WORKSHOP', 1, 0, 5);
  Build('STR_QUARTERS', 2, 0);
  LFound := FRemover.DisconnectedFacilities(FBase);
  Assert.AreEqual(1, Integer(Length(LFound)));
  Assert.AreEqual(2, LFound[0]);
end;

procedure TTestXcomBaseFacilityRemover.NonDovrebbeTrovareNullaSenzaMontacarichi;
var
  LEmpty: TXcomBase;
  LRemover: TXcomBaseFacilityRemover;
begin
  LEmpty := TXcomBase.Create;
  FGame.Bases.Add(LEmpty);
  LEmpty.Facilities.Add(TXcomBaseFacility.Create(FRules.Facility('STR_STORE')));
  LEmpty.Facilities[0].X := 3;
  LEmpty.Facilities[0].Y := 3;
  LRemover := TXcomBaseFacilityRemover.Create(FRuleset);
  try
    Assert.AreEqual(0, Integer(Length(LRemover.DisconnectedFacilities(LEmpty))));
  finally
    LRemover.Free;
  end;
end;

procedure TTestXcomBaseFacilityRemover.DovrebbeScollegareTuttoSeSiTogliLoMontacarichi;
var
  LFound: TArray<Integer>;
begin
  Build('STR_QUARTERS', 1, 0);
  Build('STR_STORE', 2, 0);
  LFound := FRemover.DisconnectedFacilities(FBase, FBase.Facilities[0]);
  Assert.AreEqual(2, Integer(Length(LFound)));
  Assert.AreEqual(1, LFound[0]);
  Assert.AreEqual(2, LFound[1]);
end;

procedure TTestXcomBaseFacilityRemover.DovrebbeDistruggereLeStruttureScollegate;
begin
  Build('STR_QUARTERS', 1, 0);
  Build('STR_STORE', 5, 5);
  FRemover.DestroyDisconnectedFacilities(FBase);
  Assert.AreEqual(2, Integer(FBase.Facilities.Count));
  Assert.AreEqual('STR_QUARTERS', FBase.Facilities[1].Rules.FacilityType);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomBaseFacilityRemover);

end.