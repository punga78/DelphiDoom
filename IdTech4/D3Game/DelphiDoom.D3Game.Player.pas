{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idPlayer (the state only)                  }
{                                                                              }
{  Reduced port of Doom 3 (id Software): game\Player.cpp. Only the state that   }
{  the rest of the game library asks of a player: the health and the damage,    }
{  the spectator flag, the angles of the view (idTrigger_Multi::CheckFacing),   }
{  an inventory of named items (idGameLocal::RequirementMet), what a picked up  }
{  idItem gives (health, stamina, heartRate, armor, ammo, weapons) and the      }
{  think that touches the triggers (idEntity::TouchTriggers), the usercmd and   }
{  the weapons (TD3PlayerWeapons), the first person view of Think and          }
{  CalculateRenderView (TD3PlayerView), the kick of Damage, ui_autoSwitch, the }
{  movement of Move (TD3PlayerMovement: idPhysics_Player, AdjustSpeed,         }
{  CrashLand), the animator and the script of the idActor part                 }
{  (TD3PlayerAnimation, g_playerScript), Teleport and Event_ExitTeleporter,    }
{  SavePersistantInfo and the items of RestoreInventory. No powerups or HUD.   }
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
unit DelphiDoom.D3Game.Player;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.Inventory, DelphiDoom.D3Game.PlayerJournal, DelphiDoom.D3Game.EntityEvents,
  DelphiDoom.MathCore.Float.Mat3, DelphiDoom.D3Game.Camera.Types, DelphiDoom.D3Game.PlayerWeapons,
  DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Game.PlayerView.Types, DelphiDoom.D3Game.PlayerView,
  DelphiDoom.D3Game.PlayerAnimation.Intf, DelphiDoom.D3Game.PlayerAnimation.Types, DelphiDoom.D3Game.GravityCVar.Intf,
  DelphiDoom.D3Game.StaminaCVar.Intf, DelphiDoom.D3Game.PlayerMovement;

