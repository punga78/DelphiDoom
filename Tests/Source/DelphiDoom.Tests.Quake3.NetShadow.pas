{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the stencil shadows of         }
{  cg_shadows 2 in a game between two programs across a network in memory: a   }
{  server with two bots on oa_dm1 and a client with a window, a context and a  }
{  sound output that are fakes, on the files of OpenArena 0.8.8 (ignored if     }
{  they are not there). The cgame of OpenArena puts cg_shadows back to 1 at     }
{  every frame (first test): the renderer is then told 2 directly, as the      }
{  cvar of a cgame that keeps it. cgame draws the players and the items; the   }
{  front end of the client adds a shadow surface for every opaque md3 surface   }
{  and the backend draws their volumes into the stencil and darkens every view. }
{  Some of the shadow batches are the cases of                                 }
{  Tests\Data\Q3Render\shadow.oa_dm1.live.cases.txt, that                      }
{  TTestQ3ShadowParity replays against the real tr_shadows.c                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.NetShadow;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Clock.Intf, DelphiDoom.Quake3.DedicatedServer,
  DelphiDoom.Tests.Quake3.UdpFake, DelphiDoom.Tests.Quake3.PcmOutputFake, DelphiDoom.GameHost.Audio.Intf,
  DelphiDoom.Q3Render.Backend.Gl.Api, DelphiDoom.Q3Render.Host.Adapter, DelphiDoom.Tests.Q3Render.GlApiFake;

type
  /// <summary>
  ///   A server (10.0.0.1) with two bots and a client with a window and cg_shadows 2 (10.0.0.2) as two programs
  ///   stepped in turns on one manual clock, with the shadow batches of the backend of the client seen on their way
  /// </summary>
  [TestFixture]
  [Category('Quake3')]
  [Category('OpenArena')]
  TTestQ3NetShadow = class
  strict private
    FNetwork: TQ3FakeUdpNetwork;
    FClock: IClock;
    FServer: TQ3DedicatedServer;
    FClient: TQ3DedicatedServer;
    FServerOutput: TStringBuilder;
    FClientOutput: TStringBuilder;
    FHome: string;
    FSoundOutput: TQ3FakePcmOutput;
    FSoundOutputIntf: IGameHostPcmOutput;
    FCases: TStringList;
    FGlApi: TQ3FakeGlApi;
    FGlApiIntf: IQ3GlApi;
    function OpenArenaFolder: string;
    procedure CreateBoth;
    procedure Step(AFrames: Integer);
    function Both: string;
    function EnterGame: TQ3HostRendererAdapter;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlCgameDiOpenArenaDovrebbeRiportareCgShadowsAUno;
    [Test]
    procedure IlClientDovrebbeDisegnareLeOmbreConLoStencilComeIlC;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Quake3.Clock.Adapter, DelphiDoom.Quake3.Types,
  DelphiDoom.Quake3.CommandLine, DelphiDoom.Quake3.Factory, DelphiDoom.Quake3.DummyClient,
  DelphiDoom.Quake3.Screen.Intf, DelphiDoom.GameHost.Events.Intf, DelphiDoom.Collision.Q3.Types,
  DelphiDoom.Decl.Q3Shader.Calc.Types, DelphiDoom.Q3Render.Backend.Shadows,
  DelphiDoom.Tests.Quake3.ScreenFake, DelphiDoom.Tests.Q3Render.GlContextFake, DelphiDoom.Tests.Q3Render.ShadowCases,
  DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Skip;

const
  // the frames of the game after the client entered, and one shadow batch out of so many is a case of the oracle
  MAXIMUM_FRAMES = 600;
  CASE_EVERY = 97;
  MAXIMUM_CASES = 24;
  // the frames after a set of cg_shadows from the console
  SHORT_FRAMES = 30;
  // glConfig.stencilBits of TQ3RenderSettings.Defaults
  STENCIL_BITS = 8;

procedure TTestQ3NetShadow.Setup;
begin
  FNetwork := TQ3FakeUdpNetwork.Create;
  FClock := TManualClock.Create;
  FServerOutput := TStringBuilder.Create;
  FClientOutput := TStringBuilder.Create;
  FSoundOutput := TQ3FakePcmOutput.Create;
  FSoundOutputIntf := FSoundOutput;
  FCases := TStringList.Create;
  // qagame and q3config.cfg: never in the folders of the machine
  FHome := TPath.Combine(TPath.GetTempPath, 'ddq3netshadow_' + TGUID.NewGuid.ToString.Substring(1, 8));
end;

procedure TTestQ3NetShadow.TearDown;
begin
  FreeAndNil(FClient);
  FreeAndNil(FServer);
  FGlApiIntf := nil;
  FSoundOutputIntf := nil;
  FCases.Free;
  FClientOutput.Free;
  FServerOutput.Free;
  FClock := nil;
  FNetwork.Free;
  if TDirectory.Exists(FHome) then
    TDirectory.Delete(FHome, True);
end;

function TTestQ3NetShadow.OpenArenaFolder: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_OPENARENA');
  if (Result = '') or not TDirectory.Exists(Result) then
    Result := TTestFiles.FindFolderUp('Reference\openarena\openarena-0.8.8');
  if (Result = '') or not TFile.Exists(TPath.Combine(Result, 'baseoa\pak0.pk3')) then
    TTestSkip.Ignore('OpenArena non c''e'' (DELPHIDOOM_OPENARENA o Reference\openarena)');
end;

procedure TTestQ3NetShadow.CreateBoth;
var
  LFolder, LError: string;
  LOptions: TQ3ProgramOptions;
  LScreen: IQ3Screen;
begin
  LFolder := OpenArenaFolder;
  // sv_pure 0: the recorded cases are the game of a server that is not pure (with "cp" the player spawns elsewhere)
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_homepath', TPath.Combine(FHome, '1'), '-fs_basepath', LFolder,
    '-noclient', '-listen', '+set', 'sv_pure', '0', '+set', 'g_gametype', '0', '+set', 'sv_maxclients', '8', '+map',
    'oa_dm1',
    '+addbot', 'Sarge', '3', '+addbot', 'Major', '3'], LOptions, LError), LError);
  FServer := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(FClock),
    procedure(AText: string)
    begin
      FServerOutput.Append(AText);
    end, nil, nil, nil, FNetwork.Machine(1));
  // cg_shadows is the cvar of cgame and the r_shadows of the renderer
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_homepath', TPath.Combine(FHome, '2'), '-fs_basepath', LFolder,
    '-cgame', '-glwindow', '+set', 'cg_shadows', '2', '+connect', '10.0.0.1'], LOptions, LError), LError);
  FGlApi := TQ3FakeGlApi.Create;
  FGlApiIntf := FGlApi;
  LScreen := TQ3FakeScreen.Create(TQ3FakeGlContext.Create(FGlApiIntf));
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

