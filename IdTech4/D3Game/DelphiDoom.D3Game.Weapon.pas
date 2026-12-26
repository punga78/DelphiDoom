{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idWeapon, the weapon entity of a player   }
{                                                                              }
{  Port of Doom 3 (id Software): game\Weapon.cpp (Spawn, SetOwner, Clear,      }
{  InitWorldModel, GetWeaponDef, Raise, PutAway, Reload, LowerWeapon,          }
{  RaiseWeapon, HideWeapon, ShowWeapon, BeginAttack, EndAttack, IsReady,       }
{  IsReloading, IsHolstered, EnterCinematic, ExitCinematic, PresentWeapon      }
{  reduced, the bodies of the script events). The fire and the ammo are in     }
{  TD3WeaponFire, the script states in TD3WeaponScript, the melee in           }
{  TD3WeaponMelee; Event_SetSkin, Event_CreateProjectile (the grenade in the   }
{  hand). Not ported: the muzzle smoke, the brass, the gui, the nozzle, the     }
{  network.                                                                    }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Weapon;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Scanner.IdDict,
  DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AnimatedEntity,
  DelphiDoom.D3Game.Animation.Intf, DelphiDoom.D3Game.Weapon.Fire, DelphiDoom.D3Game.Weapon.Script,
  DelphiDoom.D3Game.WeaponOwner.Intf, DelphiDoom.D3Game.PlayerWeapon.Intf, DelphiDoom.D3Game.PlayerView.Types,
  DelphiDoom.D3Game.WeaponView.Intf, DelphiDoom.D3Game.WeaponViewOwner.Intf,
  DelphiDoom.D3Game.Weapon.MuzzleRise, DelphiDoom.D3Game.WeaponFlashLight, DelphiDoom.D3Game.WeaponFlash.Types,
  DelphiDoom.D3Render.Defs.Intf, DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.Weapon.Melee,
  DelphiDoom.D3Game.SmokeEmitter.Intf, DelphiDoom.Decl.Particle.Intf;

