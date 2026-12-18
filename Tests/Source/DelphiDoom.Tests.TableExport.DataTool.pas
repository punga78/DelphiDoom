{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the TableExport library - the DDTABLES tool            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.TableExport.DataTool;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DUnitX.TestFramework, DelphiDoom.TableExport.Types,
  DelphiDoom.TableExport.Intf, DelphiDoom.TableExport.DataFiles.Intf, DelphiDoom.TableExport.DataTool.Intf, DelphiDoom.TableExport.Factory,
  DelphiDoom.Tests.TableExport.Fakes;

type
  [TestFixture]
  [Category('tableexport')]
  TTestTableExportDataTool = class(TObject)
  private
    FFiles: TFakeDataFiles;
    FFilesIntf: IExportDataFiles;
    FThings: TFakeThings;
    FThingsIntf: IExportThingSource;
    FStates: TFakeStates;
    FStatesIntf: IExportStateSource;
    FSounds: TFakeSounds;
    FSoundsIntf: IExportSoundSource;
    FActions: TFakeActions;
    FActionsIntf: IExportActionCheck;
    FTool: IExportDataTool;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure TestDovrebbeScrivereIlFileConIConteggi;
    [Test]
    procedure TestDovrebbeConfrontareLeTabelleConIlFileScritto;
    [Test]
    procedure TestDovrebbeDireLaPrimaDifferenzaDopoUnaModifica;
    [Test]
    procedure TestDovrebbeDareFalsoSeIlFileManca;
    [Test]
    procedure TestDovrebbeDareFalsoSeIlFileNonEUnDdtables;
    [Test]
    procedure TestDovrebbeSegnalareUnaAzioneSenzaNome;
    [Test]
    procedure TestDovrebbeDireLaPrimaDifferenzaDiUnSuono;
    [Test]
    procedure TestDovrebbeDireLaPrimaDifferenzaDiUnaMusica;
    [Test]
    procedure TestDovrebbeSegnalareUnAzioneCheNonTornaAlGestore;
    [Test]
    procedure TestDovrebbeRifiutareUnaDipendenzaMancante;
  end;

implementation

{ TTestTableExportDataTool }

procedure TTestTableExportDataTool.Setup;
var
  LThing: TExportThing;
begin
  FFiles := TFakeDataFiles.Create;
  FFilesIntf := FFiles;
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
  FSounds := TFakeSounds.Create;
  FSoundsIntf := FSounds;
  FSounds.AddSound('none', 0, -1);
  FSounds.AddSound('pistol', 64, -1);
  FSounds.AddSound('-pistol', 32, 1);
  FSounds.AddSong('', '');
  FSounds.AddSong('e1m1', 'E1M1');
  FActions := TFakeActions.Create;
  FActionsIntf := FActions;
  LThing := TFakeThings.Blank('Player');
  LThing.Numbers[tfSpawnHealth] := 100;
  FThings.Items.Add(LThing);
  FThings.Items.Add(TFakeThings.Blank('Zombie'));
  FTool := TTableExportFactory.CreateDataTool(FThingsIntf, FStatesIntf, FSoundsIntf, FActionsIntf, FFilesIntf);
end;

procedure TTestTableExportDataTool.TearDown;
begin
  FTool := nil;
  FActionsIntf := nil;
  FSoundsIntf := nil;
  FStatesIntf := nil;
  FThingsIntf := nil;
  FFilesIntf := nil;
end;

procedure TTestTableExportDataTool.TestDovrebbeScrivereIlFileConIConteggi;
begin
  Assert.AreEqual('2 sprites, 3 states, 2 things, 3 sounds, 2 songs written to a.ddtables', FTool.SaveTables('a.ddtables'));
  Assert.IsTrue(FFiles.Exists('a.ddtables'));
  Assert.IsTrue(Pos('DDTABLES', FFiles.ReadText('a.ddtables')) = 1);
end;

procedure TTestTableExportDataTool.TestDovrebbeConfrontareLeTabelleConIlFileScritto;
var
  LDifference: string;
begin
  FTool.SaveTables('a.ddtables');
  Assert.IsTrue(FTool.CheckTables('a.ddtables', LDifference));
  Assert.AreEqual('', LDifference);
end;

procedure TTestTableExportDataTool.TestDovrebbeDireLaPrimaDifferenzaDopoUnaModifica;
var
  LState: TExportState;
  LDifference: string;
begin
  FTool.SaveTables('a.ddtables');
  LState := FStates.Items[2];
  LState.Numbers[sfTics] := 6;
  FStates.Items[2] := LState;
  Assert.IsFalse(FTool.CheckTables('a.ddtables', LDifference));
  Assert.AreEqual('state 2, Tics: "5" expected, "6" found', LDifference);
end;

procedure TTestTableExportDataTool.TestDovrebbeDareFalsoSeIlFileManca;
var
  LDifference: string;
begin
  Assert.IsFalse(FTool.CheckTables('missing.ddtables', LDifference));
  Assert.AreEqual('the file missing.ddtables is not there', LDifference);
end;

procedure TTestTableExportDataTool.TestDovrebbeDareFalsoSeIlFileNonEUnDdtables;
var
  LDifference: string;
begin
  FFiles.WriteText('b.ddtables', 'not a table');
  Assert.IsFalse(FTool.CheckTables('b.ddtables', LDifference));
  Assert.IsTrue(Pos('b.ddtables: DDTABLES line', LDifference) = 1);
end;

procedure TTestTableExportDataTool.TestDovrebbeSegnalareUnaAzioneSenzaNome;
var
  LState: TExportState;
  LDifference: string;
begin
  LState := FStates.Items[1];
  LState.ActionName := '';
  FStates.Items[1] := LState;
  Assert.IsTrue(Pos('1 states have an action without a name (first: state 1)', FTool.SaveTables('a.ddtables')) > 0);
  Assert.IsFalse(FTool.CheckTables('a.ddtables', LDifference));
  Assert.AreEqual('state 1 has an action but the engine gives no name for it', LDifference);
end;

procedure TTestTableExportDataTool.TestDovrebbeDireLaPrimaDifferenzaDiUnSuono;
var
  LSound: TExportSound;
  LDifference: string;
begin
  FTool.SaveTables('a.ddtables');
  LSound := FSounds.Sounds[2];
  LSound.Numbers[sdLink] := 0;
  FSounds.Sounds[2] := LSound;
  Assert.IsFalse(FTool.CheckTables('a.ddtables', LDifference));
  Assert.AreEqual('sound 2, Link: "1" expected, "0" found', LDifference);
end;

procedure TTestTableExportDataTool.TestDovrebbeDireLaPrimaDifferenzaDiUnaMusica;
var
  LMusic: TExportMusic;
  LDifference: string;
begin
  FTool.SaveTables('a.ddtables');
  LMusic := FSounds.Songs[1];
  LMusic.Texts[mtMapName] := 'E1M2';
  FSounds.Songs[1] := LMusic;
  Assert.IsFalse(FTool.CheckTables('a.ddtables', LDifference));
  Assert.AreEqual('song 1, MapName: "E1M1" expected, "E1M2" found', LDifference);
end;

procedure TTestTableExportDataTool.TestDovrebbeSegnalareUnAzioneCheNonTornaAlGestore;
var
  LDifference: string;
begin
  FTool.SaveTables('a.ddtables');
  FActions.Answers.Add(1, '');
  Assert.IsFalse(FTool.CheckTables('a.ddtables', LDifference));
  Assert.AreEqual('state 1: the action LOOK does not give back the handler of the state (found "")',
    LDifference);
end;

procedure TTestTableExportDataTool.TestDovrebbeRifiutareUnaDipendenzaMancante;
begin
  Assert.WillRaise(
    procedure
    begin
      TTableExportFactory.CreateDataTool(nil, FStatesIntf, FSoundsIntf, FActionsIntf, FFilesIntf);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TTableExportFactory.CreateDataTool(FThingsIntf, FStatesIntf, nil, FActionsIntf, FFilesIntf);
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TTableExportFactory.CreateDataTool(FThingsIntf, FStatesIntf, FSoundsIntf, nil, FFilesIntf);
    end, EArgumentNilException);
end;

end.
