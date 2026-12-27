{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - Quake III programs across an IPv4 and an IPv6      }
{  network in memory                                                           }
{                                                                              }
{  There is no answer of the C: the IPv6 addresses of the messages and of the  }
{  logs ("[address]:port") are the ones of the description of ioquake3, and    }
{  nothing here is compared with it. No socket of the machine is opened.       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.NetIpv6;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Clock.Intf, DelphiDoom.Net.Datagram6.Intf,
  DelphiDoom.Quake3.DedicatedServer, DelphiDoom.Tests.Quake3.UdpFake, DelphiDoom.Tests.Quake3.Udp6Fake;

type
  /// <summary>
  ///   A server on IPv4 and IPv6 (10.0.0.1 and ::1), a client on IPv4 (10.0.0.2) and one on IPv6 (fe80::2%7), as
  ///   programs stepped in turns on one manual clock; the data are OpenArena's
  /// </summary>
  [TestFixture]
  [Category('Quake3')]
  [Category('OpenArena')]
  TTestQ3NetIpv6 = class
  strict private
    FNetwork4: TQ3FakeUdpNetwork;
    FNetwork6: TQ3FakeUdp6Network;
    FClock: IClock;
    FServer: TQ3DedicatedServer;
    FClient4: TQ3DedicatedServer;
    FClient6: TQ3DedicatedServer;
    FServerOutput: TStringBuilder;
    FClient4Output: TStringBuilder;
    FClient6Output: TStringBuilder;
    FHome: string;
    function OpenArenaFolder: string;
    function Machine6(const AText: string; AScopeId: Cardinal): INetUdp6;
    function CreateProgram(const AArguments: array of string; const AOutput: TStringBuilder; AHost: Byte;
      const AUdp6: INetUdp6): TQ3DedicatedServer;
    procedure CreateServer(const AUdp6: INetUdp6);
    procedure Step(AFrames: Integer);
    procedure StepUntilBothPlaying;
    function SlotOfIp(const APrefix: string): Integer;
    function Ask(const AProbe: INetDatagramSocket6; const AText: AnsiString): string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnClientIpv6EUnClientIpv4DovrebberoGiocareSulloStessoServerPer300Fotogrammi;
    [Test]
    procedure UnClientIpv6DovrebbeUscireSenzaDisturbareQuelloIpv4;
    [Test]
    procedure IlServerDovrebbeRispondereSuIpv6AGetinfoGetstatusEGetchallenge;
    [Test]
    procedure UnaMacchinaSenzaIpv6DovrebbeLasciareIlServerSoloSuIpv4;
    [Test]
    procedure SenzaReteIpv6UnIndirizzoIpv6NonDovrebbeEssereUnServer;
    [Test]
    procedure GlobalserversConUnMasterIpv6DovrebbeMandareGetserversExtELeggereLaRisposta;
    [Test]
    procedure GlobalserversConUnMasterIpv4DovrebbeRestareAGetserversAncheConLaReteIpv6;
    [Test]
    procedure UnDiluvioDiMittentiIpv6FalsiNonDovrebbeTogliereIlClientIpv6;
    [Test]
    procedure ConnectPerNomeSoloIpv6DovrebbeGiocareSulSocketIpv6;
    [Test]
    procedure UnMasterIpv6DovrebbeRicevereIlBattitoDelServer;
    [Test]
    procedure RconConUnIndirizzoIpv6DovrebbeEseguireIlComandoERispondere;
    [Test]
    procedure RconConUnIndirizzoIpv6SenzaReteIpv6DovrebbeDirloSenzaEseguire;
    [Test]
    procedure LocalserversDovrebbeTrovareIlServerNelGruppoMulticastIpv6;
    [Test]
    procedure UnGruppoMulticastNonValidoDovrebbeSpegnereIlMulticast;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Quake3.Clock.Adapter, DelphiDoom.Quake3.Types,
  DelphiDoom.Quake3.CommandLine, DelphiDoom.Quake3.Factory, DelphiDoom.Quake3.DummyClient,
  DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Datagram.Intf, DelphiDoom.Net.Datagram6.Types,
  DelphiDoom.Q3Host.ServerSnapshots, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Skip;

const
  // the game of OpenArena refuses a second player with the guid of the first
  GUID6 = 'FEDCBA9876543210FEDCBA9876543210';

procedure TTestQ3NetIpv6.Setup;
begin
  FNetwork4 := TQ3FakeUdpNetwork.Create;
  FNetwork6 := TQ3FakeUdp6Network.Create;
  FClock := TManualClock.Create;
  FServerOutput := TStringBuilder.Create;
  FClient4Output := TStringBuilder.Create;
  FClient6Output := TStringBuilder.Create;
  // qagame writes its files (games.log): never in the folder of the machine
  FHome := TPath.Combine(TPath.GetTempPath, 'ddq3ip6_' + TGUID.NewGuid.ToString.Substring(1, 8));
end;

procedure TTestQ3NetIpv6.TearDown;
begin
  FreeAndNil(FClient6);
  FreeAndNil(FClient4);
  FreeAndNil(FServer);
  FClient6Output.Free;
  FClient4Output.Free;
  FServerOutput.Free;
  FClock := nil;
  FNetwork6.Free;
  FNetwork4.Free;
  if TDirectory.Exists(FHome) then
    TDirectory.Delete(FHome, True);
end;

function TTestQ3NetIpv6.OpenArenaFolder: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_OPENARENA');
  if (Result = '') or not TDirectory.Exists(Result) then
    Result := TTestFiles.FindFolderUp('Reference\openarena\openarena-0.8.8');
  if (Result = '') or not TFile.Exists(TPath.Combine(Result, 'baseoa\pak0.pk3')) then
    TTestSkip.Ignore('OpenArena non c''e'' (DELPHIDOOM_OPENARENA o Reference\openarena)');
end;

function TTestQ3NetIpv6.Machine6(const AText: string; AScopeId: Cardinal): INetUdp6;
begin
  Result := FNetwork6.Machine(Ip6Address(AText, AScopeId, 0));
end;

function TTestQ3NetIpv6.CreateProgram(const AArguments: array of string; const AOutput: TStringBuilder;
  AHost: Byte; const AUdp6: INetUdp6): TQ3DedicatedServer;
var
  LOptions: TQ3ProgramOptions;
  LError: string;
  LArguments: TArray<string>;
  LIndex: Integer;
begin
  LArguments := ['-fs_basepath', OpenArenaFolder, '-fs_homepath', TPath.Combine(FHome, IntToStr(AHost))];
  for LIndex := 0 to High(AArguments) do
    LArguments := LArguments + [AArguments[LIndex]];
  Assert.IsTrue(TQ3CommandLine.Parse(LArguments, LOptions, LError), LError);
  Result := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(FClock),
    procedure(AText: string)
    begin
      AOutput.Append(AText);
    end, nil, nil, nil, FNetwork4.Machine(AHost), nil, AUdp6);