type
  /// <summary>
  ///   idPlayer, reduced to its state: it takes damage (<c>fl.takedamage</c>), can be a spectator (it then touches no
  ///   trigger), has the angles of its view and an inventory of items by name. Its think runs the physics and touches
  ///   the triggers it is in.
  /// </summary>
  TD3Player = class(TD3Entity)
  strict private
    FSpectating: Boolean;
    FView: TD3PlayerView;
    FViewAxis: TIdMat3;
    FSpawnAngles: TIdAngles;
    FSpawnAnglesSet: Boolean;
    FItemNames: TStringList;
    FInventory: TD3Inventory;
    FJournal: TD3PlayerJournal;
    FMaxHealth: Integer;
    FArmor: Integer;
    FMaxArmor: Integer;
    FMovement: TD3PlayerMovement;
    FRenderView: TD3ViewParms;
    FRenderViewTime: Integer;
    FHasRenderView: Boolean;
    FWeapons: TD3PlayerWeapons;
    FUsercmd: TD3Usercmd;
    FNextUsercmd: TD3Usercmd;
    FOldButtons: Integer;
    FOldFlags: Integer;
    FUsercmdFlagsSet: Boolean;
    FAnimation: ID3PlayerAnimation;
    FLastDamageTime: Integer;
    FTeleportEntity: TD3EntityPtr;
    FTeleportKiller: Integer;
    procedure SpawnAnimation;
    procedure RestorePersistantItems;
    procedure UpdateAnimation;
    function BodyInput: TD3PlayerBodyInput;
    function GiveHealth(const AValue: AnsiString): Boolean;
    function WeaponLinks: TD3PlayerWeaponLinks;
    procedure EvaluateWeaponControls;
    procedure UpdateWeapon;
    function GiveStamina(const AValue: AnsiString): Boolean;
    function GiveArmor(const AValue: AnsiString): Boolean;
    procedure WarnUnknownStat(const AStatName: AnsiString);
    function GetViewAngles: TIdAngles;
    procedure SetViewAnglesValue(const AAngles: TIdAngles);
    function Motion: TD3PlayerMotion;
    function FrameNum: Integer;
    function AutoSwitch: Boolean;
    function WeaponViewOffsets(out AOffsets: TD3WeaponViewOffsets): Boolean;
    procedure UpdateViewAngles;
    class function ViewUsercmd(const AUsercmd: TD3Usercmd): TD3ViewUsercmd; static;
    procedure BeginMove;
    procedure EndMove;
    function GetStamina: Single;
  public
    /// <summary>
    ///   A player with an empty inventory; the limits are read at the spawn. <c>AGravity</c> and <c>AStamina</c> are
    ///   g_gravity and pm_stamina (nil: 1066 and 24).
    /// </summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller = nil;
      const AGravity: ID3GravityCVar = nil; const AStamina: ID3StaminaCVar = nil);
    destructor Destroy; override;
    /// <summary>
    ///   idPlayer::Spawn (reduced): the player takes damage and thinks every frame; its <c>health</c> is 100 if the
    ///   key is missing
    /// </summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   idPlayer::Think (reduced): the physics, then <c>TouchTriggers</c> for a player that is alive and is not a
    ///   spectator
    /// </summary>
    procedure Think; override;
    /// <summary>
    ///   idPlayer::Damage (reduced): nothing happens to the player in a cinematic, otherwise the damage of idEntity
    ///   (armor, knockback, damage_scale of the skill and god mode are not ported), after the kick of the view
    ///   (idPlayerView::DamageImpulse) of a player alive
    /// </summary>
    procedure Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3; const ADamageDefName: AnsiString;
      const AScale: Single; const ALocation: Integer); override;
    /// <summary>idPlayer::EnterCinematic (reduced): the player hides</summary>
    procedure EnterCinematic;
    /// <summary>idPlayer::ExitCinematic (reduced): the player shows again</summary>
    procedure ExitCinematic;
    /// <summary>
    ///   idPlayer::CalculateRenderView: the view of the camera of the game (which also lets an animation end), else
    ///   the first person view with the field of view of CalcFov (the third person views are not ported)
    /// </summary>
    procedure CalculateRenderView;
    /// <summary>The view was calculated at that time (<c>renderView->time</c>)</summary>
    function HasRenderViewAt(const ATime: Integer): Boolean;
    /// <summary>The view of the last calculation (the camera or the first person view)</summary>
    property RenderView: TD3ViewParms read FRenderView;
    function IsPlayer: Boolean; override;
    function FindInventoryItem(const AName: AnsiString): Boolean; override;
    procedure RemoveInventoryItem(const AName: AnsiString); override;
    /// <summary>The names of the items, each one preceded by a space, in the order of the inventory</summary>
    function ItemsText: string;
    /// <summary>
    ///   idPlayer::SpawnToPoint (reduced): the player is placed at the point and looks along the angles of the spot
    /// </summary>
    procedure SpawnToPoint(const AOrigin: TIdVec3; const AAngles: TIdAngles);
    /// <summary>
    ///   idPlayer::Teleport: the weapon goes down, the player is placed a clip epsilon above the point (on the floor
    ///   within 16 units if it has no ground contacts) with no velocity, looks along the angles with the legs
    ///   straight, and in single player what it lands on is named in a warning (KillBox catching the teleport).
    ///   <c>ADestination</c> (may be nil) is where <c>exitTeleporter</c> sends it. The IK of the feet is not ported.
    /// </summary>
    procedure Teleport(const AOrigin: TIdVec3; const AAngles: TIdAngles; const ADestination: TD3Entity);
    /// <summary>
    ///   idPlayer::Event_ExitTeleporter: the player shows again at the destination of the last teleport, looks along
    ///   its axis and is pushed along it (<c>push</c>, 300); the telefrag of a player killed in the teleport, else
    ///   KillBox. Nothing if the player is not in a teleport. The flash of the view is not ported.
    /// </summary>
    procedure ExitTeleporter;
    /// <summary>idPlayer::IsInTeleport: a teleport with a destination is under way</summary>
    function IsInTeleport: Boolean;
    /// <summary>idPlayer::TeleportDeath: the entity number of who killed the player in the teleport</summary>
    procedure TeleportDeath(const AKiller: Integer);
    /// <summary>
    ///   idPlayer::SavePersistantInfo with idInventory::GetPersistantData, into <c>ADict</c> (emptied first): what
    ///   the next map gives back at the spawn (armor, ammo, the names of the items, <c>weapon_bits</c>, health,
    ///   <c>current_weapon</c>). The PDAs, videos, emails and level triggers are not kept.
    /// </summary>
    procedure SavePersistantInfo(const ADict: TIdDict);
    /// <summary>Puts an item of that name in the inventory</summary>
    procedure GiveInventoryItem(const AName: AnsiString); overload;
    /// <summary>
    ///   idPlayer::GiveInventoryItem: an item carried with all its keys. Only its <c>inv_name</c> is kept (the
    ///   inventory is a list of names with no duplicates).
    /// </summary>
    function GiveInventoryItem(const AItemArgs: TIdDict): Boolean; overload;
    /// <summary>
    ///   idPlayer::GiveItem( idItem ): gives each attribute of an item (its <c>inv_</c> keys without the prefix).
    ///   True if at least one was taken.
    /// </summary>
    function GiveItem(const AAttributes: TIdDict): Boolean;
    /// <summary>
    ///   idPlayer::Give with idInventory::Give: <c>health</c>, <c>stamina</c>, <c>heartRate</c> (accepted, no state)
    ///   and <c>armor</c>; the <c>ammo_</c>, <c>inclip_</c> and <c>weapon</c> stats go to the inventory. A dead player
    ///   takes nothing. Powerups and air are not ported and are not taken; an unknown stat warns.
    /// </summary>
    function Give(const AStatName, AValue: AnsiString): Boolean;
    /// <summary>The spectator flag: a spectator touches no trigger</summary>
    property Spectating: Boolean read FSpectating write FSpectating;
    /// <summary>The angles of the view; writing them is idPlayer::SetViewAngles (the deltas follow the usercmd)</summary>
    property ViewAngles: TIdAngles read GetViewAngles write SetViewAnglesValue;
    /// <summary>The first person view: angles, bob, kicks, eye, field of view, view weapon</summary>
    property View: TD3PlayerView read FView;
    /// <summary>The ammo and the weapons</summary>
    property Inventory: TD3Inventory read FInventory;
    /// <summary>The tips, PDAs, emails, videos and objectives</summary>
    property Journal: TD3PlayerJournal read FJournal;
    /// <summary>idPlayer::ShowTip: nothing while a tip is up; with <c>AAutoHide</c> it goes away after 5 seconds</summary>
    procedure ShowTip(const ATitle, AText: AnsiString; const AAutoHide: Boolean);
    /// <summary>idPlayer::HideTip</summary>
    procedure HideTip;
    /// <summary>The <c>EVENT</c> lines ported: <c>hideTip</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents); static;
    /// <summary>inventory.armor</summary>
    property Armor: Integer read FArmor;
    /// <summary>The stamina</summary>
    property Stamina: Single read GetStamina;
    /// <summary>idPhysics_Player, the stamina and the speed (no physics in a game with no clip)</summary>
    property Movement: TD3PlayerMovement read FMovement;
    /// <summary>
    ///   gameLocal.usercmds[ entityNumber ]: the command of the frame to come, that the next think latches (with no
    ///   command the player presses nothing)
    /// </summary>
    procedure SetUsercmd(const AUsercmd: TD3Usercmd);
    /// <summary><c>give health</c>: the health is inventory.maxHealth</summary>
    procedure FillHealth;
    /// <summary><c>give armor</c>: the armor is inventory.maxarmor</summary>
    procedure FillArmor;
    /// <summary>usercmd: the command of the last think</summary>
    property Usercmd: TD3Usercmd read FUsercmd;
    /// <summary>The weapons (the weapon entity, the slots, the change of weapon, the fire)</summary>
    property Weapons: TD3PlayerWeapons read FWeapons;
    /// <summary>
    ///   The animator and the script of the player (the idActor part of idPlayer); nil when the game gives none
    ///   (<c>g_playerScript 0</c>, the rigs of the tests)
    /// </summary>
    property Animation: ID3PlayerAnimation read FAnimation;
  end;

