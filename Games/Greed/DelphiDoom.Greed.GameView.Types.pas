{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - what the game asks of who draws around the view  }
{  Port of xGreed (Jim Valavanis): the calls of raven.pas and                   }
{  utils.pas to display.pas, menu.pas, intro.pas, playfli.pas and d_video.pas   }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.GameView.Types;

{$I DelphiDoom.Greed.inc}

interface

uses
  System.SysUtils, DelphiDoom.Greed.Frame.Intf;

type
  /// <summary>
  ///   What UpdateView of raven.pas knows when the view of the level is drawn and the rest (the weapon, the status
  ///   bar, the message) goes over it. The picture of the weapon is drawn only when WeaponVisible is True (the
  ///   player is alive); a WeaponLump of -1 is a weapon without pictures
  /// </summary>
  TGreedViewOverlay = record
    /// <summary>player.angst &lt;&gt; 0</summary>
    WeaponVisible: Boolean;
    /// <summary>The lump of weaponpic[weapmode] (a pic_t)</summary>
    WeaponLump: Integer;
    /// <summary>weaponx and weapony: where the picture goes in the view</summary>
    WeaponX: Integer;
    WeaponY: Integer;
    /// <summary>weapmode: 0 is drawn with VI_DrawMaskedPicToBuffer2, the others with VI_DrawMaskedPicToBuffer</summary>
    WeaponMode: Integer;
    /// <summary>mapmode (0 none, 1 the map, 2 the map that turns), heatmode and motionmode</summary>
    MapMode: Integer;
    HeatMode: Boolean;
    MotionMode: Boolean;
    /// <summary>timecount when the view was drawn</summary>
    TimeCount: Integer;
    /// <summary>timecount &lt; RearViewTime: the box of the rear view camera is shown</summary>
    RearViewVisible: Boolean;
    /// <summary>
    ///   rearbuf before I_TranslateBuffer: the last picture of the rear view camera, 64 x 64 pixels as the renderer
    ///   made them (who draws turns its 0 into the color nearest to black, or the view shows through); nil until
    ///   the camera takes its first picture
    /// </summary>
    RearView: TBytes;
  end;

implementation

end.
