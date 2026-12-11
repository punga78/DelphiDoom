{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the systems that are not there        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.HeadlessStubs;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.D3Host.Types, DelphiDoom.D3Host.Intf, DelphiDoom.D3Host.Input.Intf, DelphiDoom.D3Host.Lifecycle.Intf;

type
  /// <summary>
  ///   One object for everything a program without window, sound and network does not have: renderer, user
  ///   interfaces, on-screen console, sound, network (never active, not a dedicated server), keyboard and mouse
  ///   (never an event) and the steps of a frame that are not ported. Every method does nothing. Without a renderer
  ///   every <c>Error</c> of <c>idCommon</c> is fatal, as in the original.
  /// </summary>
  TD3HeadlessStubs = class(TInterfacedObject, ID3Subsystem, ID3ConsoleControl, ID3CommonConsole,
    ID3CommonRenderState, ID3SoundSystem, ID3AsyncNetwork, ID3FrameSteps, ID3KeyText, ID3EventSource,
    ID3InputDevices, ID3AsyncState, ID3DebugOutput)
  public
    { ID3Subsystem, ID3ConsoleControl, ID3SoundSystem, ID3AsyncNetwork }
    /// <summary>Nothing to start</summary>
    procedure Init;
    /// <summary>Nothing to stop</summary>
    procedure Shutdown;
    /// <summary>Nothing: no console on screen</summary>
    procedure ClearNotifyLines;
    /// <summary>Nothing: no sound</summary>
    procedure ClearBuffer;
    /// <summary>False</summary>
    function HasPlayingSoundWorld: Boolean;
    /// <summary>Nothing: no sound</summary>
    procedure StopAllSounds;
    /// <summary>Nothing: no sound</summary>
    procedure AsyncUpdate(const ATime: Integer);
    /// <summary>Nothing: no sound</summary>
    procedure AsyncUpdateWrite(const ATime: Integer);
    /// <summary>Nothing: no network</summary>
    procedure RunFrame;
    /// <summary>False: no network</summary>
    function IsActive: Boolean;
    /// <summary>0: not a server</summary>
    function ServerDedicated: Integer;
    /// <summary>Nothing: no network</summary>
    procedure KillServer;
    /// <summary>Nothing: no network</summary>
    procedure ShutdownClient;
    /// <summary>Nothing: no network</summary>
    procedure InitServerPort;
    { ID3CommonConsole, ID3CommonRenderState }
    /// <summary>Nothing: the text already goes to <c>Sys_Printf</c></summary>
    procedure Print(const AText: AnsiString);
    /// <summary>False</summary>
    function IsOpenGLRunning: Boolean;
    { ID3FrameSteps }
    /// <summary>Nothing: the configuration is not written</summary>
    procedure WriteConfiguration;
    /// <summary>False</summary>
    function IsSIMDModified: Boolean;
    /// <summary>Nothing: the code is Pascal only</summary>
    procedure InitSIMD;
    { ID3KeyText }
    /// <summary>#0: no keyboard</summary>
    function MapCharForKey(const AKey: Integer): AnsiChar;
    /// <summary>The identifier itself: no dictionary</summary>
    function LanguageString(const AId: AnsiString): AnsiString;
    { ID3EventSource }
    /// <summary>Always <c>SE_NONE</c></summary>
    function GetEvent: TD3SysEvent;
    { ID3InputDevices }
    /// <summary>0: no keyboard</summary>
    function PollKeyboardEvents: Integer;
    /// <summary>False: no keyboard</summary>
    function ReturnKeyboardEvent(const AIndex: Integer; out AKey: Integer; out AState: Boolean): Boolean;
    /// <summary>Nothing: no keyboard</summary>
    procedure EndKeyboardEvents;
    /// <summary>0: no mouse</summary>
    function PollMouseEvents: Integer;
    /// <summary>False: no mouse</summary>
    function ReturnMouseEvent(const AIndex: Integer; out AAction: Integer; out AValue: Integer): Boolean;
    /// <summary>Nothing: no mouse</summary>
    procedure EndMouseEvents;
    { ID3DebugOutput }
    /// <summary>Nothing: no debugger output</summary>
    procedure DebugPrintf(const AText: AnsiString);
  end;

implementation

procedure TD3HeadlessStubs.Init;
begin
end;

procedure TD3HeadlessStubs.Shutdown;
begin
end;

procedure TD3HeadlessStubs.ClearNotifyLines;
begin
end;

procedure TD3HeadlessStubs.ClearBuffer;
begin
end;

function TD3HeadlessStubs.HasPlayingSoundWorld: Boolean;
begin
  Result := False;
end;

procedure TD3HeadlessStubs.StopAllSounds;
begin
end;

procedure TD3HeadlessStubs.AsyncUpdate(const ATime: Integer);
begin
end;

procedure TD3HeadlessStubs.AsyncUpdateWrite(const ATime: Integer);
begin
end;

procedure TD3HeadlessStubs.RunFrame;
begin
end;

function TD3HeadlessStubs.IsActive: Boolean;
begin
  Result := False;
end;

function TD3HeadlessStubs.ServerDedicated: Integer;
begin
  Result := 0;
end;

procedure TD3HeadlessStubs.KillServer;
begin
end;

procedure TD3HeadlessStubs.ShutdownClient;
begin
end;

procedure TD3HeadlessStubs.InitServerPort;
begin
end;

procedure TD3HeadlessStubs.Print(const AText: AnsiString);
begin
  // there is no console on screen: the text already goes to Sys_Printf
end;

function TD3HeadlessStubs.IsOpenGLRunning: Boolean;
begin
  Result := False;
end;

procedure TD3HeadlessStubs.WriteConfiguration;
begin
end;

function TD3HeadlessStubs.IsSIMDModified: Boolean;
begin
  Result := False;
end;

procedure TD3HeadlessStubs.InitSIMD;
begin
end;

function TD3HeadlessStubs.MapCharForKey(const AKey: Integer): AnsiChar;
begin
  Result := #0;
end;

function TD3HeadlessStubs.LanguageString(const AId: AnsiString): AnsiString;
begin
  Result := AId;
end;

function TD3HeadlessStubs.GetEvent: TD3SysEvent;
begin
  Result := TD3SysEvent.Make(SE_NONE, 0, 0);
end;

function TD3HeadlessStubs.PollKeyboardEvents: Integer;
begin
  Result := 0;
end;

function TD3HeadlessStubs.ReturnKeyboardEvent(const AIndex: Integer; out AKey: Integer;
  out AState: Boolean): Boolean;
begin
  AKey := 0;
  AState := False;
  Result := False;
end;

procedure TD3HeadlessStubs.EndKeyboardEvents;
begin
end;

function TD3HeadlessStubs.PollMouseEvents: Integer;
begin
  Result := 0;
end;

function TD3HeadlessStubs.ReturnMouseEvent(const AIndex: Integer; out AAction: Integer;
  out AValue: Integer): Boolean;
begin
  AAction := 0;
  AValue := 0;
  Result := False;
end;

procedure TD3HeadlessStubs.EndMouseEvents;
begin
end;

procedure TD3HeadlessStubs.DebugPrintf(const AText: AnsiString);
begin
end;

end.
