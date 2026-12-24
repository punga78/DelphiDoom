{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - the address of the server of "connect" and the     }
{  names of the masters (IPv4 and IPv6 networks in memory)                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.ServerNameResolver;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Net.Datagram.Intf, DelphiDoom.Net.Datagram6.Intf,
  DelphiDoom.Net.Q3.AddressEx.Types, DelphiDoom.Quake3.Net.ServerNameResolver,
  DelphiDoom.Tests.Quake3.NameUdpFake, DelphiDoom.Tests.Quake3.Udp6Fake;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3ServerNameResolver = class
  strict private
    FUdp: TQ3NameUdpFake;
    FUdpIntf: INetUdp;
    FNetwork6: TQ3FakeUdp6Network;
    FUdp6: INetUdp6;
    FResolver: TQ3ServerNameResolver;
    procedure Expect(const AName, AText: string);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnNumeroIpv4DovrebbeAvereLaPortaDelServer;
    [Test]
    procedure UnNomeIpv4DovrebbeMantenereLaPortaScritta;
    [Test]
    procedure UnNomeConEntrambiGliIndirizziDovrebbeUsareIpv4;
    [Test]
    procedure UnNomeSoloIpv6DovrebbeUsareIpv6ConLaPortaScritta;
    [Test]
    procedure UnNomeSoloIpv6SenzaReteIpv6NonDovrebbeEssereUnServer;
    [Test]
    procedure UnNumeroIpv6NonDovrebbeChiedereNullaAllaReteIpv4;
    [Test]
    procedure UnNumeroIpv6SenzaReteIpv6NonDovrebbeChiedereNullaAllaReteIpv4;
    [Test]
    procedure UnNomeSconosciutoDovrebbeDareFalso;
    [Test]
    procedure UnaPortaOltre65535NonDovrebbeEssereTroncata;
    [Test]
    procedure IlResolverDelBattitoNonDovrebbeChiedereUnNumeroIpv6AllaReteIpv4;
    [Test]
    procedure IlResolverIpv6DelMasterDovrebbeTogliereLaPortaDalNome;
    [Test]
    procedure UnaReteMancanteDovrebbeSollevareEccezione;
  end;

implementation

uses
  DelphiDoom.Net.Q3.Types, DelphiDoom.Q3Host.NetAddressEx, DelphiDoom.Q3Host.MasterHeartbeat.Intf,
  DelphiDoom.Q3Host.MasterAddress.Types, DelphiDoom.Quake3.Net.MasterResolver,
  DelphiDoom.Quake3.Net.Ip6MasterResolver;

procedure TTestQ3ServerNameResolver.Setup;
begin
  FUdp := TQ3NameUdpFake.Create;
  FUdpIntf := FUdp;
  FNetwork6 := TQ3FakeUdp6Network.Create;
  FUdp6 := FNetwork6.Machine(Ip6Address('fe80::2', 7, 0));
  FResolver := TQ3ServerNameResolver.Create(FUdpIntf, FUdp6);
end;

procedure TTestQ3ServerNameResolver.TearDown;
begin
  FreeAndNil(FResolver);
  FUdp6 := nil;
  FNetwork6.Free;
  FUdpIntf := nil;
end;

procedure TTestQ3ServerNameResolver.Expect(const AName, AText: string);
var
  LAddress: TQ3NetAddressEx;
begin
  Assert.IsTrue(FResolver.TryResolve(AName, LAddress), AName);
  Assert.AreEqual(AText, string(TQ3NetAddressesEx.ToText(LAddress)), AName);
end;

procedure TTestQ3ServerNameResolver.UnNumeroIpv4DovrebbeAvereLaPortaDelServer;
begin
  FUdp.Add('10.0.0.9', 10, 0, 0, 9);
  Expect('10.0.0.9', '10.0.0.9:27960');
end;

procedure TTestQ3ServerNameResolver.UnNomeIpv4DovrebbeMantenereLaPortaScritta;
begin
  FUdp.Add('server.test', 10, 0, 0, 8);
  Expect('server.test:27961', '10.0.0.8:27961');
end;

procedure TTestQ3ServerNameResolver.UnNomeConEntrambiGliIndirizziDovrebbeUsareIpv4;
begin
  FUdp.Add('both.test', 10, 0, 0, 7);
  FNetwork6.AddName('both.test', Ip6Address('fd00::7', 0, 0));
  Expect('both.test', '10.0.0.7:27960');
end;

procedure TTestQ3ServerNameResolver.UnNomeSoloIpv6DovrebbeUsareIpv6ConLaPortaScritta;
begin
  FNetwork6.AddName('six.test', Ip6Address('fd00::6', 0, 0));
  Expect('six.test:27962', '[fd00::6]:27962');
  Expect('six.test', '[fd00::6]:27960');
end;

procedure TTestQ3ServerNameResolver.UnNomeSoloIpv6SenzaReteIpv6NonDovrebbeEssereUnServer;
var
  LAddress: TQ3NetAddressEx;
begin
  FNetwork6.AddName('six.test', Ip6Address('fd00::6', 0, 0));
  FreeAndNil(FResolver);
  FResolver := TQ3ServerNameResolver.Create(FUdpIntf, nil);
  Assert.IsFalse(FResolver.TryResolve('six.test', LAddress));
  Assert.AreEqual<Integer>(Ord(naxBad), LAddress.AddressType);
end;

procedure TTestQ3ServerNameResolver.UnaPortaOltre65535NonDovrebbeEssereTroncata;
var
  LAddress: TQ3NetAddressEx;
begin
  FUdp.Add('server.test', 10, 0, 0, 8);
  Assert.IsFalse(FResolver.TryResolve('server.test:65536', LAddress));
  Assert.AreEqual<Integer>(Ord(naxBad), LAddress.AddressType);
  Assert.IsFalse(FResolver.TryResolve('server.test:93496', LAddress));
  Assert.IsFalse(FResolver.TryResolve('server.test:-1', LAddress));
  Assert.IsFalse(FResolver.TryResolve('[::1]:93496', LAddress));
  Expect('server.test:65535', '10.0.0.8:65535');
end;

procedure TTestQ3ServerNameResolver.UnNumeroIpv6NonDovrebbeChiedereNullaAllaReteIpv4;
begin
  Expect('[::1]:27961', '[::1]:27961');
  Expect('::1', '[::1]:27960');
  Assert.AreEqual(0, FUdp.Asked.Count);
end;

procedure TTestQ3ServerNameResolver.UnNumeroIpv6SenzaReteIpv6NonDovrebbeChiedereNullaAllaReteIpv4;
var
  LAddress: TQ3NetAddressEx;
begin
  FreeAndNil(FResolver);
  FResolver := TQ3ServerNameResolver.Create(FUdpIntf, nil);
  Assert.IsFalse(FResolver.TryResolve('[::1]:27960', LAddress));
  Assert.AreEqual(0, FUdp.Asked.Count);
end;

procedure TTestQ3ServerNameResolver.UnNomeSconosciutoDovrebbeDareFalso;
var
  LAddress: TQ3NetAddressEx;
begin
  Assert.IsFalse(FResolver.TryResolve('nowhere.test:27960', LAddress));
end;

procedure TTestQ3ServerNameResolver.IlResolverDelBattitoNonDovrebbeChiedereUnNumeroIpv6AllaReteIpv4;
var
  LResolver: IQ3MasterResolver;
  LAddress: TQ3NetAddress;
begin
  LResolver := TQ3UdpMasterResolver.Create(FUdpIntf);
  Assert.IsFalse(LResolver.Resolve('fd00::9', LAddress));
  Assert.IsFalse(LResolver.Resolve('[::1]:27950', LAddress));
  Assert.AreEqual(0, FUdp.Asked.Count);
end;

procedure TTestQ3ServerNameResolver.IlResolverIpv6DelMasterDovrebbeTogliereLaPortaDalNome;
var
  LResolve: TQ3MasterAddressResolve;
  LAddress: TQ3NetAddressEx;
begin
  FNetwork6.AddName('master6.test', Ip6Address('fd00::9', 0, 0));
  LResolve := TQ3Ip6MasterResolver.Make(FUdp6);
  Assert.IsTrue(LResolve('master6.test:27950', LAddress), 'nome con porta');
  Assert.AreEqual('fd00::9', string(TQ3NetAddressesEx.BaseToText(LAddress)));
  Assert.IsTrue(LResolve('[::1]:27950', LAddress), 'numero con porta');
  Assert.AreEqual('::1', string(TQ3NetAddressesEx.BaseToText(LAddress)));
end;

procedure TTestQ3ServerNameResolver.UnaReteMancanteDovrebbeSollevareEccezione;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3ServerNameResolver.Create(nil, nil).Free;
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ServerNameResolver);

end.
