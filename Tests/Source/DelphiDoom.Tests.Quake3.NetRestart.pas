{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - vid_restart and snd_restart    }
{  in place, during a game between two programs across a network in memory    }
{  (the client has a window, a context and a sound output that are fakes)      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.NetRestart;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Clock.Intf, DelphiDoom.Quake3.DedicatedServer,
  DelphiDoom.Tests.Quake3.UdpFake, DelphiDoom.Tests.Q3Render.GlApiFake, DelphiDoom.Tests.Quake3.PcmOutputFake,
  DelphiDoom.GameHost.Audio.Intf;

type
  /// <summary>
  ///   A pure server (10.0.0.1, sv_pure 1) and a client with a window (10.0.0.2) as two programs stepped in turns
  ///   on one manual clock; the data are OpenArena's
  /// </summary>
  [TestFixture]
  [Category('Quake3')]
  [Category('OpenArena')]
  TTestQ3NetRestart = class
  strict private
    FNetwork: TQ3FakeUdpNetwork;
    FClock: IClock;
    FServer: TQ3DedicatedServer;
    FClient: TQ3DedicatedServer;
    FServerOutput: TStringBuilder;
    FClientOutput: TStringBuilder;
    FHome: string;
    FApi: TQ3FakeGlApi;
    FTextureUploads: Integer;
    // the texels of the first level of every image sent to the context
    FLevelZeroTexels: Int64;
    FSoundOutput: TQ3FakePcmOutput;
    FSoundOutputIntf: IGameHostPcmOutput;
    function OpenArenaFolder: string;
    procedure MakeExtraPak;
    procedure CreateBoth;
    procedure Step(AFrames: Integer);
    procedure StepUntilPlaying;
    function Both: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure VidRestartDovrebbeRiavviareUiCgameERendererSenzaUscireDallaPartita;
    [Test]
    procedure SndRestartDovrebbeRiaprireIlSuonoEPoiFareVidRestart;
    [Test]
    procedure UnaMappaNuovaDelServerPuroDovrebbeRiavviareIlFileSystemConIPakAmmessi;
    [Test]
    procedure VidRestartDovrebbeRifareLeTextureColNuovoPicmip;
  end;

implementation

uses
  System.Classes, System.IOUtils, System.Zip, DelphiDoom.Clock.ManualClock, DelphiDoom.Quake3.Clock.Adapter, DelphiDoom.Quake3.Types,
  DelphiDoom.Quake3.CommandLine, DelphiDoom.Quake3.Factory, DelphiDoom.Quake3.DummyClient,
  DelphiDoom.Quake3.Restart.Intf, DelphiDoom.Quake3.Screen.Intf, DelphiDoom.GameHost.Events.Intf,
  DelphiDoom.Q3Host.ServerSnapshots, DelphiDoom.Tests.Quake3.ScreenFake, DelphiDoom.Tests.Q3Render.GlContextFake,
  DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Skip, DelphiDoom.Q3Render.Intf;

procedure TTestQ3NetRestart.Setup;
begin
  FNetwork := TQ3FakeUdpNetwork.Create;
  FClock := TManualClock.Create;
  FServerOutput := TStringBuilder.Create;
  FClientOutput := TStringBuilder.Create;
  FSoundOutput := TQ3FakePcmOutput.Create;
  FSoundOutputIntf := FSoundOutput;
  FApi := nil;
  FTextureUploads := 0;
  FLevelZeroTexels := 0;
  // qagame, q3config.cfg and the paks of the client: never in the folders of the machine
  FHome := TPath.Combine(TPath.GetTempPath, 'ddq3vid_' + TGUID.NewGuid.ToString.Substring(1, 8));
end;

procedure TTestQ3NetRestart.TearDown;
begin
  FreeAndNil(FClient);
  FreeAndNil(FServer);
  FSoundOutputIntf := nil;
  FClientOutput.Free;
  FServerOutput.Free;
  FClock := nil;
  FNetwork.Free;
  if TDirectory.Exists(FHome) then
    TDirectory.Delete(FHome, True);
end;

function TTestQ3NetRestart.OpenArenaFolder: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_OPENARENA');
  if (Result = '') or not TDirectory.Exists(Result) then
    Result := TTestFiles.FindFolderUp('Reference\openarena\openarena-0.8.8');
  if (Result = '') or not TFile.Exists(TPath.Combine(Result, 'baseoa\pak0.pk3')) then
    TTestSkip.Ignore('OpenArena non c''e'' (DELPHIDOOM_OPENARENA o Reference\openarena)');
end;

// a pak of the client that the server does not have (no code in it: the client stays a valid pure client)
procedure TTestQ3NetRestart.MakeExtraPak;
var
  LFolder: string;
  LZip: TZipFile;
begin
  LFolder := TPath.Combine(FHome, '2\baseoa');
  TDirectory.CreateDirectory(LFolder);
  LZip := TZipFile.Create;
  try
    LZip.Open(TPath.Combine(LFolder, 'zzz-extra.pk3'), zmWrite);
    LZip.Add(TEncoding.ASCII.GetBytes('only in the extra pak'), 'extra/hello.txt');
    LZip.Close;
  finally
    LZip.Free;
  end;
end;

procedure TTestQ3NetRestart.CreateBoth;
var
  LFolder, LError: string;
  LOptions: TQ3ProgramOptions;
  LScreen: IQ3Screen;
begin
  LFolder := OpenArenaFolder;
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_homepath', TPath.Combine(FHome, '1'), '-fs_basepath', LFolder,
    '-noclient', '-listen', '+set', 'sv_pure', '1', '+set', 'g_gametype', '0', '+map', 'oa_dm1'], LOptions, LError),
    LError);
  FServer := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(FClock),
    procedure(AText: string)
    begin
      FServerOutput.Append(AText);
    end, nil, nil, nil, FNetwork.Machine(1));
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_homepath', TPath.Combine(FHome, '2'), '-fs_basepath', LFolder,
    '-cgame', '-glwindow', '+connect', '10.0.0.1'], LOptions, LError), LError);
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
    end, nil, FSoundOutputIntf, FNetwork.Machine(2));
