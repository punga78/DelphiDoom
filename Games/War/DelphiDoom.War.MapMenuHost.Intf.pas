{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - contract between the game of the scenes and the   }
{  maker of the maps                                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.MapMenuHost.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.War.Level.Types, DelphiDoom.War.Campaign.Types, DelphiDoom.War.Ui.SceneBase, DelphiDoom.War.MapUi.Types;

type
  /// <summary>
  ///   What the menus of the map ask of the scene when a button leaves the map (war_map_menu.c): the other scene or map that
  ///   comes next, always after a second of black (wg_setNextScene and wg_setNextMap with a delay of 1)
  /// </summary>
  IWarMapMenuHost = interface
    ['{5B8E2F71-C3A4-4D06-9E18-7A4D0C26B953}']
    /// <summary>wmm_handleRestartRestart: the same map from the start</summary>
    procedure RestartMap;
    /// <summary>wmm_handleGameOverContinue: the next briefing, the same briefing again or the main menu</summary>
    procedure ContinueAfterGameOver;
    /// <summary>wmm_handleQuitMenu and wmm_handleDemoEndMenu: the main menu</summary>
    procedure ReturnToMainMenu;
    /// <summary>wmm_handleQuitQuit: the game ends</summary>
    procedure QuitGame;
  end;

implementation

end.
