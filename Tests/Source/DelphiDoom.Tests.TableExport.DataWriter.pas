{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the TableExport library - the DDTABLES writer          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.TableExport.DataWriter;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.TableExport.Types, DelphiDoom.TableExport.Intf,
  DelphiDoom.Tests.TableExport.Fakes;

type
  [TestFixture]
  [Category('tableexport')]
  TTestTableExportDataWriter = class(TObject)
  private
    FThings: TFakeThings;
    FThingsIntf: IExportThingSource;
    FStates: TFakeStates;
    FStatesIntf: IExportStateSource;
    function WriteLines: TArray<string>;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure TestDovrebbeIniziareConFirmaEVersione;
    [Test]
    procedure TestDovrebbeScrivereGliSpriteUnoPerRiga;
    [Test]
    procedure TestDovrebbeScrivereUnaRigaPerStatoConTutteLeColonne;
    [Test]
    procedure TestDovrebbeScrivereIlNomeSoloAiPrimiStati;
    [Test]
    procedure TestDovrebbeScrivereUnaRigaPerCosaConTutteLeColonne;
    [Test]
    procedure TestDovrebbeFinireConEnd;
    [Test]
    procedure TestDovrebbeCodificareITestiDelleCose;
    [Test]
    procedure TestDovrebbeRifiutareUnaSorgenteMancante;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.TableExport.DataFormat, DelphiDoom.TableExport.DataWriter;

{ TTestTableExportDataWriter }

procedure TTestTableExportDataWriter.Setup;
var
  LThing: TExportThing;
begin
  FThings := TFakeThings.Create;
  FThingsIntf := FThings;
  FStates := TFakeStates.Create;
  FStatesIntf := FStates;
  FStates.Sprites.Add('TROO');
  FStates.Sprites.Add('PLAY');
  FStates.AddState('TROO', 0, -1, 0);
  FStates.AddState('PLAY', 1, 4, 2, 'LOOK');
  FStates.AddState('PLAY', 2, 5, 1);
  FStates.Names.Add('S_NULL');
  FStates.Names.Add('S_PLAY');
  LThing := TFakeThings.Blank('Player');
  LThing.Numbers[tfSpawnHealth] := 100;
  FThings.Items.Add(LThing);
end;

procedure TTestTableExportDataWriter.TearDown;
begin
  FThingsIntf := nil;
  FStatesIntf := nil;
end;

function TTestTableExportDataWriter.WriteLines: TArray<string>;
var
  LWriter: TExportDataWriter;
begin
  LWriter := TExportDataWriter.Create(FThingsIntf, FStatesIntf);
  try
    Result := LWriter.Write.Split([sLineBreak]);
  finally
    LWriter.Free;
  end;
end;

procedure TTestTableExportDataWriter.TestDovrebbeIniziareConFirmaEVersione;
begin
  Assert.AreEqual('DDTABLES'#9'1', WriteLines[0]);
end;

procedure TTestTableExportDataWriter.TestDovrebbeScrivereGliSpriteUnoPerRiga;
var
  LLines: TArray<string>;
begin
  LLines := WriteLines;
  Assert.AreEqual('SPRITES'#9'2', LLines[1]);
  Assert.AreEqual('TROO', LLines[2]);
  Assert.AreEqual('PLAY', LLines[3]);
end;

procedure TTestTableExportDataWriter.TestDovrebbeScrivereUnaRigaPerStatoConTutteLeColonne;
var
  LLines: TArray<string>;
  LColumns: TArray<string>;
  LRow: TArray<string>;
begin
  LLines := WriteLines;
  Assert.AreEqual('STATES'#9'3'#9'2', LLines[4]);
  LColumns := TExportDataFormat.SplitFields(LLines[5]);
  Assert.AreEqual('COLUMNS', LColumns[0]);
  // Name, SpriteName, the numbers, HasAction, Action, HasParams, Params
  Assert.AreEqual(1 + 2 + Ord(High(TExportStateField)) + 1 + 4, Integer(Length(LColumns)));
  LRow := TExportDataFormat.SplitFields(LLines[7]);
  Assert.AreEqual(Length(LColumns) - 1, Length(LRow));
  Assert.AreEqual('S_PLAY', LRow[0]);
  Assert.AreEqual('PLAY', LRow[1]);
  Assert.AreEqual('1', LRow[2 + Ord(sfFrame)]);
  Assert.AreEqual('4', LRow[2 + Ord(sfTics)]);
  Assert.AreEqual('2', LRow[2 + Ord(sfNextState)]);
  Assert.AreEqual('1', LRow[High(LRow) - 3]);
  Assert.AreEqual('LOOK', LRow[High(LRow) - 2]);
  Assert.AreEqual('0', LRow[High(LRow) - 1]);
  Assert.AreEqual('', LRow[High(LRow)]);
end;

procedure TTestTableExportDataWriter.TestDovrebbeScrivereIlNomeSoloAiPrimiStati;
begin
  Assert.AreEqual('', TExportDataFormat.SplitFields(WriteLines[8])[0]);
end;

procedure TTestTableExportDataWriter.TestDovrebbeScrivereUnaRigaPerCosaConTutteLeColonne;
var
  LLines: TArray<string>;
  LColumns: TArray<string>;
  LRow: TArray<string>;
begin
  LLines := WriteLines;
  Assert.AreEqual('THINGS'#9'1', LLines[9]);
  LColumns := TExportDataFormat.SplitFields(LLines[10]);
  Assert.AreEqual(1 + Ord(High(TExportThingText)) + 1 + Ord(High(TExportThingField)) + 1, Integer(Length(LColumns)));
  Assert.AreEqual('Name', LColumns[1]);
  LRow := TExportDataFormat.SplitFields(LLines[11]);
  Assert.AreEqual(Length(LColumns) - 1, Length(LRow));
  Assert.AreEqual('Player', LRow[0]);
  Assert.AreEqual('100', LRow[Ord(High(TExportThingText)) + 1 + Ord(tfSpawnHealth)]);
  Assert.AreEqual('-1', LRow[Ord(High(TExportThingText)) + 1 + Ord(tfInheritsFrom)]);
end;

procedure TTestTableExportDataWriter.TestDovrebbeFinireConEnd;
var
  LLines: TArray<string>;
begin
  LLines := WriteLines;
  Assert.AreEqual('END', LLines[12]);
  Assert.AreEqual(13, Integer(Length(LLines)) - Ord(LLines[High(LLines)] = ''));
end;

procedure TTestTableExportDataWriter.TestDovrebbeCodificareITestiDelleCose;
var
  LThing: TExportThing;
begin
  LThing := FThings.Items[0];
  LThing.Texts[ttObituary] := '%o was'#9'killed\';
  FThings.Items[0] := LThing;
  Assert.AreEqual('%o was\tkilled\\', TExportDataFormat.SplitFields(WriteLines[11])[Ord(ttObituary)]);
end;

procedure TTestTableExportDataWriter.TestDovrebbeRifiutareUnaSorgenteMancante;
begin
  Assert.WillRaise(
    procedure
    begin
      TExportDataWriter.Create(nil, FStatesIntf).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TExportDataWriter.Create(FThingsIntf, nil).Free;
    end, EArgumentNilException);
end;

end.
