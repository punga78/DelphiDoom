{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the heartbeat of the      }
{  server to the masters, connected to TQ3Server: qagame of OpenArena 0.8.8    }
{  on the server in memory, a master that is a fake in memory (no socket, no   }
{  name server). The sequences are the ones of sv_main.c, sv_init.c and        }
{  sv_client.c (the heartbeat itself is checked against the C in               }
{  TTestQ3MasterHeartbeat). Ignored if the OpenArena folder is not there       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.ServerHeartbeat;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Q3Host.MasterHeartbeat.Intf,
  DelphiDoom.Tests.Q3Host.LoopRig, DelphiDoom.Tests.Q3Host.MasterResolverFake;

type
  [TestFixture]
  [Category('Q3Host')]
  [Category('Q3HostLoop')]
  [Category('OpenArena')]
  TTestQ3ServerHeartbeat = class
  strict private
    FFiles: IGameFileSystem;
    FResolverLog: TStringList;
    FResolver: TQ3FakeMasterResolver;
    FResolverIntf: IQ3MasterResolver;
    FSession: TQ3LoopSession;
    procedure StartSession(ADedicated: Integer; AWithResolver: Boolean);
    function HeartbeatCount: Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnServerDedicato2DovrebbeInviareHeartbeatAllaPartenzaAiCambiDiClientEAllaChiusura;
    [Test]
    procedure IlTestoDelHeartbeatDovrebbeEssereQuelloDelC;
    [Test]
    procedure IlSecondoClientNonDovrebbeRichiedereUnHeartbeat;
    [Test]
    procedure UnServerDedicato1NonDovrebbeInviareNulla;
    [Test]
    procedure SenzaResolverNonDovrebbeInviareNulla;
    [Test]
    procedure LeVariabiliDelMasterDovrebberoAvereIDefaultDelC;
    [Test]
    procedure IlNomeDelMasterNonRisoltoDovrebbeEssereCancellato;
    [Test]
    procedure LoShutdownSenzaServerInEsecuzioneNonDovrebbeInviareNulla;
  end;

implementation

uses
  DelphiDoom.Q3Host.NetTransportAdapter;

const
  HEARTBEAT_TEXT = 'heartbeat QuakeArena-1'#10;
  SECOND_USERINFO =
    '\name\Second\model\sarge\skill\3\rate\25000\cl_voip\0\cl_guid\FEDCBA9876543210FEDCBA9876543210\protocol\68' +
    '\qport\4321\challenge\2';

procedure TTestQ3ServerHeartbeat.Setup;
begin
  FResolverLog := TStringList.Create;
  FResolver := TQ3FakeMasterResolver.Create(FResolverLog);
  FResolverIntf := FResolver;
  FResolver.Define('master.quake3arena.com', '10.0.0.9:27950');
  FFiles := StartFileSystem(OpenArenaFolder, 'baseoa');
end;

procedure TTestQ3ServerHeartbeat.TearDown;
begin
  FreeAndNil(FSession);
  FResolverIntf := nil;
  FResolver := nil;
  FResolverLog.Free;
  if Assigned(FFiles) then
    FFiles.Shutdown;
  FFiles := nil;
end;

procedure TTestQ3ServerHeartbeat.StartSession(ADedicated: Integer; AWithResolver: Boolean);
begin
  if AWithResolver then
    FSession := TQ3LoopSession.Create(FFiles, False, ADedicated, FResolverIntf)
  else
    FSession := TQ3LoopSession.Create(FFiles, False, ADedicated, nil);
end;

function TTestQ3ServerHeartbeat.HeartbeatCount: Integer;
var
  LText: string;
begin
  Result := 0;
  for LText in FSession.OutOfBandTexts do
    if Pos('heartbeat', LText) = 1 then
      Inc(Result);
end;

procedure TTestQ3ServerHeartbeat.UnServerDedicato2DovrebbeInviareHeartbeatAllaPartenzaAiCambiDiClientEAllaChiusura;
var
  LIndex: Integer;
begin
  StartSession(2, True);
  FSession.Connect('oa_dm1');
  // SV_SpawnServer and the first client ask for a heartbeat, the frame sends it: none before a frame
  Assert.AreEqual(0, HeartbeatCount, 'prima del fotogramma');
  FSession.Frame;
  Assert.AreEqual(1, HeartbeatCount, 'primo fotogramma');
  // the next one is 300 seconds away
  for LIndex := 1 to 5 do
    FSession.Frame;
  Assert.AreEqual(1, HeartbeatCount, 'fotogrammi seguenti');
  // the last client leaves: SV_DropClient asks again
  FSession.Server.DropClient(FSession.Slot, 'prova');
  Assert.AreEqual(1, HeartbeatCount, 'la richiesta non invia da sola');
  FSession.Server.Frame(50);
  Assert.AreEqual(2, HeartbeatCount, 'client uscito');
  // SV_Shutdown: two heartbeats, whatever the time
  FSession.Server.Shutdown;
  Assert.AreEqual(4, HeartbeatCount, 'chiusura');
  // the name of the master was resolved once, when its variable was new
  Assert.AreEqual(1, FResolverLog.Count, FResolverLog.Text);
  Assert.AreEqual('resolve master.quake3arena.com', FResolverLog[0]);
end;

procedure TTestQ3ServerHeartbeat.IlTestoDelHeartbeatDovrebbeEssereQuelloDelC;
var
  LText: string;
begin
  StartSession(2, True);
  FSession.Connect('oa_dm1');
  FSession.Frame;
  for LText in FSession.OutOfBandTexts do
    if Pos('heartbeat', LText) = 1 then
      Assert.AreEqual(string(HEARTBEAT_TEXT), LText);
  Assert.AreEqual(1, HeartbeatCount);
end;

procedure TTestQ3ServerHeartbeat.IlSecondoClientNonDovrebbeRichiedereUnHeartbeat;
var
  LSlot: Integer;
begin
  StartSession(2, True);
  FSession.Connect('oa_dm1');
  FSession.Frame;
  Assert.AreEqual(1, HeartbeatCount);
  // two clients on a server of eight: neither the first nor the last one, no heartbeat (sv_client.c 531)
  LSlot := FSession.Server.DirectConnect(TQ3NodeAddresses.FromNode(2, True), SECOND_USERINFO);
  Assert.IsTrue(LSlot >= 0, 'il secondo client entra');
  FSession.Server.Frame(50);
  Assert.AreEqual(1, HeartbeatCount);
  // one of the two leaves: the server is not empty, no heartbeat (sv_client.c 459)
  FSession.Server.DropClient(LSlot, 'prova');
  FSession.Server.Frame(50);
  Assert.AreEqual(1, HeartbeatCount);
end;

procedure TTestQ3ServerHeartbeat.UnServerDedicato1NonDovrebbeInviareNulla;
begin
  // "dedicated 1" is for lan play
  StartSession(1, True);
  FSession.Connect('oa_dm1');
  FSession.Frame;
  FSession.Server.Shutdown;
  Assert.AreEqual(0, HeartbeatCount);
  Assert.AreEqual(0, FResolverLog.Count);
end;

procedure TTestQ3ServerHeartbeat.SenzaResolverNonDovrebbeInviareNulla;
begin
  StartSession(2, False);
  FSession.Connect('oa_dm1');
  FSession.Frame;
  FSession.Server.Shutdown;
  Assert.AreEqual(0, HeartbeatCount);
end;

procedure TTestQ3ServerHeartbeat.LeVariabiliDelMasterDovrebberoAvereIDefaultDelC;
begin
  StartSession(0, True);
  Assert.AreEqual('master.quake3arena.com', string(FSession.Server.CVarString('sv_master1')));
  Assert.AreEqual('', string(FSession.Server.CVarString('sv_master2')));
  Assert.AreEqual('', string(FSession.Server.CVarString('sv_master5')));
  Assert.AreEqual(0, FSession.Server.CVarInteger('dedicated'));
end;

procedure TTestQ3ServerHeartbeat.IlNomeDelMasterNonRisoltoDovrebbeEssereCancellato;
begin
  // the table of the fake does not know this name: "Couldn't resolve address", the variable is cleared
  StartSession(2, True);
  FSession.Console.CVars.Set2('sv_master2', 'nowhere.example', True);
  FSession.Connect('oa_dm1');
  FSession.Frame;
  Assert.AreEqual('', string(FSession.Server.CVarString('sv_master2')));
  // the first master still got its heartbeat
  Assert.AreEqual(1, HeartbeatCount);
end;

procedure TTestQ3ServerHeartbeat.LoShutdownSenzaServerInEsecuzioneNonDovrebbeInviareNulla;
begin
  StartSession(2, True);
  FSession.Server.MasterShutdown;
  Assert.AreEqual(0, HeartbeatCount);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ServerHeartbeat);

end.
