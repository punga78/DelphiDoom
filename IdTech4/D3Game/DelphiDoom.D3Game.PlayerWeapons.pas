{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the weapons of idPlayer                   }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp (SetupWeaponEntity, the       }
{  weapon part of Init, of RestorePersistantInfo and of Spawn, SlotForWeapon,  }
{  NextBestWeapon, NextWeapon, PrevWeapon, SelectWeapon, Reload,               }
{  Weapon_Combat, Weapon_NPC, Weapon_GUI, FireWeapon, StopFiring,             }
{  UpdateWeapon, the weapon impulses of PerformImpulse, the weapon part of     }
{  EnterCinematic and ExitCinematic, and Event_EnableWeapon,                   }
{  Event_DisableWeapon, Event_SelectWeapon and the getters of the weapon       }
{  names, with their calls of UpdateHudWeapon). Not ported: the objective      }
{  system, the drag of entities, the soul cube, the network.                   }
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
unit DelphiDoom.D3Game.PlayerWeapons;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.D3Host.Input.Types,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Inventory, DelphiDoom.D3Game.PlayerWeapon.Intf,
  DelphiDoom.D3Game.WeaponOwner.Intf, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.PlayerView.Types,
  DelphiDoom.D3Game.WeaponViewOwner.Intf, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>What the weapons ask of the rest of the player (it is not a class they know)</summary>
  TD3PlayerWeaponLinks = record
    /// <summary>spectating</summary>
    IsSpectating: TFunc<Boolean>;
    /// <summary>tipUp</summary>
    IsTipUp: TFunc<Boolean>;
    /// <summary>idPlayer::HideTip</summary>
    HideTip: TProc;
    /// <summary>inventory.pdas.Num()</summary>
    PdaCount: TFunc<Integer>;
    /// <summary>idPlayer::ShowTip( title, text, true )</summary>
    ShowTip: TProc<AnsiString, AnsiString>;
    /// <summary>idPlayerView::WeaponFireFeedback with the def of the weapon that fired (the recoil of the view)</summary>
    WeaponFireFeedback: TProc<TIdDict>;
    /// <summary>idPlayer::CalculateViewWeaponPos</summary>
    CalculateViewWeaponPos: TD3ViewWeaponPosProc;
    /// <summary>g_skill (weapon_nightmare at 3); 1 if missing</summary>
    Skill: TFunc<Integer>;
    /// <summary>
    ///   The script of the player: idActor::SetState( name ), with UpdateScript when the second argument is true;
    ///   nil without a script
    /// </summary>
    ScriptState: TProc<AnsiString, Boolean>;
    /// <summary>An AI_* variable of the script object of the player; nil without a script</summary>
    SetScriptFlag: TProc<AnsiString, Boolean>;
    /// <summary>The value of an AI_* variable; nil without a script (false)</summary>
    GetScriptFlag: TFunc<AnsiString, Boolean>;
    /// <summary>idActor::animPrefix; nil without animations</summary>
    SetAnimPrefix: TProc<AnsiString>;
    /// <summary>
    ///   <c>focusCharacter &amp;&amp; focusCharacter-&gt;health &gt; 0</c> of UpdateWeapon (the weapon goes down for a
    ///   character); nil: never
    /// </summary>
    HasLivingFocusCharacter: TFunc<Boolean>;
    /// <summary>The talk of Weapon_NPC: buttonMask gets BUTTON_ATTACK and focusCharacter-&gt;TalkTo( this )</summary>
    TalkToFocusCharacter: TProc;
    /// <summary><c>ActiveGui()</c> of UpdateWeapon (the gui overrides the weapon); nil: never</summary>
    HasActiveGui: TFunc<Boolean>;
    /// <summary>
    ///   The click of Weapon_GUI when the attack button changes: the mouse button (down or up) to the active gui and
    ///   its commands handled with the entity of the gui (the player without one)
    /// </summary>
    ClickActiveGui: TProc<Boolean>;
    /// <summary>objectiveSystemOpen of Weapon_GUI (the weapon stays as it is while the PDA is open); nil: never</summary>
    IsObjectiveSystemOpen: TFunc<Boolean>;
    /// <summary>
    ///   <c>influenceActive || privateCameraView</c> of Weapon_Combat (the weapon is not used); nil: never
    /// </summary>
    IsWeaponBlocked: TFunc<Boolean>;
    /// <summary><c>influenceActive</c> of Reload (no reload); nil: never</summary>
    IsInfluenced: TFunc<Boolean>;
    /// <summary>
    ///   idPlayer::UpdateHudWeapon() after the ideal weapon changed (the weaponN states and weaponChange); nil without
    ///   a hud
    /// </summary>
    UpdateHudWeapon: TProc;
    /// <summary>The event <c>soulCubeNotReady</c> of the hud when the soul cube fires; nil without a hud</summary>
    SoulCubeNotReady: TProc;
  end;

  /// <summary>
  ///   The weapons of a player: the one weapon entity (<c>weapon</c>), the slots of <c>def_weaponN</c>, the current,
  ///   ideal and previous weapon, the change of weapon and the fire, run every frame by <c>UpdateWeapon</c>. With no
  ///   class <c>idWeapon</c> in the game there is no weapon entity and nothing happens.
  /// </summary>
  // stile-ok: S05 il record dei collegamenti della sola classe
  TD3PlayerWeapons = class
  strict private
    FPlayer: TD3Entity;
    FWorld: ID3EntityWorld;
    FGame: ID3EntityGame;
    FInventory: TD3Inventory;
    FLinks: TD3PlayerWeaponLinks;
    FOwnerLink: ID3WeaponOwner;
    FWeapon: TD3EntityPtr;
    FCurrentWeapon: Integer;
    FIdealWeapon: Integer;
    FPreviousWeapon: Integer;
    FWeaponSwitchTime: Integer;
    FWeaponEnabled: Boolean;
    FHiddenWeapon: Boolean;
    FWeaponGone: Boolean;
    FWeaponSoulcube: Integer;
    // soulCubeProjectile of idPlayer: the soul cube in the air
    FSoulCubeProjectile: TD3EntityPtr;
    FWeaponPda: Integer;
    FWeaponFists: Integer;
    FProjectilesFired: Integer;
    function SlotName(const ASlot: Integer): AnsiString;
    function SlotFlag(const AFormat: string; const ASlot: Integer): Boolean;
    function NoWeapons: Boolean;
    function InCinematic: Boolean;
    function Time: Integer;
    function IsSpectating: Boolean;
    procedure SwitchTo(const ASlot: Integer);
    procedure WeaponCombat(const AUsercmd: TD3Usercmd; const AOldButtons: Integer);
    procedure WeaponNpc(const AUsercmd: TD3Usercmd; const AOldButtons: Integer);
    procedure WeaponGui(const AUsercmd: TD3Usercmd; const AOldButtons: Integer);
    procedure FireWeapon;
    procedure SetScriptFlag(const AName: AnsiString; const AValue: Boolean);
    function GetScriptFlag(const AName: AnsiString): Boolean;
    procedure SetAnimPrefix(const AWeaponName: AnsiString);
    procedure UpdateHudWeapon;
  public
    /// <summary>The weapons of that player, over its inventory; the entity of the weapon comes with SetupWeaponEntity</summary>
    constructor Create(const APlayer: TD3Entity; const AWorld: ID3EntityWorld; const AInventory: TD3Inventory;
      const ALinks: TD3PlayerWeaponLinks);
    /// <summary>~idPlayer: the weapon entity goes (not while the map goes: the table frees it)</summary>
    destructor Destroy; override;
    /// <summary>The weapon entity; nil if there is none</summary>
    function GetWeapon: ID3PlayerWeapon;
    /// <summary>
    ///   idPlayer::SetupWeaponEntity: the weapon is cleared, or spawned (an <c>idWeapon</c>, owned by the player) if
    ///   there is none yet; no current weapon
    /// </summary>
    procedure SetupWeaponEntity;
    /// <summary>
    ///   The weapon part of idPlayer::Init and RestorePersistantInfo: the slots of the fists, the PDA and the soul
    ///   cube, the ammo and the weapons of the keys of the player, the ideal weapon of <c>current_weapon</c>, then the
    ///   weapon is set up again; nothing without a weapon entity
    /// </summary>
    procedure InitWeapons;
    /// <summary>The end of idPlayer::Spawn: with <c>no_Weapons</c> the weapon is hidden and lowered, the fists are ideal</summary>
    procedure ApplyWorldRules;
    /// <summary>idPlayer::SlotForWeapon: -1 if none</summary>
    function SlotForWeapon(const AWeaponName: AnsiString): Integer;
    /// <summary>idPlayer::NextBestWeapon</summary>
    procedure NextBestWeapon;
    /// <summary>idPlayer::NextWeapon</summary>
    procedure NextWeapon;
    /// <summary>idPlayer::PrevWeapon</summary>
    procedure PrevWeapon;
    /// <summary>idPlayer::SelectWeapon</summary>
    procedure SelectWeapon(const ANumber: Integer; const AForce: Boolean);
    /// <summary>idPlayer::Reload</summary>
    procedure Reload;
    /// <summary>The weapon impulses of idPlayer::PerformImpulse: 0..12 select, 13 reloads, 14 next, 15 previous</summary>
    procedure PerformImpulse(const AImpulse: Integer);
    /// <summary>idPlayer::StopFiring (the script flags of the player are not ported)</summary>
    procedure StopFiring;
    /// <summary>
    ///   idPlayer::UpdateWeapon: the weapon is set up if needed, it changes, raises, fires, and is presented at the view
    ///   of the player; nothing for a dead player
    /// </summary>
    procedure UpdateWeapon(const AUsercmd: TD3Usercmd; const AOldButtons: Integer; const AViewOrigin: TIdVec3;
      const AViewAxis: TIdMat3);
    /// <summary>The weapon part of idPlayer::EnterCinematic</summary>
    procedure EnterCinematic;
    /// <summary>The weapon part of idPlayer::ExitCinematic</summary>
    procedure ExitCinematic;
    /// <summary>idPlayer::Event_EnableWeapon</summary>
    procedure EnableWeapon;
    /// <summary>idPlayer::Event_DisableWeapon</summary>
    procedure DisableWeapon;
    /// <summary>idPlayer::Event_SelectWeapon: a warning if the player does not carry it</summary>
    procedure SelectWeaponByName(const AWeaponName: AnsiString);
    /// <summary>idPlayer::Event_GetCurrentWeapon</summary>
    function CurrentWeaponName: AnsiString;
    /// <summary>idPlayer::Event_GetPreviousWeapon</summary>
    function PreviousWeaponName: AnsiString;
    /// <summary>idPlayer::Event_GetIdealWeapon</summary>
    function IdealWeaponName: AnsiString;
    /// <summary>idPlayer::AddProjectilesFired</summary>
    procedure AddProjectilesFired(const ACount: Integer);
    /// <summary>idPlayer::SetSoulCubeProjectile: the soul cube in the air (nil when it came back)</summary>
    procedure SetSoulCubeProjectile(const AProjectile: TD3Entity);
    /// <summary>The soul cube in the air; nil if none or gone</summary>
    function SoulCubeProjectile: TD3Entity;
    /// <summary>weapon_soulcube: the slot of the soul cube, -1 without one</summary>
    property SoulCubeSlot: Integer read FWeaponSoulcube;
    /// <summary>weapon_fists: the slot of the fists, -1 without them</summary>
    property FistsSlot: Integer read FWeaponFists;
    /// <summary>weapon_pda: the slot of the PDA, -1 without one</summary>
    property PdaSlot: Integer read FWeaponPda;
    /// <summary>
    ///   idPlayer::WeaponFireFeedback: the recoil of the view from the def of the current weapon (blink_time and
    ///   AI_WEAPON_FIRED belong to the player script, which is not ported)
    /// </summary>
    procedure WeaponFireFeedback;
    /// <summary>idPlayer::CalculateViewWeaponPos (the view gives it); the view itself without it</summary>
    procedure CalculateViewWeaponPos(const AOffsets: TD3WeaponViewOffsets; out AOrigin: TIdVec3;
      out AAxis: TIdMat3);
    /// <summary>idPlayer::WeaponRisingCallback and WeaponLoweringCallback: the state of the player script</summary>
    procedure ScriptState(const AName: AnsiString; const AUpdate: Boolean);
    /// <summary>The owner the weapon entity sees</summary>
    property OwnerLink: ID3WeaponOwner read FOwnerLink;
    /// <summary>currentWeapon</summary>
    property CurrentWeapon: Integer read FCurrentWeapon;
    /// <summary>idealWeapon</summary>
    property IdealWeapon: Integer read FIdealWeapon write FIdealWeapon;
    /// <summary>previousWeapon</summary>
    property PreviousWeapon: Integer read FPreviousWeapon;
    /// <summary>hiddenWeapon</summary>
    property HiddenWeapon: Boolean read FHiddenWeapon write FHiddenWeapon;
    /// <summary>weaponEnabled</summary>
    property WeaponEnabled: Boolean read FWeaponEnabled;
    /// <summary>weaponSwitchTime</summary>
    property WeaponSwitchTime: Integer read FWeaponSwitchTime;
    /// <summary>numProjectilesFired</summary>
    property ProjectilesFired: Integer read FProjectilesFired;
    /// <summary>
    ///   The weapon part of idPlayer::Save: the weapon entity (as an entity pointer), the current, ideal and previous
    ///   weapon, the switch time, the flags, the special slots and the projectiles fired
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>
    ///   The restore of <c>SaveTo</c> over the weapons of the player spawned again; an error if the weapon entity is
    ///   not the one of the save
    /// </summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  DelphiDoom.D3Game.Types;

