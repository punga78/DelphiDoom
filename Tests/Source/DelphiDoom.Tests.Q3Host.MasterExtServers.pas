{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - getserversExt: the        }
{  request and the answer of a master, on bytes made by hand (there is no      }
{  source of ioquake3 here: no answer of the C)                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$Q-}
{$R-}
unit DelphiDoom.Tests.Q3Host.MasterExtServers;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Q3Host.Client.Types,
  DelphiDoom.Q3Host.UiLanServers, DelphiDoom.Q3Host.MasterExt.Types, DelphiDoom.Q3Host.MasterExtServers;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3MasterExtServers = class
  strict private
    FLan: TQ3LanServers;
    FLanIntf: IInterface;
    FMaster: TQ3MasterExtServers;
    FOutput: TStringList;
    function Header: TBytes;
    function Ip4(AFirst, ASecond, AThird, AFourth: Byte; APort: Word): TBytes;
    function Ip6(ALast: Byte; APort: Word): TBytes;
    function Join(const AParts: array of TBytes): TBytes;
    function Eot: TBytes;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure LaRichiestaDovrebbeAvereIlGiocoIlProtocolloELeParoleChiave;
    [Test]
    procedure UnDatagrammaDiAltroTipoNonDovrebbeEssereLetto;
    [Test]
    procedure LaRispostaVecchiaNonDovrebbeEssereUnaRispostaExt;
    [Test]
    procedure IRecordIpv4EIpv6DovrebberoEssereLettiNellOrdine;
    [Test]
    procedure LaPortaDovrebbeEssereInOrdineDiRete;
    [Test]
    procedure IlRecordTroncatoDovrebbeFinireLaLista;
    [Test]
    procedure UnSeparatoreSbagliatoDovrebbeFinireLaLista;
    [Test]
    procedure LaFineEotDovrebbeFinireLaLista;
    [Test]
    procedure GliIpv6DovrebberoEntrareNellaListaDopoGliIpv4;
    [Test]
    procedure UnaRispostaSoloIpv6DovrebbeContareIlMasterComeRisposto;
    [Test]
    procedure DuecentocinquantaseiServerDovrebberoFermareLaLettura;
  end;

implementation

uses
  DelphiDoom.Q3Host.MasterExtResponse;

procedure TTestQ3MasterExtServers.Setup;
begin
  FOutput := TStringList.Create;
  FLan := TQ3LanServers.Create(nil);
  FLanIntf := FLan;
  FMaster := TQ3MasterExtServers.Create(FLan,
    procedure(AText: AnsiString)
    begin
      FOutput.Add(string(AText));
    end);
end;

procedure TTestQ3MasterExtServers.TearDown;
begin
  FreeAndNil(FMaster);
  FLanIntf := nil;
  FOutput.Free;
end;

function TTestQ3MasterExtServers.Header: TBytes;
begin
  Result := TBytes.Create($FF, $FF, $FF, $FF) + TEncoding.ASCII.GetBytes('getserversExtResponse');
end;

