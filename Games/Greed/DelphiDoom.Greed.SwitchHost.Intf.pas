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
unit DelphiDoom.Greed.SwitchHost.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  DelphiDoom.Greed.Types;

type
  /// <summary>What the use key (CheckHere) asks of the movement of the player</summary>
  IGreedSwitchHost = interface
    ['{41F8B6C2-D75A-4E03-9C1B-8E2A07F5D369}']
    /// <summary>TryDoor(cx, cy): a door near the place starts to open; the result is not used</summary>
    function TryDoor(ACenterX, ACenterY: TGreedFixed): Boolean;
  end;

implementation

end.
