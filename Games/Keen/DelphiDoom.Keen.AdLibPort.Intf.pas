{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.AdLibPort.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>The AdLib card as the sound manager writes to it (alOut): a value in a register of the YM3812</summary>
  IKeenAdLibPort = interface
    /// <summary>Writes a value to the given AdLib register.</summary>
    ['{D2B60F3E-4A17-4C95-8E26-1B7F09A5C3D8}']
    procedure Write(ARegister, AValue: Byte);
  end;

implementation

end.
