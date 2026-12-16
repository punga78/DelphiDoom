{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom saved game library - the rules a saved game asks of Mod    }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSave.Rules.Intf;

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

  /// <summary>RuleAlienMission as the saved game uses it: its type</summary>
  IXcomMissionRule = interface
    /// <summary>Returns the type of the mission.</summary>
    ['{3C0B7F1A-5D52-4E0C-9A31-176000000002}']
    function MissionType: string;
  end;

  /// <summary>RuleItem as the saved game uses it to name an item: its type</summary>
  IXcomItemRule = interface
    /// <summary>Returns the type of the item.</summary>
    ['{3C0B7F1A-5D52-4E0C-9A31-176000000003}']
    function ItemType: string;
  end;

  /// <summary>RuleBaseFacility as the saved game uses it: its type</summary>
  IXcomFacilityRule = interface
    /// <summary>Returns the type of the facility.</summary>
    ['{3C0B7F1A-5D52-4E0C-9A31-176000000004}']
    function FacilityType: string;
  end;

  /// <summary>RuleCraftWeapon as the saved game uses it: its type, ammo capacity and rearming rate</summary>
  IXcomCraftWeaponRule = interface
    /// <summary>Returns the type of the craft weapon.</summary>
    ['{3C0B7F1A-5D52-4E0C-9A31-176000000005}']
    function WeaponType: string;
    /// <summary>Returns the maximum ammo of the craft weapon.</summary>
    function AmmoMax: Integer;
    /// <summary>Returns the rearm rate of the craft weapon.</summary>
    function RearmRate: Integer;
  end;

implementation

end.
