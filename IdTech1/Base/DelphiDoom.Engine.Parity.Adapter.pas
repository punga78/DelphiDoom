{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the adapter of the parity tools                        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Parity.Adapter;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.CommandLine.Intf,
  DelphiDoom.Engine.Parity.FrameSource.Intf,
  DelphiDoom.Engine.Parity.Hooks,
  DelphiDoom.Engine.Parity.StateSource,
  DelphiDoom.Engine.Shutdown.Intf,
  DelphiDoom.MathCore.Intf,
  DelphiDoom.Parity.FrameHashWriter,
  DelphiDoom.Parity.Intf,
  DelphiDoom.Parity.MemoryZeroing,
  DelphiDoom.Parity.SwitchClock,
  DelphiDoom.Parity.Types,
  d_ticcmd;

type
  /// <summary>
  ///   The tools that tell where and when the behavior of the engine changes: the hash of the state for every
  ///   tic (-statehash), the hash of every frame (-framehash, -framedump) and the automatic pilot
  ///   (-autodemo, or -autoscript with a script of commands). It reads the command line the first time somebody asks IsActive (the clock and the
  ///   gate of the input do, early); with no option nothing is built and the engine never calls it. With an
  ///   option the run becomes repeatable: the clock counts tics, the input is closed, the unpredictable
  ///   random numbers have a fixed seed
  /// </summary>
  TEngineParity = class(TInterfacedObject, IParitySwitch, IEngineParityHooks)
  strict private
    FCommandLine: ICommandLine;
    FRandom: IGameRandom;
    FShutdown: IEngineShutdown;
    FClock: TParitySwitchClock;
    FResolved: Boolean;
    FActive: Boolean;
    FOptions: TParityOptions;
    FStateLog: IParityLog;
    FFrameLog: IParityLog;
    FStateSource: TEngineParityStateSource;
    FFrameWriter: TFrameHashWriter;
    FFrameSource: IEngineParityFrameSource;
    FCreateFrameSource: TFunc<IEngineParityFrameSource>;
    FWriteRenderFunctions: TProc<string>;
    FPilot: IParityPilot;
    FDumped: Boolean;
    FPilotDone: Boolean;
    FSaved: Boolean;
    FLayoutsWritten: Boolean;
    FRenderFunctionsFile: string;
    FRenderFunctionsDone: Boolean;
    procedure WriteSaveLayouts;
    procedure Resolve;
    procedure Activate;
    procedure DumpFrame;
  public
    /// <summary>The tools, off until the command line asks for one</summary>
    /// <param name="AShutdown">Stops the program when an option is wrong</param>
    /// <param name="ACreateFrameSource">
    ///   Makes the frame of the renderer of this program; called only when the tools are on, after the zeroing
    ///   of the memory is installed
    /// </param>
    /// <param name="AWriteRenderFunctions">
    ///   Writes to a file the drawing functions of every detail level (DDPARITY_RENDERFUNCTIONS); nil in a
    ///   program whose renderer has none, which then does not read the variable
    /// </param>
    /// <remarks>Raises EArgumentNilException if AShutdown or ACreateFrameSource is nil</remarks>
    constructor Create(const AShutdown: IEngineShutdown;
      const ACreateFrameSource: TFunc<IEngineParityFrameSource>; const AWriteRenderFunctions: TProc<string>);
    /// <summary>Frees the writers of the state and of the frames</summary>
    destructor Destroy; override;
    /// <summary>
    ///   Gives the adapter the command line (it is made after the zone, which already needs the adapter's
    ///   switch); until then the tools are off
    /// </summary>
    procedure AttachCommandLine(const ACommandLine: ICommandLine);
    /// <summary>Gives the adapter the random numbers of the game (they are made after it: they use its switch)</summary>
    procedure AttachRandom(const ARandom: IGameRandom);
    /// <summary>Gives the adapter the clock that it must move at the end of every frame</summary>
    procedure AttachClock(AClock: TParitySwitchClock);
    /// <summary>True when an option of the parity tools is on the command line</summary>
    function IsActive: Boolean;
    /// <summary>The state of the tic that has just run: its hash, the automatic save and the end of the run</summary>
    procedure AfterTick;
    /// <summary>The frame just drawn: its hash, the shots and the dump; then a frame of time goes by</summary>
    procedure AfterFrame;
    /// <summary>The command of the player given by the automatic pilot, if there is one</summary>
    procedure BuildTicCmd(ACommand: Pticcmd_t);
    /// <summary>Writes to the files what the logs still hold</summary>
    procedure Flush;
  end;

implementation

uses
  System.Classes,
  DelphiDoom.Engine.Parity.PilotCommand,
  DelphiDoom.Parity.BitmapWriter,
  DelphiDoom.Parity.Factory,
  DelphiDoom.Parity.OptionsParser,
  doomdef,
{$IFDEF HEXEN}
  g_demo,
{$ENDIF}
  g_game,
  i_system,
  p_serializer;

const
  // what the pilot of -autoscript did, step by step, goes in a file beside the script
  SScriptReportExtension = '.log';

{ TEngineParity }

constructor TEngineParity.Create(const AShutdown: IEngineShutdown;
  const ACreateFrameSource: TFunc<IEngineParityFrameSource>; const AWriteRenderFunctions: TProc<string>);
begin
  inherited Create;
  if not Assigned(AShutdown) then
    raise EArgumentNilException.Create('AShutdown');
  if not Assigned(ACreateFrameSource) then
    raise EArgumentNilException.Create('ACreateFrameSource');
  FShutdown := AShutdown;
  FCreateFrameSource := ACreateFrameSource;
  FWriteRenderFunctions := AWriteRenderFunctions;
end;

procedure TEngineParity.AttachCommandLine(const ACommandLine: ICommandLine);
begin
  FCommandLine := ACommandLine;
end;

procedure TEngineParity.AttachRandom(const ARandom: IGameRandom);
begin
  FRandom := ARandom;
end;

destructor TEngineParity.Destroy;
begin
  FStateSource.Free;
  FFrameWriter.Free;
  inherited Destroy;
end;

procedure TEngineParity.AttachClock(AClock: TParitySwitchClock);
begin
  FClock := AClock;
end;

function TEngineParity.IsActive: Boolean;
begin
  if not FResolved then
    Resolve;
  Result := FActive;
end;

procedure TEngineParity.Resolve;
var
  LArguments: TArray<string>;
  LIndex: Integer;
  LEnvironment: string;
begin
  // until the arguments are attached the command line is empty: ask again later
  if not Assigned(FCommandLine) or (FCommandLine.Count = 0) then
    Exit;
  FResolved := True;
  SetLength(LArguments, FCommandLine.Count);
  for LIndex := 0 to FCommandLine.Count - 1 do
    LArguments[LIndex] := FCommandLine[LIndex];
  try
    FOptions := TParityOptionsParser.Parse(LArguments);
    // The frame to dump may come from the environment (DDPARITY_FRAMEDUMP = tic;file) instead of the command
    // line, and only when the other options are there: the renderer reads now and then a byte out of a buffer,
    // what it finds depends on where the blocks of memory are, and that changes with the length of the command
    // line. So a frame is dumped by the very run whose hash is in the golden file
    LEnvironment := GetEnvironmentVariable('DDPARITY_FRAMEDUMP');
    if FOptions.IsActive and (FOptions.FrameDumpTic < 0) and (Pos(';', LEnvironment) > 1) then
    begin
      FOptions.FrameDumpTic := StrToIntDef(Copy(LEnvironment, 1, Pos(';', LEnvironment) - 1), -1);
      FOptions.FrameDumpFile := Copy(LEnvironment, Pos(';', LEnvironment) + 1, MaxInt);
    end;
    // DDPARITY_RENDERFUNCTIONS = file: after the first tic the drawing functions that every detail level gives are
    // written to the file and the program ends (Tools\Verifica\247\Confronta-Funzioni.ps1); inert without it
    if FOptions.IsActive and Assigned(FWriteRenderFunctions) then
      FRenderFunctionsFile := GetEnvironmentVariable('DDPARITY_RENDERFUNCTIONS');
    if FOptions.IsActive then
      Activate;
  except
    on E: EParityException do
    begin
      FActive := False;
      FShutdown.Fail(E.Message);
    end;
  end;
end;

procedure TEngineParity.Activate;
var
  LSink: IParityStateSink;
begin
  // memory the engine reads without having written it must be the same in every run
  TParityMemoryZeroing.Install;
  if FOptions.StateHashFile <> '' then
  begin
    FStateLog := TParityFactory.CreateFileLog(FOptions.StateHashFile);
    FStateLog.WriteLine('# paritystate v1');
    LSink := TParityFactory.CreateStateWriter(FStateLog, FOptions.StateDetail, FOptions.StateDetailFirstTic,
      FOptions.StateDetailLastTic);
    FStateSource := TEngineParityStateSource.Create(LSink, FRandom);
  end;
  FFrameSource := FCreateFrameSource();
  if FOptions.FrameHashFile <> '' then
  begin
    FFrameLog := TParityFactory.CreateFileLog(FOptions.FrameHashFile);
    FFrameLog.WriteLine('# parityframe v1');
    FFrameWriter := TParityFactory.CreateFrameWriter(FFrameLog);
  end;
  if FOptions.AutoDemo then
    FPilot := TParityFactory.CreatePilot(FOptions)
  else if FOptions.AutoScriptFile <> '' then
    FPilot := TParityFactory.CreateScriptPilot(FOptions.AutoScriptFile,
      TParityFactory.CreateFileLog(FOptions.AutoScriptFile + SScriptReportExtension));
  FActive := True;
  TEngineParityCalls.parity_hooks := Self;
end;

procedure TEngineParity.WriteSaveLayouts;
var
  LLog: IParityLog;
  LLine: string;
begin
  // the 32 and the 64 bit programs must write the same lines (issue #40)
  FLayoutsWritten := True;
  LLog := TParityFactory.CreateFileLog(FOptions.SaveLayoutsFile);
  for LLine in TSerializer.P_SaveRecords.DescribeAll do
    LLog.WriteLine(LLine);
  LLog.Flush;
end;

procedure TEngineParity.AfterTick;
begin
  if (FOptions.SaveLayoutsFile <> '') and not FLayoutsWritten then
    WriteSaveLayouts;
  if (FRenderFunctionsFile <> '') and not FRenderFunctionsDone then
  begin
    FRenderFunctionsDone := True;
    FWriteRenderFunctions(FRenderFunctionsFile);
    Flush;
    TSystemRoutines.I_Quit;
  end;
  if Assigned(FStateSource) then
    FStateSource.Publish(TGameSession.GameTic);
  // -autosave: the save is done at the start of the next tic, with the state of the end of this one
  if FOptions.AutoSave and not FSaved and (TGameSession.GameTic >= FOptions.AutoSaveTic) and (TGameSession.GameState = GS_LEVEL) then
  begin
    FSaved := True;
    TGameRoutines.G_SaveGameNow(FOptions.AutoSaveSlot, 'AUTOSAVE');
  end;
  // -autoquit: a run with no pilot (a game loaded with -loadgame) ends by itself
  if (FOptions.AutoQuitTic >= 0) and (TGameSession.GameTic >= FOptions.AutoQuitTic) and not FPilotDone then
  begin
    FPilotDone := True;
    Flush;
    TSystemRoutines.I_Quit;
  end;
end;

procedure TEngineParity.DumpFrame;
var
  LPixels: Pointer;
  LWidth: Integer;
  LHeight: Integer;
  LRaw: Pointer;
  LBytesPerPixel: Integer;
  LLayout: TParityFrameLayout;
  LPaletteHash: UInt64;
  LStream: TFileStream;
begin
  LPixels := FFrameSource.ReadRgb(LWidth, LHeight);
  TParityBitmapWriter.SaveToFile(FOptions.FrameDumpFile, LWidth, LHeight, LPixels);
  // In the 8 bit modes the hash is made on the indexes of the palette, and two indexes may have the same
  // colour: the buffer that the hash reads goes in a second file (the name of the dump plus .raw), row by row
  // from the top, one byte per pixel (or four in the 32 bit modes)
  if FFrameSource.Capture(LRaw, LBytesPerPixel, LLayout, LPaletteHash) then
  begin
    LStream := TFileStream.Create(FOptions.FrameDumpFile + '.raw', fmCreate);
    try
      LStream.WriteBuffer(LRaw^, LLayout.Width * LLayout.Height * LBytesPerPixel);
    finally
      LStream.Free;
    end;
  end;
  FDumped := True;
end;

procedure TEngineParity.AfterFrame;
var
  LPixels: Pointer;
  LBytesPerPixel: Integer;
  LLayout: TParityFrameLayout;
  LPaletteHash: UInt64;
  LShot: Integer;
  LWidth: Integer;
  LHeight: Integer;
begin
  if Assigned(FFrameWriter) and FFrameSource.Capture(LPixels, LBytesPerPixel, LLayout, LPaletteHash) then
    FFrameWriter.WriteFrame(TGameSession.GameTic, LLayout, LPixels, LBytesPerPixel, LPaletteHash);
  // the step "shot" of a script: this frame, beside the script (the menus stop the tics of the game,
  // so -framedump cannot ask for them)
  if Assigned(FPilot) and (FOptions.AutoScriptFile <> '') then
  begin
    LShot := TEngineParityPilotCommand.TakePendingShot;
    if LShot > 0 then
    begin
      LPixels := FFrameSource.ReadRgb(LWidth, LHeight);
      TParityBitmapWriter.SaveToFile(Format('%s.%d.bmp', [FOptions.AutoScriptFile, LShot]), LWidth, LHeight,
        LPixels);
    end;
  end;
  if (FOptions.FrameDumpTic >= 0) and not FDumped and (TGameSession.GameTic >= FOptions.FrameDumpTic) then
    DumpFrame;
  // the end of a frame is the time that goes by
  if Assigned(FClock) then
    FClock.AdvanceFrame;
end;

procedure TEngineParity.BuildTicCmd(ACommand: Pticcmd_t);
begin
  if not Assigned(FPilot) then
    Exit;
  if TEngineParityPilotCommand.Apply(FPilot, ACommand, TGameSession.GameTic) then
    Exit;
  if FPilotDone then
    Exit;
  // the tics asked for are done: a recorded demo is closed (it is written and the game ends), else the game ends
  FPilotDone := True;
  Flush;
  if TGameSession.DemoRecording then
    G_CheckDemoStatus
  else
    TSystemRoutines.I_Quit;
end;

procedure TEngineParity.Flush;
begin
  if Assigned(FStateLog) then
    FStateLog.Flush;
  if Assigned(FFrameLog) then
    FFrameLog.Flush;
end;

end.