type
  /// <summary>The player as its weapon sees it; it is detached when the weapons go</summary>
  TD3WeaponOwnerLink = class(TInterfacedObject, ID3WeaponOwner, ID3WeaponViewOwner)
  strict private
    FWeapons: TD3PlayerWeapons;
    FPlayer: TD3Entity;
    FInventory: TD3Inventory;
  public
    constructor Create(const AWeapons: TD3PlayerWeapons; const APlayer: TD3Entity; const AInventory: TD3Inventory);
    procedure Detach;
    function GetOwnerEntity: TD3Entity;
    function AmmoIndex(const AAmmoName: AnsiString): Integer;
    function HasAmmo(const AAmmoType, AAmount: Integer): Integer;
    function UseAmmo(const AAmmoType, AAmount: Integer): Boolean;
    procedure NextBestWeapon;
    procedure AddProjectilesFired(const ACount: Integer);
    procedure WeaponFireFeedback;
    procedure WeaponRisingCallback;
    procedure WeaponLoweringCallback;
    procedure CalculateViewWeaponPos(const AOffsets: TD3WeaponViewOffsets; out AOrigin: TIdVec3;
      out AAxis: TIdMat3);
  end;

const
  SWeaponClass = 'idWeapon';
  SWeaponKey = 'def_weapon%d';
  SBestKey = 'weapon%d_best';
  SCycleKey = 'weapon%d_cycle';
  SToggleKey = 'weapon%d_toggle';
  SAllowEmptyKey = 'weapon%d_allowempty';
  SNoWeaponsKey = 'no_Weapons';
  SWeaponKeyName = 'weapon';
  SNightmareWeaponKey = 'weapon_nightmare';
  SWeaponPrefix = 'weapon_';
  // the AI_* variables of the player script that the weapons write
  SWeaponFiredFlag = 'AI_WEAPON_FIRED';
  SAttackHeldFlag = 'AI_ATTACK_HELD';
  SReloadFlag = 'AI_RELOAD';

  SInvalidWeapon = 'Invalid weapon' + #10;
  SSaveWeapon: AnsiString = 'idPlayer::Restore: the weapon entity is not the one of the save';
  SSaveSlot = 'idPlayer::Restore: invalid weapon slot (%d)';
  SNotCarrying = '%s is not carrying weapon ''%s''';

  // WEAPON_SWITCH_DELAY of Player.h
  D3_WEAPON_SWITCH_DELAY = 150;
  // IMPULSE_0, IMPULSE_12..15 of Player.h
  D3_IMPULSE_0 = 0;
  D3_IMPULSE_12 = 12;
  D3_IMPULSE_13 = 13;
  D3_IMPULSE_14 = 14;
  D3_IMPULSE_15 = 15;

