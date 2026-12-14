//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  System specific interface stuff.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit i_system;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Net.Intf,
  DelphiDoom.Engine.Configuration.Intf,
  d_delphi,
  d_ticcmd,
  DelphiDoom.Logging.Intf,
  DelphiDoom.Clock.Intf,
  DelphiDoom.Video.Intf,
  DelphiDoom.Input.Intf,
  DelphiDoom.Platform.Intf,
  DelphiDoom.EngineSystem.Intf;

//==============================================================================
//
// I_GetTime
//
//==============================================================================
function I_GetTime: integer;

//==============================================================================
//
// I_GetFracTime
//
//==============================================================================
function I_GetFracTime: integer;

//==============================================================================
//
// I_BaseTiccmd202
//
//==============================================================================

//==============================================================================
//
// I_Quit
//
//  Called by M_Responder when quit is selected.
//  Clean exit, displays sell blurb.
//
//==============================================================================
procedure I_Quit;

//==============================================================================
//
// I_FlashCachedOutput
//
//==============================================================================
procedure I_FlashCachedOutput;

//==============================================================================
//
// I_ConfigureClock
// Gives the unit the clock behind I_GetTime and the waits. The composition root calls it
//
//==============================================================================
procedure I_ConfigureClock(const AClock: IClock);

//==============================================================================
//
// I_ConfigureVideo
// Gives the units of the video (software and OpenGL) the services that do not depend on the
// graphics API: the palette, the limit of the window, the memory stall hack.
// The composition root calls it
//
//==============================================================================
procedure I_ConfigureVideo(const AServices: IVideoServices);

//==============================================================================
//
// I_Error
//
//==============================================================================
procedure I_Error(const AError: string; const AArgs: array of const); overload;

//==============================================================================
//
// I_Error
//
//==============================================================================
procedure I_Error(const AError: string); overload;

//==============================================================================
//
// I_DevError
//
//==============================================================================
procedure I_DevError(const AError: string; const AArgs: array of const); overload;

//==============================================================================
//
// I_DevError
//
//==============================================================================
procedure I_DevError(const AError: string); overload;

//==============================================================================
//
// I_Warning
//
//==============================================================================
procedure I_Warning(const AWarning: string; const AArgs: array of const); overload;

//==============================================================================
//
// I_Warning
//
//==============================================================================
procedure I_Warning(const AWarning: string); overload;

//==============================================================================
//
// I_DevWarning
//
//==============================================================================
procedure I_DevWarning(const AError: string; const AArgs: array of const); overload;

//==============================================================================
//
// I_DevWarning
//
//==============================================================================
procedure I_DevWarning(const AError: string); overload;

//==============================================================================
//
// I_GameFinished
//
//==============================================================================
function I_GameFinished: boolean;

var
  zonesize: integer;
  InBackground: boolean = true;

//==============================================================================
//
// I_BeginDiskBusy
//
//==============================================================================
procedure I_BeginDiskBusy;

