{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - the net game: the contracts                      }
{  Port of xGreed (Jim Valavanis): the routines that net.pas                    }
{  gives to the game and the ones of the game that it calls                     }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.NetHost.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  DelphiDoom.Greed.Types, DelphiDoom.Greed.SaveTypes;

type
  /// <summary>What net.pas calls of the other units of the game when a packet says so</summary>
  IGreedNetHost = interface
    ['{2F90D6B3-71E8-4C45-B3A7-6D5E18C4029A}']
    /// <summary>TryDoor(x, y) of raven.pas</summary>
    procedure TryDoor(ACenterX, ACenterY: TGreedFixed);
    /// <summary>CheckItems(tilex, tiley, false, chartype) of raven.pas: another player took what is on the tile</summary>
    procedure CheckItems(ATileX, ATileY: Integer; AUseIt: Boolean; ACharType: Integer);
    /// <summary>CheckHere(false, x, y, angle) of raven.pas: another player used a switch or a trigger</summary>
    procedure CheckHere(AUseIt: Boolean; ACenterX, ACenterY: TGreedFixed; AAngle: Integer);
    /// <summary>oldgoalitem := -1 (display.pas): the goal of the status bar is drawn again</summary>
    procedure RefreshGoalItem;
  end;

implementation

end.
