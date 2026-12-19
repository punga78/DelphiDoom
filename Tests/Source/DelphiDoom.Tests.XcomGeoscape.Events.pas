{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the settings and of the summary of the events of  }
{  the geoscape (issue 214, with the fake game of the engine tests)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomGeoscape.Events;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomEngine.State, DelphiDoom.XcomSave.Craft,
  DelphiDoom.XcomMod.RuleCraft, DelphiDoom.XcomStrategy.Events.Intf, DelphiDoom.XcomGeoscape.Control.Intf,
  DelphiDoom.XcomGeoscape.GeoscapeAware.Intf,
  DelphiDoom.XcomGeoscape.Events.Types, DelphiDoom.XcomGeoscape.Events.Intf, DelphiDoom.XcomGeoscape.PopupEvents,
  DelphiDoom.Tests.XcomEngine.World, DelphiDoom.Tests.XcomGeoscape.Popups;

type
  [TestFixture]
  [Category('xcom-geoscape')]
  TTestXcomGeoscapeEvents = class
  strict private
    FWorld: TTestWorld;
    FControl: TFakeControl;
    FControlRef: IXcomGeoscapeControl;
    FEvents: TXcomPopupGeoscapeEvents;
    FListener: IXcomGeoscapeEvents;
    FRules: TXcomRuleCraft;
    FCraft: TXcomCraft;
    procedure UsePolicy;
    function SummaryKey: Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebberoEssereTutteSpenteSenzaNullaNelFile;
    [Test]
    procedure DovrebbeAccendereUnaRigaSenzaToccareLeAltre;
    [Test]
    procedure UnaRigaCheNonCEDovrebbeSollevare;
    [Test]
    procedure IlRegistroDovrebbeDareIPiuNuoviPerPrimiESvuotarsi;
    [Test]
    procedure IlRegistroPienoDovrebbeDimenticareIPiuVecchi;
    [Test]
    procedure SenzaScelteDovrebbeFermarsiOgniEvento;
    [Test]
    procedure UnEventoEsclusoNonDovrebbeAprireNulla;
    [Test]
    procedure IlRiepilogoDovrebbeTenereGliEventiAncheSeFermanoIlTempo;
    [Test]
    procedure SenzaRiepilogoNonDovrebbeRestareNulla;
    [Test]
    procedure UnEventoCheChiedeUnaDecisioneDovrebbeAprireSempre;
    [Test]
    procedure IlTastoDovrebbeDareLaSchermataSoloColRiepilogoAcceso;
    [Test]
    procedure LaSimulazioneDovrebbeInoltrareIlRiepilogo;
  end;

implementation

uses
  DelphiDoom.XcomEngine.ExtraOptions.Intf, DelphiDoom.XcomGeoscape.EventJournal,
  DelphiDoom.XcomGeoscape.EventOptions, DelphiDoom.XcomGeoscape.EventPolicy, DelphiDoom.XcomGeoscape.EventRows,
  DelphiDoom.XcomGeoscape.EventSummaryState, DelphiDoom.XcomGeoscape.PopupSimulation,
  DelphiDoom.XcomGeoscape.LowFuelState, DelphiDoom.XcomGeoscape.DogfightErrorState;

procedure TTestXcomGeoscapeEvents.Setup;
begin
  FWorld := TTestWorld.Create;
  FControl := TFakeControl.Create;
  FControlRef := FControl;
  FEvents := TXcomPopupGeoscapeEvents.Create(FWorld.Game);
  FListener := FEvents;
  FEvents.AttachGeoscape(FControlRef);
  FRules := TXcomRuleCraft.Create('STR_TRITON');
  FCraft := TXcomCraft.Create(FRules, nil, 1);
end;

procedure TTestXcomGeoscapeEvents.TearDown;
begin
  FListener := nil;
  FControlRef := nil;
  FreeAndNil(FCraft);
  FreeAndNil(FRules);
  FreeAndNil(FWorld);
end;

procedure TTestXcomGeoscapeEvents.UsePolicy;
begin
  FEvents.Policy := TXcomGeoEventPolicy.Create(FWorld.Game.Options);
end;

function TTestXcomGeoscapeEvents.SummaryKey: Integer;
begin
  Result := TXcomGeoEventOptions.DEFAULT_SUMMARY_KEY;
end;

procedure TTestXcomGeoscapeEvents.DovrebberoEssereTutteSpenteSenzaNullaNelFile;
var
  LRows: IXcomExtraOptions;
  LIndex: Integer;
  LBefore: Integer;
begin
  LBefore := Integer(FWorld.Game.Options.UnknownOptions.Count);
  LRows := TXcomGeoEventRows.Create(FWorld.Game.Options);
  Assert.AreEqual(Ord(High(TXcomGeoEventKind)) + 2, LRows.Count);
  for LIndex := 0 to LRows.Count - 1 do
    Assert.IsFalse(LRows.IsOn(LIndex), LRows.Title(LIndex));
  Assert.AreEqual(LBefore, Integer(FWorld.Game.Options.UnknownOptions.Count), 'reading writes nothing');
end;

procedure TTestXcomGeoscapeEvents.DovrebbeAccendereUnaRigaSenzaToccareLeAltre;
var
  LRows: IXcomExtraOptions;
begin
  LRows := TXcomGeoEventRows.Create(FWorld.Game.Options);
  LRows.SetOn(Ord(gekLowFuel), True);
  Assert.IsTrue(TXcomGeoEventOptions.RunsOn(FWorld.Game.Options, gekLowFuel));
  Assert.IsFalse(TXcomGeoEventOptions.RunsOn(FWorld.Game.Options, gekUfoLost));
  Assert.IsFalse(TXcomGeoEventOptions.Summary(FWorld.Game.Options));
  LRows.SetOn(LRows.Count - 1, True);
  Assert.IsTrue(TXcomGeoEventOptions.Summary(FWorld.Game.Options));
end;

procedure TTestXcomGeoscapeEvents.UnaRigaCheNonCEDovrebbeSollevare;
var
  LRows: IXcomExtraOptions;
begin
  LRows := TXcomGeoEventRows.Create(FWorld.Game.Options);
  Assert.WillRaise(
    procedure
    begin
      LRows.IsOn(LRows.Count);
    end, EArgumentOutOfRangeException);
end;

procedure TTestXcomGeoscapeEvents.IlRegistroDovrebbeDareIPiuNuoviPerPrimiESvuotarsi;
var
  LJournal: TXcomGeoEventJournal;
  LEntry: TXcomGeoEventEntry;
  LAll: TArray<TXcomGeoEventEntry>;
begin
  LJournal := TXcomGeoEventJournal.Create;
  try
    LEntry := Default(TXcomGeoEventEntry);
    LEntry.Detail := 'primo';
    LJournal.Add(LEntry);
    LEntry.Detail := 'secondo';
    LJournal.Add(LEntry);
    LAll := LJournal.TakeAll;
    Assert.AreEqual(2, Integer(Length(LAll)));
    Assert.AreEqual('secondo', LAll[0].Detail);
    Assert.AreEqual(0, Integer(Length(LJournal.TakeAll)));
  finally
    LJournal.Free;
  end;
end;

procedure TTestXcomGeoscapeEvents.IlRegistroPienoDovrebbeDimenticareIPiuVecchi;
var
  LJournal: TXcomGeoEventJournal;
  LEntry: TXcomGeoEventEntry;
  LAll: TArray<TXcomGeoEventEntry>;
  LIndex: Integer;
begin
  LJournal := TXcomGeoEventJournal.Create(2);
  try
    LEntry := Default(TXcomGeoEventEntry);
    for LIndex := 1 to 3 do
    begin
      LEntry.Detail := IntToStr(LIndex);
      LJournal.Add(LEntry);
    end;
    LAll := LJournal.TakeAll;
    Assert.AreEqual(2, Integer(Length(LAll)));
    Assert.AreEqual('3', LAll[0].Detail);
    Assert.AreEqual('2', LAll[1].Detail);
  finally
    LJournal.Free;
  end;
end;

procedure TTestXcomGeoscapeEvents.SenzaScelteDovrebbeFermarsiOgniEvento;
begin
  UsePolicy;
  FListener.LowFuel(FCraft);
  Assert.AreEqual(1, Integer(FControl.Popups.Count));
  Assert.IsTrue(FControl.Popups[0] is TXcomLowFuelState);
end;

procedure TTestXcomGeoscapeEvents.UnEventoEsclusoNonDovrebbeAprireNulla;
begin
  UsePolicy;
  TXcomGeoEventOptions.SetFlag(FWorld.Game.Options, TXcomGeoEventOptions.RunOnId(gekLowFuel), True);
  FListener.LowFuel(FCraft);
  Assert.AreEqual(0, Integer(FControl.Popups.Count));
  Assert.AreEqual(0, FControl.TimerResets);
end;

procedure TTestXcomGeoscapeEvents.IlRiepilogoDovrebbeTenereGliEventiAncheSeFermanoIlTempo;
var
  LState: TXcomState;
begin
  UsePolicy;
  TXcomGeoEventOptions.SetFlag(FWorld.Game.Options, TXcomGeoEventOptions.SUMMARY_ID, True);
  FListener.LowFuel(FCraft);
  TXcomGeoEventOptions.SetFlag(FWorld.Game.Options, TXcomGeoEventOptions.RunOnId(gekLowFuel), True);
  FListener.LowFuel(FCraft);
  Assert.AreEqual(1, Integer(FControl.Popups.Count));
  LState := FEvents.SummaryFor(SummaryKey);
  try
    Assert.IsTrue(LState is TXcomEventSummaryState);
    Assert.AreEqual(2, TXcomEventSummaryState(LState).Events.GetRows);
  finally
    LState.Free;
  end;
end;

procedure TTestXcomGeoscapeEvents.SenzaRiepilogoNonDovrebbeRestareNulla;
var
  LPolicy: IXcomGeoEventPolicy;
begin
  LPolicy := TXcomGeoEventPolicy.Create(FWorld.Game.Options);
  FEvents.Policy := LPolicy;
  FListener.LowFuel(FCraft);
  Assert.AreEqual(0, Integer(Length(LPolicy.TakeSummary)));
end;

procedure TTestXcomGeoscapeEvents.UnEventoCheChiedeUnaDecisioneDovrebbeAprireSempre;
var
  LKind: TXcomGeoEventKind;
begin
  UsePolicy;
  for LKind := Low(TXcomGeoEventKind) to High(TXcomGeoEventKind) do
    TXcomGeoEventOptions.SetFlag(FWorld.Game.Options, TXcomGeoEventOptions.RunOnId(LKind), True);
  FListener.DogfightImpossible(FCraft, 'STR_UNABLE_TO_ENGAGE_AIRBORNE');
  Assert.AreEqual(1, Integer(FControl.Popups.Count));
  Assert.IsTrue(FControl.Popups[0] is TXcomDogfightErrorState);
end;

procedure TTestXcomGeoscapeEvents.IlTastoDovrebbeDareLaSchermataSoloColRiepilogoAcceso;
var
  LState: TXcomState;
begin
  Assert.IsNull(FEvents.SummaryFor(SummaryKey), 'senza scelte');
  UsePolicy;
  Assert.IsNull(FEvents.SummaryFor(SummaryKey), 'riepilogo spento');
  TXcomGeoEventOptions.SetFlag(FWorld.Game.Options, TXcomGeoEventOptions.SUMMARY_ID, True);
  Assert.IsNull(FEvents.SummaryFor(SummaryKey + 1), 'un altro tasto');
  LState := FEvents.SummaryFor(SummaryKey);
  try
    Assert.IsNotNull(LState);
  finally
    LState.Free;
  end;
end;

procedure TTestXcomGeoscapeEvents.LaSimulazioneDovrebbeInoltrareIlRiepilogo;
var
  LSource: IXcomGeoSummarySource;
  LState: TXcomState;
begin
  UsePolicy;
  TXcomGeoEventOptions.SetFlag(FWorld.Game.Options, TXcomGeoEventOptions.SUMMARY_ID, True);
  LSource := TXcomPopupSimulation.Create(TFakeSimulation.Create, FListener as IXcomGeoscapeAware);
  LState := LSource.SummaryFor(SummaryKey);
  try
    Assert.IsNotNull(LState);
  finally
    LState.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomGeoscapeEvents);

end.
