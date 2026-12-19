{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - contract between the game of the scenes and the   }
{  maker of the maps                                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.MapCheatTarget.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.War.Level.Types, DelphiDoom.War.Campaign.Types, DelphiDoom.War.Ui.SceneBase, DelphiDoom.War.MapUi.Types;

type
  /// <summary>
  ///   What the cheats that need the map ask of it (war_cheats.c: the ones that end the map, change the fog, send the player to
  ///   another map or choose what a click on the map does). The gold, the spells, the upgrades, the god mode and the speed
  ///   are the model's and the cheats reach them themselves
  /// </summary>
  IWarMapCheatTarget = interface
    ['{2F61A8D9-4C73-4E05-9B1A-6D3E70C85F42}']
    /// <summary>map->result = WAR_LEVEL_RESULT_WIN or LOSE: the map ends in the same update</summary>
    procedure ConcludeMap(AResult: TWarLevelResult);
    /// <summary>The end cheat: the map stops and the menu of the end of the demo opens</summary>
    procedure ShowDemoEnd;
    /// <summary>map->fowEnabled = !map->fowEnabled</summary>
    procedure ToggleFog;
    /// <summary>The skip cheats: the briefing of a map of the campaign after a second</summary>
    procedure SkipToBriefing(ARace: TWarRace; AMapType: Integer);
    /// <summary>map->editing.mode and pendingUnitType</summary>
    procedure SetEditing(AMode: TWarMapEditMode; AUnitType: Integer);
    /// <summary>Returns the current edit mode.</summary>
    function GetEditMode: TWarMapEditMode;
  end;

implementation

end.
