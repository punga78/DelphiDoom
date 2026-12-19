{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.Actions.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>
  ///   The functions that the states call. The C has a pointer in each state; the table has the number of the
  ///   function (DelphiDoom.Keen.ActionIds) and this contract runs it. A function with no code is an
  ///   EKeenException when it is called: the game does not go on with a state that does nothing by mistake
  /// </summary>
  IKeenActions = interface
    ['{A17C60E5-3B94-4D82-96F0-C25D8E1B7A39}']
    /// <summary>think(ob)</summary>
    procedure Think(AAction: Word; AObject: PKeenObject);
    /// <summary>contact(ob, hit)</summary>
    procedure Contact(AAction: Word; AObject, AOther: PKeenObject);
    /// <summary>react(ob)</summary>
    procedure React(AAction: Word; AObject: PKeenObject);
  end;

implementation

end.
