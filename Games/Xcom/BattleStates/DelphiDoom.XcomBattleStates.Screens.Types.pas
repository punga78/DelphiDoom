{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape states library - the screens that the          }
{  battlescape opens (the "new XState(...)" of BattlescapeState and of         }
{  BattlescapeGame) and the sounds of the battle Derived from OpenXcom (the    }
{  OpenXcom Developers), available under the GNU General Public License,       }
{  version 3 or (at your option) any later version; see                        }
{  Games\Xcom\Formats\README.md for the license of this unit                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomBattleStates.Screens.Types;

{$I DelphiDoom.XcomBattleStates.inc}

interface

uses
  DelphiDoom.XcomEngine.State, DelphiDoom.XcomBattle.Model, DelphiDoom.XcomBattle.Action;

type
  /// <summary>
  ///   The saves the battlescape asks by itself (SaveType of SaveGameState): the quick save key, the autosave of
  ///   the turns, the save of an ironman game
  /// </summary>
  TXcomBattleSaveKind = (bskQuick, bskAuto, bskIronman);

implementation

end.
