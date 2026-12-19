{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.GameEvents.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>What happens in the game that is not the motion of the actors: the things that the C calls from the middle of a frame</summary>
  IKeenGameEvents = interface
    ['{C28E4D70-9A15-4F63-B0D7-3E58A1F96B24}']
    /// <summary>KillKeen</summary>
    procedure KillKeen;
    /// <summary>SD_PlaySound</summary>
    procedure PlaySound(ASound: Integer);
    /// <summary>CheckKeys at the end of a frame (status window, pause, control panel, debug keys)</summary>
    procedure CheckKeys;
    /// <summary>loadedgame: a saved game was loaded from the control panel, so the loop of the frames ends</summary>
    function IsGameLoaded: Boolean;
    /// <summary>FixScoreBox: the start of the loop of the frames (the bomb and the flower are drawn in the score box)</summary>
    procedure BeginPlay;
    /// <summary>godmode = 0: the cheat is off when Keen falls off the world</summary>
    procedure ClearGodMode;
    /// <summary>godmode: Keen cannot be killed</summary>
    function IsGodMode: Boolean;
    /// <summary>jumpcheat: the jump never runs out of time</summary>
    function IsJumpCheat: Boolean;
    /// <summary>The window of CheckEnterLevel (less than 12 bombs for King Boobus Tuber), then IN_Ack and RF_ForceRefresh</summary>
    procedure ShowNeedBombs;
  end;

implementation

end.
