{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom menu library - what the New Battle screen asks of the      }
{  program: the battle it has set up, the equipment of the craft and where     }
{  its choices are kept Derived from OpenXcom (the OpenXcom Developers),       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version; see Games\Xcom\Formats\README.md for the license }
{  of this unit                                                                }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomMenu.NewBattle.Intf;

{$I DelphiDoom.XcomMenu.inc}

interface

uses
  System.SysUtils, DelphiDoom.Yaml.Intf, DelphiDoom.XcomSave.Base, DelphiDoom.XcomSave.Craft, DelphiDoom.XcomSave.Ufo,
  DelphiDoom.XcomSave.MissionSite, DelphiDoom.XcomSave.AlienBase,
  DelphiDoom.XcomMenu.NewBattle.Types;

type
  /// <summary>The screens and the battle that the New Battle screen opens: the menu library does not know them</summary>
  IXcomNewBattleNavigator = interface
    ['{B2A74E19-6C05-4D83-9E1F-176000000301}']
    /// <summary>CraftInfoState of the first craft of the base (the Equip Craft button)</summary>
    procedure EquipCraft(ABase: TXcomBase);
    /// <summary>BattlescapeGenerator::run and the BriefingState, over the states that are there</summary>
    procedure Launch(const AChoice: TXcomNewBattleChoice);
  end;

implementation

end.
