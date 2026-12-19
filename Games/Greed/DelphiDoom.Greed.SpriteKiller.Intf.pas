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
unit DelphiDoom.Greed.SpriteKiller.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  DelphiDoom.Greed.Types;

type
  /// <summary>KillSprite of utils.pas</summary>
  IGreedSpriteKiller = interface
    ['{29E0C6A7-71B4-4D3F-8C95-E6A1F3B80D52}']
    /// <summary>KillSprite(sp, weapon): ASprite is the index in the pool of the sprites</summary>
    procedure KillSprite(ASprite, AWeapon: Integer);
  end;

implementation

end.
