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
  DelphiDoom.Q3Host.Intf, DelphiDoom.Platform.Clipboard.Intf, DelphiDoom.Quake3.DummyClient,
  DelphiDoom.Quake3.Console.Intf,
  DelphiDoom.Quake3.Console.Field, DelphiDoom.Quake3.Console.History;

type
  /// <summary>
  ///   Stands before the input of the client. The key below Esc (scan code of the grave on a US keyboard, whatever
  ///   the layout) opens and closes the console and clears the line. While it is open the presses of keys and
  ///   buttons and the wheel stop here; releases, focus and quit go on, so that a key held before is let go.
  ///   Enter runs the line: "\" or "/" make it a command of the client, any other line is said to the others; Esc
  ///   closes. Opening and closing the console clears the notify lines.
  ///   Up and down (also Ctrl+P, Ctrl+N and Shift with the wheel) go through the lines already entered; PageUp,
  ///   PageDown and the wheel (three pages with Ctrl) scroll the printed text, Ctrl+Home and Ctrl+End go to its ends.
  ///   Tab completes the line; Ctrl+L puts "clear" in the command buffer; Ctrl+V and Shift+Ins paste the clipboard
  /// </summary>
  TQ3ConsoleInput = class(TInterfacedObject, IGameHostEventSink, IQ3ConsoleState, IQ3ConsoleLine)
  strict private
    const
      // the scan code win_wndproc.c maps to '`': the key does not depend on the layout
      SCAN_CONSOLE = $29;
      // the line of the console less its final zero
      MAXIMUM_LINE = 255;
      // Con_PageUp once, and twice more with Ctrl
      FAST_PAGES = 3;
    type
      TKeys = set of Byte;
    var
      FNext: IGameHostEventSink;
      FBuffer: IQ3CommandBuffer;
      FPrint: IQ3HostConsole;
      FPhase: TFunc<TQ3DummyClientPhase>;
      FField: TQ3ConsoleField;
      FNotify: IQ3ConsoleNotify;
      FScrolling: IQ3ConsoleScrolling;
      FHistory: TQ3ConsoleHistory;
      FCompleter: IQ3ConsoleCompleter;
      FClipboard: IClipboardText;
      FOpen: Boolean;
      // keys pressed for the console and not yet let go: their repeats never reach the game
      FSwallowed: TKeys;
    procedure KeyDown(const AEvent: TGameHostEvent);
    procedure ConsoleKey(const AEvent: TGameHostEvent);
    function HistoryKey(const AEvent: TGameHostEvent): Boolean;
    function ScrollKey(const AEvent: TGameHostEvent): Boolean;
    function PasteKey(const AEvent: TGameHostEvent): Boolean;
    procedure Wheel(const AEvent: TGameHostEvent);
    procedure Complete;
    procedure RecallOlder;
    procedure RecallNewer;
    procedure Scroll(AUp: Boolean; APages: Integer);
    procedure Submit;
    procedure Remember(const ALine: AnsiString);
    procedure SetOpen(AOpen: Boolean);
    class function IsSwallowable(AKey: Integer): Boolean; static;
    class function IsControlOnly(const AModifiers: TGameHostModifiers): Boolean; static;
  public
    /// <summary>
    ///   ANext takes what the console does not; ABuffer is the command buffer of the client, APhase says how far
    ///   the client is, ANotify (optional) are the notify lines, AScrolling (optional) is the view of the printed
    ///   text, ACompleter (optional: without it Tab does nothing) completes the line, AClipboard (optional: without
    ///   it nothing is pasted) is what Ctrl+V reads. EArgumentNilException if one of the others is missing
    /// </summary>
    constructor Create(const ANext: IGameHostEventSink; const ABuffer: IQ3CommandBuffer;
      const APrint: IQ3HostConsole; const APhase: TFunc<TQ3DummyClientPhase>;
      const ANotify: IQ3ConsoleNotify = nil; const AScrolling: IQ3ConsoleScrolling = nil;
      const ACompleter: IQ3ConsoleCompleter = nil; const AClipboard: IClipboardText = nil);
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
  const APrint: IQ3HostConsole; const APhase: TFunc<TQ3DummyClientPhase>; const ANotify: IQ3ConsoleNotify;
  const AScrolling: IQ3ConsoleScrolling; const ACompleter: IQ3ConsoleCompleter;
  const AClipboard: IClipboardText);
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
  FScrolling := AScrolling;
  FCompleter := ACompleter;
  FClipboard := AClipboard;
  FField := TQ3ConsoleField.Create;
  FHistory := TQ3ConsoleHistory.Create;
end;

destructor TQ3ConsoleInput.Destroy;
begin
  FField.Free;
  FHistory.Free;
  inherited Destroy;
end;

class function TQ3ConsoleInput.IsSwallowable(AKey: Integer): Boolean;
begin
  Result := (AKey >= 0) and (AKey <= High(Byte));
end;

