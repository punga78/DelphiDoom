{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts of the user interface and of the    }
{  game around the levels                                                       }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.ControlPanel.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.UserTypes, DelphiDoom.Keen.Intf, DelphiDoom.Keen.Video.Intf, DelphiDoom.Keen.WorkingMap.Intf,
  DelphiDoom.Keen.GameHooks.Intf;

type
  /// <summary>US_ControlPanel</summary>
  IKeenControlPanel = interface
    ['{4B95E0A7-D362-4F18-8C5B-17A6D93E02F8}']
    /// <summary>
    ///   Runs the control panel until the player resumes, starts or loads a game. Leaving to the DOS is an
    ///   EKeenQuitException
    /// </summary>
    procedure Run;
    /// <summary>US_SetLoadSaveHooks</summary>
    procedure SetHooks(const AHooks: IKeenGameHooks);
  end;

implementation

end.
