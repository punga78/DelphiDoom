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
unit DelphiDoom.Greed.PlayerHealth.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  DelphiDoom.Greed.Types;

type
  /// <summary>hurt, heal, medpaks and addscore of utils.pas, on the player of the game</summary>
  IGreedPlayerHealth = interface
    /// <summary>Hurts the player by the given amount.</summary>
    ['{F15C7B82-D946-40A3-B7E8-2A6D9C1E0F47}']
    procedure Hurt(AAmount: Integer);
    /// <summary>Heals the player by the given amount.</summary>
    procedure Heal(AAmount: Integer);
    /// <summary>Adds med packs to the player.</summary>
    procedure MedPaks(AAmount: Integer);
    /// <summary>Adds points to the score.</summary>
    procedure AddScore(AAmount: Integer);
  end;

implementation

end.
