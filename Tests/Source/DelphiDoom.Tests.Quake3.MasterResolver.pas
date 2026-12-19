{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - the names of the master servers (NET_StringToAdr   }
{  over a network in memory: no name server is asked)                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.MasterResolver;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Net.Datagram.Intf, DelphiDoom.Net.Q3.Types,
  DelphiDoom.Q3Host.MasterHeartbeat.Intf, DelphiDoom.Tests.Quake3.UdpFake;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3MasterResolver = class
  strict private
    FNetwork: TQ3FakeUdpNetwork;
    FResolver: IQ3MasterResolver;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure LocalhostDovrebbeEssereIlLoopback;
    [Test]
    procedure UnIndirizzoSenzaPortaDovrebbeUsareLaPortaDelServer;
    [Test]
    procedure UnaPortaNelNomeDovrebbeEssereMantenuta;
    [Test]
    procedure UnNomeSconosciutoDovrebbeDareFalso;
    [Test]
    procedure UnaReteMancanteDovrebbeSollevareEccezione;
  end;

implementation

uses
  DelphiDoom.Quake3.Net.MasterResolver;

procedure TTestQ3MasterResolver.Setup;
begin
  FNetwork := TQ3FakeUdpNetwork.Create;
  FResolver := TQ3UdpMasterResolver.Create(FNetwork.Machine(1));
end;

procedure TTestQ3MasterResolver.TearDown;
begin
  FResolver := nil;
  FNetwork.Free;
end;

procedure TTestQ3MasterResolver.LocalhostDovrebbeEssereIlLoopback;
var
  LAddress: TQ3NetAddress;
begin
  Assert.IsTrue(FResolver.Resolve('localhost', LAddress));
  Assert.AreEqual(Ord(natLoopback), LAddress.AddressType);
end;

procedure TTestQ3MasterResolver.UnIndirizzoSenzaPortaDovrebbeUsareLaPortaDelServer;
var
  LAddress: TQ3NetAddress;
begin
  Assert.IsTrue(FResolver.Resolve('10.0.0.9', LAddress));
  Assert.AreEqual(Ord(natIp), LAddress.AddressType);
  Assert.AreEqual<Integer>(10, LAddress.Ip[0]);
  Assert.AreEqual<Integer>(9, LAddress.Ip[3]);
  // PORT_SERVER, in the order of the network
  Assert.AreEqual<Integer>(27960, Swap(LAddress.Port));
end;

procedure TTestQ3MasterResolver.UnaPortaNelNomeDovrebbeEssereMantenuta;
var
  LAddress: TQ3NetAddress;
begin
  Assert.IsTrue(FResolver.Resolve('10.0.0.9:27950', LAddress));
  Assert.AreEqual<Integer>(9, LAddress.Ip[3]);
  Assert.AreEqual<Integer>(27950, Swap(LAddress.Port));
end;

procedure TTestQ3MasterResolver.UnNomeSconosciutoDovrebbeDareFalso;
var
  LAddress: TQ3NetAddress;
begin
  Assert.IsFalse(FResolver.Resolve('nowhere.example', LAddress));
  Assert.IsFalse(FResolver.Resolve('nowhere.example:27950', LAddress));
end;

procedure TTestQ3MasterResolver.UnaReteMancanteDovrebbeSollevareEccezione;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3UdpMasterResolver.Create(nil);
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3MasterResolver);

end.