{ TD3WeaponOwnerLink }

constructor TD3WeaponOwnerLink.Create(const AWeapons: TD3PlayerWeapons; const APlayer: TD3Entity;
  const AInventory: TD3Inventory);
begin
  inherited Create;
  FWeapons := AWeapons;
  FPlayer := APlayer;
  FInventory := AInventory;
end;

procedure TD3WeaponOwnerLink.Detach;
begin
  FWeapons := nil;
  FPlayer := nil;
  FInventory := nil;
end;

function TD3WeaponOwnerLink.GetOwnerEntity: TD3Entity;
begin
  Result := FPlayer;
end;

function TD3WeaponOwnerLink.AmmoIndex(const AAmmoName: AnsiString): Integer;
begin
  Result := 0;
  if Assigned(FInventory) then
    Result := FInventory.AmmoIndex(AAmmoName);
end;

function TD3WeaponOwnerLink.HasAmmo(const AAmmoType, AAmount: Integer): Integer;
begin
  Result := 0;
  if Assigned(FInventory) then
    Result := FInventory.HasAmmo(AAmmoType, AAmount);
end;

function TD3WeaponOwnerLink.UseAmmo(const AAmmoType, AAmount: Integer): Boolean;
begin
  Result := Assigned(FInventory) and FInventory.UseAmmo(AAmmoType, AAmount);
end;

procedure TD3WeaponOwnerLink.NextBestWeapon;
begin
  if Assigned(FWeapons) then
    FWeapons.NextBestWeapon;
