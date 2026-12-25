{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the lists of servers of    }
{  the menus (TQ3LanServers) on what the answers of the network write in them:  }
{  the local scan, the info of a server, the answers of the masters and the     }
{  slots that do not exist                                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.LanServers;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Q3Host.Types, DelphiDoom.Q3Host.Client.Types,
  DelphiDoom.Q3Host.Client.Intf, DelphiDoom.Q3Host.UiNetAddress, DelphiDoom.Q3Host.UiPingList,
  DelphiDoom.Q3Host.UiLanServers;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3LanServers = class
  strict private
    FLan: TQ3LanServers;
    FKeeper: IQ3HostLan;
    FNow: Integer;
    class function Address(AOctet: Byte; APort: Word = 27960): DelphiDoom.Q3Host.UiNetAddress.TQ3NetAddress; static;
    class function MasterAddress(AOctet: Byte): TQ3ServerAddress; static;
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure DovrebbeAggiungereLeRisposteDellaScansioneUnaSolaVolta;
    [Test]
    procedure DovrebbeRifiutareLeRisposteSeLaListaLocaleEPiena;
    [Test]
    procedure DovrebbeSvuotareLaListaLocaleLasciandoLaVisibilita;
    [Test]
    procedure LaRispostaDiUnPingDovrebbeScrivereLeInformazioniNelServer;
    [Test]
    procedure LaRispostaSenzaInformazioniDovrebbeCambiareSoloIlPing;
    [Test]
    procedure UnaRispostaDiUnIndirizzoSconosciutoNonDovrebbeEssereUnPing;
    [Test]
    procedure UnNomeLungoDovrebbeEssereTroncatoATrentuno;
    [Test]
    procedure SenzaCodaDiPingNienteDovrebbeRispondere;
    [Test]
    procedure UnoSlotCheNonEsisteDovrebbeSollevareUnaEccezione;
    [Test]
    procedure UnNumeroDiServerFuoriDallaListaDovrebbeSollevareUnaEccezione;
    [Test]
    procedure LaRichiestaAlMasterDovrebbeDareMenoUnoFinoAllaRisposta;
    [Test]
    procedure IServerDelMasterDovrebbeEntrareNellaListaDelMaster;
    [Test]
    procedure IServerCheNonEntranoNellaListaGlobaleDovrebberoAndareAgliIndirizziAggiuntivi;
    [Test]
    procedure UnIndirizzoAggiuntivoCheNonEsisteDovrebbeSollevareUnaEccezione;
    [Test]
    procedure IlConfrontoDeiNomiDovrebbeIgnorareLeMaiuscoleEPrendereIlPiuCortoPrima;
    [Test]
    procedure IlConfrontoDovrebbeSeguireLaChiaveELaDirezione;
    [Test]
    procedure IlConfrontoDiSlotCheNonEsistonoDovrebbeDareZero;
    [Test]
    procedure DueIndirizziDovrebberoEssereUgualiSoloSeIlTipoELaRetePiaccionano;
    [Test]
    procedure LaPortaDiUnIndirizzoDovrebbeEssereLettaComeAtoi;
    [Test]
    procedure UnPingDovrebbeEssereCancellatoEDareLeInformazioniDellaRisposta;
    [Test]
    procedure UnPreferitoIpv6DovrebbeEssereAggiuntoScrittoERimosso;
    [Test]
    procedure UnIndirizzoIpv6SbagliatoNonDovrebbeEssereUguale;
    [Test]
    procedure IServerIpv6DovrebberoAvereIlPingChiesto;
    [Test]
    procedure GliIpv6DelMasterNonDovrebberoSuperareLaLista;
  end;

implementation

class function TTestQ3LanServers.Address(AOctet: Byte; APort: Word): DelphiDoom.Q3Host.UiNetAddress.TQ3NetAddress;
begin
  Result := Default(DelphiDoom.Q3Host.UiNetAddress.TQ3NetAddress);
  Result.AddressType := NaIp;
  Result.Ip[0] := 10;
  Result.Ip[3] := AOctet;
  Result.Port := APort;
end;

class function TTestQ3LanServers.MasterAddress(AOctet: Byte): TQ3ServerAddress;
begin
  Result := Default(TQ3ServerAddress);
  Result.Ip[0] := 10;
  Result.Ip[3] := AOctet;
  Result.Port := 27960;
end;

procedure TTestQ3LanServers.Setup;
begin
  FNow := 1000;
  FLan := TQ3LanServers.Create(TQ3PingList.Create(
    function: Integer
    begin
      Result := FNow;
    end,
    function: Integer
    begin
      Result := 800;
    end));
  FKeeper := FLan;
end;

procedure TTestQ3LanServers.DovrebbeAggiungereLeRisposteDellaScansioneUnaSolaVolta;
var
  LServer: TQ3LanServer;
begin
  Assert.IsTrue(FLan.AddLocalReply(Address(1)));
  Assert.IsFalse(FLan.AddLocalReply(Address(1)), 'the same address');
  Assert.IsTrue(FLan.AddLocalReply(Address(2)));
  Assert.AreEqual(2, FLan.GetServerCount(Q3_AS_LOCAL));
  LServer := FLan.GetServer(Q3_AS_LOCAL, 0);
  Assert.AreEqual(-1, LServer.Ping, 'no ping yet');
  Assert.AreEqual(Ord(NaIp), LServer.NetType);
  Assert.AreEqual(Byte(1), LServer.Address.Ip[3]);
end;

procedure TTestQ3LanServers.DovrebbeRifiutareLeRisposteSeLaListaLocaleEPiena;
var
  LIndex: Integer;
begin
  for LIndex := 1 to Q3_MAX_OTHER_SERVERS do
    Assert.IsTrue(FLan.AddLocalReply(Address(1, Word(LIndex))));
  Assert.IsFalse(FLan.AddLocalReply(Address(1, 60000)), 'the list is full');
  Assert.AreEqual(Q3_MAX_OTHER_SERVERS, FLan.GetServerCount(Q3_AS_LOCAL));
end;

procedure TTestQ3LanServers.DovrebbeSvuotareLaListaLocaleLasciandoLaVisibilita;
begin
  FLan.AddLocalReply(Address(1));
  FLan.MarkServerVisible(Q3_AS_LOCAL, 0, True);
  FLan.ClearLocalServers;
  Assert.AreEqual(0, FLan.GetServerCount(Q3_AS_LOCAL));
  Assert.AreEqual(0, FLan.GetServer(Q3_AS_LOCAL, 0).Clients);
  Assert.IsTrue(FLan.ServerIsVisible(Q3_AS_LOCAL, 0), 'the visibility of the slot stays');
  // and the slot is free for another server
  Assert.IsTrue(FLan.AddLocalReply(Address(1)));
end;

procedure TTestQ3LanServers.LaRispostaDiUnPingDovrebbeScrivereLeInformazioniNelServer;
var
  LServer: TQ3LanServer;
begin
  FLan.AddLocalReply(Address(7));
  FLan.StartPing(Address(7));
  FNow := 1040;
  Assert.IsTrue(FLan.PingAnswered(Address(7), '\hostname\Arena\mapname\oa_dm1\clients\3\sv_maxclients\8\' +
    'game\baseoa\gametype\1\nettype\2\minping\10\maxping\200\punkbuster\1'));
  LServer := FLan.GetServer(Q3_AS_LOCAL, 0);
  Assert.AreEqual(AnsiString('Arena'), LServer.HostName);
  Assert.AreEqual(AnsiString('oa_dm1'), LServer.MapName);
  Assert.AreEqual(3, LServer.Clients);
  Assert.AreEqual(8, LServer.MaxClients);
  Assert.AreEqual(AnsiString('baseoa'), LServer.Game);
  Assert.AreEqual(1, LServer.GameType);
  Assert.AreEqual(10, LServer.MinPing);
  Assert.AreEqual(200, LServer.MaxPing);
  Assert.AreEqual(1, LServer.PunkBuster);
  Assert.AreEqual(2, LServer.NetType, 'the type that the info of the answer says');
  Assert.AreEqual(41, LServer.Ping, 'the time since the ping started, plus one');
end;

procedure TTestQ3LanServers.LaRispostaSenzaInformazioniDovrebbeCambiareSoloIlPing;
var
  LServer: TQ3LanServer;
begin
  FLan.AddLocalReply(Address(7));
  LServer := FLan.GetServer(Q3_AS_LOCAL, 0);
  LServer.HostName := 'prima';
  FLan.SetServer(Q3_AS_LOCAL, 0, LServer);
  // starting a ping asks the list to write a ping of 0 and no information
  FLan.StartPing(Address(7));
  LServer := FLan.GetServer(Q3_AS_LOCAL, 0);
  Assert.AreEqual(AnsiString('prima'), LServer.HostName);
  Assert.AreEqual(0, LServer.Ping);
end;

procedure TTestQ3LanServers.UnaRispostaDiUnIndirizzoSconosciutoNonDovrebbeEssereUnPing;
begin
  FLan.AddLocalReply(Address(7));
  FLan.StartPing(Address(7));
  Assert.IsFalse(FLan.PingAnswered(Address(99), '\hostname\Altro'));
  Assert.AreEqual(AnsiString(''), FLan.GetServer(Q3_AS_LOCAL, 0).HostName);
end;

procedure TTestQ3LanServers.UnNomeLungoDovrebbeEssereTroncatoATrentuno;
var
  LLong: AnsiString;
begin
  LLong := AnsiString(StringOfChar('x', 50));
  FLan.AddLocalReply(Address(7));
  FLan.StartPing(Address(7));
  FLan.PingAnswered(Address(7), '\hostname\' + LLong);
  Assert.AreEqual<Integer>(Q3_MAX_NAME_LENGTH - 1, Length(FLan.GetServer(Q3_AS_LOCAL, 0).HostName));
end;

procedure TTestQ3LanServers.SenzaCodaDiPingNienteDovrebbeRispondere;
var
  LNoPings: TQ3LanServers;
  LKeeper: IQ3HostLan;
begin
  LNoPings := TQ3LanServers.Create;
  LKeeper := LNoPings;
  LNoPings.StartPing(Address(7));
  Assert.IsFalse(LNoPings.PingAnswered(Address(7), '\hostname\a'));
end;

procedure TTestQ3LanServers.UnoSlotCheNonEsisteDovrebbeSollevareUnaEccezione;
begin
  Assert.WillRaise(
    procedure
    begin
      FLan.GetServer(Q3_AS_LOCAL, Q3_MAX_OTHER_SERVERS);
    end, EQ3HostException);
  Assert.WillRaise(
    procedure
    begin
      FLan.GetServer(9, 0);
    end, EQ3HostException);
  Assert.WillRaise(
    procedure
    begin
      FLan.SetServer(Q3_AS_LOCAL, -1, Default(TQ3LanServer));
    end, EQ3HostException);
end;

procedure TTestQ3LanServers.UnNumeroDiServerFuoriDallaListaDovrebbeSollevareUnaEccezione;
begin
  Assert.WillRaise(
    procedure
    begin
      FLan.SetServerCount(Q3_AS_LOCAL, Q3_MAX_OTHER_SERVERS + 1);
    end, EQ3HostException);
  Assert.WillRaise(
    procedure
    begin
      FLan.SetServerCount(Q3_AS_LOCAL, -1);
    end, EQ3HostException);
  Assert.WillRaise(
    procedure
    begin
      FLan.SetServerCount(7, 1);
    end, EQ3HostException);
  FLan.SetServerCount(Q3_AS_FAVORITES, 5);
  Assert.AreEqual(5, FLan.GetServerCount(Q3_AS_FAVORITES));
end;

procedure TTestQ3LanServers.LaRichiestaAlMasterDovrebbeDareMenoUnoFinoAllaRisposta;
begin
  FLan.BeginMasterRequest(0);
  Assert.AreEqual(-1, FLan.GetServerCount(Q3_AS_GLOBAL));
  Assert.AreEqual(Q3_AS_GLOBAL, FLan.PingUpdateSource);
  FLan.BeginMasterRequest(1);
  Assert.AreEqual(-1, FLan.GetServerCount(Q3_AS_MPLAYER));
  Assert.AreEqual(Q3_AS_MPLAYER, FLan.PingUpdateSource);
  Assert.AreEqual(1, FLan.MasterNum);
end;

procedure TTestQ3LanServers.IServerDelMasterDovrebbeEntrareNellaListaDelMaster;
var
  LTotal: Integer;
  LServer: TQ3LanServer;
begin
  FLan.BeginMasterRequest(1);
  LTotal := FLan.AddMasterServers([MasterAddress(1), MasterAddress(2)]);
  Assert.AreEqual(2, LTotal);
  Assert.AreEqual(2, FLan.GetServerCount(Q3_AS_MPLAYER));
  LServer := FLan.GetServer(Q3_AS_MPLAYER, 1);
  Assert.AreEqual(Byte(2), LServer.Address.Ip[3]);
  Assert.AreEqual(-1, LServer.Ping, 'the server has not answered yet');
  Assert.AreEqual(AnsiString(''), LServer.HostName);
  // the answer of a master that came before the request ended: the counts that said "no answer" are zero
  Assert.AreEqual(0, FLan.GetServerCount(Q3_AS_GLOBAL));
end;

procedure TTestQ3LanServers.IServerCheNonEntranoNellaListaGlobaleDovrebberoAndareAgliIndirizziAggiuntivi;
var
  LAddresses: TArray<TQ3ServerAddress>;
  LIndex: Integer;
begin
  FLan.BeginMasterRequest(0);
  SetLength(LAddresses, Q3_MAX_GLOBAL_SERVERS + 3);
  for LIndex := 0 to High(LAddresses) do
    LAddresses[LIndex] := MasterAddress(Byte(LIndex));
  // the total counts the additional addresses too
  Assert.AreEqual(Q3_MAX_GLOBAL_SERVERS + 3, FLan.AddMasterServers(LAddresses));
  Assert.AreEqual(Q3_MAX_GLOBAL_SERVERS, FLan.GetServerCount(Q3_AS_GLOBAL));
  Assert.AreEqual(3, FLan.GlobalAddressCount);
  Assert.AreEqual(Byte(Q3_MAX_GLOBAL_SERVERS mod 256), FLan.GlobalAddresses[0].Ip[3]);
end;

procedure TTestQ3LanServers.UnIndirizzoAggiuntivoCheNonEsisteDovrebbeSollevareUnaEccezione;
begin
  Assert.WillRaise(
    procedure
    begin
      FLan.GlobalAddresses[0];
    end, EQ3HostException);
end;

procedure TTestQ3LanServers.IlConfrontoDeiNomiDovrebbeIgnorareLeMaiuscoleEPrendereIlPiuCortoPrima;
  procedure Host(AIndex: Integer; const AName: AnsiString);
  var
    LServer: TQ3LanServer;
  begin
    LServer := Default(TQ3LanServer);
    LServer.HostName := AName;
    LServer.MapName := AName;
    FLan.SetServer(Q3_AS_FAVORITES, AIndex, LServer);
  end;

begin
  Host(0, 'abc');
  Host(1, 'ABD');
  Host(2, 'ABC');
  Host(3, 'ab');
  Assert.AreEqual(-1, FLan.CompareServers(Q3_AS_FAVORITES, Q3_SORT_HOST, 0, 0, 1), 'abc before ABD');
  Assert.AreEqual(1, FLan.CompareServers(Q3_AS_FAVORITES, Q3_SORT_HOST, 0, 1, 0));
  Assert.AreEqual(0, FLan.CompareServers(Q3_AS_FAVORITES, Q3_SORT_HOST, 0, 0, 2), 'the case does not count');
  Assert.AreEqual(-1, FLan.CompareServers(Q3_AS_FAVORITES, Q3_SORT_HOST, 0, 3, 0), 'the shorter name first');
  Assert.AreEqual(-1, FLan.CompareServers(Q3_AS_FAVORITES, Q3_SORT_MAP, 0, 0, 1));
end;

procedure TTestQ3LanServers.IlConfrontoDovrebbeSeguireLaChiaveELaDirezione;
var
  LServer: TQ3LanServer;
begin
  LServer := Default(TQ3LanServer);
  LServer.Clients := 2;
  LServer.GameType := 3;
  LServer.Ping := 50;
  FLan.SetServer(Q3_AS_LOCAL, 0, LServer);
  LServer.Clients := 5;
  LServer.GameType := 1;
  LServer.Ping := 50;
  FLan.SetServer(Q3_AS_LOCAL, 1, LServer);
  Assert.AreEqual(-1, FLan.CompareServers(Q3_AS_LOCAL, Q3_SORT_CLIENTS, 0, 0, 1));
  Assert.AreEqual(1, FLan.CompareServers(Q3_AS_LOCAL, Q3_SORT_GAME, 0, 0, 1));
  Assert.AreEqual(0, FLan.CompareServers(Q3_AS_LOCAL, Q3_SORT_PING, 0, 0, 1));
  // the direction turns the answer around, and an equal pair stays equal
  Assert.AreEqual(1, FLan.CompareServers(Q3_AS_LOCAL, Q3_SORT_CLIENTS, 1, 0, 1));
  Assert.AreEqual(-1, FLan.CompareServers(Q3_AS_LOCAL, Q3_SORT_GAME, 1, 0, 1));
  Assert.AreEqual(0, FLan.CompareServers(Q3_AS_LOCAL, Q3_SORT_PING, 1, 0, 1));
  // a key that is not one of the five compares equal
  Assert.AreEqual(0, FLan.CompareServers(Q3_AS_LOCAL, 9, 0, 0, 1));
end;

procedure TTestQ3LanServers.IlConfrontoDiSlotCheNonEsistonoDovrebbeDareZero;
begin
  Assert.AreEqual(0, FLan.CompareServers(Q3_AS_LOCAL, Q3_SORT_PING, 0, -1, 0));
  Assert.AreEqual(0, FLan.CompareServers(Q3_AS_LOCAL, Q3_SORT_PING, 0, 0, Q3_MAX_OTHER_SERVERS));
  Assert.AreEqual(0, FLan.CompareServers(7, Q3_SORT_PING, 0, 0, 1));
end;

procedure TTestQ3LanServers.DueIndirizziDovrebberoEssereUgualiSoloSeIlTipoELaRetePiaccionano;
var
  LFirst, LSecond: DelphiDoom.Q3Host.UiNetAddress.TQ3NetAddress;
begin
  LFirst := Default(DelphiDoom.Q3Host.UiNetAddress.TQ3NetAddress);
  LSecond := Default(DelphiDoom.Q3Host.UiNetAddress.TQ3NetAddress);
  // the loopback has no network: any two are the same
  LFirst.AddressType := NaLoopback;
  LSecond.AddressType := NaLoopback;
  LSecond.Port := 99;
  Assert.IsTrue(TQ3NetAddresses.Same(LFirst, LSecond));
  // another type is another address
  LSecond.AddressType := NaIp;
  Assert.IsFalse(TQ3NetAddresses.Same(LFirst, LSecond));
  // ipx: the ten bytes and the port
  LFirst.AddressType := NaIpx;
  LSecond.AddressType := NaIpx;
  LFirst.Port := 99;
  LFirst.Ipx[3] := 7;
  LSecond.Ipx[3] := 7;
  Assert.IsTrue(TQ3NetAddresses.Same(LFirst, LSecond));
  LSecond.Ipx[9] := 1;
  Assert.IsFalse(TQ3NetAddresses.Same(LFirst, LSecond));
  // the types that carry no address are never the same
  LFirst.AddressType := NaBad;
  LSecond.AddressType := NaBad;
  Assert.IsFalse(TQ3NetAddresses.Same(LFirst, LSecond));
end;

procedure TTestQ3LanServers.LaPortaDiUnIndirizzoDovrebbeEssereLettaComeAtoi;
var
  LAddress: DelphiDoom.Q3Host.UiNetAddress.TQ3NetAddress;
begin
  Assert.IsTrue(TQ3NetAddresses.Parse('1.2.3.4:-1', LAddress));
  Assert.AreEqual(65535, Integer(LAddress.Port), 'a negative port is the low 16 bits, as the cast of the C');
  Assert.IsTrue(TQ3NetAddresses.Parse('1.2.3.4: +8', LAddress));
  Assert.AreEqual(8, Integer(LAddress.Port));
  Assert.IsTrue(TQ3NetAddresses.Parse('1.2.3.4:27961', LAddress));
  Assert.AreEqual(27961, Integer(LAddress.Port));
  Assert.IsFalse(TQ3NetAddresses.Parse('1.2.3:4', LAddress));
end;

procedure TTestQ3LanServers.UnPingDovrebbeEssereCancellatoEDareLeInformazioniDellaRisposta;
var
  LInfo: AnsiString;
begin
  FLan.AddLocalReply(Address(7));
  FLan.StartPing(Address(7));
  Assert.AreEqual(1, FLan.GetPingQueueCount);
  Assert.IsTrue(FLan.PingAnswered(Address(7), '\hostname\Arena'));
  LInfo := FLan.GetPingInfo(0);
  Assert.IsTrue(Pos('\hostname\Arena', string(LInfo)) > 0, string(LInfo));
  Assert.IsTrue(Pos('\nettype\1', string(LInfo)) > 0, 'the ping adds the type of the network: udp');
  FLan.ClearPing(0);
  Assert.AreEqual(0, FLan.GetPingQueueCount);
  Assert.AreEqual(AnsiString(''), FLan.GetPingInfo(-1));
end;

procedure TTestQ3LanServers.UnPreferitoIpv6DovrebbeEssereAggiuntoScrittoERimosso;
begin
  Assert.AreEqual(1, FLan.AddServer(Q3_AS_FAVORITES, 'sei', '[fd00::7]:27961'));
  Assert.AreEqual(0, FLan.AddServer(Q3_AS_FAVORITES, 'sei', '[fd00:0:0::7]:27961'), 'the same address');
  Assert.AreEqual(1, FLan.AddServer(Q3_AS_FAVORITES, 'altra porta', '[fd00::7]:27962'));
  Assert.AreEqual('[fd00::7]:27961', string(FLan.GetServerAddressString(Q3_AS_FAVORITES, 0)));
  Assert.AreEqual(Ord(NaIp6), Ord(FLan.GetServer(Q3_AS_FAVORITES, 0).Address.AddressType));
  FLan.RemoveServer(Q3_AS_FAVORITES, '[fd00::7]:27961');
  Assert.AreEqual(1, FLan.GetServerCount(Q3_AS_FAVORITES));
  Assert.AreEqual('[fd00::7]:27962', string(FLan.GetServerAddressString(Q3_AS_FAVORITES, 0)));
end;

procedure TTestQ3LanServers.UnIndirizzoIpv6SbagliatoNonDovrebbeEssereUguale;
var
  LAddress: DelphiDoom.Q3Host.UiNetAddress.TQ3NetAddress;
begin
  Assert.IsFalse(TQ3NetAddresses.Parse('[fd00::zz]:1', LAddress));
  Assert.AreEqual(Ord(NaBad), Ord(LAddress.AddressType));
end;

procedure TTestQ3LanServers.IServerIpv6DovrebberoAvereIlPingChiesto;
var
  LAsked: TArray<DelphiDoom.Q3Host.UiNetAddress.TQ3NetAddress>;
begin
  FLan.UseGetInfo(
    procedure(AAddress: DelphiDoom.Q3Host.UiNetAddress.TQ3NetAddress)
    begin
      LAsked := LAsked + [AAddress];
    end);
  FLan.AddServer(Q3_AS_FAVORITES, 'sei', '[fd00::7]:27961');
  FLan.ResetPings(Q3_AS_FAVORITES);
  Assert.IsTrue(FLan.UpdateVisiblePings(Q3_AS_FAVORITES));
  Assert.AreEqual<Integer>(1, Length(LAsked));
  Assert.AreEqual(Ord(NaIp6), Ord(LAsked[0].AddressType));
  Assert.AreEqual(Byte(7), LAsked[0].Ip6[15]);
end;

procedure TTestQ3LanServers.GliIpv6DelMasterNonDovrebberoSuperareLaLista;
var
  LServers: TArray<DelphiDoom.Q3Host.UiNetAddress.TQ3NetAddress>;
  LIndex: Integer;
begin
  SetLength(LServers, Q3_MAX_OTHER_SERVERS + 3);
  for LIndex := 0 to High(LServers) do
  begin
    LServers[LIndex] := Default(DelphiDoom.Q3Host.UiNetAddress.TQ3NetAddress);
    LServers[LIndex].AddressType := NaIp6;
    LServers[LIndex].Port := LIndex + 1;
  end;
  // the list of MPlayer is the short one
  FLan.BeginMasterRequest(1);
  Assert.AreEqual(Q3_MAX_OTHER_SERVERS, FLan.AddMasterIpv6Servers(LServers));
  Assert.AreEqual(Q3_MAX_OTHER_SERVERS, FLan.GetServerCount(Q3_AS_MPLAYER));
end;

end.
