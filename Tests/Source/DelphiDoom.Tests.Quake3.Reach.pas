{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the server in this process     }
{  for 300 frames on oa_dm1 with two bots and a client without a screen, on    }
{  the files of OpenArena 0.8.8 (ignored if they are not there)                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.Reach;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils;

type
  [TestFixture]
  [Category('Quake3')]
  [Category('OpenArena')]
  TTestQ3Reach = class
  strict private
    FOutput: TStringBuilder;
    FHome: string;
    function OpenArenaFolder: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlServerDovrebbeFare300FrameSuOaDm1ConDueBotEUnClient;
    [Test]
    procedure ClientKickDovrebbeTogliereUnBotENonIlGiocatoreDelProcesso;
    [Test]
    procedure SenzaClientIBotDovrebberoGirareDaSoli;
    [Test]
    procedure ConCgameIlClientDovrebbeDisegnareGliSnapshot;
    /// <summary>
    ///   A real demo of OpenArena 0.8.8, played by the program without a screen with com_protocol of the demo until
    ///   the report of the timedemo: boomtest.dm_68 is in missionpack\mp-pak0.pk3 (its map, cratere3, is in no pk3),
    ///   the .dm_70 in baseoa\pak6-misc.pk3 (schism-b2 is no more in 0.8.8), demo088-test1.dm_71 in
    ///   baseoa\pak6-patch088.pk3
    /// </summary>
    [TestCase('dm_68 boomtest', 'boomtest,68,missionpack')]
    [TestCase('dm_70 flyby_oa_dm3', 'flyby_oa_dm3,70,')]
    [TestCase('dm_70 stress_schism', 'stress_schism,70,')]
    [TestCase('dm_71 demo088-test1', 'demo088-test1,71,')]
    procedure LaDemoVeraDiOpenArenaDovrebbeArrivareInFondoColSuoProtocollo(const AName: string; AProtocol: Integer;
      const AGameFolder: string);
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Clock.Intf, DelphiDoom.Clock.ManualClock, DelphiDoom.Quake3.Clock.Adapter,
  DelphiDoom.Quake3.Types, DelphiDoom.Quake3.CommandLine, DelphiDoom.Quake3.Factory,
  DelphiDoom.Quake3.DedicatedServer, DelphiDoom.Quake3.DummyClient, DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.Shared.Skip, DelphiDoom.Q3Render.Host.Adapter, DelphiDoom.Q3Host.ServerSnapshots;

{ TTestQ3Reach }

procedure TTestQ3Reach.Setup;
begin
  FOutput := TStringBuilder.Create;
  // qagame writes its files (games.log): never in the folder of the machine
  FHome := TPath.Combine(TPath.GetTempPath, 'ddq3reach_' + TGUID.NewGuid.ToString.Substring(1, 8));
end;

procedure TTestQ3Reach.TearDown;
begin
  FOutput.Free;
  if TDirectory.Exists(FHome) then
    TDirectory.Delete(FHome, True);
end;

function TTestQ3Reach.OpenArenaFolder: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_OPENARENA');
  if (Result = '') or not TDirectory.Exists(Result) then
    Result := TTestFiles.FindFolderUp('Reference\openarena\openarena-0.8.8');
  if (Result = '') or not TFile.Exists(TPath.Combine(Result, 'baseoa\pak0.pk3')) then
    TTestSkip.Ignore('OpenArena non c''e'' (DELPHIDOOM_OPENARENA o Reference\openarena)');
end;

procedure TTestQ3Reach.ClientKickDovrebbeTogliereUnBotENonIlGiocatoreDelProcesso;
var
  LServer: TQ3DedicatedServer;
  LOptions: TQ3ProgramOptions;
  LError: string;
  LClock: IClock;
  LSlot, LPlayerSlot, LBotSlot: Integer;

  procedure Kick(const AArgument: string);
  begin
    LServer.Parts.Console.Commands.ExecuteString(AnsiString('clientkick ' + AArgument));
  end;

begin
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_basepath', OpenArenaFolder, '-fs_homepath', FHome,
    '+set', 'g_gametype', '0', '+map', 'oa_dm1',
    '+addbot', 'Sarge', '3', '-frames', '60'], LOptions, LError), LError);
  LClock := TManualClock.Create;
  LServer := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(LClock),
    procedure(AText: string)
    begin
      FOutput.Append(AText);
    end);
  try
    LServer.Run;
    LPlayerSlot := -1;
    LBotSlot := -1;
    for LSlot := 0 to 7 do
      if LServer.Parts.Server.ClientPhase[LSlot] >= TQ3ServerClientPhase.Connected then
        if LServer.Parts.Server.ClientIsBot[LSlot] then
          LBotSlot := LSlot
        else
          LPlayerSlot := LSlot;
    Assert.IsTrue(LBotSlot >= 0, 'nessun bot');
    Assert.IsTrue(LPlayerSlot >= 0, 'nessun giocatore');
    Kick('abc');
    Assert.IsTrue(FOutput.ToString.Contains('Bad slot number: abc'), FOutput.ToString);
    Kick('99');
    Assert.IsTrue(FOutput.ToString.Contains('Bad client slot: 99'), FOutput.ToString);
    Kick('7');
    Assert.IsTrue(FOutput.ToString.Contains('Client 7 is not active'), FOutput.ToString);
    Kick(IntToStr(LPlayerSlot));
    Assert.IsTrue(FOutput.ToString.Contains('Cannot kick host player'), FOutput.ToString);
    Assert.IsTrue(LServer.Parts.Server.ClientPhase[LPlayerSlot] >= TQ3ServerClientPhase.Connected);
    Kick(IntToStr(LBotSlot));
    Assert.IsTrue(LServer.Parts.Server.ClientPhase[LBotSlot] = TQ3ServerClientPhase.Free, 'il bot resta');
  finally
    LServer.Free;
  end;
