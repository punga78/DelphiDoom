{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - what the game keeps for the strategy      }
{  screens (the saved game of Game::getSavedGame) and how a new game starts    }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomEngine.SavedGameLoader.Intf;

{$I DelphiDoom.XcomEngine.inc}

interface

type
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

implementation

end.
