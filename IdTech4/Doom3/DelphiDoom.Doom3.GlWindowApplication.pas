{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - the frames of the backend in a window          }
{                                                                              }
{  Doom3 -glwindow [-frames N] [-width W] [-height H] +set fs_basepath         }
{  <folder> +map <name>: runs the map and draws the view of the player of      }
{  every frame with the ARB2 backend on the OpenGL context of a window         }
{  (TD3GlDevice), at the pace of the game (one frame every 16 ms), until the   }
{  window is closed or N frames have run (0 = no limit). There is no input:    }
{  the game plays by itself (the intro of mars_city1). The window comes from   }
{  the factory the program gives. Written for this repository.                 }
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
  DelphiDoom.D3Backend.GlContext.Intf,
  DelphiDoom.Doom3.Types,
  DelphiDoom.Doom3.Engine,
  DelphiDoom.Doom3.Render.CommandLine;

type
  /// <summary>The window and its context of AWidth x AHeight, made by the program (the tests never make one)</summary>
  TD3GlContextFactory = reference to function(const ATitle: string; const AWidth, AHeight: Integer): ID3GlContext;

  /// <summary>Doom3 -glwindow: the frames of the game drawn by the backend in a window</summary>
  TD3GlWindowApplication = class
  strict private
    FEnvironment: TD3EngineEnvironment;
    FContexts: TD3GlContextFactory;
    FCommandLine: TD3RenderCommandLine;
    procedure Print(const AText: string);
    function Execute(const AArguments: TArray<string>): Integer;
    function Play(const AEngine: TD3Engine): Integer;
  public
    /// <summary>A program on the environment, with the factory of the window</summary>
    constructor Create(const AEnvironment: TD3EngineEnvironment; const AContexts: TD3GlContextFactory);
    /// <summary>The exit code: 0 done, 1 the engine, the map or the window failed, 2 wrong command line</summary>
    class function Run(const AArguments: TArray<string>; const AEnvironment: TD3EngineEnvironment;
      const AContexts: TD3GlContextFactory): Integer; static;
  end;

implementation

uses
  dglOpenGL,
  DelphiDoom.D3Host.Session,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.GlDevice,
  DelphiDoom.D3Backend.GlDriverConfig,
  DelphiDoom.D3Backend.FloatMask,
  DelphiDoom.D3Backend.Renderer.Types,
  DelphiDoom.Doom3.BackendLog,
  DelphiDoom.Doom3.RenderBackend,
  DelphiDoom.Doom3.RenderReport;

const
  SUsage = 'usage: Doom3 -glwindow [-frames N] [-width W] [-height H] +set fs_basepath <folder> +map <name>';
  STitle = 'Doom 3 (DelphiDoom, ARB2 backend)';
  SFailure = 'Fatal: %s: %s';
  SNoMap = 'no map is running after %d frames';
  SDriver = 'backend driver: %s, %s, %s';
  SDone = 'backend: %d frames drawn, %d failures';
  SFirstFailure = 'backend first failure: %s';
  // the frame of the game (USERCMD_MSEC)
  FRAME_MILLISECONDS = 16;
  MILLISECONDS_PER_SECOND = 1000;

{ TD3GlWindowApplication }

constructor TD3GlWindowApplication.Create(const AEnvironment: TD3EngineEnvironment;
  const AContexts: TD3GlContextFactory);
begin
  inherited Create;
  if not Assigned(AContexts) then
    raise EArgumentNilException.Create('AContexts');
  FEnvironment := AEnvironment;
  FContexts := AContexts;
end;

class function TD3GlWindowApplication.Run(const AArguments: TArray<string>; const AEnvironment: TD3EngineEnvironment;
  const AContexts: TD3GlContextFactory): Integer;
var
  LApplication: TD3GlWindowApplication;
begin
  LApplication := TD3GlWindowApplication.Create(AEnvironment, AContexts);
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
begin
  if not TD3RenderCommandLine.TryParse(AArguments, FCommandLine) or
    (FCommandLine.Mode <> TD3RenderMode.GlWindow) then
  begin
    Print(SUsage);
    Exit(D3_EXIT_USAGE);
  end;
  try
    LEngine := TD3Engine.Create(FEnvironment);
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

function TD3GlWindowApplication.Play(const AEngine: TD3Engine): Integer;
var
  LContext: ID3GlContext;
  LDevice: ID3GlDevice;
  LLog: TD3BackendLog;
  LLogReference: IInterface;
  LBackend: TD3RenderBackend;
  LFrame, LFailures, LDrawn: Integer;
  LFirstFailure: string;
  LStats: TD3BackendFrameStats;
  LNext, LNow: Integer;
  LLine: string;
  LMask: TD3FloatMask;
  LConfig: TD3BackendRendererConfig;
begin
  // the map command runs in the first frame: the backend needs its declarations and its world
  AEngine.RunFrame;
  if AEngine.Session.Status <> TD3SessionState.ssInGame then
  begin
    Print(Format(SNoMap, [AEngine.Session.GameFrames]));
    Exit(D3_EXIT_FAILURE);
  end;
  LContext := FContexts(STitle, FCommandLine.Width, FCommandLine.Height);
  LDevice := TD3GlDevice.Create;
  // the lines of R_ARB2_Init, of the programs (GL_PROGRAM_ERROR_STRING_ARB) and of GL_CheckErrors as they come
  LLog := TD3BackendLog.Create(FEnvironment.Output);
  LLogReference := LLog;
  LBackend := nil;
  LFailures := 0;
  LDrawn := 0;
  try
    // only the graphics calls run masked: the logic of the game computes as in -record
    LMask := TD3FloatMask.Create;
    try
      Print(Format(SDriver, [string(LDevice.GetString(GL_VENDOR)), string(LDevice.GetString(GL_RENDERER)),
        string(LDevice.GetString(GL_VERSION))]));
      LConfig := TD3GlDriverConfig.Read(LDevice, LContext.ClientWidth, LContext.ClientHeight);
    finally
      LMask.Free;
    end;
    LBackend := TD3RenderBackend.Create(AEngine, LDevice, LConfig, LLog, LContext);
    LFrame := 1;
    LNext := FEnvironment.Clock.Steps(MILLISECONDS_PER_SECOND);
    while LContext.Pump and ((FCommandLine.Frames <= 0) or (LFrame <= FCommandLine.Frames)) and
      (AEngine.Session.Status = TD3SessionState.ssInGame) do
    begin
      // the view follows the size of the window; glConfig.vidWidth stays the one of the start
      LStats := LBackend.RenderPlayerFrame(LContext.ClientWidth, LContext.ClientHeight, LFrame);
      Inc(LDrawn);
      if (LFailures = 0) and (LStats.Failures > 0) then
        LFirstFailure := LStats.FirstFailure;
      Inc(LFailures, LStats.Failures);
      Inc(LNext, FRAME_MILLISECONDS);
      LNow := FEnvironment.Clock.Steps(MILLISECONDS_PER_SECOND);
      if LNext > LNow then
        FEnvironment.Clock.Sleep(LNext - LNow);
      AEngine.RunFrame;
      Inc(LFrame);
    end;
    Print(Format(SDone, [LDrawn, LFailures]));
    if LFailures > 0 then
      Print(Format(SFirstFailure, [LFirstFailure]));
    for LLine in TD3RenderReport.Lines(LBackend.Renderer, LLog) do
      Print(LLine);
    Result := D3_EXIT_OK;
  finally
    // the textures and the programs go while the context is there
    LBackend.Free;
    LDevice := nil;
    LContext := nil;
  end;
end;

end.
