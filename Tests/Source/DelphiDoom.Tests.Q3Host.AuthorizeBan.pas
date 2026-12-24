{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - "banUser" and             }
{  "banClient". The expected texts and datagrams are those of SV_Ban_f and     }
{  SV_BanNum_f (sv_ccmds.c), worked out by hand                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.AuthorizeBan;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.Console.Q3.Factory, DelphiDoom.Net.Q3.Types,
  DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Host.BanAuthority.Intf, DelphiDoom.Q3Host.MasterHeartbeat.Intf,
  DelphiDoom.Q3Host.AuthorizeBan, DelphiDoom.Q3Host.OperatorCommands, DelphiDoom.Q3Host.ServerAdmin.Intf,
  DelphiDoom.Tests.Q3Host.AdminParity,
  DelphiDoom.Tests.Q3Host.MasterResolverFake;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3AuthorizeBan = class
  strict private
    FOutput: TStringList;
    FScript: TQ3AdminScript;
    FPrint: IQ3HostConsole;
    FConsole: TQ3Console;
    FResolver: TQ3FakeMasterResolver;
    FResolverKeeper: IQ3MasterResolver;
    FBans: IQ3BanAuthority;
    FCommands: TQ3OperatorCommands;
    function Sender: TQ3HeartbeatSend;
    function Address(AType: TQ3NetAddressType; ALast: Byte): TQ3NetAddress;
    function Output: string;
    procedure Run(const ALine: AnsiString; ANumber: Boolean);
    procedure Player(ASlot: Integer; const AName: AnsiString; AHost: Boolean);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlBandoDovrebbeMandareLIndirizzoAlServerDiAutorizzazione;
    [Test]
    procedure IlNomeNonRisoltoNonDovrebbeEssereRichiesto;
    [Test]
    procedure SenzaResolverNonDovrebbeMandareNulla;
    [Test]
    procedure UnPeerIpv6NonDovrebbeEssereMandato;
    [Test]
    procedure BanUserDovrebbeBandireIlGiocatoreConIlNome;
    [Test]
    procedure BanClientDovrebbeBandireIlNumero;
    [Test]
    procedure IlGiocatoreDelProcessoNonDovrebbeEssereBandito;
    [Test]
    procedure SenzaArgomentoDovrebbeDareLUso;
  end;

implementation

uses
  DelphiDoom.Q3Host.ServerSnapshots;

procedure TTestQ3AuthorizeBan.Setup;
begin
  FOutput := TStringList.Create;
  FScript := TQ3AdminScript.Create(FOutput);
  FPrint := FScript;
  FScript.Slots := 8;
  FConsole := TQ3Console.Create(nil);
  FResolver := TQ3FakeMasterResolver.Create(FOutput);
  FResolverKeeper := FResolver;
  FResolver.Define('authorize.quake3arena.com', '10.0.0.7');
  FBans := TQ3AuthorizeBan.Create(FResolverKeeper, Sender(), FPrint);
  FCommands := TQ3OperatorCommands.Create(FScript, FConsole.Arguments, FPrint, FBans);
end;

procedure TTestQ3AuthorizeBan.TearDown;
begin
  FreeAndNil(FCommands);
  FBans := nil;
  FResolverKeeper := nil;
  FreeAndNil(FConsole);
  FPrint := nil;
  FScript := nil;
  FreeAndNil(FOutput);
end;

function TTestQ3AuthorizeBan.Sender: TQ3HeartbeatSend;
begin
  Result :=
    procedure(const AAddress: TQ3NetAddress; const AText: AnsiString)
    begin
      FScript.Escaped(Format('oob %d.%d.%d.%d:%d ', [AAddress.Ip[0], AAddress.Ip[1], AAddress.Ip[2], AAddress.Ip[3],
        Swap(AAddress.Port)]), AText);
    end;
end;

function TTestQ3AuthorizeBan.Address(AType: TQ3NetAddressType; ALast: Byte): TQ3NetAddress;
begin
  Result := Default(TQ3NetAddress);
  Result.AddressType := Ord(AType);
  Result.Ip[0] := 192;
  Result.Ip[1] := 168;
  Result.Ip[3] := ALast;
end;

function TTestQ3AuthorizeBan.Output: string;
begin
  Result := string.Join('|', FOutput.ToStringArray);
end;

procedure TTestQ3AuthorizeBan.Run(const ALine: AnsiString; ANumber: Boolean);
begin
  FConsole.Arguments.Tokenize(ALine);
  if ANumber then
    FCommands.BanClient
  else
    FCommands.BanUser;
end;

procedure TTestQ3AuthorizeBan.Player(ASlot: Integer; const AName: AnsiString; AHost: Boolean);
begin
  FScript.Clients[ASlot] := Default(TQ3AdminClient);
  FScript.Clients[ASlot].Phase := TQ3ServerClientPhase.Active;
  FScript.Clients[ASlot].Name := AName;
  FScript.Clients[ASlot].IsHost := AHost;
  FScript.Clients[ASlot].Address := Address(natIp, 5);
end;

procedure TTestQ3AuthorizeBan.IlBandoDovrebbeMandareLIndirizzoAlServerDiAutorizzazione;
begin
  FBans.Ban(Address(natIp, 9), 'Major');
  FBans.Ban(Address(natIp, 10), 'Sarge');
  Assert.AreEqual('print: Resolving authorize.quake3arena.com\n|resolve authorize.quake3arena.com|' +
    'print: authorize.quake3arena.com resolved to 10.0.0.7:27952\n|oob 10.0.0.7:27952 banUser 192.168.0.9|' +
    'print: Major was banned from coming back\n|oob 10.0.0.7:27952 banUser 192.168.0.10|' +
    'print: Sarge was banned from coming back\n', Output);
end;

procedure TTestQ3AuthorizeBan.IlNomeNonRisoltoNonDovrebbeEssereRichiesto;
begin
  FResolver.Define('authorize.quake3arena.com', 'fail');
  FBans.Ban(Address(natIp, 9), 'Major');
  FOutput.Clear;
  // NA_BAD is kept, as in the C: the second ban says nothing
  FBans.Ban(Address(natIp, 9), 'Major');
  Assert.AreEqual('', Output);
end;

procedure TTestQ3AuthorizeBan.SenzaResolverNonDovrebbeMandareNulla;
var
  LBans: IQ3BanAuthority;
begin
  LBans := TQ3AuthorizeBan.Create(nil, nil, FPrint);
  LBans.Ban(Address(natIp, 9), 'Major');
  Assert.AreEqual('print: Resolving authorize.quake3arena.com\n|print: Couldn''t resolve address\n', Output);
end;

procedure TTestQ3AuthorizeBan.UnPeerIpv6NonDovrebbeEssereMandato;
begin
  FBans.Ban(Address(natIp6Peer, 1), 'Major');
  Assert.AreEqual('print: The authorize server cannot ban an IPv6 address\n', Output);
end;

procedure TTestQ3AuthorizeBan.BanUserDovrebbeBandireIlGiocatoreConIlNome;
begin
  Player(1, 'Major', False);
  Run('banUser major', False);
  Assert.Contains(Output, 'oob 10.0.0.7:27952 banUser 192.168.0.5');
  Assert.Contains(Output, 'Major was banned from coming back');
end;

procedure TTestQ3AuthorizeBan.BanClientDovrebbeBandireIlNumero;
begin
  Player(2, 'Sarge', False);
  Run('banClient 2', True);
  Assert.Contains(Output, 'oob 10.0.0.7:27952 banUser 192.168.0.5');
end;

procedure TTestQ3AuthorizeBan.IlGiocatoreDelProcessoNonDovrebbeEssereBandito;
begin
  Player(0, 'Visor', True);
  Run('banClient 0', True);
  Assert.AreEqual('command -1 print "Cannot kick host player\n"', Output);
end;

procedure TTestQ3AuthorizeBan.SenzaArgomentoDovrebbeDareLUso;
begin
  Run('banUser', False);
  Run('banClient', True);
  Assert.AreEqual('print: Usage: banUser <player name>\n|print: Usage: banClient <client number>\n', Output);
end;

end.
