{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - what the program of the game asks to its parts   }
{  Port of xGreed (Jim Valavanis): the contracts between the                    }
{  loop of startup, dointro and maingame, the screens and the host              }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.TicListener.Intf;

{$I DelphiDoom.Greed.inc}

interface

type
  /// <summary>Who wants to know that a tic of the program is about to run (a script that presses keys at a tic)</summary>
  IGreedTicListener = interface
    ['{A7D14E92-0B58-4C36-9F2A-3E85C61D07B4}']
    /// <summary>ATic is the number of the tic that runs now: the first is 1</summary>
    procedure TicStarting(ATic: Integer);
  end;

implementation

end.
