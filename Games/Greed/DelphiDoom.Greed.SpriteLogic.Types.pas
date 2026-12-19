{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - what the logic of the sprites asks to the game   }
{  Port of xGreed (Jim Valavanis): the calls of sprites.pas                     }
{  to raven.pas and the lights of the tiles of r_render.pas                     }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.SpriteLogic.Types;

{$I DelphiDoom.Greed.inc}

interface

uses
  DelphiDoom.Greed.Types;

type
  /// <summary>reallight of r_render.pas: the light that the objects take from each tile, for one frame</summary>
  TGreedTileLights = array[0..GREED_MAP_TILES - 1] of Integer;

  PGreedTileLights = ^TGreedTileLights;

implementation

end.
