{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - what the program of the game asks to its parts   }
{  Port of xGreed (Jim Valavanis): the contracts between the                    }
{  loop of startup, dointro and maingame, the screens and the host              }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.Screens.Intf;

{$I DelphiDoom.Greed.inc}

interface

type
  /// <summary>
  ///   What the game asks of the program while it plays and that takes the screen for a while: the menus, the
  ///   briefings, the endings, the movies. Each call returns when the original routine would have returned
  /// </summary>
  IGreedScreens = interface
    ['{1F6A3D58-C92E-47B0-8A14-D07E5B93C2A6}']
    /// <summary>ShowMenu(0): the menu over the game; True if the player chose to quit</summary>
    function ShowMenu: Boolean;
    /// <summary>Shows the help screen.</summary>
    procedure ShowHelp;
    /// <summary>Shows the pause screen.</summary>
    procedure ShowPause;
    /// <summary>ShowQuit: True if the answer was yes</summary>
    function ConfirmQuit: Boolean;
    /// <summary>Shows the mission briefing of a map.</summary>
    /// <param name="AMap">Map index.</param>
    procedure MissionBriefing(AMap: Integer);
    /// <summary>Shows the end game sequence of an episode.</summary>
    /// <param name="AEpisode">Episode index.</param>
    procedure EndGame(AEpisode: Integer);
    /// <summary>The movie of a SPAWNFLI zone (0..2) and its line of text; the screen stays until the level restarts</summary>
    procedure PlayFli(AMovie: Integer);
    /// <summary>Starts the wait screen.</summary>
    procedure StartWait;
    /// <summary>Updates the wait screen.</summary>
    procedure UpdateWait;
    /// <summary>Ends the wait screen.</summary>
    procedure EndWait;
    /// <summary>EndLevel: the palette goes to black over the last picture, then the screen is cleared</summary>
    procedure FadeOutLevel;
    /// <summary>resetdisplay: what a movie left on the screen goes away</summary>
    procedure ReleaseScreen;
  end;

implementation

end.
