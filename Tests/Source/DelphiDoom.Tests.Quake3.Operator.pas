{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - "rcon" between two programs    }
{  on a fake network and the operator commands on a real level of OpenArena    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.Operator;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Clock.Intf, DelphiDoom.Quake3.DedicatedServer,
  DelphiDoom.Tests.Quake3.UdpFake;

type
  [TestFixture]
  [Category('Quake3')]
  [Category('OpenArena')]
  TTestQ3Operator = class
  strict private
    FNetwork: TQ3FakeUdpNetwork;
    FClock: IClock;
    FServer: TQ3DedicatedServer;
    FClient: TQ3DedicatedServer;
    FServerOutput: TStringBuilder;
    FClientOutput: TStringBuilder;
    FHome: string;
    function OpenArenaFolder: string;
    function CreateProgram(const AArguments: array of string; const AOutput: TStringBuilder;
      AHost: Byte): TQ3DedicatedServer;
    procedure CreateServer;
    procedure CreateClient(const AArguments: array of string);
    procedure Step(AFrames: Integer);
    procedure Console(const AProgram: TQ3DedicatedServer; const ALine: string);
    function BotSlot: Integer;
    procedure AddBot(const AName: string);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure RconConLaPasswordDovrebbeEseguireIlComandoERispondere;
    [Test]
    procedure RconConLaPasswordSbagliataDovrebbeEssereRifiutato;
    [Test]
    procedure RconSenzaPasswordSulServerNonDovrebbeEseguireNulla;
    [Test]
    procedure RconDaUnClientCollegatoDovrebbeAndareAlSuoServer;
    [Test]
    procedure RconSenzaServerNeIndirizzoDovrebbeDirlo;
    [Test]
    procedure RconMapDiUnLivelloCheNonCENonDovrebbeFarFallireIlProgramma;
    [Test]
    procedure MapDovrebbeTenereIBotSenzaCheat;
    [Test]
    procedure DevmapDovrebbeTogliereIBotEAccendereICheat;
    [Test]
    procedure UnBotNuovoDovrebbeEntrareNelPostoDiUnoCacciato;
    [Test]
    procedure KickPerNomeDovrebbeCacciareIlBot;
    [Test]
    procedure StatusDovrebbeElencareIlBotColSuoNome;
    [Test]
    procedure SectorlistDovrebbeElencareI64SettoriConLeEntitaDelLivello;
    [Test]
    procedure SectorlistSenzaLivelloDovrebbeDareSettoriVuoti;
    [Test]
    procedure KillserverDovrebbeSpegnereIlGiocoELasciareRipartireConMap;
    [Test]
    procedure KillserverDaRconDovrebbeSpegnereIlServerDiUnAltroProgramma;
    [Test]
    procedure KillserverSenzaGiocoNonDovrebbeFareNulla;
    [Test]
    procedure MapDiUnLivelloCheNonCENonDovrebbeCambiareLeVariabili;
    [Test]
    procedure ClientkickConUnNumeroEnormeNonDovrebbeCacciareLoSlotZero;
    [Test]
    procedure RconConLaPortaZeroDovrebbeUsareQuellaDelServer;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Quake3.Clock.Adapter, DelphiDoom.Quake3.Types,
  DelphiDoom.Quake3.CommandLine, DelphiDoom.Quake3.Factory, DelphiDoom.Quake3.DummyClient,
  DelphiDoom.Q3Host.ServerSnapshots, DelphiDoom.Console.Q3.Intf, DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.Shared.Skip;

procedure TTestQ3Operator.Setup;
begin
  FNetwork := TQ3FakeUdpNetwork.Create;
  FClock := TManualClock.Create;
  FServerOutput := TStringBuilder.Create;
  FClientOutput := TStringBuilder.Create;
  // qagame writes its files (games.log): never in the folder of the machine
  FHome := TPath.Combine(TPath.GetTempPath, 'ddq3op_' + TGUID.NewGuid.ToString.Substring(1, 8));
end;

procedure TTestQ3Operator.TearDown;
begin
  FreeAndNil(FClient);
  FreeAndNil(FServer);
  FClientOutput.Free;
  FServerOutput.Free;
  FClock := nil;
  FNetwork.Free;
  if TDirectory.Exists(FHome) then
    TDirectory.Delete(FHome, True);
end;

function TTestQ3Operator.OpenArenaFolder: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_OPENARENA');
  if (Result = '') or not TDirectory.Exists(Result) then
    Result := TTestFiles.FindFolderUp('Reference\openarena\openarena-0.8.8');
  if (Result = '') or not TFile.Exists(TPath.Combine(Result, 'baseoa\pak0.pk3')) then
    TTestSkip.Ignore('OpenArena non c''e'' (DELPHIDOOM_OPENARENA o Reference\openarena)');
end;

function TTestQ3Operator.CreateProgram(const AArguments: array of string; const AOutput: TStringBuilder;
  AHost: Byte): TQ3DedicatedServer;
var
  LOptions: TQ3ProgramOptions;
  LError: string;
  LArguments: TArray<string>;
  LIndex: Integer;
begin
  // a homepath for each machine
  LArguments := ['-fs_basepath', OpenArenaFolder, '-fs_homepath', TPath.Combine(FHome, IntToStr(AHost))];
  for LIndex := 0 to High(AArguments) do
    LArguments := LArguments + [AArguments[LIndex]];
  Assert.IsTrue(TQ3CommandLine.Parse(LArguments, LOptions, LError), LError);
  Result := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(FClock),
    procedure(AText: string)
    begin
      AOutput.Append(AText);
    end, nil, nil, nil, FNetwork.Machine(AHost));
