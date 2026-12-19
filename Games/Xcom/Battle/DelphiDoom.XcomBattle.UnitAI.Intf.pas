{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape library - the small interfaces Derived from    }
{  OpenXcom (the OpenXcom Developers), available under the GNU General Public  }
{  License, version 3 or (at your option) any later version; see               }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattle.UnitAI.Intf;

{$I DelphiDoom.XcomBattle.inc}

interface

uses
  System.SysUtils, DelphiDoom.Yaml.Intf, DelphiDoom.XcomMod.Random;

type
  /// <summary>The part of AIModule that the saved game needs (AIModule is not ported yet)</summary>
  IXcomUnitAI = interface
    /// <summary>Saves the AI state as a YAML node.</summary>
    ['{2F8A9C14-6D37-4B05-91E3-A04C7B5D2E68}']
    function Save: IYamlNode;
    /// <summary>Resets the AI state.</summary>
    procedure Reset;
    /// <summary>Frees the patrol target.</summary>
    procedure FreePatrolTarget;
  end;

implementation

end.
