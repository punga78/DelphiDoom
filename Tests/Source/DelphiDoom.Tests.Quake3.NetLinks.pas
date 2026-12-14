{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - the pieces of the network of the Quake III program }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.NetLinks;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Tests.Quake3.UdpFake;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3NetLinks = class
  strict private
    FNetwork: TQ3FakeUdpNetwork;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlTrasportoVersoUnServerDovrebbeScartareGliAltriMittenti;
    [Test]
    procedure IlCanaleUdpDovrebbeTenereLaPortaNellOrdineDiRete;
    [Test]
    procedure IlTempoDelServerRemotoDovrebbeEssereQuelloDiCgame;
    [Test]
    procedure LaRigaDiComandoDovrebbeLeggereListenEConnect;
    [Test]
    procedure ListenSenzaReteDovrebbeFermareIlProgramma;
    [Test]
    procedure LaCodaDeiPingDovrebbeMisurareIlTempoDellaRisposta;
  end;

implementation

uses
  DelphiDoom.Net.Datagram.Types, DelphiDoom.Net.Datagram.Intf, DelphiDoom.Net.Datagram.PeerTransport,
  DelphiDoom.Net.Transport.Intf, DelphiDoom.Net.Q3.Types, DelphiDoom.Q3Host.PacketChannel.Intf,
  DelphiDoom.Q3Host.PacketChannel.Udp, DelphiDoom.Q3Host.ClientState, DelphiDoom.Q3Host.Client.Intf,
  DelphiDoom.Q3Host.Client.Types,
  DelphiDoom.Console.Q3.Intf, DelphiDoom.Console.Q3.CommandArguments, DelphiDoom.Quake3.ServerLink.Intf,
  DelphiDoom.Quake3.ServerLink.Remote, DelphiDoom.Quake3.Types, DelphiDoom.Quake3.CommandLine,
  DelphiDoom.Quake3.Application, DelphiDoom.Clock.Intf, DelphiDoom.Clock.ManualClock,
  DelphiDoom.Quake3.Clock.Adapter, DelphiDoom.Q3Host.UiPingList, DelphiDoom.Q3Host.UiNetAddress;

type
  // Net.Q3.Types has a netadr_t of its own with the same name
  TQ3UiAddress = DelphiDoom.Q3Host.UiNetAddress.TQ3NetAddress;

procedure TTestQ3NetLinks.Setup;
begin
  FNetwork := TQ3FakeUdpNetwork.Create;
end;

procedure TTestQ3NetLinks.TearDown;
begin
  FNetwork.Free;
end;

procedure TTestQ3NetLinks.IlTrasportoVersoUnServerDovrebbeScartareGliAltriMittenti;
var
  LServer, LStranger, LClient: INetDatagramSocket;
  LTransport: INetTransport;
  LNode: Integer;
  LData: TBytes;
  LClientAddress: TNetDatagramAddress;
begin
  LServer := FNetwork.Open(1, 27960);
  LStranger := FNetwork.Open(3, 27960);
  LClient := FNetwork.Open(2, 40000);
  LClientAddress := TNetDatagramAddress.Create(10, 0, 0, 2, 40000);
  LTransport := TNetDatagramPeerTransport.Create(LClient, TNetDatagramAddress.Create(10, 0, 0, 1, 27960));
  LStranger.Send(LClientAddress, TBytes.Create(9));
  LServer.Send(LClientAddress, TBytes.Create(7));
  Assert.IsTrue(LTransport.Receive(LNode, LData));
  Assert.AreEqual<Integer>(1, LNode);
  Assert.AreEqual<Integer>(7, LData[0]);
  Assert.IsFalse(LTransport.Receive(LNode, LData));
end;

procedure TTestQ3NetLinks.IlCanaleUdpDovrebbeTenereLaPortaNellOrdineDiRete;
var
  LChannel: IQ3PacketChannel;
  LFirst, LSecond: INetDatagramSocket;
  LAddress: DelphiDoom.Net.Q3.Types.TQ3NetAddress;
  LData: TBytes;
  LFrom: TNetDatagramAddress;
begin
  LFirst := FNetwork.Open(1, 27960);
  LSecond := FNetwork.Open(2, $1234);
  LChannel := TQ3UdpPacketChannel.Create(LFirst);
  LSecond.Send(TNetDatagramAddress.Create(10, 0, 0, 1, 27960), TBytes.Create(1));
  Assert.IsTrue(LChannel.Receive(LAddress, LData));
  Assert.AreEqual<Integer>(Ord(natIp), LAddress.AddressType);
  Assert.AreEqual<Integer>($3412, LAddress.Port);
  // the answer goes back to the port it came from
  LChannel.Send(LAddress, TBytes.Create(2));
  Assert.IsTrue(LSecond.Receive(LFrom, LData));
  Assert.AreEqual<Integer>(27960, LFrom.Port);
