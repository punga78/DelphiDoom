{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the owner of a weapon (contract)          }
{                                                                              }
{  What idWeapon asks of the idPlayer that holds it: the entity, the ammo of   }
{  the inventory, the change to the next best weapon and the callbacks of the  }
{  fire and of the script states. Written for the repository.                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.WeaponOwner.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.Entity;

type
  /// <summary>The player that holds a weapon, as idWeapon sees it (<c>owner</c>)</summary>
  ID3WeaponOwner = interface
    ['{4E9B2C71-0D63-4A58-9F1E-7B3C5A26D804}']
    /// <summary>The player entity; nil once the player is gone</summary>
    function GetOwnerEntity: TD3Entity;
    /// <summary>idWeapon::GetAmmoNumForName: the number of a kind of ammo (an error if it is unknown)</summary>
    function AmmoIndex(const AAmmoName: AnsiString): Integer;
    /// <summary>idInventory::HasAmmo( type, amount ) of the player</summary>
    function HasAmmo(const AAmmoType, AAmount: Integer): Integer;
    /// <summary>idInventory::UseAmmo of the player</summary>
    function UseAmmo(const AAmmoType, AAmount: Integer): Boolean;
    /// <summary>idPlayer::NextBestWeapon (the event <c>nextWeapon</c> of the weapon)</summary>
    procedure NextBestWeapon;
    /// <summary>idPlayer::AddProjectilesFired</summary>
    procedure AddProjectilesFired(const ACount: Integer);
    /// <summary>idPlayer::WeaponFireFeedback</summary>
    procedure WeaponFireFeedback;
    /// <summary>idPlayer::WeaponRisingCallback (the event <c>weaponRising</c>)</summary>
    procedure WeaponRisingCallback;
    /// <summary>idPlayer::WeaponLoweringCallback (the event <c>weaponLowering</c>)</summary>
    procedure WeaponLoweringCallback;
  end;

implementation

end.
