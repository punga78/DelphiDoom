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
unit DelphiDoom.Greed.RenderMemory.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  System.SysUtils, DelphiDoom.Greed.Types, DelphiDoom.Greed.SaveTypes, DelphiDoom.Greed.Actor.Types,
  DelphiDoom.Greed.LinkedPool, DelphiDoom.Greed.World.Intf, DelphiDoom.Greed.Frame.Intf, DelphiDoom.Greed.Random,
  DelphiDoom.Greed.Render.Types, DelphiDoom.Greed.Spawner.Intf, DelphiDoom.Greed.SpriteLogic.Intf, DelphiDoom.Greed.Hud.Intf;

type
  /// <summary>
  ///   The variables that r_render.pas declares after reallight and that its compiler puts after it in memory, one
  ///   integer each: actionflag (which belongs to the game), then wallglow, wallglowindex, wallrotate, maplight,
  ///   wallflicker1 .. wallflicker4, wallflags, wallcycle, frameon and the first entries of framevalid. Optional
  ///   (asked with Supports): only who plays the game with the defect of the light written outside the map needs it
  /// </summary>
  IGreedRenderMemory = interface
    ['{91F3B6D4-2A7C-4E05-B8C1-5D60E4A927F3}']
    /// <summary>
    ///   The integer AOffset places after actionflag (1 is wallglow, 11 frameon, 12 framevalid[0]) gets AAmount
    ///   less. Nothing for an offset below 1 or past framevalid
    /// </summary>
    procedure SubtractAfterTileLights(AOffset, AAmount: Integer);
  end;

implementation

end.
