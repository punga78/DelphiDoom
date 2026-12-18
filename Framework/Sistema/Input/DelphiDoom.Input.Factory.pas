{******************************************************************************}
{                                                                              }
{  DelphiDoom: input library - the factory: the composition root                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Input.Factory;

interface

uses
  System.SysUtils, DelphiDoom.Input.Intf, DelphiDoom.Logging.Intf;

type
  /// <summary>The only place that knows the classes behind the input contracts</summary>
  TInputFactory = class
  public
    /// <summary>Makes the keyboard of Windows: GetKeyboardState behind a new TWindowsInputSystem</summary>
    class function CreateWindowsKeyboard: IKeyboardDevice; static;
    /// <summary>Makes the mouse of Windows: the system cursor and GetKeyState for the buttons, behind a new TWindowsInputSystem</summary>
    class function CreateWindowsMouse: IMouseDevice; static;
    /// <summary>Makes the joystick of Windows (first multimedia joystick), captured on the window that AWindow returns when the joystick starts</summary>
    /// <param name="AWindow">The window that captures the joystick, asked when the joystick starts</param>
    class function CreateWindowsJoystick(const AWindow: TFunc<THandle>): IJoystickDevice; static;
    /// <summary>ALog may be nil</summary>
    class function CreatePoller(const AKeyboard: IKeyboardDevice; const AMouse: IMouseDevice;
      const AJoystick: IJoystickDevice; const AGate: IInputGate; const AScreen: IScreenSize;
      const AKeyMap: IKeyMap; const ASink: IInputEventSink; const ALog: ILog;
      AJoystickButtons: Integer): IInputPoller; static;
  end;

implementation

uses
  DelphiDoom.Input.Poller, DelphiDoom.Input.WindowsKeyboard, DelphiDoom.Input.WindowsMouse,
  DelphiDoom.Input.WindowsJoystick, DelphiDoom.Input.WindowsSystem;

{ TInputFactory }

class function TInputFactory.CreateWindowsKeyboard: IKeyboardDevice;
begin
  Result := TWindowsKeyboard.Create(TWindowsInputSystem.Create);
end;

class function TInputFactory.CreateWindowsMouse: IMouseDevice;
begin
  Result := TWindowsMouse.Create(TWindowsInputSystem.Create);
end;

class function TInputFactory.CreateWindowsJoystick(const AWindow: TFunc<THandle>): IJoystickDevice;
begin
  Result := TWindowsJoystick.Create(AWindow, TWindowsInputSystem.Create);
end;

class function TInputFactory.CreatePoller(const AKeyboard: IKeyboardDevice;
  const AMouse: IMouseDevice; const AJoystick: IJoystickDevice; const AGate: IInputGate;
  const AScreen: IScreenSize; const AKeyMap: IKeyMap; const ASink: IInputEventSink;
  const ALog: ILog; AJoystickButtons: Integer): IInputPoller;
begin
  Result := TInputPoller.Create(AKeyboard, AMouse, AJoystick, AGate, AScreen, AKeyMap, ASink,
    ALog, AJoystickButtons);
end;

end.
