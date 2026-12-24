{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Wad library - the restart in pure mode applied to  }
{  a file system (id Tech 4), on a disk in memory                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Wad.PureRestart;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Wad.Fs.Types, DelphiDoom.Wad.Fs.Intf,
  DelphiDoom.Wad.Fs.Search.Intf, DelphiDoom.Wad.Fs.SearchArrangement.Intf, DelphiDoom.Wad.Fs.PureServer.Intf,
  DelphiDoom.Wad.Fs.Factory, DelphiDoom.Tests.Wad.MemoryDisk;

type
  [TestFixture]
  [Category('wad')]
  TTestGamePureRestart = class(TObject)
  strict private
    FDiskIntf: IGameDisk;
    FSystem: IGameFileSystem;
    FArrangement: IGameSearchArrangement;
    FServer: IGamePureServer;
    function ReadText(const APath: string): string;
    procedure AssertChecksums(const AExpected, AActual: TArray<Cardinal>);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure DovrebbeMettereIPakNellOrdineDelServerEBloccarli;
    [Test]
    procedure NonDovrebbeFareNullaSenzaChecksumDiRiavvio;
    [Test]
    procedure DovrebbeFallireSenzaCambiareSeLOrdineNonSiRaggiunge;
    [Test]
    procedure DovrebbeRifiutareUnaListaNil;
    [Test]
    procedure ArrangeSearchDovrebbeRifiutareCioCheNonEUnaPermutazione;
    [Test]
    procedure ReorderPacksDovrebbePartireDallOrdineDelRiavvio;
  end;

implementation

{ TTestGamePureRestart }

// the search list is: folder, pak2, pak1, pak0
procedure TTestGamePureRestart.Setup;
var
  LDisk: TMemoryGameDisk;
  LSettings: TGameFsSettings;
begin
  LDisk := TMemoryGameDisk.Create;
  FDiskIntf := LDisk;
  LDisk.AddFile('C:\d3\base\pak0.pk4', TMemoryZip.Make(['a.txt'], ['zero']));
  LDisk.AddFile('C:\d3\base\pak1.pk4', TMemoryZip.Make(['a.txt'], ['one']));
  LDisk.AddFile('C:\d3\base\pak2.pk4', TMemoryZip.Make(['a.txt'], ['two']));
  LSettings := Default(TGameFsSettings);
  LSettings.BasePath := 'C:\d3';
  FSystem := TGameFileSystemFactory.CreateWithDisk(FDiskIntf, LSettings);
  FSystem.Startup;
  Assert.IsTrue(Supports(FSystem, IGameSearchArrangement, FArrangement));
  FServer := TGameFileSystemFactory.CreatePureServer(FSystem);
end;

procedure TTestGamePureRestart.TearDown;
begin
  FServer := nil;
  FArrangement := nil;
  FSystem := nil;
  FDiskIntf := nil;
end;

function TTestGamePureRestart.ReadText(const APath: string): string;
var
  LData: TBytes;
begin
  if FSystem.ReadFile(APath, LData) then
    Result := TEncoding.UTF8.GetString(LData)
  else
    Result := '<missing>';
end;

procedure TTestGamePureRestart.AssertChecksums(const AExpected, AActual: TArray<Cardinal>);
var
  LIndex: Integer;
begin
  Assert.AreEqual<Integer>(Length(AExpected), Length(AActual));
  for LIndex := 0 to High(AExpected) do
    Assert.AreEqual<Cardinal>(AExpected[LIndex], AActual[LIndex]);
end;

procedure TTestGamePureRestart.DovrebbeMettereIPakNellOrdineDelServerEBloccarli;
var
  LStart, LWanted: TArray<Cardinal>;
begin
  LStart := FSystem.PackChecksums;
  LWanted := [LStart[2], LStart[0]];
  Assert.AreEqual('two', ReadText('a.txt'));
  FServer.SetRestartChecksums(LWanted, 77);
  FServer.ApplyRestartChecksums(FArrangement);
  // pak2 was before its turn and went to the end; pak1, that nobody asked for, stays where it is (keeping it from
  // being read is the business of the pure lock, not of the order)
  AssertChecksums([LStart[1], LStart[2], LStart[0]], FSystem.PackChecksums);
  Assert.AreEqual('one', ReadText('a.txt'));
  AssertChecksums(LWanted, FServer.GetPureServerChecksums);
  Assert.AreEqual<Cardinal>(77, FServer.GetGamePakChecksum);
  Assert.AreEqual<Integer>(0, Length(FServer.RestartChecksums), 'used up');
end;

procedure TTestGamePureRestart.NonDovrebbeFareNullaSenzaChecksumDiRiavvio;
var
  LStart: TArray<Cardinal>;
begin
  LStart := FSystem.PackChecksums;
  FServer.ApplyRestartChecksums(FArrangement);
  AssertChecksums(LStart, FSystem.PackChecksums);
  Assert.AreEqual<Integer>(0, Length(FServer.ServerPacks));
end;

procedure TTestGamePureRestart.DovrebbeFallireSenzaCambiareSeLOrdineNonSiRaggiunge;
var
  LStart: TArray<Cardinal>;
begin
  LStart := FSystem.PackChecksums;
  // the same pak twice cannot be met twice
  FServer.SetRestartChecksums([LStart[0], LStart[0]], 0);
  Assert.WillRaise(procedure
    begin
      FServer.ApplyRestartChecksums(FArrangement);
    end, EGameFsException);
  AssertChecksums(LStart, FSystem.PackChecksums);
  Assert.AreEqual<Integer>(0, Length(FServer.ServerPacks));
end;

procedure TTestGamePureRestart.DovrebbeRifiutareUnaListaNil;
begin
  Assert.WillRaise(procedure
    begin
      FServer.ApplyRestartChecksums(nil);
    end, EArgumentNilException);
end;

procedure TTestGamePureRestart.ArrangeSearchDovrebbeRifiutareCioCheNonEUnaPermutazione;
var
  LStart: TArray<Cardinal>;
begin
  LStart := FSystem.PackChecksums;
  Assert.AreEqual<Integer>(4, Length(FArrangement.SearchSlotPacks));
  Assert.IsNull(FArrangement.SearchSlotPacks[0], 'the folder');
  Assert.WillRaise(procedure
    begin
      FArrangement.ArrangeSearch([0, 1, 2]);
    end, EGameFsException);
  Assert.WillRaise(procedure
    begin
      FArrangement.ArrangeSearch([0, 1, 1, 3]);
    end, EGameFsException);
  Assert.WillRaise(procedure
    begin
      FArrangement.ArrangeSearch([0, 1, 2, 4]);
    end, EGameFsException);
  AssertChecksums(LStart, FSystem.PackChecksums);
end;

procedure TTestGamePureRestart.ReorderPacksDovrebbePartireDallOrdineDelRiavvio;
var
  LControl: IGameSearchControl;
  LArranged: TArray<Cardinal>;
begin
  FArrangement.ArrangeSearch([0, 3, 2, 1]);
  LArranged := FSystem.PackChecksums;
  Assert.IsTrue(Supports(FSystem, IGameSearchControl, LControl));
  LControl.ReorderPacks([]);
  AssertChecksums(LArranged, FSystem.PackChecksums);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestGamePureRestart);

end.