implementation

uses
  DelphiDoom.IdLib.Text.Strings, DelphiDoom.Scanner.IdCNumbers, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Camera, DelphiDoom.D3Game.PlayerGame.Intf,
  DelphiDoom.D3Game.PlayerWeapon.Intf, DelphiDoom.D3Game.WeaponView.Intf, DelphiDoom.D3Game.PlayerAnimations.Intf,
  DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.PlayerMoveRules, DelphiDoom.D3Game.PlayerLanding,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.Physics.Player, DelphiDoom.D3Game.EntityFloor,
  DelphiDoom.D3Game.KillBox;

const
  D3_MAX_STAMINA = 100;
  // the distance of the floor below the destination of idPlayer::Teleport
  D3_TELEPORT_FLOOR_DISTANCE: Single = 16.0;
  // INVALID_JOINT of Model.h
  D3_INVALID_JOINT = -1;
  SDamageTelefrag: AnsiString = 'damage_telefrag';
  STeleportExitSound: AnsiString = 'snd_teleport_exit';
  SPushKey: AnsiString = 'push';
  SDefaultPush: AnsiString = '300';
  // the keys of the persistent info (idPlayer::SavePersistantInfo, idInventory::GetPersistantData)
  SArmorKey: AnsiString = 'armor';
  SItemsKey: AnsiString = 'items';
  SItemKey = 'item_%d inv_name';
  SHealthKey: AnsiString = 'health';
  SCurrentWeaponKey: AnsiString = 'current_weapon';
  D3_TIP_SECONDS = 5.0;
  // idRandom::MAX_RAND + 1: RandomInt( max ) is RandomInt() % max, so this is RandomInt()
  D3_RANDOM_RANGE = 32768;

  SUnknownStat = 'Unknown stat ''%s'' added to player''s inventory' + #10;
  SAutoSwitch = 'ui_autoSwitch';
  SIgnorePlayer = 'ignore_player';

constructor TD3Player.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
  const AGravity: ID3GravityCVar; const AStamina: ID3StaminaCVar);
var
  LSelf: TD3Player;
begin
  inherited Create(AWorld, AEventCanceller);
  // a local: a closure that captures the implicit Self is fragile at 64 bit
  LSelf := Self;
  FView := TD3PlayerView.Create(TD3PlayerViewSettings.Defaults,
    function: Integer
    begin
      Result := 0;
      if Assigned(LSelf.Game) then
        Result := LSelf.Game.RandomInt(D3_RANDOM_RANGE);
    end);
  FViewAxis := TIdMat3.Identity;
  FMovement := TD3PlayerMovement.Create(Self, AGravity, AStamina);
  // the original sets the spawn angles at the first think after idPlayer::SpawnToPoint; a player that was not placed
  // keeps its angles
  FSpawnAnglesSet := True;
  FTeleportKiller := -1;
  FItemNames := TStringList.Create;
  FInventory := TD3Inventory.Create(AWorld, SpawnArgs);
  FJournal := TD3PlayerJournal.Create;
  FWeapons := TD3PlayerWeapons.Create(Self, AWorld, FInventory, WeaponLinks);
  FItemNames.CaseSensitive := False;
  FItemNames.Duplicates := dupIgnore;
  FItemNames.Sorted := True;
end;

destructor TD3Player.Destroy;
begin
  // ~idPlayer deletes the weapon before the members go
  FWeapons.Free;
  // ~idActor: the threads of the animation states and of the script
  FAnimation := nil;
  FJournal.Free;
  FInventory.Free;
  FItemNames.Free;
  FView.Free;
  FMovement.Free;
  inherited Destroy;
end;

class procedure TD3Player.SpawnClass(const AInstance: TD3Class);
var
  LPlayer: TD3Player;
  LPhysics: ID3Physics;
begin
  LPlayer := TD3Player(AInstance);
  // idPlayer::RestorePersistantInfo: a player is alive unless its keys say otherwise (idEntity reads 0 by default)
  LPlayer.ChangeHealth(LPlayer.SpawnArgs.GetInt('health', '100'));
  // idInventory::RestoreInventory of the spawn args
  LPlayer.FMaxHealth := LPlayer.SpawnArgs.GetInt('maxhealth', '100');
  LPlayer.FArmor := LPlayer.SpawnArgs.GetInt('armor', '50');
  LPlayer.FMaxArmor := LPlayer.SpawnArgs.GetInt('maxarmor', '100');
  LPlayer.RestorePersistantItems;
  LPlayer.TakeDamage := True;
  // set our collision model (idPlayer::SetClipModel and the physics of Spawn), only in a game with a clip
  LPhysics := LPlayer.FMovement.Install(LPlayer.Game, LPlayer.CreatePhysicsHost,
    LPlayer.SpawnArgs.GetFloat('mass', '100'), LPlayer.GetPhysics.GetOrigin);
  if Assigned(LPhysics) then
    LPlayer.SetPhysics(LPhysics);
  LPlayer.BecomeActive(D3_TH_THINK);
  // allow thinking during cinematics
  LPlayer.MakeCinematic;
  // the weapon entity (none if the game has no class idWeapon)
  LPlayer.FWeapons.SetupWeaponEntity;
  // the idActor part of idPlayer: the animator, the anim states and the script object
  LPlayer.SpawnAnimation;
end;

