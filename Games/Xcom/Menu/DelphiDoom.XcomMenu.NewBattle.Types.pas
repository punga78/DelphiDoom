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
unit DelphiDoom.XcomMenu.NewBattle.Types;

{$I DelphiDoom.XcomMenu.inc}

interface

uses
  System.SysUtils, DelphiDoom.Yaml.Intf, DelphiDoom.XcomSave.Base, DelphiDoom.XcomSave.Craft, DelphiDoom.XcomSave.Ufo,
  DelphiDoom.XcomSave.MissionSite, DelphiDoom.XcomSave.AlienBase;

type
  /// <summary>
  ///   The battle that NewBattleState::btnOkClick gives to the BattlescapeGenerator. The objects belong to the
  ///   saved game of the session; only one of Base (a base defense, without craft), AlienBase, Ufo and Site is set
  /// </summary>
  TXcomNewBattleChoice = record
    /// <summary>The type of the deployment (for a UFO: STR_UFO_GROUND_ASSAULT or STR_UFO_CRASH_RECOVERY)</summary>
    MissionType: string;
    Craft: TXcomCraft;
    Base: TXcomBase;
    AlienBase: TXcomAlienBase;
    Ufo: TXcomUfo;
    Site: TXcomMissionSite;
    AlienRace: string;
    /// <summary>The terrain chosen in the list (BattlescapeGenerator::setTerrain)</summary>
    Terrain: string;
    /// <summary>0 (day) to 15 (night): setWorldShade</summary>
    Darkness: Integer;
    /// <summary>SavedBattleGame::setDepth: 0, or 1 to 3 under water</summary>
    Depth: Integer;
    /// <summary>setAlienItemlevel: the row of alienItemLevels</summary>
    AlienItemLevel: Integer;
  end;

implementation

end.
