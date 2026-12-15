{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the TableExport library - the comparer of the tables   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.TableExport.DataComparer;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.TableExport.Types, DelphiDoom.TableExport.Intf,
  DelphiDoom.TableExport.DataComparer, DelphiDoom.Tests.TableExport.Fakes;

type
  [TestFixture]
  [Category('tableexport')]
  TTestTableExportDataComparer = class(TObject)
  private
    FComparer: TExportDataComparer;
    FExpectedThings: TFakeThings;
    FExpectedThingsIntf: IExportThingSource;
    FExpectedStates: TFakeStates;
    FExpectedStatesIntf: IExportStateSource;
    FActualThings: TFakeThings;
    FActualThingsIntf: IExportThingSource;
    FActualStates: TFakeStates;
    FActualStatesIntf: IExportStateSource;
    procedure Fill(const AThings: TFakeThings; const AStates: TFakeStates);
    function Difference: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure TestDovrebbeNonTrovareDifferenzeTraTabelleUguali;
    [Test]
    procedure TestDovrebbeTrovareUnNumeroDiversoDiUnoStato;
    [Test]
    procedure TestDovrebbeTrovareUnAzioneDiversa;
    [Test]
    procedure TestDovrebbeTrovareUnaPresenzaDellAzioneDiversa;
    [Test]
    procedure TestDovrebbeTrovareUnNomeDiStatoDiverso;
    [Test]
    procedure TestDovrebbeTrovareUnoSpriteDiverso;
    [Test]
    procedure TestDovrebbeTrovareUnNumeroDiversoDiUnaCosa;
    [Test]
    procedure TestDovrebbeTrovareUnTestoDiversoDiUnaCosa;
    [Test]
    procedure TestDovrebbeTrovarePrimaIlConteggioDegliStati;
    [Test]
    procedure TestDovrebbeTrovareIlConteggioDelleCose;
    [Test]
    procedure TestDovrebbeIgnorareIProprietari;
    [Test]
    procedure TestDovrebbeRifiutareUnaSorgenteMancante;
  end;

implementation

uses
  System.SysUtils;

{ TTestTableExportDataComparer }

procedure TTestTableExportDataComparer.Setup;
begin
  FComparer := TExportDataComparer.Create;
  FExpectedThings := TFakeThings.Create;
  FExpectedThingsIntf := FExpectedThings;
  FExpectedStates := TFakeStates.Create;
  FExpectedStatesIntf := FExpectedStates;
  FActualThings := TFakeThings.Create;
  FActualThingsIntf := FActualThings;
  FActualStates := TFakeStates.Create;
  FActualStatesIntf := FActualStates;
  Fill(FExpectedThings, FExpectedStates);
  Fill(FActualThings, FActualStates);
end;

procedure TTestTableExportDataComparer.TearDown;
begin
  FComparer.Free;
  FExpectedThingsIntf := nil;
  FExpectedStatesIntf := nil;
  FActualThingsIntf := nil;
  FActualStatesIntf := nil;
end;

procedure TTestTableExportDataComparer.Fill(const AThings: TFakeThings; const AStates: TFakeStates);
var
  LThing: TExportThing;
begin
  AStates.Sprites.Add('TROO');
  AStates.Sprites.Add('PLAY');
  AStates.AddState('TROO', 0, -1, 0);
  AStates.AddState('PLAY', 1, 4, 2, 'LOOK');
  AStates.AddState('PLAY', 2, 5, 1);
  AStates.Names.Add('S_NULL');
  AStates.Names.Add('S_PLAY');
  LThing := TFakeThings.Blank('Player');
  LThing.Numbers[tfSpawnHealth] := 100;
  AThings.Items.Add(LThing);
  AThings.Items.Add(TFakeThings.Blank('Zombie'));
end;

function TTestTableExportDataComparer.Difference: string;
begin
  if not FComparer.FindDifference(FExpectedThingsIntf, FExpectedStatesIntf, FActualThingsIntf, FActualStatesIntf,
    Result) then
    Result := '';
end;

procedure TTestTableExportDataComparer.TestDovrebbeNonTrovareDifferenzeTraTabelleUguali;
var
  LDifference: string;
begin
  Assert.IsFalse(FComparer.FindDifference(FExpectedThingsIntf, FExpectedStatesIntf, FActualThingsIntf,
    FActualStatesIntf, LDifference));
  Assert.AreEqual('', LDifference);
end;

procedure TTestTableExportDataComparer.TestDovrebbeTrovareUnNumeroDiversoDiUnoStato;
var
  LState: TExportState;
begin
  LState := FActualStates.Items[2];
  LState.Numbers[sfTics] := 6;
  FActualStates.Items[2] := LState;
  Assert.AreEqual('state 2, Tics: "5" expected, "6" found', Difference);
end;

procedure TTestTableExportDataComparer.TestDovrebbeTrovareUnAzioneDiversa;
var
  LState: TExportState;
begin
  LState := FActualStates.Items[1];
  LState.ActionName := 'CHASE';
  FActualStates.Items[1] := LState;
  Assert.AreEqual('state 1, Action: "LOOK" expected, "CHASE" found', Difference);
end;

procedure TTestTableExportDataComparer.TestDovrebbeTrovareUnaPresenzaDellAzioneDiversa;
var
  LState: TExportState;
begin
  LState := FActualStates.Items[0];
  LState.HasAction := True;
  FActualStates.Items[0] := LState;
  Assert.AreEqual('state 0, HasAction: "0" expected, "1" found', Difference);
end;

procedure TTestTableExportDataComparer.TestDovrebbeTrovareUnNomeDiStatoDiverso;
begin
  FActualStates.Names[1] := 'S_PLAY_RUN1';
  Assert.AreEqual('state 1, Name: "S_PLAY" expected, "S_PLAY_RUN1" found', Difference);
end;

procedure TTestTableExportDataComparer.TestDovrebbeTrovareUnoSpriteDiverso;
begin
  FActualStates.Sprites[1] := 'PLAZ';
  Assert.AreEqual('sprite 1, SpriteName: "PLAY" expected, "PLAZ" found', Difference);
end;

procedure TTestTableExportDataComparer.TestDovrebbeTrovareUnNumeroDiversoDiUnaCosa;
var
  LThing: TExportThing;
begin
  LThing := FActualThings.Items[0];
  LThing.Numbers[tfSpawnHealth] := 99;
  FActualThings.Items[0] := LThing;
  Assert.AreEqual('thing 0, SpawnHealth: "100" expected, "99" found', Difference);
end;

procedure TTestTableExportDataComparer.TestDovrebbeTrovareUnTestoDiversoDiUnaCosa;
var
  LThing: TExportThing;
begin
  LThing := FActualThings.Items[1];
  LThing.Texts[ttTranslation] := 'BLUE';
  FActualThings.Items[1] := LThing;
  Assert.AreEqual('thing 1, Translation: "" expected, "BLUE" found', Difference);
end;

procedure TTestTableExportDataComparer.TestDovrebbeTrovarePrimaIlConteggioDegliStati;
var
  LThing: TExportThing;
begin
  FActualStates.AddState('PLAY', 3, 1, 0);
  LThing := FActualThings.Items[0];
  LThing.Numbers[tfSpawnHealth] := 99;
  FActualThings.Items[0] := LThing;
  Assert.AreEqual('states: 3 expected, 4 found', Difference);
end;

procedure TTestTableExportDataComparer.TestDovrebbeTrovareIlConteggioDelleCose;
begin
  FActualThings.Items.Delete(1);
  Assert.AreEqual('things: 2 expected, 1 found', Difference);
end;

procedure TTestTableExportDataComparer.TestDovrebbeIgnorareIProprietari;
begin
  FActualStates.OwnerMap.Add(1, [0]);
  Assert.AreEqual('', Difference);
end;

procedure TTestTableExportDataComparer.TestDovrebbeRifiutareUnaSorgenteMancante;
begin
  Assert.WillRaise(
    procedure
    begin
      Difference;
      FActualStatesIntf := nil;
      Difference;
    end, EArgumentNilException);
end;

end.
