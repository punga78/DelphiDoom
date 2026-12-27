{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the IPv6 multicast group  }
{  of ioquake3 (NET_SetMulticast6, NET_JoinMulticast6, NET_LeaveMulticast6)    }
{  on sockets in memory; the answers are read from net_ip.c of                 }
{  Reference\ioquake3 (no C is run: the functions need sockets)                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.Multicast6;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Console.Q3.Factory,
  DelphiDoom.Net.Datagram6.Types, DelphiDoom.Net.Datagram6.Intf, DelphiDoom.Net.Datagram6.Multicast.Intf,
  DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Host.Multicast6;

type
  /// <summary>A socket that writes down what is asked of it</summary>
  TQ3FakeGroupSocket = class(TInterfacedObject, INetDatagramSocket6, INetMulticast6)
  strict private
    FLog: TStrings;
    FName: string;
  public
    FailInterface: Boolean;
    FailJoin: Boolean;
    /// <summary>The lines go to ALog with the name of the socket</summary>
    constructor Create(const ALog: TStrings; const AName: string);
    /// <summary>Not used</summary>
    procedure Send(const AAddress: TNetDatagramAddress6; const AData: TBytes);
    /// <summary>Nothing arrives</summary>
    function Receive(out AAddress: TNetDatagramAddress6; out AData: TBytes): Boolean;
    /// <summary>27960</summary>
    function LocalPort: Word;
    /// <summary>A "scope" line</summary>
    function SetMulticastInterface(AInterface: Cardinal; out AError: string): Boolean;
    /// <summary>A "join" line</summary>
    function JoinGroup(const AGroup: TNetIp6Bytes; AInterface: Cardinal; out AError: string): Boolean;
    /// <summary>A "leave" line</summary>
    procedure LeaveGroup(const AGroup: TNetIp6Bytes; AInterface: Cardinal);
  end;

  /// <summary>NET_IP6Socket on the group: an "open" line, then a socket "group" or an exception</summary>
  // stile-ok: S05 i finti dei socket servono solo a questa fixture
  TQ3FakeGroupUdp6 = class(TInterfacedObject, INetUdp6)
  strict private
    FLog: TStrings;
  public
    FailOpen: Boolean;
    FailInterface: Boolean;
    Opened: TQ3FakeGroupSocket;
    /// <summary>The lines go to ALog</summary>
    constructor Create(const ALog: TStrings);
    /// <summary>INetUdp6.Open</summary>
    function Open(const ALocal: TNetDatagramAddress6): INetDatagramSocket6;
    /// <summary>Not used</summary>
    function Resolve(const AHost: string; out AAddress: TNetDatagramAddress6): Boolean;
  end;

  /// <summary>The lines of the console</summary>
  TQ3FakeMulticastPrint = class(TInterfacedObject, IQ3HostConsole)
  strict private
    FLog: TStrings;
  public
    /// <summary>The lines go to ALog</summary>
    constructor Create(const ALog: TStrings);
    /// <summary>A "print" line</summary>
    procedure Print(const AText: AnsiString);
  end;

  [TestFixture]
  [Category('Q3Host')]
  TTestQ3Multicast6 = class // stile-ok: S05 i finti dei socket servono solo a questa fixture
  strict private
    FLog: TStringList;
    FConsole: TQ3Console;
    FSocket: TQ3FakeGroupSocket;
    FSocketIntf: INetDatagramSocket6;
    FUdp6: TQ3FakeGroupUdp6;
    FUdp6Intf: INetUdp6;
    function Make(const ABound: string): TQ3Multicast6;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnSocketSuTuttiGliIndirizziDovrebbeEntrareNelGruppoDaSolo;
    [Test]
    procedure UnSocketSuUnIndirizzoDovrebbeAprireUnSocketSulGruppo;
    [Test]
    procedure SeIlSocketSulGruppoNonSiApreDovrebbeUsareIlSocketIpv6;
    [Test]
    procedure UnInterfacciaRifiutataDovrebbeChiudereIlSocketSulGruppo;
    [Test]
    procedure UnIngressoRifiutatoSulSocketIpv6DovrebbeRestareComeEntrato;
    [Test]
    procedure UnIndirizzoNonValidoDovrebbeSpegnereIlMulticast;
    [Test]
    procedure SenzaSocketIpv6NonDovrebbeEntrareInNessunGruppo;
  end;

implementation

uses
  DelphiDoom.Net.Transport.Types, DelphiDoom.Net.Ip6.Text, DelphiDoom.Net.Q3.ConsoleInfoWriter;

resourcestring
  SCannotBind = 'cannot bind a group';

{ TQ3FakeGroupSocket }

constructor TQ3FakeGroupSocket.Create(const ALog: TStrings; const AName: string);
begin
  inherited Create;
  FLog := ALog;
  FName := AName;
end;

procedure TQ3FakeGroupSocket.Send(const AAddress: TNetDatagramAddress6; const AData: TBytes);
begin
end;

function TQ3FakeGroupSocket.Receive(out AAddress: TNetDatagramAddress6; out AData: TBytes): Boolean;
begin
  AAddress := Default(TNetDatagramAddress6);
  AData := nil;
  Result := False;
end;

function TQ3FakeGroupSocket.LocalPort: Word;
begin
  Result := 27960;
end;

function TQ3FakeGroupSocket.SetMulticastInterface(AInterface: Cardinal; out AError: string): Boolean;
begin
  FLog.Add(Format('%s scope %d', [FName, AInterface]));
  Result := not FailInterface;
  AError := 'no scope';
end;

function TQ3FakeGroupSocket.JoinGroup(const AGroup: TNetIp6Bytes; AInterface: Cardinal; out AError: string): Boolean;
begin
  FLog.Add(Format('%s join %s %d', [FName, TNetIp6Text.Format(AGroup), AInterface]));
  Result := not FailJoin;
  AError := 'no join';
end;

procedure TQ3FakeGroupSocket.LeaveGroup(const AGroup: TNetIp6Bytes; AInterface: Cardinal);
begin
  FLog.Add(Format('%s leave %s', [FName, TNetIp6Text.Format(AGroup)]));
end;

{ TQ3FakeGroupUdp6 }

constructor TQ3FakeGroupUdp6.Create(const ALog: TStrings);
begin
  inherited Create;
  FLog := ALog;
end;

function TQ3FakeGroupUdp6.Open(const ALocal: TNetDatagramAddress6): INetDatagramSocket6;
begin
  FLog.Add(Format('open %s', [TNetIp6Text.FormatEndpoint(ALocal)]));
  if FailOpen then
    raise ENetException.Create(SCannotBind);
  Opened := TQ3FakeGroupSocket.Create(FLog, 'group');
  Opened.FailInterface := FailInterface;
  Result := Opened;
end;

function TQ3FakeGroupUdp6.Resolve(const AHost: string; out AAddress: TNetDatagramAddress6): Boolean;
begin
  AAddress := Default(TNetDatagramAddress6);
  Result := False;
end;

{ TQ3FakeMulticastPrint }

constructor TQ3FakeMulticastPrint.Create(const ALog: TStrings);
begin
  inherited Create;
  FLog := ALog;
end;

procedure TQ3FakeMulticastPrint.Print(const AText: AnsiString);
begin
  FLog.Add('print ' + string(AText).Replace(#10, '\n'));
end;

{ TTestQ3Multicast6 }

procedure TTestQ3Multicast6.Setup;
begin
  FLog := TStringList.Create;
  FConsole := TQ3Console.Create(nil, nil, nil, TQ3ConsoleInfoWriter.Create);
  FConsole.Init;
  // NET_GetCvars
  FConsole.CVars.Get('net_enabled', '3', 0);
  FConsole.CVars.Get('net_mcast6addr', 'ff04::696f:7175:616b:6533', 0);
  FConsole.CVars.Get('net_mcast6iface', '0', 0);
  FSocket := TQ3FakeGroupSocket.Create(FLog, 'ip6');
  FSocketIntf := FSocket;
  FUdp6 := TQ3FakeGroupUdp6.Create(FLog);
  FUdp6Intf := FUdp6;
end;

procedure TTestQ3Multicast6.TearDown;
begin
  FUdp6Intf := nil;
  FSocketIntf := nil;
  FreeAndNil(FConsole);
  FreeAndNil(FLog);
end;

function TTestQ3Multicast6.Make(const ABound: string): TQ3Multicast6;
var
  LSettings: TQ3Multicast6Settings;
  LIp: TNetIp6Bytes;
begin
  LSettings := Default(TQ3Multicast6Settings);
  LSettings.CVars := FConsole.CVars;
  LSettings.Socket := FSocketIntf;
  Assert.IsTrue(TNetIp6Text.TryParse(ABound, LIp));
  LSettings.Bound.Ip := LIp;
  LSettings.Bound.Port := 27960;
  LSettings.Udp6 := FUdp6Intf;
  LSettings.Print := TQ3FakeMulticastPrint.Create(FLog);
  Result := TQ3Multicast6.Create(LSettings);
end;

procedure TTestQ3Multicast6.UnSocketSuTuttiGliIndirizziDovrebbeEntrareNelGruppoDaSolo;
var
  LMulticast: TQ3Multicast6;
begin
  LMulticast := Make('::');
  try
    LMulticast.Join;
    LMulticast.Join;
    Assert.AreEqual('ip6 join ff04::696f:7175:616b:6533 0', FLog.Text.Trim);
    Assert.IsTrue(LMulticast.Joined);
    Assert.IsNull(LMulticast.Socket6, 'the group is on ip6_socket');
    LMulticast.Leave;
    Assert.AreEqual('ip6 leave ff04::696f:7175:616b:6533', FLog[FLog.Count - 1]);
    Assert.IsFalse(LMulticast.Joined);
  finally
    LMulticast.Free;
  end;
end;

procedure TTestQ3Multicast6.UnSocketSuUnIndirizzoDovrebbeAprireUnSocketSulGruppo;
var
  LMulticast: TQ3Multicast6;
begin
  FConsole.CVars.Set2('net_mcast6iface', '4', True);
  LMulticast := Make('fd00::1');
  try
    LMulticast.Join;
    Assert.AreEqual('open [ff04::696f:7175:616b:6533]:27960'#13#10'group scope 4'#13#10 +
      'group join ff04::696f:7175:616b:6533 4'#13#10, FLog.Text);
    Assert.IsTrue(LMulticast.Socket6 = INetDatagramSocket6(FUdp6.Opened));
    FLog.Clear;
    // the socket of the group is closed, ip6_socket is not told anything
    LMulticast.Leave;
    Assert.AreEqual(0, FLog.Count);
    Assert.IsNull(LMulticast.Socket6);
  finally
    LMulticast.Free;
  end;
end;

procedure TTestQ3Multicast6.SeIlSocketSulGruppoNonSiApreDovrebbeUsareIlSocketIpv6;
var
  LMulticast: TQ3Multicast6;
begin
  FUdp6.FailOpen := True;
  LMulticast := Make('fd00::1');
  try
    LMulticast.Join;
    Assert.AreEqual('ip6 join ff04::696f:7175:616b:6533 0', FLog[FLog.Count - 1]);
    Assert.IsNull(LMulticast.Socket6);
  finally
    LMulticast.Free;
  end;
end;

procedure TTestQ3Multicast6.UnInterfacciaRifiutataDovrebbeChiudereIlSocketSulGruppo;
var
  LMulticast: TQ3Multicast6;
begin
  FConsole.CVars.Set2('net_mcast6iface', '4', True);
  FUdp6.FailInterface := True;
  LMulticast := Make('fd00::1');
  try
    // the socket of the group refuses the scope: it is closed and nothing is joined
    LMulticast.Join;
    Assert.AreEqual('print NET_JoinMulticast6: Couldn''t set scope on multicast socket: no scope\n',
      FLog[FLog.Count - 1]);
    Assert.DoesNotContain(FLog.Text, 'join ff04');
    Assert.IsFalse(LMulticast.Joined);
    Assert.IsNull(LMulticast.Socket6);
  finally
    LMulticast.Free;
  end;
end;

procedure TTestQ3Multicast6.UnIngressoRifiutatoSulSocketIpv6DovrebbeRestareComeEntrato;
var
  LMulticast: TQ3Multicast6;
begin
  FSocket.FailJoin := True;
  LMulticast := Make('::');
  try
    LMulticast.Join;
    Assert.AreEqual('print NET_JoinMulticast6: Couldn''t join multicast group: no join\n', FLog[FLog.Count - 1]);
    // multicast6_socket stays ip6_socket in the C: a second join does nothing
    Assert.IsTrue(LMulticast.Joined);
    FLog.Clear;
    LMulticast.Join;
    Assert.AreEqual(0, FLog.Count);
  finally
    LMulticast.Free;
  end;
end;

procedure TTestQ3Multicast6.UnIndirizzoNonValidoDovrebbeSpegnereIlMulticast;
var
  LMulticast: TQ3Multicast6;
begin
  FConsole.CVars.Set2('net_mcast6addr', 'not-a-group', True);
  LMulticast := Make('::');
  try
    Assert.AreEqual('print WARNING: NET_JoinMulticast6: Incorrect multicast address given, please set cvar ' +
      'net_mcast6addr to a sane value.\n', FLog[0]);
    Assert.AreEqual(11, FConsole.CVars.VariableIntegerValue('net_enabled'));
    Assert.IsFalse(LMulticast.HasGroup);
    LMulticast.Join;
    Assert.AreEqual(1, FLog.Count, 'NET_DISABLEMCAST: no join');
    Assert.IsFalse(LMulticast.Joined);
  finally
    LMulticast.Free;
  end;
end;

procedure TTestQ3Multicast6.SenzaSocketIpv6NonDovrebbeEntrareInNessunGruppo;
var
  LMulticast: TQ3Multicast6;
begin
  FSocketIntf := nil;
  FSocket := nil;
  LMulticast := Make('::');
  try
    LMulticast.Join;
    Assert.AreEqual(0, FLog.Count);
    Assert.IsFalse(LMulticast.Joined);
  finally
    LMulticast.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3Multicast6);

end.
