{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts of the user interface and of the    }
{  game around the levels                                                       }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.HelpTexts.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.UserTypes, DelphiDoom.Keen.Intf, DelphiDoom.Keen.Video.Intf, DelphiDoom.Keen.WorkingMap.Intf;

type
  /// <summary>The texts of the help of the control panel (GAMETEXT, CONTEXT and STORY, linked in the original program)</summary>
  IKeenHelpTexts = interface
    ['{C3A7D5F1-8E46-4B09-92D3-5F1B60E8A7C2}']
    /// <summary>The text AIndex (0 the game, 1 the controls, 2 the story); false if it is not there</summary>
    function TryGetText(AIndex: Integer; out AText: TBytes): Boolean;
  end;

implementation

end.
