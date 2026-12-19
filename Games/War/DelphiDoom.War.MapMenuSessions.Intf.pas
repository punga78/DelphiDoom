{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - contract between the game of the scenes and the   }
{  maker of the maps                                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.MapMenuSessions.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.War.Level.Types, DelphiDoom.War.Campaign.Types, DelphiDoom.War.Ui.SceneBase, DelphiDoom.War.MapUi.Types;

type
  /// <summary>
  ///   What the Save and Load buttons of the menus of the map ask of the scene (the original has no handler for them).
  ///   Optional on a host of the menus, asked for with Supports: a host that does not have it leaves the buttons as the
  ///   original has them
  /// </summary>
  IWarMapMenuSessions = interface
    /// <summary>Saves the game.</summary>
    ['{D8B3F162-4E79-4A0D-9C85-61A7E2F40B93}']
    procedure SaveGame;
    /// <summary>Loads a saved game.</summary>
    procedure LoadGame;
  end;

implementation

end.
