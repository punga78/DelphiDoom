{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the multimedia joystick API of Windows      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Joystick.Windows;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Quake3.Joystick.Intf;

type
  /// <summary>
  ///   joyGetNumDevs, joyGetPosEx and joyGetDevCaps of winmm. Only the program names it: a test that read the joystick
  ///   of the machine would depend on what is plugged in
  /// </summary>
  TQ3WindowsJoystickSystem = class(TInterfacedObject, IQ3JoystickSystem)
  public
    /// <inheritdoc/>
    function DeviceCount: Cardinal;
    /// <inheritdoc/>
    function GetPosition(AId, AFlags: Cardinal; out APosition: TQ3JoystickPosition): Cardinal;
    /// <inheritdoc/>
    function GetCaps(AId: Cardinal; out ACaps: TQ3JoystickCaps): Cardinal;
  end;

implementation

uses
  Winapi.Windows, Winapi.MMSystem;

{ TQ3WindowsJoystickSystem }

function TQ3WindowsJoystickSystem.DeviceCount: Cardinal;
begin
  Result := joyGetNumDevs;
end;

function TQ3WindowsJoystickSystem.GetPosition(AId, AFlags: Cardinal; out APosition: TQ3JoystickPosition): Cardinal;
var
  LInfo: TJoyInfoEx;
begin
  ZeroMemory(@LInfo, SizeOf(LInfo));
  LInfo.dwSize := SizeOf(LInfo);
  LInfo.dwFlags := AFlags;
  Result := joyGetPosEx(AId, @LInfo);
  // wButtons of Winapi.MMSystem is dwButtons of JOYINFOEX: the 32 buttons
  APosition.Buttons := LInfo.wButtons;
  APosition.Pov := LInfo.dwPOV;
  APosition.Axes[0] := LInfo.wXpos;
  APosition.Axes[1] := LInfo.wYpos;
  APosition.Axes[2] := LInfo.wZpos;
  APosition.Axes[3] := LInfo.dwRpos;
  APosition.Axes[4] := LInfo.dwUpos;
  APosition.Axes[5] := LInfo.dwVpos;
end;

function TQ3WindowsJoystickSystem.GetCaps(AId: Cardinal; out ACaps: TQ3JoystickCaps): Cardinal;
var
  LCaps: TJoyCaps;
begin
  ZeroMemory(@LCaps, SizeOf(LCaps));
  Result := joyGetDevCaps(AId, @LCaps, SizeOf(LCaps));
  ACaps := Default(TQ3JoystickCaps);
  ACaps.Name := string(PChar(@LCaps.szPname[0]));
  ACaps.OemVxd := string(PChar(@LCaps.szOEMVxD[0]));
  ACaps.RegistryKey := string(PChar(@LCaps.szRegKey[0]));
  ACaps.ButtonCount := LCaps.wNumButtons;
  ACaps.MaxButtons := LCaps.wMaxButtons;
  ACaps.AxisCount := LCaps.wNumAxes;
  ACaps.MaxAxes := LCaps.wMaxAxes;
  ACaps.Caps := LCaps.wCaps;
end;

end.
