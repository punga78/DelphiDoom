{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the change of fs_game in       }
{  place (the menu Mods), between two programs across a network in memory: a   }
{  server on a mod and a client with a window that moves to it and back        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.NetGameFolder;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Clock.Intf, DelphiDoom.Quake3.DedicatedServer,
  DelphiDoom.Tests.Quake3.UdpFake, DelphiDoom.Tests.Q3Render.GlApiFake;

type
  /// <summary>
  ///   A server on the mod "ddtestmod" (10.0.0.1) and a client with a window (10.0.0.2) that starts on the base
  ///   game, as two programs stepped in turns on one manual clock; the data are OpenArena's, the mod is a pak made
  ///   by the test in fs_homepath of each program
  /// </summary>
  [TestFixture]
  [Category('Quake3')]
  [Category('OpenArena')]
  TTestQ3NetGameFolder = class
  strict private
    FNetwork: TQ3FakeUdpNetwork;
    FClock: IClock;
    FServer: TQ3DedicatedServer;
    FClient: TQ3DedicatedServer;
    FServerOutput: TStringBuilder;
    FClientOutput: TStringBuilder;
    FHome: string;
    FApi: TQ3FakeGlApi;
    function OpenArenaFolder: string;
    procedure MakeMod(const AProgram: string);
    procedure CreateBoth(AServerOnMod: Boolean = True);
    procedure Step(AFrames: Integer);
    procedure StepUntilPlaying;
    function Both: string;
    function ClientReads(const APath: string): Boolean;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlClientDovrebbePassareAlModSulPostoGiocareETornareAllaBase;
    [Test]
    procedure UnModSenzaDefaultCfgNonDovrebbeEssereUnProblemaColGiocoDiBase;
    [Test]
    procedure IlQ3configDelModDovrebbeEssereLettoPrimaDiEssereRiscritto;
    [Test]
    procedure IlClientDovrebbeSeguireLaModDelServerAllaConnessione;
    [Test]
    procedure IlClientSuUnaModDovrebbeTornareAllaBaseColServerDiBase;
  end;

implementation

uses
  System.Classes, System.IOUtils, System.Zip, DelphiDoom.Clock.ManualClock, DelphiDoom.Quake3.Clock.Adapter,
  DelphiDoom.Quake3.Types, DelphiDoom.Quake3.CommandLine, DelphiDoom.Quake3.Factory, DelphiDoom.Quake3.DummyClient,
  DelphiDoom.Quake3.Restart.Intf, DelphiDoom.Quake3.Screen.Intf, DelphiDoom.GameHost.Events.Intf,
  DelphiDoom.Q3Host.ServerSnapshots, DelphiDoom.Tests.Quake3.ScreenFake, DelphiDoom.Tests.Q3Render.GlContextFake,
  DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Skip;

const
  MOD_NAME = 'ddtestmod';

procedure TTestQ3NetGameFolder.Setup;
begin
  FNetwork := TQ3FakeUdpNetwork.Create;
  FClock := TManualClock.Create;
  FServerOutput := TStringBuilder.Create;
  FClientOutput := TStringBuilder.Create;
  FApi := nil;
  // qagame, q3config.cfg and the mod: never in the folders of the machine
  FHome := TPath.Combine(TPath.GetTempPath, 'ddq3mod_' + TGUID.NewGuid.ToString.Substring(1, 8));
end;

procedure TTestQ3NetGameFolder.TearDown;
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

function TTestQ3NetGameFolder.OpenArenaFolder: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_OPENARENA');
  if (Result = '') or not TDirectory.Exists(Result) then
    Result := TTestFiles.FindFolderUp('Reference\openarena\openarena-0.8.8');
  if (Result = '') or not TFile.Exists(TPath.Combine(Result, 'baseoa\pak0.pk3')) then
    TTestSkip.Ignore('OpenArena non c''e'' (DELPHIDOOM_OPENARENA o Reference\openarena)');
end;

// the mod: a pak with a file of its own (no code: ui, cgame and qagame come from baseoa) and, for the client, a
// q3config.cfg of the mod that sets a variable
procedure TTestQ3NetGameFolder.MakeMod(const AProgram: string);
var
  LFolder: string;
  LZip: TZipFile;
begin
  LFolder := TPath.Combine(FHome, AProgram + '\' + MOD_NAME);
  TDirectory.CreateDirectory(LFolder);
  LZip := TZipFile.Create;
  try
    LZip.Open(TPath.Combine(LFolder, 'zz-ddtestmod.pk3'), zmWrite);
    LZip.Add(TEncoding.ASCII.GetBytes('only in the mod'), 'ddtestmod/hello.txt');
    LZip.Close;
  finally
    LZip.Free;
  end;
  TFile.WriteAllText(TPath.Combine(LFolder, 'q3config.cfg'), 'seta ddtestmod_marker 7'#10, TEncoding.ASCII);
end;

procedure TTestQ3NetGameFolder.CreateBoth(AServerOnMod: Boolean);
var
  LFolder, LError, LGame: string;
  LOptions: TQ3ProgramOptions;
  LScreen: IQ3Screen;
begin
  LFolder := OpenArenaFolder;
  LGame := '';
  if AServerOnMod then
    LGame := MOD_NAME;
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_homepath', TPath.Combine(FHome, '1'), '-fs_basepath', LFolder,
    '-fs_game', LGame, '-noclient', '-listen', '+set', 'g_gametype', '0', '+map', 'oa_dm1'], LOptions, LError),
    LError);
  FServer := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(FClock),
    procedure(AText: string)
    begin
      FServerOutput.Append(AText);
    end, nil, nil, nil, FNetwork.Machine(1));
  // the client starts on the base game, in the main menu
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_homepath', TPath.Combine(FHome, '2'), '-fs_basepath', LFolder,
    '-cgame', '-glwindow'], LOptions, LError), LError);
  FApi := TQ3FakeGlApi.Create;
  LScreen := TQ3FakeScreen.Create(TQ3FakeGlContext.Create(FApi));
  FClient := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(FClock),
    procedure(AText: string)
    begin
      FClientOutput.Append(AText);
    end,
    function(const AEvents: IGameHostEventSink): IQ3Screen
    begin
      Result := LScreen;
    end, nil, nil, FNetwork.Machine(2));
