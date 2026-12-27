{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - two Quake III programs across a network in memory  }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.NetPlay;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Clock.Intf, DelphiDoom.Quake3.DedicatedServer,
  DelphiDoom.Tests.Quake3.UdpFake, DelphiDoom.Tests.Q3Host.HttpFake;

type
  /// <summary>
  ///   A server (10.0.0.1) and a client (10.0.0.2) as two programs stepped in turns on one manual clock; the data
  ///   are OpenArena's
  /// </summary>
  [TestFixture]
  [Category('Quake3')]
  [Category('OpenArena')]
  TTestQ3NetPlay = class
  strict private
    FNetwork: TQ3FakeUdpNetwork;
    FClock: IClock;
    FServer: TQ3DedicatedServer;
    FClient: TQ3DedicatedServer;
    FServerOutput: TStringBuilder;
    FClientOutput: TStringBuilder;
    FHome: string;
    FHttp: TFakeHttp;
    FHttpIntf: IInterface;
    function OpenArenaFolder: string;
    function CreateProgram(const AArguments: array of string; const AOutput: TStringBuilder;
      AHost: Byte): TQ3DedicatedServer;
    procedure CreateBoth;
    procedure CreatePure(const APure: string);
    procedure MakeOtherCgame;
    procedure MakeExtraPak;
    procedure MakeServerPak;
    procedure CreateDownloading(const AServerAllow, AClientAllow: string; AClientHasPak: Boolean);
    procedure Step(AFrames: Integer);
    procedure StepUntilPlaying;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlClientDovrebbeEntrareNelGiocoDelServer;
    [Test]
    procedure IlClientDovrebbeRitrasmettereLaRichiestaPersa;
    [Test]
    procedure IlServerDovrebbeRispondereAGetinfoEGetstatus;
    [Test]
    procedure DisconnectDovrebbeLiberareIlPostoSulServer;
    [Test]
    procedure IlCongedoDelServerDovrebbeFarTornareIlClient;
    [Test]
    procedure SenzaListenNonSiDovrebbeAprireNessunSocket;
    [Test]
    procedure LocalserversDovrebbeElencareIlServerDellaRete;
    [Test]
    procedure ConProtocollo71IlClientDovrebbeEntrareNelGiocoDiUnServer71;
    [Test]
    procedure UnClient68DovrebbeEssereRifiutatoDaUnServer71;
    [Test]
    procedure DueProgrammiIoquake3DovrebberoGiocareColCanaleConLaSomma;
    [Test]
    procedure UnClient132DovrebbeEntrareInCompatInUnServerIoquake3;
    [Test]
    procedure UnClientIoquake3DovrebbeEssereRifiutatoDaUnServerOpenArena71;
    [Test]
    procedure LocalserversDovrebbeElencareSoloIServerDelloStessoProtocollo;
    [Test]
    procedure GlobalserversDovrebbeChiedereAlMasterERiempireLaListaGlobale;
    [Test]
    procedure UnServerDedicato2InAscoltoDovrebbeMandareHeartbeatAlMasterEAllaChiusura;
    [Test]
    procedure SenzaDedicato2NonDovrebbeMandareNessunHeartbeat;
    [Test]
    procedure IlComandoHeartbeatDovrebbeFarMandareIlHeartbeatAlFotogrammaSeguente;
    [Test]
    procedure UnServer71DovrebbeMandareIlHeartbeatDiIoquake3RispettandoLaPorta;
    [Test]
    procedure UnClientBanditoDovrebbeEssereRifiutatoEIlBanScrittoNelFile;
    [Test]
    procedure UnaEccezioneNelFileDeiBanDovrebbeFarEntrareIlClient;
    [Test]
    procedure GameRestartDovrebbeFarRipartireIlProgrammaSulMod;
    [Test]
    procedure IlMasterDelServerDovrebbeSeguireIlProtocollo;
    [Test]
    procedure UnServerPuroDovrebbeFarEntrareUnClientConIPakGiusti;
    [Test]
    procedure UnServerPuroDovrebbeRifiutareUnClientCheHaLettoUnFileDaUnaCartella;
    [Test]
    procedure UnServerPuroDovrebbeFarEntrareUnClientConUnCgameDiUnAltroPakCheNonVede;
    [Test]
    procedure UnServerNonPuroNonDovrebbeVerificareIPakDelClient;
    [Test]
    procedure SenzaImpostareSvPureIlServerDovrebbeEsserePuroComeNelC;
    [Test]
    procedure SvPureDovrebbeSpegnersiDallaConsole;
    [Test]
    procedure VdrDovrebbeFarRimandareLoStatoEIlClientDovrebbeRimandareCp;
    [Test]
    procedure UnClientDiUnServerPuroNonDovrebbeVedereUnPk3InPiu;
    [Test]
    procedure UnClientDiUnServerNonPuroDovrebbeVedereTuttiIPk3;
    [Test]
    procedure UnClientDiUnServerPuroDovrebbeMettereIPakDelServerPerPrimi;
    [Test]
    procedure UnClientDiUnServerPuroNonDovrebbeLeggereFileDaUnaCartella;
    [Test]
    procedure UnClientSenzaIlPk3DovrebbeScaricarloDaUnServerPuroERiavviareIlFileSystem;
    [Test]
    procedure IlPk3ScaricatoDovrebbeEssereUgualeAQuelloDelServer;
    [Test]
    procedure UnServerSenzaDownloadDovrebbeRifiutareELClientDovrebbeUscire;
    [Test]
    procedure UnClientSenzaDownloadDovrebbeSoloAvvisareDelPk3MancanteESenzaScriverlo;
    [Test]
    procedure UnClientCheHaGiaIlPk3NonDovrebbeScaricareNulla;
    [Test]
    procedure ConSvDlURLIlClientDovrebbeScaricareIlPk3DalWebEdEntrare;
  end;

implementation

uses
  System.IOUtils, System.Zip, DelphiDoom.Clock.ManualClock, DelphiDoom.Quake3.Clock.Adapter, DelphiDoom.Quake3.Types,
  DelphiDoom.Quake3.CommandLine, DelphiDoom.Quake3.Factory, DelphiDoom.Quake3.DummyClient,
  DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Datagram.Intf, DelphiDoom.Q3Host.ServerSnapshots,
  DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Skip;

procedure TTestQ3NetPlay.Setup;
begin
  FNetwork := TQ3FakeUdpNetwork.Create;
  FClock := TManualClock.Create;
  FServerOutput := TStringBuilder.Create;
  FClientOutput := TStringBuilder.Create;
  // the web of the machines: empty unless a test puts a file in it
  FHttp := TFakeHttp.Create;
  FHttpIntf := FHttp;
  // qagame writes its files (games.log): never in the folder of the machine
  FHome := TPath.Combine(TPath.GetTempPath, 'ddq3net_' + TGUID.NewGuid.ToString.Substring(1, 8));
