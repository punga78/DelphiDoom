{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - contracts of the attacks and the projectiles      }
{                                                                              }
{  Port of war1 (acoto87/war1), (c) 2019 Alejandro Coto Gutierrez, zlib        }
{  License (see Games\War\LICENSE-war1.txt). This is an altered version.       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.CombatServices.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.War.Model.Types;

type
  /// <summary>
  ///   The blows of the units and the part of the tic that comes after the states (the steps of the actions and the
  ///   flight of the projectiles). The slots are those of the pool
  /// </summary>
  IWarCombatServices = interface
    ['{A94C1E73-6D58-4B20-8F3A-1B7D2E90C5F6}']
    /// <summary>we_meleeAttack: a blow that hits 4 times in 5 (always for a catapult) with the damage of the unit</summary>
    procedure MeleeAttack(AAttackerSlot, ATargetSlot: Integer);
    /// <summary>we_rangeAttack: a projectile from the attacker to the target (a magic unit pays 2 mana, or goes idle)</summary>
    procedure RangeAttack(AAttackerSlot, ATargetSlot: Integer);
    /// <summary>wproj_createProjectile: the slot of the new entity, 0 if the pool is full</summary>
    function CreateProjectile(AProjectileType: Integer; ASourceId, ATargetId: Word; const AOrigin, ATarget: TWarVec2): Integer;
    /// <summary>wgrid_build of wmap_updateMap: the grid of the units that the attacks and the projectiles search in</summary>
    procedure BuildNearUnits;
    /// <summary>updateProjectiles of wmap_updateMap: the flight of every projectile</summary>
    procedure UpdateProjectiles;
    /// <summary>we_getNearUnits: the slots of the units within the distance (tiles) of the tile, from the grid of this tic</summary>
    procedure CollectNearUnits(const ATile: TWarVec2; ADistance: Integer; AResult: TList<Integer>);
    /// <summary>we_takeDamage</summary>
    procedure TakeDamage(ASlot, AMinDamage, ARndDamage: Integer);
    /// <summary>we_increaseUnitHp and we_decreaseUnitHp</summary>
    procedure IncreaseHp(ASlot, AHp: Integer);
    /// <summary>Decreases the hit points of the unit in the slot.</summary>
    procedure DecreaseHp(ASlot, AHp: Integer);
    /// <summary>we_decreaseUnitMana: False (and the message) if the unit has less</summary>
    function DecreaseMana(ASlot, AMana: Integer): Boolean;
    /// <summary>we_meleeWallAttack: a blow on the piece of wall of that index (4 times in 5, always for a catapult)</summary>
    procedure MeleeWallAttack(AAttackerSlot, APieceIndex: Integer);
    /// <summary>we_rangeWallAttack: a projectile from the attacker to the centre of the tile of the piece</summary>
    procedure RangeWallAttack(AAttackerSlot, AWallSlot, APieceIndex: Integer);
  end;

implementation

end.
