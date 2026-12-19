{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts of the user interface and of the    }
{  game around the levels                                                       }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.GameHooks.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.UserTypes, DelphiDoom.Keen.Intf, DelphiDoom.Keen.Video.Intf, DelphiDoom.Keen.WorkingMap.Intf;

type
  /// <summary>US_SetLoadSaveHooks: what the game does when the control panel loads, saves or restarts</summary>
  IKeenGameHooks = interface
    ['{6E0B93D4-F15A-4C72-A8D6-40C7E2B1953F}']
    /// <summary>LoadGame of kd_demo.c: the game after the header of the file; false if the data are not good</summary>
    function LoadGame(AStream: TStream): Boolean;
    /// <summary>SaveGame of kd_demo.c</summary>
    function SaveGame(AStream: TStream): Boolean;
    /// <summary>ResetGame of kd_demo.c</summary>
    procedure ResetGame;
  end;

implementation

end.
