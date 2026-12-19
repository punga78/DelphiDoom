{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the network addresses     }
{  with IPv6 (no source of ioquake3 here: the expectations are written by      }
{  hand, the IPv4 and loopback ones are the answers of 1.32)                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.NetAddressEx;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Net.Q3.Types, DelphiDoom.Net.Q3.AddressEx.Types,
  DelphiDoom.Q3Host.NetAddressEx;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3NetAddressEx = class
  strict private
    function Parse(const AText: AnsiString): TQ3NetAddressEx;
  public
    [Test]
    procedure IlRecordDovrebbeAvereLaDimensioneDelFormato;
    [Test]
    procedure IlRecordVecchioDovrebbeRestareDiVentiByte;
    [Test]
    procedure IlTipoDovrebbeAvereIValoriDiIoquake3;
    [Test]
    procedure LIndirizzoIpv4ELoopbackDovrebberoDareLeRisposteDi132;
    [Test]
    procedure UnIndirizzoIpv6DovrebbeEssereLettoConEsenzaPorta;
    [Test]
    procedure UnTestoMalformatoDovrebbeDareIndirizzoNonValido;
    [Test]
    procedure IlTestoDovrebbeAvereLeParentesiPerIpv6;
    [Test]
    procedure IlConfrontoDovrebbeDistinguereTipoIndirizzoPortaEScope;
    [Test]
    procedure IlConfrontoDiBaseDovrebbeIgnorareLaPorta;
    [Test]
    procedure GliAltriTipiNonDovrebberoEssereUguali;
    [Test]
    procedure LIndirizzoVecchioDovrebbeAndareEVenire;
    [Test]
    procedure UnIndirizzoIpxOIpv6NonDovrebbeEssereConvertito;
  end;

implementation

function TTestQ3NetAddressEx.Parse(const AText: AnsiString): TQ3NetAddressEx;
begin
  TQ3NetAddressesEx.TryParse(AText, Result);
end;

procedure TTestQ3NetAddressEx.IlRecordDovrebbeAvereLaDimensioneDelFormato;
begin
  // type 4, ip 4, ip6 16, port 2, scope 4: no padding, no pointers
  Assert.AreEqual<Integer>(30, SizeOf(TQ3NetAddressEx));
end;

procedure TTestQ3NetAddressEx.IlRecordVecchioDovrebbeRestareDiVentiByte;
begin
  Assert.AreEqual<Integer>(20, SizeOf(TQ3NetAddress));
end;

procedure TTestQ3NetAddressEx.IlTipoDovrebbeAvereIValoriDiIoquake3;
begin
  Assert.AreEqual<Integer>(4, Ord(naxIp));
  Assert.AreEqual<Integer>(5, Ord(naxIp6));
  Assert.AreEqual<Integer>(6, Ord(naxMulticast6));
  Assert.AreEqual<Integer>(7, Ord(naxUnspec));
end;

procedure TTestQ3NetAddressEx.LIndirizzoIpv4ELoopbackDovrebberoDareLeRisposteDi132;
var
  LAddress: TQ3NetAddressEx;
begin
  Assert.IsTrue(TQ3NetAddressesEx.TryParse('10.1.2.3:27961', LAddress));
  Assert.AreEqual<Integer>(Ord(naxIp), LAddress.AddressType);
  Assert.AreEqual<Integer>(3, LAddress.Ip[3]);
  Assert.AreEqual<Integer>(27961, LAddress.Port);
  Assert.AreEqual('10.1.2.3:27961', string(TQ3NetAddressesEx.ToText(LAddress)));
  Assert.IsTrue(TQ3NetAddressesEx.TryParse('10.1.2.3', LAddress));
  Assert.AreEqual<Integer>(27960, LAddress.Port, 'porta del server');
  Assert.IsTrue(TQ3NetAddressesEx.TryParse('localhost', LAddress));
  Assert.AreEqual<Integer>(Ord(naxLoopback), LAddress.AddressType);
  Assert.AreEqual('loopback', string(TQ3NetAddressesEx.ToText(LAddress)));
end;

procedure TTestQ3NetAddressEx.UnIndirizzoIpv6DovrebbeEssereLettoConEsenzaPorta;
var
  LAddress: TQ3NetAddressEx;
begin
  Assert.IsTrue(TQ3NetAddressesEx.TryParse('[2001:db8::1]:4000', LAddress));
  Assert.AreEqual<Integer>(Ord(naxIp6), LAddress.AddressType);
  Assert.AreEqual<Integer>($20, LAddress.Ip6[0]);
  Assert.AreEqual<Integer>(1, LAddress.Ip6[15]);
  Assert.AreEqual<Integer>(4000, LAddress.Port);
  Assert.IsTrue(TQ3NetAddressesEx.TryParse('2001:db8::1', LAddress));
  Assert.AreEqual<Integer>(27960, LAddress.Port, 'senza porta: quella del server');
  Assert.IsTrue(TQ3NetAddressesEx.TryParse('[fe80::5%9]', LAddress));
  Assert.AreEqual<Cardinal>(9, LAddress.ScopeId);
  Assert.AreEqual<Integer>(27960, LAddress.Port);
  Assert.IsTrue(TQ3NetAddressesEx.TryParse('::1', LAddress));
  Assert.AreEqual<Integer>(Ord(naxIp6), LAddress.AddressType);
end;

procedure TTestQ3NetAddressEx.UnTestoMalformatoDovrebbeDareIndirizzoNonValido;
var
  LAddress: TQ3NetAddressEx;
begin
  Assert.IsFalse(TQ3NetAddressesEx.TryParse('[::1', LAddress));
  Assert.AreEqual<Integer>(Ord(naxBad), LAddress.AddressType);
  Assert.IsFalse(TQ3NetAddressesEx.TryParse('1:2:3', LAddress));
  Assert.IsFalse(TQ3NetAddressesEx.TryParse('[::1]:99999', LAddress));
  Assert.IsFalse(TQ3NetAddressesEx.TryParse('example.com', LAddress), 'i nomi non si risolvono qui');
  Assert.IsFalse(TQ3NetAddressesEx.TryParse('', LAddress));
  Assert.AreEqual<Integer>(Ord(naxBad), LAddress.AddressType);
end;

procedure TTestQ3NetAddressEx.IlTestoDovrebbeAvereLeParentesiPerIpv6;
begin
  Assert.AreEqual('[2001:db8::1]:4000', string(TQ3NetAddressesEx.ToText(Parse('[2001:db8::1]:4000'))));
  Assert.AreEqual('[fe80::5%9]:27960', string(TQ3NetAddressesEx.ToText(Parse('fe80::5%9'))));
  Assert.AreEqual('2001:db8::1', string(TQ3NetAddressesEx.BaseToText(Parse('[2001:db8::1]:4000'))));
  Assert.AreEqual('10.0.0.1', string(TQ3NetAddressesEx.BaseToText(Parse('10.0.0.1:5'))));
  Assert.AreEqual('bot', string(TQ3NetAddressesEx.ToText(TQ3NetAddressesEx.OfType(naxBot))));
  Assert.AreEqual('bad', string(TQ3NetAddressesEx.ToText(TQ3NetAddressesEx.OfType(naxBad))));
  Assert.AreEqual('broadcast', string(TQ3NetAddressesEx.ToText(TQ3NetAddressesEx.OfType(naxBroadcast))));
end;

procedure TTestQ3NetAddressEx.IlConfrontoDovrebbeDistinguereTipoIndirizzoPortaEScope;
begin
  Assert.IsTrue(TQ3NetAddressesEx.Same(Parse('10.0.0.1:5'), Parse('10.0.0.1:5')));
  Assert.IsFalse(TQ3NetAddressesEx.Same(Parse('10.0.0.1:5'), Parse('10.0.0.1:6')));
  Assert.IsFalse(TQ3NetAddressesEx.Same(Parse('10.0.0.1:5'), Parse('10.0.0.2:5')));
  Assert.IsTrue(TQ3NetAddressesEx.Same(Parse('[::1]:5'), Parse('[0:0:0:0:0:0:0:1]:5')));
  Assert.IsFalse(TQ3NetAddressesEx.Same(Parse('[::1]:5'), Parse('[::1]:6')));
  Assert.IsFalse(TQ3NetAddressesEx.Same(Parse('[::1]:5'), Parse('[::2]:5')));
  Assert.IsFalse(TQ3NetAddressesEx.Same(Parse('[fe80::1%3]:5'), Parse('[fe80::1%4]:5')), 'scope');
  Assert.IsFalse(TQ3NetAddressesEx.Same(Parse('10.0.0.1:5'), Parse('[::1]:5')), 'tipo');
  Assert.IsTrue(TQ3NetAddressesEx.Same(Parse('localhost'), Parse('localhost')));
end;

procedure TTestQ3NetAddressEx.IlConfrontoDiBaseDovrebbeIgnorareLaPorta;
begin
  Assert.IsTrue(TQ3NetAddressesEx.SameBase(Parse('10.0.0.1:5'), Parse('10.0.0.1:6')));
  Assert.IsTrue(TQ3NetAddressesEx.SameBase(Parse('[::1]:5'), Parse('[::1]:6')));
  Assert.IsFalse(TQ3NetAddressesEx.SameBase(Parse('[::1]:5'), Parse('[::2]:5')));
  Assert.IsFalse(TQ3NetAddressesEx.SameBase(Parse('10.0.0.1'), Parse('10.0.0.2')));
end;

procedure TTestQ3NetAddressEx.GliAltriTipiNonDovrebberoEssereUguali;
var
  LType: TQ3NetAddressExType;
begin
  for LType in [naxBot, naxBad, naxBroadcast, naxMulticast6, naxUnspec] do
    Assert.IsFalse(TQ3NetAddressesEx.Same(TQ3NetAddressesEx.OfType(LType), TQ3NetAddressesEx.OfType(LType)),
      IntToStr(Ord(LType)));
end;

procedure TTestQ3NetAddressEx.LIndirizzoVecchioDovrebbeAndareEVenire;
var
  LLegacy, LBack: TQ3NetAddress;
  LAddress: TQ3NetAddressEx;
begin
  LLegacy := Default(TQ3NetAddress);
  LLegacy.AddressType := Ord(natIp);
  LLegacy.Ip[0] := 192;
  LLegacy.Ip[3] := 9;
  LLegacy.Port := 1234;
  Assert.IsTrue(TQ3NetAddressesEx.FromLegacy(LLegacy, LAddress));
  Assert.AreEqual<Integer>(Ord(naxIp), LAddress.AddressType);
  Assert.AreEqual('192.0.0.9:1234', string(TQ3NetAddressesEx.ToText(LAddress)));
  Assert.IsTrue(TQ3NetAddressesEx.TryToLegacy(LAddress, LBack));
  Assert.IsTrue(CompareMem(@LLegacy, @LBack, SizeOf(LLegacy)));
  LLegacy.AddressType := Ord(natLoopback);
  Assert.IsTrue(TQ3NetAddressesEx.FromLegacy(LLegacy, LAddress));
  Assert.AreEqual<Integer>(Ord(naxLoopback), LAddress.AddressType);
  LLegacy.AddressType := Ord(natBroadcast);
  Assert.IsTrue(TQ3NetAddressesEx.FromLegacy(LLegacy, LAddress));
  Assert.AreEqual<Integer>(Ord(naxBroadcast), LAddress.AddressType);
end;

procedure TTestQ3NetAddressEx.UnIndirizzoIpxOIpv6NonDovrebbeEssereConvertito;
var
  LLegacy: TQ3NetAddress;
  LAddress: TQ3NetAddressEx;
begin
  LLegacy := Default(TQ3NetAddress);
  LLegacy.AddressType := Ord(natIpx);
  Assert.IsFalse(TQ3NetAddressesEx.FromLegacy(LLegacy, LAddress));
  Assert.AreEqual<Integer>(Ord(naxBad), LAddress.AddressType);
  Assert.IsFalse(TQ3NetAddressesEx.TryToLegacy(Parse('[::1]:5'), LLegacy));
  Assert.AreEqual<Integer>(Ord(natBad), LLegacy.AddressType);
  Assert.IsFalse(TQ3NetAddressesEx.TryToLegacy(TQ3NetAddressesEx.OfType(naxMulticast6), LLegacy));
end;

end.