end;

procedure TTestQ3NetIpv6.CreateServer(const AUdp6: INetUdp6);
begin
  FServer := CreateProgram(['-noclient', '-listen', '+set', 'g_gametype', '0', '+map', 'oa_dm1'], FServerOutput, 1,
    AUdp6);
end;

procedure TTestQ3NetIpv6.Step(AFrames: Integer);
var
  LFrame: Integer;
begin
  for LFrame := 1 to AFrames do
  begin
    FServer.Parts.Loop.RunFrame;
    if Assigned(FClient4) then
      FClient4.Parts.Loop.RunFrame;
    if Assigned(FClient6) then
      FClient6.Parts.Loop.RunFrame;
  end;
end;

procedure TTestQ3NetIpv6.StepUntilBothPlaying;
var
  LFrame: Integer;
begin
  LFrame := 0;
  while (LFrame < 400) and ((FClient4.Parts.Dummy.Phase <> TQ3DummyClientPhase.Playing) or
    (FClient6.Parts.Dummy.Phase <> TQ3DummyClientPhase.Playing) or (FClient4.Parts.Dummy.Snapshots < 5) or
    (FClient6.Parts.Dummy.Snapshots < 5)) do
  begin
    Step(1);
    Inc(LFrame);
  end;
  Assert.AreEqual<Integer>(Ord(TQ3DummyClientPhase.Playing), Ord(FClient4.Parts.Dummy.Phase),
    'IPv4: ' + FServerOutput.ToString + FClient4Output.ToString);
  Assert.AreEqual<Integer>(Ord(TQ3DummyClientPhase.Playing), Ord(FClient6.Parts.Dummy.Phase),
    'IPv6: ' + FServerOutput.ToString + FClient6Output.ToString);
