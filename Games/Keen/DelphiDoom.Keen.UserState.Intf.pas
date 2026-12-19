{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts of the user interface and of the    }
{  game around the levels                                                       }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.UserState.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.UserTypes, DelphiDoom.Keen.Intf, DelphiDoom.Keen.Video.Intf, DelphiDoom.Keen.WorkingMap.Intf;

type
  /// <summary>ingame, abortgame, loadedgame and restartgame of id_us.c: what the game and the control panel tell each other</summary>
  IKeenUserState = interface
    /// <summary>Tells whether a game is in progress.</summary>
    ['{91C4E8B0-3A27-4D56-B60F-E7D2195C8A43}']
    function GetInGame: Boolean;
    /// <summary>Sets whether a game is in progress.</summary>
    procedure SetInGame(AValue: Boolean);
    /// <summary>Tells whether the game was aborted.</summary>
    function GetAbortGame: Boolean;
    /// <summary>Sets whether the game was aborted.</summary>
    procedure SetAbortGame(AValue: Boolean);
    /// <summary>Tells whether a saved game was loaded.</summary>
    function GetLoadedGame: Boolean;
    /// <summary>Sets whether a saved game was loaded.</summary>
    procedure SetLoadedGame(AValue: Boolean);
    /// <summary>Returns the difficulty requested to restart the game.</summary>
    function GetRestartGame: TKeenGameDiff;
    /// <summary>Sets the difficulty requested to restart the game.</summary>
    procedure SetRestartGame(AValue: TKeenGameDiff);
    /// <summary>Whether a game is in progress.</summary>
    property InGame: Boolean read GetInGame write SetInGame;
    /// <summary>Whether the game was aborted.</summary>
    property AbortGame: Boolean read GetAbortGame write SetAbortGame;
    /// <summary>Whether a saved game was loaded.</summary>
    property LoadedGame: Boolean read GetLoadedGame write SetLoadedGame;
    /// <summary>Difficulty requested to restart the game.</summary>
    property RestartGame: TKeenGameDiff read GetRestartGame write SetRestartGame;
  end;

implementation

end.
