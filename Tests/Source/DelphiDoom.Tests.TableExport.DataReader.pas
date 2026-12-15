{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the TableExport library - the DDTABLES reader          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.TableExport.DataReader;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.TableExport.Types, DelphiDoom.TableExport.Intf,
  DelphiDoom.Tests.TableExport.Fakes;

type
  [TestFixture]
  [Category('tableexport')]
  TTestTableExportDataReader = class(TObject)
  private
    FThings: TFakeThings;
    FThingsIntf: IExportThingSource;
    FStates: TFakeStates;
    FStatesIntf: IExportStateSource;
    function Write(const AThings: IExportThingSource; const AStates: IExportStateSource): string;
    function Difference(const AText: string): string;
    procedure ExpectError(const AText, AMessagePart: string);
    function RandomText(ALength: Integer): string;
    procedure FillRandom(ASeed: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure TestDovrebbeRileggereLeTabelleUgualiCampoPerCampo;
    [Test]
    procedure TestDovrebbeRileggereCentoTabelleACaso;
    [Test]
    procedure TestDovrebbeLeggereLeColonneInUnAltroOrdine;
    [Test]
    procedure TestDovrebbeLasciareAZeroUnaColonnaMancante;
    [Test]
    procedure TestDovrebbeLeggereIFineRigaSoloLf;
    [Test]
    procedure TestDovrebbeRifiutareUnTestoSenzaFirma;
    [Test]
    procedure TestDovrebbeRifiutareUnaVersioneSconosciuta;
    [Test]
    procedure TestDovrebbeRifiutareUnaColonnaSconosciuta;
    [Test]
    procedure TestDovrebbeRifiutareUnaColonnaRipetuta;
    [Test]
    procedure TestDovrebbeRifiutareUnNumeroNonValidoConLaRiga;
    [Test]
    procedure TestDovrebbeRifiutareUnaRigaConCampiMancanti;
    [Test]
    procedure TestDovrebbeRifiutareUnTestoTroncato;
    [Test]
    procedure TestDovrebbeRifiutareTestoDopoEnd;
    [Test]
    procedure TestDovrebbeRifiutarePiuNomiCheStati;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.TableExport.DataFormat, DelphiDoom.TableExport.DataWriter,
  DelphiDoom.TableExport.DataReader, DelphiDoom.TableExport.DataComparer;

const
  MINIMAL_TEXT: string =
    'DDTABLES'#9'1'#13#10 +
    'SPRITES'#9'1'#13#10 +
    'TROO'#13#10 +
    'STATES'#9'1'#9'1'#13#10 +
    'COLUMNS'#9'Name'#9'Tics'#13#10 +
    'S_NULL'#9'-1'#13#10 +
    'THINGS'#9'1'#13#10 +
    'COLUMNS'#9'Name'#9'SpawnHealth'#13#10 +
    'Player'#9'100'#13#10 +
    'END'#13#10;

{ TTestTableExportDataReader }

procedure TTestTableExportDataReader.Setup;
var
  LThing: TExportThing;
begin
  FThings := TFakeThings.Create;
  FThingsIntf := FThings;
  FStates := TFakeStates.Create;
  FStatesIntf := FStates;
  FStates.Sprites.Add('TROO');
  FStates.Sprites.Add('');
  FStates.AddState('TROO', 0, -1, 0);
  FStates.AddState('TROO', 32769, 4, 2, 'CHASE');
  FStates.AddState('', 2, 5, 1, 'MISSILE');
  FStates.Names.Add('S_NULL');
  FStates.Names.Add('S_TROO_RUN1');
  LThing := TFakeThings.Blank('Imp');
  LThing.Texts[ttObituary] := '%o was burned by an imp.';
  LThing.Numbers[tfFlags] := Integer($80000001);
  LThing.Numbers[tfDoomedNum] := 3001;
  FThings.Items.Add(LThing);
end;

procedure TTestTableExportDataReader.TearDown;
begin
  FThingsIntf := nil;
  FStatesIntf := nil;
end;

function TTestTableExportDataReader.Write(const AThings: IExportThingSource;
  const AStates: IExportStateSource): string;
var
  LWriter: TExportDataWriter;
begin
  LWriter := TExportDataWriter.Create(AThings, AStates);
  try
    Result := LWriter.Write;
  finally
    LWriter.Free;
  end;
end;

function TTestTableExportDataReader.Difference(const AText: string): string;
var
  LReader: TExportDataReader;
  LComparer: TExportDataComparer;
  LThings: IExportThingSource;
  LStates: IExportStateSource;
begin
  LReader := TExportDataReader.Create;
  LComparer := TExportDataComparer.Create;
  try
    LReader.Read(AText, LThings, LStates);
    if not LComparer.FindDifference(FThingsIntf, FStatesIntf, LThings, LStates, Result) then
      Result := '';
  finally
    LComparer.Free;
    LReader.Free;
  end;
end;

procedure TTestTableExportDataReader.ExpectError(const AText, AMessagePart: string);
var
  LReader: TExportDataReader;
  LThings: IExportThingSource;
  LStates: IExportStateSource;
  LMessage: string;
begin
  LMessage := '';
  LReader := TExportDataReader.Create;
  try
    try
      LReader.Read(AText, LThings, LStates);
    except
      on E: ETableExportException do
        LMessage := E.Message;
    end;
  finally
    LReader.Free;
  end;
  Assert.IsTrue(LMessage.Contains(AMessagePart), 'Messaggio: "' + LMessage + '"');
  Assert.IsFalse(Assigned(LThings));
  Assert.IsFalse(Assigned(LStates));
end;

function TTestTableExportDataReader.RandomText(ALength: Integer): string;
const
  CHARS: string = 'ABCxyz019 %_-.\'#9#10#13#$00E0#$20AC;
var
  LIndex: Integer;
begin
  SetLength(Result, ALength);
  for LIndex := 1 to ALength do
    Result[LIndex] := CHARS[1 + Random(Length(CHARS))];
end;

procedure TTestTableExportDataReader.FillRandom(ASeed: Integer);
var
  LIndex: Integer;
  LThing: TExportThing;
  LState: TExportState;
  LThingField: TExportThingField;
  LThingText: TExportThingText;
  LStateField: TExportStateField;
begin
  RandSeed := ASeed;
  FThings.Items.Clear;
  FStates.Items.Clear;
  FStates.Names.Clear;
  FStates.Sprites.Clear;
  for LIndex := 0 to Random(20) do
    FStates.Sprites.Add(RandomText(Random(5)));
  for LIndex := 0 to Random(60) do
  begin
    LState := Default(TExportState);
    for LStateField := Low(TExportStateField) to High(TExportStateField) do
      LState.Numbers[LStateField] := Random(MaxInt) - Random(MaxInt);
    LState.HasAction := Random(2) = 1;
    LState.ActionName := RandomText(Random(12));
    LState.HasParams := Random(2) = 1;
    LState.Params := RandomText(Random(20));
    LState.SpriteName := RandomText(Random(5));
    FStates.Items.Add(LState);
  end;
  for LIndex := 0 to Random(FStates.Items.Count) do
    FStates.Names.Add(RandomText(Random(16)));
  for LIndex := 0 to Random(30) do
  begin
    LThing := Default(TExportThing);
    for LThingField := Low(TExportThingField) to High(TExportThingField) do
      LThing.Numbers[LThingField] := Random(MaxInt) - Random(MaxInt);
    for LThingText := Low(TExportThingText) to High(TExportThingText) do
      LThing.Texts[LThingText] := RandomText(Random(40));
    FThings.Items.Add(LThing);
  end;
end;

procedure TTestTableExportDataReader.TestDovrebbeRileggereLeTabelleUgualiCampoPerCampo;
begin
  Assert.AreEqual('', Difference(Write(FThingsIntf, FStatesIntf)));
end;

procedure TTestTableExportDataReader.TestDovrebbeRileggereCentoTabelleACaso;
var
  LSeed: Integer;
begin
  for LSeed := 1 to 100 do
  begin
    FillRandom(LSeed);
    Assert.AreEqual('', Difference(Write(FThingsIntf, FStatesIntf)), 'Seme ' + IntToStr(LSeed));
  end;
end;

procedure TTestTableExportDataReader.TestDovrebbeLeggereLeColonneInUnAltroOrdine;
var
  LReader: TExportDataReader;
  LThings: IExportThingSource;
  LStates: IExportStateSource;
begin
  LReader := TExportDataReader.Create;
  try
    LReader.Read(MINIMAL_TEXT.Replace('Name'#9'Tics', 'Tics'#9'Name').Replace('S_NULL'#9'-1', '-1'#9'S_NULL'),
      LThings, LStates);
  finally
    LReader.Free;
  end;
  Assert.AreEqual('S_NULL', LStates.StateName(0));
  Assert.AreEqual(-1, LStates.Get(0).Numbers[sfTics]);
end;

procedure TTestTableExportDataReader.TestDovrebbeLasciareAZeroUnaColonnaMancante;
var
  LReader: TExportDataReader;
  LThings: IExportThingSource;
  LStates: IExportStateSource;
begin
  LReader := TExportDataReader.Create;
  try
    LReader.Read(MINIMAL_TEXT, LThings, LStates);
  finally
    LReader.Free;
  end;
  Assert.AreEqual(1, LThings.Count);
  Assert.AreEqual('Player', LThings.Get(0).Texts[ttName]);
  Assert.AreEqual(100, LThings.Get(0).Numbers[tfSpawnHealth]);
  Assert.AreEqual(0, LThings.Get(0).Numbers[tfDoomedNum]);
  Assert.AreEqual('', LThings.Get(0).Texts[ttObituary]);
  Assert.IsFalse(LStates.Get(0).HasAction);
  Assert.AreEqual('TROO', LStates.SpriteName(0));
end;

procedure TTestTableExportDataReader.TestDovrebbeLeggereIFineRigaSoloLf;
begin
  Assert.AreEqual('', Difference(Write(FThingsIntf, FStatesIntf).Replace(#13#10, #10)));
end;

procedure TTestTableExportDataReader.TestDovrebbeRifiutareUnTestoSenzaFirma;
begin
  ExpectError('DDTABLEZ'#9'1'#13#10, 'line 1');
end;

procedure TTestTableExportDataReader.TestDovrebbeRifiutareUnaVersioneSconosciuta;
begin
  ExpectError(MINIMAL_TEXT.Replace('DDTABLES'#9'1', 'DDTABLES'#9'2'), 'version 2');
end;

procedure TTestTableExportDataReader.TestDovrebbeRifiutareUnaColonnaSconosciuta;
begin
  ExpectError(MINIMAL_TEXT.Replace(#9'SpawnHealth', #9'Health'), 'line 8: unknown column "Health"');
end;

procedure TTestTableExportDataReader.TestDovrebbeRifiutareUnaColonnaRipetuta;
begin
  ExpectError(MINIMAL_TEXT.Replace(#9'Name'#9'Tics', #9'Name'#9'name'), 'column "name" twice');
end;

procedure TTestTableExportDataReader.TestDovrebbeRifiutareUnNumeroNonValidoConLaRiga;
begin
  ExpectError(MINIMAL_TEXT.Replace('Player'#9'100', 'Player'#9'1O0'), 'line 9: "1O0" is not a number');
end;

procedure TTestTableExportDataReader.TestDovrebbeRifiutareUnaRigaConCampiMancanti;
begin
  ExpectError(MINIMAL_TEXT.Replace('S_NULL'#9'-1', 'S_NULL'), 'line 6: 1 fields, 2 columns');
end;

procedure TTestTableExportDataReader.TestDovrebbeRifiutareUnTestoTroncato;
begin
  ExpectError(Copy(MINIMAL_TEXT, 1, Pos('THINGS', MINIMAL_TEXT) - 1), 'THINGS expected');
end;

procedure TTestTableExportDataReader.TestDovrebbeRifiutareTestoDopoEnd;
begin
  ExpectError(MINIMAL_TEXT + 'THINGS'#9'0'#13#10, 'text after END');
end;

procedure TTestTableExportDataReader.TestDovrebbeRifiutarePiuNomiCheStati;
begin
  ExpectError(MINIMAL_TEXT.Replace('STATES'#9'1'#9'1', 'STATES'#9'1'#9'2'), '2 states with a name, 1 states');
end;

end.