end;

procedure TTestQ3Reach.IlServerDovrebbeFare300FrameSuOaDm1ConDueBotEUnClient;
var
  LServer: TQ3DedicatedServer;
  LOptions: TQ3ProgramOptions;
  LError: string;
  LClock: IClock;
  LPlayers, LBots: Integer;
begin
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_basepath', OpenArenaFolder, '-fs_homepath', FHome,
    '+set', 'g_gametype', '0', '+map', 'oa_dm1',
    '+addbot', 'Sarge', '3', '+addbot', 'Major', '3', '-frames', '300'], LOptions, LError), LError);
  LClock := TManualClock.Create;
  LServer := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(LClock),
    procedure(AText: string)
    begin
      FOutput.Append(AText);
    end);
  try
    Assert.AreEqual(Q3_EXIT_OK, LServer.Run, FOutput.ToString);
    Assert.AreEqual(300, LServer.Parts.Loop.Frames);
    Assert.IsTrue(LServer.Parts.Server.IsRunning);
    Assert.AreEqual('oa_dm1', string(LServer.Parts.Server.MapName));
    LServer.Parts.Commands.CountClients(LPlayers, LBots);
    Assert.AreEqual(1, LPlayers, 'il client senza schermo');
    Assert.AreEqual(2, LBots, 'i due bot');
    Assert.AreEqual(Ord(TQ3DummyClientPhase.Playing), Ord(LServer.Parts.Dummy.Phase));
    Assert.IsTrue(LServer.Parts.Dummy.Snapshots > 200, 'snapshot arrivati: ' + IntToStr(LServer.Parts.Dummy.Snapshots));
    Assert.IsTrue(LServer.Parts.Dummy.Frames > 250, 'comandi mandati: ' + IntToStr(LServer.Parts.Dummy.Frames));
    Assert.IsTrue(FOutput.ToString.Contains('AAS initialized.'), 'la botlib ha caricato la mappa');
    Assert.IsTrue(FOutput.ToString.Contains('Major entered the game'), 'i bot entrano in partita');
    Assert.IsTrue(FOutput.ToString.Contains('Dummy entered the game'), 'il client entra in partita');
    Assert.IsFalse(FOutput.ToString.Contains('Com_Error'), FOutput.ToString);
    Assert.IsFalse(FOutput.ToString.Contains('Fatal'), FOutput.ToString);
    Assert.IsFalse(FOutput.ToString.Contains('Couldn''t open logfile'), FOutput.ToString);
    Assert.IsTrue(TFile.Exists(TPath.Combine(FHome, 'baseoa\games.log')), 'qagame scrive in fs_homepath');
  finally
    LServer.Free;
  end;
end;

procedure TTestQ3Reach.SenzaClientIBotDovrebberoGirareDaSoli;
var
  LServer: TQ3DedicatedServer;
  LOptions: TQ3ProgramOptions;
  LError: string;
  LClock: IClock;
  LPlayers, LBots: Integer;
begin
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_basepath', OpenArenaFolder, '-fs_homepath', FHome,
    '+map', 'oa_dm1', '+addbot', 'Sarge', '3',
    '-frames', '60', '-noclient'], LOptions, LError), LError);
  LClock := TManualClock.Create;
  LServer := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(LClock),
    procedure(AText: string)
    begin
      FOutput.Append(AText);
    end);
  try
    Assert.AreEqual(Q3_EXIT_OK, LServer.Run, FOutput.ToString);
    Assert.IsFalse(Assigned(LServer.Parts.Dummy), 'nessun client');
    LServer.Parts.Commands.CountClients(LPlayers, LBots);
    Assert.AreEqual(0, LPlayers);
    Assert.AreEqual(1, LBots);
  finally
    LServer.Free;
  end;
