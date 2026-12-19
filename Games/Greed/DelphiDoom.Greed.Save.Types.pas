{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - the contracts of the saved games                 }
{  Port of xGreed (Jim Valavanis)                                               }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.Save.Types;

{$I DelphiDoom.Greed.inc}

interface

uses
  System.SysUtils, DelphiDoom.Greed.SaveTypes;

type
  /// <summary>Which game of the family the saved games belong to: each has its own files (GAME1, GAME2, GAME3)</summary>
  TGreedGameVariant = (ggvDefault, ggvGame1, ggvGame2, ggvGame3);

implementation

end.