type
  /// <summary>weaponStatus_t</summary>
  TD3WeaponStatus = (wpReady, wpOutOfAmmo, wpReload, wpHolstered, wpRising, wpLowering);

  /// <summary>
  ///   idWeapon: the weapon a player holds, one entity for all the weapons of the player. <c>GetWeaponDef</c> makes it
  ///   one of them (its view model, its fire, its script object); the player runs it every frame with
  ///   <c>PresentWeapon</c>, which runs its script. It does not think on its own.
  ///   <para>The player sees it as <c>ID3PlayerWeapon</c>, with no reference counting: the table of the game owns
  ///   the entity, as the game owns itself behind <c>ID3EntityGame</c>.</para>
  /// </summary>
  TD3Weapon = class(TD3AnimatedEntity, ID3PlayerWeapon, ID3WeaponView)
  strict private
    FOwner: ID3WeaponOwner;
    FScript: TD3WeaponScript;
    FFire: TD3WeaponFire;
    FWorldModel: TD3EntityPtr;
    // projectileEnt: the projectile of createProjectile, bound to the owner and hidden until the launch
    FProjectileEnt: TD3EntityPtr;
    FWeaponDefName: AnsiString;
    FStatus: TD3WeaponStatus;
    FHideTime: Integer;
    FHideDistance: Single;
    FHideStartTime: Integer;
    FHideStart: Single;
    FHideEnd: Single;
    FHideOffset: Single;
    FHide: Boolean;
    FDisabled: Boolean;
    FAnimDoneTime: Integer;
    FAllowDrop: Boolean;
    FLastAttack: Integer;
    FSoundHum: AnsiString;
    FIcon: AnsiString;
    FBarrelJointView: Integer;
    FFlashJointWorld: Integer;
    FBarrelJointWorld: Integer;
    FEjectJointWorld: Integer;
    FMuzzleRise: TD3WeaponMuzzleRise;
    FViewOffsets: TD3WeaponViewOffsets;
    FFlashLight: TD3WeaponFlashLight;
    FFlashJointView: Integer;
    FPlayerViewAxis: TIdMat3;
    FPlayerViewOrigin: TIdVec3;
    FMelee: TD3WeaponMelee;
    FSmoke: ID3SmokeEmitter;
    FStrikeSmokeName: AnsiString;
    FStrikeSmoke: IDeclParticle;
    procedure ReadStrikeSmoke(const ADef: TIdDict);
    procedure PresentStrikeSmoke;
    function RenderDefs: ID3RenderDefs;
    function FlashPlacement: TD3FlashPlacement;
    procedure CheckLightParm(const AParm: Integer);
    procedure CreateFire;
    procedure InitWorldModel(const ADef: TIdDict);
    procedure ResetShaderParms;
    procedure ClearSoundKeys;
    function Time: Integer;
    function OwnerEntity: TD3Entity;
    function WorldModelEntity: TD3AnimatedEntity;
    procedure RestoreWeaponDef(const AObjectName: AnsiString);
  protected
    /// <summary>IInterface without reference counting</summary>
    function QueryInterface(const AIID: TGUID; out AObj): HResult; stdcall;
    /// <summary>No reference counting: -1</summary>
    function _AddRef: Integer; stdcall;
    /// <summary>No reference counting: -1</summary>
    function _Release: Integer; stdcall;
  public
    /// <summary>The entity itself (ID3PlayerWeapon)</summary>
    function GetEntity: TD3Entity;
    /// <summary>The offsets of the view weapon and the zoom of the def (ID3WeaponView)</summary>
    function GetViewOffsets: TD3WeaponViewOffsets;
    /// <summary>The kick of a repeat firing weapon on the view model (MuzzleRise)</summary>
    property MuzzleRise: TD3WeaponMuzzleRise read FMuzzleRise;
    /// <summary>The muzzle flash lights (nil in a world that is not a game)</summary>
    property FlashLight: TD3WeaponFlashLight read FFlashLight;
    /// <summary>idWeapon::MuzzleFlashLight: the lights of the flash of a shot</summary>
    procedure MuzzleFlashLight;
    /// <summary>
    ///   A weapon with no def; its thread, world model and melee come at the spawn. <c>ASmoke</c> emits the strike
    ///   smoke of a melee (nil: the random number of EmitSmoke is drawn all the same and the smoke never ends)
    /// </summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
      const AAnimation: ID3Animation; const ASmoke: ID3SmokeEmitter = nil);
    /// <summary>~idWeapon: Clear, then the world model goes (not while the map goes: the table frees it)</summary>
    destructor Destroy; override;
    /// <summary>idWeapon::Spawn: the world model (an idAnimatedEntity) and the thread of the script</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   idWeapon::Save: the world model (as an entity pointer), the script (its thread, isLinked, the states), the
    ///   status, the hide, disabled, the time of the animation, allowDrop, lastAttack, the view axis of the player, the
    ///   projectile of createProjectile (as an entity pointer) and (T33) the name of the def, the joints and the part
    ///   of the fire that changes. The view model and its animator
    ///   are of idAnimatedEntity, the script object of the scripts; the muzzle rise, the flash light and the view
    ///   offsets are read again from the def (a flash that is on is not saved: it is a light of the renderer).
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>
    ///   idWeapon::Restore over the weapon of the player spawned again: the def of the save without its constructor
    /// </summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>idWeapon::Think: nothing, the player presents the weapon</summary>
    procedure Think; override;
    /// <summary>idWeapon::SetOwner: the weapon is <c>&lt;owner&gt;_weapon</c>, its world model <c>..._worldmodel</c></summary>
    procedure SetOwner(const AOwner: ID3WeaponOwner);
    /// <summary>
    ///   idWeapon::Clear: the script object goes (its destructor runs, not while the map goes), nothing is linked, the
    ///   weapon is holstered with no def, no ammo and no animation
    /// </summary>
    procedure Clear;
    /// <summary>
    ///   idWeapon::GetWeaponDef: the weapon becomes the entityDef of that name: its keys, its view model and joints,
    ///   the world model, the fire, the clip (full the first time, never more than the ammo), the script object of
    ///   <c>weapon_scriptobject</c> whose constructor runs now. An empty name leaves the weapon cleared.
    /// </summary>
    procedure GetWeaponDef(const AObjectName: AnsiString; const AAmmoInClip: Integer);
    /// <summary>
    ///   idWeapon::PresentWeapon (reduced): the view of the player, the offset of the lowered weapon, the place of
    ///   the view model, the script, the animation, the presentation
    /// </summary>
    procedure PresentWeapon(const AViewOrigin: TIdVec3; const AViewAxis: TIdMat3);
    /// <summary>idWeapon::Raise: WEAPON_RAISEWEAPON</summary>
    procedure RequestRaise;
    /// <summary>idWeapon::PutAway: WEAPON_LOWERWEAPON</summary>
    procedure PutAway;
    /// <summary>idWeapon::Reload: WEAPON_RELOAD</summary>
    procedure Reload;
    /// <summary>idWeapon::LowerWeapon: the view model starts to go down (hide)</summary>
    procedure LowerWeapon;
    /// <summary>idWeapon::RaiseWeapon: the weapon shows and the view model starts to come up</summary>
    procedure RaiseWeapon;
    /// <summary>idWeapon::HideWeapon: the weapon and its world model hide</summary>
    procedure HideWeapon;
    /// <summary>idWeapon::ShowWeapon: the weapon and its world model show</summary>
    procedure ShowWeapon;
    /// <summary>idWeapon::BeginAttack: WEAPON_ATTACK (the hum stops)</summary>
    procedure BeginAttack;
    /// <summary>idWeapon::EndAttack: WEAPON_ATTACK off (the hum starts again)</summary>
    procedure EndAttack;
    /// <summary>idWeapon::EnterCinematic: the state <c>EnterCinematic</c> runs once, the WEAPON_* go off, it lowers</summary>
    procedure EnterCinematic;
    /// <summary>idWeapon::ExitCinematic: the state <c>ExitCinematic</c> runs once, it raises</summary>
    procedure ExitCinematic;
    /// <summary>idWeapon::IsReady</summary>
    function IsReady: Boolean;
    /// <summary>idWeapon::IsReloading</summary>
    function IsReloading: Boolean;
    /// <summary>idWeapon::IsHolstered</summary>
    function IsHolstered: Boolean;
    /// <summary>idWeapon::IsLinked</summary>
    function IsLinked: Boolean;
    /// <summary>idWeapon::AmmoInClip</summary>
    function AmmoInClip: Integer;
    /// <summary>idWeapon::AmmoAvailable: the shots the inventory has (-1 for a weapon with no ammo)</summary>
    function AmmoAvailable: Integer;
    /// <summary>idWeapon::ClipSize</summary>
    function ClipSize: Integer;
    /// <summary>idWeapon::LowAmmo</summary>
    function LowAmmo: Integer;
    /// <summary>idWeapon::Icon: the key icon of the def</summary>
    function Icon: AnsiString;
    /// <summary>
    ///   idWeapon::ShowCrosshair. The original compares the name of the script state with idStr( WP_RISING ),
    ///   idStr( WP_LOWERING ) and idStr( WP_HOLSTERED ), the numbers of the enum as text ("4", "5", "3"): no state of
    ///   the scripts has those names, so it is true
    /// </summary>
    function ShowCrosshair: Boolean;
    /// <summary>idWeapon::SetPushVelocity</summary>
    procedure SetPushVelocity(const APushVelocity: TIdVec3);
    /// <summary>Event_WeaponState</summary>
    procedure EventWeaponState(const AStateName: AnsiString; const ABlendFrames: Integer);
    /// <summary>Event_WeaponReady</summary>
    procedure EventWeaponReady;
    /// <summary>Event_WeaponOutOfAmmo</summary>
    procedure EventWeaponOutOfAmmo;
    /// <summary>Event_WeaponReloading</summary>
    procedure EventWeaponReloading;
    /// <summary>Event_WeaponHolstered</summary>
    procedure EventWeaponHolstered;
    /// <summary>Event_WeaponRising</summary>
    procedure EventWeaponRising;
    /// <summary>Event_WeaponLowering</summary>
    procedure EventWeaponLowering;
    /// <summary>Event_PlayAnim (<c>ACycle</c>: Event_PlayCycle)</summary>
    procedure EventPlayAnim(const AChannel: Integer; const AAnimName: AnsiString; const ACycle: Boolean);
    /// <summary>Event_AnimDone</summary>
    function EventAnimDone(const ABlendFrames: Integer): Boolean;
    /// <summary>Event_Next: the owner changes to its next best weapon</summary>
    procedure EventNext;
    /// <summary>Event_AllowDrop</summary>
    procedure EventAllowDrop(const AAllow: Boolean);
    /// <summary>
    ///   Event_Flashlight: on, lightOn and the light at once (MuzzleFlashLight); off, the light goes at the next
    ///   present
    /// </summary>
    procedure EventFlashlight(const AEnable: Boolean);
    /// <summary>Event_GetLightParm: a parm out of 0..11 is an error of the game</summary>
    function EventGetLightParm(const AParm: Integer): Single;
    /// <summary>Event_SetLightParm: the parm of the two muzzle flash lights</summary>
    procedure EventSetLightParm(const AParm: Integer; const AValue: Single);
    /// <summary>Event_SetLightParms: the color and alpha of the two muzzle flash lights</summary>
    procedure EventSetLightParms(const ARed, AGreen, ABlue, AAlpha: Single);
    /// <summary>
    ///   idWeapon::AlertMonsters: the two traces of the flashlight; an entity hit is touched by the light (an idAI
    ///   wakes, an idTrigger is touched by the owner)
    /// </summary>
    procedure AlertMonstersWithFlashlight;
    /// <summary>idWeapon::Event_Melee: 1 when an entity that takes damage was hit (also given to the thread)</summary>
    function EventMelee: Integer;
    /// <summary>
    ///   idWeapon::Event_SetSkin: the skin of the view model ('' for none) and of the world model
    /// </summary>
    procedure EventSetSkin(const ASkinName: AnsiString);
    /// <summary>
    ///   idWeapon::Event_CreateProjectile: the entityDef of the projectile (<c>def_projectile</c>) spawned at the
    ///   origin of the weapon, bound to the owner and hidden, kept for the next launch (it replaces one kept before,
    ///   which stays bound and hidden, as in the original); nil if nothing spawned
    /// </summary>
    function EventCreateProjectile: TD3Entity;
    /// <summary>
    ///   The projectile of <c>EventCreateProjectile</c> for the launch (the projectileEnt of
    ///   Event_LaunchProjectiles): shown, unbound and forgotten; nil if there is none or it is gone
    /// </summary>
    function TakeHeldProjectile: TD3Entity;
    /// <summary>The projectile of createProjectile that waits for the launch; nil if none</summary>
    function HeldProjectile: TD3Entity;
    /// <summary>The melee (nil in a world that is not a game)</summary>
    property Melee: TD3WeaponMelee read FMelee;
    /// <summary>The script states</summary>
    property Script: TD3WeaponScript read FScript;
    /// <summary>The fire and the ammo</summary>
    property Fire: TD3WeaponFire read FFire;
    /// <summary>The owner; nil before SetOwner</summary>
    property Owner: ID3WeaponOwner read FOwner;
    /// <summary>The entityDef the weapon was made from; empty after Clear</summary>
    property WeaponDefName: AnsiString read FWeaponDefName;
    /// <summary>status</summary>
    property Status: TD3WeaponStatus read FStatus;
    /// <summary>hide: the view model is lowered or going down</summary>
    property Lowered: Boolean read FHide;
    /// <summary>animDoneTime</summary>
    property AnimDoneTime: Integer read FAnimDoneTime;
    /// <summary>lastAttack</summary>
    property LastAttack: Integer read FLastAttack;
    /// <summary>The world model; nil if none</summary>
    function GetWorldModel: TD3Entity;
    /// <summary>gameLocal.time (0 in a world that is not a game)</summary>
    function WeaponTime: Integer;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds,
  DelphiDoom.IdLib.Math.Math, DelphiDoom.Models.Anim.Blend.Types,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Missile.Intf, DelphiDoom.D3Game.Weapon.Intf,
  DelphiDoom.D3Game.ShotWorld, DelphiDoom.D3Game.PlayerGame.Intf, DelphiDoom.D3Game.AIAlert,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.Weapon.MeleeHost,
  DelphiDoom.D3Game.Projectile, DelphiDoom.D3Game.ProjectileHandle;

