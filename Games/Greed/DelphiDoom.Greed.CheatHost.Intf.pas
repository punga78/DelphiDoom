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
unit DelphiDoom.Greed.CheatHost.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  DelphiDoom.Greed.Types;

type
  /// <summary>What the secret codes ask of the rest of the game</summary>
  IGreedCheatHost = interface
    ['{D8E25F14-6B09-4A7C-91D3-2F5C0A84B6E7}']
    /// <summary>oldshots := -1</summary>
    procedure RefreshAmmo;
    /// <summary>gameepisode := n (m_defs.pas)</summary>
    procedure SetGameEpisode(AEpisode: Integer);
    /// <summary>newmap(map, 2)</summary>
    procedure NewMap(AMap, AActivate: Integer);
    /// <summary>INT_TimerHook(PlayerCommand): after a go code</summary>
    procedure RestoreTimerHook;
    /// <summary>loadweapon(n)</summary>
    procedure LoadWeapon(AWeapon: Integer);
  end;

implementation

end.
