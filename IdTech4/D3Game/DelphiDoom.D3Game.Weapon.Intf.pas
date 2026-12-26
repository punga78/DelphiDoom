{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the weapon of the player (contract)       }
{                                                                              }
{  What the fire of idWeapon (Event_LaunchProjectiles, the ammo events,        }
{  GetGlobalJointTransform) reads of the weapon entity and of its owner, and   }
{  the projectile that createProjectile left in the hand.                      }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Weapon.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.D3Game.Missile.Intf;

type
  /// <summary>The weapon entity and the player that holds it, as the fire of idWeapon sees them</summary>
  ID3WeaponHost = interface
    ['{8B3F61D2-4E07-4A95-B2C8-0D6E19A7F354}']
    /// <summary>The player (the owner of the projectiles and the entity the traces pass)</summary>
    function GetOwner: TObject;
    /// <summary>idInventory::HasAmmo of the owner: -1 for a weapon with no ammo, else the shots available</summary>
    function HasAmmo(const AAmmoType, AAmount: Integer): Integer;
    /// <summary>idInventory::UseAmmo of the owner</summary>
    function UseAmmo(const AAmmoType, AAmount: Integer): Boolean;
    /// <summary><c>owner->GetPhysics()->GetAbsBounds()</c></summary>
    function GetOwnerAbsBounds: TGeoBounds;
    /// <summary>idPlayer::AddProjectilesFired</summary>
    procedure AddProjectilesFired(const ACount: Integer);
    /// <summary>gameLocal.AlertAI( owner ): the monsters near the player hear the shot</summary>
    procedure AlertMonsters;
    /// <summary>idPlayer::WeaponFireFeedback</summary>
    procedure WeaponFireFeedback;
    /// <summary>The weapon entity is hidden (idEntity::IsHidden)</summary>
    function IsHidden: Boolean;
    /// <summary>
    ///   <c>SHADERPARM_DIVERSITY</c> and <c>SHADERPARM_TIMEOFFSET</c> of the weapon and of its world model, the time of
    ///   the last projectile fired that the materials of the gun read
    /// </summary>
    procedure SetFireShaderParms(const ADiversity, ATimeOffset: Single);
    /// <summary>
    ///   animator.GetJointTransform at gameLocal.time of the view model: false (outputs untouched) for no such joint
    /// </summary>
    function GetViewJointTransform(const AJoint: Integer; var AOffset: TIdVec3; var AAxis: TIdMat3): Boolean;
    /// <summary>
    ///   The joint of the world model (its animator at gameLocal.time) with the origin and the axis of its physics;
    ///   false with no world model or no such joint
    /// </summary>
    function GetWorldJointTransform(const AJoint: Integer; var AOffset: TIdVec3; var AAxis: TIdMat3;
      out AModelOrigin: TIdVec3; out AModelAxis: TIdMat3): Boolean;
    /// <summary><c>PostEventMS( &amp;EV_Weapon_EjectBrass, delay )</c></summary>
    procedure PostEjectBrass(const ADelay: Integer);
    /// <summary>idWeapon::MuzzleFlashLight (the light of the flash)</summary>
    procedure MuzzleFlashLight;
    /// <summary>
    ///   <c>projectileEnt</c> of Event_LaunchProjectiles: the projectile made by <c>createProjectile</c> (a grenade in
    ///   the hand), shown, unbound and forgotten by the weapon; nil if there is none. An entity that is not an
    ///   idProjectile is an error of the game
    /// </summary>
    function TakeHeldProjectile: ID3MissileProjectile;
  end;

implementation

end.