end;

procedure TTestQ3NetPlay.TearDown;
begin
  FreeAndNil(FClient);
  FreeAndNil(FServer);
  FHttpIntf := nil;
  FClientOutput.Free;
  FServerOutput.Free;
  FClock := nil;
  FNetwork.Free;
  if TDirectory.Exists(FHome) then
    TDirectory.Delete(FHome, True);
end;

function TTestQ3NetPlay.OpenArenaFolder: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_OPENARENA');
  if (Result = '') or not TDirectory.Exists(Result) then
    Result := TTestFiles.FindFolderUp('Reference\openarena\openarena-0.8.8');
  if (Result = '') or not TFile.Exists(TPath.Combine(Result, 'baseoa\pak0.pk3')) then
    TTestSkip.Ignore('OpenArena non c''e'' (DELPHIDOOM_OPENARENA o Reference\openarena)');
end;

function TTestQ3NetPlay.CreateProgram(const AArguments: array of string; const AOutput: TStringBuilder;
  AHost: Byte): TQ3DedicatedServer;
var
  LOptions: TQ3ProgramOptions;
  LError: string;
  LArguments: TArray<string>;
  LIndex: Integer;
begin
  // a homepath for each machine
  LArguments := ['-fs_homepath', TPath.Combine(FHome, IntToStr(AHost))];
  for LIndex := 0 to High(AArguments) do
    LArguments := LArguments + [AArguments[LIndex]];
  Assert.IsTrue(TQ3CommandLine.Parse(LArguments, LOptions, LError), LError);
  Result := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(FClock),
    procedure(AText: string)
    begin
      AOutput.Append(AText);
    end, nil, nil, nil, FNetwork.Machine(AHost), FHttp);
end;

// a pak with a cgame of its own in the home folder of the client (host 2): it is searched first
procedure TTestQ3NetPlay.MakeOtherCgame;
var
  LFolder: string;
  LZip: TZipFile;
begin
  LFolder := TPath.Combine(FHome, '2\baseoa');
  TDirectory.CreateDirectory(LFolder);
  LZip := TZipFile.Create;
  try
    LZip.Open(TPath.Combine(LFolder, 'zzz-other.pk3'), zmWrite);
    LZip.Add(TEncoding.ASCII.GetBytes('another cgame'), 'vm/cgame.qvm');
    LZip.Close;
  finally
    LZip.Free;
  end;
end;

// a pak of the client that the server does not have, with a file that no other pak has (it holds no code: the client
// is still a valid pure client)
procedure TTestQ3NetPlay.MakeExtraPak;
var
  LFolder: string;
  LZip: TZipFile;
begin
  LFolder := TPath.Combine(FHome, '2\baseoa');
  TDirectory.CreateDirectory(LFolder);
  LZip := TZipFile.Create;
  try
    LZip.Open(TPath.Combine(LFolder, 'zzz-extra.pk3'), zmWrite);
    LZip.Add(TEncoding.ASCII.GetBytes('only in the extra pak'), 'extra/hello.txt');
    LZip.Close;
  finally
    LZip.Free;
  end;
  TFile.WriteAllText(TPath.Combine(LFolder, 'loose.txt'), 'loose file', TEncoding.ASCII);
end;

procedure TTestQ3NetPlay.CreatePure(const APure: string);
var
  LFolder: string;
begin
  LFolder := OpenArenaFolder;
  FServer := CreateProgram(['-fs_basepath', LFolder, '-noclient', '-listen', '+set', 'sv_pure', APure, '+set',
    'g_gametype', '0', '+map', 'oa_dm1'], FServerOutput, 1);
  FClient := CreateProgram(['-fs_basepath', LFolder, '+connect', '10.0.0.1'], FClientOutput, 2);
end;

procedure TTestQ3NetPlay.CreateBoth;
var
  LFolder: string;
begin
  LFolder := OpenArenaFolder;
  FServer := CreateProgram(['-fs_basepath', LFolder, '-noclient', '-listen', '+set', 'g_gametype', '0', '+map',
    'oa_dm1'], FServerOutput, 1);
  FClient := CreateProgram(['-fs_basepath', LFolder, '+connect', '10.0.0.1'], FClientOutput, 2);
end;

procedure TTestQ3NetPlay.Step(AFrames: Integer);
var
  LFrame: Integer;
begin
  for LFrame := 1 to AFrames do
  begin
    FServer.Parts.Loop.RunFrame;
    FClient.Parts.Loop.RunFrame;
  end;
end;

procedure TTestQ3NetPlay.StepUntilPlaying;
var
  LFrame: Integer;
begin
  LFrame := 0;
  while (LFrame < 300) and ((FClient.Parts.Dummy.Phase <> TQ3DummyClientPhase.Playing) or
    (FClient.Parts.Dummy.Snapshots < 5)) do
  begin
    Step(1);
    Inc(LFrame);
  end;
  Assert.AreEqual<Integer>(Ord(TQ3DummyClientPhase.Playing), Ord(FClient.Parts.Dummy.Phase),
    FServerOutput.ToString + FClientOutput.ToString);
  Assert.IsTrue(FClient.Parts.Dummy.Snapshots >= 5, 'snapshot: ' + IntToStr(FClient.Parts.Dummy.Snapshots));
end;

procedure TTestQ3NetPlay.IlClientDovrebbeEntrareNelGiocoDelServer;
begin
  CreateBoth;
  StepUntilPlaying;
  Step(20);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[0] = TQ3ServerClientPhase.Active, FServerOutput.ToString);
  Assert.IsFalse(FServer.Parts.Server.ClientIsLocal[0]);
  Assert.Contains(FServerOutput.ToString, 'UnnamedPlayer entered the game');
  Assert.IsFalse(FClient.Parts.Server.IsRunning, 'il server del client non gira');
end;

procedure TTestQ3NetPlay.IlClientDovrebbeRitrasmettereLaRichiestaPersa;
begin
  CreateBoth;
  FNetwork.DropNext := 1;
  Step(30);
  Assert.AreEqual<Integer>(Ord(TQ3DummyClientPhase.Connecting), Ord(FClient.Parts.Dummy.Phase));
  StepUntilPlaying;
end;

