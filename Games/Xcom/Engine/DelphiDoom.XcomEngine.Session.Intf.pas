{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - what the game keeps for the strategy      }
{  screens (the saved game of Game::getSavedGame) and how a new game starts    }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomEngine.Session.Intf;

interface

type
  /// <summary>
  ///   What NewGameState does when OK is clicked (Mod::newSave, Game::setSavedGame, the geoscape and the screen of the
  ///   first base). The menu does not know the geoscape: the program gives the game the object that does it
  /// </summary>
  IXcomNewGameStarter = interface
    ['{4A9E21C7-5D03-4B86-A1F8-6C27E0B93D15}']
    /// <param name="ADifficulty">0 (beginner) to 4 (superhuman)</param>
    /// <summary>Starts a new game with the given difficulty level.</summary>
    procedure StartNewGame(ADifficulty: Integer; AIronman: Boolean);
  end;

  /// <summary>
  ///   What LoadGameState does when it has drawn its screen: loads the file as the saved game of the game and sets the
  ///   geoscape as the state (Game::setSavedGame and Game::setState). A file that cannot be loaded is an exception:
  ///   the message goes in the error window. The menu does not know the geoscape: the program gives the game this
  /// </summary>
  IXcomSavedGameLoader = interface
    /// <summary>Loads the saved game with the given file name.</summary>
    ['{4A9E21C7-5D03-4B86-A1F8-6C27E0B93D16}']
    procedure LoadGame(const AFileName: string);
  end;

  /// <summary>
  ///   What the pause menu needs of the saved game in progress (Game::getSavedGame() of ListSaveState, SaveGameState
  ///   and AbandonGameState): its name and ironman flag, writing it to a file of the folder of the saved games, and
  ///   leaving it for the main menu. The menu does not know the saved game: the program gives the game this
  /// </summary>
  IXcomSavedGameSaver = interface
    /// <summary>Tells whether the game is in ironman mode.</summary>
    ['{4A9E21C7-5D03-4B86-A1F8-6C27E0B93D17}']
    function IsIronman: Boolean;
    /// <summary>SavedGame::setName</summary>
    procedure SetName(const AName: string);
    /// <summary>Returns the name of the saved game.</summary>
    function GetName: string;
    /// <summary>SavedGame::save: an error is an exception whose message the error window shows</summary>
    procedure SaveGame(const AFileName: string);
    /// <summary>Game::setState(MainMenuState) and Game::setSavedGame(0): the saved game in progress is gone</summary>
    procedure AbandonGame;
  end;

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
