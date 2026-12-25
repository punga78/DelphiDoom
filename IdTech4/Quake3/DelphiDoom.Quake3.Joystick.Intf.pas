{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - what the joystick of win_input.c asks of    }
{  the multimedia joystick API of the system                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Joystick.Intf;
{$I DelphiDoom.Quake3.inc}

interface

const
  /// <summary>JOYERR_NOERROR of mmsystem.h</summary>
  Q3_JOYERR_NOERROR = 0;
  /// <summary>JOY_RETURNALL of mmsystem.h: every value of the reading</summary>
  Q3_JOY_RETURNALL = $FF;
  /// <summary>JOY_RETURNCENTERED of mmsystem.h</summary>
  Q3_JOY_RETURNCENTERED = $400;
  /// <summary>JOYCAPS_HASPOV of mmsystem.h</summary>
  Q3_JOYCAPS_HASPOV = $10;
  /// <summary>JOY_POVCENTERED of mmsystem.h: the WORD -1 in the DWORD of the reading</summary>
  Q3_JOY_POVCENTERED = $FFFF;
  /// <summary>JOY_POVFORWARD of mmsystem.h</summary>
  Q3_JOY_POVFORWARD = 0;
  /// <summary>JOY_POVRIGHT of mmsystem.h</summary>
  Q3_JOY_POVRIGHT = 9000;
  /// <summary>JOY_POVBACKWARD of mmsystem.h</summary>
  Q3_JOY_POVBACKWARD = 18000;
  /// <summary>JOY_POVLEFT of mmsystem.h</summary>
  Q3_JOY_POVLEFT = 27000;
  /// <summary>JOY_MAX_AXES of win_input.c: X, Y, Z, R, U, V</summary>
  Q3_JOY_MAX_AXES = 6;

type
  /// <summary>The fields of JOYINFOEX that win_input.c reads</summary>
  // stile-ok: S05 i record e le interfacce del joystick, contratto unico
  TQ3JoystickPosition = record
    /// <summary>dwButtons: one bit for each of the 32 buttons</summary>
    Buttons: Cardinal;
    /// <summary>dwPOV: hundredths of a degree, Q3_JOY_POVCENTERED when the hat is in the middle</summary>
    Pov: Cardinal;
    /// <summary>dwXpos, dwYpos, dwZpos, dwRpos, dwUpos, dwVpos: 0..65535 with the centre at 32768</summary>
    Axes: array[0..Q3_JOY_MAX_AXES - 1] of Cardinal;
  end;

  /// <summary>The fields of JOYCAPS that win_input.c reads</summary>
  // stile-ok: S05 i record e le interfacce del joystick, contratto unico
  TQ3JoystickCaps = record
    /// <summary>szPname</summary>
    Name: string;
    /// <summary>szOEMVxD</summary>
    OemVxd: string;
    /// <summary>szRegKey</summary>
    RegistryKey: string;
    /// <summary>wNumButtons</summary>
    ButtonCount: Cardinal;
    /// <summary>wMaxButtons</summary>
    MaxButtons: Cardinal;
    /// <summary>wNumAxes</summary>
    AxisCount: Cardinal;
    /// <summary>wMaxAxes</summary>
    MaxAxes: Cardinal;
    /// <summary>wCaps</summary>
    Caps: Cardinal;
  end;

  /// <summary>The calls of the multimedia joystick API of the system (winmm)</summary>
  // stile-ok: S05 i record e le interfacce del joystick, contratto unico
  IQ3JoystickSystem = interface
    ['{8D3F5A21-6C47-4E9B-B1D0-2A74E9C3F815}']
    /// <summary>joyGetNumDevs: how many joysticks the driver can hold, not how many there are</summary>
    function DeviceCount: Cardinal;
    /// <summary>joyGetPosEx with the flags of JOYINFOEX; the result is the MMRESULT (Q3_JOYERR_NOERROR)</summary>
    function GetPosition(AId, AFlags: Cardinal; out APosition: TQ3JoystickPosition): Cardinal;
    /// <summary>joyGetDevCaps; the result is the MMRESULT (Q3_JOYERR_NOERROR)</summary>
    function GetCaps(AId: Cardinal; out ACaps: TQ3JoystickCaps): Cardinal;
  end;

  /// <summary>The joystick of the client: IN_StartupJoystick and IN_JoyMove</summary>
  // stile-ok: S05 i record e le interfacce del joystick, contratto unico
  IQ3Joystick = interface
    ['{2B6E91C4-D058-4A3F-87E2-5C1A0F94B6D3}']
    /// <summary>IN_Init, the part of the joystick: gets the cvars (the latched values apply) and starts again</summary>
    procedure Init;
    /// <summary>IN_JoyMove: posts the keys that changed since the last frame</summary>
    procedure Frame;
  end;

  /// <summary>The SE_MOUSE events of a joystick that has a trackball (six axes)</summary>
  // stile-ok: S05 i record e le interfacce del joystick, contratto unico
  IQ3JoystickBall = interface
    ['{E54A07D9-3B12-4C68-9F3E-71D2B8A60C4F}']
    /// <summary>The motion posted since the last call, then nothing</summary>
    procedure TakeMotion(out ADeltaX, ADeltaY: Integer);
  end;

implementation

end.