procedure TD3Player.SpawnAnimation;
var
  LSource: ID3PlayerAnimationSource;
  LAnimations: ID3PlayerAnimations;
begin
  if not Supports(Game, ID3PlayerAnimationSource, LSource) then
    Exit;
  LAnimations := LSource.GetPlayerAnimations;
  if not Assigned(LAnimations) then
    Exit;
  FAnimation := LAnimations.CreateAnimation;
  if Assigned(FAnimation) and not FAnimation.Spawn(EntityNumber, GetName, SpawnArgs) then
    FAnimation := nil;
end;

function TD3Player.BodyInput: TD3PlayerBodyInput;
var
  LMotion: TD3PlayerMotion;
begin
  LMotion := Motion;
  Result.Health := Health;
  Result.HasGroundContacts := LMotion.HasGroundContacts;
  Result.IsCrouching := LMotion.IsCrouching;
  Result.ForwardMove := FUsercmd.ForwardMove;
  Result.RightMove := FUsercmd.RightMove;
  Result.ViewAngles := FView.Angles.ViewAngles;
end;

procedure TD3Player.UpdateAnimation;
var
  LInput: TD3PlayerConditionInput;
  LMotion: TD3PlayerMotion;
begin
  // update player script
  FAnimation.UpdateScript;
  // service animations
  if FSpectating or Game.IsInCinematic then
    Exit;
  LMotion := Motion;
  LInput := Default(TD3PlayerConditionInput);
  // minus the push velocity to avoid playing the walking animation and sounds when riding a mover
  LInput.Velocity := LMotion.LinearVelocity - LMotion.PushedLinearVelocity;
  LInput.ViewAxis := FViewAxis;
  LInput.XySpeed := FView.Bob.XySpeed;
  LInput.ForwardMove := FUsercmd.ForwardMove;
  LInput.RightMove := FUsercmd.RightMove;
  LInput.Buttons := FUsercmd.Buttons;
  LInput.Health := Health;
  LInput.Time := Game.GetTime;
  LInput.LastDamageTime := FLastDamageTime;
  // idPlayer::stamina, drained by AdjustSpeed
  LInput.Stamina := GetStamina;
  FAnimation.UpdateConditions(LInput);
  FAnimation.UpdateAnimState;
end;

function TD3Player.WeaponLinks: TD3PlayerWeaponLinks;
var
  LSelf: TD3Player;
begin
  // a local: a closure that captures the implicit Self is fragile at 64 bit
  LSelf := Self;
  Result.IsSpectating :=
    function: Boolean
    begin
      Result := LSelf.FSpectating;
    end;
  Result.IsTipUp :=
    function: Boolean
    begin
      Result := LSelf.FJournal.TipVisible;
    end;
  Result.HideTip :=
    procedure
    begin
      LSelf.HideTip;
    end;
  Result.PdaCount :=
    function: Integer
    begin
      Result := LSelf.FJournal.Pdas.Count;
    end;
  Result.ShowTip :=
    procedure(ATitle, AText: AnsiString)
    begin
      LSelf.ShowTip(ATitle, AText, True);
    end;
  Result.WeaponFireFeedback :=
    procedure(AWeaponDef: TIdDict)
    begin
      // idPlayer::WeaponFireFeedback: play the fire animation (blink_time: the player has no head that blinks)
      if Assigned(LSelf.FAnimation) then
        LSelf.FAnimation.SetFlag(SPlayerWeaponFired, True);
      if Assigned(LSelf.Game) then
        LSelf.FView.Feedback.WeaponFireFeedback(AWeaponDef, LSelf.Game.GetTime);
    end;
  Result.CalculateViewWeaponPos :=
    procedure(const AOffsets: TD3WeaponViewOffsets; out AOrigin: TIdVec3; out AAxis: TIdMat3)
    var
      LTime: Integer;
    begin
      LTime := 0;
      if Assigned(LSelf.Game) then
        LTime := LSelf.Game.GetTime;
      LSelf.FView.CalculateViewWeaponPos(LSelf.Motion, LTime, LSelf.FrameNum, AOffsets, AOrigin, AAxis);
    end;
  Result.Skill :=
    function: Integer
    var
      LGame: ID3PlayerGame;
    begin
      Result := 1;
      if Supports(LSelf.Game, ID3PlayerGame, LGame) then
        Result := LGame.GetPlayerSkill;
    end;
  Result.ScriptState :=
    procedure(AName: AnsiString; AUpdate: Boolean)
    begin
      if Assigned(LSelf.FAnimation) then
        LSelf.FAnimation.SetState(AName, AUpdate);
    end;
  Result.SetScriptFlag :=
    procedure(AName: AnsiString; AValue: Boolean)
    begin
      if Assigned(LSelf.FAnimation) then
        LSelf.FAnimation.SetFlag(AName, AValue);
    end;
  Result.GetScriptFlag :=
    function(AName: AnsiString): Boolean
    begin
      Result := Assigned(LSelf.FAnimation) and LSelf.FAnimation.GetFlag(AName);
    end;
  Result.SetAnimPrefix :=
    procedure(APrefix: AnsiString)
    begin
      if Assigned(LSelf.FAnimation) then
        LSelf.FAnimation.SetAnimPrefix(APrefix);
    end;
end;

function TD3Player.GetViewAngles: TIdAngles;
begin
  Result := FView.Angles.ViewAngles;
end;

procedure TD3Player.SetViewAnglesValue(const AAngles: TIdAngles);
begin
  FView.Angles.SetViewAngles(AAngles, ViewUsercmd(FUsercmd));
end;

class function TD3Player.ViewUsercmd(const AUsercmd: TD3Usercmd): TD3ViewUsercmd;
var
  LIndex: Integer;
begin
  Result.ForwardMove := AUsercmd.ForwardMove;
  Result.RightMove := AUsercmd.RightMove;
  for LIndex := 0 to 2 do
    Result.Angles[LIndex] := AUsercmd.Angles[LIndex];
  Result.Buttons := AUsercmd.Buttons;
