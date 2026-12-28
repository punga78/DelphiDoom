{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - the frames of the backend in a window          }
{                                                                              }
{  Doom3 -glwindow [-frames N] [-width W] [-height H] [-events <file>]         }
{  [-sound] +set                                                               }
{  fs_basepath <folder> +map <name>: runs the map and draws the view of the    }
{  player of every frame with the ARB2 backend on the OpenGL context of a      }
{  window, at the pace of the game (one frame every 16 ms), until the window   }
{  is closed, the menu quits or N frames have run (0 = no limit). Without      }
{  -events the keyboard and the mouse of the window are read (the factory of   }
{  the input, given the window once it is open, as Sys_InitInput comes after   }
{  the window in R_InitOpenGL); with -events only the recorded events. With    }
{  either the frames outside the game run too (the menus can take the game     }
{  back) and draw nothing; without any input the run ends when the map is no   }
{  longer in game. Every map loaded gets a new renderer (TD3MapBackend). The   }
{  window, the device and the input come from the factories the program        }
{  gives. Written for this repository.                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later, as the   }
{  units derived from the Doom 3 GPL source code that it puts together         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.GlWindowApplication;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.D3Host.InputFeed.Intf,
  DelphiDoom.D3Host.RecordedInput,
  DelphiDoom.D3Backend.GlContext.Intf,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.Doom3.Types,
  DelphiDoom.Doom3.Engine,
  DelphiDoom.Doom3.LateInputFeed,
  DelphiDoom.Doom3.Render.CommandLine;

type
  /// <summary>The window and its context of AWidth x AHeight, made by the program (the tests never make one)</summary>
  TD3GlContextFactory = reference to function(const ATitle: string; const AWidth, AHeight: Integer): ID3GlContext;

  /// <summary>
  ///   The device of the backend on the context just made: TD3GlDevice in the program, a recording device in the
  ///   tests
  /// </summary>
  TD3GlDeviceFactory = reference to function: ID3GlDevice;

  /// <summary>
  ///   The keyboard and the mouse of the window just made: TD3GlWindowInput in the program, a fake in the tests;
  ///   nil when the window has none (the run is then the one without input)
  /// </summary>
  TD3GlInputFactory = reference to function(const AContext: ID3GlContext): ID3InputFeed;

  /// <summary>Doom3 -glwindow: the frames of the game drawn by the backend in a window</summary>
  TD3GlWindowApplication = class
  strict private
    FEnvironment: TD3EngineEnvironment;
    FContexts: TD3GlContextFactory;
    FDevices: TD3GlDeviceFactory;
    FInputs: TD3GlInputFactory;
    FCommandLine: TD3RenderCommandLine;
    // the events of -events (nil without); not counted: the engine keeps it alive
    FRecorded: TD3RecordedInput;
    // without -events: the devices of the window once it is open (nil with -events); not counted, as FRecorded
    FLive: TD3LateInputFeed;
    procedure Print(const AText: string);
    function Execute(const AArguments: TArray<string>): Integer;
    function Play(const AEngine: TD3Engine): Integer;
    procedure AttachDevices(const AContext: ID3GlContext);
    procedure PrintSoundDevice(const AEngine: TD3Engine);
    function RunFrame(const AEngine: TD3Engine; const AFrame: Integer; var AExitCode: Integer): Boolean;
  public
    /// <summary>
    ///   A program on the environment, with the factories of the window, of the device and of the input;
    ///   EArgumentNilException if one is nil
    /// </summary>
    constructor Create(const AEnvironment: TD3EngineEnvironment; const AContexts: TD3GlContextFactory;
      const ADevices: TD3GlDeviceFactory; const AInputs: TD3GlInputFactory);
    /// <summary>
    ///   The exit code: 0 done (also the quit of a menu), 1 the engine, the map or the window failed, 2 wrong
    ///   command line
    /// </summary>
    class function Run(const AArguments: TArray<string>; const AEnvironment: TD3EngineEnvironment;
      const AContexts: TD3GlContextFactory; const ADevices: TD3GlDeviceFactory;
      const AInputs: TD3GlInputFactory): Integer; static;
  end;

implementation

uses
  dglOpenGL,
  DelphiDoom.D3Host.Session,
  DelphiDoom.D3Backend.GlDriverConfig,
  DelphiDoom.D3Backend.FloatMask,
  DelphiDoom.D3Backend.Renderer.Types,
  DelphiDoom.Doom3.BackendLog,
  DelphiDoom.Doom3.MapBackend,
  DelphiDoom.Doom3.EventsFile,
  DelphiDoom.Doom3.SessionMapsLine,
  DelphiDoom.Doom3.RenderReport,
  DelphiDoom.Doom3.SaveScreenshot.Intf,
  DelphiDoom.Doom3.MapScreenshot;

const
  SUsage = 'usage: Doom3 -glwindow [-frames N] [-width W] [-height H] [-events <file>] [-sound] ' +
    '+set fs_basepath <folder> +map <name>';
  STitle = 'Doom 3 (DelphiDoom, ARB2 backend)';
  SFailure = 'Fatal: %s: %s';
  SNoMap = 'no map is running after %d frames';
  SDriver = 'backend driver: %s, %s, %s';
  SDone = 'backend: %d frames drawn, %d failures';
  SFirstFailure = 'backend first failure: %s';
  SPreparations = 'backend prepared %d times: once for every map loaded while frames were drawn';
  SScreenshots = 'save screenshots: %d';
  SDevicesRead = 'input: the keyboard and the mouse of the window';
  SMenuQuit = 'the menu quit the program in frame %d';
  SSoundDevice = 'sound device: %s, %d blocks queued, %d dropped, %d underruns';
  SDeviceOpen = 'open';
  SDeviceClosed = 'not open';
  SContextsNil = 'AContexts';
  SDevicesNil = 'ADevices';
  SInputsNil = 'AInputs';
  // the frame of the game (USERCMD_MSEC)
  FRAME_MILLISECONDS = 16;
  MILLISECONDS_PER_SECOND = 1000;

{ TD3GlWindowApplication }

constructor TD3GlWindowApplication.Create(const AEnvironment: TD3EngineEnvironment;
  const AContexts: TD3GlContextFactory; const ADevices: TD3GlDeviceFactory; const AInputs: TD3GlInputFactory);
begin
  inherited Create;
  if not Assigned(AContexts) then
    raise EArgumentNilException.Create(SContextsNil);
  if not Assigned(ADevices) then
    raise EArgumentNilException.Create(SDevicesNil);
  if not Assigned(AInputs) then
    raise EArgumentNilException.Create(SInputsNil);
  FEnvironment := AEnvironment;
  FContexts := AContexts;
  FDevices := ADevices;
  FInputs := AInputs;
end;

class function TD3GlWindowApplication.Run(const AArguments: TArray<string>; const AEnvironment: TD3EngineEnvironment;
  const AContexts: TD3GlContextFactory; const ADevices: TD3GlDeviceFactory; const AInputs: TD3GlInputFactory): Integer;
var
  LApplication: TD3GlWindowApplication;
begin
  LApplication := TD3GlWindowApplication.Create(AEnvironment, AContexts, ADevices, AInputs);
  try
    Result := LApplication.Execute(AArguments);
  finally
    LApplication.Free;
  end;
end;

procedure TD3GlWindowApplication.Print(const AText: string);
begin
  FEnvironment.Output(AText + sLineBreak);
end;

function TD3GlWindowApplication.Execute(const AArguments: TArray<string>): Integer;
var
  LEngine: TD3Engine;
  LInput: ID3InputFeed;
begin
  if not TD3RenderCommandLine.TryParse(AArguments, FCommandLine) or
    (FCommandLine.Mode <> TD3RenderMode.GlWindow) then
  begin
    Print(SUsage);
    Exit(D3_EXIT_USAGE);
  end;
  // -sound: the engine makes the sound card of the environment, as in -headless
  if FCommandLine.Sound then
    FEnvironment.Sound.Device := True;
  try
    // one source of events: the recorded ones win over the devices
    if FCommandLine.EventsFile <> '' then
    begin
      FRecorded := TD3EventsFile.Load(FEnvironment.Disk, FCommandLine.EventsFile);
      LInput := FRecorded;
    end
    else
    begin
      FLive := TD3LateInputFeed.Create;
      LInput := FLive;
    end;
    LEngine := TD3Engine.Create(FEnvironment, LInput);
    try
      LEngine.Init(FCommandLine.EngineArguments);
      Result := Play(LEngine);
    finally
      LEngine.Free;
    end;
  except
    on E: ED3ProgramExit do
      Result := E.ExitCode;
    on E: Exception do
    begin
      Print(Format(SFailure, [E.ClassName, E.Message]));
      Result := D3_EXIT_FAILURE;
    end;
  end;
end;

procedure TD3GlWindowApplication.AttachDevices(const AContext: ID3GlContext);
var
  LDevices: ID3InputFeed;
begin
  // with -events the devices of the window are not read
  if not Assigned(FLive) then
    Exit;
  LDevices := FInputs(AContext);
  if Assigned(LDevices) then
  begin
    FLive.Attach(LDevices);
    Print(SDevicesRead);
  end;
end;

procedure TD3GlWindowApplication.PrintSoundDevice(const AEngine: TD3Engine);
var
  LState: string;
begin
  // only with -sound: the lines of the other runs do not change
  if not Assigned(AEngine.Sound) or not Assigned(AEngine.Sound.Device) then
    Exit;
  if AEngine.Sound.Device.IsOpen then
    LState := SDeviceOpen
  else
    LState := SDeviceClosed;
  Print(Format(SSoundDevice, [LState, AEngine.Sound.Device.QueuedBlocks, AEngine.Sound.Device.DroppedBlocks,
    AEngine.Sound.Device.Underruns]));
end;

function TD3GlWindowApplication.RunFrame(const AEngine: TD3Engine; const AFrame: Integer;
  var AExitCode: Integer): Boolean;
begin
  // the quit of a menu: common->Quit shut the engine down, the lines of the run are still written
  try
    AEngine.RunFrame;
    Result := True;
  except
    on E: ED3ProgramExit do
    begin
      AExitCode := E.ExitCode;
      if E.ExitCode = D3_EXIT_OK then
        Print(Format(SMenuQuit, [AFrame]))
      else
        Print(Format(SFailure, [E.ClassName, E.Message]));
      Result := False;
    end;
  end;
end;

function TD3GlWindowApplication.Play(const AEngine: TD3Engine): Integer;
var
  LContext: ID3GlContext;
  LDevice: ID3GlDevice;
  LLog: TD3BackendLog;
  LLogReference: IInterface;
  LMapBackend: TD3MapBackend;
  LFrame: Integer;
  LFailures: Integer;
  LDrawn: Integer;
  LFirstFailure: string;
  LStats: TD3BackendFrameStats;
  LNext: Integer;
  LNow: Integer;
  LLine: string;
  LMask: TD3FloatMask;
  LConfig: TD3BackendRendererConfig;
  LGoesOn: Boolean;
  LRunning: Boolean;
  LScreenshot: TD3MapScreenshot;
  LScreenshotRef: ID3SaveScreenshot;
begin
  // the map command runs in the first frame: the backend needs its declarations and its world
  AEngine.RunFrame;
  if AEngine.Session.Status <> TD3SessionState.ssInGame then
  begin
    Print(Format(SNoMap, [AEngine.Session.GameFrames]));
    Exit(D3_EXIT_FAILURE);
  end;
  LContext := FContexts(STitle, FCommandLine.Width, FCommandLine.Height);
  LDevice := FDevices;
  // the lines of R_ARB2_Init, of the programs (GL_PROGRAM_ERROR_STRING_ARB) and of GL_CheckErrors as they come
  LLog := TD3BackendLog.Create(FEnvironment.Output);
  LLogReference := LLog;
  LMapBackend := nil;
  LFailures := 0;
  LDrawn := 0;
  LFrame := 1;
  Result := D3_EXIT_OK;
  try
    // Sys_InitInput after the window: its keyboard and its mouse
    AttachDevices(LContext);
    // with an input the menus can take the game back: the frames outside the game run and draw nothing
    LGoesOn := Assigned(FRecorded) or (Assigned(FLive) and FLive.Attached);
    // only the graphics calls run masked: the logic of the game computes as in -record
    LMask := TD3FloatMask.Create;
    try
      Print(Format(SDriver, [string(LDevice.GetString(GL_VENDOR)), string(LDevice.GetString(GL_RENDERER)),
        string(LDevice.GetString(GL_VERSION))]));
      LConfig := TD3GlDriverConfig.Read(LDevice, LContext.ClientWidth, LContext.ClientHeight);
    finally
      LMask.Free;
    end;
    LMapBackend := TD3MapBackend.Create(AEngine, LDevice, LConfig, LLog, LContext);
    LMapBackend.Prepare;
    // the screenshot of a save: the crop on the window of the start (glConfig.vidWidth, vidHeight)
    LScreenshot := TD3MapScreenshot.Create(LMapBackend, LContext.ClientWidth, LContext.ClientHeight,
      function: Integer
      begin
        Result := LFrame;
      end, nil);
    LScreenshotRef := LScreenshot;
    AEngine.SessionSaves.Screenshot := LScreenshotRef;
    LNext := FEnvironment.Clock.Steps(MILLISECONDS_PER_SECOND);
    LRunning := True;
    while LRunning and LContext.Pump and ((FCommandLine.Frames <= 0) or (LFrame <= FCommandLine.Frames)) and
      (LGoesOn or (AEngine.Session.Status = TD3SessionState.ssInGame)) do
    begin
      if AEngine.Session.Status = TD3SessionState.ssInGame then
      begin
        // a map loaded since the last frame drawn (the next level, the restart): a new renderer on its world
        if LMapBackend.NeedsPreparation then
          LMapBackend.Prepare;
        // the view follows the size of the window; glConfig.vidWidth stays the one of the start
        LStats := LMapBackend.Backend.RenderPlayerFrame(LContext.ClientWidth, LContext.ClientHeight, LFrame);
        Inc(LDrawn);
        if (LFailures = 0) and (LStats.Failures > 0) then
          LFirstFailure := LStats.FirstFailure;
        Inc(LFailures, LStats.Failures);
      end;
      Inc(LNext, FRAME_MILLISECONDS);
      LNow := FEnvironment.Clock.Steps(MILLISECONDS_PER_SECOND);
      if LNext > LNow then
        FEnvironment.Clock.Sleep(LNext - LNow);
      // the program frame after the one of the map command and the LFrame drawn
      LRunning := RunFrame(AEngine, LFrame + 1, Result);
      Inc(LFrame);
    end;
    Print(Format(SDone, [LDrawn, LFailures]));
    if LFailures > 0 then
      Print(Format(SFirstFailure, [LFirstFailure]));
    for LLine in TD3RenderReport.Lines(LMapBackend.Backend.Renderer, LLog) do
      Print(LLine);
    // only when the map changed or with -events: the lines of a run on one map do not change
    if LMapBackend.Preparations > 1 then
      Print(Format(SPreparations, [LMapBackend.Preparations]));
    if LGoesOn then
      Print(TD3SessionMapsLine.Line(AEngine.Session, LFrame));
    // only with a save that is not an autosave: the lines of the other runs do not change
    if LScreenshot.Captures > 0 then
      Print(Format(SScreenshots, [LScreenshot.Captures]));
    PrintSoundDevice(AEngine);
  finally
    // the screenshot draws with the backend: it goes first
    AEngine.SessionSaves.Screenshot := nil;
    LScreenshotRef := nil;
    // the devices of the window stop before the window goes (IN_DeactivateMouse, Sys_ShutdownInput)
    if Assigned(FLive) then
      FLive.Detach;
    // the textures and the programs go while the context is there
    LMapBackend.Free;
    LDevice := nil;
    LContext := nil;
  end;
end;

end.
