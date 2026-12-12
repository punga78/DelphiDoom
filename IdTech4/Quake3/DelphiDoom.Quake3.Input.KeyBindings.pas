{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the keys that run their bindings            }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): CL_KeyEvent,    }
{  CL_AddKeyUpCommands, Key_ClearStates (cl_keys.c).                           }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Input.KeyBindings;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.GameHost.Types, DelphiDoom.GameHost.Events.Intf, DelphiDoom.Console.Q3.Intf,
  DelphiDoom.Q3Host.Client.Intf;

type
  /// <summary>
  ///   The game part of CL_KeyEvent: the binding of the key goes into the command buffer of the client when the
  ///   event comes, also on the repeats of a held key. A "+name" binding runs as "+name key 0" on the press and as
  ///   "-name key 0" on the release; any other binding runs on the press only. Esc and the console key are never
  ///   bound. When the window loses the focus every key that is down is let go (Key_ClearStates). The console that
  ///   is open stops the presses before they come here
  /// </summary>
  TQ3KeyBindings = class(TInterfacedObject, IGameHostEventSink)
  strict private
    const
      // WHEEL_DELTA: a smaller turn (a touch pad) is nothing, as in the C
      WHEEL_NOTCH = 120;
    type
      TKeys = set of Byte;
    var
      FBuffer: IQ3CommandBuffer;
      FKeys: IQ3HostKeys;
      FDown: TKeys;
    procedure KeyDown(AKey: Integer);
    procedure KeyUp(AKey: Integer);
    procedure Wheel(ADelta: Integer);
    procedure ReleaseAll;
    procedure Add(const AText: AnsiString);
    class function IsBindable(AKey: Integer): Boolean; static;
    class function CommandsOf(const ABinding: AnsiString): TArray<AnsiString>; static;
  public
    /// <summary>EArgumentNilException if one is nil</summary>
    constructor Create(const ABuffer: IQ3CommandBuffer; const AKeys: IQ3HostKeys);
    /// <inheritdoc/>
    procedure Post(const AEvent: TGameHostEvent);
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Quake3.Input.KeyNumbers;

{ TQ3KeyBindings }

constructor TQ3KeyBindings.Create(const ABuffer: IQ3CommandBuffer; const AKeys: IQ3HostKeys);
begin
  inherited Create;
  if not Assigned(ABuffer) then
    raise EArgumentNilException.Create('ABuffer');
  if not Assigned(AKeys) then
    raise EArgumentNilException.Create('AKeys');
  FBuffer := ABuffer;
  FKeys := AKeys;
end;

class function TQ3KeyBindings.IsBindable(AKey: Integer): Boolean;
begin
  Result := (AKey > 0) and (AKey <= High(Byte)) and (AKey <> TQ3KeyNumbers.ESCAPE_KEY) and
    (AKey <> TQ3KeyNumbers.CONSOLE_KEY);
end;

// the commands of a binding, split at ';'; the blanks and ';' before each one after the first are skipped
class function TQ3KeyBindings.CommandsOf(const ABinding: AnsiString): TArray<AnsiString>;
var
  LStart: Integer;
  LIndex: Integer;
  LCount: Integer;
begin
  Result := nil;
  LCount := 0;
  LStart := 1;
  LIndex := 1;
  while LIndex <= Length(ABinding) + 1 do
  begin
    if (LIndex > Length(ABinding)) or (ABinding[LIndex] = ';') then
    begin
      SetLength(Result, LCount + 1);
      Result[LCount] := Copy(ABinding, LStart, LIndex - LStart);
      Inc(LCount);
      while (LIndex <= Length(ABinding)) and ((ABinding[LIndex] <= ' ') or (ABinding[LIndex] = ';')) do
        Inc(LIndex);
      // nothing after the last ';'
      if LIndex > Length(ABinding) then
        Break;
      LStart := LIndex;
    end;
    Inc(LIndex);
  end;
end;

procedure TQ3KeyBindings.Add(const AText: AnsiString);
begin
  FBuffer.AddText(AText + #10);
end;

procedure TQ3KeyBindings.KeyDown(AKey: Integer);
var
  LBinding: AnsiString;
  LCommand: AnsiString;
begin
  if not IsBindable(AKey) then
    Exit;
  Include(FDown, Byte(AKey));
  LBinding := FKeys.GetBinding(AKey);
  if LBinding = '' then
    Exit;
  if LBinding[1] <> '+' then
  begin
    Add(LBinding);
    Exit;
  end;
  for LCommand in CommandsOf(LBinding) do
    // button commands have the key and the time (0: there is none) as arguments
    if Copy(LCommand, 1, 1) = '+' then
      Add(LCommand + AnsiString(Format(' %d 0', [AKey])))
    else
      Add(LCommand);
end;

procedure TQ3KeyBindings.KeyUp(AKey: Integer);
var
  LCommand: AnsiString;
  LAfterButton: Boolean;
begin
  if not IsBindable(AKey) then
    Exit;
  Exclude(FDown, Byte(AKey));
  LAfterButton := False;
  for LCommand in CommandsOf(FKeys.GetBinding(AKey)) do
    if Copy(LCommand, 1, 1) = '+' then
    begin
      Add('-' + Copy(LCommand, 2) + AnsiString(Format(' %d 0', [AKey])));
      LAfterButton := True;
    end
    // what follows a button command runs again, as in the C
    else if LAfterButton then
      Add(LCommand);
end;

procedure TQ3KeyBindings.Wheel(ADelta: Integer);
var
  LNotch: Integer;
  LKey: Integer;
begin
  LKey := TQ3KeyNumbers.WHEEL_UP;
  if ADelta < 0 then
    LKey := TQ3KeyNumbers.WHEEL_DOWN;
  // every notch is a press and a release (MainWndProc)
  for LNotch := 1 to Abs(ADelta) div WHEEL_NOTCH do
  begin
    KeyDown(LKey);
    KeyUp(LKey);
  end;
end;

procedure TQ3KeyBindings.ReleaseAll;
var
  LKey: Integer;
begin
  for LKey := 0 to High(Byte) do
    if Byte(LKey) in FDown then
      KeyUp(LKey);
end;

procedure TQ3KeyBindings.Post(const AEvent: TGameHostEvent);
begin
  case AEvent.Kind of
    hekKeyDown:
      KeyDown(TQ3KeyNumbers.OfKey(AEvent.VirtualKey, AEvent.ScanCode));
    hekKeyUp:
      KeyUp(TQ3KeyNumbers.OfKey(AEvent.VirtualKey, AEvent.ScanCode));
    hekMouseDown:
      KeyDown(TQ3KeyNumbers.OfButton(AEvent.Button));
    hekMouseUp:
      KeyUp(TQ3KeyNumbers.OfButton(AEvent.Button));
    hekMouseWheel:
      Wheel(AEvent.WheelDelta);
    hekActive:
      if not AEvent.Focused then
        ReleaseAll;
  end;
end;

end.