end;

procedure TTestQ3NetRestart.Step(AFrames: Integer);
var
  LFrame: Integer;
  LLine: string;
  LParts, LSize: TArray<string>;
begin
  for LFrame := 1 to AFrames do
  begin
    FServer.Parts.Loop.RunFrame;
    FClient.Parts.Loop.RunFrame;
    // the fake keeps the text of every GL call: only the images sent to the context are counted here
    Inc(FTextureUploads, FApi.Count('TexImage2D'));
    // "TexImage2D <level> <components> <width>x<height> <first pixel>"
    for LLine in FApi.Lines do
      if LLine.StartsWith('TexImage2D 0 ') then
      begin
        LParts := LLine.Split([' ']);
        LSize := LParts[3].Split(['x']);
        Inc(FLevelZeroTexels, Int64(StrToInt(LSize[0])) * StrToInt(LSize[1]));
      end;
    FApi.Lines.Clear;
  end;
end;

procedure TTestQ3NetRestart.StepUntilPlaying;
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
  Assert.IsTrue(FClient.Parts.Dummy.Snapshots >= 5, 'snapshot: ' + IntToStr(FClient.Parts.Dummy.Snapshots));
end;

function TTestQ3NetRestart.Both: string;
begin
  Result := 'server: ' + FServerOutput.ToString + sLineBreak + 'client: ' + FClientOutput.ToString;
end;

procedure TTestQ3NetRestart.VidRestartDovrebbeRiavviareUiCgameERendererSenzaUscireDallaPartita;
var
  LGamestates, LSnapshots, LFrames, LServerTime, LStarts, LDraws, LFileSystem: Integer;
  LRestarts: IQ3RestartRegistry;
