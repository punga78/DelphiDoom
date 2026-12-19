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
unit DelphiDoom.Greed.NetStart.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  DelphiDoom.Greed.Types, DelphiDoom.Greed.SaveTypes;

type
  /// <summary>
  ///   NetWaitStart cut in steps: the players tell each other who they are until player 0 says that everybody
  ///   knows everybody. The program calls Step while the clock of the game goes on
  /// </summary>
  IGreedNetStart = interface
    ['{C8417A2E-3B5D-4960-8E72-F4A09D1B6C35}']
    /// <summary>The beginning of NetWaitStart: nobody is known but this player; the time-out starts now</summary>
    procedure BeginWaitStart;
    /// <summary>
    ///   One turn of the loop of NetWaitStart. True when the game starts: the clock of the game is then at its
    ///   start, the others were told where the player is and the first packets were read. EGreedNetException after
    ///   10 minutes, or if somebody plays another map
    /// </summary>
    function WaitStartStep: Boolean;
  end;

implementation

end.