end;

function TD3Player.Motion: TD3PlayerMotion;
begin
  if Assigned(FMovement.Physics) then
    Result := FMovement.Motion
  else
    // no physics of the player in a game with no clip: it stands still on the ground, the gravity is straight down
    Result := TD3PlayerMotion.Standing(GetPhysics.GetOrigin, TIdVec3.Create(0, 0, -1));
end;

function TD3Player.GetStamina: Single;
begin
  Result := FMovement.Speed.Stamina;
end;

procedure TD3Player.BeginMove;
var
  LState: TD3PlayerMoveState;
begin
  // the physics part of idPlayer::Move before RunPhysics (noclip is not ported)
  LState.Noclip := False;
  LState.Spectating := FSpectating;
  LState.Health := Health;
  LState.Frozen := Game.IsInCinematic or Assigned(Game.GetCamera);
  FMovement.BeginMove(FUsercmd, FView.Angles.ViewAngles, LState);
  // FIXME: physics gets disabled somehow
  BecomeActive(D3_TH_PHYSICS);
end;

procedure TD3Player.EndMove;
var
  LLanding: TD3PlayerLanding;
begin
  // AI_JUMP: bounce the view weapon (the sound of the ladder and the push of a monster under the player are not
  // ported)
  if FMovement.Physics.HasJumped then
    FView.Accels.LogJump(Game.GetTime);
  // idPlayer::CrashLand (pain_debounce_time and the sound snd_land_hard of a nodamage surface are not ported)
  LLanding := FMovement.EndMove;
  if LLanding.Landed then
    FView.Bob.Land(LLanding.LandChange, Game.GetTime);
  if LLanding.DamageDefName <> '' then
    Damage(nil, nil, TIdVec3.Create(0, 0, -1), LLanding.DamageDefName, 1.0, 0);
end;

function TD3Player.AutoSwitch: Boolean;
var
  LGame: ID3PlayerGame;
begin
  // the default of the cvar when the game has no user info
  Result := True;
  if Supports(Game, ID3PlayerGame, LGame) then
    Result := LGame.GetUserInfoBool(EntityNumber, SAutoSwitch, True);
end;

function TD3Player.FrameNum: Integer;
var
  LGame: ID3PlayerGame;
begin
  Result := 0;
  if Supports(Game, ID3PlayerGame, LGame) then
    Result := LGame.GetFrameNum;
end;

function TD3Player.WeaponViewOffsets(out AOffsets: TD3WeaponViewOffsets): Boolean;
var
  LWeapon: ID3PlayerWeapon;
  LView: ID3WeaponView;
begin
  AOffsets := TD3WeaponViewOffsets.Cleared;
  LWeapon := FWeapons.GetWeapon;
  Result := Assigned(LWeapon);
  if Result and Supports(LWeapon, ID3WeaponView, LView) then
    AOffsets := LView.GetViewOffsets;
end;

procedure TD3Player.UpdateViewAngles;
var
  LFrozen: Boolean;
begin
  // idPlayer::UpdateViewAngles (noclip, the private camera, the influences and the objective system are not ported)
  LFrozen := Game.IsInCinematic or Assigned(Game.GetCamera);
  if FView.Angles.Update(ViewUsercmd(FUsercmd), LFrozen, Health, Game.GetTime, FrameNum) then
    // orient the model towards the direction we're looking (idEntity::SetAngles of an actor: the view axis only)
    FViewAxis := TIdRotationConversions.AnglesToMat(TIdAngles.Create(0, FView.Angles.ViewAngles.Yaw, 0));
end;

procedure TD3Player.SetUsercmd(const AUsercmd: TD3Usercmd);
begin
  FNextUsercmd := AUsercmd;
end;

procedure TD3Player.FillHealth;
begin
  ChangeHealth(FMaxHealth);
end;

procedure TD3Player.FillArmor;
begin
  FArmor := FMaxArmor;
end;

procedure TD3Player.EvaluateWeaponControls;
begin
  // if this is the very first frame of the map, the impulse sequence of the usercmd is the one to compare to
  if not FUsercmdFlagsSet then
  begin
    FUsercmdFlagsSet := True;
    FOldFlags := FUsercmd.Flags;
  end;
  // idPlayer::EvaluateControls: the impulses (only the ones of the weapons are ported)
  if (FUsercmd.Flags and UCF_IMPULSE_SEQUENCE) <> (FOldFlags and UCF_IMPULSE_SEQUENCE) then
    FWeapons.PerformImpulse(FUsercmd.Impulse);
  FOldFlags := FUsercmd.Flags;
end;

procedure TD3Player.UpdateWeapon;
begin
  // the view weapon is placed from the first person view (idWeapon::PresentWeapon asks for
  // CalculateViewWeaponPos)
  FWeapons.UpdateWeapon(FUsercmd, FOldButtons, FView.FirstPersonViewOrigin, FView.FirstPersonViewAxis);
end;

procedure TD3Player.Think;
var
  LOldCmd: TD3Usercmd;
  LOffsets: TD3WeaponViewOffsets;
  LHasWeapon: Boolean;
