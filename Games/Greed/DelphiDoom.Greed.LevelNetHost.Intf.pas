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
unit DelphiDoom.Greed.LevelNetHost.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  DelphiDoom.Greed.Types;

type
  /// <summary>
  ///   What startover asks more in a net game; the host of the rules of the level answers it too (a game of one
  ///   player never asks)
  /// </summary>
  IGreedLevelNetHost = interface
    ['{6A0D4C97-E2B1-4F58-9C36-B17E5D80A243}']
    /// <summary>respawnplayer of utils.pas: a free start place, and the others are told (NetNewPlayerData)</summary>
    procedure RespawnPlayer;
  end;

implementation

end.
