{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the keys of the client console             }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                }
{  CL_KeyEvent, CL_CharEvent, Console_Key (cl_keys.c).                        }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the    }
{  Quake III Arena source code and is therefore available under the GNU       }
{  General Public License, version 2 or (at your option) any later version.   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Console.Input;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.GameHost.Types, DelphiDoom.GameHost.Events.Intf, DelphiDoom.Console.Q3.Intf,
  DelphiDoom.Q3Host.Intf, DelphiDoom.Quake3.DummyClient, DelphiDoom.Quake3.Console.Intf,
  DelphiDoom.Quake3.Console.Field;

type
  /// <summary>
  ///   Stands before the input of the client. The key below Esc (scan code of the grave on a US keyboard, whatever
  ///   the layout) opens and closes the console and clears the line. While it is open the presses of keys and
  ///   buttons and the wheel stop here; releases, focus and quit go on, so that a key held before is let go.
  ///   Enter runs the line: "\" or "/" make it a command of the client, any other line is said to the others; Esc
  ///   closes. Opening and closing the console clears the notify lines
  /// </summary>
  TQ3ConsoleInput = class(TInterfacedObject, IGameHostEventSink, IQ3ConsoleState, IQ3ConsoleLine)
  strict private
    const
      // the scan code win_wndproc.c maps to '`': the key does not depend on the layout
      SCAN_CONSOLE = $29;
    type
      TKeys = set of Byte;
    var
      FNext: IGameHostEventSink;
      FBuffer: IQ3CommandBuffer;
      FPrint: IQ3HostConsole;
      FPhase: TFunc<TQ3DummyClientPhase>;
      FField: TQ3ConsoleField;
      FNotify: IQ3ConsoleNotify;
      FOpen: Boolean;
      // keys pressed for the console and not yet let go: their repeats never reach the game
      FSwallowed: TKeys;
    procedure KeyDown(const AEvent: TGameHostEvent);
    procedure ConsoleKey(const AEvent: TGameHostEvent);
    procedure Submit;
    procedure SetOpen(AOpen: Boolean);
    class function IsSwallowable(AKey: Integer): Boolean; static;
  public
    /// <summary>
    ///   ANext takes what the console does not; ABuffer is the command buffer of the client, APhase says how far
    ///   the client is, ANotify (optional) are the notify lines. EArgumentNilException if one of the others is
    ///   missing
    /// </summary>
    constructor Create(const ANext: IGameHostEventSink; const ABuffer: IQ3CommandBuffer;
      const APrint: IQ3HostConsole; const APhase: TFunc<TQ3DummyClientPhase>;
      const ANotify: IQ3ConsoleNotify = nil);
    destructor Destroy; override;
    /// <inheritdoc/>
    procedure Post(const AEvent: TGameHostEvent);
    /// <inheritdoc/>
    function IsOpen: Boolean;
    /// <inheritdoc/>
    function VisibleText(out ACursorColumn: Integer): AnsiString;
  end;

implementation

uses
  Winapi.Windows;

{ TQ3ConsoleInput }

constructor TQ3ConsoleInput.Create(const ANext: IGameHostEventSink; const ABuffer: IQ3CommandBuffer;
  const APrint: IQ3HostConsole; const APhase: TFunc<TQ3DummyClientPhase>; const ANotify: IQ3ConsoleNotify);
begin
  inherited Create;
  if not Assigned(ANext) then
    raise EArgumentNilException.Create('ANext');
  if not Assigned(ABuffer) then
    raise EArgumentNilException.Create('ABuffer');
  if not Assigned(APrint) then
    raise EArgumentNilException.Create('APrint');
  if not Assigned(APhase) then
    raise EArgumentNilException.Create('APhase');
  FNext := ANext;
  FBuffer := ABuffer;
  FPrint := APrint;
  FPhase := APhase;
  FNotify := ANotify;
  FField := TQ3ConsoleField.Create;
end;

destructor TQ3ConsoleInput.Destroy;
begin
  FField.Free;
  inherited Destroy;
end;

class function TQ3ConsoleInput.IsSwallowable(AKey: Integer): Boolean;
begin
  Result := (AKey >= 0) and (AKey <= High(Byte));
end;

function TQ3ConsoleInput.IsOpen: Boolean;
begin
  Result := FOpen;
end;

function TQ3ConsoleInput.VisibleText(out ACursorColumn: Integer): AnsiString;
begin
  Result := FField.VisibleText(ACursorColumn);
end;

procedure TQ3ConsoleInput.Submit;
var
  LLine: AnsiString;
  LIsCommand: Boolean;
begin
  LLine := FField.Text;
  LIsCommand := (LLine <> '') and CharInSet(LLine[1], ['\', '/']);
  // out of a game there is nobody to talk to: the line is a command
  if (FPhase() <> TQ3DummyClientPhase.Playing) and not LIsCommand then
  begin
    LLine := '\' + LLine;
    LIsCommand := True;
  end;
  FPrint.Print(']' + LLine + #10);
  if LIsCommand then
    FBuffer.AddText(Copy(LLine, 2) + #10)
  else if LLine <> '' then
    FBuffer.AddText('cmd say ' + LLine + #10);
  FField.Clear;
end;

// Con_ToggleConsole_f: Con_ClearNotify
procedure TQ3ConsoleInput.SetOpen(AOpen: Boolean);
begin
  FOpen := AOpen;
  if Assigned(FNotify) then
    FNotify.ClearNotify;
end;

procedure TQ3ConsoleInput.ConsoleKey(const AEvent: TGameHostEvent);
begin
  case AEvent.VirtualKey of
    VK_ESCAPE:
      SetOpen(False);
    VK_RETURN:
      Submit;
    VK_BACK:
      FField.Backspace;
    VK_DELETE:
      FField.Delete;
    VK_LEFT:
      FField.MoveLeft;
    VK_RIGHT:
      FField.MoveRight;
    VK_HOME:
      FField.MoveHome;
    VK_END:
      FField.MoveEnd;
  else
    // the characters of the font are 8 bit; '`' and '~' are never typed (CL_CharEvent)
    case AEvent.Character of
      32..95, 97..125, 160..255:
        FField.Insert(AnsiChar(AEvent.Character));
    end;
  end;
end;

procedure TQ3ConsoleInput.KeyDown(const AEvent: TGameHostEvent);
var
  LWasSwallowed: Boolean;
begin
  LWasSwallowed := IsSwallowable(AEvent.VirtualKey) and (Byte(AEvent.VirtualKey) in FSwallowed);
  if AEvent.ScanCode = SCAN_CONSOLE then
  begin
    // a held key does not open and close over and over
    if not LWasSwallowed then
    begin
      SetOpen(not FOpen);
      FField.Clear;
    end;
  end
  else if FOpen then
    ConsoleKey(AEvent)
  else
  begin
    // the repeats of the Esc that has just closed the console must not reach the game and end the program
    if not LWasSwallowed then
      FNext.Post(AEvent);
    Exit;
  end;
  if IsSwallowable(AEvent.VirtualKey) then
    Include(FSwallowed, Byte(AEvent.VirtualKey));
end;

procedure TQ3ConsoleInput.Post(const AEvent: TGameHostEvent);
begin
  case AEvent.Kind of
    hekKeyDown:
      KeyDown(AEvent);
    hekKeyUp:
      begin
        if IsSwallowable(AEvent.VirtualKey) then
          Exclude(FSwallowed, Byte(AEvent.VirtualKey));
        FNext.Post(AEvent);
      end;
    hekMouseDown, hekMouseWheel:
      if not FOpen then
        FNext.Post(AEvent);
  else
    begin
      // the releases are lost with the focus
      if (AEvent.Kind = hekActive) and not AEvent.Focused then
        FSwallowed := [];
      FNext.Post(AEvent);
    end;
  end;
end;

end.
