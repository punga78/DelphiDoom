{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts of the user interface and of the    }
{  game around the levels                                                       }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.Game.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.UserTypes, DelphiDoom.Keen.Intf, DelphiDoom.Keen.Video.Intf, DelphiDoom.Keen.WorkingMap.Intf;

type
  /// <summary>The game of kd_demo.c and kd_play.c as the start screens see it</summary>
  IKeenGame = interface
    ['{38F6B2D5-C740-4A19-8E63-D1A57C09B4E6}']
    /// <summary>NewGame: three lives, the world map, no points</summary>
    procedure NewGame;
    /// <summary>GameLoop: the levels one after the other until the game is over, won or reset</summary>
    procedure GameLoop;
  end;

implementation

end.