procedure TTestQ3NetPlay.IlServerDovrebbeRispondereAGetinfoEGetstatus;
var
  LProbe: INetDatagramSocket;
  LServerAddress, LFrom: TNetDatagramAddress;
  LData: TBytes;

  function Ask(const AText: AnsiString): string;
  var
    LPacket: TBytes;
    LRaw: AnsiString;
  begin
    SetLength(LPacket, 4 + Length(AText));
    FillChar(LPacket[0], 4, $FF);
    Move(AText[1], LPacket[4], Length(AText));
    LProbe.Send(LServerAddress, LPacket);
    FServer.Parts.Loop.RunFrame;
    Assert.IsTrue(LProbe.Receive(LFrom, LData), 'nessuna risposta a ' + string(AText));
    SetString(LRaw, PAnsiChar(@LData[4]), Length(LData) - 4);
    Result := string(LRaw);
  end;

var
  LAnswer: string;
begin
  FServer := CreateProgram(['-fs_basepath', OpenArenaFolder, '-noclient', '-listen', '+set', 'g_gametype', '0',
    '+set', 'sv_hostname', 'prova', '+map', 'oa_dm1'], FServerOutput, 1);
  FServer.Parts.Loop.RunFrame;
  LProbe := FNetwork.Open(9, 0);
  LServerAddress := TNetDatagramAddress.Create(10, 0, 0, 1, 27960);
  LAnswer := Ask('getinfo xyz');
  Assert.StartsWith('infoResponse'#10, LAnswer);
  Assert.Contains(LAnswer, '\mapname\oa_dm1');
  Assert.Contains(LAnswer, '\hostname\prova');
  Assert.Contains(LAnswer, '\challenge\xyz');
  Assert.Contains(LAnswer, '\clients\0');
  LAnswer := Ask('getstatus abc');
  Assert.StartsWith('statusResponse'#10, LAnswer);
  Assert.Contains(LAnswer, '\challenge\abc');
end;

procedure TTestQ3NetPlay.DisconnectDovrebbeLiberareIlPostoSulServer;
begin
  CreateBoth;
  StepUntilPlaying;
  FClient.Parts.Console.Buffer.AddText('disconnect'#10);
  Step(5);
  Assert.IsFalse(FClient.Parts.Remote.IsActive);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[0] < TQ3ServerClientPhase.Connected, FServerOutput.ToString);
end;

procedure TTestQ3NetPlay.IlCongedoDelServerDovrebbeFarTornareIlClient;
begin
  CreateBoth;
  StepUntilPlaying;
  FServer.Parts.ServerNetwork.Farewell;
  FClient.Parts.Loop.RunFrame;
  FClient.Parts.Loop.RunFrame;
  Assert.IsFalse(FClient.Parts.Remote.IsActive);
  Assert.Contains(FClientOutput.ToString, 'Server disconnected');
end;

procedure TTestQ3NetPlay.LocalserversDovrebbeElencareIlServerDellaRete;
var
  LFolder, LAddress: string;
  LText: AnsiString;
  LTime: Integer;
begin
  LFolder := OpenArenaFolder;
  FServer := CreateProgram(['-fs_basepath', LFolder, '-noclient', '-listen', '+set', 'g_gametype', '0', '+set',
    'sv_hostname', 'prova', '+map', 'oa_dm1'], FServerOutput, 1);
  FServer.Parts.Loop.RunFrame;
  FClient := CreateProgram(['-fs_basepath', LFolder, '+localservers'], FClientOutput, 2);
  Step(3);
  Assert.AreEqual<Integer>(1, FClient.Parts.LanServers.GetServerCount(0), FClientOutput.ToString);
  Assert.AreEqual('10.0.0.1:27960', string(FClient.Parts.LanServers.GetServerAddressString(0, 0)));
  Assert.Contains(FClientOutput.ToString, 'prova, map oa_dm1');
  // the menus then ask each server how far it is
  FClient.Parts.Console.Buffer.AddText('ping 10.0.0.1:27960'#10);
  Step(3);
  Assert.AreEqual<Integer>(1, FClient.Parts.LanServers.GetPingQueueCount);
  FClient.Parts.LanServers.GetPing(0, LText, LTime);
  LAddress := string(LText);
  Assert.AreEqual('10.0.0.1:27960', LAddress);
  Assert.IsTrue(LTime > 0);
  Assert.Contains(string(FClient.Parts.LanServers.GetServerInfo(0, 0)), '\hostname\prova');
end;

procedure TTestQ3NetPlay.SenzaListenNonSiDovrebbeAprireNessunSocket;
var
  LFrame: Integer;
begin
  FServer := CreateProgram(['-fs_basepath', OpenArenaFolder, '+map', 'oa_dm1'], FServerOutput, 1);
  for LFrame := 1 to 20 do
    FServer.Parts.Loop.RunFrame;
  Assert.AreEqual<Integer>(0, FNetwork.Opened);
end;

procedure TTestQ3NetPlay.ConProtocollo71IlClientDovrebbeEntrareNelGiocoDiUnServer71;
var
  LFolder: string;
begin
  // com_protocol 71 di OpenArena 0.8.8: gli stessi messaggi del 68, cambia il numero nella userinfo e nella serverinfo
  LFolder := OpenArenaFolder;
  FServer := CreateProgram(['-fs_basepath', LFolder, '-noclient', '-listen', '+set', 'com_protocol', '71', '+set',
    'g_gametype', '0', '+map', 'oa_dm1'], FServerOutput, 1);
  FClient := CreateProgram(['-fs_basepath', LFolder, '+set', 'com_protocol', '71', '+connect', '10.0.0.1'],
    FClientOutput, 2);
  StepUntilPlaying;
  Assert.Contains(string(FClient.Parts.Dummy.State.ConfigString(0)), '\protocol\71');
end;

procedure TTestQ3NetPlay.UnClient68DovrebbeEssereRifiutatoDaUnServer71;
var
  LFolder: string;
begin
  LFolder := OpenArenaFolder;
  FServer := CreateProgram(['-fs_basepath', LFolder, '-noclient', '-listen', '+set', 'com_protocol', '71', '+set',
    'g_gametype', '0', '+map', 'oa_dm1'], FServerOutput, 1);
  FClient := CreateProgram(['-fs_basepath', LFolder, '+connect', '10.0.0.1'], FClientOutput, 2);
  Step(40);
  Assert.Contains(FClientOutput.ToString, 'Server uses protocol version 71');
  Assert.AreNotEqual<Integer>(Ord(TQ3DummyClientPhase.Playing), Ord(FClient.Parts.Dummy.Phase));
end;

procedure TTestQ3NetPlay.DueProgrammiIoquake3DovrebberoGiocareColCanaleConLaSomma;
var
  LFolder: string;
begin
  // com_protocol 71 with com_legacyprotocol 68 is ioquake3 on both sides: checksum of the netchan, no xor
  LFolder := OpenArenaFolder;
  FServer := CreateProgram(['-fs_basepath', LFolder, '-noclient', '-listen', '+set', 'com_protocol', '71', '+set',
    'com_legacyprotocol', '68', '+set', 'g_gametype', '0', '+map', 'oa_dm1'], FServerOutput, 1);
  FClient := CreateProgram(['-fs_basepath', LFolder, '+set', 'com_protocol', '71', '+set', 'com_legacyprotocol',
    '68', '+connect', '10.0.0.1'], FClientOutput, 2);
  StepUntilPlaying;
  Assert.IsFalse(FClient.Parts.Dummy.Compat, 'compat del client');
  Assert.IsFalse(FServer.Parts.Server.ClientCompat(0), 'compat del server');
  Assert.Contains(string(FClient.Parts.Dummy.State.ConfigString(0)), '\protocol\71');
end;

procedure TTestQ3NetPlay.UnClient132DovrebbeEntrareInCompatInUnServerIoquake3;
var
  LFolder: string;
begin
  // SV_DirectConnect of ioquake3: protocol 68 = com_legacyprotocol, the channel of 1.32
  LFolder := OpenArenaFolder;
  FServer := CreateProgram(['-fs_basepath', LFolder, '-noclient', '-listen', '+set', 'com_protocol', '71', '+set',
    'com_legacyprotocol', '68', '+set', 'g_gametype', '0', '+map', 'oa_dm1'], FServerOutput, 1);
  FClient := CreateProgram(['-fs_basepath', LFolder, '+connect', '10.0.0.1'], FClientOutput, 2);
  StepUntilPlaying;
  Assert.IsTrue(FClient.Parts.Dummy.Compat);
  Assert.IsTrue(FServer.Parts.Server.ClientCompat(0));
end;

procedure TTestQ3NetPlay.UnClientIoquake3DovrebbeEssereRifiutatoDaUnServerOpenArena71;
var
  LFolder: string;
begin
  // the server of OpenArena answers "challengeResponse n": the client of ioquake3 falls back to 68, refused
  LFolder := OpenArenaFolder;
  FServer := CreateProgram(['-fs_basepath', LFolder, '-noclient', '-listen', '+set', 'com_protocol', '71', '+set',
    'g_gametype', '0', '+map', 'oa_dm1'], FServerOutput, 1);
  FClient := CreateProgram(['-fs_basepath', LFolder, '+set', 'com_protocol', '71', '+set', 'com_legacyprotocol',
    '68', '+connect', '10.0.0.1'], FClientOutput, 2);
  Step(40);
  Assert.Contains(FClientOutput.ToString, 'Server uses protocol version 71');
  Assert.AreNotEqual<Integer>(Ord(TQ3DummyClientPhase.Playing), Ord(FClient.Parts.Dummy.Phase));
end;

procedure TTestQ3NetPlay.UnServerPuroDovrebbeFarEntrareUnClientConIPakGiusti;
begin
  CreatePure('1');
  StepUntilPlaying;
  Step(20);
  Assert.AreEqual('1', string(FServer.Parts.Server.CVarString('sv_pure')));
  Assert.AreNotEqual('', string(FServer.Parts.Server.CVarString('sv_paks')));
  Assert.Contains(string(FServer.Parts.Server.CVarString('sv_pakNames')), 'pak0');
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[0] = TQ3ServerClientPhase.Active, FServerOutput.ToString);
  Assert.DoesNotContain(FServerOutput.ToString, 'Unpure');
end;

procedure TTestQ3NetPlay.UnServerPuroDovrebbeRifiutareUnClientCheHaLettoUnFileDaUnaCartella;
begin
  MakeExtraPak;
  CreatePure('1');
  // a file that is no data and comes from a folder: the client sends a checksum (fs_fakeChkSum) that no server knows
  Assert.IsTrue(FClient.Parts.Files.FileLength('loose.txt') > 0);
  Step(60);
  Assert.Contains(FServerOutput.ToString, 'Unpure client detected. Invalid .PK3 files referenced!');
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[0] < TQ3ServerClientPhase.Connected, FServerOutput.ToString);
  Assert.IsFalse(FClient.Parts.Remote.IsActive, FClientOutput.ToString);
end;

procedure TTestQ3NetPlay.UnServerPuroDovrebbeFarEntrareUnClientConUnCgameDiUnAltroPakCheNonVede;
begin
  // the pak with another cgame is in the search list of the client until the gamestate: then it is left out, the
  // cgame is the one of the server and the client is pure
  MakeOtherCgame;
  CreatePure('1');
  StepUntilPlaying;
  Step(20);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[0] = TQ3ServerClientPhase.Active, FServerOutput.ToString);
  Assert.DoesNotContain(FServerOutput.ToString, 'Unpure');
