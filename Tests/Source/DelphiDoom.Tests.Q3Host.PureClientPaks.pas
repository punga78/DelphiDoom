{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the pure client: the      }
{  lists of paks of the systeminfo and the rule of the search list (answers    }
{  worked out on files.c: FS_PakIsPure, FS_PureServerSetLoadedPaks,            }
{  FS_PureServerSetReferencedPaks, and on cl_parse.c: CL_SystemInfoChanged)    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.PureClientPaks;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Wad.Fs.Types, DelphiDoom.Wad.Fs.Intf,
  DelphiDoom.Wad.Fs.Search.Intf,
  DelphiDoom.Wad.GameSearchFilter.Intf, DelphiDoom.Q3Host.PureClientPaks;

type
  /// <summary>The control of a file system that only notes the lists it was asked for</summary>
  TFakeSearchControl = class(TInterfacedObject, IGameSearchControl)
  strict private
    FCalls: TArray<TArray<Integer>>;
    FMoves: Boolean;
  public
    constructor Create(AMoves: Boolean);
    procedure SetFilter(const AFilter: IGameSearchFilter);
    function ReorderPacks(const AChecksums: TArray<Integer>): Boolean;
    function CallCount: Integer;
    function Call(AIndex: Integer): TArray<Integer>;
  end;

  /// <summary>A pak that is only a checksum</summary>
  TChecksumPack = class(TInterfacedObject, IGamePack)
  strict private
    FChecksum: Cardinal;
  public
    constructor Create(AChecksum: Cardinal);
    function GetFileName: string;
    function GetEntryCount: Integer;
    function GetChecksum: Cardinal;
    function GetLength: Int64;
    function GetIsAddon: Boolean;
    function GetReferenced: Boolean;
    procedure SetReferenced(AValue: Boolean);
    function GetHasAddonInfo: Boolean;
    function GetAddonInfo: TGameAddonInfo;
    function EntryName(AIndex: Integer): string;
    function FindEntry(const ARelativePath: string): Integer;
    function EntrySize(AIndex: Integer): Int64;
    function ReadEntry(AIndex: Integer): TBytes;
  end;

  [TestFixture]
  [Category('Q3Host')]
  TTestQ3PureClientPaks = class
  strict private
    FControl: TFakeSearchControl;
    FControlIntf: IGameSearchControl;
    FPure: TQ3PureClientPaks;
    FPureIntf: IInterface;
    function Pack(AChecksum: Cardinal): IGamePack;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaListaDovrebbeAmmettereTutto;
    [Test]
    procedure ConUnaListaDovrebbeAmmettereSoloIPakElencati;
    [Test]
    procedure DovrebbeLeggereIChecksumConSegno;
    [Test]
    procedure DovrebbeConfrontareIChecksumDelPakComeNumeriConSegno;
    [Test]
    procedure DovrebbeLeggereUnNumeroCheNonEUnNumeroComeZero;
    [Test]
    procedure ConUnaListaDovrebbeAmmettereDaUnaCartellaSoloIFileCheNonSonoDati;
    [Test]
    procedure ConUnaListaDovrebbeLimitarsiAQuattromilaNovantasei;
    [Test]
    procedure DovrebbeTenereINomiDeiPak;
    [Test]
    procedure DovrebbeLeggereLaSysteminfoDiUnServerPuro;
    [Test]
    procedure UnaSysteminfoSenzaPakDovrebbeTogliereLaRestrizione;
    [Test]
    procedure DovrebbeTenereIPakReferenziatiDalServer;
    [Test]
    procedure IlRiavvioDelFileSystemDovrebbeDareLOrdineDelServer;
    [Test]
    procedure UnaListaVuotaDopoUnRiordinoDovrebbeRidareLOrdineDellAvvio;
    [Test]
    procedure UnaListaVuotaSenzaRiordinoNonDovrebbeToccareLOrdine;
    [Test]
    procedure DovrebbeRifiutareUnFileSystemNil;
    [Test]
    procedure DisconnectedDovrebbeSpegnereSoloLoStatoDellaConnessione;
  end;

implementation

{ TFakeSearchControl }

constructor TFakeSearchControl.Create(AMoves: Boolean);
begin
  inherited Create;
  FMoves := AMoves;
end;

procedure TFakeSearchControl.SetFilter(const AFilter: IGameSearchFilter);
begin
end;

function TFakeSearchControl.ReorderPacks(const AChecksums: TArray<Integer>): Boolean;
begin
  FCalls := FCalls + [Copy(AChecksums)];
  Result := FMoves and (Length(AChecksums) > 0);
end;

function TFakeSearchControl.CallCount: Integer;
begin
  Result := Length(FCalls);
end;

function TFakeSearchControl.Call(AIndex: Integer): TArray<Integer>;
begin
  Result := FCalls[AIndex];
end;

{ TChecksumPack }

constructor TChecksumPack.Create(AChecksum: Cardinal);
begin
  inherited Create;
  FChecksum := AChecksum;
end;

function TChecksumPack.GetFileName: string;
begin
  Result := 'pak.pk3';
end;

function TChecksumPack.GetEntryCount: Integer;
begin
  Result := 0;
end;

function TChecksumPack.GetChecksum: Cardinal;
begin
  Result := FChecksum;
end;

function TChecksumPack.GetLength: Int64;
begin
  Result := 0;
end;

function TChecksumPack.GetIsAddon: Boolean;
begin
  Result := False;
end;

function TChecksumPack.GetReferenced: Boolean;
begin
  Result := False;
end;

procedure TChecksumPack.SetReferenced(AValue: Boolean);
begin
end;

function TChecksumPack.GetHasAddonInfo: Boolean;
begin
  Result := False;
end;

function TChecksumPack.GetAddonInfo: TGameAddonInfo;
begin
  Result := Default(TGameAddonInfo);
end;

function TChecksumPack.EntryName(AIndex: Integer): string;
begin
  Result := '';
end;

function TChecksumPack.FindEntry(const ARelativePath: string): Integer;
begin
  Result := -1;
end;

function TChecksumPack.EntrySize(AIndex: Integer): Int64;
begin
  Result := 0;
end;

function TChecksumPack.ReadEntry(AIndex: Integer): TBytes;
begin
  Result := nil;
end;

{ TTestQ3PureClientPaks }

procedure TTestQ3PureClientPaks.Setup;
begin
  FControl := TFakeSearchControl.Create(True);
  FControlIntf := FControl;
  FPure := TQ3PureClientPaks.Create(FControlIntf, nil);
  FPure.DemoExtension := '.dm_68';
  FPureIntf := FPure;
end;

procedure TTestQ3PureClientPaks.TearDown;
begin
  FPure := nil;
  FPureIntf := nil;
  FControlIntf := nil;
  FControl := nil;
end;

function TTestQ3PureClientPaks.Pack(AChecksum: Cardinal): IGamePack;
begin
  Result := TChecksumPack.Create(AChecksum);
end;

procedure TTestQ3PureClientPaks.SenzaListaDovrebbeAmmettereTutto;
begin
  Assert.IsFalse(FPure.IsRestricted);
  Assert.IsTrue(FPure.AllowsPack(Pack(12345)));
  Assert.IsTrue(FPure.AllowsDirectoryFile('anything.txt'));
end;

procedure TTestQ3PureClientPaks.ConUnaListaDovrebbeAmmettereSoloIPakElencati;
begin
  FPure.SetLoadedPaks('100 200 300 ', '');
  Assert.IsTrue(FPure.IsRestricted);
  Assert.IsTrue(FPure.AllowsPack(Pack(100)));
  Assert.IsTrue(FPure.AllowsPack(Pack(300)));
  Assert.IsFalse(FPure.AllowsPack(Pack(101)));
  Assert.IsFalse(FPure.AllowsPack(Pack(0)));
end;

procedure TTestQ3PureClientPaks.DovrebbeLeggereIChecksumConSegno;
var
  LSums: TArray<Integer>;
begin
  FPure.SetLoadedPaks('-5 +7 2147483647 -2147483648', '');
  LSums := FPure.ServerChecksums;
  Assert.AreEqual<Integer>(4, Length(LSums));
  Assert.AreEqual(-5, LSums[0]);
  Assert.AreEqual(7, LSums[1]);
  Assert.AreEqual(2147483647, LSums[2]);
  Assert.AreEqual(Low(Integer), LSums[3]);
end;

procedure TTestQ3PureClientPaks.DovrebbeConfrontareIChecksumDelPakComeNumeriConSegno;
begin
  // a checksum of the file system is a 32 bit word: the server writes it as a signed number
  FPure.SetLoadedPaks('-1', '');
  Assert.IsTrue(FPure.AllowsPack(Pack($FFFFFFFF)));
  Assert.IsFalse(FPure.AllowsPack(Pack(1)));
end;

procedure TTestQ3PureClientPaks.DovrebbeLeggereUnNumeroCheNonEUnNumeroComeZero;
begin
  // atoi
  FPure.SetLoadedPaks('abc 12x', '');
  Assert.AreEqual<Integer>(2, Length(FPure.ServerChecksums));
  Assert.AreEqual(0, FPure.ServerChecksums[0]);
  Assert.AreEqual(12, FPure.ServerChecksums[1]);
end;

procedure TTestQ3PureClientPaks.ConUnaListaDovrebbeAmmettereDaUnaCartellaSoloIFileCheNonSonoDati;
begin
  FPure.SetLoadedPaks('1', '');
  Assert.IsTrue(FPure.AllowsDirectoryFile('q3config.cfg'));
  Assert.IsTrue(FPure.AllowsDirectoryFile('ui/MAIN.MENU'));
  Assert.IsTrue(FPure.AllowsDirectoryFile('scripts/x.game'));
  Assert.IsTrue(FPure.AllowsDirectoryFile('demos/a.dm_68'));
  Assert.IsTrue(FPure.AllowsDirectoryFile('challenges.dat'));
  Assert.IsFalse(FPure.AllowsDirectoryFile('demos/a.dm_71'));
  Assert.IsFalse(FPure.AllowsDirectoryFile('vm/cgame.qvm'));
  Assert.IsFalse(FPure.AllowsDirectoryFile('textures/a.tga'));
  Assert.IsFalse(FPure.AllowsDirectoryFile('cfg'));
end;

procedure TTestQ3PureClientPaks.ConUnaListaDovrebbeLimitarsiAQuattromilaNovantasei;
var
  LText: AnsiString;
  LIndex: Integer;
begin
  LText := '';
  for LIndex := 1 to 5000 do
    LText := LText + AnsiString(IntToStr(LIndex)) + ' ';
  FPure.SetLoadedPaks(LText, '');
  Assert.AreEqual<Integer>(4096, Length(FPure.ServerChecksums));
end;

procedure TTestQ3PureClientPaks.DovrebbeTenereINomiDeiPak;
begin
  FPure.SetLoadedPaks('1 2', 'pak0 pak1');
  Assert.AreEqual<Integer>(2, Length(FPure.ServerNames));
  Assert.AreEqual('pak1', FPure.ServerNames[1]);
end;

procedure TTestQ3PureClientPaks.DovrebbeLeggereLaSysteminfoDiUnServerPuro;
begin
  FPure.SystemInfoChanged('\sv_pure\1\sv_paks\11 -22 \sv_pakNames\pak0 pak1 \sv_referencedPaks\11 \sv_referencedPakNames\baseoa/pak0');
  Assert.IsTrue(FPure.ConnectedToPureServer);
  Assert.AreEqual<Integer>(2, Length(FPure.ServerChecksums));
  Assert.AreEqual(-22, FPure.ServerChecksums[1]);
  Assert.IsTrue(FPure.AllowsPack(Pack(11)));
  Assert.IsFalse(FPure.AllowsPack(Pack(12)));
end;

procedure TTestQ3PureClientPaks.UnaSysteminfoSenzaPakDovrebbeTogliereLaRestrizione;
begin
  FPure.SystemInfoChanged('\sv_pure\1\sv_paks\11 ');
  Assert.IsTrue(FPure.IsRestricted);
  // the next server is not pure: its sv_paks is empty (or missing)
  FPure.SystemInfoChanged('\sv_pure\0\sv_paks\');
  Assert.IsFalse(FPure.ConnectedToPureServer);
  Assert.IsFalse(FPure.IsRestricted);
  Assert.IsTrue(FPure.AllowsPack(Pack(12)));
end;

procedure TTestQ3PureClientPaks.DovrebbeTenereIPakReferenziatiDalServer;
begin
  FPure.SetReferencedPaks('5 6', 'baseoa/pak0 baseoa/pak1');
  Assert.AreEqual<Integer>(2, Length(FPure.ReferencedChecksums));
  Assert.AreEqual('baseoa/pak1', FPure.ReferencedNames[1]);
  // they do not limit the search list
  Assert.IsFalse(FPure.IsRestricted);
end;

procedure TTestQ3PureClientPaks.IlRiavvioDelFileSystemDovrebbeDareLOrdineDelServer;
begin
  FPure.SetLoadedPaks('3 1 2', '');
  FPure.FileSystemRestarted;
  Assert.AreEqual<Integer>(1, FControl.CallCount);
  Assert.AreEqual<Integer>(3, Length(FControl.Call(0)));
  Assert.AreEqual(3, FControl.Call(0)[0]);
  Assert.AreEqual(2, FControl.Call(0)[2]);
end;

procedure TTestQ3PureClientPaks.UnaListaVuotaDopoUnRiordinoDovrebbeRidareLOrdineDellAvvio;
begin
  FPure.SetLoadedPaks('3 1', '');
  FPure.FileSystemRestarted;
  // "FS search reorder is required": the file system starts again in its own order
  FPure.SetLoadedPaks('', '');
  Assert.AreEqual<Integer>(2, FControl.CallCount);
  Assert.AreEqual<Integer>(0, Length(FControl.Call(1)));
  // and the next time there is nothing to undo
  FPure.SetLoadedPaks('', '');
  Assert.AreEqual<Integer>(2, FControl.CallCount);
end;

procedure TTestQ3PureClientPaks.UnaListaVuotaSenzaRiordinoNonDovrebbeToccareLOrdine;
begin
  FPure.SetLoadedPaks('', '');
  Assert.AreEqual<Integer>(0, FControl.CallCount);
end;

procedure TTestQ3PureClientPaks.DovrebbeRifiutareUnFileSystemNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3PureClientPaks.Create(nil, nil).Free;
    end, EArgumentNilException);
end;

procedure TTestQ3PureClientPaks.DisconnectedDovrebbeSpegnereSoloLoStatoDellaConnessione;
begin
  FPure.SystemInfoChanged('\sv_pure\1\sv_paks\11 ');
  FPure.Disconnected;
  Assert.IsFalse(FPure.ConnectedToPureServer);
  // as the C: the search list stays limited until the next gamestate
  Assert.IsTrue(FPure.IsRestricted);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3PureClientPaks);

end.