begin
  // latch button actions
  FOldButtons := FUsercmd.Buttons;
  // grab out usercmd
  LOldCmd := FUsercmd;
  FUsercmd := FNextUsercmd;
  if Assigned(Game) and Game.IsInCinematic and Game.IsSkippingCinematic then
    Exit;
  if Assigned(Game) then
  begin
    // if this is the very first frame of the map, set the delta view angles based on the usercmd angles
    if not FSpawnAnglesSet then
    begin
      FSpawnAnglesSet := True;
      FView.Angles.SetViewAngles(FSpawnAngles, ViewUsercmd(FUsercmd));
    end;
    if Game.IsInCinematic then
    begin
      FUsercmd.ForwardMove := 0;
      FUsercmd.RightMove := 0;
      FUsercmd.UpMove := 0;
    end;
    // the log of the moves, centerView and zoomFov
    LHasWeapon := WeaponViewOffsets(LOffsets);
    FView.BeginThink(ViewUsercmd(LOldCmd), ViewUsercmd(FUsercmd), LHasWeapon, LOffsets.ZoomFov, Game.GetTime);
  end;
  // idPlayer::EvaluateControls: the impulses, AdjustSpeed, then the view angles
  EvaluateWeaponControls;
  if Assigned(Game) then
  begin
    FMovement.AdjustSpeed(FUsercmd, FSpectating, Game.GetMsec);
    FView.Bob.BobFrac := FMovement.Speed.BobFrac;
    UpdateViewAngles;
  end;
  if Assigned(FAnimation) then
    FAnimation.AdjustBodyAngles(BodyInput);
  // idPlayer::Move in the order of the original: the physics, the flags of the script (AI_CROUCH, AI_ONGROUND,
  // AI_ONLADDER, AI_JUMP), the bob, the landing
  if Assigned(Game) and Assigned(FMovement.Physics) then
    BeginMove;
  inherited Think;
  if Assigned(FAnimation) and Assigned(Game) then
    FAnimation.UpdateMoveConditions(Game.IsInCinematic, Motion);
  if Assigned(Game) then
    FView.Move(Motion, ViewUsercmd(FUsercmd), FSpectating, Health, Game.GetTime, Game.GetMsec);
  if Assigned(Game) and Assigned(FMovement.Physics) then
    EndMove;
  if (not FSpectating) and (Health > 0) and (not IsHidden) then
    TouchTriggers;
  if Assigned(FAnimation) and Assigned(Game) then
  begin
    UpdateAnimation;
    // clear out our pain flag so we can tell if we recieve any damage between now and the next time we think
    FAnimation.SetFlag(SPlayerPain, False);
  end;
  // calculate the exact bobbed view position, which is used to position the view weapon, among other things
  if Assigned(Game) then
    FView.CalculateFirstPersonView(Motion, Health, Game.GetTime);
  // this may use firstPersonView, or a thirdPeroson / camera view
  CalculateRenderView;
  if (not FSpectating) and (Health > 0) then
    UpdateWeapon;
end;

procedure TD3Player.Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3;
  const ADamageDefName: AnsiString; const AScale: Single; const ALocation: Integer);
var
  LDef: ID3EntityDef;
  LDamageFrom: TIdVec3;
  LLocalDamageVector: TIdVec3;
begin
  if Assigned(Game) and Game.IsInCinematic then
    Exit;
  // the kick of the view of idPlayer::Damage (armor, knockback and the damage scale of the skill are not ported):
  // the direction of the attack in the space of the body, only while the player is alive
  LDef := World.FindEntityDef(ADamageDefName);
  if Assigned(Game) and Assigned(LDef) and (not LDef.GetDict.GetBool(SIgnorePlayer)) and (Health > 0) then
  begin
    LDamageFrom := ADir;
    LDamageFrom.Normalize;
    FViewAxis.ProjectVector(LDamageFrom, LLocalDamageVector);
    FView.Feedback.DamageImpulse(LLocalDamageVector, LDef.GetDict, Game.GetTime);
  end;
  // lastDmgTime: the legs follow the push of the damage for half a second (idPlayer::UpdateConditions)
  if Assigned(Game) and Assigned(LDef) and (Health > 0) then
    FLastDamageTime := Game.GetTime;
  inherited Damage(AInflictor, AAttacker, ADir, ADamageDefName, AScale, ALocation);
end;

procedure TD3Player.EnterCinematic;
begin
  Hide;
  FWeapons.EnterCinematic;
  if Assigned(FAnimation) then
    FAnimation.EnterCinematic(Health <= 0);
end;

procedure TD3Player.ExitCinematic;
begin
  Show;
  FWeapons.ExitCinematic;
  if Assigned(FAnimation) then
    FAnimation.ExitCinematic;
end;

procedure TD3Player.CalculateRenderView;
var
  LCamera: TD3Entity;
  LOffsets: TD3WeaponViewOffsets;
  LHasWeapon: Boolean;
  LFov: Single;
begin
  if not Assigned(Game) then
    Exit;
  FRenderView := Default(TD3ViewParms);
  FRenderViewTime := Game.GetTime;
  FHasRenderView := True;
  // check if we should be drawing from a camera's POV
  LCamera := Game.GetCamera;
  if Assigned(LCamera) then
    TD3Camera(LCamera).GetViewParms(FRenderView)
  else
  begin
    // the first person view (the third person views are not ported)
    FRenderView.Origin := FView.FirstPersonViewOrigin;
    FRenderView.Axis := FView.FirstPersonViewAxis;
    // field of view (an error if it is not positive, as renderView->fov_y == 0)
    LHasWeapon := WeaponViewOffsets(LOffsets);
    LFov := FView.CalcFov(True, FUsercmd.Buttons, LHasWeapon, LOffsets.ZoomFov, Game.GetTime);
    Game.CalcViewFov(LFov, FRenderView.FovX, FRenderView.FovY);
  end;
end;

function TD3Player.HasRenderViewAt(const ATime: Integer): Boolean;
begin
  Result := FHasRenderView and (FRenderViewTime = ATime);
end;

function TD3Player.IsPlayer: Boolean;
begin
  Result := True;
end;

function TD3Player.FindInventoryItem(const AName: AnsiString): Boolean;
begin
  Result := FItemNames.IndexOf(string(AName)) >= 0;
end;

procedure TD3Player.RemoveInventoryItem(const AName: AnsiString);
var
  LIndex: Integer;
begin
  LIndex := FItemNames.IndexOf(string(AName));
  if LIndex >= 0 then
    FItemNames.Delete(LIndex);
end;

function TD3Player.ItemsText: string;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := 0 to FItemNames.Count - 1 do
    Result := Result + ' ' + FItemNames[LIndex];