end;

procedure TTestQ3NetGameFolder.Step(AFrames: Integer);
var
  LFrame: Integer;
begin
  for LFrame := 1 to AFrames do
  begin
    FServer.Parts.Loop.RunFrame;
    FClient.Parts.Loop.RunFrame;
    // the fake keeps the text of every GL call
    FApi.Lines.Clear;
  end;
end;

procedure TTestQ3NetGameFolder.StepUntilPlaying;
var
  LFrame: Integer;
begin
  LFrame := 0;
  while (LFrame < 400) and ((FClient.Parts.Dummy.Phase <> TQ3DummyClientPhase.Playing) or
    (FClient.Parts.Dummy.Snapshots < 5)) do
  begin
    Step(1);
    Inc(LFrame);
  end;
  Assert.AreEqual<Integer>(Ord(TQ3DummyClientPhase.Playing), Ord(FClient.Parts.Dummy.Phase), Both);
end;

function TTestQ3NetGameFolder.Both: string;
begin
  Result := 'server: ' + FServerOutput.ToString + sLineBreak + 'client: ' + FClientOutput.ToString;
end;

function TTestQ3NetGameFolder.ClientReads(const APath: string): Boolean;
var
  LData: TBytes;
begin
  Result := FClient.Parts.Files.ReadFile(APath, LData);
end;

procedure TTestQ3NetGameFolder.IlClientDovrebbePassareAlModSulPostoGiocareETornareAllaBase;
var
  LRestarts: IQ3RestartRegistry;
  LFiles: TObject;
  LFileSystem: Integer;
