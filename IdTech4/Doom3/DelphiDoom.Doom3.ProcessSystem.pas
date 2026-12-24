{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the system calls of a console program }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.ProcessSystem;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Clock.Intf, DelphiDoom.D3Host.Intf, DelphiDoom.D3Host.Lifecycle.Intf,
  DelphiDoom.D3Host.SystemEvents.Intf, DelphiDoom.Doom3.Types;

type
  /// <summary>
  ///   The <c>Sys_*</c> functions of a program without a window: the time comes from the injected clock, the text
  ///   goes to the output, <c>Quit</c> and <c>Error</c> raise <c>ED3ProgramExit</c>. There is no network and no
  ///   preference dialog; the events of the input, when there is one, are read by <c>GenerateEvents</c>.
  /// </summary>
  TD3ProcessSystem = class(TInterfacedObject, ID3CommonSystem, ID3SystemLifecycle, ID3CommonCalendar)
  strict private
    FClock: IClock;
    FOutput: TD3OutputProc;
    FStart: Double;
    FEvents: ID3SystemEvents;
  public
    /// <summary>The time starts now; <c>AEvents</c> is the input (nil: no events)</summary>
    constructor Create(const AClock: IClock; const AOutput: TD3OutputProc; const AEvents: ID3SystemEvents = nil);
    { ID3CommonSystem }
    /// <summary><c>Sys_Milliseconds</c> since the creation</summary>
    function Milliseconds: Integer;
    /// <summary><c>Sys_Printf</c>: to the output</summary>
    procedure Printf(const AText: AnsiString);
    /// <summary>Nothing: no clipboard</summary>
    procedure SetClipboardData(const AText: AnsiString);
    /// <summary>Nothing: <c>Error</c> receives the text</summary>
    procedure SetFatalError(const AText: AnsiString);
    /// <summary><c>Sys_Quit</c>: raises <c>ED3ProgramExit</c> with 0</summary>
    procedure Quit;
    /// <summary><c>Sys_Error</c>: prints and raises <c>ED3ProgramExit</c> with 1</summary>
    procedure Error(const AText: AnsiString);
    { ID3SystemLifecycle }
    /// <summary>Nothing to start</summary>
    procedure Init;
    /// <summary>Nothing: no network</summary>
    procedure InitNetworking;
    /// <summary>False</summary>
    function AlreadyRunning: Boolean;
    /// <summary>Nothing to stop</summary>
    procedure Shutdown;
    /// <summary>Nothing: no dialog</summary>
    procedure DoPreferences;
    /// <summary><c>Sys_GenerateEvents</c>: the input reads its events (nothing without an input)</summary>
    procedure GenerateEvents;
    /// <summary>Nothing: one thread</summary>
    procedure EnterCriticalSection;
    /// <summary>Nothing: one thread</summary>
    procedure LeaveCriticalSection;
    /// <summary>True</summary>
    function FPUStackIsEmpty: Boolean;
    /// <summary>Empty</summary>
    function FPUState: AnsiString;
    /// <summary>Nothing: the memory manager of Delphi is used</summary>
    procedure EnableLeakTest(const AName: AnsiString);
    { ID3CommonCalendar }
    /// <summary>The local time as <c>asctime</c> writes it</summary>
    function CurrentTimeText: AnsiString;
  end;

implementation

const
  SQuit = 'Sys_Quit';
  SError = 'Sys_Error: %s';

constructor TD3ProcessSystem.Create(const AClock: IClock; const AOutput: TD3OutputProc;
  const AEvents: ID3SystemEvents);
begin
  inherited Create;
  FClock := AClock;
  FOutput := AOutput;
  FStart := AClock.Seconds;
  FEvents := AEvents;
end;

function TD3ProcessSystem.Milliseconds: Integer;
begin
  Result := Trunc((FClock.Seconds - FStart) * 1000);
end;

procedure TD3ProcessSystem.Printf(const AText: AnsiString);
begin
  FOutput(string(AText));
end;

procedure TD3ProcessSystem.SetClipboardData(const AText: AnsiString);
begin
end;

procedure TD3ProcessSystem.SetFatalError(const AText: AnsiString);
begin
end;

procedure TD3ProcessSystem.Quit;
begin
  raise ED3ProgramExit.Create(D3_EXIT_OK, SQuit);
end;

procedure TD3ProcessSystem.Error(const AText: AnsiString);
begin
  FOutput(Format(SError, [string(AText)]) + sLineBreak);
  raise ED3ProgramExit.Create(D3_EXIT_FAILURE, string(AText));
end;

procedure TD3ProcessSystem.Init;
begin
end;

procedure TD3ProcessSystem.InitNetworking;
begin
end;

function TD3ProcessSystem.AlreadyRunning: Boolean;
begin
  Result := False;
end;

procedure TD3ProcessSystem.Shutdown;
begin
end;

procedure TD3ProcessSystem.DoPreferences;
begin
end;

procedure TD3ProcessSystem.GenerateEvents;
begin
  if Assigned(FEvents) then
    FEvents.GenerateEvents;
end;

procedure TD3ProcessSystem.EnterCriticalSection;
begin
  // one thread only: the tics run between the frames
end;

procedure TD3ProcessSystem.LeaveCriticalSection;
begin
end;

function TD3ProcessSystem.FPUStackIsEmpty: Boolean;
begin
  Result := True;
end;

function TD3ProcessSystem.FPUState: AnsiString;
begin
  Result := '';
end;

procedure TD3ProcessSystem.EnableLeakTest(const AName: AnsiString);
begin
end;

function TD3ProcessSystem.CurrentTimeText: AnsiString;
begin
  // asctime: "Wed Jun 30 21:49:08 1993" and a line feed
  Result := AnsiString(FormatDateTime('ddd mmm dd hh":"nn":"ss yyyy', Now, TFormatSettings.Invariant)) + #10;
end;

end.