end;

procedure TTestQ3Reach.LaDemoVeraDiOpenArenaDovrebbeArrivareInFondoColSuoProtocollo(const AName: string;
  AProtocol: Integer; const AGameFolder: string);
var
  LServer: TQ3DedicatedServer;
  LOptions: TQ3ProgramOptions;
  LError: string;
  LClock: IClock;
  LDemoFile: string;
  LArguments: TArray<string>;
begin
  LArguments := ['-fs_basepath', OpenArenaFolder, '-fs_homepath', FHome];
  if AGameFolder <> '' then
    LArguments := LArguments + ['+set', 'fs_game', AGameFolder];
  // il timedemo legge uno snapshot per giro: 4000 giri bastano alla piu' lunga (3389 messaggi)
  LArguments := LArguments + ['+set', 'com_protocol', IntToStr(AProtocol), '+set', 'timedemo', '1', '+demo', AName,
    '-frames', '4000'];
  Assert.IsTrue(TQ3CommandLine.Parse(LArguments, LOptions, LError), LError);
  LDemoFile := Format('Demo file: demos/%s.dm_%d', [AName, AProtocol]);
  LClock := TManualClock.Create;
  LServer := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(LClock),
    procedure(AText: string)
    begin
      FOutput.Append(AText);
    end);
  try
    Assert.AreEqual(Q3_EXIT_OK, LServer.Run, FOutput.ToString);
    Assert.IsTrue(FOutput.ToString.Contains(LDemoFile), FOutput.ToString);
    // il rapporto del timedemo esce solo quando la demo arriva in fondo
    Assert.IsTrue(FOutput.ToString.Contains(' frames, '), FOutput.ToString);
    Assert.IsFalse(FOutput.ToString.Contains('Demo file was truncated.'), FOutput.ToString);
    Assert.IsFalse(FOutput.ToString.Contains('cl.snap.serverTime < cl.oldFrameServerTime'), FOutput.ToString);
    Assert.IsFalse(LServer.Parts.Demo.IsPlaying);
  finally
    LServer.Free;
  end;
end;

procedure TTestQ3Reach.ConCgameIlClientDovrebbeDisegnareGliSnapshot;
var
  LServer: TQ3DedicatedServer;
  LOptions: TQ3ProgramOptions;
  LError: string;
  LClock: IClock;
begin
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_basepath', OpenArenaFolder, '-fs_homepath', FHome,
    '+map', 'oa_dm1', '+addbot', 'Sarge', '3',
    '+addbot', 'Major', '3', '-frames', '300', '-cgame'], LOptions, LError), LError);
  LClock := TManualClock.Create;
  LServer := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(LClock),
    procedure(AText: string)
    begin
      FOutput.Append(AText);
    end);
  try
    Assert.AreEqual(Q3_EXIT_OK, LServer.Run, FOutput.ToString);
    Assert.AreEqual(1, LServer.Parts.ClientDriver.Starts, 'un gamestate, un cgame');
    Assert.IsTrue(LServer.Parts.ClientDriver.Draws > 200,
      'fotogrammi di cgame: ' + IntToStr(LServer.Parts.ClientDriver.Draws));
    Assert.IsTrue(LServer.Parts.CgameRenderer.CallCount('RenderScene') > 0, 'cgame disegna la scena');
    Assert.IsTrue(LServer.Parts.CgameRenderer.CallCount('DrawStretchPic') > 0, 'cgame disegna lo schermo');
    Assert.IsTrue(Assigned((LServer.Parts.CgameRendererIntf as TQ3HostRendererAdapter).World),
      'il renderer ha caricato il mondo');
    Assert.IsTrue(LServer.Parts.RenderSystem.Shaders.RegisteredCount > 0, 'shader caricati');
    Assert.IsTrue(LServer.Parts.RenderSystem.Images.LoadedCount > 0, 'immagini caricate');
    Assert.IsTrue(LServer.Parts.RenderSystem.Models.LoadedCount > 0, 'modelli caricati');
    Assert.IsTrue(FOutput.ToString.Contains('Quake3Server: renderer loaded'), FOutput.ToString);
    Assert.IsFalse(LServer.Parts.ClientGame.IsRunning, 'CG_SHUTDOWN alla fine');
    Assert.IsFalse(FOutput.ToString.Contains('Com_Error'), FOutput.ToString);
    Assert.IsFalse(FOutput.ToString.Contains('Fatal'), FOutput.ToString);
  finally
    LServer.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3Reach);

end.
