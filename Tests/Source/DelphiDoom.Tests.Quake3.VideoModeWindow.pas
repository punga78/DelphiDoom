{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - r_mode, r_fullscreen and       }
{  vid_restart of the whole program with "-glwindow", on a screen, a context   }
{  and GL calls that are fakes                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.VideoModeWindow;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Quake3.DedicatedServer, DelphiDoom.Quake3.Screen.Intf,
  DelphiDoom.Tests.Quake3.ModeScreenFake, DelphiDoom.Tests.Q3Render.GlApiFake,
  DelphiDoom.Tests.Q3Render.GlContextFake;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3VideoModeWindow = class
  strict private
    FFolder: string;
    FServer: TQ3DedicatedServer;
    FApi: TQ3FakeGlApi;
    FScreen: TQ3FakeModeScreen;
    FScreenKeeper: IQ3Screen;
    procedure CreateServer(const ABasePath: string);
    // vid_restart starts ui again, which needs vm/ui.qvm: the data of OpenArena
    function OpenArenaFolder: string;
    procedure Restart(const AName, AValue: AnsiString);
    function GlConfigInt(AOffset: Integer): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure AllAvvioDovrebbeApplicareIlModoDiPartenza;
    [Test]
    procedure VidRestartDovrebbeDareIlNuovoModoAlloSchermoEAGlconfig;
    [Test]
    procedure ASchermoInteroLaRampaDovrebbeTornareAllUscita;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.GameHost.Events.Intf, DelphiDoom.Clock.Intf, DelphiDoom.Clock.ManualClock,
  DelphiDoom.Quake3.Clock.Adapter, DelphiDoom.Quake3.Types, DelphiDoom.Quake3.CommandLine,
  DelphiDoom.Quake3.Factory, DelphiDoom.Tests.Shared.Files, DelphiDoom.Tests.Shared.Skip;

const
  // offsets in glconfig_t
  OFFSET_VID_WIDTH = 11304;
  OFFSET_VID_HEIGHT = 11308;
  OFFSET_FULLSCREEN = 11320;

procedure TTestQ3VideoModeWindow.Setup;
begin
  FFolder := TPath.Combine(TPath.GetTempPath, 'ddq3vm_' + TGUID.NewGuid.ToString.Substring(1, 8));
  TDirectory.CreateDirectory(TPath.Combine(FFolder, 'baseoa'));
  FApi := TQ3FakeGlApi.Create;
  FScreen := TQ3FakeModeScreen.Create(TQ3FakeGlContext.Create(FApi));
  FScreenKeeper := FScreen;
end;

procedure TTestQ3VideoModeWindow.CreateServer(const ABasePath: string);
var
  LOptions: TQ3ProgramOptions;
  LError: string;
  LClock: IClock;
begin
  Assert.IsTrue(TQ3CommandLine.Parse(['-fs_homepath', TPath.Combine(FFolder, 'home'), '-fs_basepath', ABasePath,
    '-cgame', '-glwindow', '-frames', '1'], LOptions, LError), LError);
  LClock := TManualClock.Create;
  FServer := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(LClock),
    procedure(AText: string)
    begin
    end,
    function(const AEvents: IGameHostEventSink): IQ3Screen
    begin
      Result := FScreenKeeper;
    end);
end;

procedure TTestQ3VideoModeWindow.TearDown;
begin
  FreeAndNil(FServer);
  FScreenKeeper := nil;
  if TDirectory.Exists(FFolder) then
    TDirectory.Delete(FFolder, True);
end;

function TTestQ3VideoModeWindow.OpenArenaFolder: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_OPENARENA');
  if (Result = '') or not TDirectory.Exists(Result) then
    Result := TTestFiles.FindFolderUp('Reference\openarena\openarena-0.8.8');
  if (Result = '') or not TFile.Exists(TPath.Combine(Result, 'baseoa\pak0.pk3')) then
    TTestSkip.Ignore('OpenArena non c''e'' (DELPHIDOOM_OPENARENA o Reference\openarena)');
end;

procedure TTestQ3VideoModeWindow.Restart(const AName, AValue: AnsiString);
begin
  // "set" from the console: a latched value
  FServer.Parts.ClientConsole.CVars.Set2(AName, AValue, False);
  FServer.Parts.ClientConsole.Commands.ExecuteString('vid_restart');
  FServer.Parts.Loop.Run;
end;

function TTestQ3VideoModeWindow.GlConfigInt(AOffset: Integer): Integer;
var
  LData: TBytes;
begin
  LData := FServer.Parts.CgameRendererIntf.GlConfig;
  Result := PInteger(@LData[AOffset])^;
end;

procedure TTestQ3VideoModeWindow.AllAvvioDovrebbeApplicareIlModoDiPartenza;
begin
  CreateServer(FFolder);
  Assert.AreEqual('640x480 W', FScreen.Modes.Text.Trim);
  Assert.AreEqual(640, GlConfigInt(OFFSET_VID_WIDTH));
  Assert.AreEqual(0, GlConfigInt(OFFSET_FULLSCREEN));
  Assert.AreEqual(0, FScreen.RampWrites);
end;

procedure TTestQ3VideoModeWindow.VidRestartDovrebbeDareIlNuovoModoAlloSchermoEAGlconfig;
begin
  CreateServer(OpenArenaFolder);
  Restart('r_mode', '6');
  Assert.AreEqual('1024x768 W', FScreen.Modes[FScreen.Modes.Count - 1]);
  Assert.AreEqual(1024, GlConfigInt(OFFSET_VID_WIDTH));
  Assert.AreEqual(768, GlConfigInt(OFFSET_VID_HEIGHT));
  // the projection of the 2D pictures takes the new size
  FApi.Lines.Clear;
  FServer.Parts.CgameFrames.BeginFrame;
  FServer.Parts.CgameRendererIntf.DrawStretchPic(0, 0, 16, 16, 0, 0, 1, 1,
    FServer.Parts.CgameRendererIntf.RegisterShader('white'));
  FServer.Parts.CgameFrames.EndFrame('1');
  Assert.Contains(FApi.Lines.Text, '1024');
end;

procedure TTestQ3VideoModeWindow.ASchermoInteroLaRampaDovrebbeTornareAllUscita;
begin
  CreateServer(OpenArenaFolder);
  Restart('r_fullscreen', '1');
  Assert.AreEqual(TQ3FakeModeScreen.MONITOR_WIDTH, GlConfigInt(OFFSET_VID_WIDTH));
  Assert.AreEqual(1, GlConfigInt(OFFSET_FULLSCREEN));
  Assert.AreEqual(1, FScreen.RampWrites);
  Assert.AreEqual<Integer>($1414, FScreen.RampWord(0, 10));
  FreeAndNil(FServer);
  Assert.AreEqual<Integer>($0A0A, FScreen.RampWord(0, 10));
end;

end.