end;

// the slot whose "ip" of the userinfo starts so
function TTestQ3NetIpv6.SlotOfIp(const APrefix: string): Integer;
var
  LSlot: Integer;
  LInfo: string;
begin
  for LSlot := 0 to 3 do
    if FServer.Parts.Server.ClientPhase[LSlot] <> TQ3ServerClientPhase.Free then
    begin
      LInfo := string(FServer.Parts.Server.ServerState.GetUserinfo(LSlot));
      if Pos('\ip\' + APrefix, LInfo) > 0 then
        Exit(LSlot);
    end;
  Result := -1;
end;

procedure TTestQ3NetIpv6.UnClientIpv6EUnClientIpv4DovrebberoGiocareSulloStessoServerPer300Fotogrammi;
var
  LSlot4, LSlot6: Integer;
  LFrames: Integer;
begin
  CreateServer(Machine6('::1', 0));
  FClient4 := CreateProgram(['+connect', '10.0.0.1'], FClient4Output, 2, nil);
  FClient6 := CreateProgram(['+set', 'cl_guid', GUID6, '+connect', '[::1]:27960'], FClient6Output, 3,
    Machine6('fe80::2', 7));
  StepUntilBothPlaying;
  // 300 frames in all
  LFrames := 0;
  while LFrames < 300 do
  begin
    Step(1);
    Inc(LFrames);
  end;
  Assert.AreEqual(2, FServer.Parts.Server.ConnectedCount, FServerOutput.ToString);
  LSlot4 := SlotOfIp('10.0.0.2:');
  LSlot6 := SlotOfIp('[fe80::2%7]:');
  Assert.IsTrue(LSlot4 >= 0, 'il client IPv4 ha l''ip nello userinfo: ' + FServerOutput.ToString);
  Assert.IsTrue(LSlot6 >= 0, 'il client IPv6 ha l''ip [addr%scope]:porta nello userinfo');
  Assert.AreNotEqual(LSlot4, LSlot6);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[LSlot4] = TQ3ServerClientPhase.Active, 'IPv4 attivo');
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[LSlot6] = TQ3ServerClientPhase.Active, 'IPv6 attivo');
  Assert.IsFalse(FServer.Parts.Server.ClientIsLocal[LSlot6]);
  Assert.IsTrue(FClient4.Parts.Dummy.Snapshots >= 250, 'snapshot IPv4: ' + IntToStr(FClient4.Parts.Dummy.Snapshots));
  Assert.IsTrue(FClient6.Parts.Dummy.Snapshots >= 250, 'snapshot IPv6: ' + IntToStr(FClient6.Parts.Dummy.Snapshots));
  // the server opened its two sockets, the IPv6 client one
  Assert.Contains(FServerOutput.ToString, 'listening on IPv6 UDP port 27960');
  Assert.AreEqual(2, FNetwork6.Opened);
  Assert.Contains(FClient6Output.ToString, '[::1]:27960 resolved to [::1]:27960');
end;

procedure TTestQ3NetIpv6.UnClientIpv6DovrebbeUscireSenzaDisturbareQuelloIpv4;
var
  LSlot4, LSlot6, LBefore: Integer;
begin
  CreateServer(Machine6('::1', 0));
  FClient4 := CreateProgram(['+connect', '10.0.0.1'], FClient4Output, 2, nil);
  FClient6 := CreateProgram(['+set', 'cl_guid', GUID6, '+connect', '[::1]:27960'], FClient6Output, 3,
    Machine6('fe80::2', 7));
  StepUntilBothPlaying;
  Step(20);
  LSlot4 := SlotOfIp('10.0.0.2:');
  LSlot6 := SlotOfIp('[fe80::2%7]:');
  FClient6.Parts.Console.Buffer.AddText('disconnect'#10);
  Step(5);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[LSlot6] < TQ3ServerClientPhase.Connected, FServerOutput.ToString);
  Assert.AreEqual(1, FServer.Parts.Server.ConnectedCount);
  LBefore := FClient4.Parts.Dummy.Snapshots;
  Step(20);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[LSlot4] = TQ3ServerClientPhase.Active);
  Assert.IsTrue(FClient4.Parts.Dummy.Snapshots > LBefore + 10, 'il client IPv4 continua');
