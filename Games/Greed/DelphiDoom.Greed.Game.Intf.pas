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
unit DelphiDoom.Greed.Game.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  DelphiDoom.Greed.Types;

type
  /// <summary>SoundEffect of modplay.pas: a sound of the world, heard from where the player is</summary>
  IGreedGameSound = interface
    ['{6D4A8E19-3F70-4B25-9E1C-A2B5D7046C38}']
    /// <summary>SoundEffect(n, variation, x, y): one of the GREED_SN_ sounds at a place of the map</summary>
    procedure SoundEffect(ASound, AVariation: Integer; AX, AY: TGreedFixed);
  end;

implementation

end.