function TTestQ3MasterExtServers.Ip4(AFirst, ASecond, AThird, AFourth: Byte; APort: Word): TBytes;
begin
  Result := TBytes.Create(Ord('\'), AFirst, ASecond, AThird, AFourth, Byte(APort shr 8), Byte(APort));
end;

// 2001:db8::<last>
function TTestQ3MasterExtServers.Ip6(ALast: Byte; APort: Word): TBytes;
begin
  Result := TBytes.Create(Ord('/'), $20, $01, $0D, $B8, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, ALast, Byte(APort shr 8),
    Byte(APort));
end;

function TTestQ3MasterExtServers.Eot: TBytes;
begin
  Result := TBytes.Create(Ord('\'), Ord('E'), Ord('O'), Ord('T'), 0, 0, 0);
end;

function TTestQ3MasterExtServers.Join(const AParts: array of TBytes): TBytes;
var
  LPart: TBytes;
begin
  Result := nil;
  for LPart in AParts do
    Result := Result + LPart;
end;

procedure TTestQ3MasterExtServers.LaRichiestaDovrebbeAvereIlGiocoIlProtocolloELeParoleChiave;
begin
  Assert.AreEqual('getserversExt Quake3Arena 68 ipv6 full',
    string(TQ3MasterExtServers.Request('Quake3Arena', ['globalservers', '0', '68', 'ipv6', 'full'])));
  Assert.AreEqual('getserversExt Quake3Arena ',
    string(TQ3MasterExtServers.Request('Quake3Arena', ['globalservers'])));
end;

procedure TTestQ3MasterExtServers.UnDatagrammaDiAltroTipoNonDovrebbeEssereLetto;
begin
  Assert.IsFalse(FMaster.TryResponse(TEncoding.ASCII.GetBytes('infoResponse')));
  Assert.IsFalse(FMaster.TryResponse(nil));
  Assert.AreEqual(0, FOutput.Count);
end;

procedure TTestQ3MasterExtServers.LaRispostaVecchiaNonDovrebbeEssereUnaRispostaExt;
begin
  Assert.IsFalse(TQ3MasterExtResponse.Matches(TBytes.Create($FF, $FF, $FF, $FF) +
    TEncoding.ASCII.GetBytes('getserversResponse')));
end;

procedure TTestQ3MasterExtServers.IRecordIpv4EIpv6DovrebberoEssereLettiNellOrdine;
var
  LServers: TArray<TQ3ExtServerAddress>;
begin
  LServers := TQ3MasterExtResponse.Parse(Join([Header, Ip4(10, 1, 2, 3, 27960), Ip6(7, 27961),
    Ip4(10, 1, 2, 4, 27962), Eot]));
  Assert.AreEqual<Integer>(3, Length(LServers));
  Assert.IsTrue(LServers[0].Family = sfIp);
  Assert.AreEqual(Byte(3), LServers[0].Ip[3]);
  Assert.IsTrue(LServers[1].Family = sfIp6);
  Assert.AreEqual(Byte($20), LServers[1].Ip6[0]);
  Assert.AreEqual(Byte(7), LServers[1].Ip6[15]);
  Assert.AreEqual(Word(27961), LServers[1].Port);
  Assert.AreEqual(Byte(4), LServers[2].Ip[3]);
end;

procedure TTestQ3MasterExtServers.LaPortaDovrebbeEssereInOrdineDiRete;
var
  LServers: TArray<TQ3ExtServerAddress>;
begin
  LServers := TQ3MasterExtResponse.Parse(Join([Header, Ip4(1, 2, 3, 4, $1234), Eot]));
  Assert.AreEqual(Word($1234), LServers[0].Port);
end;

procedure TTestQ3MasterExtServers.IlRecordTroncatoDovrebbeFinireLaLista;
var
  LData: TBytes;
begin
  LData := Join([Header, Ip4(1, 2, 3, 4, 100), Ip6(1, 200)]);
  // the IPv6 record loses its last two bytes (and the separator it needs)
  SetLength(LData, Length(LData) - 2);
  Assert.AreEqual<Integer>(1, Length(TQ3MasterExtResponse.Parse(LData)), 'the cut record is not counted');
  LData := Join([Header, Ip4(1, 2, 3, 4, 100), Ip6(1, 200), Ip4(5, 6, 7, 8, 300)]);
  SetLength(LData, Length(LData) - 3);
  Assert.AreEqual<Integer>(2, Length(TQ3MasterExtResponse.Parse(LData)));
end;

procedure TTestQ3MasterExtServers.UnSeparatoreSbagliatoDovrebbeFinireLaLista;
var
  LData: TBytes;
begin
  LData := Join([Header, Ip4(1, 2, 3, 4, 100), Ip4(5, 6, 7, 8, 300), Eot]);
  // the byte after the second record is not a separator
  LData[Length(LData) - 7] := Ord('x');
  Assert.AreEqual<Integer>(1, Length(TQ3MasterExtResponse.Parse(LData)));
end;

procedure TTestQ3MasterExtServers.LaFineEotDovrebbeFinireLaLista;
begin
  Assert.AreEqual<Integer>(2,
    Length(TQ3MasterExtResponse.Parse(Join([Header, Ip4(1, 2, 3, 4, 100), Ip6(1, 200), Eot]))));
  Assert.AreEqual<Integer>(0, Length(TQ3MasterExtResponse.Parse(Join([Header, Eot]))));
end;

procedure TTestQ3MasterExtServers.GliIpv6DovrebberoEntrareNellaListaDopoGliIpv4;
begin
  FLan.BeginMasterRequest(0);
  Assert.IsTrue(FMaster.TryResponse(Join([Header, Ip4(10, 1, 2, 3, 27960), Ip6(7, 27961), Ip4(10, 1, 2, 4, 27962),
    Eot])));
  Assert.AreEqual(3, FLan.GetServerCount(Q3_AS_GLOBAL));
  Assert.AreEqual(Byte(4), FLan.GetServer(Q3_AS_GLOBAL, 1).Address.Ip[3]);
  Assert.AreEqual(Byte(7), FLan.GetServer(Q3_AS_GLOBAL, 2).Address.Ip6[15]);
  Assert.AreEqual<Word>(27961, FLan.GetServer(Q3_AS_GLOBAL, 2).Address.Port);
  Assert.AreEqual<Integer>(1, Length(FMaster.Ipv6Servers));
  Assert.AreEqual(Byte(7), FMaster.Ipv6Servers[0].Ip6[15]);
  Assert.AreEqual('3 servers parsed (total 3), 0 IPv6 not listed'#10, FOutput[FOutput.Count - 1]);
  FMaster.Clear;
  Assert.AreEqual<Integer>(0, Length(FMaster.Ipv6Servers));
end;

procedure TTestQ3MasterExtServers.UnaRispostaSoloIpv6DovrebbeContareIlMasterComeRisposto;
begin
  FLan.BeginMasterRequest(0);
  Assert.AreEqual(-1, FLan.GetServerCount(Q3_AS_GLOBAL), 'waiting');
  Assert.IsTrue(FMaster.TryResponse(Join([Header, Ip6(1, 100), Eot])));
  Assert.AreEqual(1, FLan.GetServerCount(Q3_AS_GLOBAL), 'answered, with the IPv6 server only');
end;

procedure TTestQ3MasterExtServers.DuecentocinquantaseiServerDovrebberoFermareLaLettura;
var
  LData: TBytes;
  LIndex: Integer;
begin
  LData := Header;
  for LIndex := 0 to 299 do
    LData := LData + Ip4(10, 0, Byte(LIndex shr 8), Byte(LIndex), 100);
  LData := LData + Eot;
  Assert.AreEqual<Integer>(256, Length(TQ3MasterExtResponse.Parse(LData)));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3MasterExtServers);

end.
