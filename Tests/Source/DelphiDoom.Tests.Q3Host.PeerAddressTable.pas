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
    function Flood(AIndex: Integer): TQ3NetAddressEx;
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
    [Test]
    procedure UnPeerFissatoDovrebbeRestareDopoUnDiluvioDiIndirizziNuovi;
    [Test]
    procedure DuePinDovrebberoVolereDueRilasci;
    [Test]
    procedure UnPeerRilasciatoDovrebbePoterAndarsene;
    [Test]
    procedure ATabellaPienaDiPeerFissatiUnIndirizzoNuovoDovrebbeEssereScartato;
    [Test]
    procedure UnPinDiUnIndirizzoCheNonEUnPeerNonDovrebbeFareNulla;
    [Test]
    procedure OgniEspulsioneDovrebbeCostareUnPassoSolo;
    [Test]
    procedure DopoIl32BitDelContatoreUnNumeroVivoNonDovrebbeEssereRiusato;
    [Test]
    procedure AlGiroDel32BitDovrebbeSaltareLoZeroEPoiIlNumeroVivo;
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

function TTestQ3PeerAddressTable.Flood(AIndex: Integer): TQ3NetAddressEx;
begin
  // made up addresses fd00::<index>, never the fe80:: ones of Ip6
  Result := TQ3NetAddressesEx.OfType(naxIp6);
  Result.Ip6[0] := $FD;
  Result.Ip6[12] := Byte(AIndex shr 24);
  Result.Ip6[13] := Byte(AIndex shr 16);
  Result.Ip6[14] := Byte(AIndex shr 8);
  Result.Ip6[15] := Byte(AIndex);
  Result.Port := 40000;
end;

procedure TTestQ3PeerAddressTable.UnPeerFissatoDovrebbeRestareDopoUnDiluvioDiIndirizziNuovi;
var
  LTable: TQ3PeerAddressTable;
  LClient, LFlood, LAgain: TQ3NetAddress;
  LBack: TQ3NetAddressEx;
  LIndex: Integer;
begin
  LTable := TQ3PeerAddressTable.Create(8);
  try
    LTable.Map(Ip6(2, 27960, 7), LClient);
    LTable.Pin(LClient);
    for LIndex := 1 to 100 do
      LTable.Map(Flood(LIndex), LFlood);
    Assert.IsTrue(LTable.TryResolve(LClient, LBack), 'il client fissato e'' ancora nella tabella');
    Assert.IsTrue(TQ3NetAddressesEx.Same(Ip6(2, 27960, 7), LBack));
    LTable.Map(Ip6(2, 27960, 7), LAgain);
    Assert.AreEqual(NumberOf(LClient), NumberOf(LAgain), 'il pacchetto dopo il diluvio ha lo stesso numero');
    Assert.AreEqual(8, LTable.Count);
    Assert.AreEqual(1, LTable.PinnedCount);
  finally
    LTable.Free;
  end;
end;

procedure TTestQ3PeerAddressTable.DuePinDovrebberoVolereDueRilasci;
var
  LTable: TQ3PeerAddressTable;
  LClient, LFlood: TQ3NetAddress;
  LBack: TQ3NetAddressEx;
  LIndex: Integer;
begin
  // two clients behind one address (two qports) are one peer
  LTable := TQ3PeerAddressTable.Create(4);
  try
    LTable.Map(Ip6(2, 27960, 7), LClient);
    LTable.Pin(LClient);
    LTable.Pin(LClient);
    LTable.Release(LClient);
    for LIndex := 1 to 20 do
      LTable.Map(Flood(LIndex), LFlood);
    Assert.IsTrue(LTable.TryResolve(LClient, LBack), 'un pin resta');
    LTable.Release(LClient);
    Assert.AreEqual(0, LTable.PinnedCount);
  finally
    LTable.Free;
  end;
end;

procedure TTestQ3PeerAddressTable.UnPeerRilasciatoDovrebbePoterAndarsene;
var
  LTable: TQ3PeerAddressTable;
  LClient, LFlood: TQ3NetAddress;
  LBack: TQ3NetAddressEx;
  LIndex: Integer;
begin
  LTable := TQ3PeerAddressTable.Create(4);
  try
    LTable.Map(Ip6(2, 27960, 7), LClient);
    LTable.Pin(LClient);
    LTable.Release(LClient);
    // a release that has no pin does nothing
    LTable.Release(LClient);
    for LIndex := 1 to 20 do
      LTable.Map(Flood(LIndex), LFlood);
    Assert.IsFalse(LTable.TryResolve(LClient, LBack));
    Assert.AreEqual(4, LTable.Count);
    Assert.AreEqual(0, LTable.PinnedCount);
  finally
    LTable.Free;
  end;
end;

procedure TTestQ3PeerAddressTable.ATabellaPienaDiPeerFissatiUnIndirizzoNuovoDovrebbeEssereScartato;
var
  LTable: TQ3PeerAddressTable;
  LFirst, LSecond, LNew, LAgain: TQ3NetAddress;
  LBack: TQ3NetAddressEx;