end;

procedure TTestQ3NetPlay.SenzaImpostareSvPureIlServerDovrebbeEsserePuroComeNelC;
begin
  CreateBoth;
  StepUntilPlaying;
  Step(20);
  Assert.AreEqual('1', string(FServer.Parts.Server.CVarString('sv_pure')));
  Assert.AreNotEqual('', string(FServer.Parts.Server.CVarString('sv_paks')));
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[0] = TQ3ServerClientPhase.Active, FServerOutput.ToString);
  Assert.DoesNotContain(FServerOutput.ToString, 'Unpure');
end;

procedure TTestQ3NetPlay.SvPureDovrebbeSpegnersiDallaConsole;
begin
  CreateBoth;
  // sv_pure e' solo CVAR_SYSTEMINFO, come nel C: niente CVAR_INIT ne' CVAR_ROM
  FServer.Parts.Console.Buffer.AddText('set sv_pure 0'#10);
  FServer.Parts.Loop.RunFrame;
  Assert.AreEqual('0', string(FServer.Parts.Server.CVarString('sv_pure')), FServerOutput.ToString);
end;

procedure TTestQ3NetPlay.UnServerNonPuroNonDovrebbeVerificareIPakDelClient;
begin
  MakeOtherCgame;
  CreatePure('0');
  StepUntilPlaying;
  Step(20);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[0] = TQ3ServerClientPhase.Active, FServerOutput.ToString);
  Assert.DoesNotContain(FServerOutput.ToString, 'Unpure');
end;

procedure TTestQ3NetPlay.VdrDovrebbeFarRimandareLoStatoEIlClientDovrebbeRimandareCp;
var
  LGamestates: Integer;
