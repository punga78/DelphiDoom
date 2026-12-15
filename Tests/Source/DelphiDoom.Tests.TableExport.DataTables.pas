{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the TableExport library - the tables of a text         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.TableExport.DataTables;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.TableExport.Types, DelphiDoom.TableExport.Intf,
  DelphiDoom.TableExport.DataTables;

type
  [TestFixture]
  [Category('tableexport')]
  TTestTableExportDataTables = class(TObject)
  private
    FTables: TExportDataTables;
    FThings: IExportThingSource;
    FStates: IExportStateSource;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure TestDovrebbeDareLeCoseNellOrdine;
    [Test]
    procedure TestDovrebbeDareGliStatiConLaSorgenteDegliStati;
    [Test]
    procedure TestDovrebbeDareIlNomeSoloSottoIlNumeroDeiNomi;
    [Test]
    procedure TestDovrebbeNonAvereProprietari;
    [Test]
    procedure TestDovrebbeDareGliSprite;
  end;

implementation

{ TTestTableExportDataTables }

procedure TTestTableExportDataTables.Setup;
var
  LThing: TExportThing;
  LState: TExportState;
begin
  FTables := TExportDataTables.Create;
  FThings := FTables;
  FStates := FTables;
  LThing := Default(TExportThing);
  LThing.Texts[ttName] := 'Player';
  LThing.Numbers[tfSpawnHealth] := 100;
  FTables.AddThing(LThing);
  LThing.Texts[ttName] := 'Zombie';
  FTables.AddThing(LThing);
  LState := Default(TExportState);
  LState.Numbers[sfTics] := -1;
  FTables.AddState(LState, 'S_NULL');
  LState.Numbers[sfTics] := 4;
  FTables.AddState(LState, 'S_PLAY');
  FTables.AddState(LState, 'S_EXTRA');
  FTables.SetNameCount(2);
  FTables.AddSprite('TROO');
  FTables.AddSprite('PLAY');
end;

procedure TTestTableExportDataTables.TearDown;
begin
  FThings := nil;
  FStates := nil;
end;

procedure TTestTableExportDataTables.TestDovrebbeDareLeCoseNellOrdine;
begin
  Assert.AreEqual(2, FThings.Count);
  Assert.AreEqual('Player', FThings.Get(0).Texts[ttName]);
  Assert.AreEqual('Zombie', FThings.Get(1).Texts[ttName]);
  Assert.AreEqual(100, FThings.Get(1).Numbers[tfSpawnHealth]);
end;

procedure TTestTableExportDataTables.TestDovrebbeDareGliStatiConLaSorgenteDegliStati;
begin
  Assert.AreEqual(3, FStates.Count);
  Assert.AreEqual(-1, FStates.Get(0).Numbers[sfTics]);
  Assert.AreEqual(4, FStates.Get(2).Numbers[sfTics]);
end;

procedure TTestTableExportDataTables.TestDovrebbeDareIlNomeSoloSottoIlNumeroDeiNomi;
begin
  Assert.AreEqual(2, FStates.NameCount);
  Assert.AreEqual('S_PLAY', FStates.StateName(1));
  Assert.AreEqual('', FStates.StateName(2));
  Assert.AreEqual('', FStates.StateName(-1));
end;

procedure TTestTableExportDataTables.TestDovrebbeNonAvereProprietari;
begin
  Assert.AreEqual(0, Integer(Length(FStates.Owners(1))));
end;

procedure TTestTableExportDataTables.TestDovrebbeDareGliSprite;
begin
  Assert.AreEqual(2, FStates.SpriteCount);
  Assert.AreEqual('PLAY', FStates.SpriteName(1));
end;

end.