procedure TTestQ3NetShadow.Step(AFrames: Integer);
var
  LFrame: Integer;
begin
  for LFrame := 1 to AFrames do
  begin
    FServer.Parts.Loop.RunFrame;
    FClient.Parts.Loop.RunFrame;
  end;
end;

function TTestQ3NetShadow.Both: string;
begin
  Result := 'server: ' + FServerOutput.ToString + sLineBreak + 'client: ' + FClientOutput.ToString;
end;

function TTestQ3NetShadow.EnterGame: TQ3HostRendererAdapter;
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
  Result := FClient.Parts.CgameRendererIntf as TQ3HostRendererAdapter;
  Assert.IsTrue(Assigned(Result.Renderer), 'the client draws with the renderer of R1');
end;

procedure TTestQ3NetShadow.IlCgameDiOpenArenaDovrebbeRiportareCgShadowsAUno;
var
  LAdapter: TQ3HostRendererAdapter;
  LEntered, LOneFrame: TQ3StencilShadowStats;
  LSummary: string;
begin
  CreateBoth;
  // the command line sets it before cgame starts
  Assert.AreEqual<Integer>(2, FClient.Parts.ClientConsole.CVars.VariableIntegerValue('cg_shadows'));
  LAdapter := EnterGame;
  Assert.AreEqual<Integer>(1, FClient.Parts.ClientConsole.CVars.VariableIntegerValue('cg_shadows'), Both);
  LEntered := LAdapter.Renderer.Backend.Shadows.Stats;
  // set from the console in the game: back to 1 in the same frame of cgame, after its scene
  FClient.Parts.ClientConsole.Commands.ExecuteString('set cg_shadows 2');
  // the control: another cvar of cgame set the same way stays (the program has no rule for cg_shadows: it is the
  // module that puts it back)
  FClient.Parts.ClientConsole.Commands.ExecuteString('set cg_drawFPS 1');
  Step(1);
  Assert.AreEqual<Integer>(1, FClient.Parts.ClientConsole.CVars.VariableIntegerValue('cg_drawFPS'), Both);
  Assert.AreEqual<Integer>(1, FClient.Parts.ClientConsole.CVars.VariableIntegerValue('cg_shadows'), Both);
  LOneFrame := LAdapter.Renderer.Backend.Shadows.Stats;
  Step(SHORT_FRAMES);
  LSummary := Format('entered %d/%d, one frame %d/%d, end %d/%d', [LEntered.TessEnds, LEntered.Finishes,
    LOneFrame.TessEnds, LOneFrame.Finishes, LAdapter.Renderer.Backend.Shadows.Stats.TessEnds,
    LAdapter.Renderer.Backend.Shadows.Stats.Finishes]);
  Assert.AreEqual<Integer>(1, FClient.Parts.ClientConsole.CVars.VariableIntegerValue('cg_shadows'), Both);
  Assert.AreEqual<Integer>(1, LAdapter.Renderer.Front.Settings.Shadows, LSummary);
  // the front end read 2 during that scene and added the shadow surfaces; the backend, as the C at
  // RB_ExecuteRenderCommands, reads 1: the volumes go into a stencil that is never cleared nor used, no view is
  // darkened
  Assert.IsTrue(LOneFrame.TessEnds > LEntered.TessEnds, LSummary);
  Assert.AreEqual<Integer>(LOneFrame.TessEnds, LAdapter.Renderer.Backend.Shadows.Stats.TessEnds, LSummary);
  Assert.AreEqual<Integer>(0, LAdapter.Renderer.Backend.Shadows.Stats.Finishes, LSummary);
  Assert.AreEqual<Integer>(0, FGlApi.Count('Clear 0500'), LSummary);
