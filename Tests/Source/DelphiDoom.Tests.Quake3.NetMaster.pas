{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - heartbeat, "globalservers" and "connect" between   }
{  Quake III programs and a fake master over real Winsock sockets on the       }
{  loopback (127.0.0.1 and ::1)                                                }
{                                                                              }
{  The port of the master (27950) is fixed: the tests are ignored when it is   }
{  taken or ::1 cannot be opened. Nothing leaves the machine.                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.NetMaster;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Clock.Intf, DelphiDoom.Net.Datagram.Intf,
  DelphiDoom.Net.Datagram6.Intf, DelphiDoom.Quake3.DedicatedServer, DelphiDoom.Tests.Quake3.LoopbackMaster;

type
  [TestFixture]
  [Category('Quake3')]
  [Category('OpenArena')]
  [Category('loopback')]
  TTestQ3NetMaster = class
  strict private
    FUdp: INetUdp;
    FUdp6: INetUdp6;
    FClock: IClock;
    FMaster: TQ3LoopbackMaster;
    FServer: TQ3DedicatedServer;
    FClient: TQ3DedicatedServer;
    FServerOutput: TStringBuilder;
    FClientOutput: TStringBuilder;
    FHome: string;
    function OpenArenaFolder: string;
    function CreateProgram(const AArguments: array of string; const AOutput: TStringBuilder;
      AHost: Byte): TQ3DedicatedServer;
    procedure CreateServer(const AMasterName: string);
    procedure CreateClient(const AMasterName: string);
    function ServerPort: Integer;
    function ServerPort6: Integer;
    procedure Step(AFrames: Integer);
    procedure StepUntil(const ACondition: TFunc<Boolean>; const AWhat: string);
    procedure ConnectAndPlay(const AAddress: string);
    function Logged(const APrefix: string): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ConUnMasterIpv4IlServerDovrebbeEssereElencatoERaggiunto;
    [Test]
    procedure ConUnMasterIpv6IlServerDovrebbeEssereElencatoERaggiuntoSuIpv6;
    [Test]
    procedure LaChiusuraDovrebbeMandareDueBattitiAlMasterIpv6;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Quake3.Clock.Adapter, DelphiDoom.Quake3.Types,
  DelphiDoom.Quake3.CommandLine, DelphiDoom.Quake3.Factory, DelphiDoom.Quake3.DummyClient,
  DelphiDoom.Net.Transport.Types, DelphiDoom.Net.Datagram.WinsockUdp, DelphiDoom.Net.Datagram6.WinsockUdp,
  DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Skip;

const
  Q3_AS_GLOBAL = 2;
  // frames to wait for a state before the test fails
  MAX_WAIT_FRAMES = 600;

procedure TTestQ3NetMaster.Setup;
begin
  FUdp := TWinsockUdp.Create;
  FUdp6 := TWinsockUdp6.Create;
  FClock := TManualClock.Create;
  FServerOutput := TStringBuilder.Create;
  FClientOutput := TStringBuilder.Create;
  FHome := TPath.Combine(TPath.GetTempPath, 'ddq3ma_' + TGUID.NewGuid.ToString.Substring(1, 8));
end;

procedure TTestQ3NetMaster.TearDown;
begin
  FreeAndNil(FClient);
  FreeAndNil(FServer);
  FreeAndNil(FMaster);
  FClientOutput.Free;
  FServerOutput.Free;
  FClock := nil;
  FUdp6 := nil;
  FUdp := nil;
  if TDirectory.Exists(FHome) then
    TDirectory.Delete(FHome, True);
end;

function TTestQ3NetMaster.OpenArenaFolder: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_OPENARENA');
  if (Result = '') or not TDirectory.Exists(Result) then
    Result := TTestFiles.FindFolderUp('Reference\openarena\openarena-0.8.8');
  if (Result = '') or not TFile.Exists(TPath.Combine(Result, 'baseoa\pak0.pk3')) then
    TTestSkip.Ignore('OpenArena non c''e'' (DELPHIDOOM_OPENARENA o Reference\openarena)');
end;

function TTestQ3NetMaster.CreateProgram(const AArguments: array of string; const AOutput: TStringBuilder;
  AHost: Byte): TQ3DedicatedServer;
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
    end, nil, nil, nil, FUdp, nil, FUdp6);
end;

// "dedicated 2" and a master on the loopback only: no name leaves the machine
procedure TTestQ3NetMaster.CreateServer(const AMasterName: string);
begin
  try
    FMaster := TQ3LoopbackMaster.Create(FUdp, FUdp6);
  except
    on E: ENetException do
      TTestSkip.Ignore('la porta 27950 o ::1 non si aprono: ' + E.Message);
  end;
  // net_enabled 11: NET_DISABLEMCAST, no multicast group of the machine is joined
  FServer := CreateProgram(['-noclient', '-listen', '+set', 'net_ip', '127.0.0.1', '+set', 'net_port', '0', '+set',
    'net_port6', '0', '+set', 'net_enabled', '11', '+set', 'g_gametype', '0', '+set', 'dedicated', '2', '+set',
    'sv_master1', AMasterName, '+map', 'oa_dm1'], FServerOutput, 1);
end;

procedure TTestQ3NetMaster.CreateClient(const AMasterName: string);
begin
  FClient := CreateProgram(['+set', 'sv_master1', AMasterName, '+globalservers', '0', '68', 'full', 'empty'],
    FClientOutput, 2);
