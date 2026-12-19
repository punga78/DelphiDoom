{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.Input.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>
  ///   The input manager (id_in.c): the keyboard as the table of the keys that are down, the last scan code
  ///   and ASCII code, the controls of the players (keyboard, mouse, joystick) and the demo buffer
  /// </summary>
  IKeenInput = interface
    /// <summary>Returns the scan code of the last key pressed.</summary>
    ['{E9A1C470-5D38-4B6F-8021-C7F34A9E6B15}']
    function GetLastScan: Byte;
    /// <summary>Sets the scan code of the last key pressed.</summary>
    procedure SetLastScan(AValue: Byte);
    /// <summary>Returns the ASCII code of the last key pressed.</summary>
    function GetLastAscii: Byte;
    /// <summary>Sets the ASCII code of the last key pressed.</summary>
    procedure SetLastAscii(AValue: Byte);
    /// <summary>Tells whether the game is paused.</summary>
    function GetPaused: Boolean;
    /// <summary>Sets whether the game is paused.</summary>
    procedure SetPaused(AValue: Boolean);
    /// <summary>Returns the current demo mode.</summary>
    function GetDemoMode: TKeenDemoMode;
    /// <summary>Tells whether a mouse is present.</summary>
    function GetMousePresent: Boolean;
    /// <summary>Returns the keyboard definition with the given index.</summary>
    function GetKeyboardDef(AIndex: Integer): TKeenKeyboardDef;
    /// <summary>Sets the keyboard definition with the given index.</summary>
    procedure SetKeyboardDef(AIndex: Integer; const AValue: TKeenKeyboardDef);
    /// <summary>Returns the definition of the given joystick.</summary>
    function GetJoystickDef(AJoy: Integer): TKeenJoystickDef;
    /// <summary>Returns the control type of the given player.</summary>
    function GetControl(APlayer: Integer): TKeenControlType;
    /// <summary>Tells whether the given joystick is present.</summary>
    function GetJoystickPresent(AJoy: Integer): Boolean;
    /// <summary>
    ///   INL_KeyService: what the keyboard interrupt does with the byte of the port $60: the prefix $E0, the pause
    ///   key, a make code (key down) or a break code (key up), and the ASCII code of the key
    /// </summary>
    procedure KeyService(AByte: Byte);
    /// <summary>IN_Startup: looks for the mouse and the joysticks (the parameters -nomouse and -nojoys turn them off)</summary>
    procedure Startup(AUseMouse, AUseJoysticks: Boolean);
    /// <summary>Shuts the input devices down.</summary>
    procedure Shutdown;
    /// <summary>IN_Default: the control of the player 0; the keyboard if it was not saved or the device is not there</summary>
    procedure SetDefault(AGotIt: Boolean; AControl: TKeenControlType);
    /// <summary>IN_SetKeyHook: what is called after each make or break code (not after the prefix $E0)</summary>
    procedure SetKeyHook(const AHook: TProc);
    /// <summary>Tells whether the key with the given scan code is down.</summary>
    function IsKeyDown(AScan: Integer): Boolean;
    /// <summary>IN_ClearKey: the key is up and, if it was the last scan code, there is none</summary>
    procedure ClearKey(AScan: Integer);
    /// <summary>Clears the state of all keys.</summary>
    procedure ClearKeysDown;
    /// <summary>Sets the control type of the given player.</summary>
    procedure SetControlType(APlayer: Integer; AType: TKeenControlType);
    /// <summary>IN_SetupJoy: the range of the axes of a joystick; the dead zone is the middle fifth</summary>
    procedure SetupJoystick(AJoy: Integer; AMinX, AMaxX, AMinY, AMaxY: Word);
    /// <summary>Reads the control state of the given player.</summary>
    function ReadControl(APlayer: Integer): TKeenControlInfo;
    /// <summary>Reads the control state used to move the cursor in menus.</summary>
    function ReadCursor: TKeenControlInfo;
    /// <summary>Tells whether the user has given any input.</summary>
    function IsUserInput: Boolean;
    /// <summary>IN_UserInput: waits for ADelay tics or an input; true if there was one</summary>
    function UserInput(ADelay: Integer; AClear: Boolean): Boolean;
    /// <summary>IN_AckBack: waits for a key or a button</summary>
    procedure AckBack;
    /// <summary>IN_Ack: waits until nothing is pressed and then for a key or a button</summary>
    procedure Ack;
    /// <summary>Waits for a key and returns its scan code.</summary>
    function WaitForKey: Byte;
    /// <summary>Waits for a key and returns its ASCII code.</summary>
    function WaitForAscii: Byte;
    /// <summary>IN_GetJoyButtonsDB: the buttons, read again after a tic until the two readings are the same</summary>
    function GetJoystickButtonsDebounced(AJoy: Integer): Word;
    /// <summary>IN_StartDemoRecord: false if the size is 0</summary>
    function StartDemoRecord(ASize: Integer): Boolean;
    /// <summary>Starts playing back a demo from the given bytes.</summary>
    procedure StartDemoPlayback(const ABytes: TBytes; ASize: Integer);
    /// <summary>Stops recording or playing back the demo.</summary>
    procedure StopDemo;
    /// <summary>The bytes that the recording made</summary>
    function DemoBytes: TBytes;
    /// <summary>Scan code of the last key pressed.</summary>
    property LastScan: Byte read GetLastScan write SetLastScan;
    /// <summary>ASCII code of the last key pressed.</summary>
    property LastAscii: Byte read GetLastAscii write SetLastAscii;
    /// <summary>Whether the game is paused.</summary>
    property Paused: Boolean read GetPaused write SetPaused;
    /// <summary>Current demo mode.</summary>
    property DemoMode: TKeenDemoMode read GetDemoMode;
    /// <summary>Whether a mouse is present.</summary>
    property MousePresent: Boolean read GetMousePresent;
    /// <summary>Keyboard definition with the given index.</summary>
    property KeyboardDefs[AIndex: Integer]: TKeenKeyboardDef read GetKeyboardDef write SetKeyboardDef;
    /// <summary>Definition of the given joystick.</summary>
    property JoystickDefs[AJoy: Integer]: TKeenJoystickDef read GetJoystickDef;
    /// <summary>Control type of the given player.</summary>
    property Controls[APlayer: Integer]: TKeenControlType read GetControl;
    /// <summary>Whether the given joystick is present.</summary>
    property JoystickPresent[AJoy: Integer]: Boolean read GetJoystickPresent;
  end;

implementation

end.
