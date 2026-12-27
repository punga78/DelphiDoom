{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - Quake III programs over real Winsock sockets on    }
{  the loopback (127.0.0.1 and ::1)                                            }
{                                                                              }
{  Same scenarios as Tests.Quake3.NetIpv6 and NetPlay, with the network of     }
{  Windows instead of the network in memory. Only 127.0.0.1 and ::1 are        }
{  used, the server takes the port Windows gives (net_port 0), nothing         }
{  leaves the machine. The IPv6 tests are ignored, not passed, when the        }
{  machine cannot open a socket on ::1.                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.NetWinsock;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Clock.Intf, DelphiDoom.Net.Datagram.Intf,
  DelphiDoom.Net.Datagram6.Types, DelphiDoom.Net.Datagram6.Intf,
  DelphiDoom.Quake3.DedicatedServer, DelphiDoom.Tests.Quake3.Udp6Recording;

type
  /// <summary>
  ///   A server on 127.0.0.1 (and ::1) and clients that "connect" to it, as programs stepped in turns on one manual
  ///   clock; the data are OpenArena's. The datagrams are real: a client frame may have its answer only in one of
  ///   the next frames, so the tests wait for a state (at most a few hundred frames), never for a time
  /// </summary>
  [TestFixture]
  [Category('Quake3')]
  [Category('OpenArena')]
  [Category('loopback')]
  TTestQ3NetWinsock = class
  strict private
    FUdp: INetUdp;
    FUdp6: INetUdp6;
    FClock: IClock;
    FServer: TQ3DedicatedServer;
    FClient4: TQ3DedicatedServer;
    FClient6: TQ3DedicatedServer;
    FServerOutput: TStringBuilder;
    FClient4Output: TStringBuilder;
    FClient6Output: TStringBuilder;
    FHome: string;
    FBlocker: INetDatagramSocket;
    FRecording6: IRecordingUdp6;
    function OpenArenaFolder: string;
    function CreateProgram(const AArguments: array of string; const AOutput: TStringBuilder; AHost: Byte;
      const AUdp6: INetUdp6): TQ3DedicatedServer;
    procedure RequireIpv6;
    procedure CreateServer(AWithIpv6: Boolean; const AExtra: array of string);
    function ServerPort: Integer;
    function ServerPort6: Integer;
    procedure Step(AFrames: Integer);
    procedure StepUntilPlaying(const AClient: TQ3DedicatedServer; const AOutput: TStringBuilder);
    function SlotOfIp(const APrefix: string): Integer;
    procedure ExpectPlaying(const AClient: TQ3DedicatedServer; const AOutput: TStringBuilder);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnClientIpv4DovrebbeGiocarePer300FotogrammiSuUnSocketVero;
    [Test]
    procedure UnClientDovrebbeConnettersiAlServerPerNomeLocalhost;
    [Test]
    procedure UnClientIpv6DovrebbeGiocarePer300FotogrammiSuUnSocketVero;
    [Test]
    procedure UnClientIpv4EUnoIpv6DovrebberoGiocareInsiemeSulSocketDoppio;
    [Test]
    procedure UnClientIpv6ChiusoDiBottoNonDovrebbeFermareIlServerNeIlClientIpv4;
    [Test]
    procedure LaPortaZeroDovrebbeDareAlServerUnaPortaDelSistemaLiberataAllaChiusura;
    [Test]
    procedure UnaPortaOccupataDovrebbeFarAprireLaSuccessiva;
    [Test]
    procedure IlServerSuLoopbackNonDovrebbeAprireIpv6SuTutteLeInterfacce;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Quake3.Clock.Adapter, DelphiDoom.Quake3.Types,
  DelphiDoom.Quake3.CommandLine, DelphiDoom.Quake3.Factory, DelphiDoom.Quake3.DummyClient,
  DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Transport.Types,
  DelphiDoom.Net.Datagram.WinsockUdp, DelphiDoom.Net.Datagram6.WinsockUdp, DelphiDoom.Q3Host.ServerSnapshots,
  DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Skip;

const
  // the game of OpenArena refuses a second player with the guid of the first
  GUID6 = 'FEDCBA9876543210FEDCBA9876543210';
  // frames to wait for a state before the test fails
  MAX_WAIT_FRAMES = 600;

procedure TTestQ3NetWinsock.Setup;
begin
  FUdp := TWinsockUdp.Create;
  FUdp6 := TWinsockUdp6.Create;
  FClock := TManualClock.Create;
  FServerOutput := TStringBuilder.Create;
  FClient4Output := TStringBuilder.Create;
  FClient6Output := TStringBuilder.Create;
  // qagame writes its files (games.log): never in the folder of the machine
  FHome := TPath.Combine(TPath.GetTempPath, 'ddq3ws_' + TGUID.NewGuid.ToString.Substring(1, 8));
end;

procedure TTestQ3NetWinsock.TearDown;
begin
  // the sockets close with the programs
  FreeAndNil(FClient6);
  FreeAndNil(FClient4);
  FreeAndNil(FServer);
  FBlocker := nil;
  FClient6Output.Free;
  FClient4Output.Free;
  FServerOutput.Free;
  FClock := nil;
  FUdp6 := nil;
  FUdp := nil;
  if TDirectory.Exists(FHome) then
    TDirectory.Delete(FHome, True);
end;

function TTestQ3NetWinsock.OpenArenaFolder: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_OPENARENA');
  if (Result = '') or not TDirectory.Exists(Result) then
    Result := TTestFiles.FindFolderUp('Reference\openarena\openarena-0.8.8');
  if (Result = '') or not TFile.Exists(TPath.Combine(Result, 'baseoa\pak0.pk3')) then
    TTestSkip.Ignore('OpenArena non c''e'' (DELPHIDOOM_OPENARENA o Reference\openarena)');
end;

procedure TTestQ3NetWinsock.RequireIpv6;
var
  LProbe: INetDatagramSocket6;
begin
  try
    LProbe := FUdp6.Open(TNetDatagramAddress6.Loopback(0));
  except
    on E: ENetException do
      TTestSkip.Ignore('IPv6 non disponibile su ::1 su questa macchina: ' + E.Message);
  end;
  LProbe := nil;
end;

function TTestQ3NetWinsock.CreateProgram(const AArguments: array of string; const AOutput: TStringBuilder;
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
    end, nil, nil, nil, FUdp, nil, AUdp6);
end;

// net_ip 127.0.0.1 keeps the server on the loopback; net_port 0 asks Windows for the port
procedure TTestQ3NetWinsock.CreateServer(AWithIpv6: Boolean; const AExtra: array of string);
var
  LArguments: TArray<string>;
  LIndex: Integer;
begin
  // net_enabled 11 = IPv4, IPv6 and NET_DISABLEMCAST: a real socket never joins a multicast group of the machine
  LArguments := ['-noclient', '-listen', '+set', 'net_ip', '127.0.0.1', '+set', 'net_port', '0', '+set', 'net_port6',
    '0', '+set', 'net_enabled', '11', '+set', 'g_gametype', '0', '+map', 'oa_dm1'];
  for LIndex := 0 to High(AExtra) do
    LArguments := LArguments + [AExtra[LIndex]];
  if AWithIpv6 then
    FServer := CreateProgram(LArguments, FServerOutput, 1, FUdp6)
  else
    FServer := CreateProgram(LArguments, FServerOutput, 1, nil);
end;

function TTestQ3NetWinsock.ServerPort: Integer;
begin
  Result := FServer.Parts.ListenSocket.LocalPort;
end;

// net_port6 0: the IPv6 port is another one Windows gives, as net_port6 says
function TTestQ3NetWinsock.ServerPort6: Integer;
begin
  Result := FServer.Parts.ListenSocket6.LocalPort;
  Assert.AreEqual(Result, FServer.Parts.Console.CVars.VariableIntegerValue('net_port6'), 'net_port6 dice la porta');
end;

procedure TTestQ3NetWinsock.Step(AFrames: Integer);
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

procedure TTestQ3NetWinsock.StepUntilPlaying(const AClient: TQ3DedicatedServer; const AOutput: TStringBuilder);
var
  LFrame: Integer;
begin
  LFrame := 0;
  while (LFrame < MAX_WAIT_FRAMES) and ((AClient.Parts.Dummy.Phase <> TQ3DummyClientPhase.Playing) or
    (AClient.Parts.Dummy.Snapshots < 5)) do
  begin
    Step(1);
    Inc(LFrame);
  end;
  ExpectPlaying(AClient, AOutput);
end;

procedure TTestQ3NetWinsock.ExpectPlaying(const AClient: TQ3DedicatedServer; const AOutput: TStringBuilder);
begin
  Assert.AreEqual<Integer>(Ord(TQ3DummyClientPhase.Playing), Ord(AClient.Parts.Dummy.Phase),
    FServerOutput.ToString + AOutput.ToString);
end;

function TTestQ3NetWinsock.SlotOfIp(const APrefix: string): Integer;
var
  LSlot: Integer;
begin
  for LSlot := 0 to 3 do
    if FServer.Parts.Server.ClientPhase[LSlot] <> TQ3ServerClientPhase.Free then
      if Pos('\ip\' + APrefix, string(FServer.Parts.Server.ServerState.GetUserinfo(LSlot))) > 0 then
        Exit(LSlot);
  Result := -1;
end;

procedure TTestQ3NetWinsock.UnClientIpv4DovrebbeGiocarePer300FotogrammiSuUnSocketVero;
var
  LSlot, LFrames: Integer;
begin
  CreateServer(False, []);
  Assert.IsTrue(ServerPort <> 0, 'Windows ha dato una porta');
  Assert.IsTrue(ServerPort <> 27960, 'non la porta fissa');
  FClient4 := CreateProgram(['+connect', '127.0.0.1:' + IntToStr(ServerPort)], FClient4Output, 2, nil);
  StepUntilPlaying(FClient4, FClient4Output);
  for LFrames := 1 to 300 do
    Step(1);
  Assert.AreEqual(1, FServer.Parts.Server.ConnectedCount, FServerOutput.ToString);
  LSlot := SlotOfIp('127.0.0.1:');
  Assert.IsTrue(LSlot >= 0, 'il client ha l''ip nello userinfo: ' + FServerOutput.ToString);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[LSlot] = TQ3ServerClientPhase.Active, 'attivo');
  Assert.IsTrue(FClient4.Parts.Dummy.Snapshots >= 250, 'snapshot: ' + IntToStr(FClient4.Parts.Dummy.Snapshots));
  Assert.Contains(FServerOutput.ToString, 'listening on UDP port ' + IntToStr(ServerPort));
  Assert.AreEqual(ServerPort, FServer.Parts.Console.CVars.VariableIntegerValue('net_port'), 'net_port dice la porta');
end;

procedure TTestQ3NetWinsock.UnClientDovrebbeConnettersiAlServerPerNomeLocalhost;
begin
  CreateServer(False, []);
  // "localhost" is not a number: gethostbyname of Windows gives 127.0.0.1
  FClient4 := CreateProgram(['+connect', 'localhost:' + IntToStr(ServerPort)], FClient4Output, 2, nil);
  StepUntilPlaying(FClient4, FClient4Output);
  Step(50);
  Assert.Contains(FClient4Output.ToString, 'localhost:' + IntToStr(ServerPort) + ' resolved to 127.0.0.1:');
  Assert.IsTrue(SlotOfIp('127.0.0.1:') >= 0);
end;

procedure TTestQ3NetWinsock.UnClientIpv6DovrebbeGiocarePer300FotogrammiSuUnSocketVero;
var
  LSlot, LFrames: Integer;
begin
  RequireIpv6;
  CreateServer(True, []);
  Assert.Contains(FServerOutput.ToString, 'listening on IPv6 UDP port ' + IntToStr(ServerPort6));
  FClient6 := CreateProgram(['+set', 'cl_guid', GUID6, '+connect', '[::1]:' + IntToStr(ServerPort6)], FClient6Output, 3,
    FUdp6);
  StepUntilPlaying(FClient6, FClient6Output);
  for LFrames := 1 to 300 do
    Step(1);
  // NET_DISABLEMCAST of CreateServer: the running server did not join a group of the machine
  Assert.IsTrue(Assigned(FServer.Parts.Multicast), 'the group of the IPv6 socket');
  Assert.IsFalse(FServer.Parts.Multicast.Joined, 'no real multicast group');
  Assert.AreEqual(1, FServer.Parts.Server.ConnectedCount, FServerOutput.ToString);
  LSlot := SlotOfIp('[::1]:');
  Assert.IsTrue(LSlot >= 0, 'ip [::1]:porta nello userinfo: ' + FServerOutput.ToString);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[LSlot] = TQ3ServerClientPhase.Active, 'attivo');
  Assert.IsTrue(FClient6.Parts.Dummy.Snapshots >= 250, 'snapshot: ' + IntToStr(FClient6.Parts.Dummy.Snapshots));
