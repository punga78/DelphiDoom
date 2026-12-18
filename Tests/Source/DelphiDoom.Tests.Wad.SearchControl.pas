{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Wad library - the filter of the search list and    }
{  the order of the paks of a pure client (Quake III)                          }
{                                                                              }
{  The expected values come from reading qcommon\files.c of Quake III         }
{  (FS_PakIsPure, FS_ReorderPurePaks, FS_FOpenFileRead, FS_ListFilteredFiles); }
{  the disk and the paks are built in memory.                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Wad.SearchControl;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Wad.Fs.Types, DelphiDoom.Wad.Fs.Intf,
  DelphiDoom.Wad.Fs.Search.Intf,
  DelphiDoom.Wad.GameSearchFilter.Intf, DelphiDoom.Wad.Fs.Factory, DelphiDoom.Tests.Wad.MemoryDisk;

type
  /// <summary>A filter that allows the paks of some checksums and the files of a folder with some ending</summary>
  TFakeSearchFilter = class(TInterfacedObject, IGameSearchFilter)
  strict private
    FChecksums: TArray<Integer>;
    FEnding: string;
  public
    constructor Create(const AChecksums: TArray<Integer>; const AEnding: string);
    function IsRestricted: Boolean;
    function AllowsPack(const APack: IGamePack): Boolean;
    function AllowsDirectoryFile(const ARelativePath: string): Boolean;
  end;

  [TestFixture]
  [Category('wad')]
  TTestGameSearchControl = class(TObject)
  strict private
    FDisk: TMemoryGameDisk;
    FDiskIntf: IGameDisk;
    FSystem: IGameFileSystem;
    FControl: IGameSearchControl;
    FFilter: IGameSearchFilter;
    function ReadText(const APath: string): string;
    function PackChecksum(AIndex: Integer): Integer;
    function Order: TArray<Integer>;
    procedure AssertSameOrder(const AExpected, AActual: TArray<Integer>);
    procedure Restrict(const AChecksums: TArray<Integer>; const AEnding: string);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure SenzaFiltroDovrebbeCambiareNulla;
    [Test]
    procedure DovrebbeLasciareFuoriIPakNonAmmessi;
    [Test]
    procedure DovrebbeLeggereDaUnaCartellaSoloIFileAmmessi;
    [Test]
    procedure DovrebbeNonElencareLeCartelleConUnaRestrizione;
    [Test]
    procedure DovrebbeDireDiUnFileInUnPakSoloSeIlPakEAmmesso;
    [Test]
    procedure DovrebbeTogliereLaRestrizioneConUnFiltroNil;
    [Test]
    procedure DovrebbeMettereIPakDelServerPerPrimiNelSuoOrdine;
    [Test]
    procedure DovrebbeTornareALOrdineDellAvvioConUnaListaVuota;
    [Test]
    procedure DovrebbeIgnorareUnChecksumSconosciuto;
    [Test]
    procedure DovrebbeRifareLOrdineDallAvvioNonDaQuelloDiPrima;
  end;

implementation

{ TFakeSearchFilter }

constructor TFakeSearchFilter.Create(const AChecksums: TArray<Integer>; const AEnding: string);
begin
  inherited Create;
  FChecksums := AChecksums;
  FEnding := AEnding;
end;

function TFakeSearchFilter.IsRestricted: Boolean;
begin
  Result := True;
end;

function TFakeSearchFilter.AllowsPack(const APack: IGamePack): Boolean;
var
  LChecksum: Integer;
begin
  for LChecksum in FChecksums do
    if LChecksum = Integer(APack.Checksum) then
      Exit(True);
  Result := False;
end;

function TFakeSearchFilter.AllowsDirectoryFile(const ARelativePath: string): Boolean;
begin
  Result := (FEnding <> '') and (Length(ARelativePath) >= Length(FEnding)) and
    SameText(Copy(ARelativePath, Length(ARelativePath) - Length(FEnding) + 1, Length(FEnding)), FEnding);
end;

{ TTestGameSearchControl }

procedure TTestGameSearchControl.Setup;
var
  LSettings: TGameFsSettings;
begin
  FDisk := TMemoryGameDisk.Create;
  FDiskIntf := FDisk;
  FDisk.AddFile('C:\q3\base\pak0.pk3', TMemoryZip.Make(['a.txt', 'b.txt'], ['zero-a', 'zero-b']));
  FDisk.AddFile('C:\q3\base\pak1.pk3', TMemoryZip.Make(['a.txt', 'c.txt', 'sound/x.wav'], ['one-a', 'one-c', 'one-x']));
  FDisk.AddFile('C:\q3\base\pak2.pk3', TMemoryZip.Make(['a.txt', 'd.txt'], ['two-a', 'two-d']));
  FDisk.AddText('C:\q3\base\loose.txt', 'loose');
  FDisk.AddText('C:\q3\base\q3config.cfg', 'loose-cfg');
  FDisk.AddText('C:\q3\base\sound\z.wav', 'loose-z');
  LSettings := Default(TGameFsSettings);
  LSettings.BasePath := 'C:\q3';
  LSettings.PakExtension := '.pk3';
  FSystem := TGameFileSystemFactory.CreateWithDisk(FDiskIntf, LSettings);
  FSystem.Startup;
  Assert.IsTrue(Supports(FSystem, IGameSearchControl, FControl));
end;

procedure TTestGameSearchControl.TearDown;
begin
  FFilter := nil;
  FControl := nil;
  FSystem := nil;
  FDiskIntf := nil;
  FDisk := nil;
end;

function TTestGameSearchControl.ReadText(const APath: string): string;
var
  LData: TBytes;
begin
  if FSystem.ReadFile(APath, LData) then
    Result := TEncoding.UTF8.GetString(LData)
  else
    Result := '<missing>';
end;

// the search list holds the paks last in name order first: pak2, pak1, pak0
function TTestGameSearchControl.PackChecksum(AIndex: Integer): Integer;
begin
  Result := Integer(FSystem.PackChecksums[AIndex]);
end;

function TTestGameSearchControl.Order: TArray<Integer>;
var
  LChecksums: TArray<Cardinal>;
  LIndex: Integer;
begin
  LChecksums := FSystem.PackChecksums;
  SetLength(Result, Length(LChecksums));
  for LIndex := 0 to High(LChecksums) do
    Result[LIndex] := Integer(LChecksums[LIndex]);
end;

procedure TTestGameSearchControl.AssertSameOrder(const AExpected, AActual: TArray<Integer>);
var
  LIndex: Integer;
begin
  Assert.AreEqual<Integer>(Length(AExpected), Length(AActual));
  for LIndex := 0 to High(AExpected) do
    Assert.AreEqual(AExpected[LIndex], AActual[LIndex]);
end;

procedure TTestGameSearchControl.Restrict(const AChecksums: TArray<Integer>; const AEnding: string);
begin
  FFilter := TFakeSearchFilter.Create(AChecksums, AEnding);
  FControl.SetFilter(FFilter);
end;

procedure TTestGameSearchControl.SenzaFiltroDovrebbeCambiareNulla;
begin
  Assert.AreEqual('loose', ReadText('loose.txt'));
  Assert.AreEqual('two-a', ReadText('a.txt'));
  Assert.AreEqual('one-c', ReadText('c.txt'));
end;

procedure TTestGameSearchControl.DovrebbeLasciareFuoriIPakNonAmmessi;
begin
  // only pak0 is on the list of the server
  Restrict([PackChecksum(2)], '');
  Assert.AreEqual('zero-a', ReadText('a.txt'));
  Assert.AreEqual('zero-b', ReadText('b.txt'));
  Assert.AreEqual('<missing>', ReadText('c.txt'));
  Assert.AreEqual('<missing>', ReadText('d.txt'));
end;

procedure TTestGameSearchControl.DovrebbeLeggereDaUnaCartellaSoloIFileAmmessi;
begin
  Restrict([PackChecksum(2)], '.cfg');
  Assert.AreEqual('loose-cfg', ReadText('q3config.cfg'));
  Assert.AreEqual('<missing>', ReadText('loose.txt'));
end;

procedure TTestGameSearchControl.DovrebbeNonElencareLeCartelleConUnaRestrizione;
var
  LNames: TArray<string>;
begin
  LNames := FSystem.ListFiles('sound', '.wav', True);
  Assert.AreEqual<Integer>(2, Length(LNames));
  // the folder is not listed and only the pak of the server is
  Restrict([PackChecksum(1)], '.wav');
  LNames := FSystem.ListFiles('sound', '.wav', True);
  Assert.AreEqual<Integer>(1, Length(LNames));
  Assert.AreEqual('x.wav', LNames[0]);
end;

procedure TTestGameSearchControl.DovrebbeDireDiUnFileInUnPakSoloSeIlPakEAmmesso;
begin
  Assert.IsTrue(FSystem.FileIsInPak('d.txt'));
  Restrict([PackChecksum(2)], '');
  Assert.IsFalse(FSystem.FileIsInPak('d.txt'));
  Assert.IsTrue(FSystem.FileIsInPak('b.txt'));
end;

procedure TTestGameSearchControl.DovrebbeTogliereLaRestrizioneConUnFiltroNil;
begin
  Restrict([PackChecksum(2)], '');
  Assert.AreEqual('<missing>', ReadText('d.txt'));
  FControl.SetFilter(nil);
  Assert.AreEqual('two-d', ReadText('d.txt'));
end;

procedure TTestGameSearchControl.DovrebbeMettereIPakDelServerPerPrimiNelSuoOrdine;
var
  LStart: TArray<Integer>;
  LOrder: TArray<Integer>;
begin
  LStart := Order;
  Assert.AreEqual<Integer>(3, Length(LStart));
  // pak0 and pak1, in that order: pak2 is left where it was
  Assert.IsTrue(FControl.ReorderPacks([LStart[2], LStart[1]]));
  LOrder := Order;
  Assert.AreEqual(LStart[2], LOrder[0]);
  Assert.AreEqual(LStart[1], LOrder[1]);
  Assert.AreEqual(LStart[0], LOrder[2]);
  Assert.AreEqual('zero-a', ReadText('a.txt'));
end;

procedure TTestGameSearchControl.DovrebbeTornareALOrdineDellAvvioConUnaListaVuota;
var
  LStart: TArray<Integer>;
begin
  LStart := Order;
  FControl.ReorderPacks([LStart[2]]);
  Assert.IsFalse(FControl.ReorderPacks(nil));
  AssertSameOrder(LStart, Order);
  Assert.AreEqual('two-a', ReadText('a.txt'));
end;

procedure TTestGameSearchControl.DovrebbeIgnorareUnChecksumSconosciuto;
var
  LStart: TArray<Integer>;
begin
  LStart := Order;
  Assert.IsFalse(FControl.ReorderPacks([123456789]));
  AssertSameOrder(LStart, Order);
  // a pak that is not there is skipped, the others are moved
  Assert.IsTrue(FControl.ReorderPacks([123456789, LStart[1]]));
  Assert.AreEqual(LStart[1], Order[0]);
end;

procedure TTestGameSearchControl.DovrebbeRifareLOrdineDallAvvioNonDaQuelloDiPrima;
var
  LStart: TArray<Integer>;
  LOrder: TArray<Integer>;
begin
  LStart := Order;
  FControl.ReorderPacks([LStart[2]]);
  // a second server: pak1 goes first and pak0 is back where the start had it (it is not on the new list)
  FControl.ReorderPacks([LStart[1]]);
  LOrder := Order;
  Assert.AreEqual(LStart[1], LOrder[0]);
  Assert.AreEqual(LStart[0], LOrder[1]);
  Assert.AreEqual(LStart[2], LOrder[2]);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestGameSearchControl);

end.
