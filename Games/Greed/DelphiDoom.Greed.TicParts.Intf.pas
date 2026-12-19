{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - what the rules of the level ask of the game      }
{  Port of xGreed (Jim Valavanis): the calls of CheckItems,                     }
{  CheckHere, TimeUpdate, EndLevel, WarpAnim and Special_Code of raven.pas to   }
{  display.pas, d_ints.pas, d_disk.pas, d_video.pas, utils.pas and event.pas    }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.TicParts.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  DelphiDoom.Greed.Types;

type
  /// <summary>
  ///   The other parts of the game that one TimeUpdate runs, in the order of the original. The spawn areas, the
  ///   bonus item, the charge of the weapons and the sound of the doors are in TGreedLevelRules
  /// </summary>
  IGreedTicParts = interface
    ['{95D0E3F8-2A6B-47C1-B4E5-13C9F7A8D046}']
    /// <summary>UpdateMouse of d_ints.pas (three times in a TimeUpdate)</summary>
    procedure UpdateInput;
    /// <summary>UpdateSound of modplay.pas</summary>
    procedure UpdateSound;
    /// <summary>Process of event.pas: the zones of the script that are running (called only if there are any)</summary>
    procedure RunProcesses;
    /// <summary>memset(reallight, 0): the lights of the tiles are cleared before the sprites think</summary>
    procedure ClearTileLights;
    /// <summary>MoveSprites of sprites.pas</summary>
    procedure MoveSprites;
    /// <summary>CheckElevators of raven.pas (TGreedElevatorRules.Check with the player and fallrate)</summary>
    procedure CheckElevators;
  end;

implementation

end.