type
  /// <summary>The weapon and its owner as the fire sees them (idWeapon and owner of Event_LaunchProjectiles)</summary>
  TD3WeaponFireHost = class(TInterfacedObject, ID3WeaponHost)
  strict private
    // the weapon owns the fire that owns the host: a bare pointer
    FWeapon: TD3Weapon;
    // the game is not counted (it outlives its entities)
    FGame: ID3EntityGame;
  public
    constructor Create(const AWeapon: TD3Weapon; const AGame: ID3EntityGame);
    function GetOwner: TObject;
    function HasAmmo(const AAmmoType, AAmount: Integer): Integer;
    function UseAmmo(const AAmmoType, AAmount: Integer): Boolean;
    function GetOwnerAbsBounds: TGeoBounds;
    procedure AddProjectilesFired(const ACount: Integer);
    procedure AlertMonsters;
    procedure WeaponFireFeedback;
    function IsHidden: Boolean;
    procedure SetFireShaderParms(const ADiversity, ATimeOffset: Single);
    function GetViewJointTransform(const AJoint: Integer; var AOffset: TIdVec3; var AAxis: TIdMat3): Boolean;
    function GetWorldJointTransform(const AJoint: Integer; var AOffset: TIdVec3; var AAxis: TIdMat3;
      out AModelOrigin: TIdVec3; out AModelAxis: TIdMat3): Boolean;
    procedure PostEjectBrass(const ADelay: Integer);
    procedure MuzzleFlashLight;
    function TakeHeldProjectile: ID3MissileProjectile;
  end;

