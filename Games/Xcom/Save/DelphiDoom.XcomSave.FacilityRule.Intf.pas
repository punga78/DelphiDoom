{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom saved game library - the rules a saved game asks of Mod    }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSave.FacilityRule.Intf;

{$I DelphiDoom.XcomSave.inc}

interface

type
  /// <summary>RuleBaseFacility as the saved game uses it: its type</summary>
  IXcomFacilityRule = interface
    /// <summary>Returns the type of the facility.</summary>
    ['{3C0B7F1A-5D52-4E0C-9A31-176000000004}']
    function FacilityType: string;
  end;

implementation

end.
