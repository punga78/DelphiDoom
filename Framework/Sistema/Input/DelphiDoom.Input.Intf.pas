{******************************************************************************}
{                                                                              }
{  DelphiDoom: input library - the contracts                                    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Input.Intf;

interface

uses
  DelphiDoom.Input.Types;

type
  /// <summary>The calls of the system that the keyboard of Windows makes</summary>
  IKeyboardSystem = interface
    ['{4C1E8D27-93A5-4F60-B2D8-7A05E3C916F4}']
    /// <summary>One byte for every virtual key (GetKeyboardState); false if the system refuses</summary>
    function ReadKeyboardState(var AStates: TKeyStates): Boolean;
    /// <summary>GetKeyState: negative when the key is down, bit 0 set when it is toggled on</summary>
    function GetKeyState(AVirtualKey: Integer): SmallInt;
  end;

  /// <summary>The calls of the system that the mouse of Windows makes</summary>
  ICursorSystem = interface
    ['{A79B3E05-1D6C-48F2-9E47-C3B80F25D61A}']
    /// <summary>Finds the functions of the cursor (in physical pixels where the system has them)</summary>
    procedure Open;
    /// <summary>Releases the function pointers and the user32 handle found by Open</summary>
    procedure Close;
    /// <summary>The cursor position in pixels of the screen (physical pixels where available); false when the function is not available, with AX and AY set to 0</summary>
    function GetCursorPosition(out AX, AY: Integer): Boolean;
    /// <summary>Moves the cursor to the position in pixels of the screen; false when the function is not available or the system refuses</summary>
    function SetCursorPosition(AX, AY: Integer): Boolean;
    /// <summary>GetKeyState of a button of the mouse: negative when it is down</summary>
    function GetKeyState(AVirtualKey: Integer): SmallInt;
  end;

  /// <summary>The calls of the multimedia joystick API of the system, for the first joystick</summary>
  IJoystickSystem = interface
    ['{E2D05B91-6F38-4A7C-8D13-59F4A6C0B827}']
    /// <summary>joyGetNumDevs: how many joysticks the driver can hold, not how many there are</summary>
    function DeviceCount: Cardinal;
    /// <summary>Starts the capture of the first joystick on the window; false when the system refuses it</summary>
    function Capture(AWindow: THandle): Boolean;
    /// <summary>Ends the capture of the first joystick</summary>
    procedure Release;
    /// <summary>joyGetPosEx with every value; false if there is no joystick to read</summary>
    function ReadPosition(out AReading: TJoystickReading): Boolean;
  end;

  IKeyboardDevice = interface
    ['{2F6C8A14-D3E7-4B90-A5C1-7E49B02D6F83}']
    /// <summary>Raises EInputDeviceException if it cannot start</summary>
    procedure Initialize;
    /// <summary>Stops using the keyboard; nothing is left to release for the Windows keyboard</summary>
    procedure Shutdown;
    /// <summary>
    ///   Fills the table; false when there is nothing to read now (the input was lost) and
    ///   the table is not to be used
    /// </summary>
    function ReadState(var AStates: TKeyStates): Boolean;
    /// <summary>The window gains or loses the focus</summary>
    procedure SetActive(AActive: Boolean);
    /// <summary>True when the caps lock is toggled on</summary>
    function IsCapsLockOn: Boolean;
  end;

  IMouseDevice = interface
    ['{91B3E5D7-48A2-4C06-8F1D-A2C57E30B964}']
    /// <summary>Starts the mouse and finds the cursor functions of the system</summary>
    procedure Initialize;
    /// <summary>Stops the mouse and releases what Initialize found</summary>
    procedure Shutdown;
    /// <summary>The position of the cursor in pixels, in the coordinates this device uses</summary>
    procedure GetPosition(out AX, AY: Integer);
    /// <summary>Moves the cursor to the position, in the same coordinates as GetPosition</summary>
    procedure SetPosition(AX, AY: Integer);
    /// <summary>True while the button is held down</summary>
    function IsButtonDown(AButton: TMouseButton): Boolean;
  end;

  IJoystickDevice = interface
    ['{C70E24A9-5B1F-4D83-96E2-0F8A3D41B5C7}']
    /// <summary>True when there is a joystick</summary>
    function Initialize: Boolean;
    /// <summary>Releases the joystick; safe to call when there was none</summary>
    procedure Shutdown;
    /// <summary>Reads the position and the buttons of the joystick; false (and AReading untouched) when there is nothing to read</summary>
    function Read(out AReading: TJoystickReading): Boolean;
  end;

  /// <summary>Says whether the program is in a state where it listens to the devices</summary>
  IInputGate = interface
    ['{5A8D1B62-E9C4-47F3-B018-6D2E7A93C5F1}']
    /// <summary>True when the program is in a state in which the devices are to be read (for instance, the window is in the foreground)</summary>
    function IsInputAllowed: Boolean;
  end;

  /// <summary>The size of the screen: the mouse is brought back to its centre</summary>
  IScreenSize = interface
    ['{E4137F58-0B9A-4C26-AD75-39C8D1E02B46}']
    /// <summary>The width of the screen or window in pixels</summary>
    function GetWidth: Integer;
    /// <summary>The height of the screen or window in pixels</summary>
    function GetHeight: Integer;
    /// <summary>The width in pixels, same as GetWidth</summary>
    property Width: Integer read GetWidth;
    /// <summary>The height in pixels, same as GetHeight</summary>
    property Height: Integer read GetHeight;
  end;

  /// <summary>From the code of a key of the device to the code of the game; 0 means none</summary>
  IKeyMap = interface
    ['{0D92C6E1-7A35-4F48-B8A0-5E1F94D7C23B}']
    /// <summary>The code of the game for the virtual key of the device; 0 when the key is not mapped</summary>
    function Translate(AVirtualKey: Integer): Integer;
    /// <summary>Shift, control and alt are reported a second time, as the keys of the game</summary>
    function TranslateModifier(AVirtualKey: Integer): Integer;
  end;

  /// <summary>Where the events go</summary>
  IInputEventSink = interface
    ['{B6E80D3A-1C57-49F2-8D94-2A7F05C1E8B3}']
    /// <summary>Receives one event (key down or up, mouse movement, joystick reading) from the poller</summary>
    procedure Post(const AEvent: TInputEvent);
  end;

  /// <summary>
  ///   Before Initialize and after Shutdown the poller is idle: Process, Synchronize and
  ///   Shutdown do nothing and the caps lock is off
  /// </summary>
  IInputPoller = interface
    ['{38F2A7C5-9D61-4E0B-A3B8-C4D5160E7F29}']
    /// <summary>Starts the devices; raises EInputDeviceException if one cannot start</summary>
    procedure Initialize;
    /// <summary>Shuts down the keyboard, joystick and mouse; does nothing when not initialized</summary>
    procedure Shutdown;
    /// <summary>Reads the devices and posts the events of what changed</summary>
    procedure Process;
    /// <summary>The window gains (True) or loses the focus</summary>
    procedure Synchronize(AActive: Boolean);
    /// <summary>True between Initialize and Shutdown</summary>
    function IsInitialized: Boolean;
    /// <summary>Positive: those buttons are down; negative: those buttons are released</summary>
    procedure SetMouseClicks(AValue: Integer);
    /// <summary>True when the keyboard is initialized and its caps lock is toggled on</summary>
    function IsCapsLockOn: Boolean;
  end;

implementation

end.
