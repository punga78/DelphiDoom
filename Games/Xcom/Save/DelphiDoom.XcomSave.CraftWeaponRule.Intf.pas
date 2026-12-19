{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom saved game library - the rules a saved game asks of Mod    }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSave.CraftWeaponRule.Intf;

{$I DelphiDoom.XcomSave.inc}

interface

type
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
