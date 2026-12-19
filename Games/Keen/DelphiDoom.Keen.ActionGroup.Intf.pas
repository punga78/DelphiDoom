{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.ActionGroup.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>A group of the functions of the states: it says if the function is its own and runs it</summary>
  IKeenActionGroup = interface
    /// <summary>Runs the think routine of the action; returns True when the action belongs to this group.</summary>
    ['{7A93E2B4-1C05-4D78-9F6A-B3D81E04C259}']
    function TryThink(AAction: Word; AObject: PKeenObject): Boolean;
    /// <summary>Runs the contact routine of the action; returns True when the action belongs to this group.</summary>
    function TryContact(AAction: Word; AObject, AOther: PKeenObject): Boolean;
    /// <summary>Runs the react routine of the action; returns True when the action belongs to this group.</summary>
    function TryReact(AAction: Word; AObject: PKeenObject): Boolean;
  end;

implementation

end.
