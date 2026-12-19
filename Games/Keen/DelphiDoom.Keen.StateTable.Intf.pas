{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.StateTable.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>
  ///   The states of the actors (statetype[]). The table is a copy that can change: ClipToSprite takes
  ///   the flag "push to floor" away from a state for the length of a call
  /// </summary>
  IKeenStateTable = interface
    /// <summary>Returns the number of states.</summary>
    ['{4E9B05C3-D718-4A26-8F31-A7C6E2B09D54}']
    function GetCount: Integer;
    /// <summary>Returns the definition of the state with the given index.</summary>
    function GetDef(AIndex: Integer): TKeenStateDef;
    /// <summary>Sets whether the state with the given index pushes objects to the floor.</summary>
    procedure SetPushToFloor(AIndex: Integer; AValue: Boolean);
    /// <summary>Number of states.</summary>
    property Count: Integer read GetCount;
    /// <summary>State definition with the given index.</summary>
    property Defs[AIndex: Integer]: TKeenStateDef read GetDef; default;
  end;

implementation

end.