//==============================================================================
//
// I_IsCDRomDrive
//
//==============================================================================
function I_IsCDRomDrive(const ADrive: char = #0): boolean;

//==============================================================================
//
// I_GetExeImageSize
//
//==============================================================================
function I_GetExeImageSize(const AFileName: string = ''): LongWord;

//==============================================================================
//
// I_VersionBuilt
//
//==============================================================================
function I_VersionBuilt(const AFileName: string = ''): string;

//==============================================================================
//
// I_DetectCPU
//
//==============================================================================
procedure I_DetectCPU;

//==============================================================================
//
// I_GetNumCPUs
//
//==============================================================================
function I_GetNumCPUs: integer;

type
  process_t = function(p: pointer): LongInt; stdcall; // stile-ok: S06 nome storico condiviso con il progetto originale

//==============================================================================
//
// I_CreateProcess
//
//==============================================================================

//==============================================================================
//
// I_WaitForProcess
//
//==============================================================================

//==============================================================================
//
// I_GoToWebPage
//
//==============================================================================
procedure I_GoToWebPage(const ACommand: string);

type
  osplatform_t = (os_unknown, os_Win95, os_WinNT4, os_Win2k); // stile-ok: S06 nome storico

var
  safemode: boolean = false;
  usemmx: boolean = true;
  usemultithread: boolean;
  criticalcpupriority: boolean;
  win_vista_or_newer: boolean = true;

//==============================================================================
//
// I_ScreenWidth
//
//==============================================================================
function I_ScreenWidth: integer;

//==============================================================================
//
// I_ScreenHeight
//
//==============================================================================
function I_ScreenHeight: integer;

//==============================================================================
//
// I_SetDPIAwareness
//
//==============================================================================
function I_SetDPIAwareness: boolean;

//==============================================================================
//
// I_GetWindowDPI
//
//==============================================================================
function I_GetWindowDPI(const AHandle: THandle): integer;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TSystemRoutines = class sealed // stile-ok: S05 process_t e osplatform_t sono alias
  public
    class var
      mb_used: integer;
      in_i_error: boolean;
      osplatform: osplatform_t;
      isdiskbusy: boolean;
  strict private
    class procedure I_CmdUseMMX(const AParm: string = ''); static;
    class function I_PlatformServices: IPlatformServices; static;

  public
    /// <summary>Starts the sound, the music and the input devices</summary>
    class procedure I_Init; static;

    /// <summary>Gives the poller of the input (composition root)</summary>
    class procedure I_ConfigureInput(const APoller: IInputPoller); static;

    /// <summary>The seconds of the clock of the engine</summary>
    class function I_GetSysTime: extended; static;

    /// <summary>The time in tics</summary>
    class function I_GetTime: integer; static;

    /// <summary>The time in fractions of a tic (16.16)</summary>
    class function I_GetFracTime: integer; static;

    /// <summary>Work done before the tics of a frame</summary>
    class procedure I_StartFrame; static;

    /// <summary>Work done before each tic</summary>
    class procedure I_StartTic; static;

    /// <summary>The empty ticcmd that the game loop modifies</summary>
    class function I_BaseTiccmd: Pticcmd_t; static;

    /// <summary>Asks the main window to close</summary>
    class procedure I_Quit; static;

    /// <summary>Repaints the desktop; the shut down sequence does not call it</summary>
    class procedure I_RestoreDesktop; static;

    /// <summary>Runs the shut down sequence and ends the process</summary>
    class procedure I_Destroy(const ACode: integer); static;

    /// <summary>Saves the buffer of the standard output</summary>
    class procedure I_FlashCachedOutput; static;

    /// <summary>Gives the log of warnings and errors (composition root)</summary>
    class procedure I_ConfigureLog(const ALog: ILog); static;

    /// <summary>Gives the clock of the engine (composition root)</summary>
    class procedure I_ConfigureClock(const AClock: IClock); static;

    /// <summary>Gives the services of the video (composition root)</summary>
    class procedure I_ConfigureVideo(const AServices: IVideoServices); static;

    /// <summary>The services of the video</summary>
    class function I_VideoServices: IVideoServices; static;

    /// <summary>Fatal error with a formatted message</summary>
    class procedure I_Error(const AError: string; const AArgs: array of const); overload; static;

    /// <summary>Fatal error</summary>
    class procedure I_Error(const AError: string); overload; static;

    /// <summary>Warning with -devparm, fatal error without</summary>
    class procedure I_DevError(const AError: string; const AArgs: array of const); overload; static;

    /// <summary>Warning with -devparm, fatal error without</summary>
    class procedure I_DevError(const AError: string); overload; static;

    /// <summary>Warning with a formatted message</summary>
    class procedure I_Warning(const AWarning: string; const AArgs: array of const); overload; static;

    /// <summary>Warning</summary>
    class procedure I_Warning(const AWarning: string); overload; static;

    /// <summary>Warning shown only with -devparm</summary>
    class procedure I_DevWarning(const AError: string; const AArgs: array of const); overload; static;

    /// <summary>Warning shown only with -devparm</summary>
    class procedure I_DevWarning(const AError: string); overload; static;

    /// <summary>True when the engine is shutting down</summary>
    class function I_GameFinished: boolean; static;

    /// <summary>Dispatches the pending messages of Windows</summary>
    class procedure I_ProcessWindows; static;

    /// <summary>Waits for the given number of tics of the screen</summary>
    class procedure I_WaitVBL(const ACount: integer); static;

    /// <summary>Marks the disk as busy</summary>
    class procedure I_BeginDiskBusy; static;

    /// <summary>True when the drive (or the drive of the program) is a CD-ROM</summary>
    class function I_IsCDRomDrive(const ADrive: char = #0): boolean; static;

    /// <summary>Size of the image of an executable; empty name: this program</summary>
    class function I_GetExeImageSize(const AFileName: string = ''): LongWord; static;

    /// <summary>Version of an executable; empty name: this program</summary>
    class function I_VersionBuilt(const AFileName: string = ''): string; static;

    /// <summary>True when the folder exists</summary>
    class function I_DirectoryExists(const AName: string): Boolean; static;

    /// <summary>Raises the priority of the process</summary>
    class procedure I_SetCriticalCPUPriority; static;

    /// <summary>Restores the priority of the process</summary>
    class procedure I_SetNormalCPUPriority; static;

    /// <summary>Detects the operating system</summary>
    class procedure I_DetectOS; static;

    /// <summary>Detects the processor</summary>
    class procedure I_DetectCPU; static;

    /// <summary>Number of processors found by I_DetectCPU</summary>
    class function I_GetNumCPUs: integer; static;

    /// <summary>Opens a web page with the default browser</summary>
    class procedure I_GoToWebPage(const ACommand: string); static;

    /// <summary>Width of the screen</summary>
    class function I_ScreenWidth: integer; static;

    /// <summary>Height of the screen</summary>
    class function I_ScreenHeight: integer; static;

    /// <summary>Declares the process aware of the DPI</summary>
    class function I_SetDPIAwareness: boolean; static;

    /// <summary>DPI of a window</summary>
    class function I_GetWindowDPI(const AHandle: THandle): integer; static;

    /// <summary>Milliseconds since the start of Windows</summary>
    class function I_GetTickCount: LongWord; static;

    /// <summary>Gives the services about the machine (composition root)</summary>
    class procedure I_ConfigurePlatform(const AServices: IPlatformServices); static;

    /// <summary>Gives the network (composition root)</summary>
    class procedure I_ConfigureNetGame(const ANetGame: IEngineNetGame); static;

    /// <summary>Gives the defaults (composition root)</summary>
    class procedure I_ConfigureDefaults(const ADefaults: IEngineDefaults); static;

    /// <summary>Gives the shut down sequence (composition root)</summary>
    class procedure I_ConfigureShutdown(const ASequence: IShutdownSequence); static;

    /// <summary>Gives the handler of the fatal errors (composition root)</summary>
    class procedure I_ConfigureFatalError(const AHandler: IFatalErrorHandler); static;
  end;

implementation

uses
  DelphiDoom.Console.Numbers,
  DelphiDoom.Platform.Types,
  DelphiDoom.EngineSystem.Types,
  DelphiDoom.EngineSystem.MachineProfileBuilder,
{$IFDEF FPC}
  d_fpc,
{$ENDIF}
  c_cmds,
  Windows,
  Messages,
  doomdef,
  m_misc,
  m_fixed,
  s_sound,
  i_io,
  DelphiDoom.Input.Types,
  i_mainwindow,
  d_main,
  m_base;

var
  // given by the composition root; they can be missing when an error stops the start
  // before ComposeEngine is done: I_Destroy then skips them, as the old code did
  i_netgame_ref: IEngineNetGame = nil;
  i_defaults_ref: IEngineDefaults = nil;
  // the shutdown and the handler of the fatal errors (IdTech1\EngineSystem)
  system_shutdown: IShutdownSequence = nil;
  system_fatalerror: IFatalErrorHandler = nil;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TSystemData = class sealed
  public
    class var
      finished: boolean;
      emptycmd: ticcmd_t;
      emptycmd202: ticcmd_t202;
      numcpus: Integer;
  end;

var
  // given by the composition root (I_ConfigureInput)
  system_input: IInputPoller = nil;

var
  // given by the composition root (I_ConfigureClock)
  engine_clock: IClock = nil;

var
  // given by the composition root (I_ConfigureVideo)
  engine_video: IVideoServices = nil;

var
  // given by the composition root (I_ConfigureLog)
  engine_log: ILog = nil;

var
  // given by the composition root (I_ConfigurePlatform)
  engine_platform: IPlatformServices = nil;

type
  shellexecute_t = function (hWnd: HWND; Operation, FileName, Parameters,
    Directory: PChar; ShowCmd: Integer): HINST; stdcall; // stile-ok: S06 nome storico

function I_GetTime: integer;
begin
  Result := TSystemRoutines.I_GetTime;
end;

function I_GetFracTime: integer;
begin
  Result := TSystemRoutines.I_GetFracTime;
end;

procedure I_Quit;
begin
  TSystemRoutines.I_Quit;
end;

procedure I_FlashCachedOutput;
begin
  TSystemRoutines.I_FlashCachedOutput;
end;

procedure I_ConfigureClock(const AClock: IClock);
begin
  TSystemRoutines.I_ConfigureClock(AClock);
end;

procedure I_ConfigureVideo(const AServices: IVideoServices);
begin
  TSystemRoutines.I_ConfigureVideo(AServices);
end;

procedure I_Error(const AError: string; const AArgs: array of const);
begin
  TSystemRoutines.I_Error(AError, AArgs);
end;

procedure I_Error(const AError: string);
begin
  TSystemRoutines.I_Error(AError);
end;

procedure I_DevError(const AError: string; const AArgs: array of const);
begin
  TSystemRoutines.I_DevError(AError, AArgs);
end;

procedure I_DevError(const AError: string);
begin
  TSystemRoutines.I_DevError(AError);
end;

procedure I_Warning(const AWarning: string; const AArgs: array of const);
begin
  TSystemRoutines.I_Warning(AWarning, AArgs);
end;

procedure I_Warning(const AWarning: string);
begin
  TSystemRoutines.I_Warning(AWarning);
end;

procedure I_DevWarning(const AError: string; const AArgs: array of const);
begin
  TSystemRoutines.I_DevWarning(AError, AArgs);
end;

procedure I_DevWarning(const AError: string);
begin
  TSystemRoutines.I_DevWarning(AError);
end;

function I_GameFinished: boolean;
begin
  Result := TSystemRoutines.I_GameFinished;
end;

procedure I_BeginDiskBusy;
begin
  TSystemRoutines.I_BeginDiskBusy;
end;

function I_IsCDRomDrive(const ADrive: char): boolean;
begin
  Result := TSystemRoutines.I_IsCDRomDrive(ADrive);
end;

function I_GetExeImageSize(const AFileName: string): LongWord;
begin
  Result := TSystemRoutines.I_GetExeImageSize(AFileName);
end;

function I_VersionBuilt(const AFileName: string): string;
begin
  Result := TSystemRoutines.I_VersionBuilt(AFileName);
end;

procedure I_DetectCPU;
begin
  TSystemRoutines.I_DetectCPU;
end;

function I_GetNumCPUs: integer;
begin
  Result := TSystemRoutines.I_GetNumCPUs;
end;

procedure I_GoToWebPage(const ACommand: string);
begin
  TSystemRoutines.I_GoToWebPage(ACommand);
end;

function I_ScreenWidth: integer;
begin
  Result := TSystemRoutines.I_ScreenWidth;
end;

function I_ScreenHeight: integer;
begin
  Result := TSystemRoutines.I_ScreenHeight;
end;

function I_SetDPIAwareness: boolean;
begin
  Result := TSystemRoutines.I_SetDPIAwareness;
end;

function I_GetWindowDPI(const AHandle: THandle): integer;
begin
  Result := TSystemRoutines.I_GetWindowDPI(AHandle);
end;

//==============================================================================
//
// I_ConfigureNetGame
//
//==============================================================================
class procedure TSystemRoutines.I_ConfigureNetGame(const ANetGame: IEngineNetGame);
begin
  i_netgame_ref := ANetGame;
end;

//==============================================================================
//
// I_ConfigureDefaults
//
//==============================================================================
class procedure TSystemRoutines.I_ConfigureDefaults(const ADefaults: IEngineDefaults);
begin
  i_defaults_ref := ADefaults;
end;

//==============================================================================
//
// I_ConfigureShutdown
//
//==============================================================================
class procedure TSystemRoutines.I_ConfigureShutdown(const ASequence: IShutdownSequence);
begin
  system_shutdown := ASequence;
end;

//==============================================================================
//
// I_ConfigureFatalError
//
//==============================================================================
class procedure TSystemRoutines.I_ConfigureFatalError(const AHandler: IFatalErrorHandler);
begin
  system_fatalerror := AHandler;
end;

//==============================================================================
//
// I_GameFinished
//
//==============================================================================
class function TSystemRoutines.I_GameFinished: boolean;
begin
  Result := TSystemData.finished or (Assigned(system_shutdown) and system_shutdown.IsFinished);
end;

//==============================================================================
//
// I_ConfigureInput
//
//==============================================================================
class procedure TSystemRoutines.I_ConfigureInput(const APoller: IInputPoller);
begin
  system_input := APoller;
end;

//==============================================================================
//
// I_StartFrame
//
//==============================================================================
class procedure TSystemRoutines.I_StartFrame;
begin
  I_ProcessWindows;
  TSoundRoutines.S_ProcessMusic;
  // the poller reads nothing before I_Init
  if Assigned(system_input) then
    system_input.Process;
end;

//==============================================================================
//
// I_StartTic
//
//==============================================================================
class procedure TSystemRoutines.I_StartTic;
begin
  if not InBackground then              // JVAL ?
    if Assigned(system_input) then      // JVAL ?
      system_input.Process;
end;

//==============================================================================
//
// I_BaseTiccmd
//
//==============================================================================
class function TSystemRoutines.I_BaseTiccmd: Pticcmd_t;
begin
  Result := @TSystemData.emptycmd;
end;

//==============================================================================
//
// I_ConfigureClock
//
//==============================================================================
class procedure TSystemRoutines.I_ConfigureClock(const AClock: IClock);
begin
  engine_clock := AClock;
end;

//==============================================================================
//
// I_ConfigureVideo
//
//==============================================================================
class procedure TSystemRoutines.I_ConfigureVideo(const AServices: IVideoServices);
begin
  engine_video := AServices;
end;

//==============================================================================
//
// I_VideoServices
//
//==============================================================================
class function TSystemRoutines.I_VideoServices: IVideoServices;
begin
  Result := engine_video;
end;

//==============================================================================
//
// I_GetSysTime
//
//==============================================================================
class function TSystemRoutines.I_GetSysTime: extended;
begin
  Result := engine_clock.Seconds;
end;

//==============================================================================
//
// I_GetTime
// returns time in 1/70th second tics
//
//==============================================================================
class function TSystemRoutines.I_GetTime: integer;
begin
  Result := engine_clock.Steps(TICRATE);
end;

//==============================================================================
//
// I_GetFracTime
//
//==============================================================================
class function TSystemRoutines.I_GetFracTime: integer;
begin
  Result := engine_clock.ScaledSteps(TICRATE, FRACUNIT);
end;

//==============================================================================
//
// I_CmdUseMMX
//
//==============================================================================
class procedure TSystemRoutines.I_CmdUseMMX(const AParm: string);
var
  LNewUseMmx: boolean;
begin
  if AParm = '' then
  begin
    printf('Current setting: usemmx = %s.'#13#10, [truefalseStrings[usemmx]]);
    Exit;
  end;

  LNewUseMmx := TConsoleNumbers.EvaluateBoolean(AParm, usemmx);
  if usemmx <> LNewUseMmx then
  begin
    usemmx := LNewUseMmx;
    if usemmx then
      I_DetectCPU
    else
    begin
      TDelphiRoutines.mmxmachine := 0;
      TDelphiRoutines.AMD3DNowMachine := 0;
    end;
  end;
  I_CmdUseMMX;
end;

//==============================================================================
//
// I_Init
//
//==============================================================================
class procedure TSystemRoutines.I_Init;
begin
  printf('I_DetectOS: Detecting operating system.'#13#10);
  I_DetectOS;
  printf('I_InitSound: Initializing the sound output.'#13#10);
  TSoundRoutines.S_InitSoundDevice;
  printf('I_InitMusic: Initializing music.'#13#10);
  TSoundRoutines.S_InitMusicDevice;
  printf('I_InitInput: Initializing Input Devices.'#13#10);
  if not Assigned(system_input) then
    I_Error('I_InitInput(): the input was not configured');
  try
    system_input.Initialize;
  except
    on E: EInputDeviceException do
      I_Error('%s', [E.Message]);
  end;

  C_AddCmd('usemmx, mmx', @TSystemRoutines.I_CmdUseMMX);
end;

//==============================================================================
//
// I_Quit
//
//==============================================================================
class procedure TSystemRoutines.I_Quit;
begin
  PostMessage(TGameWindowRoutines.hMainWnd, WM_DESTROY, 0, 0);
end;

//==============================================================================
//
// I_RestoreDesktop
//
//==============================================================================
class procedure TSystemRoutines.I_RestoreDesktop;
begin
  InvalidateRect(0, nil, true);
end;

//==============================================================================
//
// I_Destroy
//
//==============================================================================
class procedure TSystemRoutines.I_Destroy(const ACode: integer);
begin
  // the sequence of IdTech1\EngineSystem writes what it does and ends the process; without it (an error
  // before ComposeEngine) there is nothing to shut down
  TSystemData.finished := true;
  if Assigned(system_shutdown) then
    system_shutdown.Run(ACode);
  Halt(ACode);
end;

//==============================================================================
//
// I_FlashCachedOutput
//
//==============================================================================
class procedure TSystemRoutines.I_FlashCachedOutput;
begin
  if Assigned(TIoRoutines.stdoutbuffer) then
    TIoRoutines.stdoutbuffer.SaveToFile(
{$IFDEF OPENGL}'GL' +
{$ENDIF}_GAME + '_stdout.cachedbuffer.txt');
end;

//==============================================================================
//
// I_ConfigureLog
//
//==============================================================================
class procedure TSystemRoutines.I_ConfigureLog(const ALog: ILog);
begin
  engine_log := ALog;
end;

//==============================================================================
//
// I_Error
//
//==============================================================================
class procedure TSystemRoutines.I_Error(const AError: string; const AArgs: array of const);
var
  LMessage: string;
begin
// JVAL: Avoid recursive calls
  if TSystemRoutines.in_i_error then
    Exit;

  sprintf(LMessage, AError, AArgs);

  // the order of the steps is TFatalErrorHandler of IdTech1\EngineSystem; without it (an error before
  // ComposeEngine) the message goes to the output and the game stops
  if Assigned(system_fatalerror) then
    system_fatalerror.Handle(LMessage)
  else
  begin
    TSystemRoutines.in_i_error := true;
    printf('I_Error: ' + LMessage + #13#10);
    I_Destroy(1);
  end;
end;

//==============================================================================
//
// I_Error
//
//==============================================================================
class procedure TSystemRoutines.I_Error(const AError: string);
begin
  I_Error(AError, []);
end;

//==============================================================================
//
// I_DevError
//
//==============================================================================
class procedure TSystemRoutines.I_DevError(const AError: string; const AArgs: array of const);
begin
  if TMainRoutines.devparm then
    I_Warning(AError, AArgs)
  else
    I_Error(AError + #13#10#13#10'Specify -devparm from the command line if you want this error to be ignored', AArgs);
end;

//==============================================================================
//
// I_DevError
//
//==============================================================================
class procedure TSystemRoutines.I_DevError(const AError: string);
begin
  I_DevError(AError, []);
end;

//==============================================================================
//
// I_Warning
//
//==============================================================================
class procedure TSystemRoutines.I_Warning(const AWarning: string; const AArgs: array of const);
var
  LMessage: string;
begin
  sprintf(LMessage, AWarning, AArgs);
  I_Warning(LMessage);
end;

//==============================================================================
//
// I_Warning
//
//==============================================================================
class procedure TSystemRoutines.I_Warning(const AWarning: string);
begin
  if Assigned(engine_log) then
    engine_log.Warning(AWarning)
  else
    printf('I_Warning: ' + AWarning);
end;

//==============================================================================
//
// I_DevWarning
//
//==============================================================================
class procedure TSystemRoutines.I_DevWarning(const AError: string; const AArgs: array of const);
begin
  if TMainRoutines.devparm then
    I_Warning(AError, AArgs);
end;

//==============================================================================
//
// I_DevWarning
//
//==============================================================================
class procedure TSystemRoutines.I_DevWarning(const AError: string);
begin
  if TMainRoutines.devparm then
    I_Warning(AError);
end;

//==============================================================================
//
// I_ProcessWindows
//
//==============================================================================
class procedure TSystemRoutines.I_ProcessWindows;
var
  LMessage: TMsg;
begin
  while PeekMessage(LMessage, 0, 0, 0, PM_REMOVE) do
  begin
    if LMessage.message <> WM_QUIT then
    begin
      TranslateMessage(LMessage);
      DispatchMessage(LMessage);
    end;
  end;
end;

//==============================================================================
//
// I_WaitVBL
// Wait for vertical retrace or pause a bit.
//
//==============================================================================
class procedure TSystemRoutines.I_WaitVBL(const ACount: integer);
begin
  engine_clock.Wait(ACount);
end;

//==============================================================================
//
// I_BeginDiskBusy
//
//==============================================================================
class procedure TSystemRoutines.I_BeginDiskBusy;
begin
  TSystemRoutines.isdiskbusy := true;
end;

//==============================================================================
//
// I_ConfigurePlatform
//
//==============================================================================
class procedure TSystemRoutines.I_ConfigurePlatform(const AServices: IPlatformServices);
begin
  engine_platform := AServices;
end;

//==============================================================================
//
// I_PlatformServices
//
//==============================================================================
class function TSystemRoutines.I_PlatformServices: IPlatformServices;
begin
  if not Assigned(engine_platform) then
    I_Error('The services of the platform were not configured (I_ConfigurePlatform)');
  Result := engine_platform;
end;

//==============================================================================
//
// I_IsCDRomDrive
//
//==============================================================================
class function TSystemRoutines.I_IsCDRomDrive(const ADrive: char): boolean;
begin
  if ADrive = #0 then
    Result := I_PlatformServices.Drives.IsProgramOnCdRom(ParamStr(0))
  else
    Result := I_PlatformServices.Drives.IsCdRomDrive(ADrive);
end;

//==============================================================================
//
// I_GetExeImageSize
//
//==============================================================================
class function TSystemRoutines.I_GetExeImageSize(const AFileName: string): LongWord;
var
  LFileName: string;
begin
  LFileName := AFileName;
  if LFileName = '' then
    LFileName := ParamStr(0);
  Result := I_PlatformServices.Executable.ImageSize(LFileName);
end;

//==============================================================================
//
// I_VersionBuilt
//
//==============================================================================
class function TSystemRoutines.I_VersionBuilt(const AFileName: string): string;
var
  LFileName: string;
begin
  LFileName := AFileName;
  if LFileName = '' then
    LFileName := ParamStr(0);
  Result := I_PlatformServices.Executable.FileVersion(LFileName);
end;

//==============================================================================
//
// I_DirectoryExists
//
//==============================================================================
class function TSystemRoutines.I_DirectoryExists(const AName: string): Boolean;
var
  LCode: Integer;
begin
  LCode := GetFileAttributes(PChar(AName));
  Result := (LCode <> -1) and (FILE_ATTRIBUTE_DIRECTORY and LCode <> 0);
end;

//==============================================================================
//
// I_SetCriticalCPUPriority
//
//==============================================================================
class procedure TSystemRoutines.I_SetCriticalCPUPriority;
begin
  I_PlatformServices.Priority.RaiseToCritical;
end;

//==============================================================================
//
// I_SetNormalCPUPriority
//
//==============================================================================
class procedure TSystemRoutines.I_SetNormalCPUPriority;
begin
  I_PlatformServices.Priority.Restore;
end;

//==============================================================================
//
// I_DetectOS
//
//==============================================================================
class procedure TSystemRoutines.I_DetectOS;
var
  LDescription: TOperatingSystemDescription;
  LIndex: integer;
begin
  LDescription := I_PlatformServices.OperatingSystem.Describe;
  case LDescription.Kind of
    oskWindows95: TSystemRoutines.osplatform := os_Win95;
    oskWindowsNT4: TSystemRoutines.osplatform := os_WinNT4;
    oskWindows2000: TSystemRoutines.osplatform := os_Win2k;
  else
    TSystemRoutines.osplatform := os_unknown;
  end;
  win_vista_or_newer := LDescription.IsVistaOrNewer;
  for LIndex := 0 to Length(LDescription.Lines) - 1 do
    printf('%s'#13#10, [LDescription.Lines[LIndex]]);
end;

//==============================================================================
//
// I_DetectCPU
//
//==============================================================================
class procedure TSystemRoutines.I_DetectCPU;
var
  LProfile: TMachineProfile;
  LIndex: integer;
begin
  LProfile := TMachineProfileBuilder.Detect(I_PlatformServices.Cpu,
    (not Assigned(i_defaults_ref)) or i_defaults_ref.ConfigNotFound, usemultithread);
  if LProfile.HasMmx then
    TDelphiRoutines.mmxMachine := 1
  else
    TDelphiRoutines.mmxMachine := 0;
  if LProfile.Has3DNow then
    TDelphiRoutines.AMD3DNowMachine := 1
  else
    TDelphiRoutines.AMD3DNowMachine := 0;
  TSystemData.numcpus := LProfile.ProcessorCount;
  usemultithread := LProfile.UseMultithread;
  for LIndex := 0 to Length(LProfile.Lines) - 1 do
    printf('%s', [LProfile.Lines[LIndex]]);
end;

//==============================================================================
//
// I_GetNumCPUs
//
//==============================================================================
class function TSystemRoutines.I_GetNumCPUs: integer;
begin
  Result := TSystemData.numcpus;
end;

//==============================================================================
//
// I_GoToWebPage
//
// JVAL:
//  Dynamically get ShellExecute function to avoid malicius detection of
//  some antivirus programs
//
//==============================================================================
class procedure TSystemRoutines.I_GoToWebPage(const ACommand: string);
var
  LShellExecute: shellexecute_t;
  LLibrary: THandle;
begin
  LLibrary := LoadLibrary('shell32');
  LShellExecute := GetProcAddress(LLibrary, 'ShellExecuteW');
  LShellExecute(0, 'open', PChar(ACommand), nil, nil, SW_SHOWNORMAL);
  FreeLibrary(LLibrary);
end;

//==============================================================================
//
// I_ScreenWidth
//
//==============================================================================
class function TSystemRoutines.I_ScreenWidth: integer;
begin
  Result := GetSystemMetrics(SM_CXSCREEN);
end;

//==============================================================================
//
// I_ScreenHeight
//
//==============================================================================
class function TSystemRoutines.I_ScreenHeight: integer;
begin
  Result := GetSystemMetrics(SM_CYSCREEN);
end;

//==============================================================================
//
// I_SetDPIAwareness
//
//==============================================================================
class function TSystemRoutines.I_SetDPIAwareness: boolean;
begin
  Result := I_PlatformServices.Dpi.SetAwareness;
end;

//==============================================================================
//
// I_GetWindowDPI
//
//==============================================================================
class function TSystemRoutines.I_GetWindowDPI(const AHandle: THandle): integer;
begin
  Result := I_PlatformServices.Dpi.WindowDpi(AHandle);
end;

//==============================================================================
//
// I_GetTickCount
//
//==============================================================================
class function TSystemRoutines.I_GetTickCount: LongWord;
begin
  Result := GetTickCount;
end;

end.