begin
  CreatePure('1');
  StepUntilPlaying;
  Step(20);
  LGamestates := FClient.Parts.Dummy.State.GamestateCount;
  // CL_ResetPureClientAtServer: the server forgets that the client is pure and sends the gamestate again
  FClient.Parts.Dummy.State.AddReliableCommand('vdr');
  Step(80);
  Assert.IsTrue(FClient.Parts.Dummy.State.GamestateCount > LGamestates, 'gamestate: ' + FClientOutput.ToString);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[0] = TQ3ServerClientPhase.Active, FServerOutput.ToString);
  Assert.DoesNotContain(FServerOutput.ToString, 'Unpure');
  Assert.DoesNotContain(FServerOutput.ToString, 'Cannot validate');
end;

procedure TTestQ3NetPlay.UnClientDiUnServerPuroNonDovrebbeVedereUnPk3InPiu;
begin
  MakeExtraPak;
  CreatePure('1');
  // before the gamestate the client reads from every pak it has
  Assert.IsTrue(FClient.Parts.Files.FileIsInPak('extra/hello.txt'));
  Assert.IsFalse(FClient.Parts.PureClient.ConnectedToPureServer);
  StepUntilPlaying;
  Step(20);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[0] = TQ3ServerClientPhase.Active, FServerOutput.ToString);
  Assert.IsTrue(FClient.Parts.PureClient.ConnectedToPureServer);
  Assert.IsTrue(Length(FClient.Parts.PureClient.ServerChecksums) > 0);
  // FS_PureServerSetLoadedPaks: only the paks of the server are searched
  Assert.IsFalse(FClient.Parts.Files.FileIsInPak('extra/hello.txt'));
  Assert.AreEqual<Integer>(-1, FClient.Parts.Files.FileLength('extra/hello.txt'));
  Assert.IsTrue(FClient.Parts.Files.FileIsInPak('vm/cgame.qvm'));
  Assert.IsTrue(FClient.Parts.Files.FileLength('vm/cgame.qvm') > 0);
end;

procedure TTestQ3NetPlay.UnClientDiUnServerNonPuroDovrebbeVedereTuttiIPk3;
begin
  MakeExtraPak;
  CreatePure('0');
  StepUntilPlaying;
  Step(20);
  Assert.IsFalse(FClient.Parts.PureClient.ConnectedToPureServer);
  Assert.AreEqual<Integer>(0, Length(FClient.Parts.PureClient.ServerChecksums));
  Assert.IsTrue(FClient.Parts.Files.FileIsInPak('extra/hello.txt'));
  Assert.IsTrue(FClient.Parts.Files.FileLength('extra/hello.txt') > 0);
  Assert.IsTrue(FClient.Parts.Files.FileLength('loose.txt') > 0);
end;

procedure TTestQ3NetPlay.UnClientDiUnServerPuroDovrebbeMettereIPakDelServerPerPrimi;
var
  LServerPaks, LClientPaks: string;
begin
  MakeExtraPak;
  CreatePure('1');
  StepUntilPlaying;
  Step(20);
  LServerPaks := string(FServer.Parts.Server.CVarString('sv_paks'));
  LClientPaks := string(FClient.Parts.Paks.LoadedChecksums);
  Assert.AreNotEqual('', LServerPaks);
  // the extra pak is in the list, but after the ones of the server (FS_ReorderPurePaks)
  Assert.AreNotEqual(LServerPaks, LClientPaks);
  Assert.StartsWith(LServerPaks, LClientPaks);
end;

procedure TTestQ3NetPlay.UnClientDiUnServerPuroNonDovrebbeLeggereFileDaUnaCartella;
begin
  MakeExtraPak;
  CreatePure('1');
  // (reading a loose file before the server answers would make the client impure: fs_fakeChkSum)
  StepUntilPlaying;
  // only the files that are no data are read from a folder
  Assert.AreEqual<Integer>(-1, FClient.Parts.Files.FileLength('loose.txt'));
end;

procedure TTestQ3NetPlay.LocalserversDovrebbeElencareSoloIServerDelloStessoProtocollo;
var
  LFolder: string;
begin
  LFolder := OpenArenaFolder;
  FServer := CreateProgram(['-fs_basepath', LFolder, '-noclient', '-listen', '+set', 'com_protocol', '71', '+set',
    'g_gametype', '0', '+map', 'oa_dm1'], FServerOutput, 1);
  FServer.Parts.Loop.RunFrame;
  FClient := CreateProgram(['-fs_basepath', LFolder, '+localservers'], FClientOutput, 2);
  Step(3);
  // CL_ServerInfoPacket: il client 68 non elenca il server 71
  Assert.AreEqual<Integer>(0, FClient.Parts.LanServers.GetServerCount(0), FClientOutput.ToString);
  FreeAndNil(FClient);
  FClient := CreateProgram(['-fs_basepath', LFolder, '+set', 'com_protocol', '71', '+localservers'],
    FClientOutput, 3);
  Step(3);
  Assert.AreEqual<Integer>(1, FClient.Parts.LanServers.GetServerCount(0), FClientOutput.ToString);
end;

procedure TTestQ3NetPlay.GlobalserversDovrebbeChiedereAlMasterERiempireLaListaGlobale;
const
  Q3_AS_GLOBAL = 2;
var
  LMaster: INetDatagramSocket;
  LFrom: TNetDatagramAddress;
  LData, LAnswer: TBytes;
  LText: AnsiString;