begin
  LTable := TQ3PeerAddressTable.Create(2);
  try
    LTable.Map(Ip6(1, 1, 0), LFirst);
    LTable.Map(Ip6(2, 1, 0), LSecond);
    LTable.Pin(LFirst);
    LTable.Pin(LSecond);
    Assert.IsFalse(LTable.Map(Ip6(3, 1, 0), LNew), 'nessun posto: il datagramma si scarta');
    Assert.AreEqual<Integer>(Ord(natBad), LNew.AddressType);
    Assert.AreEqual(2, LTable.Count);
    Assert.IsTrue(LTable.TryResolve(LFirst, LBack));
    Assert.IsTrue(LTable.TryResolve(LSecond, LBack));
    // a peer that is already there is still mapped
    Assert.IsTrue(LTable.Map(Ip6(1, 2, 0), LAgain));
    Assert.AreEqual(NumberOf(LFirst), NumberOf(LAgain));
    // once one is released there is room again
    LTable.Release(LSecond);
    Assert.IsTrue(LTable.Map(Ip6(3, 1, 0), LNew));
    Assert.IsFalse(LTable.TryResolve(LSecond, LBack));
  finally
    LTable.Free;
  end;
end;

procedure TTestQ3PeerAddressTable.UnPinDiUnIndirizzoCheNonEUnPeerNonDovrebbeFareNulla;
var
  LLegacy: TQ3NetAddress;
begin
  LLegacy := Default(TQ3NetAddress);
  LLegacy.AddressType := Ord(natIp);
  FTable.Pin(LLegacy);
  LLegacy.AddressType := Ord(natIp6Peer);
  LLegacy.Ip[0] := 99;
  // a number the table does not have
  FTable.Pin(LLegacy);
  FTable.Release(LLegacy);
  Assert.AreEqual(0, FTable.PinnedCount);
  Assert.AreEqual(0, FTable.Count);
end;

procedure TTestQ3PeerAddressTable.OgniEspulsioneDovrebbeCostareUnPassoSolo;
const
  NEW_ADDRESSES = 1000;
var
  LLegacy: TQ3NetAddress;
  LIndex: Integer;
  LBefore: Int64;
begin
  for LIndex := 1 to TQ3PeerAddressTable.DEFAULT_CAPACITY do
    FTable.Map(Flood(LIndex), LLegacy);
  Assert.AreEqual(TQ3PeerAddressTable.DEFAULT_CAPACITY, FTable.Count);
  LBefore := FTable.Operations;
  for LIndex := 1 to NEW_ADDRESSES do
    FTable.Map(Flood(TQ3PeerAddressTable.DEFAULT_CAPACITY + LIndex), LLegacy);
  // the old table went through all of the 4096 peers for each new address
  Assert.IsTrue(FTable.Operations - LBefore <= NEW_ADDRESSES,
    Format('passi per %d espulsioni: %d', [NEW_ADDRESSES, FTable.Operations - LBefore]));
  Assert.AreEqual(TQ3PeerAddressTable.DEFAULT_CAPACITY, FTable.Count);
end;

procedure TTestQ3PeerAddressTable.DopoIl32BitDelContatoreUnNumeroVivoNonDovrebbeEssereRiusato;
var
  LTable: TQ3PeerAddressTable;
  LFirst, LSecond, LThird: TQ3NetAddress;
  LBack: TQ3NetAddressEx;
begin
  LTable := TQ3PeerAddressTable.Create(4);
  try
    LTable.Map(Ip6(1, 1, 0), LFirst);
    Assert.AreEqual<Cardinal>(1, NumberOf(LFirst));
    // 2^32 - 1 addresses came and went: the next number of 32 bits would be 1 again
    LTable.SkipNumbers($FFFFFFFF);
    Assert.WillNotRaise(
      procedure
      begin
        LTable.Map(Ip6(2, 1, 0), LSecond);
        LTable.Map(Ip6(3, 1, 0), LThird);
      end);
    Assert.AreNotEqual(NumberOf(LFirst), NumberOf(LSecond));
    Assert.AreNotEqual<Cardinal>(0, NumberOf(LSecond));
    Assert.AreNotEqual(NumberOf(LSecond), NumberOf(LThird));
    Assert.AreEqual(3, LTable.Count);
    Assert.IsTrue(LTable.TryResolve(LFirst, LBack));
    Assert.IsTrue(TQ3NetAddressesEx.SameBase(Ip6(1, 1, 0), LBack), 'il primo resta il primo');
    Assert.IsTrue(LTable.TryResolve(LSecond, LBack));
    Assert.IsTrue(TQ3NetAddressesEx.SameBase(Ip6(2, 1, 0), LBack), 'il secondo non e'' il primo');
    Assert.IsTrue(LTable.TryResolve(LThird, LBack));
    Assert.IsTrue(TQ3NetAddressesEx.SameBase(Ip6(3, 1, 0), LBack));
  finally
    LTable.Free;
  end;
end;

procedure TTestQ3PeerAddressTable.AlGiroDel32BitDovrebbeSaltareLoZeroEPoiIlNumeroVivo;
var
  LTable: TQ3PeerAddressTable;
  LFirst, LSecond: TQ3NetAddress;
begin
  LTable := TQ3PeerAddressTable.Create(4);
  try
    LTable.Map(Ip6(1, 1, 0), LFirst);
    // the next number of 32 bits would be 0 (never a number), then 1 (still the first peer's)
    LTable.SkipNumbers($FFFFFFFE);
    Assert.WillNotRaise(
      procedure
      begin
        LTable.Map(Ip6(2, 1, 0), LSecond);
      end);
    Assert.AreEqual<Cardinal>(2, NumberOf(LSecond));
    Assert.AreEqual(2, LTable.Count);
  finally
    LTable.Free;
  end;
end;

end.
