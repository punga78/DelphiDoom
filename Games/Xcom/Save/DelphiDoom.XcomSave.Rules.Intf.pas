{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom saved game library - the rules a saved game asks of Mod    }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSave.Rules.Intf;

{$I DelphiDoom.XcomSave.inc}

interface

type
  /// <summary>
  ///   AlienDeployment as the saved game uses it: its type, the name of the marker on the globe and the marker
  ///   icon. The ruleset (Mod) implements it; tests use a fake
  /// </summary>
  IXcomDeploymentRule = interface
    /// <summary>Returns the type of the deployment.</summary>
    ['{3C0B7F1A-5D52-4E0C-9A31-176000000001}']
    function DeploymentType: string;
    /// <summary>Returns the marker name of the deployment.</summary>
    function MarkerName: string;
    /// <summary>The marker sprite, -1 if none</summary>
    function MarkerIcon: Integer;
  end;

implementation

end.
