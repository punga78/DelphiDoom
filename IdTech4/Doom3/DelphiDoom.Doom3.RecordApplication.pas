{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - the frames of the backend without a context    }
{                                                                              }
{  Doom3 -record <file> [-frames N] [-from F] +set fs_basepath <folder> +map   }
{  <name>: runs N frames of the map and draws the view of the player of every  }
{  frame from F on with the ARB2 backend on the recording device (no window,   }
{  no context, no driver): the GL calls of every frame go to the file, with    }
{  their FRAME line; then the eight views of the render summary in one frame.  }
{  The summary says the calls, the drawings and the sums of every frame, what  }
{  the images, the programs and the adapter did and the failures. Every map    }
{  loaded (next level, restart) gets a new renderer (TD3MapBackend). With      }
{  -events <file> the frames outside the game run too (the menus can take the  }
{  game back) and draw nothing. A save that is not an autosave gets its        }
{  screenshot from the backend (TD3MapScreenshot), drawn and read in a frame   }
{  of its own ("screenshot N"). Written for this repository.                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later, as the   }
{  units derived from the Doom 3 GPL source code that it puts together         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.RecordApplication;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.D3Host.RecordedInput,
  DelphiDoom.D3Backend.Renderer.Types,
  DelphiDoom.Doom3.Types,
  DelphiDoom.Doom3.Engine,
  DelphiDoom.Doom3.RecordedFrame.Types,
  DelphiDoom.Doom3.Render.CommandLine,
  DelphiDoom.Doom3.FrameCallCounter,
  DelphiDoom.Doom3.BackendLog,
  DelphiDoom.Doom3.RenderBackend,
  DelphiDoom.Doom3.MapBackend;

type
  /// <summary>Doom3 -record: the frames of the game drawn by the backend on the recording device</summary>
  TD3RecordApplication = class
  strict private
    FEnvironment: TD3EngineEnvironment;
    FCommandLine: TD3RenderCommandLine;
    FFailures: Integer;
    FFirstFailure: string;
    // the events of -events (nil without); not counted: the engine keeps it alive
    FRecorded: TD3RecordedInput;
    procedure Print(const AText: string);
    procedure Count(const AStats: TD3BackendFrameStats);
    function Execute(const AArguments: TArray<string>): Integer;
    function Play(const AEngine: TD3Engine; const ACounter: TD3FrameCallCounter): Integer;
    procedure PrintSummary(const ABackend: TD3RenderBackend; const ACounter: TD3FrameCallCounter;
      const ALog: TD3BackendLog; const ASummary: TD3BackendFrameStats);
  public
    /// <summary>A program on the given environment</summary>
    constructor Create(const AEnvironment: TD3EngineEnvironment);
    /// <summary>The exit code: 0 done, 1 the engine, the map or the file failed, 2 wrong command line</summary>
    class function Run(const AArguments: TArray<string>; const AEnvironment: TD3EngineEnvironment): Integer; static;
  end;

implementation

uses
  System.Classes,
  dglOpenGL,
  DelphiDoom.OpenGl.Recorder.Intf,
  DelphiDoom.OpenGl.Recorder.CallRecorder,
  DelphiDoom.OpenGl.Recorder.Fnv,
  DelphiDoom.D3Host.Session,
  DelphiDoom.D3Host.InputFeed.Intf,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.RecordingGlDevice,
  DelphiDoom.D3Backend.GlDriverAnswers,
  DelphiDoom.Doom3.NullWindow,
  DelphiDoom.Doom3.EventsFile,
  DelphiDoom.Doom3.SessionMapsLine,
  DelphiDoom.Doom3.RenderReport,
  DelphiDoom.Doom3.SaveScreenshot.Intf,
  DelphiDoom.Doom3.MapScreenshot;

const
  SUsage = 'usage: Doom3 -record <file> [-frames N] [-from F] [-width W] [-height H] [-events <file>] ' +
    '+set fs_basepath <folder> +map <name>';
  SFailure = 'Fatal: %s: %s';
  SNoMap = 'no map is running: %d frames of %d';
  SMap = 'map: %s';
  SFrames = 'frames: %d';
  SFrameLine = 'backend %s: %d calls, %d draws, sum %s, stable sum %s, names %s';
  SFramesTotal = 'backend frames: %d recorded (from frame %d, %d x %d), %d calls (%d to %d a frame), %d draws ' +
    '(%d to %d a frame), sum of the sums %s, of the stable sums %s, of the names %s';
  SSummaryViews = 'backend summary views: %d scenes, %d views in %d commands, %d calls, %d draws, sum %s, stable sum %s';
  SFailures = 'backend failures: %d';
  SFirstFailure = 'backend first failure: %s';
  SFile = 'backend file: %s';
  SFrameLabel = 'frame %d';
  SSummaryLabel = 'summary';
  SStartLabel = 'start';
  SStartFrameLabel = 'start %d';
  SScreenshotLabel = 'screenshot %d';
  SScreenshotPrefix = 'screenshot ';
  SScreenshots = 'save screenshots: %d';
  SPreparations = 'backend prepared %d times: once for every map loaded while frames were drawn';

{ TD3RecordApplication }

constructor TD3RecordApplication.Create(const AEnvironment: TD3EngineEnvironment);
begin
  inherited Create;
  FEnvironment := AEnvironment;
end;

class function TD3RecordApplication.Run(const AArguments: TArray<string>;
  const AEnvironment: TD3EngineEnvironment): Integer;
var
  LApplication: TD3RecordApplication;
begin
  LApplication := TD3RecordApplication.Create(AEnvironment);
  try
    Result := LApplication.Execute(AArguments);
  finally
    LApplication.Free;
  end;
end;

procedure TD3RecordApplication.Print(const AText: string);
begin
  FEnvironment.Output(AText + sLineBreak);
end;

procedure TD3RecordApplication.Count(const AStats: TD3BackendFrameStats);
begin
  if (FFailures = 0) and (AStats.Failures > 0) then
    FFirstFailure := AStats.FirstFailure;
  Inc(FFailures, AStats.Failures);
end;

function TD3RecordApplication.Execute(const AArguments: TArray<string>): Integer;
var
  LEngine: TD3Engine;
  LStream: TFileStream;
  LCounter: TD3FrameCallCounter;
  LRecorder: IGlCallRecorder;
  LInput: ID3InputFeed;
begin
  if not TD3RenderCommandLine.TryParse(AArguments, FCommandLine) or
    (FCommandLine.Mode <> TD3RenderMode.Recording) then
  begin
    Print(SUsage);
    Exit(D3_EXIT_USAGE);
  end;
  try
    LStream := TFileStream.Create(FCommandLine.FileName, fmCreate);
    try
      LCounter := TD3FrameCallCounter.Create(TGlCallRecorder.Create(LStream));
      LRecorder := LCounter;
      LInput := nil;
      if FCommandLine.EventsFile <> '' then
      begin
        FRecorded := TD3EventsFile.Load(FEnvironment.Disk, FCommandLine.EventsFile);
        LInput := FRecorded;
      end;
      LEngine := TD3Engine.Create(FEnvironment, LInput);
      try
        LEngine.Init(FCommandLine.EngineArguments);
        Result := Play(LEngine, LCounter);
      finally
        LEngine.Free;
      end;
      LRecorder := nil;
    finally
      LStream.Free;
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

function TD3RecordApplication.Play(const AEngine: TD3Engine; const ACounter: TD3FrameCallCounter): Integer;
var
  LFrame: Integer;
  LLog: TD3BackendLog;
  LLogReference: IInterface;
  LAnswers: TD3GlDriverAnswers;
  LDevice: ID3GlDevice;
  LMapBackend: TD3MapBackend;
  LSummary: TD3BackendFrameStats;
  LGoesOn: Boolean;
  LProgramFrames: Integer;
  LCurrentFrame: Integer;
  LScreenshot: TD3MapScreenshot;
  LScreenshotRef: ID3SaveScreenshot;
begin
  LLog := TD3BackendLog.Create;
  LLogReference := LLog;
  LAnswers := TD3GlDriverAnswers.Create;
  LDevice := TD3RecordingGlDevice.Create(ACounter, LAnswers);
  // with recorded events the menus can take the game back: the frames outside the game run and draw nothing
  LGoesOn := Assigned(FRecorded);
  LProgramFrames := 0;
  LMapBackend := TD3MapBackend.Create(AEngine, LDevice, TD3BackendRendererConfig.Make(FCommandLine.Width,
    FCommandLine.Height), LLog, TD3NullWindow.Create);
  LCurrentFrame := 0;
  // the screenshot of a save is drawn inside the frame of the engine, in a recorded frame of its own
  LScreenshot := TD3MapScreenshot.Create(LMapBackend, FCommandLine.Width, FCommandLine.Height,
    function: Integer
    begin
      Result := LCurrentFrame;
    end,
    procedure(const ACapture: TProc)
    begin
      ACounter.BeginFrame;
      try
        ACapture();
      finally
        ACounter.EndFrame(Format(SScreenshotLabel, [LCurrentFrame]));
      end;
    end);
  LScreenshotRef := LScreenshot;
  AEngine.SessionSaves.Screenshot := LScreenshotRef;
  try
    for LFrame := 1 to FCommandLine.Frames do
    begin
      LCurrentFrame := LFrame;
      AEngine.RunFrame;
      LProgramFrames := LFrame;
      // the first frame runs the map command; a frame that drops stops the game
      if AEngine.Session.Status <> TD3SessionState.ssInGame then
      begin
        if not LGoesOn then
          Break;
        Continue;
      end;
      if LFrame < FCommandLine.FirstFrame then
        Continue;
      // the renderer starts with the first frame drawn, on the declarations and the world of the map, and again
      // with the first frame drawn of every map loaded after it
      if LMapBackend.NeedsPreparation then
      begin
        ACounter.BeginFrame;
        LMapBackend.Prepare;
        if LMapBackend.Preparations = 1 then
          ACounter.EndFrame(SStartLabel)
        else
          ACounter.EndFrame(Format(SStartFrameLabel, [LFrame]));
      end;
      ACounter.BeginFrame;
      Count(LMapBackend.Backend.RenderPlayerFrame(FCommandLine.Width, FCommandLine.Height, LFrame));
      ACounter.EndFrame(Format(SFrameLabel, [LFrame]));
    end;
    // when the run goes on outside the game the frames of the game are fewer than those of the program
    if (AEngine.Session.Status <> TD3SessionState.ssInGame) or
      (not LGoesOn and (AEngine.Session.GameFrames <> FCommandLine.Frames)) or not Assigned(LMapBackend.Backend) then
    begin
      Print(Format(SNoMap, [AEngine.Session.GameFrames, FCommandLine.Frames]));
      Exit(D3_EXIT_FAILURE);
    end;
    // a map loaded after the last frame drawn: the summary is of the map in game
    if LMapBackend.NeedsPreparation then
    begin
      ACounter.BeginFrame;
      LMapBackend.Prepare;
      ACounter.EndFrame(Format(SStartFrameLabel, [FCommandLine.Frames + 1]));
    end;
    ACounter.BeginFrame;
    LSummary := LMapBackend.Backend.RenderSummaryFrame(FCommandLine.Frames + 1);
    Count(LSummary);
    ACounter.EndFrame(SSummaryLabel);
    Print(Format(SMap, [string(AEngine.Session.MapName)]));
    Print(Format(SFrames, [AEngine.Session.GameFrames]));
    PrintSummary(LMapBackend.Backend, ACounter, LLog, LSummary);
    // only when the map changed or with -events: the summary of a run on one map does not change
    if LMapBackend.Preparations > 1 then
      Print(Format(SPreparations, [LMapBackend.Preparations]));
    if LGoesOn then
      Print(TD3SessionMapsLine.Line(AEngine.Session, LProgramFrames));
    // only with a save that is not an autosave: the summary of the other runs does not change
    if LScreenshot.Captures > 0 then
      Print(Format(SScreenshots, [LScreenshot.Captures]));
    Result := D3_EXIT_OK;
  finally
    // the screenshot draws with the backend: it goes first
    AEngine.SessionSaves.Screenshot := nil;
    LScreenshotRef := nil;
    // the backend holds the declarations and the render world of the game: it goes before the engine
    LMapBackend.Free;
    LDevice := nil;
  end;
end;

procedure TD3RecordApplication.PrintSummary(const ABackend: TD3RenderBackend; const ACounter: TD3FrameCallCounter;
  const ALog: TD3BackendLog; const ASummary: TD3BackendFrameStats);
var
  LFrames: TArray<TD3RecordedFrame>;
  LFrame: TD3RecordedFrame;
  LIndex, LRecorded, LCalls, LDraws, LMinCalls, LMaxCalls, LMinDraws, LMaxDraws: Integer;
  LSums, LStableSums, LNameSums: UInt64;
  LLine: string;
begin
  LFrames := ACounter.Frames;
  LRecorded := 0;
  LCalls := 0;
  LDraws := 0;
  LMinCalls := MaxInt;
  LMaxCalls := 0;
  LMinDraws := MaxInt;
  LMaxDraws := 0;
  LSums := TGlFnv.Start;
  LNameSums := TGlFnv.Start;
  LStableSums := TGlFnv.Start;
  for LIndex := 0 to High(LFrames) do
  begin
    LFrame := LFrames[LIndex];
    Print(Format(SFrameLine, [LFrame.Name, LFrame.Calls, LFrame.Draws, TGlFnv.ToHex(LFrame.Hash),
      TGlFnv.ToHex(LFrame.StableHash), TGlFnv.ToHex(LFrame.NameHash)]));
    // the frames of the game: not the starts of the renderer (one for every map), the screenshots of the saves and
    // the summary
    if (LFrame.Name = SStartLabel) or LFrame.Name.StartsWith(SStartLabel + ' ') or (LFrame.Name = SSummaryLabel) or
      LFrame.Name.StartsWith(SScreenshotPrefix) then
      Continue;
    Inc(LRecorded);
    Inc(LCalls, LFrame.Calls);
    Inc(LDraws, LFrame.Draws);
    if LFrame.Calls < LMinCalls then
      LMinCalls := LFrame.Calls;
    if LFrame.Calls > LMaxCalls then
      LMaxCalls := LFrame.Calls;
    if LFrame.Draws < LMinDraws then
      LMinDraws := LFrame.Draws;
    if LFrame.Draws > LMaxDraws then
      LMaxDraws := LFrame.Draws;
    LSums := TGlFnv.UpdateText(LSums, TGlFnv.ToHex(LFrame.Hash) + #10);
    LNameSums := TGlFnv.UpdateText(LNameSums, TGlFnv.ToHex(LFrame.NameHash) + #10);
    LStableSums := TGlFnv.UpdateText(LStableSums, TGlFnv.ToHex(LFrame.StableHash) + #10);
  end;
  if LRecorded = 0 then
  begin
    LMinCalls := 0;
    LMinDraws := 0;
  end;
  Print(Format(SFramesTotal, [LRecorded, FCommandLine.FirstFrame, FCommandLine.Width, FCommandLine.Height, LCalls,
    LMinCalls, LMaxCalls, LDraws, LMinDraws, LMaxDraws, TGlFnv.ToHex(LSums), TGlFnv.ToHex(LStableSums),
    TGlFnv.ToHex(LNameSums)]));
  LFrame := LFrames[High(LFrames)];
  Print(Format(SSummaryViews, [ASummary.Scenes, ASummary.Views, ASummary.Commands, LFrame.Calls, LFrame.Draws,
    TGlFnv.ToHex(LFrame.Hash), TGlFnv.ToHex(LFrame.StableHash)]));
  for LLine in TD3RenderReport.Lines(ABackend.Renderer, ALog) do
    Print(LLine);
  Print(Format(SFailures, [FFailures]));
  if FFailures > 0 then
    Print(Format(SFirstFailure, [FFirstFailure]));
  Print(Format(SFile, [FCommandLine.FileName]));
end;

end.