end;

procedure TD3WeaponOwnerLink.AddProjectilesFired(const ACount: Integer);
begin
  if Assigned(FWeapons) then
    FWeapons.AddProjectilesFired(ACount);
end;

procedure TD3WeaponOwnerLink.WeaponFireFeedback;
begin
  if Assigned(FWeapons) then
    FWeapons.WeaponFireFeedback;
end;

procedure TD3WeaponOwnerLink.CalculateViewWeaponPos(const AOffsets: TD3WeaponViewOffsets; out AOrigin: TIdVec3;
  out AAxis: TIdMat3);
begin
  AOrigin.Zero;
  AAxis := TIdMat3.Identity;
  if Assigned(FWeapons) then
    FWeapons.CalculateViewWeaponPos(AOffsets, AOrigin, AAxis);
end;

procedure TD3WeaponOwnerLink.WeaponRisingCallback;
begin
  if Assigned(FWeapons) then
    FWeapons.ScriptState('RaiseWeapon', True);
end;

procedure TD3WeaponOwnerLink.WeaponLoweringCallback;
begin
  if Assigned(FWeapons) then
    FWeapons.ScriptState('LowerWeapon', True);
end;

{ TD3PlayerWeapons }

constructor TD3PlayerWeapons.Create(const APlayer: TD3Entity; const AWorld: ID3EntityWorld;
  const AInventory: TD3Inventory; const ALinks: TD3PlayerWeaponLinks);
begin
  inherited Create;
  if not Assigned(APlayer) then
    raise EArgumentNilException.Create('APlayer');
  if not Assigned(AWorld) then
    raise EArgumentNilException.Create('AWorld');
  if not Assigned(AInventory) then
    raise EArgumentNilException.Create('AInventory');
  FPlayer := APlayer;
  FWorld := AWorld;
  // a world that is not a game (the fakes of the first tests) has no weapons
  if not Supports(AWorld, ID3EntityGame, FGame) then
    FGame := nil;
  FInventory := AInventory;
  FLinks := ALinks;
  FOwnerLink := TD3WeaponOwnerLink.Create(Self, APlayer, AInventory);
  FCurrentWeapon := -1;
  FIdealWeapon := -1;
  FPreviousWeapon := -1;
  FWeaponEnabled := True;
  FWeaponSoulcube := -1;
  FWeaponPda := -1;
  FWeaponFists := -1;
end;

destructor TD3PlayerWeapons.Destroy;
var
  LEntity: TD3Entity;
begin
  // the entity, not ID3PlayerWeapon: the compiler would release the interface at the end of the method, through the
  // interface table of the freed instance
  if Assigned(FGame) and not FGame.IsShuttingDown then
  begin
    LEntity := FWeapon.GetEntity(FGame);
    LEntity.Free;
  end;
  TD3WeaponOwnerLink(FOwnerLink).Detach;
  FOwnerLink := nil;
  inherited Destroy;
end;

procedure TD3PlayerWeapons.SaveTo(const ASave: ID3SaveGame);
begin
  // the weapon entity is an entity of the save (its own state is saved by its classes)
  ASave.WriteInt(FWeapon.Value);
  ASave.WriteInt(FCurrentWeapon);
  ASave.WriteInt(FIdealWeapon);
  ASave.WriteInt(FPreviousWeapon);
  ASave.WriteInt(FWeaponSwitchTime);
  ASave.WriteBool(FWeaponEnabled);
  ASave.WriteBool(FHiddenWeapon);
  ASave.WriteBool(FWeaponGone);
  ASave.WriteInt(FWeaponSoulcube);
  ASave.WriteInt(FWeaponPda);
  ASave.WriteInt(FWeaponFists);
  ASave.WriteInt(FProjectilesFired);
  // soulCubeProjectile.Save of idPlayer::Save
  ASave.WriteInt(FSoulCubeProjectile.Value);
end;

procedure TD3PlayerWeapons.RestoreFrom(const ARestore: ID3RestoreGame);

  // a slot of the inventory or none: the slots index the clips and the def_weaponN keys
  function ReadSlot: Integer;
  begin
    Result := ARestore.ReadInt;
    if (Result < -1) or (Result >= D3_MAX_WEAPONS) then
      ARestore.Error(AnsiString(Format(SSaveSlot, [Result])));
  end;

begin
  // the player spawned again has spawned its weapon again: the same entity (number and spawn id) or the save is not
  // of this map
  if ARestore.ReadInt <> FWeapon.Value then
    ARestore.Error(SSaveWeapon);
  FCurrentWeapon := ReadSlot;
  FIdealWeapon := ReadSlot;
  FPreviousWeapon := ReadSlot;
  FWeaponSwitchTime := ARestore.ReadInt;
  FWeaponEnabled := ARestore.ReadBool;
  FHiddenWeapon := ARestore.ReadBool;
  FWeaponGone := ARestore.ReadBool;
  FWeaponSoulcube := ReadSlot;
  FWeaponPda := ReadSlot;
  FWeaponFists := ReadSlot;
  FProjectilesFired := ARestore.ReadInt;
  FSoulCubeProjectile := TD3EntityPtr.FromValue(ARestore.ReadInt);
end;

function TD3PlayerWeapons.GetWeapon: ID3PlayerWeapon;
var
  LEntity: TD3Entity;
begin
  Result := nil;
  if not Assigned(FGame) then
    Exit;
  LEntity := FWeapon.GetEntity(FGame);
  if Assigned(LEntity) and not Supports(LEntity, ID3PlayerWeapon, Result) then
    Result := nil;
end;

function TD3PlayerWeapons.SlotName(const ASlot: Integer): AnsiString;
begin
  Result := FPlayer.SpawnArgs.GetString(AnsiString(Format(SWeaponKey, [ASlot])));
end;

function TD3PlayerWeapons.SlotFlag(const AFormat: string; const ASlot: Integer): Boolean;
begin
  Result := FPlayer.SpawnArgs.GetBool(AnsiString(Format(AFormat, [ASlot])));