end;

procedure TD3Player.SpawnToPoint(const AOrigin: TIdVec3; const AAngles: TIdAngles);
begin
  // idPlayer::Init: the weapons of the inventory and the ideal one; then the end of idPlayer::Spawn
  FWeapons.InitWeapons;
  // the physics of Init and SpawnToPoint: gravity, axis, no velocity, the stamina at its maximum
  FMovement.PrepareSpawn;
  SetOrigin(AOrigin);
  // if this is the first spawn of the map, we don't have a usercmd yet, so the delta angles won't be correct. This
  // will be fixed on the first think.
  FView.Angles.ClearViewAngles;
  FView.Angles.SetDeltaViewAngles(TIdAngles.Create(0, 0, 0));
  FView.Angles.SetViewAngles(AAngles, ViewUsercmd(FUsercmd));
  FSpawnAngles := AAngles;
  FSpawnAnglesSet := False;
  FViewAxis := TIdRotationConversions.AnglesToMat(TIdAngles.Create(0, AAngles.Yaw, 0));
  // don't allow full run speed for a bit
  FMovement.FinishSpawn;
  FWeapons.ApplyWorldRules;
end;

procedure TD3Player.Teleport(const AOrigin: TIdVec3; const AAngles: TIdAngles; const ADestination: TD3Entity);
var
  LWeapon: ID3PlayerWeapon;
  LPhysics: TD3PhysicsPlayer;
  LFloor: TIdVec3;
begin
  LWeapon := FWeapons.GetWeapon;
  if Assigned(LWeapon) then
    LWeapon.LowerWeapon;
  SetOrigin(AOrigin + TIdVec3.Create(0, 0, CM_CLIP_EPSILON));
  // the floor of a game with no clip is not looked for: the player has no physics of its own there
  LPhysics := FMovement.Physics;
  if Assigned(LPhysics) and Assigned(Game) and (not Game.IsMultiplayer) and
    TD3EntityFloor.GetFloorPos(Game.GetClip, Self, LPhysics.GetGravityNormal, LPhysics.GetClipMask,
    D3_TELEPORT_FLOOR_DISTANCE, LFloor) then
    SetOrigin(LFloor);
  if Assigned(LPhysics) then
    LPhysics.SetLinearVelocity(TIdVec3.Create(0, 0, 0));
  SetViewAnglesValue(AAngles);
  if Assigned(FAnimation) then
    FAnimation.ResetLegsYaw(FView.Angles.ViewAngles.Yaw);
  UpdateModelTransform;
  FTeleportEntity := TD3EntityPtr.Make(Game, ADestination);
  // kill anything at the new position (noclip is not ported); in single player the teleport is caught: a warning
  if Assigned(LPhysics) and Assigned(Game) then
    if Game.IsMultiplayer then
      TD3KillBox.Run(Game, Self, LPhysics.GetClipMask, Assigned(ADestination))
    else
      TD3KillBox.Run(Game, Self, LPhysics.GetClipMask, True);
end;

procedure TD3Player.ExitTeleporter;
var
  LExit: TD3Entity;
  LPushVelocity: Single;
  LAxis: TIdMat3;
  LLength: Integer;
  LKiller: TD3Entity;
  LPhysics: TD3PhysicsPlayer;
begin
  // verify and setup (the developer print of a player not in a teleport is not ported)
  if not Assigned(Game) then
    Exit;
  LExit := FTeleportEntity.GetEntity(Game);
  if not Assigned(LExit) then
    Exit;
  LPushVelocity := LExit.SpawnArgs.GetFloat(SPushKey, SDefaultPush);
  // SetPrivateCameraView( NULL ): the private camera view is not ported, the player shows again
  if not FSpectating then
    Show;
  // setup origin and push according to the exit target
  LAxis := LExit.GetPhysics.GetAxis;
  SetOrigin(LExit.GetPhysics.GetOrigin + TIdVec3.Create(0, 0, CM_CLIP_EPSILON));
  SetViewAnglesValue(TIdRotationConversions.MatToAngles(LAxis));
  LPhysics := FMovement.Physics;
  if Assigned(LPhysics) then
  begin
    LPhysics.SetLinearVelocity(LAxis.Rows[0] * LPushVelocity);
    LPhysics.ClearPushedVelocity;
  end;
  UpdateModelTransform;
  StartSound(STeleportExitSound, D3_SND_CHANNEL_ANY, 0, LLength);
  if FTeleportKiller <> -1 then
  begin
    // we got killed while being teleported
    LKiller := Game.GetEntityByNumber(FTeleportKiller);
    Damage(LKiller, LKiller, TIdVec3.Create(0, 0, 0), SDamageTelefrag, 1.0, D3_INVALID_JOINT);
    FTeleportKiller := -1;
  end
  else if Assigned(LPhysics) then
    // kill anything that would have waited at teleport exit
    TD3KillBox.Run(Game, Self, LPhysics.GetClipMask, False);
  FTeleportEntity := TD3EntityPtr.Make(Game, nil);
end;

function TD3Player.IsInTeleport: Boolean;
begin
  Result := Assigned(Game) and Assigned(FTeleportEntity.GetEntity(Game));
end;

procedure TD3Player.TeleportDeath(const AKiller: Integer);
begin
  FTeleportKiller := AKiller;
end;

procedure TD3Player.SavePersistantInfo(const ADict: TIdDict);
var
  LIndex: Integer;
begin
  ADict.Clear;
  // armor (don't bother with powerups, maxhealth, maxarmor, or the clip)
  ADict.SetInt(SArmorKey, FArmor);
  FInventory.GetPersistantAmmoAndWeapons(ADict);
  // items: only the inv_name of each one is kept here
  for LIndex := 0 to FItemNames.Count - 1 do
    ADict.SetValue(AnsiString(Format(SItemKey, [LIndex])), AnsiString(FItemNames[LIndex]));
  ADict.SetInt(SItemsKey, FItemNames.Count);
  ADict.SetInt(SHealthKey, Health);
  ADict.SetInt(SCurrentWeaponKey, FWeapons.CurrentWeapon);
