{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.Joysticks.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>The joysticks of the game port: the position of an axis and the buttons</summary>
  IKeenJoysticks = interface
    /// <summary>Tells whether the given joystick is present.</summary>
    ['{D84F3B16-7E02-4A59-8C61-B9A05E2C7D43}']
    function IsPresent(AJoy: Integer): Boolean;
    /// <summary>IN_GetJoyAbs: the absolute position (the count of the timing loop of the game port)</summary>
    procedure GetAbs(AJoy: Integer; out AX, AY: Word);
    /// <summary>INL_GetJoyButtons: bit 0 the first button, bit 1 the second (1 = pressed)</summary>
    function GetButtons(AJoy: Integer): Word;
  end;

implementation

end.
