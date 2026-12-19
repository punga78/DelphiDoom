{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the marks of cgame             }
{  (RE_MarkFragments) in a game between two programs across a network in      }
{  memory: a server with a bot and a client with a window, a context and a     }
{  sound output that are fakes, on the files of OpenArena 0.8.8 (ignored if    }
{  they are not there)                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.NetMarks;

{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Clock.Intf, DelphiDoom.Quake3.DedicatedServer,
  DelphiDoom.Tests.Quake3.UdpFake, DelphiDoom.Tests.Quake3.PcmOutputFake, DelphiDoom.GameHost.Audio.Intf;

type
  /// <summary>
  ///   A server (10.0.0.1) with two bots and a client with a window (10.0.0.2) as two programs stepped in turns on
  ///   one manual clock
  /// </summary>
  [TestFixture]
  [Category('Quake3')]
  [Category('OpenArena')]
  TTestQ3NetMarks = class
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
    function OpenArenaFolder: string;
    procedure CreateBoth;
    procedure Step(AFrames: Integer);
    function Both: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlClientDiUnServerAltroveDovrebbeAvereIFrammentiDeiSegni;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Quake3.Clock.Adapter, DelphiDoom.Quake3.Types,
  DelphiDoom.Quake3.CommandLine, DelphiDoom.Quake3.Factory, DelphiDoom.Quake3.DummyClient,
  DelphiDoom.Quake3.Screen.Intf, DelphiDoom.GameHost.Events.Intf, DelphiDoom.Q3Render.Host.Adapter,
  DelphiDoom.Tests.Quake3.ScreenFake, DelphiDoom.Tests.Q3Render.GlApiFake, DelphiDoom.Tests.Q3Render.GlContextFake,
  DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Skip;

procedure TTestQ3NetMarks.Setup;
begin
  FNetwork := TQ3FakeUdpNetwork.Create;
  FClock := TManualClock.Create;
  FServerOutput := TStringBuilder.Create;
  FClientOutput := TStringBuilder.Create;
  FSoundOutput := TQ3FakePcmOutput.Create;
  FSoundOutputIntf := FSoundOutput;
  // qagame and q3config.cfg: never in the folders of the machine
  FHome := TPath.Combine(TPath.GetTempPath, 'ddq3netmarks_' + TGUID.NewGuid.ToString.Substring(1, 8));
end;

procedure TTestQ3NetMarks.TearDown;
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

function TTestQ3NetMarks.OpenArenaFolder: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_OPENARENA');
  if (Result = '') or not TDirectory.Exists(Result) then
    Result := TTestFiles.FindFolderUp('Reference\openarena\openarena-0.8.8');
  if (Result = '') or not TFile.Exists(TPath.Combine(Result, 'baseoa\pak0.pk3')) then
    TTestSkip.Ignore('OpenArena non c''e'' (DELPHIDOOM_OPENARENA o Reference\openarena)');
end;

procedure TTestQ3NetMarks.CreateBoth;
var
  LFolder, LError: string;
  LOptions: TQ3ProgramOptions;
  LScreen: IQ3Screen;
begin
  LFolder := OpenArenaFolder;
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_homepath', TPath.Combine(FHome, '1'), '-fs_basepath', LFolder,
    '-noclient', '-listen', '+set', 'g_gametype', '0', '+set', 'sv_maxclients', '8', '+map', 'oa_dm1',
    '+addbot', 'Sarge', '3', '+addbot', 'Major', '3'], LOptions, LError), LError);
  FServer := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(FClock),
    procedure(AText: string)
    begin
      FServerOutput.Append(AText);
    end, nil, nil, nil, FNetwork.Machine(1));
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_homepath', TPath.Combine(FHome, '2'), '-fs_basepath', LFolder,
    '-cgame', '-glwindow', '+connect', '10.0.0.1'], LOptions, LError), LError);
  LScreen := TQ3FakeScreen.Create(TQ3FakeGlContext.Create(TQ3FakeGlApi.Create));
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

procedure TTestQ3NetMarks.Step(AFrames: Integer);
var
  LFrame: Integer;
begin
  for LFrame := 1 to AFrames do
  begin
    FServer.Parts.Loop.RunFrame;
    FClient.Parts.Loop.RunFrame;
  end;
end;

function TTestQ3NetMarks.Both: string;
begin
  Result := 'server: ' + FServerOutput.ToString + sLineBreak + 'client: ' + FClientOutput.ToString;
end;

procedure TTestQ3NetMarks.IlClientDiUnServerAltroveDovrebbeAvereIFrammentiDeiSegni;
var
  LFrame, LCalls, LPolys: Integer;
  LAdapter: TQ3HostRendererAdapter;
  LSummary: string;
begin
  CreateBoth;
  LFrame := 0;
  while (LFrame < 400) and ((FClient.Parts.Dummy.Phase <> TQ3DummyClientPhase.Playing) or
    (FClient.Parts.Dummy.Snapshots < 5)) do
  begin
    Step(1);
    Inc(LFrame);
  end;
  Assert.AreEqual<Integer>(Ord(TQ3DummyClientPhase.Playing), Ord(FClient.Parts.Dummy.Phase), Both);
  // the client goes at com_maxfps, the server at sv_fps: some seconds of game with the bots in it
  Step(600);
  Assert.AreEqual<Integer>(Ord(TQ3DummyClientPhase.Playing), Ord(FClient.Parts.Dummy.Phase), Both);
  LAdapter := FClient.Parts.CgameRendererIntf as TQ3HostRendererAdapter;
  LCalls := FClient.Parts.CgameRenderer.CallCount('MarkFragments');
  LPolys := FClient.Parts.CgameRenderer.CallCount('AddPolyToScene');
  LSummary := Format('MarkFragments %d, answered %d, fragments %d, AddPolyToScene %d',
    [LCalls, LAdapter.MarkCalls, LAdapter.MarkFragmentCount, LPolys]);
  TDUnitX.CurrentRunner.Log(TLogLevel.Information, LSummary);
  // the numbers of the documents (docs\QUAKE3_CENSIMENTO.md) come from here
  if GetEnvironmentVariable('DELPHIDOOM_Q3_NETMARKS_OUT') <> '' then
    TFile.WriteAllText(GetEnvironmentVariable('DELPHIDOOM_Q3_NETMARKS_OUT'), LSummary);
  Assert.IsTrue(LCalls > 0, 'cgame asks for marks: ' + LSummary);
  Assert.AreEqual(LCalls, LAdapter.MarkCalls, 'every call has the world and the renderer of R1 behind: ' + LSummary);
  Assert.IsTrue(LAdapter.MarkFragmentCount > 0, 'fragments on the world: ' + LSummary);
  Assert.IsTrue(LPolys > 0, 'the marks go to the scene as polygons: ' + LSummary);
  Assert.IsFalse(FClientOutput.ToString.Contains('Com_Error'), Both);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3NetMarks);

end.
