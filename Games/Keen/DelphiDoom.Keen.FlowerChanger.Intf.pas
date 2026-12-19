{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.FlowerChanger.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>ChangeToFlower: an enemy that a flower power hits becomes a flower for a while</summary>
  IKeenFlowerChanger = interface
    /// <summary>Changes the object into a flower.</summary>
    ['{E0B8D3A6-2F91-4C47-83A5-71D9C46B0E18}']
    procedure ChangeToFlower(AObject: PKeenObject);
  end;

implementation

end.
