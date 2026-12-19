{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts of the user interface and of the    }
{  game around the levels                                                       }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.LevelSetup.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.UserTypes, DelphiDoom.Keen.Intf, DelphiDoom.Keen.Video.Intf, DelphiDoom.Keen.WorkingMap.Intf;

type
  /// <summary>SetupGameLevel of kd_play.c: the map of gamestate.mapon becomes the level that is played</summary>
  IKeenLevelSetup = interface
    /// <summary>Returns the working map of the current level.</summary>
    ['{A9D3F7C1-2B64-4E08-B5A9-6F0E13C8D742}']
    function GetMap: IKeenWorkingMap;
    /// <summary>
    ///   Loads the map, gives it to the refresh manager and to the actors, patches the world map, spawns the
    ///   actors of the info plane. With ALoadNow it also fades the screen out, spawns the score box and puts the
    ///   view on the player (a saved game that is being loaded does that later)
    /// </summary>
    procedure SetupGameLevel(ALoadNow: Boolean);
    /// <summary>
    ///   fadecount = 0 and RF_SetRefreshHook(FadeAndUnhook): the screen fades in after two refreshes, when the
    ///   actors have drawn themselves on both pages
    /// </summary>
    procedure HookFadeIn;
    /// <summary>The view on the player (orgx, orgy of SetupGameLevel and GameLoop) and the limits of the sleep</summary>
    procedure CenterViewOnPlayer;
    /// <summary>The map that is played; nil before the first level</summary>
    property Map: IKeenWorkingMap read GetMap;
  end;

implementation

end.