const
  SAnimatedEntityClass = 'idAnimatedEntity';
  SWeaponName = '%s_weapon';
  SWorldModelName = '%s_weapon_worldmodel';
  SSoundPrefix = 'snd_';
  SEnterCinematicState = 'EnterCinematic';
  SExitCinematicState = 'ExitCinematic';

  SUnknownEntityDef = 'Unknown entityDef ''%s''';
  SUnknownProjectile = 'Unknown projectile ''%s'' in weapon ''%s''';
  SUnknownMelee = 'Unknown melee ''%s''';
  SUnknownAmmoType = 'Unknown ammotype in object ''%s''';
  SNoScriptObject = 'No ''weapon_scriptobject'' set on ''%s''.';
  SScriptObjectNotFound = 'Script object ''%s'' not found on weapon ''%s''.';
  SMissingAnim = 'missing ''%s'' animation on ''%s'' (%s)';
  SSaveWorldModel: AnsiString = 'idWeapon::Restore: the world model is not the one of the save';
  SSaveStatus = 'idWeapon::Restore: invalid status (%d)';
  SSaveWeaponDef: AnsiString = 'idWeapon::Restore: the weapon of the restored map has a def, the save has none';
  SSaveFlash: AnsiString = 'idWeapon::Restore: the muzzle flash of the weapon is not the one of the save';
  SSaveMelee: AnsiString = 'idWeapon::Restore: the melee of the weapon is not the one of the save';
  SStrikeSmokeKey = 'smoke_strike';
  SShaderParmRange = 'shader parm index (%d) out of range';
  SNotAProjectile = '''%s'' is not an idProjectile';
  // idGameLocal::SpawnEntityDef of the empty projectileDict of a weapon with no projectile
  SNoClassName: AnsiString = 'Entity has no classname';
  SClassNameKey = 'classname';

  // SEC2MS is idMath::FtoiFast: round to nearest
  SEC_TO_MS: Single = 1000.0;
  DEFAULT_HIDE_TIME = 300;
  DEFAULT_HIDE_DISTANCE: Single = -15.0;

{ TD3WeaponFireHost }

constructor TD3WeaponFireHost.Create(const AWeapon: TD3Weapon; const AGame: ID3EntityGame);
begin
  inherited Create;
  FWeapon := AWeapon;
  FGame := AGame;
end;

function TD3WeaponFireHost.GetOwner: TObject;
begin
  Result := nil;
  if Assigned(FWeapon.Owner) then
    Result := FWeapon.Owner.GetOwnerEntity;
end;

function TD3WeaponFireHost.HasAmmo(const AAmmoType, AAmount: Integer): Integer;
begin
  Result := 0;
  if Assigned(FWeapon.Owner) then
    Result := FWeapon.Owner.HasAmmo(AAmmoType, AAmount);
end;

function TD3WeaponFireHost.UseAmmo(const AAmmoType, AAmount: Integer): Boolean;
begin
  Result := Assigned(FWeapon.Owner) and FWeapon.Owner.UseAmmo(AAmmoType, AAmount);
end;

function TD3WeaponFireHost.GetOwnerAbsBounds: TGeoBounds;
var
  LOwner: TObject;
  LMin, LMax: TIdVec3;
begin
  Result.Clear;
  LOwner := GetOwner;
  if not (LOwner is TD3Entity) then
    Exit;
  LMin := TD3Entity(LOwner).GetPhysics.GetAbsBoundsMin;
  LMax := TD3Entity(LOwner).GetPhysics.GetAbsBoundsMax;
  Result := TGeoBounds.Make(TGeoVec3.Make(LMin.X, LMin.Y, LMin.Z), TGeoVec3.Make(LMax.X, LMax.Y, LMax.Z));
end;

procedure TD3WeaponFireHost.AddProjectilesFired(const ACount: Integer);
begin
  if Assigned(FWeapon.Owner) then
    FWeapon.Owner.AddProjectilesFired(ACount);
end;

procedure TD3WeaponFireHost.AlertMonsters;
var
  LOwner: TObject;
begin
  // wake up nearby monsters (gameLocal.AlertAI( owner ))
  LOwner := GetOwner;
  if LOwner is TD3Entity then
    TD3AIAlert.Notify(FGame, TD3Entity(LOwner));
end;

procedure TD3WeaponFireHost.WeaponFireFeedback;
begin
  if Assigned(FWeapon.Owner) then
    FWeapon.Owner.WeaponFireFeedback;
end;

function TD3WeaponFireHost.IsHidden: Boolean;
begin
  Result := FWeapon.IsHidden;
end;

procedure TD3WeaponFireHost.SetFireShaderParms(const ADiversity, ATimeOffset: Single);
var
  LWorldModel: TD3Entity;
begin
  FWeapon.SetShaderParm(D3_SHADERPARM_ACTIVE, ADiversity);
  FWeapon.SetShaderParm(D3_SHADERPARM_TIMEOFFSET, ATimeOffset);
  LWorldModel := FWeapon.GetWorldModel;
  if Assigned(LWorldModel) then
  begin
    LWorldModel.SetShaderParm(D3_SHADERPARM_ACTIVE, ADiversity);
    LWorldModel.SetShaderParm(D3_SHADERPARM_TIMEOFFSET, ATimeOffset);
  end;
end;

function TD3WeaponFireHost.GetViewJointTransform(const AJoint: Integer; var AOffset: TIdVec3;
  var AAxis: TIdMat3): Boolean;
var
  LOffset: TIdVec3;
  LAxis: TIdMat3;
begin
  Result := FWeapon.Animator.GetJointTransform(AJoint, FWeapon.WeaponTime, LOffset, LAxis);
  if Result then
  begin
    AOffset := LOffset;
    AAxis := LAxis;
  end;
end;

function TD3WeaponFireHost.GetWorldJointTransform(const AJoint: Integer; var AOffset: TIdVec3; var AAxis: TIdMat3;
  out AModelOrigin: TIdVec3; out AModelAxis: TIdMat3): Boolean;
var
  LWorldModel: TD3Entity;
  LOffset: TIdVec3;
  LAxis: TIdMat3;
begin
  AModelOrigin.Zero;
  AModelAxis := TIdMat3.Identity;
  LWorldModel := FWeapon.GetWorldModel;
  Result := (LWorldModel is TD3AnimatedEntity) and
    TD3AnimatedEntity(LWorldModel).Animator.GetJointTransform(AJoint, FWeapon.WeaponTime, LOffset, LAxis);
  if not Result then
    Exit;
  AOffset := LOffset;
  AAxis := LAxis;
  AModelOrigin := LWorldModel.GetPhysics.GetOrigin;
  AModelAxis := LWorldModel.GetPhysics.GetAxis;
end;

procedure TD3WeaponFireHost.PostEjectBrass(const ADelay: Integer);
begin
  // the brass (idDebris) is not ported: EV_Weapon_EjectBrass is not posted
end;

procedure TD3WeaponFireHost.MuzzleFlashLight;
begin
  FWeapon.MuzzleFlashLight;
end;

function TD3WeaponFireHost.TakeHeldProjectile: ID3MissileProjectile;
var
  LEntity: TD3Entity;
begin
  Result := nil;
  LEntity := FWeapon.TakeHeldProjectile;
  if not Assigned(LEntity) then
    Exit;
  if not (LEntity is TD3Projectile) then
    FWeapon.World.Error(AnsiString(Format(SNotAProjectile, [string(FWeapon.Fire.ProjectileDefName)])));
  Result := TD3ProjectileHandle.Create(FGame, TD3Projectile(LEntity));
end;

{ TD3Weapon }

constructor TD3Weapon.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
  const AAnimation: ID3Animation; const ASmoke: ID3SmokeEmitter);
begin
  inherited Create(AWorld, AEventCanceller, AAnimation);
  FSmoke := ASmoke;
  FBarrelJointView := D3_INVALID_JOINT;
  FFlashJointWorld := D3_INVALID_JOINT;
  FBarrelJointWorld := D3_INVALID_JOINT;
  FEjectJointWorld := D3_INVALID_JOINT;
  FAllowDrop := True;
  FMuzzleRise := TD3WeaponMuzzleRise.Create;
  FFlashJointView := D3_INVALID_JOINT;
  FPlayerViewAxis := TIdMat3.Identity;
  FViewOffsets := TD3WeaponViewOffsets.Cleared;
end;

destructor TD3Weapon.Destroy;
var
  LWorldModel: TD3Entity;
begin
  if Assigned(FScript) then
    Clear;
  LWorldModel := GetWorldModel;
  if Assigned(LWorldModel) and Assigned(Game) and not Game.IsShuttingDown then
    LWorldModel.Free;
  FreeAndNil(FFire);
  FreeAndNil(FScript);
  FreeAndNil(FMuzzleRise);
  FreeAndNil(FFlashLight);
  FreeAndNil(FMelee);
  FStrikeSmoke := nil;
  FSmoke := nil;
  FOwner := nil;
  inherited Destroy;
end;

class procedure TD3Weapon.SpawnClass(const AInstance: TD3Class);
var
  LWeapon: TD3Weapon;
  LWorldModel: TD3Entity;
begin
  LWeapon := TD3Weapon(AInstance);
  if not Assigned(LWeapon.Game) then
    Exit;
  // setup the world model
  LWorldModel := LWeapon.Game.SpawnEntityClass(SAnimatedEntityClass, nil);
  LWeapon.FWorldModel := TD3EntityPtr.Make(LWeapon.Game, LWorldModel);
  LWeapon.FScript := TD3WeaponScript.Create(LWeapon.Game.GetActorScripts, LWeapon.World, LWeapon.EntityNumber);
  LWeapon.FFlashLight := TD3WeaponFlashLight.Create(TD3GameShotWorld.Create(LWeapon.Game, LWeapon.World));
  LWeapon.FMelee := TD3WeaponMelee.Create(TD3WeaponMeleeGameHost.Create(LWeapon.Game, LWeapon.World, LWeapon,
    function: ID3WeaponOwner
    begin
      Result := LWeapon.FOwner;
    end));
  LWeapon.CreateFire;
  // the constructor of the original clears the weapon before the spawn: the thread did not exist then
  LWeapon.Clear;
end;

class procedure TD3Weapon.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LWeapon: TD3Weapon;
begin
  LWeapon := TD3Weapon(AInstance);
  // the world model is an entity of the save (its own state is saved by its classes)
  ASave.WriteInt(LWeapon.FWorldModel.Value);
  LWeapon.FScript.SaveTo(ASave);
  ASave.WriteInt(Ord(LWeapon.FStatus));
  ASave.WriteInt(LWeapon.FHideTime);
  ASave.WriteFloat(LWeapon.FHideDistance);
  ASave.WriteInt(LWeapon.FHideStartTime);
  ASave.WriteFloat(LWeapon.FHideStart);
  ASave.WriteFloat(LWeapon.FHideEnd);
  ASave.WriteFloat(LWeapon.FHideOffset);
  ASave.WriteBool(LWeapon.FHide);
  ASave.WriteBool(LWeapon.FDisabled);
  ASave.WriteInt(LWeapon.FAnimDoneTime);
  ASave.WriteBool(LWeapon.FAllowDrop);
  ASave.WriteInt(LWeapon.FLastAttack);
  ASave.WriteMat3(LWeapon.FPlayerViewAxis);
  ASave.WriteVec3(LWeapon.FPlayerViewOrigin);
  // projectileEnt (WriteObject in the original): the grenade in the hand, an entity born after the map
  ASave.WriteInt(LWeapon.FProjectileEnt.Value);
  // T33: the weapon in the hands, its joints and what of its fire changes (the def gives the rest again)
  ASave.WriteString(LWeapon.FWeaponDefName);
  if LWeapon.FWeaponDefName = '' then
    Exit;
  ASave.WriteJoint(LWeapon.FBarrelJointView);
  ASave.WriteJoint(LWeapon.FFlashJointView);
  ASave.WriteJoint(LWeapon.FFlashJointWorld);
  ASave.WriteJoint(LWeapon.FBarrelJointWorld);
  ASave.WriteJoint(LWeapon.FEjectJointWorld);
  LWeapon.FFire.SaveTo(ASave);
  // the muzzle flash of the last shot or the flashlight that is on (lightOn is of the fire; the kick is kick_endtime
  // of the fire; its time, angles and offset are of the def and are read again with it)
  ASave.WriteBool(Assigned(LWeapon.FFlashLight));
  if Assigned(LWeapon.FFlashLight) then
    LWeapon.FFlashLight.SaveTo(ASave);
  // the melee and its strike (the def of the melee is read again with the weapon)
  ASave.WriteBool(Assigned(LWeapon.FMelee));
  if Assigned(LWeapon.FMelee) then
    LWeapon.FMelee.SaveTo(ASave);
end;

class procedure TD3Weapon.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LWeapon: TD3Weapon;
  LStatus: Integer;
  LName: AnsiString;
begin
  LWeapon := TD3Weapon(AInstance);
  // the player spawned again has spawned the weapon and its world model again: the same entity, or the save is not
  // of this map
  if ARestore.ReadInt <> LWeapon.FWorldModel.Value then
    ARestore.Error(SSaveWorldModel);
  LWeapon.FScript.RestoreFrom(ARestore);
  LStatus := ARestore.ReadInt;
  if (LStatus < Ord(Low(TD3WeaponStatus))) or (LStatus > Ord(High(TD3WeaponStatus))) then
    ARestore.Error(AnsiString(Format(SSaveStatus, [LStatus])));
  LWeapon.FStatus := TD3WeaponStatus(LStatus);
  LWeapon.FHideTime := ARestore.ReadInt;
  LWeapon.FHideDistance := ARestore.ReadFloat;
  LWeapon.FHideStartTime := ARestore.ReadInt;
  LWeapon.FHideStart := ARestore.ReadFloat;
  LWeapon.FHideEnd := ARestore.ReadFloat;
  LWeapon.FHideOffset := ARestore.ReadFloat;
  LWeapon.FHide := ARestore.ReadBool;
  LWeapon.FDisabled := ARestore.ReadBool;
  LWeapon.FAnimDoneTime := ARestore.ReadInt;
  LWeapon.FAllowDrop := ARestore.ReadBool;
  LWeapon.FLastAttack := ARestore.ReadInt;
  LWeapon.FPlayerViewAxis := ARestore.ReadMat3;
  LWeapon.FPlayerViewOrigin := ARestore.ReadVec3;
  LWeapon.FProjectileEnt := TD3EntityPtr.FromValue(ARestore.ReadInt);
  LName := ARestore.ReadString;
  if LName = '' then
  begin
    if LWeapon.FWeaponDefName <> '' then
      ARestore.Error(SSaveWeaponDef);
    Exit;
  end;
  LWeapon.FBarrelJointView := ARestore.ReadJoint;
  LWeapon.FFlashJointView := ARestore.ReadJoint;
  LWeapon.FFlashJointWorld := ARestore.ReadJoint;
  LWeapon.FBarrelJointWorld := ARestore.ReadJoint;
  LWeapon.FEjectJointWorld := ARestore.ReadJoint;
  LWeapon.RestoreWeaponDef(LName);
  LWeapon.FFire.RestoreFrom(ARestore);
  if ARestore.ReadBool <> Assigned(LWeapon.FFlashLight) then
    ARestore.Error(SSaveFlash);
  if Assigned(LWeapon.FFlashLight) then
    LWeapon.FFlashLight.RestoreFrom(ARestore, LWeapon.RenderDefs);
  if ARestore.ReadBool <> Assigned(LWeapon.FMelee) then
    ARestore.Error(SSaveMelee);
  if Assigned(LWeapon.FMelee) then
    LWeapon.FMelee.RestoreFrom(ARestore);
end;

procedure TD3Weapon.RestoreWeaponDef(const AObjectName: AnsiString);
var
  LDef: ID3EntityDef;
  LDict: TIdDict;
  LAmmoType: Integer;
  LOwner: TD3Entity;
  LWorldModel: TD3AnimatedEntity;
begin
  // the parts of GetWeaponDef that come from the def: the view model (set by idAnimatedEntity::Restore), the script
  // object (restored with the scripts), the spawn args (of idEntity::Restore), the joints, the hide and the clip (of
  // the save) are not done again, nor is the constructor of the script object run
  FWeaponDefName := AObjectName;
  LDef := World.FindEntityDef(AObjectName);
  if not Assigned(LDef) then
    World.Error(AnsiString(Format(SUnknownEntityDef, [string(AObjectName)])));
  LDict := LDef.GetDict;
  LAmmoType := 0;
  if Assigned(FOwner) then
    LAmmoType := FOwner.AmmoIndex(LDict.GetString('ammoType'));
  FFire.ReadWeaponDef(AObjectName, LDict, LAmmoType, FBarrelJointView, 0);
  FMuzzleRise.ReadWeaponDef(LDict);
  // the melee def and the strike smoke (the strike itself comes from the save)
  ReadStrikeSmoke(LDict);
  // the original saves icon (Weapon.cpp): it is always the one of the def
  FIcon := LDict.GetString('icon');
  LOwner := OwnerEntity;
  if Assigned(FFlashLight) and Assigned(LOwner) then
    FFlashLight.ReadWeaponDef(LDict, LOwner.EntityNumber);
  FViewOffsets := TD3WeaponViewOffsets.FromWeaponDef(LDict);
  FSoundHum := SpawnArgs.GetString('snd_hum');
  // the world model is restored after the weapon (its number comes after): it gets its model there; what
  // InitWorldModel does to its physics is done now, before its physics is read
  LWorldModel := WorldModelEntity;
  if Assigned(LWorldModel) and (LDict.GetString('model_world') <> '') and (LDict.GetString('joint_attach') <> '') then
  begin
    LWorldModel.GetPhysics.SetContents(0);
    LWorldModel.GetPhysics.SetClipModel(nil);
  end;
end;

procedure TD3Weapon.ReadStrikeSmoke(const ADef: TIdDict);
var
  LMeleeDef: ID3EntityDef;
  LMeleeDict: TIdDict;
begin
  FStrikeSmokeName := ADef.GetString(SStrikeSmokeKey);
  FStrikeSmoke := nil;
  if (FStrikeSmokeName <> '') and Assigned(FSmoke) then
    FStrikeSmoke := FSmoke.FindSmoke(FStrikeSmokeName);
  if not Assigned(FMelee) then
    Exit;
  LMeleeDict := nil;
  if ADef.GetString('def_melee') <> '' then
  begin
    LMeleeDef := World.FindEntityDef(ADef.GetString('def_melee'));
    if Assigned(LMeleeDef) then
      LMeleeDict := LMeleeDef.GetDict;
  end;
  FMelee.ReadWeaponDef(ADef, LMeleeDict);
end;

procedure TD3Weapon.PresentStrikeSmoke;
var
  LDiversity: Single;
begin
  // the view model is always shown (ui_showGun); without the smoke of the game the number is drawn all the same
  if (FStrikeSmokeName = '') or not Assigned(FMelee) or (FMelee.StrikeSmokeStartTime = 0) or not Assigned(Game) then
    Exit;
  LDiversity := Game.RandomFloat;
  if Assigned(FSmoke) and Assigned(FStrikeSmoke) and
    not FSmoke.EmitSmoke(FStrikeSmoke, FMelee.StrikeSmokeStartTime, LDiversity, FMelee.StrikePos,
    FMelee.StrikeAxis) then
    FMelee.EndStrikeSmoke;
end;

function TD3Weapon.EventMelee: Integer;
begin
  Result := 0;
  if Assigned(FMelee) then
    Result := FMelee.Melee(FPlayerViewOrigin, FPlayerViewAxis, FFire.MuzzleAxis, SpawnArgs);
end;

procedure TD3Weapon.EventSetSkin(const ASkinName: AnsiString);
var
  LWorldModel: TD3Entity;
begin
  SetSkin(ASkinName);
  LWorldModel := GetWorldModel;
  if Assigned(LWorldModel) then
    LWorldModel.SetSkin(ASkinName);
end;

procedure TD3Weapon.CreateFire;
begin
  FreeAndNil(FFire);
  FFire := TD3WeaponFire.Create(TD3GameShotWorld.Create(Game, World), TD3WeaponFireHost.Create(Self, Game));
end;

procedure TD3Weapon.Think;
begin
  // do nothing because the present is called from the player through PresentWeapon
end;

function TD3Weapon.Time: Integer;
begin
  if Assigned(Game) then
    Result := Game.GetTime
  else
    Result := 0;
end;

function TD3Weapon.QueryInterface(const AIID: TGUID; out AObj): HResult;
begin
  if GetInterface(AIID, AObj) then
    Result := S_OK
  else
    Result := E_NOINTERFACE;
end;

function TD3Weapon._AddRef: Integer;
begin
  Result := -1;
end;

function TD3Weapon._Release: Integer;
begin
  Result := -1;
end;

function TD3Weapon.GetEntity: TD3Entity;
begin
  Result := Self;
end;

function TD3Weapon.RenderDefs: ID3RenderDefs;
var
  LGame: ID3PlayerGame;
begin
  Result := nil;
  if Supports(Game, ID3PlayerGame, LGame) and Assigned(LGame.GetRenderWorld) then
    Result := LGame.GetRenderWorld.Defs;
end;

function TD3Weapon.FlashPlacement: TD3FlashPlacement;
begin
  // idWeapon::UpdateFlashPosition: the joints of the two models in world space
  FFire.GetGlobalJointTransform(True, FFlashJointView, Result.ViewOrigin, Result.ViewAxis);
  FFire.GetGlobalJointTransform(False, FFlashJointWorld, Result.WorldOrigin, Result.WorldAxis);
  Result.PlayerViewAxis := FPlayerViewAxis;
  Result.Owner := OwnerEntity;
end;

procedure TD3Weapon.MuzzleFlashLight;
begin
  if Assigned(FFlashLight) then
    FFlashLight.MuzzleFlashLight(RenderDefs, FFlashJointView <> D3_INVALID_JOINT, FFire.LightOn, Time,
      GetShaderParm(D3_SHADERPARM_ACTIVE), FlashPlacement);
end;

function TD3Weapon.GetViewOffsets: TD3WeaponViewOffsets;
begin
  Result := FViewOffsets;
end;

function TD3Weapon.WeaponTime: Integer;
begin
  Result := Time;
end;

function TD3Weapon.OwnerEntity: TD3Entity;
begin
  Result := nil;
  if Assigned(FOwner) then
    Result := FOwner.GetOwnerEntity;
end;

function TD3Weapon.GetWorldModel: TD3Entity;
begin
  Result := nil;
  if Assigned(Game) then
    Result := FWorldModel.GetEntity(Game);
end;

function TD3Weapon.EventCreateProjectile: TD3Entity;
var
  LArgs: TIdDict;
  LOwner: TD3Entity;
begin
  Result := nil;
  FProjectileEnt := TD3EntityPtr.Make(Game, nil);
  if not Assigned(Game) then
    Exit;
  if FFire.ProjectileDefName = '' then
  begin
    Game.Warning(SNoClassName);
    Exit;
  end;
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue(SClassNameKey, FFire.ProjectileDefName);
    Game.SpawnEntityDef(LArgs, Result);
  finally
    LArgs.Free;
  end;
  if not Assigned(Result) then
    Exit;
  FProjectileEnt := TD3EntityPtr.Make(Game, Result);
  Result.SetOrigin(GetPhysics.GetOrigin);
  LOwner := OwnerEntity;
  if Assigned(LOwner) then
    Result.Bind(LOwner, False);
  Result.Hide;
end;

function TD3Weapon.HeldProjectile: TD3Entity;
begin
  Result := nil;
  if Assigned(Game) then
    Result := FProjectileEnt.GetEntity(Game);
end;

function TD3Weapon.TakeHeldProjectile: TD3Entity;
begin
  Result := HeldProjectile;
  if not Assigned(Result) then
    Exit;
  Result.Show;
  Result.Unbind;
  FProjectileEnt := TD3EntityPtr.Make(Game, nil);
end;

function TD3Weapon.WorldModelEntity: TD3AnimatedEntity;
var
  LEntity: TD3Entity;
begin
  LEntity := GetWorldModel;
  if LEntity is TD3AnimatedEntity then
    Result := TD3AnimatedEntity(LEntity)
  else
    Result := nil;
end;

procedure TD3Weapon.SetOwner(const AOwner: ID3WeaponOwner);
var
  LOwner: TD3Entity;
  LWorldModel: TD3Entity;
begin
  FOwner := AOwner;
  LOwner := OwnerEntity;
  if not Assigned(LOwner) then
    Exit;
  SetName(AnsiString(Format(SWeaponName, [string(LOwner.GetName)])));
  LWorldModel := GetWorldModel;
  if Assigned(LWorldModel) then
    LWorldModel.SetName(AnsiString(Format(SWorldModelName, [string(LOwner.GetName)])));
end;

procedure TD3Weapon.ResetShaderParms;
var
  LIndex: Integer;
begin
  // set default shader parms
  SetShaderParm(D3_SHADERPARM_RED, 1.0);
  SetShaderParm(D3_SHADERPARM_GREEN, 1.0);
  SetShaderParm(D3_SHADERPARM_BLUE, 1.0);
  SetShaderParm(D3_SHADERPARM_ALPHA, 1.0);
  for LIndex := D3_SHADERPARM_TIMEOFFSET to 7 do
    SetShaderParm(LIndex, 0.0);
end;

procedure TD3Weapon.ClearSoundKeys;
var
  LIndex: Integer;
  LKeyValue: TIdKeyValue;
begin
  // clear out the sounds from our spawnargs since we'll copy them from the weapon def
  LIndex := SpawnArgs.MatchPrefix(SSoundPrefix);
  while LIndex >= 0 do
  begin
    if SpawnArgs.TryGetKeyVal(LIndex, LKeyValue) then
      SpawnArgs.Delete(LKeyValue.Key);
    LIndex := SpawnArgs.MatchPrefix(SSoundPrefix);
  end;
end;

procedure TD3Weapon.Clear;
begin
  if Assigned(FScript) then
  begin
    FScript.Deconstruct(Assigned(Game) and Game.IsShuttingDown);
    FScript.Unlink;
  end;

  ResetShaderParms;
  ClearSoundKeys;

  FHideTime := DEFAULT_HIDE_TIME;
  FHideDistance := DEFAULT_HIDE_DISTANCE;
  FHideStartTime := Time - FHideTime;
  FHideStart := 0.0;
  FHideEnd := 0.0;
  FHideOffset := 0.0;
  FHide := False;
  FDisabled := False;

  FStatus := wpHolstered;
  FAnimDoneTime := 0;
  // projectileEnt = NULL: a projectile kept in the hand stays bound and hidden, as in the original
  FProjectileEnt := TD3EntityPtr.FromValue(0);
  FWeaponDefName := '';
  FBarrelJointView := D3_INVALID_JOINT;
  FFlashJointWorld := D3_INVALID_JOINT;
  FBarrelJointWorld := D3_INVALID_JOINT;
  FEjectJointWorld := D3_INVALID_JOINT;
  FAllowDrop := True;
  FSoundHum := '';
  FIcon := '';
  FViewOffsets := TD3WeaponViewOffsets.Cleared;
  FMuzzleRise.Clear;
  if Assigned(FFlashLight) then
    FFlashLight.Clear(RenderDefs);
  FFlashJointView := D3_INVALID_JOINT;
  // renderEntity.customSkin = NULL, the melee and the strike smoke
  SetSkin('');
  if Assigned(FMelee) then
    FMelee.Clear;
  FStrikeSmokeName := '';
  FStrikeSmoke := nil;
  // the ammo, the kick and the views of the fire
  if Assigned(Game) then
    CreateFire;

  Animator.ClearAllAnims(Time, 0);
end;

procedure TD3Weapon.InitWorldModel(const ADef: TIdDict);
var
  LWorldModel: TD3AnimatedEntity;
  LModel, LAttach: AnsiString;
begin
  LWorldModel := WorldModelEntity;
  if not Assigned(LWorldModel) then
    Exit;
  LModel := ADef.GetString('model_world');
  LAttach := ADef.GetString('joint_attach');
  if (LModel <> '') and (LAttach <> '') then
  begin
    LWorldModel.SetModel(LModel);
    LWorldModel.GetPhysics.SetContents(0);
    LWorldModel.GetPhysics.SetClipModel(nil);
    // the original binds it to the joint of the hand of the player: the player here has no skeleton (an error in
    // BindToJoint), so the world model is not bound and stays hidden
    LWorldModel.Hide;
  end
  else
  begin
    LWorldModel.SetModel('');
    LWorldModel.Hide;
  end;
  FFlashJointWorld := LWorldModel.GetJointHandle('flash');
  FBarrelJointWorld := LWorldModel.GetJointHandle('muzzle');
  FEjectJointWorld := LWorldModel.GetJointHandle('eject');
end;

procedure TD3Weapon.GetWeaponDef(const AObjectName: AnsiString; const AAmmoInClip: Integer);
var
  LDef: ID3EntityDef;
  LDict: TIdDict;
  LAmmoType, LClip, LAmmoAvail, LLength: Integer;
  LName, LObjectType: AnsiString;
  LObjects: ID3ScriptObjects;
  LOwner: TD3Entity;
begin
  Clear;

  if AObjectName = '' then
    Exit;

  LDef := World.FindEntityDef(AObjectName);
  if not Assigned(LDef) then
    World.Error(AnsiString(Format(SUnknownEntityDef, [string(AObjectName)])));
  LDict := LDef.GetDict;
  FWeaponDefName := AObjectName;

  LAmmoType := 0;
  if Assigned(FOwner) then
    LAmmoType := FOwner.AmmoIndex(LDict.GetString('ammoType'));

  FHideTime := TIdMath.FtoiFast(LDict.GetFloat('hide_time', '0.3') * SEC_TO_MS);
  FHideDistance := LDict.GetFloat('hide_distance', '-15');

  // setup the view model (the default skin of its model def is not ported: no skin)
  SetModel(LDict.GetString('model_view'));
  SetSkin('');

  // setup the world model
  InitWorldModel(LDict);

  // find some joints in the model for locating effects
  FBarrelJointView := Animator.GetJointHandle('barrel');
  FFlashJointView := Animator.GetJointHandle('flash');

  LName := LDict.GetString('def_projectile');
  if (LName <> '') and not Assigned(World.FindEntityDef(LName)) then
    Game.Warning(AnsiString(Format(SUnknownProjectile, [string(LName), string(AObjectName)])));

  // get the melee damage def
  LName := LDict.GetString('def_melee');
  if (LName <> '') and not Assigned(World.FindEntityDef(LName)) then
    World.Error(AnsiString(Format(SUnknownMelee, [string(LName)])));

  if (LAmmoType < 0) or (LAmmoType >= 16) then
    Game.Warning(AnsiString(Format(SUnknownAmmoType, [string(AObjectName)])));

  LClip := AAmmoInClip;
  if (LClip < 0) or (LClip > LDict.GetInt('clipSize')) then
  begin
    // first time using this weapon so have it fully loaded to start
    LClip := LDict.GetInt('clipSize');
    LAmmoAvail := 0;
    if Assigned(FOwner) then
      LAmmoAvail := FOwner.HasAmmo(LAmmoType, LDict.GetInt('ammoRequired'));
    if LClip > LAmmoAvail then
      LClip := LAmmoAvail;
  end;
  FFire.ReadWeaponDef(AObjectName, LDict, LAmmoType, FBarrelJointView, LClip);
  FMuzzleRise.ReadWeaponDef(LDict);
  ReadStrikeSmoke(LDict);
  FIcon := LDict.GetString('icon');
  LOwner := OwnerEntity;
  if Assigned(FFlashLight) and Assigned(LOwner) then
    FFlashLight.ReadWeaponDef(LDict, LOwner.EntityNumber);
  FViewOffsets := TD3WeaponViewOffsets.FromWeaponDef(LDict);

  if not LDict.GetString('weapon_scriptobject', '', LObjectType) then
    World.Error(AnsiString(Format(SNoScriptObject, [string(AObjectName)])));

  // setup script object
  LObjects := Game.GetScriptObjects;
  if not (Assigned(LObjects) and LObjects.SetType(EntityNumber, LObjectType)) then
    World.Error(AnsiString(Format(SScriptObjectNotFound, [string(LObjectType), string(AObjectName)])));

  SpawnArgs.Assign(LDict);

  FSoundHum := SpawnArgs.GetString('snd_hum');
  if FSoundHum <> '' then
    StartSoundShader(FSoundHum, D3_SND_CHANNEL_BODY, 0, LLength);

  FScript.Link;

  // call script object's constructor
  FScript.Construct;
end;

procedure TD3Weapon.PresentWeapon(const AViewOrigin: TIdVec3; const AViewAxis: TIdMat3);
var
  LViewOrigin: TIdVec3;
  LViewAxis: TIdMat3;
  LFraction: Single;
  LViewOwner: ID3WeaponViewOwner;
  LOwner: TD3Entity;
begin
  FFire.SetPlayerView(AViewOrigin, AViewAxis);
  FPlayerViewAxis := AViewAxis;
  FPlayerViewOrigin := AViewOrigin;

  // calculate weapon position based on player movement bobbing (an owner that cannot: the weapon is at the view)
  if Supports(FOwner, ID3WeaponViewOwner, LViewOwner) then
    LViewOwner.CalculateViewWeaponPos(FViewOffsets, LViewOrigin, LViewAxis)
  else
  begin
    LViewOrigin := AViewOrigin;
    LViewAxis := AViewAxis;
  end;

  // hide offset is for dropping the gun when approaching a GUI or NPC
  // This is simpler to manage than doing the weapon put-away animation
  if Time - FHideStartTime < FHideTime then
  begin
    LFraction := (Time - FHideStartTime) / FHideTime;
    if FHideStart < FHideEnd then
    begin
      LFraction := 1.0 - LFraction;
      LFraction := 1.0 - LFraction * LFraction;
    end
    else
      LFraction := LFraction * LFraction;
    FHideOffset := FHideStart + (FHideEnd - FHideStart) * LFraction;
  end
  else
  begin
    FHideOffset := FHideEnd;
    if FHide and FDisabled then
      Hide;
  end;
  LViewOrigin := LViewOrigin + LViewAxis.Rows[2] * FHideOffset;

  // kick up based on repeat firing
  FMuzzleRise.Apply(FFire.KickEndTime, Time, LViewOrigin, LViewAxis);
  FFire.SetViewWeapon(LViewOrigin, LViewAxis);

  // set the physics position and orientation
  GetPhysics.SetOrigin(LViewOrigin);
  GetPhysics.SetAxis(LViewAxis);
  UpdateVisuals;

  // update the weapon script
  FScript.Update;

  // update animation
  UpdateAnimation;

  // present the model
  Present;

  // the muzzle smoke is not ported; the strike smoke of a melee
  PresentStrikeSmoke;

  // remove the muzzle flash light when it's done, else update it, so it moves with the gun
  if Assigned(FFlashLight) then
  begin
    FFlashLight.Present(RenderDefs, IsHidden, FFire.LightOn, Time, FlashPlacement);
    // wake up monsters with the flashlight (single player), not with the owner notargeted
    LOwner := OwnerEntity;
    if (FFlashLight.MuzzleFlashHandle <> -1) and FFire.LightOn and not (Assigned(LOwner) and LOwner.NoTarget) then
      AlertMonstersWithFlashlight;
  end;

  if (FStatus <> wpReady) and (FSoundHum <> '') then
    StopSound(D3_SND_CHANNEL_BODY);
end;

procedure TD3Weapon.RequestRaise;
begin
  FScript.SetBoolean(D3_WEAPON_RAISEWEAPON, True);
end;

procedure TD3Weapon.PutAway;
begin
  FScript.SetBoolean(D3_WEAPON_LOWERWEAPON, True);
end;

procedure TD3Weapon.Reload;
begin
  FScript.SetBoolean(D3_WEAPON_RELOAD, True);
end;

procedure TD3Weapon.LowerWeapon;
begin
  if FHide then
    Exit;
  FHideStart := 0.0;
  FHideEnd := FHideDistance;
  if Time - FHideStartTime < FHideTime then
    FHideStartTime := Time - (FHideTime - (Time - FHideStartTime))
  else
    FHideStartTime := Time;
  FHide := True;
end;

procedure TD3Weapon.RaiseWeapon;
begin
  Show;
  if not FHide then
    Exit;
  FHideStart := FHideDistance;
  FHideEnd := 0.0;
  if Time - FHideStartTime < FHideTime then
    FHideStartTime := Time - (FHideTime - (Time - FHideStartTime))
  else
    FHideStartTime := Time;
  FHide := False;
end;

procedure TD3Weapon.HideWeapon;
var
  LWorldModel: TD3Entity;
begin
  Hide;
  LWorldModel := GetWorldModel;
  if Assigned(LWorldModel) then
    LWorldModel.Hide;
end;

procedure TD3Weapon.ShowWeapon;
begin
  Show;
  // the world model is not bound to the player: it stays hidden (the light of the flash is not ported)
end;

procedure TD3Weapon.BeginAttack;
begin
  if FStatus <> wpOutOfAmmo then
    FLastAttack := Time;

  if not FScript.Linked then
    Exit;

  if (not FScript.GetBoolean(D3_WEAPON_ATTACK)) and (FSoundHum <> '') then
    StopSound(D3_SND_CHANNEL_BODY);
  FScript.SetBoolean(D3_WEAPON_ATTACK, True);
end;

procedure TD3Weapon.EndAttack;
var
  LLength: Integer;
begin
  if not FScript.Linked then
    Exit;
  if FScript.GetBoolean(D3_WEAPON_ATTACK) then
  begin
    FScript.SetBoolean(D3_WEAPON_ATTACK, False);
    if FSoundHum <> '' then
      StartSoundShader(FSoundHum, D3_SND_CHANNEL_BODY, 0, LLength);
  end;
end;

procedure TD3Weapon.EnterCinematic;
begin
  StopSound(D3_SND_CHANNEL_ANY);
  if FScript.Linked then
  begin
    FScript.SetState(SEnterCinematicState, 0);
    FScript.Execute;
    FScript.SetBoolean(D3_WEAPON_ATTACK, False);
    FScript.SetBoolean(D3_WEAPON_RELOAD, False);
    FScript.SetBoolean(D3_WEAPON_NETRELOAD, False);
    FScript.SetBoolean(D3_WEAPON_NETENDRELOAD, False);
    FScript.SetBoolean(D3_WEAPON_NETFIRING, False);
    FScript.SetBoolean(D3_WEAPON_RAISEWEAPON, False);
    FScript.SetBoolean(D3_WEAPON_LOWERWEAPON, False);
  end;
  FDisabled := True;
  LowerWeapon;
end;

procedure TD3Weapon.ExitCinematic;
begin
  FDisabled := False;
  if FScript.Linked then
  begin
    FScript.SetState(SExitCinematicState, 0);
    FScript.Execute;
  end;
  RaiseWeapon;
end;

function TD3Weapon.IsReady: Boolean;
begin
  Result := (not FHide) and (not IsHidden) and (FStatus in [wpReload, wpReady, wpOutOfAmmo]);
end;

function TD3Weapon.IsReloading: Boolean;
begin
  Result := FStatus = wpReload;
end;

function TD3Weapon.IsHolstered: Boolean;
begin
  Result := FStatus = wpHolstered;
end;

function TD3Weapon.IsLinked: Boolean;
begin
  Result := FScript.Linked;
end;

function TD3Weapon.AmmoInClip: Integer;
begin
  Result := FFire.AmmoInClip;
end;

function TD3Weapon.AmmoAvailable: Integer;
begin
  if Assigned(FOwner) then
    Result := FFire.AmmoAvailable
  else
    Result := 0;
end;

function TD3Weapon.ClipSize: Integer;
begin
  Result := FFire.ClipSize;
end;

function TD3Weapon.LowAmmo: Integer;
begin
  Result := FFire.LowAmmo;
end;

function TD3Weapon.Icon: AnsiString;
begin
  Result := FIcon;
end;

function TD3Weapon.ShowCrosshair: Boolean;
const
  // idStr( WP_RISING ), idStr( WP_LOWERING ), idStr( WP_HOLSTERED ): the numbers of weaponStatus_t as text
  SRisingNumber = '4';
  SLoweringNumber = '5';
  SHolsteredNumber = '3';
var
  LState: AnsiString;
begin
  LState := '';
  if Assigned(FScript) then
    LState := FScript.State;
  Result := not ((LState = SRisingNumber) or (LState = SLoweringNumber) or (LState = SHolsteredNumber));
end;

procedure TD3Weapon.SetPushVelocity(const APushVelocity: TIdVec3);
begin
  FFire.SetPushVelocity(APushVelocity);
end;

procedure TD3Weapon.EventWeaponState(const AStateName: AnsiString; const ABlendFrames: Integer);
begin
  FScript.RequestState(AStateName, ABlendFrames);
end;

procedure TD3Weapon.EventWeaponReady;
var
  LLength: Integer;
begin
  FStatus := wpReady;
  FScript.SetBoolean(D3_WEAPON_RAISEWEAPON, False);
  if FSoundHum <> '' then
    StartSoundShader(FSoundHum, D3_SND_CHANNEL_BODY, 0, LLength);
end;

procedure TD3Weapon.EventWeaponOutOfAmmo;
begin
  FStatus := wpOutOfAmmo;
  FScript.SetBoolean(D3_WEAPON_RAISEWEAPON, False);
end;

procedure TD3Weapon.EventWeaponReloading;
begin
  FStatus := wpReload;
end;

procedure TD3Weapon.EventWeaponHolstered;
begin
  FStatus := wpHolstered;
  FScript.SetBoolean(D3_WEAPON_LOWERWEAPON, False);
end;

procedure TD3Weapon.EventWeaponRising;
begin
  FStatus := wpRising;
  FScript.SetBoolean(D3_WEAPON_LOWERWEAPON, False);
  if Assigned(FOwner) then
    FOwner.WeaponRisingCallback;
end;

procedure TD3Weapon.EventWeaponLowering;
begin
  FStatus := wpLowering;
  FScript.SetBoolean(D3_WEAPON_RAISEWEAPON, False);
  if Assigned(FOwner) then
    FOwner.WeaponLoweringCallback;
end;

procedure TD3Weapon.EventPlayAnim(const AChannel: Integer; const AAnimName: AnsiString; const ACycle: Boolean);
var
  LAnim, LBlendTime: Integer;
  LWorldModel: TD3AnimatedEntity;
begin
  LBlendTime := AnimFrameToMilliseconds(FScript.BlendFrames);
  LAnim := FindAnim(AAnimName);
  if LAnim = 0 then
  begin
    Game.Warning(AnsiString(Format(SMissingAnim, [string(AAnimName), string(GetName), string(GetEntityDefName)])));
    Animator.Clear(AChannel, Time, LBlendTime);
    FAnimDoneTime := 0;
  end
  else
  begin
    // the influence of the original is never active
    Show;
    if ACycle then
      Animator.CycleAnim(AChannel, LAnim, Time, LBlendTime)
    else
      Animator.PlayAnim(AChannel, LAnim, Time, LBlendTime);
    FAnimDoneTime := Animator.CurrentAnim(AChannel).GetEndTime;
    LWorldModel := WorldModelEntity;
    if Assigned(LWorldModel) then
    begin
      // the world model draws its own variant
      LAnim := LWorldModel.FindAnim(AAnimName);
      if ACycle then
        LWorldModel.Animator.CycleAnim(AChannel, LAnim, Time, LBlendTime)
      else if LAnim <> 0 then
        LWorldModel.Animator.PlayAnim(AChannel, LAnim, Time, LBlendTime);
    end;
  end;
  FScript.BlendFrames := 0;
end;

function TD3Weapon.EventAnimDone(const ABlendFrames: Integer): Boolean;
begin
  Result := FAnimDoneTime - AnimFrameToMilliseconds(ABlendFrames) <= Time;
end;

procedure TD3Weapon.EventNext;
begin
  // change to another weapon if possible
  if Assigned(FOwner) then
    FOwner.NextBestWeapon;
end;

procedure TD3Weapon.EventAllowDrop(const AAllow: Boolean);
begin
  FAllowDrop := AAllow;
end;

procedure TD3Weapon.EventFlashlight(const AEnable: Boolean);
begin
  if AEnable then
  begin
    FFire.LightOn := True;
    MuzzleFlashLight;
  end
  else
  begin
    FFire.LightOn := False;
    if Assigned(FFlashLight) then
      FFlashLight.EndFlash;
  end;
end;

procedure TD3Weapon.CheckLightParm(const AParm: Integer);
begin
  if (AParm < 0) or (AParm >= D3_MAX_SHADER_PARMS) then
    World.Error(AnsiString(Format(SShaderParmRange, [AParm])));
end;

function TD3Weapon.EventGetLightParm(const AParm: Integer): Single;
begin
  CheckLightParm(AParm);
  Result := 0.0;
  if Assigned(FFlashLight) then
    Result := FFlashLight.GetLightParm(AParm);
end;

procedure TD3Weapon.EventSetLightParm(const AParm: Integer; const AValue: Single);
begin
  CheckLightParm(AParm);
  if Assigned(FFlashLight) then
    FFlashLight.SetLightParm(AParm, AValue);
  UpdateVisuals;
end;

procedure TD3Weapon.EventSetLightParms(const ARed, AGreen, ABlue, AAlpha: Single);
begin
  if Assigned(FFlashLight) then
  begin
    FFlashLight.SetLightParm(D3_SHADERPARM_RED, ARed);
    FFlashLight.SetLightParm(D3_SHADERPARM_GREEN, AGreen);
    FFlashLight.SetLightParm(D3_SHADERPARM_BLUE, ABlue);
    FFlashLight.SetLightParm(D3_SHADERPARM_ALPHA, AAlpha);
  end;
  UpdateVisuals;
end;

procedure TD3Weapon.AlertMonstersWithFlashlight;
var
  LIndex: Integer;
  LOwner: TD3Entity;
  LTrace: TD3ShotTrace;
  LHit: TCollisionTrace;
begin
  if not Assigned(FFlashLight) then
    Exit;
  LOwner := OwnerEntity;
  // the straight trace, then the jittered one: what the first touches acts before the second is traced
  for LIndex := 0 to 1 do
  begin
    LTrace := FFlashLight.AlertTrace(LIndex, Time, LOwner);
    if (LTrace.Fraction < 1.0) and (LTrace.Entity is TD3Entity) then
    begin
      LHit := Default(TCollisionTrace);
      LHit.Fraction := LTrace.Fraction;
      LHit.EndPos := TD3ClipConvert.ToGeo(LTrace.EndPos);
      LHit.C.EntityNum := TD3Entity(LTrace.Entity).EntityNumber;
      TD3Entity(LTrace.Entity).TouchedByFlashlight(LOwner, LHit);
    end;
  end;
end;

end.
