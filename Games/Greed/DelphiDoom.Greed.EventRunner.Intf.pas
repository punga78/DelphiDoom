{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - what the parts of the game ask of each other     }
{  Port of xGreed (Jim Valavanis): the calls between                            }
{  raven.pas, spawn.pas, sprites.pas, event.pas, utils.pas and modplay.pas      }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.EventRunner.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  DelphiDoom.Greed.Types;

type
  /// <summary>RunEvent of event.pas: the scripts of the map</summary>
  IGreedEventRunner = interface
    ['{C3F9A0D4-5E17-4682-B0A9-7D4E2C15F86A}']
    /// <summary>
    ///   RunEvent(eval, netsend); netsend does nothing in the original either (its NetEvent is a comment): ANetSend
    ///   is kept for the order of the calls
    /// </summary>
    procedure RunEvent(AEvent: Integer; ANetSend: Boolean);
  end;

implementation

end.
