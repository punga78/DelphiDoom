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
unit DelphiDoom.Greed.SpriteLogic.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  DelphiDoom.Greed.Types;

type
  /// <summary>What the sprites ask to the part of the game that moves the player</summary>
  IGreedSpriteHost = interface
    ['{7B0D4E62-C9A1-4F38-8E57-13A6D2F9B4C0}']
    /// <summary>
    ///   Thrust(angle, speed) of raven.pas: a shot pushes the player along its own angle. The result of the
    ///   original is not used by the sprites
    /// </summary>
    function ThrustPlayer(AAngle: Integer; ASpeed: TGreedFixed): Boolean;
  end;

implementation

end.