// AltGr is Ctrl and Alt: it types, it does not command
class function TQ3ConsoleInput.IsControlOnly(const AModifiers: TGameHostModifiers): Boolean;
begin
  Result := (hmControl in AModifiers) and not (hmAlt in AModifiers);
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
    FBuffer.AddText('cmd say ' + LLine + #10)
  else
    // an empty line only scrolls the console: it is not kept
    Exit;
  Remember(LLine);
  FField.Clear;
end;

// the line as it was run: with the backslash put before it, the cursor moves on by one
procedure TQ3ConsoleInput.Remember(const ALine: AnsiString);
var
  LState: TQ3ConsoleFieldState;
begin
  LState := FField.State;
  Inc(LState.Cursor, Length(ALine) - Length(LState.Text));
  LState.Text := Copy(ALine, 1, MAXIMUM_LINE);
  FHistory.Add(LState);
end;

procedure TQ3ConsoleInput.Complete;
var
  LState: TQ3ConsoleFieldState;
begin
  if not Assigned(FCompleter) then
    Exit;
  LState := FField.State;
  FCompleter.Complete(LState);
  FField.Restore(LState);
end;

procedure TQ3ConsoleInput.RecallOlder;
begin
  FField.Restore(FHistory.Older);
end;

procedure TQ3ConsoleInput.RecallNewer;
var
  LState: TQ3ConsoleFieldState;
begin
  if FHistory.Newer(LState) then
    FField.Restore(LState);
end;

procedure TQ3ConsoleInput.Scroll(AUp: Boolean; APages: Integer);
var
  LPage: Integer;
begin
  if not Assigned(FScrolling) then
    Exit;
  for LPage := 1 to APages do
    if AUp then
      FScrolling.PageUp
    else
      FScrolling.PageDown;
end;

function TQ3ConsoleInput.HistoryKey(const AEvent: TGameHostEvent): Boolean;
var
  LControl: Boolean;
begin
  LControl := IsControlOnly(AEvent.Modifiers);
  Result := True;
  if (AEvent.VirtualKey = VK_UP) or (LControl and (AEvent.VirtualKey = Ord('P'))) then
    RecallOlder
  else if (AEvent.VirtualKey = VK_DOWN) or (LControl and (AEvent.VirtualKey = Ord('N'))) then
    RecallNewer
  else
    Result := False;
end;

function TQ3ConsoleInput.ScrollKey(const AEvent: TGameHostEvent): Boolean;
var
  LControl: Boolean;
begin
  LControl := hmControl in AEvent.Modifiers;
  Result := True;
  if AEvent.VirtualKey = VK_PRIOR then
    Scroll(True, 1)
  else if AEvent.VirtualKey = VK_NEXT then
    Scroll(False, 1)
  else if LControl and (AEvent.VirtualKey = VK_HOME) then
  begin
    if Assigned(FScrolling) then
      FScrolling.ScrollTop;
  end
  else if LControl and (AEvent.VirtualKey = VK_END) then
  begin
    if Assigned(FScrolling) then
      FScrolling.ScrollBottom;
  end
  else
    Result := False;
end;

// Ctrl+V (the character 22 of Field_CharEvent) and Shift+Ins (Field_KeyDownEvent)
function TQ3ConsoleInput.PasteKey(const AEvent: TGameHostEvent): Boolean;
var
  LText: AnsiString;
begin
  Result := ((AEvent.VirtualKey = Ord('V')) and IsControlOnly(AEvent.Modifiers)) or
    ((AEvent.VirtualKey = VK_INSERT) and (hmShift in AEvent.Modifiers));
  if Result and Assigned(FClipboard) and FClipboard.TryGetText(LText) then
    FField.Paste(LText);
end;

procedure TQ3ConsoleInput.Wheel(const AEvent: TGameHostEvent);
var
  LUp: Boolean;
begin
  if AEvent.WheelDelta = 0 then
    Exit;
  LUp := AEvent.WheelDelta > 0;
  if hmShift in AEvent.Modifiers then
  begin
    if LUp then
      RecallOlder
    else
      RecallNewer;
  end
  else if hmControl in AEvent.Modifiers then
    Scroll(LUp, FAST_PAGES)
  else
    Scroll(LUp, 1);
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
  // Console_Key: Ctrl+L before anything else; the line is not touched
  if (AEvent.VirtualKey = Ord('L')) and IsControlOnly(AEvent.Modifiers) then
  begin
    FBuffer.AddText('clear' + #10);
    Exit;
  end;
  if HistoryKey(AEvent) or ScrollKey(AEvent) or PasteKey(AEvent) then
    Exit;
  case AEvent.VirtualKey of
    VK_ESCAPE:
      SetOpen(False);
    VK_RETURN:
      Submit;
    VK_TAB:
      Complete;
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
    hekMouseDown:
      if not FOpen then
        FNext.Post(AEvent);
    hekMouseWheel:
      if FOpen then
        Wheel(AEvent)
      else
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