end;

function TD3PlayerWeapons.NoWeapons: Boolean;
var
  LWorldEntity: TD3Entity;
begin
  LWorldEntity := FWorld.GetWorldEntity;
  Result := Assigned(LWorldEntity) and LWorldEntity.SpawnArgs.GetBool(SNoWeaponsKey);
end;

function TD3PlayerWeapons.InCinematic: Boolean;
begin
  Result := Assigned(FGame) and FGame.IsInCinematic;
end;

function TD3PlayerWeapons.Time: Integer;
begin
  if Assigned(FGame) then
    Result := FGame.GetTime
  else
    Result := 0;
end;

function TD3PlayerWeapons.IsSpectating: Boolean;
begin
  Result := Assigned(FLinks.IsSpectating) and FLinks.IsSpectating();
end;

procedure TD3PlayerWeapons.SetupWeaponEntity;
var
  LWeapon: ID3PlayerWeapon;
  LEntity: TD3Entity;
begin
  LWeapon := GetWeapon;
  if Assigned(LWeapon) then
  begin
    // get rid of old weapon
    LWeapon.Clear;
    FCurrentWeapon := -1;
    Exit;
  end;
  // with no ammo_types the game stops in InitWeapons, as idWeapon::GetAmmoNameForNum in idPlayer::Init
  if not Assigned(FGame) then
    Exit;
  LEntity := FGame.SpawnEntityClass(SWeaponClass, nil);
  if not (Assigned(LEntity) and Supports(LEntity, ID3PlayerWeapon, LWeapon)) then
    Exit;
  FWeapon := TD3EntityPtr.Make(FGame, LEntity);
  LWeapon.SetOwner(FOwnerLink);
  FCurrentWeapon := -1;
  // idWeapon::CacheWeapon of each slot only loads media: not ported
end;

procedure TD3PlayerWeapons.InitWeapons;
var
  LWeapon: ID3PlayerWeapon;
  LSkill: Integer;
begin
  LWeapon := GetWeapon;
  if not Assigned(LWeapon) then
    Exit;
  // idPlayer::Init
  FCurrentWeapon := -1;
  FIdealWeapon := -1;
  FPreviousWeapon := -1;
  FWeaponSwitchTime := 0;
  FWeaponEnabled := True;
  FWeaponSoulcube := SlotForWeapon('weapon_soulcube');
  FWeaponPda := SlotForWeapon('weapon_pda');
  FWeaponFists := SlotForWeapon('weapon_fists');
  // RestorePersistantInfo with idInventory::RestoreInventory: weapon_nightmare at skill 3 or more
  LSkill := 1;
  if Assigned(FLinks.Skill) then
    LSkill := FLinks.Skill();
  if LSkill >= 3 then
    FInventory.RestoreAmmoAndWeapons(FPlayer.SpawnArgs, FPlayer.SpawnArgs.GetString(SNightmareWeaponKey))
  else
    FInventory.RestoreAmmoAndWeapons(FPlayer.SpawnArgs, FPlayer.SpawnArgs.GetString(SWeaponKeyName));
  FIdealWeapon := FPlayer.SpawnArgs.GetInt('current_weapon', '1');
  SetupWeaponEntity;
  FCurrentWeapon := -1;
  FPreviousWeapon := -1;
  FHiddenWeapon := False;
end;

procedure TD3PlayerWeapons.ApplyWorldRules;
var
  LWeapon: ID3PlayerWeapon;
begin
  LWeapon := GetWeapon;
  if not Assigned(LWeapon) then
    Exit;
  if NoWeapons then
  begin
    FHiddenWeapon := True;
    LWeapon.LowerWeapon;
    FIdealWeapon := 0;
  end
  else
    FHiddenWeapon := False;
end;

function TD3PlayerWeapons.SlotForWeapon(const AWeaponName: AnsiString): Integer;
var
  LSlot: Integer;
begin
  for LSlot := 0 to D3_MAX_WEAPONS - 1 do
    if SlotName(LSlot) = AWeaponName then
      Exit(LSlot);
  // not found
  Result := -1;
end;

procedure TD3PlayerWeapons.SwitchTo(const ASlot: Integer);
begin
  // the three callers of the original (NextBestWeapon, NextWeapon, PrevWeapon) end with UpdateHudWeapon
  FIdealWeapon := ASlot;
  FWeaponSwitchTime := Time + D3_WEAPON_SWITCH_DELAY;
  UpdateHudWeapon;
end;

procedure TD3PlayerWeapons.UpdateHudWeapon;
begin
  if Assigned(FLinks.UpdateHudWeapon) then
    FLinks.UpdateHudWeapon();
end;

procedure TD3PlayerWeapons.NextBestWeapon;
var
  LSlot: Integer;
  LName: AnsiString;
begin
  if not FWeaponEnabled then
    Exit;
  LSlot := D3_MAX_WEAPONS;
  while LSlot > 0 do
  begin
    Dec(LSlot);
    LName := SlotName(LSlot);
    if (LName = '') or (not FInventory.HasWeapon(LSlot)) or (FInventory.HasAmmoForWeapon(LName) = 0) then
      Continue;
    if not SlotFlag(SBestKey, LSlot) then
      Continue;
    Break;
  end;
  SwitchTo(LSlot);
end;

procedure TD3PlayerWeapons.NextWeapon;
var
  LSlot: Integer;
  LName: AnsiString;
begin
  if (not FWeaponEnabled) or IsSpectating or FHiddenWeapon or InCinematic or NoWeapons or (FPlayer.Health < 0) then
    Exit;
  // check if we have any weapons
  if FInventory.Weapons = 0 then
    Exit;
  LSlot := FIdealWeapon;
  while True do
  begin
    Inc(LSlot);
    if LSlot >= D3_MAX_WEAPONS then
      LSlot := 0;
    LName := SlotName(LSlot);
    if not SlotFlag(SCycleKey, LSlot) then
      Continue;
    if LName = '' then
      Continue;
    if not FInventory.HasWeapon(LSlot) then
      Continue;
    if FInventory.HasAmmoForWeapon(LName) <> 0 then
      Break;
  end;
  if (LSlot <> FCurrentWeapon) and (LSlot <> FIdealWeapon) then
    SwitchTo(LSlot);
