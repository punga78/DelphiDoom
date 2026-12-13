{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the console of the client      }
{  with the keys, the bindings and the buttons, without a window               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.InputRig;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Console.Q3.Intf, DelphiDoom.Console.Q3.Factory,
  DelphiDoom.GameHost.Types, DelphiDoom.GameHost.Events.Intf, DelphiDoom.Q3Host.Intf,
  DelphiDoom.Q3Host.Client.Intf, DelphiDoom.Quake3.Input.Intf, DelphiDoom.Quake3.Input.BindCommands;

type
  /// <summary>What is around the console: where it prints, the files it reads and who takes the unknown lines</summary>
  // stile-ok: S05 finto usato solo dal banco
  TQ3RigHost = class(TInterfacedObject, IQ3ConsoleLog, IQ3HostConsole, IQ3FileSystem, IQ3UnhandledCommands)
  strict private
    FOutput: TStringBuilder;
    FUnhandled: TStringBuilder;
    FFiles: TDictionary<string, AnsiString>;
  public
    /// <summary>Makes all the pieces, empty</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>A file that "exec" finds</summary>
    procedure AddFile(const AName, AText: AnsiString);
    /// <summary>Everything printed</summary>
    function Output: string;
    /// <summary>The lines no command took, each with a line feed</summary>
    function Unhandled: string;
    /// <inheritdoc/>
    procedure Print(const AText: string); overload;
    /// <inheritdoc/>
    procedure Print(const AText: AnsiString); overload;
    /// <inheritdoc/>
    procedure DevPrint(const AText: string);
    /// <inheritdoc/>
    function TryReadFile(const AName: AnsiString; out AText: AnsiString): Boolean;
    /// <inheritdoc/>
    function Execute(const AText: AnsiString): Boolean;
  end;

  /// <summary>
  ///   The input of the client as the factory assembles it: the state of the keys, the bindings, the bind commands
  ///   and the buttons on a console of their own
  /// </summary>
  // stile-ok: S05 il banco e il suo finto
  TQ3InputRig = class
  strict private
    FHost: TQ3RigHost;
    FHostKeeper: IQ3HostConsole;
    FConsole: TQ3Console;
    FKeys: IQ3HostKeys;
    FBindCommands: TQ3BindCommands;
    FState: IQ3KeyInput;
    FStateSink: IGameHostEventSink;
    FBindings: IGameHostEventSink;
    FButtons: IQ3ButtonState;
    procedure Key(AKind: TGameHostEventKind; AKey: Integer);
  public
    /// <summary>Makes all the pieces, empty</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>An event to the state and the bindings; the buffer waits</summary>
    procedure Post(const AEvent: TGameHostEvent);
    /// <summary>A key goes down and the buffer runs</summary>
    procedure Down(AKey: Integer);
    /// <summary>A key goes up and the buffer runs</summary>
    procedure Up(AKey: Integer);
    /// <summary>One line, as typed in the console (';' does not split it)</summary>
    procedure Command(const ALine: AnsiString);
    /// <summary>What waits in the command buffer, which is emptied</summary>
    function TakePending: string;
    /// <summary>The configuration files and the bindings of the start</summary>
    procedure Startup;
    /// <summary>What is bound to a key, empty when nothing</summary>
    function Binding(AKey: Integer): string;
    /// <summary>The console of the client</summary>
    property Console: TQ3Console read FConsole;
    /// <summary>The fake around the console</summary>
    property Host: TQ3RigHost read FHost;
    /// <summary>The table of the bindings</summary>
    property Keys: IQ3HostKeys read FKeys;
    /// <summary>The keys that are down</summary>
    property State: IQ3KeyInput read FState;
    /// <summary>The buttons the bindings press</summary>
    property Buttons: IQ3ButtonState read FButtons;
  end;

implementation

uses
  DelphiDoom.Net.Q3.ConsoleInfoWriter, DelphiDoom.Q3Host.ClientKeys, DelphiDoom.Quake3.Input.State,
  DelphiDoom.Quake3.Input.KeyBindings, DelphiDoom.Quake3.Input.ButtonSet, DelphiDoom.Quake3.Input.StartupConfig;

{ TQ3RigHost }

constructor TQ3RigHost.Create;
begin
  inherited Create;
  FOutput := TStringBuilder.Create;
  FUnhandled := TStringBuilder.Create;
  FFiles := TDictionary<string, AnsiString>.Create;
end;

destructor TQ3RigHost.Destroy;
begin
  FFiles.Free;
  FUnhandled.Free;
  FOutput.Free;
  inherited Destroy;
end;

procedure TQ3RigHost.AddFile(const AName, AText: AnsiString);
begin
  FFiles.AddOrSetValue(string(AName), AText);
end;

function TQ3RigHost.Output: string;
begin
  Result := FOutput.ToString;
end;

function TQ3RigHost.Unhandled: string;
begin
  Result := FUnhandled.ToString;
end;

procedure TQ3RigHost.Print(const AText: string);
begin
  FOutput.Append(AText);
end;

procedure TQ3RigHost.Print(const AText: AnsiString);
begin
  FOutput.Append(string(AText));
end;

procedure TQ3RigHost.DevPrint(const AText: string);
begin
end;

function TQ3RigHost.TryReadFile(const AName: AnsiString; out AText: AnsiString): Boolean;
begin
  Result := FFiles.TryGetValue(string(AName), AText);
end;

function TQ3RigHost.Execute(const AText: AnsiString): Boolean;
begin
  FUnhandled.Append(string(AText)).Append(#10);
  Result := True;
end;

{ TQ3InputRig }

constructor TQ3InputRig.Create;
var
  LState: TQ3InputState;
  LButtons: TQ3ButtonSet;
begin
  inherited Create;
  FHost := TQ3RigHost.Create;
  FHostKeeper := FHost;
  FConsole := TQ3Console.Create(FHost, FHost, FHost, TQ3ConsoleInfoWriter.Create);
  FConsole.Init;
  FKeys := TQ3ClientKeys.Create(FConsole.CVars);
  FBindCommands := TQ3BindCommands.Create(FConsole.Arguments, FKeys, FHost);
  FBindCommands.Register(FConsole.Commands);
  LButtons := TQ3ButtonSet.Create(FConsole.Arguments, FHost);
  FButtons := LButtons;
  LButtons.Register(FConsole.Commands);
  LState := TQ3InputState.Create;
  FState := LState;
  FStateSink := LState;
  FBindings := TQ3KeyBindings.Create(FConsole.Buffer, FKeys);
end;

destructor TQ3InputRig.Destroy;
begin
  FBindings := nil;
  FStateSink := nil;
  FState := nil;
  // the table holds the variables of the console, the console the methods of the commands and of the buttons
  FKeys := nil;
  FConsole.Free;
  FBindCommands.Free;
  FButtons := nil;
  FHostKeeper := nil;
  inherited Destroy;
end;

procedure TQ3InputRig.Post(const AEvent: TGameHostEvent);
begin
  FStateSink.Post(AEvent);
  FBindings.Post(AEvent);
end;

procedure TQ3InputRig.Key(AKind: TGameHostEventKind; AKey: Integer);
var
  LEvent: TGameHostEvent;
begin
  LEvent := TGameHostEvent.Make(AKind);
  LEvent.VirtualKey := AKey;
  Post(LEvent);
  FConsole.Buffer.Execute;
end;

procedure TQ3InputRig.Down(AKey: Integer);
begin
  Key(hekKeyDown, AKey);
end;

procedure TQ3InputRig.Up(AKey: Integer);
begin
  Key(hekKeyUp, AKey);
end;

procedure TQ3InputRig.Command(const ALine: AnsiString);
begin
  FConsole.Commands.ExecuteString(ALine);
end;

function TQ3InputRig.TakePending: string;
begin
  Result := string(FConsole.Buffer.Pending);
  FConsole.Buffer.Execute;
end;

procedure TQ3InputRig.Startup;
begin
  TQ3StartupConfig.Run(FConsole.Buffer);
end;

function TQ3InputRig.Binding(AKey: Integer): string;
begin
  Result := string(FKeys.GetBinding(AKey));
end;

end.
