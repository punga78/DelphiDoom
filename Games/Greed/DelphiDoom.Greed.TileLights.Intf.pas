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
unit DelphiDoom.Greed.TileLights.Intf;

{$I DelphiDoom.Greed.inc}

interface

type
  /// <summary>
  ///   reallight: the light that the sprites leave on the tiles (shots, explosions, the heat of the monsters). The
  ///   heat sensor of the HUD shows it. In the program it is TGreedRenderState.RealLight of the renderer
  /// </summary>
  IGreedTileLights = interface
    ['{5A0E7C31-B84D-4F26-9D13-C7E2A6F80B49}']
    /// <summary>reallight[mapspot]; 0 for a tile outside the map</summary>
    function RealLight(AMapSpot: Integer): Integer;
  end;

implementation

end.