end;

procedure TTestQ3NetShadow.IlClientDovrebbeDisegnareLeOmbreConLoStencilComeIlC;
var
  LFrame, LSeen, LIndex: Integer;
  LAdapter: TQ3HostRendererAdapter;
  LShadows: TQ3StencilShadows;
  LStats: TQ3StencilShadowStats;
  LDrawn, LStencilClears: Integer;
  LSummary, LCasesFile, LLine: string;
  LExpected: TStringList;
  LCases: TStringList;
begin
  CreateBoth;
  LAdapter := EnterGame;
  // the cgame of OpenArena puts cg_shadows back to 1: the renderer is told 2 (the cvar of a cgame that keeps it,
  // as the one of Quake III 1.32), cgame goes on with its blob marks
  LAdapter.Renderer.ShadowsOf :=
    function: Integer
    begin
      Result := 2;
    end;
  LShadows := LAdapter.Renderer.Backend.Shadows;
  LSeen := 0;
  LCases := FCases;
  LShadows.OnTessEnd :=
    procedure(const ATess: TQ3ShaderTess; const ALightDirection: TQ3Vec3; AIsMirror: Boolean)
    begin
      Inc(LSeen);
      if (LSeen mod CASE_EVERY = 1) and (LCases.Count < MAXIMUM_CASES) then
        LCases.Add(TQ3ShadowCases.TessCase('live-' + IntToStr(LSeen), STENCIL_BITS, AIsMirror, ATess,
          ALightDirection));
    end;
  try
    LFrame := 0;
    while LFrame < MAXIMUM_FRAMES do
    begin
      Step(1);
      Inc(LFrame);
    end;
  finally
    LShadows.OnTessEnd := nil;
  end;
  Assert.AreEqual<Integer>(Ord(TQ3DummyClientPhase.Playing), Ord(FClient.Parts.Dummy.Phase), Both);
  LStats := LShadows.Stats;
  LDrawn := LStats.TessEnds - LStats.SkippedVertexes - LStats.SkippedStencil;
  // GL_DEPTH_BUFFER_BIT or GL_STENCIL_BUFFER_BIT
  LStencilClears := FGlApi.Count('Clear 0500');
  LSummary := Format('frames %d, shadow batches %d (seen %d, drawn %d, too big %d), silhouette edges %d, ' +
    'rejected %d, overflow %d, darkened views %d, stencil clears %d, cases %d', [LFrame, LStats.TessEnds, LSeen,
    LDrawn, LStats.SkippedVertexes, LStats.SilhouetteEdges, LStats.RejectedEdges, LStats.OverflowEdges,
    LStats.Finishes, LStencilClears, FCases.Count]);
  TDUnitX.CurrentRunner.Log(TLogLevel.Information, LSummary);
  // the cases of Tests\Data\Q3Render\shadow.oa_dm1.live.cases.txt come from here
  if GetEnvironmentVariable('DELPHIDOOM_Q3_NETSHADOW_OUT') <> '' then
  begin
    TFile.WriteAllText(GetEnvironmentVariable('DELPHIDOOM_Q3_NETSHADOW_OUT'), FCases.Text, TEncoding.ASCII);
    TFile.WriteAllText(GetEnvironmentVariable('DELPHIDOOM_Q3_NETSHADOW_OUT') + '.summary', LSummary,
      TEncoding.ASCII);
  end;
  Assert.IsTrue(LSeen > 0, 'the bots and the items have shadows: ' + LSummary);
  Assert.IsTrue(LStats.SilhouetteEdges > 0, LSummary);
  // every volume is drawn twice into the stencil, with the colour buffer off and on again
  Assert.AreEqual(2 * LDrawn, FGlApi.Count('StencilOp'), LSummary);
  Assert.AreEqual(2 * LDrawn, FGlApi.Count('ColorMask'), LSummary);
  Assert.AreEqual(LDrawn + LStats.Finishes, FGlApi.Count('StencilFunc'), LSummary);
  // every 3D view clears the stencil and is darkened once
  Assert.IsTrue(LStats.Finishes > 0, LSummary);
  Assert.AreEqual(LStats.Finishes, LStencilClears, LSummary);
  // the game is the same at every run (manual clock): the batches are the cases that the oracle answered
  LCasesFile := TTestFiles.FindFileUp('Tests\Data\Q3Render\shadow.oa_dm1.live.cases.txt');
  Assert.IsTrue(LCasesFile <> '', 'shadow.oa_dm1.live.cases.txt must be there');
  LExpected := TStringList.Create;
  try
    for LLine in TFile.ReadAllLines(LCasesFile) do
      if LLine.StartsWith('tess ') then
        LExpected.Add(LLine);
    Assert.AreEqual(LExpected.Count, FCases.Count, LSummary);
    for LIndex := 0 to LExpected.Count - 1 do
      Assert.AreEqual(LExpected[LIndex], FCases[LIndex], Format('case %d', [LIndex]));
  finally
    LExpected.Free;
  end;
  Assert.IsFalse(FClientOutput.ToString.Contains('Com_Error'), Both);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3NetShadow);

end.