end;

procedure TD3PlayerWeapons.PrevWeapon;
var
  LSlot: Integer;
  LName: AnsiString;
begin
  if (not FWeaponEnabled) or IsSpectating or FHiddenWeapon or InCinematic or NoWeapons or (FPlayer.Health < 0) then
    Exit;
  // check if we have any weapons
  if FInventory.Weapons = 0 then
    Exit;
  LSlot := FIdealWeapon;
  while True do
  begin
    Dec(LSlot);
    if LSlot < 0 then
      LSlot := D3_MAX_WEAPONS - 1;
    LName := SlotName(LSlot);
    if not SlotFlag(SCycleKey, LSlot) then
      Continue;
    if LName = '' then
      Continue;
    if not FInventory.HasWeapon(LSlot) then
      Continue;
    if FInventory.HasAmmoForWeapon(LName) <> 0 then
      Break;
  end;
  if (LSlot <> FCurrentWeapon) and (LSlot <> FIdealWeapon) then
    SwitchTo(LSlot);
end;

procedure TD3PlayerWeapons.SelectWeapon(const ANumber: Integer; const AForce: Boolean);
var
  LNumber: Integer;
  LName: AnsiString;
  LWeapon: ID3PlayerWeapon;
begin
  if (not FWeaponEnabled) or IsSpectating or InCinematic or (FPlayer.Health < 0) then
    Exit;
  if (ANumber < 0) or (ANumber >= D3_MAX_WEAPONS) then
    Exit;

  LNumber := ANumber;
  if (LNumber <> FWeaponPda) and NoWeapons then
  begin
    LNumber := FWeaponFists;
    FHiddenWeapon := not FHiddenWeapon;
    LWeapon := GetWeapon;
    if FHiddenWeapon and Assigned(LWeapon) then
      LWeapon.LowerWeapon
    else if Assigned(LWeapon) then
      LWeapon.RaiseWeapon;
  end;

  // va( "def_weapon%d", -1 ) is a key no player has
  LName := SlotName(LNumber);
  if LName = '' then
  begin
    if Assigned(FGame) then
      FGame.Printf(SInvalidWeapon);
    Exit;
  end;

  if AForce or FInventory.HasWeapon(LNumber) then
  begin
    if (FInventory.HasAmmoForWeapon(LName) = 0) and not SlotFlag(SAllowEmptyKey, LNumber) then
      Exit;
    if (FPreviousWeapon >= 0) and (FIdealWeapon = LNumber) and SlotFlag(SToggleKey, LNumber) then
    begin
      LName := SlotName(FPreviousWeapon);
      if (FInventory.HasAmmoForWeapon(LName) = 0) and not SlotFlag(SAllowEmptyKey, FPreviousWeapon) then
        Exit;
      FIdealWeapon := FPreviousWeapon;
    end
    else if (FWeaponPda >= 0) and (LNumber = FWeaponPda) and Assigned(FLinks.PdaCount) and (FLinks.PdaCount() = 0) then
    begin
      if Assigned(FLinks.ShowTip) then
        FLinks.ShowTip(FPlayer.SpawnArgs.GetString('text_infoTitle'), FPlayer.SpawnArgs.GetString('text_noPDA'));
      Exit;
    end
    else
      FIdealWeapon := LNumber;
    UpdateHudWeapon;
  end;
end;

procedure TD3PlayerWeapons.Reload;
var
  LWeapon: ID3PlayerWeapon;
begin
  if IsSpectating or InCinematic or (Assigned(FLinks.IsInfluenced) and FLinks.IsInfluenced()) then
    Exit;
  LWeapon := GetWeapon;
  if Assigned(LWeapon) and LWeapon.IsLinked then
    LWeapon.Reload;
end;

procedure TD3PlayerWeapons.PerformImpulse(const AImpulse: Integer);
begin
  if (AImpulse >= D3_IMPULSE_0) and (AImpulse <= D3_IMPULSE_12) then
  begin
    SelectWeapon(AImpulse, False);
    Exit;
  end;
  case AImpulse of
    D3_IMPULSE_13:
      Reload;
    D3_IMPULSE_14:
      NextWeapon;
    D3_IMPULSE_15:
      PrevWeapon;
  end;
end;

procedure TD3PlayerWeapons.StopFiring;
var
  LWeapon: ID3PlayerWeapon;
begin
  SetScriptFlag(SAttackHeldFlag, False);
  SetScriptFlag(SWeaponFiredFlag, False);
  SetScriptFlag(SReloadFlag, False);
  LWeapon := GetWeapon;
  if Assigned(LWeapon) then
    LWeapon.EndAttack;
end;

procedure TD3PlayerWeapons.FireWeapon;
var
  LWeapon: ID3PlayerWeapon;
begin
  LWeapon := GetWeapon;
  if (not FHiddenWeapon) and LWeapon.IsReady then
  begin
    if (LWeapon.AmmoInClip <> 0) or (LWeapon.AmmoAvailable <> 0) then
    begin
      SetScriptFlag(SAttackHeldFlag, True);
      LWeapon.BeginAttack;
      if (FWeaponSoulcube >= 0) and (FCurrentWeapon = FWeaponSoulcube) then
      begin
        if Assigned(FLinks.SoulCubeNotReady) then
          FLinks.SoulCubeNotReady();
        SelectWeapon(FPreviousWeapon, False);
      end;
    end
    else
      NextBestWeapon;
  end;

  // the hud of the original is always there in single player
  if Assigned(FLinks.IsTipUp) and FLinks.IsTipUp() and Assigned(FLinks.HideTip) then
    FLinks.HideTip();
end;

procedure TD3PlayerWeapons.WeaponCombat(const AUsercmd: TD3Usercmd; const AOldButtons: Integer);
var
  LWeapon: ID3PlayerWeapon;