end;

procedure TD3Player.RestorePersistantItems;
var
  LIndex: Integer;
  LName: AnsiString;
begin
  // the items of idInventory::RestoreInventory (the keys of a previous map)
  for LIndex := 0 to SpawnArgs.GetInt(SItemsKey) - 1 do
  begin
    LName := SpawnArgs.GetString(AnsiString(Format(SItemKey, [LIndex])));
    if LName <> '' then
      GiveInventoryItem(LName);
  end;
end;

class procedure TD3Player.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.HideTip,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Player(ATarget).HideTip;
    end);
end;

procedure TD3Player.ShowTip(const ATitle, AText: AnsiString; const AAutoHide: Boolean);
begin
  if not FJournal.ShowTip(ATitle, AText) then
    Exit;
  if AAutoHide and Assigned(Game) then
    PostEventSec(Game.GetEvents.HideTip, D3_TIP_SECONDS);
end;

procedure TD3Player.HideTip;
begin
  FJournal.HideTip;
end;

procedure TD3Player.GiveInventoryItem(const AName: AnsiString);
begin
  FItemNames.Add(string(AName));
end;

function TD3Player.GiveInventoryItem(const AItemArgs: TIdDict): Boolean;
var
  LName: AnsiString;
begin
  LName := AItemArgs.GetString('inv_name');
  // FindInventoryItem never matches an item with no name
  if LName <> '' then
    GiveInventoryItem(LName);
  Result := True;
end;

function TD3Player.GiveItem(const AAttributes: TIdDict): Boolean;
var
  LKeyValue: TIdKeyValue;
  LIndex: Integer;
begin
  Result := False;
  for LIndex := 0 to AAttributes.GetNumKeyVals - 1 do
    if AAttributes.TryGetKeyVal(LIndex, LKeyValue) and Give(LKeyValue.Key, LKeyValue.Value) then
      Result := True;
end;

function TD3Player.GiveHealth(const AValue: AnsiString): Boolean;
var
  LAmount: Integer;
  LHealth: Integer;
begin
  if Health >= FMaxHealth then
    Exit(False);
  LAmount := TIdCNumbers.Atoi(AValue);
  if LAmount <> 0 then
  begin
    LHealth := Health + LAmount;
    if LHealth > FMaxHealth then
      LHealth := FMaxHealth;
    ChangeHealth(LHealth);
  end;
  Result := True;
end;

function TD3Player.GiveStamina(const AValue: AnsiString): Boolean;
begin
  // the stamina of the run (idPlayer::stamina)
  if FMovement.Speed.Stamina >= D3_MAX_STAMINA then
    Exit(False);
  FMovement.Speed.Stamina := FMovement.Speed.Stamina + TIdCNumbers.Atof(AValue);
  if FMovement.Speed.Stamina > D3_MAX_STAMINA then
    FMovement.Speed.Stamina := D3_MAX_STAMINA;
  Result := True;
end;

function TD3Player.GiveArmor(const AValue: AnsiString): Boolean;
var
  LAmount: Integer;
begin
  // can't hold any more, so leave the item
  if FArmor >= FMaxArmor then
    Exit(False);
  LAmount := TIdCNumbers.Atoi(AValue);
  if LAmount <> 0 then
  begin
    FArmor := FArmor + LAmount;
    if FArmor > FMaxArmor then
      FArmor := FMaxArmor;
  end;
  Result := True;
end;

procedure TD3Player.WarnUnknownStat(const AStatName: AnsiString);
const
  // handled elsewhere (item, icon, name) or not ported: not taken, with no warning
  SILENT_STATS: array[0..5] of AnsiString = ('item', 'icon', 'name', 'air', 'berserk', 'mega');
var
  LStat: AnsiString;
begin
  for LStat in SILENT_STATS do
    if TIdStrings.Icmp(AStatName, LStat) = 0 then
      Exit;
  if Assigned(Game) then
    Game.Warning(AnsiString(Format(SUnknownStat, [string(AStatName)])));
end;

function TD3Player.Give(const AStatName, AValue: AnsiString): Boolean;
var
  LIdealWeapon: Integer;
begin
  // AI_DEAD
  if Health <= 0 then
    Exit(False);

  if TIdStrings.Icmp(AStatName, 'health') = 0 then
    Exit(GiveHealth(AValue));
  if TIdStrings.Icmp(AStatName, 'stamina') = 0 then
    Exit(GiveStamina(AValue));
  if TIdStrings.Icmp(AStatName, 'heartRate') = 0 then
    Exit(True);
  if TIdStrings.Icmp(AStatName, 'armor') = 0 then
    Exit(GiveArmor(AValue));
  if TIdStrings.Icmpn(AStatName, 'ammo_', 5) = 0 then
    Exit(FInventory.GiveAmmo(AStatName, AValue));
  // the prefix is case sensitive here (idStr::FindText)
  if Pos(AnsiString('inclip_'), AStatName) = 1 then
  begin
    FInventory.SetClipForAmmo(Copy(AStatName, Length('inclip_') + 1, MaxInt), AValue);
    Exit(True);
  end;
  if TIdStrings.Icmp(AStatName, 'weapon') = 0 then
  begin
    // idInventory::Give with &idealWeapon: a weapon taken becomes the ideal one if ui_autoSwitch of the user info
    // is on
    if not AutoSwitch then
      Exit(FInventory.GiveWeapons(AValue));
    LIdealWeapon := FWeapons.IdealWeapon;
    Result := FInventory.GiveWeapons(AValue, LIdealWeapon);
    FWeapons.IdealWeapon := LIdealWeapon;
    Exit;
  end;

  WarnUnknownStat(AStatName);
  Result := False;
end;

end.
