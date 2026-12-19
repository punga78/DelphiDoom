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
  Assert.AreEqual(Q3_MAX_NAME_LENGTH - 1, Length(FLan.GetServer(Q3_AS_LOCAL, 0).HostName));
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

end.