begin
  if Assigned(FLinks.IsWeaponBlocked) and FLinks.IsWeaponBlocked() then
    Exit;
  if (not FWeaponEnabled) or InCinematic then
    Exit;

  LWeapon := GetWeapon;
  LWeapon.RaiseWeapon;
  if LWeapon.IsReloading then
  begin
    if not GetScriptFlag(SReloadFlag) then
    begin
      SetScriptFlag(SReloadFlag, True);
      ScriptState('ReloadWeapon', True);
    end;
  end
  else
    SetScriptFlag(SReloadFlag, False);

  // the soul cube in the air keeps the weapon of now
  if (FIdealWeapon = FWeaponSoulcube) and Assigned(FSoulCubeProjectile.GetEntity(FGame)) then
    FIdealWeapon := FCurrentWeapon;

  if FIdealWeapon <> FCurrentWeapon then
  begin
    if LWeapon.IsReady then
      LWeapon.PutAway;

    if LWeapon.IsHolstered then
    begin
      if (FCurrentWeapon <> FWeaponPda) and not SlotFlag(SToggleKey, FCurrentWeapon) then
        FPreviousWeapon := FCurrentWeapon;
      FCurrentWeapon := FIdealWeapon;
      FWeaponGone := False;
      LWeapon.GetWeaponDef(SlotName(FCurrentWeapon), FInventory.ClipAmmo(FCurrentWeapon));
      SetAnimPrefix(SlotName(FCurrentWeapon));
      LWeapon.RequestRaise;
    end;
  end
  else
  begin
    // if you drop and re-get weap, you may miss the = false above
    FWeaponGone := False;
    if LWeapon.IsHolstered then
    begin
      if LWeapon.AmmoAvailable = 0 then
        // weapons can switch automatically if they have no more ammo
        NextBestWeapon
      else
      begin
        LWeapon.RequestRaise;
        ScriptState('RaiseWeapon', False);
      end;
    end;
  end;

  // check for attack
  SetScriptFlag(SWeaponFiredFlag, False);
  if ((AUsercmd.Buttons and BUTTON_ATTACK) <> 0) and not FWeaponGone then
    FireWeapon
  else if (AOldButtons and BUTTON_ATTACK) <> 0 then
  begin
    SetScriptFlag(SAttackHeldFlag, False);
    LWeapon.EndAttack;
  end;

  // update our ammo clip in our inventory
  if (FCurrentWeapon >= 0) and (FCurrentWeapon < D3_MAX_WEAPONS) then
    FInventory.SetClip(FCurrentWeapon, LWeapon.AmmoInClip);
end;

procedure TD3PlayerWeapons.WeaponNpc(const AUsercmd: TD3Usercmd; const AOldButtons: Integer);
begin
  // idPlayer::Weapon_NPC: the weapon goes down, the attack button talks
  if FIdealWeapon <> FCurrentWeapon then
    WeaponCombat(AUsercmd, AOldButtons);
  StopFiring;
  GetWeapon.LowerWeapon;
  if ((AUsercmd.Buttons and BUTTON_ATTACK) <> 0) and ((AOldButtons and BUTTON_ATTACK) = 0) and
    Assigned(FLinks.TalkToFocusCharacter) then
    FLinks.TalkToFocusCharacter();
end;

procedure TD3PlayerWeapons.WeaponGui(const AUsercmd: TD3Usercmd; const AOldButtons: Integer);
begin
  // idPlayer::Weapon_GUI: the weapon goes down unless the objective system is open, a change of the attack button is
  // a click on the gui
  if not (Assigned(FLinks.IsObjectiveSystemOpen) and FLinks.IsObjectiveSystemOpen()) then
  begin
    if FIdealWeapon <> FCurrentWeapon then
      WeaponCombat(AUsercmd, AOldButtons);
    StopFiring;
    GetWeapon.LowerWeapon;
  end;
  if (((AOldButtons xor AUsercmd.Buttons) and BUTTON_ATTACK) <> 0) and Assigned(FLinks.ClickActiveGui) then
    FLinks.ClickActiveGui((AUsercmd.Buttons and BUTTON_ATTACK) <> 0);
end;

procedure TD3PlayerWeapons.UpdateWeapon(const AUsercmd: TD3Usercmd; const AOldButtons: Integer;
  const AViewOrigin: TIdVec3; const AViewAxis: TIdMat3);
var
  LWeapon: ID3PlayerWeapon;
begin
  LWeapon := GetWeapon;
  if (not Assigned(LWeapon)) or (FPlayer.Health <= 0) then
    Exit;

  // always make sure the weapon is correctly setup before accessing it
  if not LWeapon.IsLinked then
  begin
    if FIdealWeapon = -1 then
      Exit;
    LWeapon.GetWeaponDef(SlotName(FIdealWeapon), FInventory.ClipAmmo(FIdealWeapon));
    // the original assigns animPrefix here and does not strip it
    if Assigned(FLinks.SetAnimPrefix) then
      FLinks.SetAnimPrefix(SlotName(FIdealWeapon));
  end;

  if FHiddenWeapon and ((AUsercmd.Buttons and BUTTON_ATTACK) <> 0) and Assigned(FLinks.IsTipUp) and
    FLinks.IsTipUp() and Assigned(FLinks.HideTip) then
    FLinks.HideTip();

  // the drag of entities (g_dragEntity) is not ported; gui handling overrides weapon use
  if Assigned(FLinks.HasActiveGui) and FLinks.HasActiveGui() then
    WeaponGui(AUsercmd, AOldButtons)
  else if Assigned(FLinks.HasLivingFocusCharacter) and FLinks.HasLivingFocusCharacter() then
    WeaponNpc(AUsercmd, AOldButtons)
  else
    WeaponCombat(AUsercmd, AOldButtons);

  if FHiddenWeapon then
    LWeapon.LowerWeapon;

  // update weapon state, particles, dlights, etc
  LWeapon.PresentWeapon(AViewOrigin, AViewAxis);
end;