end;

procedure TTestQ3NetWinsock.UnClientIpv4EUnoIpv6DovrebberoGiocareInsiemeSulSocketDoppio;
var
  LSlot4, LSlot6, LFrames, LBefore: Integer;
begin
  RequireIpv6;
  CreateServer(True, []);
  FClient4 := CreateProgram(['+connect', '127.0.0.1:' + IntToStr(ServerPort)], FClient4Output, 2, nil);
  FClient6 := CreateProgram(['+set', 'cl_guid', GUID6, '+connect', '[::1]:' + IntToStr(ServerPort6)], FClient6Output, 3,
    FUdp6);
  StepUntilPlaying(FClient4, FClient4Output);
  StepUntilPlaying(FClient6, FClient6Output);
  for LFrames := 1 to 300 do
    Step(1);
  Assert.AreEqual(2, FServer.Parts.Server.ConnectedCount, FServerOutput.ToString);
  LSlot4 := SlotOfIp('127.0.0.1:');
  LSlot6 := SlotOfIp('[::1]:');
  Assert.IsTrue((LSlot4 >= 0) and (LSlot6 >= 0) and (LSlot4 <> LSlot6), FServerOutput.ToString);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[LSlot4] = TQ3ServerClientPhase.Active, 'IPv4 attivo');
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[LSlot6] = TQ3ServerClientPhase.Active, 'IPv6 attivo');
  Assert.IsTrue(FClient4.Parts.Dummy.Snapshots >= 250, 'snapshot IPv4: ' + IntToStr(FClient4.Parts.Dummy.Snapshots));
  Assert.IsTrue(FClient6.Parts.Dummy.Snapshots >= 250, 'snapshot IPv6: ' + IntToStr(FClient6.Parts.Dummy.Snapshots));
  // the IPv6 client leaves, the IPv4 one goes on
  FClient6.Parts.Console.Buffer.AddText('disconnect'#10);
  Step(10);
  Assert.AreEqual(1, FServer.Parts.Server.ConnectedCount, FServerOutput.ToString);
  LBefore := FClient4.Parts.Dummy.Snapshots;
  Step(30);
  Assert.IsTrue(FClient4.Parts.Dummy.Snapshots > LBefore + 20, 'il client IPv4 continua');
end;

procedure TTestQ3NetWinsock.UnClientIpv6ChiusoDiBottoNonDovrebbeFermareIlServerNeIlClientIpv4;
var
  LBefore: Integer;
begin
  RequireIpv6;
  CreateServer(True, []);
  FClient4 := CreateProgram(['+connect', '127.0.0.1:' + IntToStr(ServerPort)], FClient4Output, 2, nil);
  FClient6 := CreateProgram(['+set', 'cl_guid', GUID6, '+connect', '[::1]:' + IntToStr(ServerPort6)], FClient6Output, 3,
    FUdp6);
  StepUntilPlaying(FClient4, FClient4Output);
  StepUntilPlaying(FClient6, FClient6Output);
  Step(40);
  // no "disconnect": the socket just closes, the server goes on sending to a closed port (WSAECONNRESET on its sockets)
  FreeAndNil(FClient6);
  LBefore := FClient4.Parts.Dummy.Snapshots;
  Step(100);
  Assert.IsTrue(FClient4.Parts.Dummy.Snapshots > LBefore + 80, 'il client IPv4 continua: ' + FServerOutput.ToString);
end;

procedure TTestQ3NetWinsock.LaPortaZeroDovrebbeDareAlServerUnaPortaDelSistemaLiberataAllaChiusura;
var
  LPort: Integer;
  LReopened: INetDatagramSocket;
begin
  CreateServer(False, []);
  LPort := ServerPort;
  Assert.IsTrue(LPort <> 0);
  FreeAndNil(FServer);
  // the port is free again: the same address can be bound
  LReopened := FUdp.Open(TNetDatagramAddress.Create(127, 0, 0, 1, LPort));
  Assert.AreEqual(LPort, Integer(LReopened.LocalPort));
end;

procedure TTestQ3NetWinsock.UnaPortaOccupataDovrebbeFarAprireLaSuccessiva;
var
  LBusy: Integer;
begin
  OpenArenaFolder;
  FBlocker := FUdp.Open(TNetDatagramAddress.Create(127, 0, 0, 1, 0));
  LBusy := FBlocker.LocalPort;
  CreateServer(False, ['+set', 'net_port', IntToStr(LBusy)]);
  // PORTS_TRIED = 10: the next ones are tried (one of them may be taken by someone else: it goes on)
  Assert.IsTrue((ServerPort > LBusy) and (ServerPort < LBusy + 10), 'porta ' + IntToStr(ServerPort));
  Assert.Contains(FServerOutput.ToString, 'listening on UDP port ' + IntToStr(ServerPort));
end;

procedure TTestQ3NetWinsock.IlServerSuLoopbackNonDovrebbeAprireIpv6SuTutteLeInterfacce;
begin
  RequireIpv6;
  FRecording6 := TRecordingUdp6.Create(FUdp6);
  FUdp6 := FRecording6;
  CreateServer(True, []);
  Assert.Contains(FServerOutput.ToString, 'listening on IPv6 UDP port ' + IntToStr(ServerPort6));
  // net_port6 0: the address asked to Windows has port 0, the port given is net_port6
  Assert.IsTrue(FRecording6.Opened.Same(TNetDatagramAddress6.Loopback(0)), 'il socket IPv6 e'' su ::1 e non su ::');
end;

end.
