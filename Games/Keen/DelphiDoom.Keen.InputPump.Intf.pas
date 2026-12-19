{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.InputPump.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>What the loops that wait for the user do between two looks: read the devices (the keyboard interrupt did it in the DOS)</summary>
  IKeenInputPump = interface
    /// <summary>Pumps the pending host input events into the input service.</summary>
    ['{0B73E5A8-92D1-4F46-A3C0-6E8D14B7F952}']
    procedure Pump;
  end;

implementation

end.
