{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - the resolvers of the master servers over the       }
{  real resolvers of Windows (gethostbyname and getaddrinfo), only for         }
{  "localhost" and numbers: no name server of the network is asked             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.MasterResolverWinsock;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Net.Datagram.Intf, DelphiDoom.Net.Datagram6.Intf,
  DelphiDoom.Net.Q3.Types, DelphiDoom.Q3Host.MasterHeartbeat.Intf;

type
  [TestFixture]
  [Category('Quake3')]
  [Category('loopback')]
  TTestQ3MasterResolverWinsock = class
  strict private
    FUdp: INetUdp;
    FUdp6: INetUdp6;
    FResolver: IQ3MasterResolver;
    procedure RequireIpv6;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnNomeEUnaPortaDovrebberoEssereRisoltiDaGethostbyname;
    [Test]
    procedure UnNumeroSenzaPortaDovrebbeUsareLaPortaDelServer;
    [Test]
    procedure LocalhostDovrebbeEssereIlLoopbackSenzaChiedereAWindows;
    [Test]
    procedure IlRisolutoreDeiMasterIpv6DovrebbeRisolvereLocalhostConGetaddrinfo;
    [Test]
    procedure IlRisolutoreDeiMasterIpv6DovrebbeLeggereUnNumero;
  end;

implementation

uses
  DelphiDoom.Net.Datagram.WinsockUdp, DelphiDoom.Net.Datagram6.WinsockUdp, DelphiDoom.Net.Datagram6.Types,
  DelphiDoom.Net.Transport.Types, DelphiDoom.Net.Q3.AddressEx.Types, DelphiDoom.Q3Host.MasterAddress.Types,
  DelphiDoom.Quake3.Net.MasterResolver, DelphiDoom.Quake3.Net.Ip6MasterResolver, DelphiDoom.Tests.Shared.Skip;

procedure TTestQ3MasterResolverWinsock.Setup;
begin
  FUdp := TWinsockUdp.Create;
  FUdp6 := TWinsockUdp6.Create;
  FResolver := TQ3UdpMasterResolver.Create(FUdp);
end;

procedure TTestQ3MasterResolverWinsock.TearDown;
begin
  FResolver := nil;
  FUdp6 := nil;
  FUdp := nil;
end;

procedure TTestQ3MasterResolverWinsock.RequireIpv6;
begin
  try
    FUdp6.Open(TNetDatagramAddress6.Loopback(0));
  except
    on E: ENetException do
      TTestSkip.Ignore('IPv6 non disponibile su ::1 su questa macchina: ' + E.Message);
  end;
end;

procedure TTestQ3MasterResolverWinsock.UnNomeEUnaPortaDovrebberoEssereRisoltiDaGethostbyname;
var
  LAddress: TQ3NetAddress;
begin
  // the name is not "localhost" in the exact spelling of the C: it goes to the resolver of Windows
  Assert.IsTrue(FResolver.Resolve('LocalHost:27961', LAddress));
  Assert.AreEqual(Ord(natIp), LAddress.AddressType);
  Assert.AreEqual<Integer>(127, LAddress.Ip[0]);
  Assert.AreEqual<Integer>(1, LAddress.Ip[3]);
  Assert.AreEqual<Integer>(27961, Swap(LAddress.Port));
end;

procedure TTestQ3MasterResolverWinsock.UnNumeroSenzaPortaDovrebbeUsareLaPortaDelServer;
var
  LAddress: TQ3NetAddress;
begin
  Assert.IsTrue(FResolver.Resolve('127.0.0.1', LAddress));
  Assert.AreEqual<Integer>(27960, Swap(LAddress.Port));
end;

procedure TTestQ3MasterResolverWinsock.LocalhostDovrebbeEssereIlLoopbackSenzaChiedereAWindows;
var
  LAddress: TQ3NetAddress;
begin
  Assert.IsTrue(FResolver.Resolve('localhost', LAddress));
  Assert.AreEqual(Ord(natLoopback), LAddress.AddressType);
end;

procedure TTestQ3MasterResolverWinsock.IlRisolutoreDeiMasterIpv6DovrebbeRisolvereLocalhostConGetaddrinfo;
var
  LResolve: TQ3MasterAddressResolve;
  LAddress: TQ3NetAddressEx;
begin
  RequireIpv6;
  LResolve := TQ3Ip6MasterResolver.Make(FUdp6);
  Assert.IsTrue(LResolve('localhost', LAddress), 'getaddrinfo AF_INET6');
  Assert.AreEqual(Ord(naxIp6), LAddress.AddressType);
  Assert.AreEqual<Integer>(1, LAddress.Ip6[15]);
  Assert.AreEqual<Integer>(0, LAddress.Ip6[0]);
end;

procedure TTestQ3MasterResolverWinsock.IlRisolutoreDeiMasterIpv6DovrebbeLeggereUnNumero;
var
  LResolve: TQ3MasterAddressResolve;
  LAddress: TQ3NetAddressEx;
begin
  LResolve := TQ3Ip6MasterResolver.Make(FUdp6);
  Assert.IsTrue(LResolve('::1', LAddress));
  Assert.AreEqual(Ord(naxIp6), LAddress.AddressType);
  Assert.AreEqual<Integer>(1, LAddress.Ip6[15]);
end;

end.
