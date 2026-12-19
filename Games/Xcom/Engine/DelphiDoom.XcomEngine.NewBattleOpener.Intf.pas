{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - what the game keeps for the strategy      }
{  screens (the saved game of Game::getSavedGame) and how a new game starts    }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomEngine.NewBattleOpener.Intf;

{$I DelphiDoom.XcomEngine.inc}

interface

type
  /// <summary>
  ///   What the New Battle button of the main menu does (the mission generator: NewBattleState). The screen needs
  ///   the saved game, the battle generator and the screens of a craft, that the menu library does not know: the
  ///   program gives the game the object that opens it
  /// </summary>
  IXcomNewBattleOpener = interface
    /// <summary>Opens a new battle.</summary>
    ['{7E3B90D4-1C68-4A25-B9F0-176000000303}']
    procedure OpenNewBattle;
  end;

implementation

end.
