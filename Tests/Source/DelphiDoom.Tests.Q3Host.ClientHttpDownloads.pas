{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the download of the paks  }
{  over HTTP (sv_dlURL) and its fall back in band. No source of ioquake3 in    }
{  Reference\: the answers are worked out on the texts of openarena.exe and on }
{  the DLF_* bits declared in TQ3ClientDownloads                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.ClientHttpDownloads;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Generics.Collections, DelphiDoom.Wad.Fs.Intf,
  DelphiDoom.Wad.Fs.Search.Intf, DelphiDoom.Q3Host.Download.Intf, DelphiDoom.Q3Host.ClientDownloads,
  DelphiDoom.Q3Host.PureClientPaks, DelphiDoom.Tests.Q3Host.PureClientPaks, DelphiDoom.Tests.Q3Host.DownloadFakes,
  DelphiDoom.Tests.Q3Host.ClientDownloads, DelphiDoom.Tests.Q3Host.HttpFake;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3ClientHttpDownloads = class
  strict private
    FDisk: TFakeDownloadDisk;
    FDiskIntf: IInterface;
    FLoader: TFakePackLoader;
    FLoaderIntf: IGamePackLoader;
    FFiles: TFakeDownloadFileSystem;
    FFilesIntf: IGameFileSystem;
    FControlIntf: IGameSearchControl;
    FPure: TQ3PureClientPaks;
    FPureIntf: IInterface;
    FHttp: TFakeHttp;
    FHttpIntf: IInterface;
    FDownloads: TQ3ClientDownloads;
    FDownloadsIntf: IQ3ClientDownloads;
    FClientFlags: Integer;
    FServerInfo: AnsiString;
    FCommands: TList<string>;
    FPrints: string;
    FPak: TBytes;
    procedure MakeDownloads(AWithHttp: Boolean);
    procedure StartOne;
    procedure RunFrames(ACount: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ConSvDlURLDovrebbeScaricareDallIndirizzoEMettereAPostoIlPak;
    [Test]
    procedure ConHttpNonDovrebbeChiedereIlFileAlServer;
    [Test]
    procedure IlFileDovrebbeArrivareAPezziUnoPerFrame;
    [Test]
    procedure IlClientCheNonVuoleHttpDovrebbeAvvisareEScaricareInBanda;
    [Test]
    procedure UnServerCheNonVuoleHttpDovrebbeFarScaricareInBanda;
    [Test]
    procedure SenzaSvDlURLDovrebbeAvvisareEScaricareInBanda;
    [Test]
    procedure SenzaWebDovrebbeAvvisareCheCurlNonCEEScaricareInBanda;
    [Test]
    procedure UnErroreHttpDovrebbeFarFallireIlDownloadConCodiceEUrl;
    [Test]
    procedure ConIlBit4SenzaHttpIlDownloadDovrebbeFallire;
    [Test]
    procedure IlBit2DaSoloNonDovrebbeAccendereIDownload;
    [Test]
    procedure UnPakConIlChecksumSbagliatoViaHttpDovrebbeEssereRifiutato;
    [Test]
    procedure CancelDovrebbeFermareIlTrasferimento;
    [Test]
    procedure LIndirizzoDovrebbeEssereTagliatoA255Caratteri;
  end;

implementation

const
  CHECKSUM = Integer($1234ABCD);
  URL = 'http://maps.example/oa';

procedure TTestQ3ClientHttpDownloads.Setup;
var
  LIndex: Integer;
begin
  FDisk := TFakeDownloadDisk.Create;
  FDiskIntf := FDisk;
  FLoader := TFakePackLoader.Create(FDisk);
  FLoaderIntf := FLoader;
  FFiles := TFakeDownloadFileSystem.Create;
  FFilesIntf := FFiles;
  FControlIntf := TFakeSearchControl.Create(True);
  FPure := TQ3PureClientPaks.Create(FControlIntf, nil);
  FPureIntf := FPure;
  FHttp := TFakeHttp.Create;
  FHttpIntf := FHttp;
  FCommands := TList<string>.Create;
  FPrints := '';
  FClientFlags := 1;
  FServerInfo := AnsiString('\sv_allowDownload\1\sv_dlURL\' + URL + '\mapname\oa_dm1');
  SetLength(FPak, 250);
  for LIndex := 0 to High(FPak) do
    FPak[LIndex] := Byte(LIndex * 7 + 3);
  FLoader.Know(FPak, Cardinal(CHECKSUM));
  FHttp.Put(URL + '/baseoa/zzz-web.pk3', FPak);
  FPure.SetReferencedPaks(AnsiString(IntToStr(CHECKSUM)), 'baseoa/zzz-web');
  MakeDownloads(True);
end;

procedure TTestQ3ClientHttpDownloads.TearDown;
begin
  FDownloadsIntf := nil;
  FCommands.Free;
  FHttpIntf := nil;
  FPureIntf := nil;
  FControlIntf := nil;
  FFilesIntf := nil;
  FLoaderIntf := nil;
  FDiskIntf := nil;
end;

procedure TTestQ3ClientHttpDownloads.MakeDownloads(AWithHttp: Boolean);
var
  LSettings: TQ3ClientDownloadSettings;
begin
  LSettings := Default(TQ3ClientDownloadSettings);
  LSettings.Files := FDisk;
  LSettings.FileSystem := FFilesIntf;
  LSettings.Pure := FPure;
  LSettings.PackLoader := FLoaderIntf;
  LSettings.AllowDownload :=
    function: Integer
    begin
      Result := FClientFlags;
    end;
  LSettings.ServerInfo :=
    function: AnsiString
    begin
      Result := FServerInfo;
    end;
  if AWithHttp then
    LSettings.Http := FHttp;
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
  LSettings.IdPakFolders := ['baseq3', 'missionpack', 'baseoa'];
  FDownloadsIntf := nil;
  FDownloads := TQ3ClientDownloads.Create(LSettings);
  FDownloadsIntf := FDownloads;
end;

procedure TTestQ3ClientHttpDownloads.StartOne;
begin
  Assert.IsTrue(FDownloads.Start, FPrints);
end;

procedure TTestQ3ClientHttpDownloads.RunFrames(ACount: Integer);
var
  LFrame: Integer;
begin
  for LFrame := 1 to ACount do
    FDownloads.Frame;
end;

procedure TTestQ3ClientHttpDownloads.ConSvDlURLDovrebbeScaricareDallIndirizzoEMettereAPostoIlPak;
begin
  StartOne;
  // CL_cURL_BeginDownload: "sv_dlURL/remote name"
  Assert.AreEqual<Integer>(1, Length(FHttp.Asked));
  Assert.AreEqual(URL + '/baseoa/zzz-web.pk3', FHttp.Asked[0]);
  Assert.IsTrue(Pos('URL: ' + URL + '/baseoa/zzz-web.pk3', FPrints) > 0, FPrints);
  RunFrames(5);
  Assert.AreEqual<Integer>(250, Length(FDisk.Contents('baseoa/zzz-web.pk3')));
  Assert.IsFalse(FDisk.HasTemporary('baseoa/zzz-web.pk3'));
  // the end is the one of a download in band: the file system starts again and the gamestate is asked for
  Assert.AreEqual(1, FFiles.Restarts);
  Assert.AreEqual('donedl', FCommands.Last);
  Assert.IsTrue(FDownloads.IsActive, 'the client waits for the gamestate');
  Assert.IsFalse(FDownloads.HasFailed);
end;

procedure TTestQ3ClientHttpDownloads.ConHttpNonDovrebbeChiedereIlFileAlServer;
begin
  StartOne;
  RunFrames(5);
  Assert.AreEqual<Integer>(1, FCommands.Count, string.Join(',', FCommands.ToArray));
  Assert.AreEqual('donedl', FCommands[0]);
end;

procedure TTestQ3ClientHttpDownloads.IlFileDovrebbeArrivareAPezziUnoPerFrame;
begin
  StartOne;
  // 250 bytes in pieces of 100: the third frame brings the last ones and the end
  RunFrames(2);
  Assert.AreEqual(0, FFiles.Restarts);
  Assert.AreEqual<Integer>(0, Length(FDisk.Contents('baseoa/zzz-web.pk3')));
  RunFrames(1);
  Assert.AreEqual(1, FFiles.Restarts);
end;

procedure TTestQ3ClientHttpDownloads.IlClientCheNonVuoleHttpDovrebbeAvvisareEScaricareInBanda;
begin
  FClientFlags := 3;
  StartOne;
  Assert.AreEqual<Integer>(0, Length(FHttp.Asked));
  Assert.IsTrue(Pos('WARNING: server allows download redirection, but it disabled by client configuration ' +
    '(cl_allowDownload is 3)', FPrints) > 0, FPrints);
  Assert.AreEqual('download baseoa/zzz-web.pk3', FCommands[0]);
end;

procedure TTestQ3ClientHttpDownloads.UnServerCheNonVuoleHttpDovrebbeFarScaricareInBanda;
begin
  FServerInfo := AnsiString('\sv_allowDownload\3\sv_dlURL\' + URL);
  StartOne;
  Assert.AreEqual<Integer>(0, Length(FHttp.Asked));
  Assert.IsTrue(Pos('WARNING: server does not allow download redirection (sv_allowDownload is 3)', FPrints) > 0,
    FPrints);
  Assert.AreEqual('download baseoa/zzz-web.pk3', FCommands[0]);
end;

procedure TTestQ3ClientHttpDownloads.SenzaSvDlURLDovrebbeAvvisareEScaricareInBanda;
begin
  FServerInfo := '\sv_allowDownload\1';
  StartOne;
  Assert.AreEqual<Integer>(0, Length(FHttp.Asked));
  Assert.IsTrue(Pos('WARNING: server allows download redirection, but does not have sv_dlURL set', FPrints) > 0,
    FPrints);
  Assert.AreEqual('download baseoa/zzz-web.pk3', FCommands[0]);
end;

procedure TTestQ3ClientHttpDownloads.SenzaWebDovrebbeAvvisareCheCurlNonCEEScaricareInBanda;
begin
  MakeDownloads(False);
  StartOne;
  Assert.IsTrue(Pos('WARNING: could not load cURL library', FPrints) > 0, FPrints);
  Assert.AreEqual('download baseoa/zzz-web.pk3', FCommands[0]);
end;

procedure TTestQ3ClientHttpDownloads.UnErroreHttpDovrebbeFarFallireIlDownloadConCodiceEUrl;
begin
  FServerInfo := '\sv_allowDownload\1\sv_dlURL\http://maps.example/missing';
  StartOne;
  RunFrames(1);
  Assert.IsTrue(FDownloads.HasFailed);
  Assert.IsTrue(Pos('Download failed: Download Error: HTTP response code said error Code: 404 URL: ' +
    'http://maps.example/missing/baseoa/zzz-web.pk3', FPrints) > 0, FPrints);
  // no second try in band, as the ERR_DROP of the C
  Assert.AreEqual<Integer>(-1, FCommands.IndexOf('download baseoa/zzz-web.pk3'));
  Assert.IsFalse(FDisk.HasTemporary('baseoa/zzz-web.pk3'));
  Assert.AreEqual(0, FFiles.Restarts);
end;

procedure TTestQ3ClientHttpDownloads.ConIlBit4SenzaHttpIlDownloadDovrebbeFallire;
begin
  FClientFlags := 7;
  StartOne;
  Assert.IsTrue(FDownloads.HasFailed);
  Assert.IsTrue(Pos('Download failed: UDP Downloads are disabled on your client. (cl_allowDownload is 7)', FPrints) > 0,
    FPrints);
  Assert.AreEqual<Integer>(-1, FCommands.IndexOf('download baseoa/zzz-web.pk3'));
end;

procedure TTestQ3ClientHttpDownloads.IlBit2DaSoloNonDovrebbeAccendereIDownload;
begin
  // ioquake3: only bit 1 allows the downloads (1.32 took any value that is not 0)
  FClientFlags := 2;
  Assert.IsFalse(FDownloads.Start);
  Assert.IsTrue(Pos('WARNING: You are missing some files referenced by the server:', FPrints) > 0, FPrints);
  Assert.AreEqual<Integer>(0, Length(FHttp.Asked));
end;

procedure TTestQ3ClientHttpDownloads.UnPakConIlChecksumSbagliatoViaHttpDovrebbeEssereRifiutato;
var
  LOther: TBytes;
begin
  LOther := Copy(FPak);
  LOther[0] := LOther[0] xor $FF;
  FLoader.Know(LOther, $0BADF00D);
  FHttp.Put(URL + '/baseoa/zzz-web.pk3', LOther);
  StartOne;
  RunFrames(5);
  Assert.IsTrue(FDownloads.HasFailed);
  Assert.IsTrue(Pos('has the checksum', FPrints) > 0, FPrints);
  Assert.AreEqual<Integer>(0, FDisk.FileCount);
  Assert.IsFalse(FDisk.HasTemporary('baseoa/zzz-web.pk3'));
end;

procedure TTestQ3ClientHttpDownloads.CancelDovrebbeFermareIlTrasferimento;
begin
  StartOne;
  RunFrames(1);
  FDownloads.Cancel;
  Assert.IsTrue(FHttp.Last.Cancelled);
  Assert.IsFalse(FDownloads.IsActive);
  Assert.IsFalse(FDisk.HasTemporary('baseoa/zzz-web.pk3'));
  RunFrames(3);
  Assert.AreEqual(0, FFiles.Restarts);
end;

procedure TTestQ3ClientHttpDownloads.LIndirizzoDovrebbeEssereTagliatoA255Caratteri;
var
  LLong: string;
begin
  // clc.sv_dlURL is a char[MAX_CVAR_VALUE_STRING]
  LLong := 'http://h/' + StringOfChar('a', 300);
  FServerInfo := AnsiString('\sv_allowDownload\1\sv_dlURL\' + LLong);
  StartOne;
  Assert.AreEqual(Copy(LLong, 1, 255) + '/baseoa/zzz-web.pk3', FHttp.Asked[0]);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ClientHttpDownloads);

end.
