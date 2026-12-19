{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - what the game asks of the renderer of the view   }
{  Port of xGreed (Jim Valavanis): the globals of r_public,                     }
{  r_render and r_refdef that raven.pas, sprites.pas and event.pas write        }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.GameRendererFactory.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  System.SysUtils, DelphiDoom.Greed.Types, DelphiDoom.Greed.SaveTypes, DelphiDoom.Greed.Actor.Types,
  DelphiDoom.Greed.LinkedPool, DelphiDoom.Greed.World.Intf, DelphiDoom.Greed.Frame.Intf, DelphiDoom.Greed.Random,
  DelphiDoom.Greed.Render.Types, DelphiDoom.Greed.Spawner.Intf, DelphiDoom.Greed.SpriteLogic.Intf, DelphiDoom.Greed.Hud.Intf,
  DelphiDoom.Greed.GameRenderer.Intf;

type
  /// <summary>
  ///   Makes the renderer of a game. The game owns the list of the sprites, the clock of the tics and the sequence
  ///   of the random numbers, and the renderer of the original reads all three: so the game is made first and asks
  ///   for its renderer with them
  /// </summary>
  IGreedGameRendererFactory = interface
    /// <summary>Creates a renderer for the given sprites.</summary>
    ['{0E9A3D75-B4C2-4F18-96D0-C5A7E1B38F42}']
    function CreateRenderer(ASprites: TGreedLinkedPool<TGreedSprite>; const AClock: IGreedRenderClock;
      const ARandom: IGreedRandom): IGreedGameRenderer;
  end;

implementation

end.
