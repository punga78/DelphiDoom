{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - what the HUD asks of the renderer                }
{  Port of xGreed (Jim Valavanis): the reallight array of                       }
{  r_render.pas as display.pas reads it                                         }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.Hud.Intf;

{$I DelphiDoom.Greed.inc}

interface

type
  /// <summary>
  ///   The light on the weapon in the hands: the choice of the color table at the start of
  ///   VI_DrawMaskedPicToBuffer2 (TGreedWeaponLight in the program)
  /// </summary>
  IGreedWeaponLight = interface
    ['{C2D94B60-7E15-4A83-B6F0-18A5E3D7C924}']
    /// <summary>The 256 colors of the light of the tile where the player stands (player.mapspot)</summary>
    function WeaponColormap(AMapSpot: Integer): PByte;
  end;

implementation

end.
