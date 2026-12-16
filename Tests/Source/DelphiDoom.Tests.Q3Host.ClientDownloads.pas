{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the downloads of a        }
{  client (answers worked out on cl_main.c: CL_InitDownloads,                  }
{  CL_NextDownload, CL_DownloadsComplete; cl_parse.c: CL_ParseDownload; and    }
{  files.c: FS_ComparePaks)                                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.ClientDownloads;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Generics.Collections, DelphiDoom.Wad.Fs.Types,
  DelphiDoom.Wad.Fs.Intf, DelphiDoom.Wad.Fs.Search.Intf, DelphiDoom.Q3Host.Download.Intf, DelphiDoom.Q3Host.ClientDownloads,
  DelphiDoom.Q3Host.PureClientPaks, DelphiDoom.Tests.Q3Host.PureClientPaks, DelphiDoom.Tests.Q3Host.DownloadFakes;

type
  /// <summary>A file system that has some paks and counts the restarts</summary>
  TFakeDownloadFileSystem = class(TInterfacedObject, IGameFileSystem)
  strict private
    FChecksums: TArray<Cardinal>;
    FRestarts: Integer;
  public
    /// <summary>IGameFileSystem.Startup</summary>
    procedure Startup;
    /// <summary>IGameFileSystem.Restart</summary>
    procedure Restart;
    /// <summary>IGameFileSystem.Shutdown</summary>
    procedure Shutdown;
    /// <summary>IGameFileSystem.IsInitialized</summary>
    function IsInitialized: Boolean;
    /// <summary>IGameFileSystem.OpenFileRead</summary>
    function OpenFileRead(const ARelativePath: string; AFlags: TGameSearchFlags = [TGameSearchFlag.SearchDirs, TGameSearchFlag.SearchPaks];
      const AGameDir: string = ''): IGameFile;
    /// <summary>IGameFileSystem.ReadFile</summary>
    function ReadFile(const ARelativePath: string; out AData: TBytes): Boolean;
    /// <summary>IGameFileSystem.FileLength</summary>
    function FileLength(const ARelativePath: string): Integer;
    /// <summary>IGameFileSystem.FileIsInPak</summary>
    function FileIsInPak(const ARelativePath: string): Boolean;
    /// <summary>IGameFileSystem.ListFiles</summary>
    function ListFiles(const ARelativePath, AExtension: string; ASort: Boolean = False;
      AFullRelativePath: Boolean = False; const AGameDir: string = ''): TArray<string>;
    /// <summary>IGameFileSystem.ListFilesTree</summary>
    function ListFilesTree(const ARelativePath, AExtension: string; ASort: Boolean = False;
      const AGameDir: string = ''): TArray<string>;
    /// <summary>IGameFileSystem.SearchPaths</summary>
    function SearchPaths: TArray<TGameSearchPath>;
    /// <summary>IGameFileSystem.PackChecksums</summary>
    function PackChecksums: TArray<Cardinal>;
    /// <summary>IGameFileSystem.AddonPackFileNames</summary>
    function AddonPackFileNames: TArray<string>;
    /// <summary>Adds a pak with this checksum to the search list</summary>
    procedure AddPack(AChecksum: Cardinal);
    /// <summary>How many times the file system was restarted</summary>
    property Restarts: Integer read FRestarts;
  end;

  [TestFixture]
  [Category('Q3Host')]
  // stile-ok: S05 finti dei test usati solo da questa unit
  TTestQ3ClientDownloads = class
  strict private
    FDisk: TFakeDownloadDisk;
    FDiskIntf: IInterface;
    FLoader: TFakePackLoader;
    FLoaderIntf: IGamePackLoader;
    FFiles: TFakeDownloadFileSystem;
    FFilesIntf: IGameFileSystem;
    FControl: TFakeSearchControl;
    FControlIntf: IGameSearchControl;
    FPure: TQ3PureClientPaks;
    FPureIntf: IInterface;
    FDownloads: TQ3ClientDownloads;
    FDownloadsIntf: IQ3ClientDownloads;
    FAllowed: Boolean;
    FCommands: TList<string>;
    FPrints: string;
    FPak: TBytes;
    procedure MakeDownloads(const AIdPakFolders: TArray<string>);
    procedure Tell(const AChecksums, ANames: AnsiString);
    function Command(AIndex: Integer): string;
    procedure SendWhole(const AData: TBytes; ABlockSize: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaServiziNonDovrebbeEsistere;
    [Test]
    procedure SenzaPakMancantiNonDovrebbeScaricareNulla;
    [Test]
    procedure SenzaListaDelServerNonDovrebbeScaricareNulla;
    [Test]
    procedure ConIlDownloadSpentoDovrebbeSoloAvvisareDeiPakMancanti;
    [Test]
    procedure ConIlDownloadAccesoDovrebbeChiedereIlPrimoPakMancante;
    [Test]
    procedure IPakDelGiocoNonDovrebberoMaiEssereChiesti;
    [Test]
    procedure UnPakCheHaGiaIlChecksumNonDovrebbeEssereChiesto;
    [Test]
    procedure UnPakConLoStessoNomeEUnAltroChecksumDovrebbeAndareSuUnNomeConIlChecksum;
    [Test]
    procedure OgniBloccoDovrebbeEssereRiconosciutoConNextdl;
    [Test]
    procedure UnBloccoFuoriOrdineNonDovrebbeEssereScritto;
    [Test]
    procedure UnPakCompletoDovrebbeEssereMessoAPostoERiavviareIlFileSystem;
    [Test]
    procedure DopoIlRiavvioDovrebbeChiedereIlGamestateConDonedl;
    [Test]
    procedure DovrebbeChiedereUnPakDopoLAltroNellOrdineDelServer;
    [Test]
    procedure UnFileConMenoByteDiQuelliDelServerDovrebbeEssereRifiutato;
    [Test]
    procedure UnFileCheNonEUnPakDovrebbeEssereRifiutato;
    [Test]
    procedure UnPakConIlChecksumSbagliatoDovrebbeEssereRifiutato;
    [Test]
    procedure UnFileRifiutatoNonDovrebbeRestareSulDisco;
    [Test]
    procedure UnFileRifiutatoNonDovrebbeRiavviareIlFileSystem;
    [Test]
    procedure UnRifiutoDelServerDovrebbeDireDownloadFailedConIlSuoTesto;
    [Test]
    procedure UnPakScaricatoEAncoraMancanteNonDovrebbeEssereRichiestoDiNuovo;
    [Test]
    procedure UnFileCheNonSiPuoCreareDovrebbeSaltarlo;
    [Test]
    procedure UnBloccoSenzaRichiestaDovrebbeFarMandareStopdl;
    [Test]
    procedure CancelDovrebbeLasciareIlDiscoPulito;
    [Test]
    procedure DopoIlRiavvioDovrebbeLasciareIPakDelServerPerPrimi;
  end;

implementation

const
  CHECKSUM = Integer($1234ABCD);
  OTHER_CHECKSUM = Integer($0BADF00D);

{ TFakeDownloadFileSystem }

procedure TFakeDownloadFileSystem.Startup;
begin
end;

procedure TFakeDownloadFileSystem.Restart;
begin
  Inc(FRestarts);
end;

procedure TFakeDownloadFileSystem.Shutdown;
begin
end;

function TFakeDownloadFileSystem.IsInitialized: Boolean;
begin
  Result := True;
end;

function TFakeDownloadFileSystem.OpenFileRead(const ARelativePath: string; AFlags: TGameSearchFlags;
  const AGameDir: string): IGameFile;
begin
  Result := nil;
end;

function TFakeDownloadFileSystem.ReadFile(const ARelativePath: string; out AData: TBytes): Boolean;
begin
  AData := nil;
  Result := False;
end;

function TFakeDownloadFileSystem.FileLength(const ARelativePath: string): Integer;
begin
  Result := -1;
end;

function TFakeDownloadFileSystem.FileIsInPak(const ARelativePath: string): Boolean;
begin
  Result := False;
end;

function TFakeDownloadFileSystem.ListFiles(const ARelativePath, AExtension: string; ASort, AFullRelativePath: Boolean;
  const AGameDir: string): TArray<string>;
begin
  Result := nil;
end;

function TFakeDownloadFileSystem.ListFilesTree(const ARelativePath, AExtension: string; ASort: Boolean;
  const AGameDir: string): TArray<string>;
begin
  Result := nil;
end;

function TFakeDownloadFileSystem.SearchPaths: TArray<TGameSearchPath>;
begin
  Result := nil;
end;

function TFakeDownloadFileSystem.PackChecksums: TArray<Cardinal>;
begin
  Result := FChecksums;
end;

function TFakeDownloadFileSystem.AddonPackFileNames: TArray<string>;
begin
  Result := nil;
end;

procedure TFakeDownloadFileSystem.AddPack(AChecksum: Cardinal);
begin
  FChecksums := FChecksums + [AChecksum];
end;

{ TTestQ3ClientDownloads }

procedure TTestQ3ClientDownloads.Setup;
var
  LIndex: Integer;
begin
  FDisk := TFakeDownloadDisk.Create;
  FDiskIntf := FDisk;
  FLoader := TFakePackLoader.Create(FDisk);
  FLoaderIntf := FLoader;
  FFiles := TFakeDownloadFileSystem.Create;
  FFilesIntf := FFiles;
  FControl := TFakeSearchControl.Create(True);
  FControlIntf := FControl;
  FPure := TQ3PureClientPaks.Create(FControlIntf, nil);
  FPureIntf := FPure;
  FAllowed := True;
  FCommands := TList<string>.Create;
  FPrints := '';
  SetLength(FPak, 250);
  for LIndex := 0 to High(FPak) do
    FPak[LIndex] := Byte(LIndex * 5 + 1);
  FLoader.Know(FPak, Cardinal(CHECKSUM));
  MakeDownloads(['baseq3', 'missionpack', 'baseoa']);
end;

procedure TTestQ3ClientDownloads.TearDown;
begin
  FDownloadsIntf := nil;
  FCommands.Free;
  FPureIntf := nil;
  FControlIntf := nil;
  FFilesIntf := nil;
  FLoaderIntf := nil;
  FDiskIntf := nil;
end;

procedure TTestQ3ClientDownloads.MakeDownloads(const AIdPakFolders: TArray<string>);
var
  LSettings: TQ3ClientDownloadSettings;
begin
  LSettings := Default(TQ3ClientDownloadSettings);
  LSettings.Files := FDisk;
  LSettings.FileSystem := FFilesIntf;
  LSettings.Pure := FPure;
  LSettings.PackLoader := FLoaderIntf;
  LSettings.AllowDownload :=
    function: Boolean
    begin
      Result := FAllowed;
    end;
  LSettings.SendCommand :=
    procedure(ACommand: AnsiString)
    begin
      FCommands.Add(string(ACommand));
    end;
  LSettings.Print :=
    procedure(AText: AnsiString)
    begin
      FPrints := FPrints + string(AText);
    end;
  LSettings.IdPakFolders := AIdPakFolders;
  FDownloads := TQ3ClientDownloads.Create(LSettings);
  FDownloadsIntf := FDownloads;
end;

// what a gamestate says about the paks of a server
procedure TTestQ3ClientDownloads.Tell(const AChecksums, ANames: AnsiString);
begin
  FPure.SetReferencedPaks(AChecksums, ANames);
end;

function TTestQ3ClientDownloads.Command(AIndex: Integer): string;
begin
  Result := '';
  if AIndex < FCommands.Count then
    Result := FCommands[AIndex];
end;

// the file as the server sends it: the blocks, then the empty one
procedure TTestQ3ClientDownloads.SendWhole(const AData: TBytes; ABlockSize: Integer);
var
  LBlock, LOffset, LSize: Integer;
  LPart: TBytes;
begin
  LBlock := 0;
  LOffset := 0;
  while LOffset < Length(AData) do
  begin
    LSize := Length(AData) - LOffset;
    if LSize > ABlockSize then
      LSize := ABlockSize;
    LPart := Copy(AData, LOffset, LSize);
    if LBlock = 0 then
      FDownloads.Block(0, Length(AData), LPart)
    else
      FDownloads.Block(LBlock, 0, LPart);
    Inc(LOffset, LSize);
    Inc(LBlock);
  end;
  FDownloads.Block(LBlock, 0, nil);
end;

procedure TTestQ3ClientDownloads.SenzaServiziNonDovrebbeEsistere;
var
  LSettings: TQ3ClientDownloadSettings;
begin
  LSettings := Default(TQ3ClientDownloadSettings);
  Assert.WillRaise(
    procedure
    begin
      TQ3ClientDownloads.Create(LSettings).Free;
    end, EArgumentNilException);
end;

procedure TTestQ3ClientDownloads.SenzaPakMancantiNonDovrebbeScaricareNulla;
begin
  FFiles.AddPack(Cardinal(CHECKSUM));
  Tell(AnsiString(IntToStr(CHECKSUM)), 'baseoa/zzz-extra');
  Assert.IsFalse(FDownloads.Start);
  Assert.IsFalse(FDownloads.IsActive);
  Assert.AreEqual(0, FCommands.Count);
end;

procedure TTestQ3ClientDownloads.SenzaListaDelServerNonDovrebbeScaricareNulla;
begin
  // a server that sent no information about its paks
  Assert.IsFalse(FDownloads.Start);
  Assert.AreEqual(0, FCommands.Count);
  Assert.AreEqual('', FPrints);
end;

procedure TTestQ3ClientDownloads.ConIlDownloadSpentoDovrebbeSoloAvvisareDeiPakMancanti;
begin
  FAllowed := False;
  Tell(AnsiString(IntToStr(CHECKSUM)), 'baseoa/zzz-extra');
  Assert.IsFalse(FDownloads.Start);
  Assert.AreEqual(0, FCommands.Count);
  Assert.IsTrue(Pos('WARNING: You are missing some files referenced by the server:'#10'baseoa/zzz-extra.pk3'#10, FPrints) > 0, FPrints);
  Assert.IsTrue(Pos('Go to the setting menu to turn on autodownload', FPrints) > 0);
end;

procedure TTestQ3ClientDownloads.ConIlDownloadAccesoDovrebbeChiedereIlPrimoPakMancante;
begin
  Tell(AnsiString(IntToStr(CHECKSUM)), 'baseoa/zzz-extra');
  Assert.IsTrue(FDownloads.Start);
  Assert.IsTrue(FDownloads.IsActive);
  Assert.AreEqual('download baseoa/zzz-extra.pk3', Command(0));
  Assert.IsTrue(Pos('Need paks: baseoa/zzz-extra.pk3', FPrints) > 0, FPrints);
end;

procedure TTestQ3ClientDownloads.IPakDelGiocoNonDovrebberoMaiEssereChiesti;
begin
  Tell('1 2 3', 'baseoa/pak0 baseq3/pak8 missionpack/pak3');
  Assert.IsFalse(FDownloads.Start);
  Assert.AreEqual(0, FCommands.Count);
  // and no warning for them either
  Assert.AreEqual('', FPrints);
end;

procedure TTestQ3ClientDownloads.UnPakCheHaGiaIlChecksumNonDovrebbeEssereChiesto;
begin
  FFiles.AddPack(Cardinal(OTHER_CHECKSUM));
  Tell(AnsiString(IntToStr(OTHER_CHECKSUM) + ' ' + IntToStr(CHECKSUM)), 'baseoa/zzz-have baseoa/zzz-extra');
  Assert.IsTrue(FDownloads.Start);
  Assert.AreEqual('download baseoa/zzz-extra.pk3', Command(0));
end;

procedure TTestQ3ClientDownloads.UnPakConLoStessoNomeEUnAltroChecksumDovrebbeAndareSuUnNomeConIlChecksum;
begin
  FDisk.Put('baseoa/zzz-extra.pk3', [1, 2, 3]);
  Tell(AnsiString(IntToStr(CHECKSUM)), 'baseoa/zzz-extra');
  Assert.IsTrue(FDownloads.Start);
  Assert.AreEqual('download baseoa/zzz-extra.pk3', Command(0));
  SendWhole(FPak, 100);
  // the file that is there is not touched: the new one has the checksum in its name
  Assert.AreEqual<Integer>(3, Length(FDisk.Contents('baseoa/zzz-extra.pk3')));
  Assert.AreEqual<Integer>(250, Length(FDisk.Contents('baseoa/zzz-extra.1234abcd.pk3')));
end;

procedure TTestQ3ClientDownloads.OgniBloccoDovrebbeEssereRiconosciutoConNextdl;
begin
  Tell(AnsiString(IntToStr(CHECKSUM)), 'baseoa/zzz-extra');
  FDownloads.Start;
  SendWhole(FPak, 100);
  // 250 bytes: three blocks and the empty one
  Assert.AreEqual('nextdl 0', Command(1));
  Assert.AreEqual('nextdl 1', Command(2));
  Assert.AreEqual('nextdl 2', Command(3));
  Assert.AreEqual('nextdl 3', Command(4));
end;

procedure TTestQ3ClientDownloads.UnBloccoFuoriOrdineNonDovrebbeEssereScritto;
begin
  Tell(AnsiString(IntToStr(CHECKSUM)), 'baseoa/zzz-extra');
  FDownloads.Start;
  FDownloads.Block(0, 250, Copy(FPak, 0, 100));
  // block 2 before block 1, and block 0 again: neither is acknowledged
  FDownloads.Block(2, 0, Copy(FPak, 200, 50));
  FDownloads.Block(0, 250, Copy(FPak, 0, 100));
  Assert.AreEqual(2, FCommands.Count);
  Assert.AreEqual('nextdl 0', Command(1));
end;

procedure TTestQ3ClientDownloads.UnPakCompletoDovrebbeEssereMessoAPostoERiavviareIlFileSystem;
begin
  Tell(AnsiString(IntToStr(CHECKSUM)), 'baseoa/zzz-extra');
  FDownloads.Start;
  SendWhole(FPak, 100);
  Assert.AreEqual<Integer>(250, Length(FDisk.Contents('baseoa/zzz-extra.pk3')));
  Assert.IsFalse(FDisk.HasTemporary('baseoa/zzz-extra.pk3'), 'the .tmp was renamed');
  Assert.AreEqual(1, FFiles.Restarts);
  Assert.IsFalse(FDownloads.HasFailed);
end;

procedure TTestQ3ClientDownloads.DopoIlRiavvioDovrebbeChiedereIlGamestateConDonedl;
begin
  Tell(AnsiString(IntToStr(CHECKSUM)), 'baseoa/zzz-extra');
  FDownloads.Start;
  SendWhole(FPak, 100);
  Assert.AreEqual('donedl', Command(FCommands.Count - 1));
  // it waits for the gamestate: the client may not load anything yet
  Assert.IsTrue(FDownloads.IsActive);
  // the gamestate is here and the pak is in the search list
  FFiles.AddPack(Cardinal(CHECKSUM));
  Assert.IsFalse(FDownloads.Start);
  Assert.IsFalse(FDownloads.IsActive);
end;

procedure TTestQ3ClientDownloads.DovrebbeChiedereUnPakDopoLAltroNellOrdineDelServer;
begin
  Tell(AnsiString(IntToStr(CHECKSUM) + ' ' + IntToStr(OTHER_CHECKSUM)), 'baseoa/zzz-one baseoa/zzz-two');
  FLoader.Know([9, 9, 9], Cardinal(OTHER_CHECKSUM));
  Assert.IsTrue(FDownloads.Start);
  Assert.AreEqual('download baseoa/zzz-one.pk3', Command(0));
  SendWhole(FPak, 100);
  // the second is asked for when the first is in; the file system starts again only after the last
  Assert.AreEqual('download baseoa/zzz-two.pk3', Command(FCommands.Count - 1));
  Assert.AreEqual(0, FFiles.Restarts);
  SendWhole([9, 9, 9], 100);
  Assert.AreEqual(1, FFiles.Restarts);
  Assert.AreEqual('donedl', Command(FCommands.Count - 1));
end;

procedure TTestQ3ClientDownloads.UnFileConMenoByteDiQuelliDelServerDovrebbeEssereRifiutato;
begin
  Tell(AnsiString(IntToStr(CHECKSUM)), 'baseoa/zzz-extra');
  FDownloads.Start;
  // the server said 250 bytes and the file ends after 100
  FDownloads.Block(0, 250, Copy(FPak, 0, 100));
  FDownloads.Block(1, 0, nil);
  Assert.IsTrue(FDownloads.HasFailed);
  Assert.IsTrue(Pos('Download failed: the file "baseoa/zzz-extra.pk3" is 100 bytes long and the server said 250', FPrints) > 0,
    FPrints);
  Assert.AreEqual(0, FDisk.FileCount);
end;

procedure TTestQ3ClientDownloads.UnFileCheNonEUnPakDovrebbeEssereRifiutato;
begin
  Tell(AnsiString(IntToStr(CHECKSUM)), 'baseoa/zzz-extra');
  FDownloads.Start;
  SendWhole([1, 2, 3, 4], 100);
  Assert.IsTrue(FDownloads.HasFailed);
  Assert.IsTrue(Pos('Download failed: the file "baseoa/zzz-extra.pk3" is not a pak', FPrints) > 0, FPrints);
end;

procedure TTestQ3ClientDownloads.UnPakConIlChecksumSbagliatoDovrebbeEssereRifiutato;
begin
  // the server says another checksum than the one of the file that comes
  Tell(AnsiString(IntToStr(OTHER_CHECKSUM)), 'baseoa/zzz-extra');
  FDownloads.Start;
  SendWhole(FPak, 100);
  Assert.IsTrue(FDownloads.HasFailed);
  Assert.IsTrue(Pos('Download failed: the pak "baseoa/zzz-extra.pk3" has the checksum ' + IntToStr(CHECKSUM) +
    ' and the server said ' + IntToStr(OTHER_CHECKSUM), FPrints) > 0, FPrints);
end;

procedure TTestQ3ClientDownloads.UnFileRifiutatoNonDovrebbeRestareSulDisco;
begin
  Tell(AnsiString(IntToStr(OTHER_CHECKSUM)), 'baseoa/zzz-extra');
  FDownloads.Start;
  SendWhole(FPak, 100);
  Assert.AreEqual(0, FDisk.FileCount);
  Assert.IsFalse(FDisk.HasTemporary('baseoa/zzz-extra.pk3'), 'the .tmp is deleted');
  Assert.AreEqual('stopdl', Command(FCommands.Count - 1));
end;

procedure TTestQ3ClientDownloads.UnFileRifiutatoNonDovrebbeRiavviareIlFileSystem;
begin
  Tell(AnsiString(IntToStr(OTHER_CHECKSUM)), 'baseoa/zzz-extra');
  FDownloads.Start;
  SendWhole(FPak, 100);
  Assert.AreEqual(0, FFiles.Restarts);
  Assert.AreNotEqual('donedl', Command(FCommands.Count - 1));
end;

procedure TTestQ3ClientDownloads.UnRifiutoDelServerDovrebbeDireDownloadFailedConIlSuoTesto;
begin
  Tell(AnsiString(IntToStr(CHECKSUM)), 'baseoa/zzz-extra');
  FDownloads.Start;
  FDownloads.Refused('Could not download "baseoa/zzz-extra.pk3" because autodownloading is disabled on the server.'#10);
  Assert.IsTrue(FDownloads.HasFailed);
  Assert.IsTrue(Pos('Download failed: Could not download "baseoa/zzz-extra.pk3" because autodownloading is disabled on the server.'#10,
    FPrints) > 0, FPrints);
  // and the server is told to stop
  Assert.AreEqual('stopdl', Command(FCommands.Count - 1));
end;

procedure TTestQ3ClientDownloads.UnPakScaricatoEAncoraMancanteNonDovrebbeEssereRichiestoDiNuovo;
var
  LRequests: Integer;
  LCommand: string;
begin
  Tell(AnsiString(IntToStr(CHECKSUM)), 'baseoa/zzz-extra');
  FDownloads.Start;
  SendWhole(FPak, 100);
  // the new gamestate comes and the search list still lacks the checksum
  FDownloads.Start;
  Assert.IsTrue(FDownloads.HasFailed);
  Assert.IsTrue(Pos('the pak "baseoa/zzz-extra.pk3" is still missing after it was downloaded', FPrints) > 0, FPrints);
  LRequests := 0;
  for LCommand in FCommands do
    if LCommand = 'download baseoa/zzz-extra.pk3' then
      Inc(LRequests);
  Assert.AreEqual(1, LRequests);
end;

procedure TTestQ3ClientDownloads.UnFileCheNonSiPuoCreareDovrebbeSaltarlo;
begin
  FDisk.RefuseTemporary := True;
  Tell(AnsiString(IntToStr(CHECKSUM)), 'baseoa/zzz-extra');
  FDownloads.Start;
  FDownloads.Block(0, 250, Copy(FPak, 0, 100));
  Assert.IsTrue(Pos('Could not create baseoa/zzz-extra.pk3.tmp', FPrints) > 0, FPrints);
  Assert.AreEqual('stopdl', Command(1));
end;

procedure TTestQ3ClientDownloads.UnBloccoSenzaRichiestaDovrebbeFarMandareStopdl;
begin
  FDownloads.Block(0, 250, Copy(FPak, 0, 100));
  Assert.IsTrue(Pos('Server sending download, but no download was requested', FPrints) > 0);
  Assert.AreEqual('stopdl', Command(0));
end;

procedure TTestQ3ClientDownloads.CancelDovrebbeLasciareIlDiscoPulito;
begin
  Tell(AnsiString(IntToStr(CHECKSUM)), 'baseoa/zzz-extra');
  FDownloads.Start;
  FDownloads.Block(0, 250, Copy(FPak, 0, 100));
  Assert.IsTrue(FDisk.HasTemporary('baseoa/zzz-extra.pk3'));
  FDownloads.Cancel;
  Assert.IsFalse(FDisk.HasTemporary('baseoa/zzz-extra.pk3'));
  Assert.IsFalse(FDownloads.IsActive);
  Assert.IsFalse(FDownloads.HasFailed);
end;

procedure TTestQ3ClientDownloads.DopoIlRiavvioDovrebbeLasciareIPakDelServerPerPrimi;
begin
  // FileSystemRestarted of the pure client asks the control for the order of the server
  Tell(AnsiString(IntToStr(CHECKSUM)), 'baseoa/zzz-extra');
  FPure.SetLoadedPaks(AnsiString(IntToStr(CHECKSUM)), 'baseoa/zzz-extra');
  FDownloads.Start;
  SendWhole(FPak, 100);
  Assert.AreEqual(1, FControl.CallCount);
  Assert.AreEqual<Integer>(CHECKSUM, FControl.Call(0)[0]);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ClientDownloads);

end.