begin
  MakeMod('1');
  MakeMod('2');
  CreateBoth;
  Step(10);
  Assert.IsTrue(FClient.Parts.ClientUi.IsRunning, 'the main menu: ' + Both);
  Assert.IsFalse(ClientReads('ddtestmod/hello.txt'), 'the base game does not see the mod');
  LRestarts := FClient.Parts.Restarts;
  LFiles := FClient.Parts.Files as TObject;
  LFileSystem := LRestarts.Startups(TQ3RestartStage.FileSystem);

  // ui_mods.c: trap_Cvar_Set( "fs_game", ... ) then "vid_restart;"
  FClient.Parts.ClientConsole.Buffer.AddText('set fs_game ' + MOD_NAME + #10'vid_restart'#10);
  Step(10);

  // the program did not start again: the same file system moved to the mod
  Assert.IsFalse(FClient.Parts.RestartRequested, Both);
  Assert.IsTrue(FClient.Parts.Files as TObject = LFiles);
  Assert.AreEqual<Integer>(LFileSystem + 1, LRestarts.Startups(TQ3RestartStage.FileSystem));
  Assert.IsTrue(ClientReads('ddtestmod/hello.txt'), 'the pak of the mod: ' + Both);
  Assert.IsTrue(ClientReads('vm/ui.qvm'), 'baseoa stays under the mod');
  // ui stopped and started again from the files of the mod
  Assert.AreEqual<Integer>(1, LRestarts.Shutdowns(TQ3RestartStage.Ui));
  Assert.AreEqual<Integer>(1, LRestarts.Startups(TQ3RestartStage.Ui));
  Assert.IsTrue(FClient.Parts.ClientUi.IsRunning);
  // exec q3config.cfg of FS_Restart: the one of the mod
  Assert.AreEqual<Integer>(7, FClient.Parts.ClientConsole.CVars.VariableIntegerValue('ddtestmod_marker'), Both);
  // the writer follows the game folder of the file system
  Assert.AreEqual<Integer>(5, FClient.Parts.Writer.WriteFile('probe.txt', TEncoding.ASCII.GetBytes('probe')));
  Assert.IsTrue(TFile.Exists(TPath.Combine(FHome, '2\' + MOD_NAME + '\probe.txt')));
  // the one console of the C: the server of the process sees the mod too
  Assert.AreEqual(MOD_NAME, string(FClient.Parts.Console.CVars.VariableString('fs_game')));

  // a game on the server of the mod
  FClient.Parts.ClientConsole.Buffer.AddText('connect 10.0.0.1'#10);
  StepUntilPlaying;
  Step(10);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[0] = TQ3ServerClientPhase.Active, Both);
  Assert.IsTrue(ClientReads('ddtestmod/hello.txt'), 'the mod stays after the gamestate');

  // out of the game and back to the base game, in place
  FClient.Parts.ClientConsole.Buffer.AddText('disconnect'#10);
  Step(10);
  LFileSystem := LRestarts.Startups(TQ3RestartStage.FileSystem);
  FClient.Parts.ClientConsole.Buffer.AddText('set fs_game ""'#10'vid_restart'#10);
  Step(10);
  Assert.IsFalse(FClient.Parts.RestartRequested, Both);
  Assert.AreEqual<Integer>(LFileSystem + 1, LRestarts.Startups(TQ3RestartStage.FileSystem));
  Assert.IsFalse(ClientReads('ddtestmod/hello.txt'), 'the mod is out of the list');
  Assert.IsTrue(ClientReads('vm/ui.qvm'));
  Assert.IsTrue(FClient.Parts.ClientUi.IsRunning);
  Assert.AreEqual('', string(FClient.Parts.ClientConsole.CVars.VariableString('fs_game')));
  Assert.DoesNotContain(FClientOutput.ToString, 'Invalid game folder');
end;

procedure TTestQ3NetGameFolder.UnModSenzaDefaultCfgNonDovrebbeEssereUnProblemaColGiocoDiBase;
begin
  // FS_Startup( BASEGAME ) puts baseoa in the list under any mod: its default.cfg is always found, so a folder
  // with no pak of its own is a valid fs_game (the program does not refuse it)
  MakeMod('1');
  CreateBoth;
  Step(10);
  FClient.Parts.ClientConsole.Buffer.AddText('set fs_game nosuchmod'#10'vid_restart'#10);
  Step(10);
  Assert.IsFalse(FClient.Parts.RestartRequested, Both);
  Assert.DoesNotContain(FClientOutput.ToString, 'Invalid game folder');
  Assert.AreEqual('nosuchmod', string(FClient.Parts.ClientConsole.CVars.VariableString('fs_game')));
  Assert.IsTrue(FClient.Parts.ClientUi.IsRunning);
end;

procedure TTestQ3NetGameFolder.IlQ3configDelModDovrebbeEssereLettoPrimaDiEssereRiscritto;
var
  LConfig, LText: string;
begin
  MakeMod('1');
  MakeMod('2');
  CreateBoth;
  Step(10);
  LConfig := TPath.Combine(FHome, '2\' + MOD_NAME + '\q3config.cfg');
  // an archived variable changes before the change (as a new archived one that ui registers when it starts again
  // from the mod): cvar_modifiedFlags has CVAR_ARCHIVE, so the next Com_WriteConfiguration writes. In the C
  // vid_restart runs inside Cbuf_Execute, and the "exec q3config.cfg" of FS_Restart runs in the same Cbuf_Execute,
  // before that write. A "seta" of a new variable would not do: Cvar_Set2 creates it with no flags
  FClient.Parts.ClientConsole.Buffer.AddText('set cl_maxpackets 31'#10'set fs_game ' + MOD_NAME + #10'vid_restart'#10);
  Step(10);
  Assert.IsFalse(FClient.Parts.RestartRequested, Both);
  Assert.AreEqual(MOD_NAME, string(FClient.Parts.ClientConsole.CVars.VariableString('fs_game')));
  // the setting of the mod is read, not lost under the values of the base game
  Assert.AreEqual<Integer>(7, FClient.Parts.ClientConsole.CVars.VariableIntegerValue('ddtestmod_marker'), Both);
  Assert.AreEqual<Integer>(31, FClient.Parts.ClientConsole.CVars.VariableIntegerValue('cl_maxpackets'), Both);
  // the file of the mod is written after it is read: it keeps its own setting and gets the change
  LText := TFile.ReadAllText(LConfig, TEncoding.ASCII);
  Assert.Contains(LText, 'seta ddtestmod_marker "7"', LText);
  Assert.Contains(LText, 'seta cl_maxpackets "31"', LText);
end;

procedure TTestQ3NetGameFolder.IlClientDovrebbeSeguireLaModDelServerAllaConnessione;
begin
  MakeMod('1');
  MakeMod('2');
  CreateBoth;
  Step(10);
  Assert.IsFalse(ClientReads('ddtestmod/hello.txt'), 'the client starts on the base game');
  FClient.Parts.ClientConsole.Buffer.AddText('connect 10.0.0.1'#10);
  StepUntilPlaying;
  Step(10);
  Assert.IsFalse(FClient.Parts.RestartRequested, Both);
  Assert.AreEqual(MOD_NAME, string(FClient.Parts.ClientConsole.CVars.VariableString('fs_game')), Both);
  Assert.IsTrue(ClientReads('ddtestmod/hello.txt'), 'the pak of the mod: ' + Both);
  Assert.IsTrue(FClient.Parts.ClientUi.IsRunning);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[0] = TQ3ServerClientPhase.Active, Both);
  // exec q3config.cfg of FS_Restart: the one of the mod
  Assert.AreEqual<Integer>(7, FClient.Parts.ClientConsole.CVars.VariableIntegerValue('ddtestmod_marker'), Both);
end;

procedure TTestQ3NetGameFolder.IlClientSuUnaModDovrebbeTornareAllaBaseColServerDiBase;
begin
  MakeMod('2');
  CreateBoth(False);
  Step(10);
  FClient.Parts.ClientConsole.Buffer.AddText('set fs_game ' + MOD_NAME + #10'vid_restart'#10);
  Step(10);
  Assert.IsTrue(ClientReads('ddtestmod/hello.txt'), Both);
  FClient.Parts.ClientConsole.Buffer.AddText('connect 10.0.0.1'#10);
  StepUntilPlaying;
  Step(10);
  Assert.AreEqual('', string(FClient.Parts.ClientConsole.CVars.VariableString('fs_game')), Both);
  Assert.IsFalse(ClientReads('ddtestmod/hello.txt'), Both);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[0] = TQ3ServerClientPhase.Active, Both);
end;

end.
