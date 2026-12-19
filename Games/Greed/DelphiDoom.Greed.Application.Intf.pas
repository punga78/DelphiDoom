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
unit DelphiDoom.Greed.Application.Intf;

{$I DelphiDoom.Greed.inc}

interface

type
  /// <summary>
  ///   The keys of the keyboard that the screens read (the menu, the title screens, the movies): each one by its
  ///   scan code of the original (SC_* of d_ints_h.pas, 0..127). The window gives the keys that are down, a script
  ///   gives the ones that it presses
  /// </summary>
  IGreedKeyboard = interface
    ['{5C2E8A31-6F07-4B94-A8D3-91E0B47C2F65}']
    /// <summary>True while the key with that scan code is down</summary>
    function IsDown(AScanCode: Integer): Boolean;
  end;

implementation

end.