end;

function TTestQ3NetIpv6.Ask(const AProbe: INetDatagramSocket6; const AText: AnsiString): string;
var
  LPacket, LData: TBytes;
  LFrom: TNetDatagramAddress6;
  LRaw: AnsiString;
begin
  SetLength(LPacket, 4 + Length(AText));
  FillChar(LPacket[0], 4, $FF);
  Move(AText[1], LPacket[4], Length(AText));
  AProbe.Send(Ip6Address('::1', 0, 27960), LPacket);
  FServer.Parts.Loop.RunFrame;
  Assert.IsTrue(AProbe.Receive(LFrom, LData), 'nessuna risposta a ' + string(AText));
  // the answer goes back on the family and to the address it came from
  Assert.AreEqual<Word>(27960, LFrom.Port);
  SetString(LRaw, PAnsiChar(@LData[4]), Length(LData) - 4);
  Result := string(LRaw);
end;

procedure TTestQ3NetIpv6.IlServerDovrebbeRispondereSuIpv6AGetinfoGetstatusEGetchallenge;
var
  LProbe: INetDatagramSocket6;
  LAnswer: string;
begin
  CreateServer(Machine6('::1', 0));
  FServer.Parts.Loop.RunFrame;
  LProbe := Machine6('fe80::5', 7).Open(TNetDatagramAddress6.AnyHost(0));
  LAnswer := Ask(LProbe, 'getinfo xyz');
  Assert.StartsWith('infoResponse'#10, LAnswer);
  Assert.Contains(LAnswer, '\mapname\oa_dm1');
  Assert.Contains(LAnswer, '\challenge\xyz');
  LAnswer := Ask(LProbe, 'getstatus abc');
  Assert.StartsWith('statusResponse'#10, LAnswer);
  Assert.Contains(LAnswer, '\challenge\abc');
  LAnswer := Ask(LProbe, 'getchallenge');
  Assert.StartsWith('challengeResponse', LAnswer);
end;

procedure TTestQ3NetIpv6.UnaMacchinaSenzaIpv6DovrebbeLasciareIlServerSoloSuIpv4;
var
  LProbe: INetDatagramSocket;
  LFrom: TNetDatagramAddress;
  LData: TBytes;
  LPacket: TBytes;
begin
  FNetwork6.FailOpen := True;
  CreateServer(Machine6('::1', 0));
  FServer.Parts.Loop.RunFrame;
  Assert.Contains(FServerOutput.ToString, 'no IPv6 socket on UDP port 27960');
  Assert.AreEqual(0, FNetwork6.Opened);
  LProbe := FNetwork4.Open(9, 0);
  LPacket := [$FF, $FF, $FF, $FF] + TEncoding.ASCII.GetBytes('getinfo q');
  LProbe.Send(TNetDatagramAddress.Create(10, 0, 0, 1, 27960), LPacket);
  FServer.Parts.Loop.RunFrame;
  Assert.IsTrue(LProbe.Receive(LFrom, LData), 'IPv4 risponde');
end;

procedure TTestQ3NetIpv6.SenzaReteIpv6UnIndirizzoIpv6NonDovrebbeEssereUnServer;
begin
  FClient4 := CreateProgram(['+connect', '[::1]:27960'], FClient4Output, 2, nil);
  FClient4.Parts.Loop.RunFrame;
  FClient4.Parts.Loop.RunFrame;
  Assert.Contains(FClient4Output.ToString, 'Bad server address');
  Assert.IsFalse(FClient4.Parts.Remote.IsActive);
end;

procedure TTestQ3NetIpv6.GlobalserversConUnMasterIpv6DovrebbeMandareGetserversExtELeggereLaRisposta;
const
  Q3_AS_GLOBAL = 2;
var
  LMaster: INetDatagramSocket6;
  LFrom: TNetDatagramAddress6;
  LData, LAnswer: TBytes;
  LText: AnsiString;
  LIp6: TArray<Byte>;
begin
  FNetwork6.AddName('master6.test', Ip6Address('fd00::9', 0, 0));
  LMaster := Machine6('fd00::9', 0).Open(TNetDatagramAddress6.AnyHost(27950));
  FClient6 := CreateProgram(['+set', 'sv_master1', 'master6.test', '+globalservers', '0', '68', 'full'], FClient6Output,
    3, Machine6('fe80::2', 7));
  FClient6.Parts.Loop.RunFrame;
  FClient6.Parts.Loop.RunFrame;
  Assert.Contains(FClient6Output.ToString, 'Requesting servers from the master...');
  Assert.IsTrue(LMaster.Receive(LFrom, LData), FClient6Output.ToString);
  SetString(LText, PAnsiChar(@LData[4]), Length(LData) - 4);
  Assert.AreEqual('getserversExt Quake3Arena 68 full', string(LText));
  Assert.AreEqual<Integer>(-1, FClient6.Parts.LanServers.GetServerCount(Q3_AS_GLOBAL));
  // one IPv4 server and one IPv6 one, then the end
  LIp6 := [$FD, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, $07];
  LAnswer := [$FF, $FF, $FF, $FF] + TEncoding.ASCII.GetBytes('getserversExtResponse') +
    [Ord('\'), 10, 0, 0, 4, $6D, $38, Ord('/')] + LIp6 + [$6D, $39] + TEncoding.ASCII.GetBytes('\EOT') + [0, 0, 0];
  LMaster.Send(LFrom, LAnswer);
  FClient6.Parts.Loop.RunFrame;
  Assert.AreEqual<Integer>(2, FClient6.Parts.LanServers.GetServerCount(Q3_AS_GLOBAL), 'IPv4 e IPv6 nella lista');
  Assert.AreEqual('10.0.0.4:27960', string(FClient6.Parts.LanServers.GetServerAddressString(Q3_AS_GLOBAL, 0)));
  Assert.AreEqual('[fd00::7]:27961', string(FClient6.Parts.LanServers.GetServerAddressString(Q3_AS_GLOBAL, 1)));
  Assert.AreEqual<Integer>(1, Length(FClient6.Parts.Browser.Ipv6Servers), 'il server IPv6 e'' tenuto da parte');
  Assert.AreEqual<Word>(27961, FClient6.Parts.Browser.Ipv6Servers[0].Port);
end;

procedure TTestQ3NetIpv6.GlobalserversConUnMasterIpv4DovrebbeRestareAGetserversAncheConLaReteIpv6;
var
  LMaster: INetDatagramSocket;
  LFrom: TNetDatagramAddress;
  LData: TBytes;
  LText: AnsiString;
begin
  LMaster := FNetwork4.Open(9, 27950);
  FClient6 := CreateProgram(['+set', 'sv_master1', '10.0.0.9', '+globalservers', '0', '68', 'full'], FClient6Output, 3,
    Machine6('fe80::2', 7));
  FClient6.Parts.Loop.RunFrame;
  FClient6.Parts.Loop.RunFrame;
  Assert.IsTrue(LMaster.Receive(LFrom, LData), FClient6Output.ToString);
  SetString(LText, PAnsiChar(@LData[4]), Length(LData) - 4);
  Assert.AreEqual('getservers 68 full', string(LText));
end;

procedure TTestQ3NetIpv6.UnDiluvioDiMittentiIpv6FalsiNonDovrebbeTogliereIlClientIpv6;
const
  // more than the 4096 peers of the table, all between two frames (two packets of the client)
  FLOOD_COUNT = 5000;
var
  LSlot6, LBefore, LIndex, LFrame: Integer;
  LFake, LServer: TNetDatagramAddress6;
begin
  CreateServer(Machine6('::1', 0));
  FClient4 := CreateProgram(['+connect', '10.0.0.1'], FClient4Output, 2, nil);
  FClient6 := CreateProgram(['+set', 'cl_guid', GUID6, '+connect', '[::1]:27960'], FClient6Output, 3,
    Machine6('fe80::2', 7));
  StepUntilBothPlaying;
  Step(5);
  LSlot6 := SlotOfIp('[fe80::2%7]:');
  Assert.IsTrue(LSlot6 >= 0);
  LServer := Ip6Address('::1', 0, 27960);
  for LIndex := 1 to FLOOD_COUNT do
  begin
    LFake := Ip6Address('fd00::', 0, 40000);
    LFake.Ip[13] := Byte(LIndex shr 16);
    LFake.Ip[14] := Byte(LIndex shr 8);
    LFake.Ip[15] := Byte(LIndex);
    // one byte: neither connectionless nor a sequenced packet, the server ignores it after the channel mapped it
    FNetwork6.Send(LFake, LServer, TBytes.Create(1));
  end;
  LBefore := FClient6.Parts.Dummy.Snapshots;
  Step(30);
  Assert.IsTrue(FServer.Parts.Peers.Count <= 4096);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[LSlot6] = TQ3ServerClientPhase.Active, FServerOutput.ToString);
  Assert.AreEqual<Integer>(Ord(TQ3DummyClientPhase.Playing), Ord(FClient6.Parts.Dummy.Phase),
    FClient6Output.ToString);
  Assert.IsTrue(FClient6.Parts.Dummy.Snapshots > LBefore + 10,
    Format('snapshot IPv6 dopo il diluvio: %d, prima %d', [FClient6.Parts.Dummy.Snapshots, LBefore]));
  Assert.AreEqual(1, FServer.Parts.Peers.PinnedCount, 'il server fissa il peer del client IPv6');
  // when the client goes its peer is released
  FClient6.Parts.Console.Buffer.AddText('disconnect'#10);
  LFrame := 0;
  while (LFrame < 50) and (FServer.Parts.Peers.PinnedCount > 0) do
  begin
    Step(1);
    Inc(LFrame);
  end;
  Assert.AreEqual(0, FServer.Parts.Peers.PinnedCount, 'il peer del client uscito e'' rilasciato');
end;

procedure TTestQ3NetIpv6.ConnectPerNomeSoloIpv6DovrebbeGiocareSulSocketIpv6;
var
  LFrame: Integer;
begin
  FNetwork6.AddName('server6.test', Ip6Address('::1', 0, 0));
  CreateServer(Machine6('::1', 0));
  FClient6 := CreateProgram(['+connect', 'server6.test:27960'], FClient6Output, 3, Machine6('fe80::2', 7));
  LFrame := 0;
  while (LFrame < 400) and (FClient6.Parts.Dummy.Phase <> TQ3DummyClientPhase.Playing) do
  begin
    Step(1);
    Inc(LFrame);
  end;
  Assert.AreEqual<Integer>(Ord(TQ3DummyClientPhase.Playing), Ord(FClient6.Parts.Dummy.Phase),
    FServerOutput.ToString + FClient6Output.ToString);
  Assert.Contains(FClient6Output.ToString, 'server6.test:27960 resolved to [::1]:27960');
  Assert.IsTrue(SlotOfIp('[fe80::2%7]:') >= 0, FServerOutput.ToString);
end;

procedure TTestQ3NetIpv6.UnMasterIpv6DovrebbeRicevereIlBattitoDelServer;
var
  LMaster: INetDatagramSocket6;
  LFrom: TNetDatagramAddress6;
  LData: TBytes;
  LText: AnsiString;
begin
  LMaster := Machine6('fd00::9', 0).Open(TNetDatagramAddress6.AnyHost(27950));
  FServer := CreateProgram(['-noclient', '-listen', '+set', 'g_gametype', '0', '+set', 'dedicated', '2', '+set',
    'sv_master1', 'fd00::9', '+map', 'oa_dm1'], FServerOutput, 1, Machine6('::1', 0));
  Step(3);
  Assert.IsTrue(LMaster.Receive(LFrom, LData), FServerOutput.ToString);
  SetString(LText, PAnsiChar(@LData[4]), Length(LData) - 4);
  Assert.AreEqual('heartbeat QuakeArena-1'#10, string(LText));
  Assert.AreEqual<Word>(27960, LFrom.Port);
  Assert.Contains(FServerOutput.ToString, 'fd00::9 resolved to [fd00::9]:27950');
  // the two of the shutdown
  FServer.Parts.Server.MasterShutdown;
  Assert.IsTrue(LMaster.Receive(LFrom, LData));
  Assert.IsTrue(LMaster.Receive(LFrom, LData));
  Assert.IsFalse(LMaster.Receive(LFrom, LData), 'niente altro');
end;

procedure TTestQ3NetIpv6.RconConUnIndirizzoIpv6DovrebbeEseguireIlComandoERispondere;
begin
  CreateServer(Machine6('::1', 0));
  FServer.Parts.Console.Buffer.AddText('set rconPassword segreto'#10);
  FClient6 := CreateProgram(['+set', 'rconPassword', 'segreto', '+set', 'rconAddress', '[::1]:27960'], FClient6Output,
    3, Machine6('fe80::2', 7));
  // past the half second in which the first "rcon" is ignored
  Step(20);
  FClient6.Parts.Console.Buffer.AddText('rcon sv_hostname "da ipv6"'#10);
  // a second "rcon" within half a second is ignored
  Step(20);
  FClient6.Parts.Console.Buffer.AddText('rcon status'#10);
  Step(15);
  Assert.AreEqual('da ipv6', string(FServer.Parts.Server.CVarString('sv_hostname')), FServerOutput.ToString);
  Assert.Contains(FServerOutput.ToString, 'Rcon from [fe80::2%7]:');
  Assert.Contains(FClient6Output.ToString, 'map: oa_dm1');
end;

procedure TTestQ3NetIpv6.RconConUnIndirizzoIpv6SenzaReteIpv6DovrebbeDirloSenzaEseguire;
begin
  CreateServer(Machine6('::1', 0));
  FClient4 := CreateProgram(['+set', 'rconPassword', 'segreto', '+set', 'rconAddress', '[::1]:27960'], FClient4Output,
    2, nil);
  Step(20);
  FClient4.Parts.Console.Buffer.AddText('rcon status'#10);
  Step(5);
  Assert.Contains(FClient4Output.ToString, 'Bad server address');
  Assert.DoesNotContain(FServerOutput.ToString, 'Rcon from');
end;

// the default of net_mcast6addr (NET_MULTICAST_IP6 of net_ip.c of ioquake3)
function DefaultGroup: TNetIp6Bytes;
begin
  Result := Ip6Address('ff04::696f:7175:616b:6533', 0, 0).Ip;
end;

procedure TTestQ3NetIpv6.LocalserversDovrebbeTrovareIlServerNelGruppoMulticastIpv6;
begin
  CreateServer(Machine6('fd00::1', 0));
  Assert.AreEqual(0, FNetwork6.GroupMembers(DefaultGroup), 'not before the server runs');
  FServer.Parts.Loop.RunFrame;
  Assert.AreEqual(1, FNetwork6.GroupMembers(DefaultGroup), 'NET_JoinMulticast6 in SV_Startup');
  FClient6 := CreateProgram(['+localservers'], FClient6Output, 3, Machine6('fd00::3', 0));
  Step(10);
  Assert.Contains(FClient6Output.ToString, 'Server [fd00::1]:27960: ', FClient6Output.ToString);
  FServer.Parts.Server.Shutdown;
  Assert.AreEqual(0, FNetwork6.GroupMembers(DefaultGroup), 'NET_LeaveMulticast6 in SV_Shutdown');
end;

procedure TTestQ3NetIpv6.UnGruppoMulticastNonValidoDovrebbeSpegnereIlMulticast;
begin
  FServer := CreateProgram(['-noclient', '-listen', '+set', 'net_mcast6addr', 'nogroup', '+set', 'g_gametype', '0',
    '+map', 'oa_dm1'], FServerOutput, 1, Machine6('fd00::1', 0));
  FServer.Parts.Loop.RunFrame;
  Assert.Contains(FServerOutput.ToString, 'WARNING: NET_JoinMulticast6: Incorrect multicast address given, ' +
    'please set cvar net_mcast6addr to a sane value.');
  Assert.AreEqual(3 or 8, FServer.Parts.Console.CVars.VariableIntegerValue('net_enabled'), 'NET_DISABLEMCAST');
  Assert.AreEqual(0, FNetwork6.GroupMembers(DefaultGroup));
end;

end.