begin
  // a master at 10.0.0.9, port 27950 (PORT_MASTER)
  LMaster := FNetwork.Open(9, 27950);
  FClient := CreateProgram(['-fs_basepath', OpenArenaFolder, '+set', 'sv_master1', '10.0.0.9', '+globalservers',
    '+globalservers', '0', '68', 'full'], FClientOutput, 2);
  FClient.Parts.Loop.RunFrame;
  FClient.Parts.Loop.RunFrame;
  Assert.Contains(FClientOutput.ToString, 'usage: globalservers <master# 0-1> <protocol> [keywords]');
  Assert.Contains(FClientOutput.ToString, 'Requesting servers from the master...');
  Assert.IsTrue(LMaster.Receive(LFrom, LData), FClientOutput.ToString);
  SetString(LText, PAnsiChar(@LData[4]), Length(LData) - 4);
  Assert.AreEqual('getservers 68 full', string(LText));
  Assert.AreEqual<Integer>(-1, FClient.Parts.LanServers.GetServerCount(Q3_AS_GLOBAL));
  // getserversResponse with two servers and the end
  LAnswer := [$FF, $FF, $FF, $FF] + TEncoding.ASCII.GetBytes('getserversResponse') +
    [Ord('\'), 10, 0, 0, 1, $6D, $38, Ord('\'), 10, 0, 0, 3, $6D, $39] + TEncoding.ASCII.GetBytes('\EOT');
  LMaster.Send(LFrom, LAnswer);
  FClient.Parts.Loop.RunFrame;
  Assert.Contains(FClientOutput.ToString, '2 servers parsed (total 2)');
  Assert.AreEqual<Integer>(2, FClient.Parts.LanServers.GetServerCount(Q3_AS_GLOBAL));
  Assert.AreEqual('10.0.0.3:27961', string(FClient.Parts.LanServers.GetServerAddressString(Q3_AS_GLOBAL, 1)));
end;

// the datagrams a master at 10.0.0.9 got, as text without the four bytes of the out of band header
function CollectDatagrams(const AMaster: INetDatagramSocket): TArray<string>;
var
  LFrom: TNetDatagramAddress;
  LData: TBytes;
begin
  Result := nil;
  while AMaster.Receive(LFrom, LData) do
  begin
    Assert.IsTrue((Length(LData) >= 4) and (LData[0] = $FF) and (LData[3] = $FF), 'out of band');
    Result := Result + [TEncoding.ASCII.GetString(LData, 4, Length(LData) - 4)];
  end;
end;

procedure TTestQ3NetPlay.UnServerDedicato2InAscoltoDovrebbeMandareHeartbeatAlMasterEAllaChiusura;
var
  LMaster: INetDatagramSocket;
  LTexts: TArray<string>;
  LText: string;
begin
  // a master at 10.0.0.9, port 27950 (PORT_MASTER): the server resolves "10.0.0.9" through its network
  LMaster := FNetwork.Open(9, 27950);
  FServer := CreateProgram(['-fs_basepath', OpenArenaFolder, '-noclient', '-listen', '+set', 'dedicated', '2', '+set',
    'sv_master1', '10.0.0.9', '+set', 'g_gametype', '0', '+map', 'oa_dm1', '-frames', '6'], FServerOutput, 1);
  Assert.AreEqual(Q3_EXIT_OK, FServer.Run, FServerOutput.ToString);
  LTexts := CollectDatagrams(LMaster);
  // one at the start of the level (SV_SpawnServer), none for the next ones (300 seconds), two when the program ends
  Assert.AreEqual(3, Integer(Length(LTexts)), FServerOutput.ToString);
  for LText in LTexts do
    Assert.AreEqual('heartbeat QuakeArena-1'#10, LText);
  Assert.Contains(FServerOutput.ToString, 'Resolving 10.0.0.9');
  Assert.Contains(FServerOutput.ToString, '10.0.0.9 resolved to 10.0.0.9:27950');
end;

procedure TTestQ3NetPlay.SenzaDedicato2NonDovrebbeMandareNessunHeartbeat;
var
  LMaster: INetDatagramSocket;
begin
  LMaster := FNetwork.Open(9, 27950);
  // "dedicated 1" is for lan play; without the variable (0) it is the same
  FServer := CreateProgram(['-fs_basepath', OpenArenaFolder, '-noclient', '-listen', '+set', 'dedicated', '1', '+set',
    'sv_master1', '10.0.0.9', '+set', 'g_gametype', '0', '+map', 'oa_dm1', '-frames', '6'], FServerOutput, 1);
  Assert.AreEqual(Q3_EXIT_OK, FServer.Run, FServerOutput.ToString);
  Assert.AreEqual(0, Integer(Length(CollectDatagrams(LMaster))));
  Assert.DoesNotContain(FServerOutput.ToString, 'Resolving');
end;

procedure TTestQ3NetPlay.IlComandoHeartbeatDovrebbeFarMandareIlHeartbeatAlFotogrammaSeguente;
var
  LMaster: INetDatagramSocket;
  LFrame: Integer;
begin
  LMaster := FNetwork.Open(9, 27950);
  FServer := CreateProgram(['-fs_basepath', OpenArenaFolder, '-noclient', '-listen', '+set', 'dedicated', '2', '+set',
    'sv_master1', '10.0.0.9', '+set', 'g_gametype', '0', '+map', 'oa_dm1'], FServerOutput, 1);
  for LFrame := 1 to 4 do
    FServer.Parts.Loop.RunFrame;
  Assert.AreEqual(1, Integer(Length(CollectDatagrams(LMaster))), 'partenza');
  FServer.Parts.Console.Commands.ExecuteString('heartbeat');
  Assert.AreEqual(0, Integer(Length(CollectDatagrams(LMaster))), 'il comando non invia da solo');
  FServer.Parts.Loop.RunFrame;
  Assert.AreEqual(1, Integer(Length(CollectDatagrams(LMaster))), 'fotogramma seguente');
end;

procedure TTestQ3NetPlay.UnServer71DovrebbeMandareIlHeartbeatDiIoquake3RispettandoLaPorta;
var
  LMaster: INetDatagramSocket;
  LTexts: TArray<string>;
  LText: string;
begin
  // the heartbeat of ioquake3 keeps the port written in the name, which 1.32 ignores
  LMaster := FNetwork.Open(9, 27999);
  FServer := CreateProgram(['-fs_basepath', OpenArenaFolder, '-noclient', '-listen', '+set', 'com_protocol', '71',
    '+set', 'dedicated', '2', '+set', 'sv_master1', '10.0.0.9:27999', '+set', 'g_gametype', '0', '+map', 'oa_dm1',
    '-frames', '6'], FServerOutput, 1);
  Assert.AreEqual(Q3_EXIT_OK, FServer.Run, FServerOutput.ToString);
  LTexts := CollectDatagrams(LMaster);
  Assert.AreEqual(3, Integer(Length(LTexts)), FServerOutput.ToString);
  // the engine of OpenArena: sv_heartbeat and sv_flatline, both "QuakeArena-1"
  for LText in LTexts do
    Assert.AreEqual('heartbeat QuakeArena-1'#10, LText);
  Assert.AreEqual('QuakeArena-1', string(FServer.Parts.Console.CVars.VariableString('sv_flatline')));
  Assert.Contains(FServerOutput.ToString, 'Resolving 10.0.0.9:27999 (IPv4)');
  Assert.Contains(FServerOutput.ToString, '10.0.0.9:27999 resolved to 10.0.0.9:27999');
end;

procedure TTestQ3NetPlay.UnClientBanditoDovrebbeEssereRifiutatoEIlBanScrittoNelFile;
var
  LFolder, LFile: string;
begin
  LFolder := OpenArenaFolder;
  // the client is 10.0.0.2; "banaddr" needs a running server, so it comes after "map"
  FServer := CreateProgram(['-fs_basepath', LFolder, '-noclient', '-listen', '+set', 'g_gametype', '0', '+map',
    'oa_dm1', '+banaddr', '10.0.0.0/24'], FServerOutput, 1);
  FClient := CreateProgram(['-fs_basepath', LFolder, '+connect', '10.0.0.1'], FClientOutput, 2);
  Step(40);
  Assert.Contains(FServerOutput.ToString, 'Added ban: 10.0.0.0/24');
  Assert.Contains(FClientOutput.ToString, 'You are banned from this server.');
  Assert.AreNotEqual<Integer>(Ord(TQ3DummyClientPhase.Playing), Ord(FClient.Parts.Dummy.Phase));
  Assert.AreEqual(0, FServer.Parts.Server.ConnectedCount);
  LFile := TPath.Combine(FHome, '1\baseoa\serverbans.dat');
  Assert.AreEqual('0 10.0.0.0 24'#10, TFile.ReadAllText(LFile, TEncoding.ASCII));
end;

procedure TTestQ3NetPlay.UnaEccezioneNelFileDeiBanDovrebbeFarEntrareIlClient;
var
  LFolder, LBans: string;
begin
  LFolder := OpenArenaFolder;
  // the file of an earlier run: read at the start (rehashbans of SV_Init)
  LBans := TPath.Combine(FHome, '1\baseoa');
  TDirectory.CreateDirectory(LBans);
  TFile.WriteAllText(TPath.Combine(LBans, 'serverbans.dat'), '0 10.0.0.0 24'#10'1 10.0.0.2 32'#10, TEncoding.ASCII);
  FServer := CreateProgram(['-fs_basepath', LFolder, '-noclient', '-listen', '+set', 'g_gametype', '0', '+map',
    'oa_dm1', '+listbans'], FServerOutput, 1);
  FClient := CreateProgram(['-fs_basepath', LFolder, '+connect', '10.0.0.1'], FClientOutput, 2);
  StepUntilPlaying;
  Assert.Contains(FServerOutput.ToString, 'Ban #1: 10.0.0.0/24');
  Assert.Contains(FServerOutput.ToString, 'Except #1: 10.0.0.2/32');
end;

procedure TTestQ3NetPlay.GameRestartDovrebbeFarRipartireIlProgrammaSulMod;
begin
  // Com_GameRestart: the program starts again (TQ3Application.Run) on the new fs_game
  FServer := CreateProgram(['-fs_basepath', OpenArenaFolder, '-noclient', '+set', 'g_gametype', '0', '+map',
    'oa_dm1', '+game_restart', 'mymod', '-frames', '50'], FServerOutput, 1);
  Assert.AreEqual(Q3_EXIT_OK, FServer.Run, FServerOutput.ToString);
  Assert.IsTrue(FServer.Parts.RestartRequested, FServerOutput.ToString);
  Assert.AreEqual('mymod', FServer.Parts.RestartGame);
  Assert.AreEqual('mymod', string(FServer.Parts.Console.CVars.VariableString('fs_game')));
end;

procedure TTestQ3NetPlay.IlMasterDelServerDovrebbeSeguireIlProtocollo;
begin
  // no level, no heartbeat: only the variables the server made
  FServer := CreateProgram(['-fs_basepath', OpenArenaFolder, '-noclient'], FServerOutput, 1);
  Assert.AreEqual('master.quake3arena.com', string(FServer.Parts.Console.CVars.VariableString('sv_master1')));
  Assert.AreEqual('', string(FServer.Parts.Console.CVars.VariableString('sv_master2')));
  Assert.AreEqual(0, FServer.Parts.Console.CVars.VariableIntegerValue('dedicated'));
  FreeAndNil(FServer);
  FServer := CreateProgram(['-fs_basepath', OpenArenaFolder, '-noclient', '+set', 'com_protocol', '71'],
    FServerOutput, 1);
  Assert.AreEqual('dpmaster.deathmask.net', string(FServer.Parts.Console.CVars.VariableString('sv_master1')));
end;

// a pak that only the server has (host 1): it holds a cgame of its own, which the pure server touches (and so
// references: the clients have to download it) and a file to see that it is there
procedure TTestQ3NetPlay.MakeServerPak;
var
  LFolder: string;
  LZip: TZipFile;
begin
  LFolder := TPath.Combine(FHome, '1\baseoa');
  TDirectory.CreateDirectory(LFolder);
  LZip := TZipFile.Create;
  try
    LZip.Open(TPath.Combine(LFolder, 'zzz-dl.pk3'), zmWrite);
    LZip.Add(TEncoding.ASCII.GetBytes('the cgame of the downloaded pak'), 'vm/cgame.qvm');
    LZip.Add(TEncoding.ASCII.GetBytes('hello from the server'), 'dl/hello.txt');
    LZip.Close;
  finally
    LZip.Free;
  end;
end;

// a pure server with the pak above; sv_allowDownload and cl_allowDownload as asked
procedure TTestQ3NetPlay.CreateDownloading(const AServerAllow, AClientAllow: string; AClientHasPak: Boolean);
var
  LFolder: string;
begin
  LFolder := OpenArenaFolder;
  MakeServerPak;
  FServer := CreateProgram(['-fs_basepath', LFolder, '-noclient', '-listen', '+set', 'sv_pure', '1', '+set',
    'sv_allowDownload', AServerAllow, '+set', 'g_gametype', '0', '+map', 'oa_dm1'], FServerOutput, 1);
  if AClientHasPak then
  begin
    // the same pak in the home of the client before it starts
    TDirectory.CreateDirectory(TPath.Combine(FHome, '2\baseoa'));
    TFile.Copy(TPath.Combine(FHome, '1\baseoa\zzz-dl.pk3'), TPath.Combine(FHome, '2\baseoa\zzz-dl.pk3'));
  end;
  FClient := CreateProgram(['-fs_basepath', LFolder, '+set', 'cl_allowDownload', AClientAllow, '+connect',
    '10.0.0.1'], FClientOutput, 2);
end;

procedure TTestQ3NetPlay.UnClientSenzaIlPk3DovrebbeScaricarloDaUnServerPuroERiavviareIlFileSystem;
begin
  CreateDownloading('1', '1', False);
  // the client does not have the pak before
  Assert.IsFalse(FClient.Parts.Files.FileIsInPak('dl/hello.txt'));
  StepUntilPlaying;
  Step(20);
  // the server lists it among the paks it references (the pure server touches its cgame)
  Assert.IsTrue(Pos('baseoa/zzz-dl', string(FServer.Parts.Server.CVarString('sv_referencedPakNames'))) > 0,
    string(FServer.Parts.Server.CVarString('sv_referencedPakNames')));
  Assert.Contains(FClientOutput.ToString, 'Need paks: baseoa/zzz-dl.pk3');
  Assert.Contains(FServerOutput.ToString, 'file "baseoa/zzz-dl.pk3" completed');
  // the file system started again: the new pak is in the search list, and the client is the pure client it had to be
  Assert.IsTrue(FClient.Parts.Files.FileIsInPak('dl/hello.txt'), FClientOutput.ToString);
  Assert.IsTrue(FClient.Parts.PureClient.ConnectedToPureServer);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[0] = TQ3ServerClientPhase.Active, FServerOutput.ToString);
  Assert.DoesNotContain(FServerOutput.ToString, 'Unpure');
  Assert.DoesNotContain(FServerOutput.ToString, 'Cannot validate');
  Assert.IsFalse(FClient.Parts.Dummy.Downloads.HasFailed);
end;

procedure TTestQ3NetPlay.IlPk3ScaricatoDovrebbeEssereUgualeAQuelloDelServer;
var
  LServerFile, LClientFile: string;
  LServerBytes, LClientBytes: TBytes;
begin
  CreateDownloading('1', '1', False);
  StepUntilPlaying;
  LServerFile := TPath.Combine(FHome, '1\baseoa\zzz-dl.pk3');
  LClientFile := TPath.Combine(FHome, '2\baseoa\zzz-dl.pk3');
  Assert.IsTrue(TFile.Exists(LClientFile), FClientOutput.ToString);
  Assert.IsFalse(TFile.Exists(LClientFile + '.tmp'), 'the temporary file is renamed');
  LServerBytes := TFile.ReadAllBytes(LServerFile);
  LClientBytes := TFile.ReadAllBytes(LClientFile);
  Assert.AreEqual<Integer>(Length(LServerBytes), Length(LClientBytes));
  Assert.IsTrue(CompareMem(@LServerBytes[0], @LClientBytes[0], Length(LServerBytes)));
end;

procedure TTestQ3NetPlay.UnServerSenzaDownloadDovrebbeRifiutareELClientDovrebbeUscire;
var
  LFrame: Integer;
begin
  CreateDownloading('0', '1', False);
  LFrame := 0;
  while (LFrame < 300) and (FClient.Parts.Dummy.Phase <> TQ3DummyClientPhase.Failed) do
  begin
    Step(1);
    Inc(LFrame);
  end;
  Assert.AreEqual<Integer>(Ord(TQ3DummyClientPhase.Failed), Ord(FClient.Parts.Dummy.Phase),
    FServerOutput.ToString + FClientOutput.ToString);
  // the text of the server, as the C writes it for a pure server
  Assert.Contains(FClientOutput.ToString, 'Download failed: Could not download "baseoa/zzz-dl.pk3" because autodownloading is disabled on the server.');
  Assert.Contains(FClientOutput.ToString, 'You will need to get this file elsewhere before you can connect to this pure server.');
  Assert.Contains(FServerOutput.ToString, 'download disabled');
  Assert.IsFalse(TFile.Exists(TPath.Combine(FHome, '2\baseoa\zzz-dl.pk3')));
  // the client left: the server frees the slot
  Step(10);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[0] < TQ3ServerClientPhase.Connected, FServerOutput.ToString);
end;

procedure TTestQ3NetPlay.UnClientSenzaDownloadDovrebbeSoloAvvisareDelPk3MancanteESenzaScriverlo;
begin
  CreateDownloading('1', '0', False);
  Step(40);
  Assert.Contains(FClientOutput.ToString, 'WARNING: You are missing some files referenced by the server:');
  Assert.Contains(FClientOutput.ToString, 'baseoa/zzz-dl.pk3');
  Assert.DoesNotContain(FClientOutput.ToString, 'Need paks');
  Assert.IsFalse(TFile.Exists(TPath.Combine(FHome, '2\baseoa\zzz-dl.pk3')));
  Assert.DoesNotContain(FServerOutput.ToString, 'begining');
end;

// ioquake3: a server with sv_dlURL sends the client to the web; the file never goes in band
procedure TTestQ3NetPlay.ConSvDlURLIlClientDovrebbeScaricareIlPk3DalWebEdEntrare;
var
  LFolder, LServerFile, LClientFile: string;
  LBytes: TBytes;
begin
  LFolder := OpenArenaFolder;
  MakeServerPak;
  LServerFile := TPath.Combine(FHome, '1\baseoa\zzz-dl.pk3');
  // the web serves the same file the server has
  FHttp.Put('http://10.0.0.1/oa/baseoa/zzz-dl.pk3', TFile.ReadAllBytes(LServerFile));
  // the address in quotes: Cmd_TokenizeString takes "//" for a comment, as in the C
  FServer := CreateProgram(['-fs_basepath', LFolder, '-noclient', '-listen', '+set', 'sv_pure', '1', '+set',
    'sv_allowDownload', '1', '+set', 'sv_dlURL', '"http://10.0.0.1/oa"', '+set', 'g_gametype', '0', '+map', 'oa_dm1'],
    FServerOutput, 1);
  FClient := CreateProgram(['-fs_basepath', LFolder, '+set', 'cl_allowDownload', '1', '+connect', '10.0.0.1'],
    FClientOutput, 2);
  StepUntilPlaying;
  Step(20);
  Assert.AreEqual<Integer>(1, Length(FHttp.Asked), FClientOutput.ToString);
  Assert.Contains(FClientOutput.ToString, 'URL: http://10.0.0.1/oa/baseoa/zzz-dl.pk3');
  // nothing in band
  Assert.DoesNotContain(FServerOutput.ToString, 'begining');
  LClientFile := TPath.Combine(FHome, '2\baseoa\zzz-dl.pk3');
  Assert.IsTrue(TFile.Exists(LClientFile), FClientOutput.ToString);
  LBytes := TFile.ReadAllBytes(LClientFile);
  Assert.AreEqual<Integer>(Length(TFile.ReadAllBytes(LServerFile)), Length(LBytes));
  Assert.IsTrue(FClient.Parts.Files.FileIsInPak('dl/hello.txt'), FClientOutput.ToString);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[0] = TQ3ServerClientPhase.Active, FServerOutput.ToString);
  Assert.DoesNotContain(FServerOutput.ToString, 'Unpure');
end;

procedure TTestQ3NetPlay.UnClientCheHaGiaIlPk3NonDovrebbeScaricareNulla;
begin
  CreateDownloading('1', '1', True);
  StepUntilPlaying;
  Assert.DoesNotContain(FClientOutput.ToString, 'Need paks');
  Assert.DoesNotContain(FServerOutput.ToString, 'begining');
end;

end.
