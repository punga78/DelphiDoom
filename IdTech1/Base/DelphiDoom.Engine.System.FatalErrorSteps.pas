{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the steps of a fatal error                             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.System.FatalErrorSteps;

// What I_Error of i_system.pas did (issue #185), one step at a time. The handler of
// IdTech1\EngineSystem gives the order; the state of "an error is being handled" stays the variable in_i_error
// of i_system, which r_data reads while the engine shuts down.

interface

uses
  DelphiDoom.Logging.Intf, DelphiDoom.EngineSystem.Intf;

type
  /// <summary>The steps of I_Error on the globals and the units of the engine</summary>
  TEngineFatalErrorSteps = class(TInterfacedObject, IFatalErrorSteps)
  strict private
    FLog: ILog;
  public
    /// <summary>ALog shows the error (the error file, the message box and the output); EArgumentNilException if nil</summary>
    constructor Create(const ALog: ILog);
    /// <summary>
    ///   True when an error is already being handled (the in_i_error variable of i_system), so a second error during
    ///   shutdown does not start the sequence again.
    /// </summary>
    function IsFailing: Boolean;
    /// <summary>
    ///   Flushes the output that the startup console has cached (I_FlashCachedOutput), so the lines printed before
    ///   the error are shown.
    /// </summary>
    procedure FlashOutput;
    /// <summary>
    ///   Sets in_i_error of i_system, which the renderer data unit reads while the engine shuts down.
    /// </summary>
    procedure MarkFailing;
    /// <summary>
    ///   Closes the demo with G_CheckDemoStatus when one is being recorded, so the file is complete before the game
    ///   stops.
    /// </summary>
    procedure FinishDemo;
    /// <summary>
    ///   Shows AMessage: sets the window handle of the startup console for the dialog, then logs the error, which
    ///   goes to the error file, the message box and the output.
    /// </summary>
    procedure Report(const AMessage: string);
    /// <summary>
    ///   Ends the program with I_Destroy and exit code 1.
    /// </summary>
    procedure Terminate;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.EngineSystem.Types,
  i_system,
  i_io,
  i_startup,
{$IFDEF HEXEN}
  g_demo,
{$ENDIF}
  g_game;

{ TEngineFatalErrorSteps }

constructor TEngineFatalErrorSteps.Create(const ALog: ILog);
begin
  inherited Create;
  if not Assigned(ALog) then
    raise EArgumentNilException.CreateFmt(SNullPointerArgument, ['ALog']);
  FLog := ALog;
end;

function TEngineFatalErrorSteps.IsFailing: Boolean;
begin
  Result := TSystemRoutines.in_i_error;
end;

procedure TEngineFatalErrorSteps.FlashOutput;
begin
  TSystemRoutines.I_FlashCachedOutput;
end;

procedure TEngineFatalErrorSteps.MarkFailing;
begin
  TSystemRoutines.in_i_error := True;
end;

procedure TEngineFatalErrorSteps.FinishDemo;
begin
  if TGameSession.DemoRecording then
    G_CheckDemoStatus;
end;

procedure TEngineFatalErrorSteps.Report(const AMessage: string);
begin
  TIoRoutines.I_IOSetWindowHandle(TStartupConsoleRoutines.SUC_GetHandle);
  // the error file, the message box and the output
  FLog.Error(AMessage);
end;

procedure TEngineFatalErrorSteps.Terminate;
begin
  TSystemRoutines.I_Destroy(1);
end;

end.