begin
  MakeExtraPak;
  CreateBoth;
  StepUntilPlaying;
  Step(20);
  LRestarts := FClient.Parts.Restarts;
  Assert.IsTrue(FClient.Parts.PureClient.ConnectedToPureServer, Both);
  LGamestates := FClient.Parts.Dummy.State.GamestateCount;
  LSnapshots := FClient.Parts.Dummy.Snapshots;
  LFrames := FClient.Parts.Dummy.Frames;
  LServerTime := FClient.Parts.Dummy.State.ServerTime;
  LStarts := FClient.Parts.ClientDriver.Starts;
  LDraws := FClient.Parts.ClientDriver.Draws;
  LFileSystem := LRestarts.Startups(TQ3RestartStage.FileSystem);
  Assert.AreEqual<Integer>(0, LRestarts.Startups(TQ3RestartStage.ClientGame), 'before the command');
  Assert.IsTrue(FTextureUploads > 0, 'the world had its textures');
  FTextureUploads := 0;

  FClient.Parts.ClientConsole.Buffer.AddText('vid_restart'#10);
  Step(40);

  // cgame loaded its world again, and with it the textures and the lightmaps went to the context again
  Assert.IsTrue(FTextureUploads > 0, 'texture rimandate dopo vid_restart: ' + IntToStr(FTextureUploads));
  // ui, cgame and the renderer stopped and started once, on the same objects; the sound and the files did not
  Assert.AreEqual<Integer>(1, LRestarts.Shutdowns(TQ3RestartStage.Ui));
  Assert.AreEqual<Integer>(1, LRestarts.Startups(TQ3RestartStage.Ui));
  Assert.AreEqual<Integer>(1, LRestarts.Shutdowns(TQ3RestartStage.ClientGame));
  Assert.AreEqual<Integer>(1, LRestarts.Startups(TQ3RestartStage.ClientGame));
  Assert.AreEqual<Integer>(1, LRestarts.Shutdowns(TQ3RestartStage.Renderer));
  Assert.AreEqual<Integer>(1, LRestarts.Startups(TQ3RestartStage.Renderer));
  Assert.AreEqual<Integer>(0, LRestarts.Startups(TQ3RestartStage.Sound));
  Assert.AreEqual<Integer>(LFileSystem, LRestarts.Startups(TQ3RestartStage.FileSystem),
    'the feed did not change: FS_ConditionalRestart does nothing');
  // the game goes on: the same gamestate (vdr and cp went together: the server did not send it again), more
  // snapshots, the player is still in, the time went forward
  Assert.AreEqual<Integer>(LGamestates, FClient.Parts.Dummy.State.GamestateCount, Both);
  Assert.AreEqual<Integer>(Ord(TQ3DummyClientPhase.Playing), Ord(FClient.Parts.Dummy.Phase), Both);
  Assert.IsTrue(FClient.Parts.Dummy.Snapshots > LSnapshots, 'snapshot: ' + IntToStr(FClient.Parts.Dummy.Snapshots));
  Assert.IsTrue(FClient.Parts.Dummy.Frames > LFrames);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[0] = TQ3ServerClientPhase.Active, Both);
  Assert.IsTrue(FClient.Parts.Dummy.State.ServerTime > LServerTime);
  Assert.IsTrue(FClient.Parts.Dummy.State.ServerTime - LServerTime <= 40 * 50 + 500,
    'il tempo non salta: ' + IntToStr(FClient.Parts.Dummy.State.ServerTime - LServerTime));
  // cgame was started by the restart, not by a new gamestate, and draws again
  Assert.AreEqual<Integer>(LStarts, FClient.Parts.ClientDriver.Starts);
  Assert.IsTrue(FClient.Parts.ClientGame.IsRunning);
  Assert.IsTrue(FClient.Parts.ClientUi.IsRunning);
  Assert.IsTrue(FClient.Parts.ClientDriver.Draws > LDraws);
  // the pure server took the checksums again
  Assert.DoesNotContain(FServerOutput.ToString, 'Unpure');
  Assert.DoesNotContain(FServerOutput.ToString, 'Cannot validate');
  Assert.IsFalse(FClient.Parts.Files.FileIsInPak('extra/hello.txt'), 'the extra pak stays out');
end;

procedure TTestQ3NetRestart.SndRestartDovrebbeRiaprireIlSuonoEPoiFareVidRestart;
var
  LOpens, LGamestates: Integer;
  LRestarts: IQ3RestartRegistry;
begin
  CreateBoth;
  Assert.IsTrue(Assigned(FClient.Parts.Sound), FClientOutput.ToString);
  StepUntilPlaying;
  Step(10);
  LRestarts := FClient.Parts.Restarts;
  LOpens := FSoundOutput.Opens;
  LGamestates := FClient.Parts.Dummy.State.GamestateCount;
  FClient.Parts.ClientConsole.Buffer.AddText('snd_restart'#10);
  Step(20);
  Assert.AreEqual<Integer>(1, LRestarts.Shutdowns(TQ3RestartStage.Sound));
  Assert.AreEqual<Integer>(1, LRestarts.Startups(TQ3RestartStage.Sound));
  Assert.AreEqual<Integer>(LOpens + 1, FSoundOutput.Opens, 'the output was opened again');
  Assert.IsTrue(FSoundOutput.IsOpen);
  // and vid_restart after it
  Assert.AreEqual<Integer>(1, LRestarts.Startups(TQ3RestartStage.ClientGame));
  Assert.AreEqual<Integer>(LGamestates, FClient.Parts.Dummy.State.GamestateCount, Both);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[0] = TQ3ServerClientPhase.Active, Both);
end;

procedure TTestQ3NetRestart.UnaMappaNuovaDelServerPuroDovrebbeRiavviareIlFileSystemConIPakAmmessi;
var
  LFileSystem, LGamestates, LFrame: Integer;
  LServerPaks, LClientPaks: string;
  LRestarts: IQ3RestartRegistry;