procedure TD3PlayerWeapons.EnterCinematic;
var
  LWeapon: ID3PlayerWeapon;
begin
  LWeapon := GetWeapon;
  if FWeaponEnabled and Assigned(LWeapon) then
    LWeapon.EnterCinematic;
end;

procedure TD3PlayerWeapons.ExitCinematic;
var
  LWeapon: ID3PlayerWeapon;
begin
  LWeapon := GetWeapon;
  if FWeaponEnabled and Assigned(LWeapon) then
    LWeapon.ExitCinematic;
end;

procedure TD3PlayerWeapons.EnableWeapon;
var
  LWeapon: ID3PlayerWeapon;
begin
  FHiddenWeapon := NoWeapons;
  FWeaponEnabled := True;
  LWeapon := GetWeapon;
  if Assigned(LWeapon) then
    LWeapon.ExitCinematic;
end;

procedure TD3PlayerWeapons.DisableWeapon;
var
  LWeapon: ID3PlayerWeapon;
begin
  FHiddenWeapon := NoWeapons;
  FWeaponEnabled := False;
  LWeapon := GetWeapon;
  if Assigned(LWeapon) then
    LWeapon.EnterCinematic;
end;

procedure TD3PlayerWeapons.SelectWeaponByName(const AWeaponName: AnsiString);
var
  LSlot, LNumber: Integer;
  LWeapon: ID3PlayerWeapon;
begin
  if FHiddenWeapon and NoWeapons then
  begin
    FIdealWeapon := FWeaponFists;
    LWeapon := GetWeapon;
    if Assigned(LWeapon) then
      LWeapon.HideWeapon;
    Exit;
  end;

  LNumber := -1;
  for LSlot := 0 to D3_MAX_WEAPONS - 1 do
    if FInventory.HasWeapon(LSlot) and (SlotName(LSlot) = AWeaponName) then
    begin
      LNumber := LSlot;
      Break;
    end;

  if LNumber < 0 then
  begin
    if Assigned(FGame) then
      FGame.Warning(AnsiString(Format(SNotCarrying, [string(FPlayer.GetName), string(AWeaponName)])));
    Exit;
  end;

  FHiddenWeapon := False;
  FIdealWeapon := LNumber;
  UpdateHudWeapon;
end;

function TD3PlayerWeapons.CurrentWeaponName: AnsiString;
begin
  if FCurrentWeapon >= 0 then
    Result := SlotName(FCurrentWeapon)
  else
    Result := '';
end;

function TD3PlayerWeapons.PreviousWeaponName: AnsiString;
begin
  if FPreviousWeapon < 0 then
    Exit(SlotName(0));
  if NoWeapons then
    Result := SlotName(0)
  else
    Result := SlotName(FPreviousWeapon);
end;

function TD3PlayerWeapons.IdealWeaponName: AnsiString;
begin
  if FIdealWeapon >= 0 then
    Result := SlotName(FIdealWeapon)
  else
    Result := '';
end;

procedure TD3PlayerWeapons.AddProjectilesFired(const ACount: Integer);
begin
  Inc(FProjectilesFired, ACount);
end;

procedure TD3PlayerWeapons.SetSoulCubeProjectile(const AProjectile: TD3Entity);
begin
  FSoulCubeProjectile := TD3EntityPtr.Make(FGame, AProjectile);
end;

function TD3PlayerWeapons.SoulCubeProjectile: TD3Entity;
begin
  Result := FSoulCubeProjectile.GetEntity(FGame);
end;

procedure TD3PlayerWeapons.ScriptState(const AName: AnsiString; const AUpdate: Boolean);
begin
  if Assigned(FLinks.ScriptState) then
    FLinks.ScriptState(AName, AUpdate);
end;

procedure TD3PlayerWeapons.SetScriptFlag(const AName: AnsiString; const AValue: Boolean);
begin
  if Assigned(FLinks.SetScriptFlag) then
    FLinks.SetScriptFlag(AName, AValue);
end;

function TD3PlayerWeapons.GetScriptFlag(const AName: AnsiString): Boolean;
begin
  Result := Assigned(FLinks.GetScriptFlag) and FLinks.GetScriptFlag(AName);
end;

procedure TD3PlayerWeapons.SetAnimPrefix(const AWeaponName: AnsiString);
var
  LPrefix: AnsiString;
begin
  if not Assigned(FLinks.SetAnimPrefix) then
    Exit;
  // animPrefix.Strip( "weapon_" ): every leading copy...
  LPrefix := AWeaponName;
  while (Length(LPrefix) >= Length(SWeaponPrefix)) and (Copy(LPrefix, 1, Length(SWeaponPrefix)) = SWeaponPrefix) do
    Delete(LPrefix, 1, Length(SWeaponPrefix));
  // and every trailing copy
  while (Length(LPrefix) >= Length(SWeaponPrefix)) and
    (Copy(LPrefix, Length(LPrefix) - Length(SWeaponPrefix) + 1, MaxInt) = SWeaponPrefix) do
    SetLength(LPrefix, Length(LPrefix) - Length(SWeaponPrefix));
  FLinks.SetAnimPrefix(LPrefix);
end;

procedure TD3PlayerWeapons.WeaponFireFeedback;
var
  LWeapon: ID3PlayerWeapon;
begin
  LWeapon := GetWeapon;
  // the spawn args of a linked weapon are its def (idWeapon::GetWeaponDef)
  if Assigned(LWeapon) and Assigned(FLinks.WeaponFireFeedback) then
    FLinks.WeaponFireFeedback(LWeapon.GetEntity.SpawnArgs);
end;

procedure TD3PlayerWeapons.CalculateViewWeaponPos(const AOffsets: TD3WeaponViewOffsets; out AOrigin: TIdVec3;
  out AAxis: TIdMat3);
begin
  AOrigin.Zero;
  AAxis := TIdMat3.Identity;
  if Assigned(FLinks.CalculateViewWeaponPos) then
    FLinks.CalculateViewWeaponPos(AOffsets, AOrigin, AAxis);
end;

end.
