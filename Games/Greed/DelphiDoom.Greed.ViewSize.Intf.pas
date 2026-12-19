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
unit DelphiDoom.Greed.ViewSize.Intf;

{$I DelphiDoom.Greed.inc}

interface

type
  /// <summary>The size of the view that the status bar shows (currentViewSize of the original, 0 .. 4)</summary>
  IGreedViewSize = interface
    /// <summary>Sets the size of the game view.</summary>
    /// <param name="ASize">New view size.</param>
    ['{E3B90C47-82A1-4D65-B7F0-5A2C84D91E36}']
    procedure SetSize(ASize: Integer);
  end;

implementation

end.