end;

procedure TTestQ3Operator.CreateServer;
begin
  FServer := CreateProgram(['-noclient', '-listen', '+set', 'g_gametype', '0', '+set', 'rconPassword', 'segreto',
    '+map', 'oa_dm1'], FServerOutput, 1);
  // past the half second in which the first "rcon" is ignored
  Step(20);
end;

procedure TTestQ3Operator.CreateClient(const AArguments: array of string);
begin
  FClient := CreateProgram(AArguments, FClientOutput, 2);
  Step(2);
end;

procedure TTestQ3Operator.Step(AFrames: Integer);
var
  LFrame: Integer;
begin
  for LFrame := 1 to AFrames do
  begin
    FServer.Parts.Loop.RunFrame;
    if Assigned(FClient) then
      FClient.Parts.Loop.RunFrame;
  end;
end;

procedure TTestQ3Operator.Console(const AProgram: TQ3DedicatedServer; const ALine: string);
begin
  AProgram.Parts.Console.Buffer.AddText(AnsiString(ALine + #10));
  Step(15);
end;

function TTestQ3Operator.BotSlot: Integer;
var
  LSlot: Integer;
begin
  for LSlot := 0 to 7 do
    if (FServer.Parts.Server.ClientPhase[LSlot] >= TQ3ServerClientPhase.Connected) and
      FServer.Parts.Server.ClientIsBot[LSlot] then
      Exit(LSlot);
  Result := -1;
end;

procedure TTestQ3Operator.AddBot(const AName: string);
begin
  Console(FServer, 'addbot ' + AName + ' 3');
  Step(30);
  Assert.IsTrue(BotSlot >= 0, FServerOutput.ToString);
end;

procedure TTestQ3Operator.RconConLaPasswordDovrebbeEseguireIlComandoERispondere;
begin
  CreateServer;
  CreateClient(['+set', 'rconPassword', 'segreto', '+set', 'rconAddress', '10.0.0.1']);
  Console(FClient, 'rcon status');
  Assert.Contains(FClientOutput.ToString, 'map: oa_dm1');
  Assert.Contains(FClientOutput.ToString, 'num score ping name            lastmsg address               qport rate');
  Assert.Contains(FServerOutput.ToString, 'Rcon from 10.0.0.2:');
  // the answer went to the client, not to the console of the server
  Assert.DoesNotContain(FServerOutput.ToString, 'num score ping');
  Console(FClient, 'rcon sv_hostname "nome nuovo"');
  Assert.AreEqual('nome nuovo', string(FServer.Parts.Server.CVarString('sv_hostname')));
end;

procedure TTestQ3Operator.RconConLaPasswordSbagliataDovrebbeEssereRifiutato;
begin
  CreateServer;
  CreateClient(['+set', 'rconPassword', 'altra', '+set', 'rconAddress', '10.0.0.1:27960']);
  Console(FClient, 'rcon quit');
  Assert.Contains(FClientOutput.ToString, 'Bad rconpassword.');
  Assert.Contains(FServerOutput.ToString, 'Bad rcon from 10.0.0.2:');
  Assert.IsFalse(FServer.Parts.Commands.QuitRequested);
end;

procedure TTestQ3Operator.RconSenzaPasswordSulServerNonDovrebbeEseguireNulla;
begin
  CreateServer;
  Console(FServer, 'set rconPassword ""');
  CreateClient(['+set', 'rconAddress', '10.0.0.1']);
  Console(FClient, 'rcon quit');
  Assert.Contains(FClientOutput.ToString, 'No rconpassword set on the server.');
  Assert.IsFalse(FServer.Parts.Commands.QuitRequested);
end;

procedure TTestQ3Operator.RconDaUnClientCollegatoDovrebbeAndareAlSuoServer;
var
  LFrame: Integer;
begin
  CreateServer;
  CreateClient(['+set', 'rconPassword', 'segreto', '+connect', '10.0.0.1']);
  LFrame := 0;
  while (LFrame < 300) and (FClient.Parts.Dummy.Phase <> TQ3DummyClientPhase.Playing) do
  begin
    Step(1);
    Inc(LFrame);
  end;
  Assert.AreEqual<Integer>(Ord(TQ3DummyClientPhase.Playing), Ord(FClient.Parts.Dummy.Phase),
    FServerOutput.ToString + FClientOutput.ToString);
  Console(FClient, 'rcon status');
  Assert.Contains(FClientOutput.ToString, 'map: oa_dm1');
  Assert.Contains(FClientOutput.ToString, 'UnnamedPlayer');
end;

procedure TTestQ3Operator.RconSenzaServerNeIndirizzoDovrebbeDirlo;
begin
  CreateServer;
  CreateClient([]);
  Console(FClient, 'rcon status');
  Assert.Contains(FClientOutput.ToString, 'or set the ''rconAddress'' cvar');
end;

procedure TTestQ3Operator.RconMapDiUnLivelloCheNonCENonDovrebbeFarFallireIlProgramma;
begin
  CreateServer;
  CreateClient(['+set', 'rconPassword', 'segreto', '+set', 'rconAddress', '10.0.0.1']);
  Console(FClient, 'rcon map niente');
  Assert.Contains(FClientOutput.ToString, 'maps/niente.bsp');
  Assert.IsFalse(FServer.Parts.Commands.MapFailed);
  Assert.IsTrue(FServer.Parts.Server.IsRunning);
end;

procedure TTestQ3Operator.MapDovrebbeTenereIBotSenzaCheat;
begin
  CreateServer;
  AddBot('Sarge');
  Console(FServer, 'map oa_dm1');
  Assert.IsTrue(BotSlot >= 0, FServerOutput.ToString);
  Assert.AreEqual('0', string(FServer.Parts.Server.CVarString('sv_cheats')));
end;

procedure TTestQ3Operator.DevmapDovrebbeTogliereIBotEAccendereICheat;
begin
  CreateServer;
  AddBot('Sarge');
  Console(FServer, 'devmap oa_dm1');
  Assert.AreEqual(-1, BotSlot, FServerOutput.ToString);
  Assert.AreEqual('1', string(FServer.Parts.Server.CVarString('sv_cheats')));
  Assert.Contains(string(FServer.Parts.Server.ServerState.GetConfigstring(1)), '\sv_cheats\1');
end;

procedure TTestQ3Operator.UnBotNuovoDovrebbeEntrareNelPostoDiUnoCacciato;
var
  LSlot: Integer;
begin
  CreateServer;
  AddBot('Sarge');
  LSlot := BotSlot;
  Console(FServer, 'clientkick ' + IntToStr(LSlot));
  Assert.AreEqual(-1, BotSlot);
  AddBot('Major');
  Assert.AreEqual(LSlot, BotSlot);
end;

procedure TTestQ3Operator.KickPerNomeDovrebbeCacciareIlBot;
begin
  CreateServer;
  AddBot('Sarge');
  Console(FServer, 'kick sarge');
  Assert.AreEqual(-1, BotSlot, FServerOutput.ToString);
  Assert.Contains(FServerOutput.ToString, 'Sarge was kicked');
end;

procedure TTestQ3Operator.StatusDovrebbeElencareIlBotColSuoNome;
begin
  CreateServer;
  AddBot('Sarge');
  FServerOutput.Clear;
  Console(FServer, 'status');
  Assert.Contains(FServerOutput.ToString, 'Sarge           ');
  Assert.Contains(FServerOutput.ToString, ' bot ');
end;

procedure TTestQ3Operator.SectorlistDovrebbeElencareI64SettoriConLeEntitaDelLivello;
var
  LCounts: TArray<Integer>;
  LSector, LTotal: Integer;
begin
  CreateServer;
  FServerOutput.Clear;
  Console(FServer, 'sectorlist');
  Assert.Contains(FServerOutput.ToString, 'sector 0: ');
  Assert.Contains(FServerOutput.ToString, 'sector 63: 0 entities');
  LCounts := FServer.Parts.Server.SectorEntityCounts;
  Assert.AreEqual<Integer>(64, Length(LCounts));
  LTotal := 0;
  for LSector := 0 to High(LCounts) do
    Inc(LTotal, LCounts[LSector]);
  // the items and the triggers of oa_dm1 are linked
  Assert.IsTrue(LTotal > 0);
end;

procedure TTestQ3Operator.SectorlistSenzaLivelloDovrebbeDareSettoriVuoti;
begin
  FServer := CreateProgram(['-noclient'], FServerOutput, 1);
  Console(FServer, 'sectorlist');
  Assert.Contains(FServerOutput.ToString, 'sector 0: 0 entities');
  Assert.Contains(FServerOutput.ToString, 'sector 63: 0 entities');
end;

procedure TTestQ3Operator.KillserverDovrebbeSpegnereIlGiocoELasciareRipartireConMap;
begin
  CreateServer;
  Console(FServer, 'killserver');
  Assert.IsFalse(FServer.Parts.Server.IsRunning, FServerOutput.ToString);
  Assert.IsFalse(FServer.Parts.Commands.QuitRequested);
  Console(FServer, 'map oa_dm1');
  Assert.IsTrue(FServer.Parts.Server.IsRunning, FServerOutput.ToString);
end;

procedure TTestQ3Operator.KillserverDaRconDovrebbeSpegnereIlServerDiUnAltroProgramma;
begin
  CreateServer;
  CreateClient(['+set', 'rconPassword', 'segreto', '+set', 'rconAddress', '10.0.0.1']);
  Console(FClient, 'rcon killserver');
  Assert.IsFalse(FServer.Parts.Server.IsRunning, FServerOutput.ToString);
  // SV_PacketEvent is called only while the server runs: no "rcon" starts it again, the console of the server does
  Step(20);
  Console(FClient, 'rcon map oa_dm1');
  Assert.IsFalse(FServer.Parts.Server.IsRunning, FServerOutput.ToString);
  Console(FServer, 'map oa_dm1');
  Step(20);
  Console(FClient, 'rcon status');
  Assert.Contains(FClientOutput.ToString, 'map: oa_dm1');
end;

procedure TTestQ3Operator.KillserverSenzaGiocoNonDovrebbeFareNulla;
var
  LServer: TObject;
begin
  FServer := CreateProgram(['-noclient'], FServerOutput, 1);
  LServer := FServer.Parts.Server;
  Console(FServer, 'killserver');
  Assert.IsTrue(LServer = FServer.Parts.Server);
end;

procedure TTestQ3Operator.MapDiUnLivelloCheNonCENonDovrebbeCambiareLeVariabili;
var
  LCVars: IQ3CVarSystem;
begin
  CreateServer;
  LCVars := FServer.Parts.Console.CVars;
  LCVars.SetValueText('g_doWarmup', '1');
  // latched: it waits for the next level, unless "spmap" writes its 8 over it
  Console(FServer, 'set sv_maxclients 5');
  Console(FServer, 'spmap niente');
  Assert.Contains(FServerOutput.ToString, 'Can''t find map maps/niente.bsp');
  Assert.AreEqual('0', string(LCVars.VariableString('g_gametype')));
  Assert.AreEqual('1', string(LCVars.VariableString('g_doWarmup')));
  Console(FServer, 'map oa_dm1');
  Assert.AreEqual('0', string(LCVars.VariableString('g_gametype')));
  Assert.AreEqual<Integer>(5, LCVars.VariableIntegerValue('sv_maxclients'));
end;

procedure TTestQ3Operator.ClientkickConUnNumeroEnormeNonDovrebbeCacciareLoSlotZero;
begin
  FServer := CreateProgram(['-noclient', '+set', 'g_gametype', '0', '+map', 'oa_dm1'], FServerOutput, 1);
  Step(5);
  AddBot('Sarge');
  Assert.AreEqual(0, BotSlot);
  Console(FServer, 'clientkick 99999999999');
  Assert.AreEqual(0, BotSlot, FServerOutput.ToString);
  Assert.Contains(FServerOutput.ToString, 'Bad client slot: -1');
end;

procedure TTestQ3Operator.RconConLaPortaZeroDovrebbeUsareQuellaDelServer;
begin
  CreateServer;
  CreateClient(['+set', 'rconPassword', 'segreto', '+set', 'rconAddress', '10.0.0.1:0']);
  Console(FClient, 'rcon status');
  Assert.Contains(FClientOutput.ToString, 'map: oa_dm1');
end;

end.
