{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the IPv6 peers of the     }
{  server (no answer of the C: it is a table of this port)                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.PeerAddressTable;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Net.Q3.Types, DelphiDoom.Net.Q3.AddressEx.Types,
  DelphiDoom.Q3Host.PeerAddressTable;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3PeerAddressTable = class
  strict private
    FTable: TQ3PeerAddressTable;
    function Ip6(ALast: Byte; APort: Word; AScope: Cardinal): TQ3NetAddressEx;
    function NumberOf(const ALegacy: TQ3NetAddress): Cardinal;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnIndirizzoIpv6DovrebbeDareUnIndirizzoDiTipoPeerConLaPortaInOrdineDiRete;
    [Test]
    procedure LoStessoPeerConUnaAltraPortaDovrebbeAvereLoStessoNumero;
    [Test]
    procedure UnAltroScopeDovrebbeEssereUnAltroPeer;
    [Test]
    procedure TryResolveDovrebbeRidareIndirizzoScopeEPortaInOrdineDelloHost;
    [Test]
    procedure UnIndirizzoCheNonEIpv6NonDovrebbeEssereMappato;
    [Test]
    procedure UnIndirizzoDiUnAltroTipoNonDovrebbeEssereRisolto;
    [Test]
    procedure IlTestoDovrebbeEssereQuelloDiNetAdrToString;
    [Test]
    procedure UnPeerDimenticatoDovrebbeAvereIlTestoUnknown;
    [Test]
    procedure QuandoEPienaDovrebbeAndarsene;
    [Test]
    procedure IlPeerVistoDiRecenteDovrebbeRestare;
    [Test]
    procedure UnNumeroDimenticatoNonDovrebbeEssereRiusato;
    [Test]
    procedure UnaCapacitaMinimaDovrebbeEssereDue;
  end;

implementation

uses
  DelphiDoom.Q3Host.NetAddressEx;

procedure TTestQ3PeerAddressTable.Setup;
begin
  FTable := TQ3PeerAddressTable.Create;
end;

procedure TTestQ3PeerAddressTable.TearDown;
begin
  FTable.Free;
end;

function TTestQ3PeerAddressTable.Ip6(ALast: Byte; APort: Word; AScope: Cardinal): TQ3NetAddressEx;
begin
  Result := TQ3NetAddressesEx.OfType(naxIp6);
  Result.Ip6[0] := $FE;
  Result.Ip6[1] := $80;
  Result.Ip6[15] := ALast;
  Result.Port := APort;
  Result.ScopeId := AScope;
end;

function TTestQ3PeerAddressTable.NumberOf(const ALegacy: TQ3NetAddress): Cardinal;
begin
  Result := Cardinal(ALegacy.Ip[0]) or (Cardinal(ALegacy.Ip[1]) shl 8) or (Cardinal(ALegacy.Ip[2]) shl 16) or
    (Cardinal(ALegacy.Ip[3]) shl 24);
end;

procedure TTestQ3PeerAddressTable.UnIndirizzoIpv6DovrebbeDareUnIndirizzoDiTipoPeerConLaPortaInOrdineDiRete;
var
  LLegacy: TQ3NetAddress;
begin
  Assert.IsTrue(FTable.Map(Ip6(2, 27960, 7), LLegacy));
  Assert.AreEqual<Integer>(Ord(natIp6Peer), LLegacy.AddressType);
  // 27960 = $6D38: the bytes of the network are 6D 38, the word of the little endian machine is $386D
  Assert.AreEqual<Integer>($386D, LLegacy.Port);
  Assert.AreEqual(1, FTable.Count);
end;

procedure TTestQ3PeerAddressTable.LoStessoPeerConUnaAltraPortaDovrebbeAvereLoStessoNumero;
var
  LFirst, LSecond: TQ3NetAddress;
begin
  FTable.Map(Ip6(2, 27960, 7), LFirst);
  FTable.Map(Ip6(2, 40000, 7), LSecond);
  Assert.AreEqual(NumberOf(LFirst), NumberOf(LSecond));
  Assert.AreNotEqual<Integer>(LFirst.Port, LSecond.Port);
  Assert.AreEqual(1, FTable.Count);
end;

procedure TTestQ3PeerAddressTable.UnAltroScopeDovrebbeEssereUnAltroPeer;
var
  LFirst, LSecond, LThird: TQ3NetAddress;
begin
  FTable.Map(Ip6(2, 27960, 7), LFirst);
  FTable.Map(Ip6(2, 27960, 8), LSecond);
  FTable.Map(Ip6(3, 27960, 7), LThird);
  Assert.AreNotEqual(NumberOf(LFirst), NumberOf(LSecond));
  Assert.AreNotEqual(NumberOf(LFirst), NumberOf(LThird));
  Assert.AreEqual(3, FTable.Count);
end;

procedure TTestQ3PeerAddressTable.TryResolveDovrebbeRidareIndirizzoScopeEPortaInOrdineDelloHost;
var
  LLegacy: TQ3NetAddress;
  LBack: TQ3NetAddressEx;
begin
  FTable.Map(Ip6(2, 27960, 7), LLegacy);
  Assert.IsTrue(FTable.TryResolve(LLegacy, LBack));
  Assert.IsTrue(TQ3NetAddressesEx.Same(Ip6(2, 27960, 7), LBack));
  Assert.AreEqual<Cardinal>(7, LBack.ScopeId);
  Assert.AreEqual<Integer>(27960, LBack.Port);
end;

procedure TTestQ3PeerAddressTable.UnIndirizzoCheNonEIpv6NonDovrebbeEssereMappato;
var
  LLegacy: TQ3NetAddress;
  LAddress: TQ3NetAddressEx;
begin
  LAddress := TQ3NetAddressesEx.OfType(naxIp);
  Assert.IsFalse(FTable.Map(LAddress, LLegacy));
  Assert.AreEqual<Integer>(Ord(natBad), LLegacy.AddressType);
  Assert.AreEqual(0, FTable.Count);
end;

procedure TTestQ3PeerAddressTable.UnIndirizzoDiUnAltroTipoNonDovrebbeEssereRisolto;
var
  LLegacy: TQ3NetAddress;
  LAddress: TQ3NetAddressEx;
begin
  LLegacy := Default(TQ3NetAddress);
  LLegacy.AddressType := Ord(natIp);
  Assert.IsFalse(FTable.TryResolve(LLegacy, LAddress));
  Assert.AreEqual<Integer>(Ord(naxBad), LAddress.AddressType);
end;

procedure TTestQ3PeerAddressTable.IlTestoDovrebbeEssereQuelloDiNetAdrToString;
var
  LLegacy: TQ3NetAddress;
begin
  FTable.Map(Ip6(2, 27960, 7), LLegacy);
  Assert.AreEqual('[fe80::2%7]:27960', string(FTable.Text(LLegacy)));
  FTable.Map(Ip6(9, 27961, 0), LLegacy);
  Assert.AreEqual('[fe80::9]:27961', string(FTable.Text(LLegacy)));
end;

procedure TTestQ3PeerAddressTable.UnPeerDimenticatoDovrebbeAvereIlTestoUnknown;
var
  LLegacy: TQ3NetAddress;
begin
  LLegacy := Default(TQ3NetAddress);
  LLegacy.AddressType := Ord(natIp6Peer);
  LLegacy.Ip[0] := 99;
  Assert.AreEqual('unknown', string(FTable.Text(LLegacy)));
end;

procedure TTestQ3PeerAddressTable.QuandoEPienaDovrebbeAndarsene;
var
  LTable: TQ3PeerAddressTable;
  LFirst, LSecond, LThird, LAgain: TQ3NetAddress;
  LBack: TQ3NetAddressEx;
begin
  LTable := TQ3PeerAddressTable.Create(2);
  try
    LTable.Map(Ip6(1, 1, 0), LFirst);
    LTable.Map(Ip6(2, 1, 0), LSecond);
    LTable.Map(Ip6(3, 1, 0), LThird);
    Assert.AreEqual(2, LTable.Count);
    // the oldest is the one that went
    Assert.IsFalse(LTable.TryResolve(LFirst, LBack));
    Assert.IsTrue(LTable.TryResolve(LSecond, LBack));
    Assert.IsTrue(LTable.TryResolve(LThird, LBack));
    LTable.Map(Ip6(1, 1, 0), LAgain);
    Assert.AreEqual(2, LTable.Count);
  finally
    LTable.Free;
  end;
end;

procedure TTestQ3PeerAddressTable.IlPeerVistoDiRecenteDovrebbeRestare;
var
  LTable: TQ3PeerAddressTable;
  LFirst, LSecond, LThird, LAgain: TQ3NetAddress;
  LBack: TQ3NetAddressEx;
begin
  LTable := TQ3PeerAddressTable.Create(2);
  try
    LTable.Map(Ip6(1, 1, 0), LFirst);
    LTable.Map(Ip6(2, 1, 0), LSecond);
    // the first is seen again: now the second is the oldest
    LTable.Map(Ip6(1, 1, 0), LAgain);
    LTable.Map(Ip6(3, 1, 0), LThird);
    Assert.IsTrue(LTable.TryResolve(LFirst, LBack), 'il primo e'' stato visto di recente');
    Assert.IsFalse(LTable.TryResolve(LSecond, LBack));
  finally
    LTable.Free;
  end;
end;

procedure TTestQ3PeerAddressTable.UnNumeroDimenticatoNonDovrebbeEssereRiusato;
var
  LTable: TQ3PeerAddressTable;
  LFirst, LSecond, LThird, LAgain: TQ3NetAddress;
begin
  LTable := TQ3PeerAddressTable.Create(2);
  try
    LTable.Map(Ip6(1, 1, 0), LFirst);
    LTable.Map(Ip6(2, 1, 0), LSecond);
    LTable.Map(Ip6(3, 1, 0), LThird);
    // the first came back: a new number, so a client that was dropped cannot be mistaken for it
    LTable.Map(Ip6(1, 1, 0), LAgain);
    Assert.AreNotEqual(NumberOf(LFirst), NumberOf(LAgain));
    Assert.AreNotEqual(NumberOf(LSecond), NumberOf(LAgain));
    Assert.AreNotEqual(NumberOf(LThird), NumberOf(LAgain));
  finally
    LTable.Free;
  end;
end;

procedure TTestQ3PeerAddressTable.UnaCapacitaMinimaDovrebbeEssereDue;
var
  LTable: TQ3PeerAddressTable;
  LLegacy: TQ3NetAddress;
begin
  LTable := TQ3PeerAddressTable.Create(0);
  try
    LTable.Map(Ip6(1, 1, 0), LLegacy);
    LTable.Map(Ip6(2, 1, 0), LLegacy);
    Assert.AreEqual(2, LTable.Count);
    LTable.Map(Ip6(3, 1, 0), LLegacy);
    Assert.AreEqual(2, LTable.Count);
  finally
    LTable.Free;
  end;
end;

end.
