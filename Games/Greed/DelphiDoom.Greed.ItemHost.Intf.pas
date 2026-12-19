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
unit DelphiDoom.Greed.ItemHost.Intf;

{$I DelphiDoom.Greed.inc}

interface

uses
  DelphiDoom.Greed.Types;

type
  /// <summary>What the pickup of an item asks of the status bar, of the weapon in the hand and of the input</summary>
  IGreedItemHost = interface
    ['{7C19D5A3-0E46-4B82-B3F9-64A8E1D20C75}']
    /// <summary>oldinventory := -2; inventoryleft; inventoryright: the inventory is drawn again</summary>
    procedure RefreshInventory;
    /// <summary>oldshots := -1: the ammunition is drawn again</summary>
    procedure RefreshAmmo;
    /// <summary>loadweapon(n): the pictures of the weapon n</summary>
    procedure LoadWeapon(AWeapon: Integer);
    /// <summary>weaponpic[0].height: the height of the first picture of the weapon in the hand</summary>
    function GetWeaponPictureHeight: Integer;
    /// <summary>ResetMouse: the movement of the mouse that was not read yet is thrown away (a warp)</summary>
    procedure ResetMouse;
  end;

implementation

end.