begin
  MakeExtraPak;
  CreateBoth;
  StepUntilPlaying;
  Step(10);
  LRestarts := FClient.Parts.Restarts;
  // the first gamestate had a feed the paks of the client were not opened with
  Assert.IsTrue(LRestarts.Startups(TQ3RestartStage.FileSystem) >= 1, 'FS_Restart at the first gamestate');
  LFileSystem := LRestarts.Startups(TQ3RestartStage.FileSystem);
  LGamestates := FClient.Parts.Dummy.State.GamestateCount;
  // SV_SpawnServer: a new checksum feed (it comes from the time, which went on)
  FServer.Parts.Console.Buffer.AddText('map oa_dm1'#10);
  LFrame := 0;
  while (LFrame < 400) and ((FClient.Parts.Dummy.State.GamestateCount = LGamestates) or
    (FServer.Parts.Server.ClientPhase[0] <> TQ3ServerClientPhase.Active)) do
  begin
    Step(1);
    Inc(LFrame);
  end;
  Step(20);
  Assert.IsTrue(FClient.Parts.Dummy.State.GamestateCount > LGamestates, Both);
  Assert.AreEqual<Integer>(LFileSystem + 1, LRestarts.Startups(TQ3RestartStage.FileSystem), Both);
  Assert.AreEqual<Integer>(LFileSystem + 1, LRestarts.Shutdowns(TQ3RestartStage.FileSystem));
  // the search list was made again on the same object: the paks of the server first, the extra one out
  LServerPaks := string(FServer.Parts.Server.CVarString('sv_paks'));
  LClientPaks := string(FClient.Parts.Paks.LoadedChecksums);
  Assert.AreNotEqual('', LServerPaks);
  Assert.StartsWith(LServerPaks, LClientPaks);
  Assert.IsFalse(FClient.Parts.Files.FileIsInPak('extra/hello.txt'));
  Assert.IsTrue(FClient.Parts.Files.FileIsInPak('vm/cgame.qvm'));
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[0] = TQ3ServerClientPhase.Active, Both);
  Assert.DoesNotContain(FServerOutput.ToString, 'Unpure');
end;

procedure TTestQ3NetRestart.VidRestartDovrebbeRifareLeTextureColNuovoPicmip;
var
  LBefore, LGamestates: Integer;
  LTexels: Int64;
  LRestarts: IQ3RestartRegistry;
  LOld: IQ3RenderSystem;
  LRestart: IQ3RenderRestart;
begin
  CreateBoth;
  StepUntilPlaying;
  Step(10);
  LRestarts := FClient.Parts.Restarts;
  LGamestates := FClient.Parts.Dummy.State.GamestateCount;
  Assert.IsTrue(Supports(FClient.Parts.CgameRendererIntf, IQ3RenderRestart, LRestart));
  // the world of r_picmip 1, the default
  Assert.AreEqual<Integer>(1, FClient.Parts.ClientConsole.CVars.VariableIntegerValue('r_picmip'));
  LTexels := FLevelZeroTexels;
  Assert.IsTrue(LTexels > 0, 'texture del mondo');
  LOld := FClient.Parts.RenderSystem;
  // a latched cvar: nothing changes until vid_restart
  FClient.Parts.ClientConsole.Buffer.AddText('set r_picmip 0'#10'set r_gamma 1.5'#10);
  Step(5);
  Assert.AreEqual<Integer>(1, FClient.Parts.ClientConsole.CVars.VariableIntegerValue('r_picmip'));
  Assert.AreEqual<Integer>(0, LRestarts.Startups(TQ3RestartStage.Renderer));
  Assert.IsTrue(FClient.Parts.RenderSystem = LOld);
  FTextureUploads := 0;
  FLevelZeroTexels := 0;
  LBefore := LRestart.StartupCount;

  FClient.Parts.ClientConsole.Buffer.AddText('vid_restart'#10);
  Step(40);

  Assert.AreEqual<Integer>(LBefore + 1, LRestart.StartupCount, 'R_Init sullo stesso renderer');
  Assert.AreEqual<Integer>(1, LRestarts.Startups(TQ3RestartStage.Renderer));
  Assert.AreEqual<Integer>(0, FClient.Parts.ClientConsole.CVars.VariableIntegerValue('r_picmip'), 'il latch e'' applicato');
  Assert.IsTrue(FClient.Parts.RenderSystem <> LOld, 'tabelle nuove');
  Assert.IsTrue(FClient.Parts.RenderSystem.Shaders.RegisteredCount > 0, 'cgame e ui hanno registrato di nuovo');
  Assert.IsTrue(FClient.Parts.RenderSystem.Images.LoadedCount > 0);
  // without picmip every image with mipmaps goes up at four times the texels
  Assert.IsTrue(FLevelZeroTexels > 2 * LTexels,
    Format('texel del livello 0: %d prima, %d dopo', [LTexels, FLevelZeroTexels]));
  // the game goes on
  Assert.AreEqual<Integer>(LGamestates, FClient.Parts.Dummy.State.GamestateCount, Both);
  Assert.AreEqual<Integer>(Ord(TQ3DummyClientPhase.Playing), Ord(FClient.Parts.Dummy.Phase), Both);
  Assert.IsTrue(FServer.Parts.Server.ClientPhase[0] = TQ3ServerClientPhase.Active, Both);
  Assert.IsTrue(FClient.Parts.ClientGame.IsRunning);
end;

end.