end;

function TTestQ3NetMaster.ServerPort: Integer;
begin
  Result := FServer.Parts.ListenSocket.LocalPort;
end;

// net_port6 0: the IPv6 socket has a port of its own (net_port6 of ioquake3)
function TTestQ3NetMaster.ServerPort6: Integer;
begin
  Result := FServer.Parts.ListenSocket6.LocalPort;
end;

procedure TTestQ3NetMaster.Step(AFrames: Integer);
var
  LFrame: Integer;
begin
  for LFrame := 1 to AFrames do
  begin
    FServer.Parts.Loop.RunFrame;
    FMaster.Pump;
    if Assigned(FClient) then
      FClient.Parts.Loop.RunFrame;
  end;
end;

procedure TTestQ3NetMaster.StepUntil(const ACondition: TFunc<Boolean>; const AWhat: string);
var
  LFrame: Integer;
begin
  LFrame := 0;
  while (LFrame < MAX_WAIT_FRAMES) and not ACondition() do
  begin
    Step(1);
    Inc(LFrame);
  end;
  Assert.IsTrue(ACondition(), AWhat + sLineBreak + FMaster.Log.Text + FServerOutput.ToString + FClientOutput.ToString);
end;

procedure TTestQ3NetMaster.ConnectAndPlay(const AAddress: string);
begin
  FClient.Parts.Remote.Request(AAddress);
  StepUntil(
    function: Boolean
    begin
      Result := (FClient.Parts.Dummy.Phase = TQ3DummyClientPhase.Playing) and (FClient.Parts.Dummy.Snapshots >= 20);
    end, 'il client gioca su ' + AAddress);
  Assert.AreEqual(1, FServer.Parts.Server.ConnectedCount, FServerOutput.ToString);
end;

function TTestQ3NetMaster.Logged(const APrefix: string): Integer;
var
  LLine: string;
begin
  Result := 0;
  for LLine in FMaster.Log do
    if LLine.StartsWith(APrefix) then
      Inc(Result);
end;

procedure TTestQ3NetMaster.ConUnMasterIpv4IlServerDovrebbeEssereElencatoERaggiunto;
begin
  CreateServer('127.0.0.1');
  StepUntil(
    function: Boolean
    begin
      Result := FMaster.Info4 <> '';
    end, 'il server manda il battito e risponde al getinfo del master');
  Assert.AreEqual(ServerPort, Integer(FMaster.ServerPort4), 'il battito parte dalla porta del server');
  Assert.Contains(FMaster.Info4, '\mapname\oa_dm1');
  Assert.Contains(FMaster.Info4, '\challenge\' + TQ3LoopbackMaster.CHALLENGE);
  Assert.AreEqual(0, Logged('6 '), 'niente su IPv6 con un master IPv4');

  CreateClient('127.0.0.1');
  StepUntil(
    function: Boolean
    begin
      Result := FClient.Parts.LanServers.GetServerCount(Q3_AS_GLOBAL) = 1;
    end, 'il server e'' nella lista del client');
  Assert.AreEqual(1, Logged('4 getservers 68 full empty'), FMaster.Log.Text);
  Assert.AreEqual('127.0.0.1:' + IntToStr(ServerPort),
    string(FClient.Parts.LanServers.GetServerAddressString(Q3_AS_GLOBAL, 0)));
  ConnectAndPlay(string(FClient.Parts.LanServers.GetServerAddressString(Q3_AS_GLOBAL, 0)));
end;

procedure TTestQ3NetMaster.ConUnMasterIpv6IlServerDovrebbeEssereElencatoERaggiuntoSuIpv6;
var
  LAddress: string;
begin
  CreateServer('::1');
  StepUntil(
    function: Boolean
    begin
      Result := FMaster.Info6 <> '';
    end, 'il server manda il battito su IPv6 e risponde al getinfo');
  Assert.AreEqual(ServerPort6, Integer(FMaster.ServerPort6));
  Assert.Contains(FMaster.Info6, '\mapname\oa_dm1');
  Assert.AreEqual(0, Logged('4 '), 'niente su IPv4 con un master IPv6');

  CreateClient('::1');
  StepUntil(
    function: Boolean
    begin
      Result := Length(FClient.Parts.Browser.Ipv6Servers) = 1;
    end, 'il server IPv6 e'' nella risposta');
  Assert.AreEqual(1, Logged('6 getserversExt Quake3Arena 68 full empty'), FMaster.Log.Text);
  Assert.AreEqual(ServerPort6, Integer(FClient.Parts.Browser.Ipv6Servers[0].Port));
  LAddress := '[::1]:' + IntToStr(ServerPort6);
  ConnectAndPlay(LAddress);
  Assert.Contains(FClientOutput.ToString, LAddress + ' resolved to ' + LAddress);
end;

procedure TTestQ3NetMaster.LaChiusuraDovrebbeMandareDueBattitiAlMasterIpv6;
var
  LBefore: Integer;
begin
  CreateServer('::1');
  StepUntil(
    function: Boolean
    begin
      Result := FMaster.Info6 <> '';
    end, 'il primo battito');
  LBefore := Logged('6 heartbeat QuakeArena-1');
  FServer.Parts.Server.MasterShutdown;
  StepUntil(
    function: Boolean
    begin
      Result := Logged('6 heartbeat QuakeArena-1') = LBefore + 2;
    end, 'i due battiti della chiusura');
end;

end.
