{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 program - the keyboard and the mouse of Windows as a     }
{  source of input events                                                      }
{                                                                              }
{  Written for this repository: the devices of Framework\Sistema\Input read    }
{  at every frame and turned into the raw events of TD3SystemInput, as the     }
{  #else branch of Sys_PollKeyboardInputEvents (win_input.cpp) fakes the       }
{  events from two states of the keyboard. Prepared for a program with a       }
{  window: no program uses it yet and it was never run on real devices.        }
{  Licensed under the GNU General Public License, version 2 or later.          }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.WindowsInputFeed;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Input.Types, DelphiDoom.Input.Intf, DelphiDoom.D3Host.InputFeed.Types,
  DelphiDoom.D3Host.InputFeed.Intf;

type
  /// <summary>
  ///   Reads the keyboard state, the cursor and the three mouse buttons at every <c>Poll</c> and gives what changed:
  ///   a key that went down or up (<c>TD3WindowsKeyMap</c>), the distance of the cursor from the centre of the screen
  ///   (the cursor goes back there, as a grabbed mouse), a button that changed. While the gate is closed (the window
  ///   is not in the foreground) nothing is read and every key and button held is released, once. The wheel and the
  ///   characters are not in the polled state: they are not given. The devices are not started nor stopped here.
  /// </summary>
  TD3WindowsInputFeed = class(TInterfacedObject, ID3InputFeed)
  strict private
    FKeyboard: IKeyboardDevice;
    FMouse: IMouseDevice;
    FScreen: IScreenSize;
    FGate: IInputGate;
    FKeysDown: array[0..KEYSTATE_COUNT - 1] of Boolean;
    FButtonsDown: array[TMouseButton] of Boolean;
    FCentred: Boolean;
    procedure ReleaseAll(const AFrame: Integer; var AEvents: TArray<TD3InputEvent>);
    procedure ReadKeyboard(const AFrame: Integer; var AEvents: TArray<TD3InputEvent>);
    procedure ReadMouse(const AFrame: Integer; var AEvents: TArray<TD3InputEvent>);
  public
    /// <summary>On the devices; raises <c>EArgumentNilException</c> if one is nil</summary>
    constructor Create(const AKeyboard: IKeyboardDevice; const AMouse: IMouseDevice; const AScreen: IScreenSize;
      const AGate: IInputGate);
    /// <summary>What changed since the last call (the frame is only written in the events)</summary>
    function Poll(const AFrame: Integer): TArray<TD3InputEvent>;
  end;

implementation

uses
  DelphiDoom.Doom3.WindowsKeyMap;

const
  // TMouseButton in the order of the buttons of Doom 3 (MOUSE1 left, MOUSE2 right, MOUSE3 middle)
  MouseButtonNumbers: array[TMouseButton] of Integer = (1, 2, 3);

constructor TD3WindowsInputFeed.Create(const AKeyboard: IKeyboardDevice; const AMouse: IMouseDevice;
  const AScreen: IScreenSize; const AGate: IInputGate);
begin
  inherited Create;
  if not Assigned(AKeyboard) then
    raise EArgumentNilException.Create('AKeyboard');
  if not Assigned(AMouse) then
    raise EArgumentNilException.Create('AMouse');
  if not Assigned(AScreen) then
    raise EArgumentNilException.Create('AScreen');
  if not Assigned(AGate) then
    raise EArgumentNilException.Create('AGate');
  FKeyboard := AKeyboard;
  FMouse := AMouse;
  FScreen := AScreen;
  FGate := AGate;
end;

procedure TD3WindowsInputFeed.ReleaseAll(const AFrame: Integer; var AEvents: TArray<TD3InputEvent>);
var
  LKey: Integer;
  LButton: TMouseButton;
begin
  for LKey := 0 to KEYSTATE_COUNT - 1 do
    if FKeysDown[LKey] then
    begin
      FKeysDown[LKey] := False;
      AEvents := AEvents + [TD3InputEvent.Make(AFrame, iekKey, TD3WindowsKeyMap.Translate(LKey), 0)];
    end;
  for LButton := Low(TMouseButton) to High(TMouseButton) do
    if FButtonsDown[LButton] then
    begin
      FButtonsDown[LButton] := False;
      AEvents := AEvents + [TD3InputEvent.Make(AFrame, iekMouseButton, MouseButtonNumbers[LButton], 0)];
    end;
  // the cursor is free: it is centred again when the input comes back
  FCentred := False;
end;

procedure TD3WindowsInputFeed.ReadKeyboard(const AFrame: Integer; var AEvents: TArray<TD3InputEvent>);
var
  LStates: TKeyStates;
  LVirtualKey: Integer;
  LKey: Integer;
  LDown: Boolean;
begin
  FillChar(LStates, SizeOf(LStates), 0);
  // nothing to read now: the keys keep their state
  if not FKeyboard.ReadState(LStates) then
    Exit;
  for LVirtualKey := 0 to KEYSTATE_COUNT - 1 do
  begin
    LKey := TD3WindowsKeyMap.Translate(LVirtualKey);
    if LKey = 0 then
      Continue;
    LDown := (LStates[LVirtualKey] and KEYSTATE_DOWN) <> 0;
    if LDown <> FKeysDown[LVirtualKey] then
    begin
      FKeysDown[LVirtualKey] := LDown;
      AEvents := AEvents + [TD3InputEvent.Make(AFrame, iekKey, LKey, Ord(LDown))];
    end;
  end;
end;

procedure TD3WindowsInputFeed.ReadMouse(const AFrame: Integer; var AEvents: TArray<TD3InputEvent>);
var
  LCentreX: Integer;
  LCentreY: Integer;
  LX: Integer;
  LY: Integer;
  LButton: TMouseButton;
  LDown: Boolean;
begin
  LCentreX := FScreen.Width div 2;
  LCentreY := FScreen.Height div 2;
  FMouse.GetPosition(LX, LY);
  // the first read only brings the cursor to the centre
  if FCentred and ((LX <> LCentreX) or (LY <> LCentreY)) then
    AEvents := AEvents + [TD3InputEvent.Make(AFrame, iekMouseMove, LX - LCentreX, LY - LCentreY)];
  if not FCentred or (LX <> LCentreX) or (LY <> LCentreY) then
    FMouse.SetPosition(LCentreX, LCentreY);
  FCentred := True;
  for LButton := Low(TMouseButton) to High(TMouseButton) do
  begin
    LDown := FMouse.IsButtonDown(LButton);
    if LDown <> FButtonsDown[LButton] then
    begin
      FButtonsDown[LButton] := LDown;
      AEvents := AEvents + [TD3InputEvent.Make(AFrame, iekMouseButton, MouseButtonNumbers[LButton], Ord(LDown))];
    end;
  end;
end;

function TD3WindowsInputFeed.Poll(const AFrame: Integer): TArray<TD3InputEvent>;
begin
  Result := nil;
  if not FGate.IsInputAllowed then
  begin
    ReleaseAll(AFrame, Result);
    Exit;
  end;
  ReadKeyboard(AFrame, Result);
  ReadMouse(AFrame, Result);
end;

end.
