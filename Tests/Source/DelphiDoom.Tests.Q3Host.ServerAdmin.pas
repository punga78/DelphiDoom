{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the server of the        }
{  operator commands (TQ3ServerAdmin) over a server and a client of a loop,   }
{  on the files of OpenArena (ignored without them)                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.ServerAdmin;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Q3Host.ServerAdmin.Intf,
  DelphiDoom.Tests.Q3Host.LoopRig;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3ServerAdmin = class
  strict private
    FFiles: IGameFileSystem;
    FSession: TQ3LoopSession;
    FAdmin: IQ3ServerAdmin;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeSollevareEccezioneSenzaServerOVariabili;
    [Test]
    procedure DovrebbeDescrivereIlServerInEsecuzione;
    [Test]
    procedure DovrebbeDescrivereIlClientConnesso;
    [Test]
    procedure DiUnoSlotLiberoDovrebbeDareSoloLaFase;
    [Test]
    procedure BroadcastDovrebbeArrivareAlClient;
    [Test]
    procedure KickDovrebbeDisconnettereIlClient;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Q3Host.Server.Intf, DelphiDoom.Q3Host.ServerSnapshots,
  DelphiDoom.Q3Host.ServerAdmin;

procedure TTestQ3ServerAdmin.Setup;
begin
  FFiles := StartFileSystem(OpenArenaFolder, 'baseoa');
  FSession := TQ3LoopSession.Create(FFiles, True);
  FSession.Connect('oa_dm1');
  FSession.Frame;
  FAdmin := TQ3ServerAdmin.Create(FSession.Server, FSession.Console.CVars);
end;

procedure TTestQ3ServerAdmin.TearDown;
begin
  FAdmin := nil;
  FreeAndNil(FSession);
  if Assigned(FFiles) then
    FFiles.Shutdown;
  FFiles := nil;
end;

procedure TTestQ3ServerAdmin.DovrebbeSollevareEccezioneSenzaServerOVariabili;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3ServerAdmin.Create(nil, FSession.Console.CVars).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TQ3ServerAdmin.Create(FSession.Server, nil).Free;
    end, EArgumentNilException);
end;

procedure TTestQ3ServerAdmin.DovrebbeDescrivereIlServerInEsecuzione;
begin
  Assert.IsTrue(FAdmin.IsRunning);
  Assert.AreEqual('oa_dm1', string(FAdmin.MapName));
  Assert.AreEqual(FSession.Server.CVarInteger('sv_maxclients'), FAdmin.MaxClients);
  Assert.AreEqual(FSession.Server.Time, FAdmin.Time);
  Assert.AreEqual(string(FSession.Console.CVars.InfoString(4)), string(FAdmin.InfoString(4)));
  Assert.AreEqual(Length(FSession.Server.SectorEntityCounts), Length(FAdmin.SectorEntityCounts));
end;

procedure TTestQ3ServerAdmin.DovrebbeDescrivereIlClientConnesso;
var
  LClient: TQ3AdminClient;
begin
  LClient := FAdmin.Client(FSession.Slot);
  Assert.AreEqual(Ord(TQ3ServerClientPhase.Active), Ord(LClient.Phase));
  Assert.AreEqual(1234, LClient.QPort);
  Assert.AreEqual(string(FSession.Server.ClientName(FSession.Slot)), string(LClient.Name));
  Assert.AreEqual(string(FSession.Server.ServerState.GetUserinfo(FSession.Slot)), string(LClient.Userinfo));
  Assert.IsFalse(LClient.IsBot);
end;

procedure TTestQ3ServerAdmin.DiUnoSlotLiberoDovrebbeDareSoloLaFase;
var
  LClient: TQ3AdminClient;
begin
  LClient := FAdmin.Client(FAdmin.MaxClients - 1);
  Assert.AreEqual(Ord(TQ3ServerClientPhase.Free), Ord(LClient.Phase));
  Assert.AreEqual('', string(LClient.Name));
  Assert.AreEqual(0, LClient.QPort);
end;

procedure TTestQ3ServerAdmin.BroadcastDovrebbeArrivareAlClient;
var
  LIndex: Integer;
begin
  FAdmin.Broadcast('print "prova"');
  for LIndex := 1 to 3 do
    FSession.Frame;
  Assert.IsTrue(FSession.ClientSawCommand('print'));
end;

procedure TTestQ3ServerAdmin.KickDovrebbeDisconnettereIlClient;
var
  LIndex: Integer;
begin
  FAdmin.Kick(FSession.Slot);
  for LIndex := 1 to 3 do
    FSession.Frame;
  Assert.IsTrue(FSession.ClientSawCommand('disconnect'));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ServerAdmin);

end.
