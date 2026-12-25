{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - a joystick API that is a fake  }
{  (the joystick of the machine is never read)                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.JoystickFake;
{$I DelphiDoom.Tests.inc}

interface

uses
  DelphiDoom.Quake3.Joystick.Intf;

type
  /// <summary>
  ///   The joysticks of the driver: the ids below FirstValid fail with InvalidError, the others give Position; the
  ///   caps give CapsError (0 for none) and Caps
  /// </summary>
  TQ3FakeJoystickSystem = class(TInterfacedObject, IQ3JoystickSystem)
  public
    Devices: Cardinal;
    FirstValid: Cardinal;
    InvalidError: Cardinal;
    CapsError: Cardinal;
    Caps: TQ3JoystickCaps;
    Position: TQ3JoystickPosition;
    /// <summary>The error of the next readings of a valid id (0: none)</summary>
    ReadError: Cardinal;
    /// <summary>How many times DeviceCount, GetPosition and GetCaps were called</summary>
    CountCalls: Integer;
    PositionCalls: Integer;
    CapsCalls: Integer;
    LastId: Cardinal;
    LastFlags: Cardinal;
    CapsId: Cardinal;
    /// <summary>A joystick at id 0 with the buttons and axes asked, centred, the hat in the middle</summary>
    constructor Create(AButtons, AAxes: Cardinal; AHasPov: Boolean);
    function DeviceCount: Cardinal;
    function GetPosition(AId, AFlags: Cardinal; out APosition: TQ3JoystickPosition): Cardinal;
    function GetCaps(AId: Cardinal; out ACaps: TQ3JoystickCaps): Cardinal;
  end;

implementation

{ TQ3FakeJoystickSystem }

constructor TQ3FakeJoystickSystem.Create(AButtons, AAxes: Cardinal; AHasPov: Boolean);
var
  LIndex: Integer;
begin
  inherited Create;
  Devices := 16;
  InvalidError := 167;
  Caps.Name := 'Finto';
  Caps.OemVxd := 'vxd';
  Caps.RegistryKey := 'DINPUT.DLL';
  Caps.ButtonCount := AButtons;
  Caps.MaxButtons := 32;
  Caps.AxisCount := AAxes;
  Caps.MaxAxes := 6;
  if AHasPov then
    Caps.Caps := Q3_JOYCAPS_HASPOV or 1;
  for LIndex := 0 to Q3_JOY_MAX_AXES - 1 do
    Position.Axes[LIndex] := 32768;
  Position.Pov := Q3_JOY_POVCENTERED;
end;

function TQ3FakeJoystickSystem.DeviceCount: Cardinal;
begin
  Inc(CountCalls);
  Result := Devices;
end;

function TQ3FakeJoystickSystem.GetPosition(AId, AFlags: Cardinal; out APosition: TQ3JoystickPosition): Cardinal;
begin
  Inc(PositionCalls);
  LastId := AId;
  LastFlags := AFlags;
  APosition := Position;
  if AId < FirstValid then
    Exit(InvalidError);
  Result := ReadError;
end;

function TQ3FakeJoystickSystem.GetCaps(AId: Cardinal; out ACaps: TQ3JoystickCaps): Cardinal;
begin
  Inc(CapsCalls);
  CapsId := AId;
  ACaps := Caps;
  Result := CapsError;
end;

end.
