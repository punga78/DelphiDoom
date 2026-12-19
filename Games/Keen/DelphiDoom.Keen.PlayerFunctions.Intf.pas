{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.PlayerFunctions.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>The functions of kd_keen.c that the rest of the game calls: the score box and the death of Keen</summary>
  IKeenPlayerFunctions = interface
    ['{19C5F7E2-B4A0-4D36-9E81-5A3D08C2F7B4}']
    /// <summary>SpawnScore</summary>
    procedure SpawnScore;
    /// <summary>FixScoreBox</summary>
    procedure FixScoreBox;
    /// <summary>KillKeen</summary>
    procedure KillKeen;
  end;

implementation

end.
