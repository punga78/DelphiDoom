{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - what the rules of the level ask of the game      }
{  Port of xGreed (Jim Valavanis): the calls of CheckItems,                     }
{  CheckHere, TimeUpdate, EndLevel, WarpAnim and Special_Code of raven.pas to   }
{  display.pas, d_ints.pas, d_disk.pas, d_video.pas, utils.pas and event.pas    }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.LevelHost.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  DelphiDoom.Greed.Types;

type
  /// <summary>What the rules of the level ask of the screen, of the lumps and of the loading of a map</summary>
  IGreedLevelHost = interface
    ['{0B73A9E6-C418-4D2F-A5B7-F6E08D3219CA}']
    /// <summary>oldgoalitem := -1: the goal item of the status bar is drawn again</summary>
    procedure RefreshGoalItem;
    /// <summary>totaleffecttime := n (display.pas): how long the special effect that starts now lasts</summary>
    procedure SetTotalEffectTime(ATics: Integer);
    /// <summary>CA_ReadLump(CA_GetNamedNum(name), colormaps): WARPLIGHTS while warping, LIGHTS after</summary>
    procedure LoadColorMaps(const ALumpName: string);
    /// <summary>SC.ambientlight</summary>
    function GetAmbientLight: Integer;
    /// <summary>
    ///   VI_FadeOut(0, 256, 0, 0, 0, 64); R_ClearRenderBuffer; the screen is cleared and the palette of the game
    ///   is set again: the end of a level, before the next map
    /// </summary>
    procedure FadeOutLevel;
    /// <summary>resetdisplay of display.pas</summary>
    procedure ResetDisplay;
    /// <summary>loadweapon(n)</summary>
    procedure LoadWeapon(AWeapon: Integer);
    /// <summary>newmap(map, activate) and INT_TimerHook(PlayerCommand)</summary>
    procedure NewMap(AMap, AActivate: Integer);
  end;

implementation

end.