end;

procedure TTestQ3NetLinks.IlTempoDelServerRemotoDovrebbeEssereQuelloDiCgame;
var
  LState: TQ3ClientState;
  LKeeper: IQ3HostClientState;
  LArguments: IQ3CommandArguments;
  LLink: IQ3ServerLink;
  LSnapshot: TQ3ClientSnapshot;
begin
  LArguments := TQ3CommandArguments.Create;
  LState := TQ3ClientState.Create(LArguments);
  LKeeper := LState;
  LLink := TQ3RemoteServerLink.Create(LState, 'info', 7);
  // no snapshot yet: cl.serverTime is 0, as in the C
  LLink.AddRealTime(1000);
  Assert.IsTrue(LLink.SetGameTime);
  Assert.AreEqual<Integer>(0, LLink.CommandTime(50));
  LState.GamestateEnd(0, 0);
  LSnapshot := Default(TQ3ClientSnapshot);
  LSnapshot.MessageNum := 1;
  LSnapshot.ServerTime := 5000;
  LState.AddSnapshot(LSnapshot, nil);
  Assert.IsTrue(LLink.SetGameTime);
  Assert.AreEqual<Integer>(5000, LLink.CommandTime(50));
  LLink.AddRealTime(50);
  Assert.IsTrue(LLink.SetGameTime);
  Assert.AreEqual<Integer>(5050, LLink.CommandTime(50));
  Assert.AreEqual<Integer>(5050, LState.ServerTime);
  Assert.AreEqual<Integer>(7, LLink.QPort);
  Assert.IsTrue(LLink.IsReady);
end;

procedure TTestQ3NetLinks.LaRigaDiComandoDovrebbeLeggereListenEConnect;
var
  LOptions: TQ3ProgramOptions;
  LError, LServerName: string;
begin
  Assert.IsTrue(TQ3CommandLine.Parse(['-listen', '+connect', '10.0.0.1:27961'], LOptions, LError), LError);
  Assert.IsTrue(LOptions.Listen);
  Assert.IsTrue(TQ3CommandLine.IsConnectCommand(LOptions.Commands[0], LServerName));
  Assert.AreEqual('10.0.0.1:27961', LServerName);
  Assert.IsFalse(TQ3CommandLine.IsConnectCommand('connect', LServerName));
  Assert.IsFalse(TQ3CommandLine.IsConnectCommand('map oa_dm1', LServerName));
  Assert.IsTrue(TQ3CommandLine.Parse(['+map', 'oa_dm1'], LOptions, LError), LError);
  Assert.IsFalse(LOptions.Listen, 'di default non si ascolta');
end;

procedure TTestQ3NetLinks.LaCodaDeiPingDovrebbeMisurareIlTempoDellaRisposta;
var
  LNow, LTime: Integer;
  LList: TQ3PingList;
  LAddress: TQ3UiAddress;
  LPing: TQ3Ping;
begin
  LNow := 1000;
  LList := TQ3PingList.Create(
    function: Integer
    begin
      Result := LNow;
    end,
    function: Integer
    begin
      Result := 800;
    end);
  try
    Assert.IsTrue(TQ3NetAddresses.Parse('10.0.0.1:27960', LAddress));
    LList.Add(LAddress);
    Assert.AreEqual<Integer>(1, LList.Count);
    Assert.IsTrue(LList.TryGet(0, LPing, LTime));
    Assert.AreEqual<Integer>(0, LTime, 'la risposta puo'' ancora arrivare');
    LNow := 1040;
    Assert.IsTrue(LList.Answer(LAddress, '\hostname\x', LTime));
    Assert.AreEqual<Integer>(41, LTime);
    Assert.Contains(string(LList.Info(0)), '\nettype\1');
    Assert.IsFalse(LList.Answer(LAddress, '\hostname\x', LTime), 'gia'' risposto');
    LList.Clear(0);
    Assert.AreEqual<Integer>(0, LList.Count);
    Assert.IsFalse(LList.TryGet(0, LPing, LTime));
    // without an answer the ping ends at cl_maxPing
    LList.Add(LAddress);
    LNow := 2000;
    Assert.IsTrue(LList.TryGet(0, LPing, LTime));
    Assert.AreEqual<Integer>(960, LTime);
  finally
    LList.Free;
  end;
end;

procedure TTestQ3NetLinks.ListenSenzaReteDovrebbeFermareIlProgramma;
var
  LClock: IClock;
  LOutput: string;
begin
  LClock := TManualClock.Create;
  Assert.AreEqual<Integer>(Q3_EXIT_FAILURE, TQ3Application.Run(['-listen'], TQ3ClockAdapter.Create(LClock),
    procedure(AText: string)
    begin
      LOutput := LOutput + AText;
    end));
  Assert.Contains(LOutput, 'cannot open sockets');
end;

end.
