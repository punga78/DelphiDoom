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
{  SavePersistantInfo, the items of RestoreInventory, the calls of the hud     }
{  (TD3PlayerHud), the powerups (GivePowerUp, ClearPowerup, UpdatePowerUps:    }
{  TD3PlayerPowerUps), Save and Restore of the parts ported.                   }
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
  System.SysUtils, System.Classes, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Vec4,
  DelphiDoom.MathCore.Float.Angles,
  DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.Inventory, DelphiDoom.D3Game.PlayerJournal, DelphiDoom.D3Game.PlayerItems,
  DelphiDoom.D3Game.EntityEvents, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.D3Game.Camera.Types,
  DelphiDoom.D3Game.PlayerWeapons,
  DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Game.PlayerView.Types, DelphiDoom.D3Game.PlayerView,
  DelphiDoom.D3Game.PlayerAnimation.Intf, DelphiDoom.D3Game.PlayerAnimation.Types, DelphiDoom.D3Game.GravityCVar.Intf,
  DelphiDoom.D3Game.StaminaCVar.Intf, DelphiDoom.D3Game.PlayerMovement, DelphiDoom.D3Game.PlayerDamage,
  DelphiDoom.D3Game.CombatModel, DelphiDoom.D3Game.PlayerHud, DelphiDoom.D3Game.PlayerHud.Types,
  DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.PlayerFocus, DelphiDoom.D3Game.PlayerInfluence,
  DelphiDoom.D3Game.PlayerPowerUps, DelphiDoom.D3Game.HudGui.Intf, DelphiDoom.D3Game.EntityGuiCommands,
  DelphiDoom.IdLib.Text.Lexer, DelphiDoom.D3Game.PlayerHealthPool, DelphiDoom.D3Game.PlayerHits,
  DelphiDoom.D3Game.PlayerPda, DelphiDoom.D3Game.LevelTriggers, DelphiDoom.D3Game.AirCVar.Intf,
  DelphiDoom.D3Game.PlayerAir, DelphiDoom.Collision.Types;

type
  /// <summary>
  ///   idPlayer, reduced to its state: it takes damage (<c>fl.takedamage</c>), can be a spectator (it then touches no
  ///   trigger), has the angles of its view and an inventory of items (copies of their keys). Its think runs the
  ///   physics and touches the triggers it is in.
  /// </summary>
  TD3Player = class(TD3Entity)
  strict private
    FSpectating: Boolean;
    FView: TD3PlayerView;
    FViewAxis: TIdMat3;
    FSpawnAngles: TIdAngles;
    FSpawnAnglesSet: Boolean;
    FItems: TD3PlayerItems;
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
    FTeleportEntity: TD3EntityPtr;
    FTeleportKiller: Integer;
    FDamage: TD3PlayerDamage;
    FDamageInflictor: TD3Entity;
    FDamageAttacker: TD3Entity;
    FCombatModel: TD3CombatModel;
    FLastSavingThrowTime: Integer;
    FStaminaCVar: ID3StaminaCVar;
    FHud: TD3PlayerHud;
    FFocus: TD3PlayerFocus;
    FButtonMask: Integer;
    FInfluence: TD3PlayerInfluence;
    FPrivateCameraView: TD3EntityPtr;
    FPowerUps: TD3PlayerPowerUps;
    FGuiCommands: TD3EntityGuiCommands;
    FHealthPool: TD3PlayerHealthPool;
    FHits: TD3PlayerHits;
    FPda: TD3PlayerPda;
    FLevelTriggers: TD3LevelTriggers;
    FAir: TD3PlayerAir;
    FOldMouseX: Integer;
    FOldMouseY: Integer;
    function PdaLinks: TD3PlayerPdaLinks;
    procedure RouteGuiMouse(const AGui: ID3HudGui);
    procedure PerformPdaImpulse;
    function HandlePdaCommand(const ACommand: string): Boolean;
    procedure UpdateFocus;
    function FocusLinks: TD3PlayerFocusLinks;
    procedure WriteFocusInventory(const AGui: ID3HudGui);
    procedure HandleFocusGuiCommands(const AEntityGui: TD3Entity; const ACommands: AnsiString);
    procedure ClearPowerup(const APowerUp: Integer);
    procedure UpdatePowerUps;
    procedure GiveInventoryPowerUp(const APowerUp, AMsec: Integer);
    function GameTime: Integer;
    procedure StartPowerUpSound(const AKey: AnsiString; const AChannel: Integer);
    function HasPrivateCameraView: Boolean;
    function IsViewFrozen: Boolean;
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
    function DamageLinks: TD3PlayerDamageLinks;
    function DamageParty(const AEntity: TD3Entity): TD3PlayerDamageParty;
    procedure SetupDamage;
    function LastDamageTime: Integer;
    procedure SpawnHud;
    procedure SpawnPda;
    procedure AddInventoryEmailsToPda;
    function HudStats: TD3HudPlayerStats;
    function HudWeapon: TD3HudWeaponInfo;
    function HudSlots: TD3HudWeaponSlots;
    procedure UpdateHudLocation;
    procedure AmmoPickup(const AStatName, AValue: AnsiString);
    procedure EventLevelTrigger;
    function IsInVacuum: Boolean;
    procedure UpdateAir;
  protected
    /// <summary>
    ///   idPlayer::GetPhysicsToVisualTransform: the model looks where the player looks (viewAxis, offsetModel)
    /// </summary>
    function GetPhysicsToVisualTransform(out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean; override;
  public
    /// <summary>
    ///   A player with an empty inventory; the limits are read at the spawn. <c>AGravity</c>, <c>AStamina</c> and
    ///   <c>AAir</c> are g_gravity, pm_stamina and pm_air (nil: 1066, 24 and 1800).
    /// </summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller = nil;
      const AGravity: ID3GravityCVar = nil; const AStamina: ID3StaminaCVar = nil; const AAir: ID3AirCVar = nil);
    destructor Destroy; override;
    /// <summary>
    ///   idPlayer::Spawn (reduced): the player takes damage and thinks every frame; its <c>health</c> is 100 if the
    ///   key is missing
    /// </summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>
    ///   idPlayer::Save (the parts ported): the flags and the limits, the usercmds, the angles of the spawn and the
    ///   view axis, the items, the teleport, then the inventory, the journal, the view, the movement with
    ///   idPhysics_Player, the weapons and the damage. The view of the last frame (renderView), the combat model and
    ///   the attacker of a damage under way are not written: the next think makes them again.
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>
    ///   The restore of <c>SaveClass</c> into the player spawned again on the map populated again (idPlayer::Restore
    ///   reads into a player made by the restore)
    /// </summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   idPlayer::Think (reduced): the physics, then <c>TouchTriggers</c> for a player that is alive and is not a
    ///   spectator
    /// </summary>
    procedure Think; override;
    /// <summary>
    ///   idPlayer::Damage (TD3PlayerDamage): the skill, the armor, the knockback, the kick of the view, the dynamic
    ///   protection, the pain or the death; nothing in a cinematic. Before the spawn, the damage of idEntity.
    /// </summary>
    procedure Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3; const ADamageDefName: AnsiString;
      const AScale: Single; const ALocation: Integer); override;
    /// <summary>
    ///   idPlayer::CalcDamagePoints( inflictor, attacker, damageDef, 1.0f, INVALID_JOINT ) of the saving throw of
    ///   idAI::AttackMelee: the health and the armor the damage would take; the attacker is told
    ///   (<c>DamageFeedback</c>) as in the original. Before the spawn, the <c>damage</c> of the def and no armor.
    /// </summary>
    procedure CalcDamagePoints(const AInflictor, AAttacker: TD3Entity; const ADamageDef: TIdDict; out AHealth,
      AArmor: Integer);
    /// <summary>idPlayer::lastSavingThrowTime: the time of the last "free miss" of a melee (0 at the spawn)</summary>
    property LastSavingThrowTime: Integer read FLastSavingThrowTime write FLastSavingThrowTime;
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
    /// <summary>idPlayer is an idActor</summary>
    function IsActor: Boolean; override;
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
    procedure Teleport(const AOrigin: TIdVec3; const AAngles: TIdAngles; const ADestination: TD3Entity); override;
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
    ///   the next map gives back at the spawn (armor, ammo, the <c>inv_</c> keys of the items, <c>weapon_bits</c>,
    ///   health, <c>current_weapon</c>), the PDAs, videos, emails, the state of the PDA and the level triggers
    /// </summary>
    procedure SavePersistantInfo(const ADict: TIdDict);
    /// <summary>An item with only that <c>inv_name</c> in the inventory (the tests and the parity harness)</summary>
    procedure GiveInventoryItem(const AName: AnsiString); overload;
    /// <summary>
    ///   idPlayer::GiveInventoryItem: a copy of the item with all its keys at the end of the inventory (an item can
    ///   be there twice), then its pickup on the hud
    /// </summary>
    function GiveInventoryItem(const AItemArgs: TIdDict): Boolean; overload;
    /// <summary>
    ///   idPlayer::GiveItem( idItem ): gives each attribute of an item (its <c>inv_</c> keys without the prefix).
    ///   True if at least one was taken.
    /// </summary>
    function GiveItem(const AAttributes: TIdDict): Boolean; overload;
    /// <summary>
    ///   idPlayer::GiveItem( idItem ) with the spawn args of the item (may be nil): the hud updates its weapons for
    ///   an item with an <c>inv_weapon</c> key and shows the <c>inv_name</c> and <c>inv_icon</c> of the item when the
    ///   attributes taken queued no pickup name
    /// </summary>
    function GiveItem(const AAttributes, AItemArgs: TIdDict): Boolean; overload;
    /// <summary>
    ///   idPlayer::Give with idInventory::Give: <c>health</c>, <c>stamina</c>, <c>heartRate</c> (accepted, no state)
    ///   and <c>armor</c>; the <c>ammo_</c>, <c>inclip_</c> and <c>weapon</c> stats go to the inventory, <c>berserk</c>
    ///   and <c>mega</c> are powerups for that many seconds; <c>air</c> is a percentage of pm_air. A dead player takes
    ///   nothing; an unknown stat warns.
    /// </summary>
    function Give(const AStatName, AValue: AnsiString): Boolean;
    /// <summary>
    ///   idPlayer::GivePowerUp: the powerup for <c>AMsec</c> ms (0: the <c>time</c> of its def) in the inventory, but
    ///   the megahealth; berserk makes the fists the ideal weapon, adrenaline fills the stamina, the megahealth sets
    ///   the health to <c>inv_health</c> of <c>powerup_megahealth</c>; their sounds start, <c>itemPickup</c> on the
    ///   hud. The skins (berserk, invisibility) are not ported. False with a warning out of range
    /// </summary>
    function GivePowerUp(const APowerUp, AMsec: Integer): Boolean;
    /// <summary>idPlayer::PowerUpActive</summary>
    function PowerUpActive(const APowerUp: Integer): Boolean;
    /// <summary>idPlayer::GiveHealthPool: health given over time (a kill of the soul cube)</summary>
    procedure GiveHealthPool(const AAmount: Single);
    /// <summary>idPlayer::SetSoulCubeProjectile: the soul cube in the air, nil when it came back</summary>
    procedure SetSoulCubeProjectile(const AProjectile: TD3Entity);
    /// <summary>
    ///   idPlayer::AddAIKill: a player with the soul cube gets a soul (<c>ammo_souls</c>) up to the maximum; when it is
    ///   full the hud says <c>soulCubeReady</c> and <c>snd_soulcube_ready</c> starts
    /// </summary>
    procedure AddAIKill;
    /// <summary>
    ///   idPlayer::DamageFeedback: the damage the player does is multiplied by <c>PowerUpModifier( BERSERK )</c>, which
    ///   is the SPEED type (1.7 with the berserk, as the original) and truncated; a damage on an actor that is not the
    ///   player is a hit (<c>SetLastHitTime</c>)
    /// </summary>
    procedure DamageFeedback(const AVictim, AInflictor: TD3Entity; var ADamage: Integer); override;
    /// <summary>idPlayer::AddProjectileHits</summary>
    procedure AddProjectileHits(const ACount: Integer); override;
    /// <summary>idPlayer::SetLastHitTime</summary>
    procedure SetLastHitTime(const ATime: Integer); override;
    /// <summary>idPlayer::PowerUpModifier (TD3PlayerPowerUps.Modifier)</summary>
    function PowerUpModifier(const AType: Integer): Single; override;
    /// <summary>The hits of the projectiles (lastHitTime, lastHitToggle, numProjectileHits)</summary>
    property Hits: TD3PlayerHits read FHits;
    /// <summary>The health pool (healthPool, nextHealthPulse)</summary>
    property HealthPool: TD3PlayerHealthPool read FHealthPool;
    /// <summary>The powerups of the inventory</summary>
    property PowerUps: TD3PlayerPowerUps read FPowerUps;
    /// <summary>The spectator flag: a spectator touches no trigger</summary>
    property Spectating: Boolean read FSpectating write FSpectating;
    /// <summary>The angles of the view; writing them is idPlayer::SetViewAngles (the deltas follow the usercmd)</summary>
    property ViewAngles: TIdAngles read GetViewAngles write SetViewAnglesValue;
    /// <summary>viewAxis of idActor: the yaw of the view only (the model faces it)</summary>
    property ViewAxis: TIdMat3 read FViewAxis;
    /// <summary>The first person view: angles, bob, kicks, eye, field of view, view weapon</summary>
    property View: TD3PlayerView read FView;
    /// <summary>The ammo and the weapons</summary>
    property Inventory: TD3Inventory read FInventory;
    /// <summary>
    ///   idPlayer::RemoveWeapon: the weapon that the key of the player with that name gives (<c>def_weapon1</c>) goes
    ///   with its ammo; nothing for an empty key name
    /// </summary>
    procedure RemoveWeapon(const AKey: AnsiString);
    /// <summary>inventory.levelTriggers: what the spawn of the player in another map activates</summary>
    property LevelTriggers: TD3LevelTriggers read FLevelTriggers;
    /// <summary>
    ///   idPlayer::Collide: what the body runs into is touched by the player (a spectator gives it the signal only)
    /// </summary>
    function Collide(const ACollision: TCollisionTrace; const AVelocity: TIdVec3): Boolean; override;
    /// <summary>The air left and whether the player is in the vacuum</summary>
    property Air: TD3PlayerAir read FAir;
    /// <summary>The tips, PDAs, emails, videos and objectives</summary>
    property Journal: TD3PlayerJournal read FJournal;
    /// <summary>The PDA and the objective system (objectiveSystem)</summary>
    property Pda: TD3PlayerPda read FPda;
    /// <summary>
    ///   idPlayer::GivePDA: the clearance of the item (none without one), the PDA (<c>personal</c> with no name) and
    ///   its videos; after the first 10 frames the pickup on the hud and, for the first PDA, the PDA opens with
    ///   showPDATip
    /// </summary>
    procedure GivePda(const APdaName: AnsiString; const AItemArgs: TIdDict);
    /// <summary>idPlayer::GiveSecurity: the clearance of the PDA and its pickup on the hud</summary>
    procedure GiveSecurity(const ASecurity: AnsiString);
    /// <summary>idPlayer::HandleESC without the cinematic: an open PDA closes and the escape is taken</summary>
    function HandlePdaEscape: Boolean;
    /// <summary>idPlayer::ShowTip: nothing while a tip is up; with <c>AAutoHide</c> it goes away after 5 seconds</summary>
    procedure ShowTip(const ATitle, AText: AnsiString; const AAutoHide: Boolean);
    /// <summary>idPlayer::HideTip</summary>
    procedure HideTip;
    /// <summary>idPlayer::GiveObjective: the objective in the journal, newObjective on the hud</summary>
    procedure GiveObjective(const ATitle, AText, AScreenshot: AnsiString);
    /// <summary>idPlayer::CompleteObjective: the objective leaves the journal, newObjectiveComplete on the hud</summary>
    procedure CompleteObjective(const ATitle: AnsiString);
    /// <summary>idPlayer::HideObjective</summary>
    procedure HideObjective;
    /// <summary>
    ///   idPlayer::GiveVideo: the video in the journal, videoPickup on the hud with the pickup of the item (may be
    ///   nil); nothing for an empty name
    /// </summary>
    procedure GiveVideo(const AVideoName: AnsiString; const AItemArgs: TIdDict);
    /// <summary>idPlayer::GiveEmail: the email in the journal, emailPickup on the hud; nothing without a name</summary>
    procedure GiveEmail(const AEmailName: AnsiString);
    /// <summary>
    ///   idGameLocal::Draw of the player: idPlayerView::SingleView and idPlayer::DrawHUD (the hud of the view; there
    ///   is no scene; nothing without a hud), the BFG vision on the screen of the game (ID3ViewScreenSource; not for a
    ///   spectator), then idPlayerView::ScreenFade (also without a hud)
    /// </summary>
    procedure DrawHud;
    /// <summary>playerView.Fade( color, time ): a fade of the view, at gameLocal.realClientTime (the time)</summary>
    procedure FadeView(const AColor: TIdVec4; const ATime: Integer);
    /// <summary>playerView.Flash( color, time ): a flash of the view (always white, as the original)</summary>
    procedure FlashView(const AColor: TIdVec4; const ATime: Integer);
    /// <summary>The hud of the local player; nil without one (a game with no guis, another player)</summary>
    property Hud: TD3PlayerHud read FHud;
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
    /// <summary>The damage, the death and the respawn of the player (nil before the spawn)</summary>
    property DamageRules: TD3PlayerDamage read FDamage;
    /// <summary>
    ///   combatModel of the idActor part: the triangles of the presented body model, made at the first request in a game
    ///   with a clip (nil without); owned, freed with the player
    /// </summary>
    function CombatModel: TD3CombatModel;
    /// <summary>The character the player looks at and talks to, or the gui it looks at and clicks on (UpdateFocus)</summary>
    property Focus: TD3PlayerFocus read FFocus;
    /// <summary>
    ///   idPlayer::ActiveGui: the objective system while it is open, else focusUI; nil when the player looks at no
    ///   gui
    /// </summary>
    function ActiveGui: ID3HudGui;
    /// <summary>
    ///   The click of idPlayer::Weapon_GUI (the weapons call it when the attack button changes while a gui is active):
    ///   the first button of the mouse, down or up, to the active gui, whose commands are handled with the entity of
    ///   the gui, or with the player when it has none
    /// </summary>
    procedure ClickActiveGui(const ADown: Boolean);
    /// <summary>
    ///   idPlayer::HandleSingleGuiCommand: <c>addhealth</c> (a dose of 10 of the <c>gui_parm1</c> of the entity of the
    ///   gui, up to 100 health) and <c>ready</c> (the impulse of the multiplayer: nothing); the commands of the PDA:
    ///   <c>updatepda</c>, <c>updatepda2</c>, <c>stoppdavideo</c>, <c>playpdaaudio</c>, <c>stoppdaaudio</c> taken,
    ///   <c>close</c> (closes the open PDA) and <c>playpdavideo</c> (the wave of the video) put back as in the
    ///   original, like any other token. A <c>;</c> is read and not handled
    /// </summary>
    function HandleSingleGuiCommand(const AEntityGui: TD3Entity; const ALexer: TIdLexer): Boolean; override;
    /// <summary>buttonMask: the buttons held that do nothing until they are released</summary>
    property ButtonMask: Integer read FButtonMask;
    /// <summary>
    ///   idPlayer::SetInfluenceLevel: an influence that starts removes every projectile and lowers the weapon
    ///   (EnterCinematic); one that ends stops the player and raises the weapon again
    /// </summary>
    procedure SetInfluenceLevel(const ALevel: Integer);
    /// <summary>
    ///   idPlayer::SetInfluenceView: the material and the skin of the view (empty: none), the entity whose distance
    ///   matters within the radius (above 0)
    /// </summary>
    procedure SetInfluenceView(const AMaterial, ASkin: AnsiString; const ARadius: Single; const AEntity: TD3Entity);
    /// <summary>idPlayer::SetInfluenceFov: the field of view of the influence (0: the one of the player)</summary>
    procedure SetInfluenceFov(const AFov: Single);
    /// <summary>idPlayer::GetInfluenceLevel (D3_INFLUENCE_*)</summary>
    function GetInfluenceLevel: Integer;
    /// <summary>The influences on the player (level, view, entity, radius, field of view)</summary>
    property Influence: TD3PlayerInfluence read FInfluence;
    /// <summary>
    ///   idPlayer::SetPrivateCameraView: the view of the player is the camera (nil: its own again); with a camera the
    ///   player stops firing and hides, without one it shows (not as a spectator)
    /// </summary>
    procedure SetPrivateCameraView(const ACamera: TD3Entity);
    /// <summary>privateCameraView; nil if there is none or it is gone</summary>
    function PrivateCameraView: TD3Entity;
  end;

implementation

uses
  DelphiDoom.IdLib.Text.Strings, DelphiDoom.Scanner.IdCNumbers, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Camera, DelphiDoom.D3Game.PlayerGame.Intf,
  DelphiDoom.D3Game.PlayerWeapon.Intf, DelphiDoom.D3Game.WeaponView.Intf, DelphiDoom.D3Game.PlayerAnimations.Intf,
  DelphiDoom.D3Game.Physics.Intf, DelphiDoom.D3Game.PlayerMoveRules, DelphiDoom.D3Game.PlayerLanding,
  DelphiDoom.D3Game.Physics.Player, DelphiDoom.D3Game.EntityFloor,
  DelphiDoom.D3Game.KillBox, DelphiDoom.D3Game.PlayerDamageCVars.Intf, DelphiDoom.D3Game.PlayerAnimationStates.Intf,
  DelphiDoom.D3Game.PlayerPhysics.Types, DelphiDoom.D3Game.HudGuis.Intf, DelphiDoom.IdLib.Math.Math,
  DelphiDoom.IdLib.Text.Token, System.StrUtils, DelphiDoom.D3Game.ViewScreenSource.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Decl.Pda, DelphiDoom.D3Game.PlayerPda.Intf, DelphiDoom.D3Game.Portals.Intf, DelphiDoom.D3Render.Types;

const
  SProjectileClass: AnsiString = 'idProjectile';
  D3_MAX_STAMINA = 100;
  // the distance of the floor below the destination of idPlayer::Teleport
  D3_TELEPORT_FLOOR_DISTANCE: Single = 16.0;
  // playerView.Flash( colorWhite, 120 ) of Event_ExitTeleporter
  D3_TELEPORT_FLASH_TIME = 120;
  // INVALID_JOINT of Model.h
  D3_INVALID_JOINT = -1;
  SDamageTelefrag: AnsiString = 'damage_telefrag';
  STeleportExitSound: AnsiString = 'snd_teleport_exit';
  SPushKey: AnsiString = 'push';
  SDefaultPush: AnsiString = '300';
  // the keys of the persistent info (idPlayer::SavePersistantInfo, idInventory::GetPersistantData)
  SArmorKey: AnsiString = 'armor';
  SHealthKey: AnsiString = 'health';
  SCurrentWeaponKey: AnsiString = 'current_weapon';
  // idLocationEntity::GetLocation
  SLocationKey: AnsiString = 'location';
  // BASE_HEARTRATE of Player.h
  D3_BASE_HEARTRATE = 70;
  // the default of pm_stamina (SysCvar.cpp)
  D3_DEFAULT_STAMINA = 24;
  D3_TIP_SECONDS = 5.0;
  // idRandom::MAX_RAND + 1: RandomInt( max ) is RandomInt() % max, so this is RandomInt()
  D3_RANDOM_RANGE = 32768;

  SUnknownStat = 'Unknown stat ''%s'' added to player''s inventory' + #10;
  SSaveDamage: AnsiString = 'idPlayer::Restore: the damage of the player is not the one of the save';
  SSaveHud: AnsiString = 'idPlayer::Restore: the hud of the player is not the one of the save';
  SSaveAnimation: AnsiString = 'idPlayer::Restore: the animations of the player (g_playerScript) are not the ones of ' +
    'the save';
  SAutoSwitch = 'ui_autoSwitch';
  SDied = 'died';
  // SEC2MS
  MILLISECONDS_PER_SECOND = 1000;
  SPowerUpOutOfRange = 'Player given power up %d'#10' which is out of range';
  // the defs of idInventory::GivePowerUp, by powerup
  SPowerUpDefs: array[0..D3_MAX_POWERUPS - 1] of AnsiString = ('powerup_berserk', 'powerup_invisibility',
    'powerup_megahealth', 'powerup_adrenaline');
  SHealthPulseSound: AnsiString = 'snd_healthpulse';
  SSoulCubeReadySound: AnsiString = 'snd_soulcube_ready';
  SSoulsAmmo: AnsiString = 'ammo_souls';
  SHitTimeEvent: AnsiString = 'hitTime';
  // the PDA: IMPULSE_19, the name of a PDA with no name, the clearance of the personal PDA, the frames of a map load
  // (GivePDA shows no pickup during them), SND_CHANNEL_PDA
  D3_IMPULSE_19 = 19;
  SPersonalPdaName: AnsiString = 'personal';
  SDefaultClearanceId: AnsiString = '#str_00066';
  D3_PDA_LOAD_FRAMES = 10;
  D3_SND_CHANNEL_PDA = 9;
  // idPlayer::UpdateAir; SSF_GLOBAL of sound.h
  D3_SSF_GLOBAL = 1 shl 3;
  SDecompressSound: AnsiString = 'snd_decompress';
  SRecompressSound: AnsiString = 'snd_recompress';
  SNoAirSound: AnsiString = 'snd_noAir';
  SNoAirDamage: AnsiString = 'damage_noair';
  SNoAirDelayKey: AnsiString = 'delay';
  SNoAirDelay: AnsiString = '3.0';
  // the seconds between two damages of the air, with no damage_noair
  D3_NO_AIR_DELAY = 3.0;

constructor TD3Player.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller;
  const AGravity: ID3GravityCVar; const AStamina: ID3StaminaCVar; const AAir: ID3AirCVar);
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
  FStaminaCVar := AStamina;
  // the original sets the spawn angles at the first think after idPlayer::SpawnToPoint; a player that was not placed
  // keeps its angles
  FSpawnAnglesSet := True;
  FTeleportKiller := -1;
  FItems := TD3PlayerItems.Create;
  FInventory := TD3Inventory.Create(AWorld, SpawnArgs);
  FPowerUps := TD3PlayerPowerUps.Create;
  FJournal := TD3PlayerJournal.Create;
  FWeapons := TD3PlayerWeapons.Create(Self, AWorld, FInventory, WeaponLinks);
  FFocus := TD3PlayerFocus.Create(Game, FocusLinks);
  FInfluence := TD3PlayerInfluence.Create(Game);
  FHealthPool := TD3PlayerHealthPool.Create;
  // cursor->HandleNamedEvent( "hitTime" ) of SetLastHitTime
  FHits := TD3PlayerHits.Create(
    procedure
    begin
      if Assigned(LSelf.FHud) and Assigned(LSelf.FHud.Cursor) then
        LSelf.FHud.Cursor.HandleNamedEvent(SHitTimeEvent);
    end);
  FPda := TD3PlayerPda.Create(FJournal, FItems, PdaLinks);
  FLevelTriggers := TD3LevelTriggers.Create;
  FAir := TD3PlayerAir.Create(AAir);
end;

destructor TD3Player.Destroy;
begin
  // ~idPlayer deletes the weapon before the members go
  FWeapons.Free;
  FDamage.Free;
  // the combat model leaves the sectors of the clip before the entity goes
  FreeAndNil(FCombatModel);
  // ~idActor: the threads of the animation states and of the script
  FAnimation := nil;
  FreeAndNil(FHud);
  FHits.Free;
  FAir.Free;
  FLevelTriggers.Free;
  FPda.Free;
  FHealthPool.Free;
  FInfluence.Free;
  FFocus.Free;
  FGuiCommands.Free;
  FJournal.Free;
  FPowerUps.Free;
  FInventory.Free;
  FItems.Free;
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
  // the hud and the cursor of the local player, before the weapon (idPlayer::Spawn)
  LPlayer.SpawnHud;
  LPlayer.FHits.SetLastHitTime(0);
  LPlayer.FAir.Reset;
  LPlayer.SpawnPda;
  if (LPlayer.FLevelTriggers.Count > 0) and Assigned(LPlayer.Game) then
    LPlayer.PostEventMS(LPlayer.Game.GetEvents.LevelTrigger, 0);
  // the weapon entity (none if the game has no class idWeapon)
  LPlayer.FWeapons.SetupWeaponEntity;
  // the idActor part of idPlayer: the animator, the anim states and the script object
  LPlayer.SpawnAnimation;
  // the damage, with the skill block at the end of idPlayer::Spawn
  LPlayer.SetupDamage;
end;

class procedure TD3Player.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LPlayer: TD3Player;
begin
  LPlayer := TD3Player(AInstance);
  ASave.WriteBool(LPlayer.FSpectating);
  ASave.WriteInt(LPlayer.FMaxHealth);
  ASave.WriteInt(LPlayer.FArmor);
  ASave.WriteInt(LPlayer.FMaxArmor);
  ASave.WriteUsercmd(LPlayer.FUsercmd);
  ASave.WriteUsercmd(LPlayer.FNextUsercmd);
  ASave.WriteInt(LPlayer.FOldButtons);
  ASave.WriteInt(LPlayer.FOldFlags);
  ASave.WriteBool(LPlayer.FUsercmdFlagsSet);
  ASave.WriteAngles(LPlayer.FSpawnAngles);
  ASave.WriteBool(LPlayer.FSpawnAnglesSet);
  ASave.WriteMat3(LPlayer.FViewAxis);
  LPlayer.FItems.SaveTo(ASave);
  ASave.WriteInt(LPlayer.FTeleportEntity.Value);
  ASave.WriteInt(LPlayer.FTeleportKiller);
  ASave.WriteInt(LPlayer.FLastSavingThrowTime);
  LPlayer.FInventory.SaveTo(ASave);
  // powerups and powerupEndTime of idInventory::Save
  LPlayer.FPowerUps.SaveTo(ASave);
  LPlayer.FJournal.SaveTo(ASave);
  // the objective system, its state of the inventory, oldMouseX and oldMouseY
  LPlayer.FPda.SaveTo(ASave);
  ASave.WriteInt(LPlayer.FOldMouseX);
  ASave.WriteInt(LPlayer.FOldMouseY);
  LPlayer.FView.SaveTo(ASave);
  LPlayer.FMovement.SaveTo(ASave);
  LPlayer.FWeapons.SaveTo(ASave);
  // healthPool, nextHealthPulse, healthPulse
  LPlayer.FHealthPool.SaveTo(ASave);
  // lastHitTime, lastHitToggle, numProjectileHits
  LPlayer.FHits.SaveTo(ASave);
  ASave.WriteBool(Assigned(LPlayer.FDamage));
  if Assigned(LPlayer.FDamage) then
    LPlayer.FDamage.SaveTo(ASave);
  // the pickups and the pulses of idInventory::Save (Player.cpp), kept by the hud here
  ASave.WriteBool(Assigned(LPlayer.FHud));
  if Assigned(LPlayer.FHud) then
    LPlayer.FHud.SaveTo(ASave);
  // buttonMask, focusCharacter, talkCursor, focusTime, the influences, privateCameraView
  ASave.WriteInt(LPlayer.FButtonMask);
  LPlayer.FFocus.SaveTo(ASave);
  LPlayer.FInfluence.SaveTo(ASave);
  ASave.WriteInt(LPlayer.FPrivateCameraView.Value);
  // the idActor part of idPlayer::Save: only with g_playerScript 1 the player has an animator and a script
  ASave.WriteBool(Assigned(LPlayer.FAnimation));
  if Assigned(LPlayer.FAnimation) then
    LPlayer.FAnimation.SaveTo(ASave);
  // the level triggers of idInventory::Save
  LPlayer.FLevelTriggers.SaveTo(ASave);
  // airless, airTics, lastAirDamage
  LPlayer.FAir.SaveTo(ASave);
end;

class procedure TD3Player.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LPlayer: TD3Player;
  LValue: Integer;
  LNumber: Integer;
  LTarget: TD3Entity;
  LHudTime: Integer;
begin
  LPlayer := TD3Player(AInstance);
  LPlayer.FSpectating := ARestore.ReadBool;
  LPlayer.FMaxHealth := ARestore.ReadInt;
  LPlayer.FArmor := ARestore.ReadInt;
  LPlayer.FMaxArmor := ARestore.ReadInt;
  LPlayer.FUsercmd := ARestore.ReadUsercmd;
  LPlayer.FNextUsercmd := ARestore.ReadUsercmd;
  LPlayer.FOldButtons := ARestore.ReadInt;
  LPlayer.FOldFlags := ARestore.ReadInt;
  LPlayer.FUsercmdFlagsSet := ARestore.ReadBool;
  // idPlayer::Restore: usercmd.flags = 0, oldFlags = 0. The usercmds of the new session start with no sequence bit,
  // and the old one would perform the last impulse again (the next usercmd too: nobody may give another before the
  // first think)
  LPlayer.FUsercmd.Flags := 0;
  LPlayer.FNextUsercmd.Flags := 0;
  LPlayer.FOldFlags := 0;
  LPlayer.FSpawnAngles := ARestore.ReadAngles;
  LPlayer.FSpawnAnglesSet := ARestore.ReadBool;
  LPlayer.FViewAxis := ARestore.ReadMat3;
  LPlayer.FItems.RestoreFrom(ARestore);
  // spawnId shl GENTITYNUM_BITS or number: an entity that is gone (another spawn id) is no entity
  LValue := ARestore.ReadInt;
  LNumber := LValue and (D3_MAX_GENTITIES - 1);
  LTarget := nil;
  if (LValue <> 0) and Assigned(LPlayer.Game) and
    (LPlayer.Game.GetSpawnId(LNumber) = (LValue shr D3_GENTITYNUM_BITS)) then
    LTarget := LPlayer.Game.GetEntityByNumber(LNumber);
  LPlayer.FTeleportEntity := TD3EntityPtr.Make(LPlayer.Game, LTarget);
  LPlayer.FTeleportKiller := ARestore.ReadInt;
  LPlayer.FLastSavingThrowTime := ARestore.ReadInt;
  LPlayer.FInventory.RestoreFrom(ARestore);
  LPlayer.FPowerUps.RestoreFrom(ARestore);
  LPlayer.FJournal.RestoreFrom(ARestore);
  // the emails of the inventory go back to the PDA (its declaration is not in the save)
  LPlayer.AddInventoryEmailsToPda;
  LPlayer.FPda.RestoreFrom(ARestore);
  LPlayer.FOldMouseX := ARestore.ReadInt;
  LPlayer.FOldMouseY := ARestore.ReadInt;
  LPlayer.FView.RestoreFrom(ARestore);
  LPlayer.FMovement.RestoreFrom(ARestore);
  LPlayer.FWeapons.RestoreFrom(ARestore);
  LPlayer.FHealthPool.RestoreFrom(ARestore);
  LPlayer.FHits.RestoreFrom(ARestore);
  if ARestore.ReadBool <> Assigned(LPlayer.FDamage) then
    ARestore.Error(SSaveDamage);
  if Assigned(LPlayer.FDamage) then
    LPlayer.FDamage.RestoreFrom(ARestore);
  if ARestore.ReadBool <> Assigned(LPlayer.FHud) then
    ARestore.Error(SSaveHud);
  if Assigned(LPlayer.FHud) then
  begin
    LHudTime := 0;
    if Assigned(LPlayer.Game) then
      LHudTime := LPlayer.Game.GetTime;
    LPlayer.FHud.RestoreFrom(ARestore, LHudTime);
  end;
  LPlayer.FButtonMask := ARestore.ReadInt;
  LPlayer.FFocus.RestoreFrom(ARestore);
  LPlayer.FInfluence.RestoreFrom(ARestore);
  // the hidden state of the entity is restored with it: only the reference comes back
  LPlayer.FPrivateCameraView := TD3EntityPtr.FromValue(ARestore.ReadInt);
  if ARestore.ReadBool <> Assigned(LPlayer.FAnimation) then
    ARestore.Error(SSaveAnimation);
  if Assigned(LPlayer.FAnimation) then
    LPlayer.FAnimation.RestoreFrom(ARestore);
  LPlayer.FLevelTriggers.RestoreFrom(ARestore);
  LPlayer.FAir.RestoreFrom(ARestore);
  // the model looks where the player looks
  LPlayer.UpdateModelTransform;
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
  LInput.LastDamageTime := LastDamageTime;
  // idPlayer::stamina, drained by AdjustSpeed
  LInput.Stamina := GetStamina;
  LInput.InfluenceActive := FInfluence.Level <> D3_INFLUENCE_NONE;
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
  Result.HasLivingFocusCharacter :=
    function: Boolean
    var
      LCharacter: TD3Entity;
    begin
      Result := False;
      if not Assigned(LSelf.FFocus) then
        Exit;
      LCharacter := LSelf.FFocus.Character;
      Result := Assigned(LCharacter) and (LCharacter.Health > 0);
    end;
  Result.TalkToFocusCharacter :=
    procedure
    begin
      LSelf.FButtonMask := LSelf.FButtonMask or BUTTON_ATTACK;
      LSelf.FFocus.Character.TalkTo(LSelf);
    end;
  Result.HasActiveGui :=
    function: Boolean
    var
      LGui: ID3HudGui;
    begin
      LGui := LSelf.ActiveGui;
      Result := Assigned(LGui);
    end;
  Result.ClickActiveGui :=
    procedure(ADown: Boolean)
    begin
      LSelf.ClickActiveGui(ADown);
    end;
  Result.IsObjectiveSystemOpen :=
    function: Boolean
    begin
      Result := Assigned(LSelf.FPda) and LSelf.FPda.IsOpen;
    end;
  Result.IsWeaponBlocked :=
    function: Boolean
    begin
      Result := (LSelf.FInfluence.Level <> D3_INFLUENCE_NONE) or LSelf.HasPrivateCameraView;
    end;
  Result.IsInfluenced :=
    function: Boolean
    begin
      Result := LSelf.FInfluence.Level <> D3_INFLUENCE_NONE;
    end;
  Result.UpdateHudWeapon :=
    procedure
    begin
      // the hud is made after the weapons (SpawnHud): read when the weapon changes, not now
      if Assigned(LSelf.FHud) then
        LSelf.FHud.UpdateHudWeapon(LSelf.HudSlots);
    end;
  Result.SoulCubeNotReady :=
    procedure
    begin
      if Assigned(LSelf.FHud) then
        LSelf.FHud.SoulCubeNotReady;
    end;
end;

procedure TD3Player.UpdateFocus;
var
  LOldCharacter: TD3Entity;
  LOldTalkCursor: Integer;
  LCharacter: TD3Entity;
begin
  if not Assigned(FFocus) or not Assigned(Game) then
    Exit;
  LOldCharacter := FFocus.Character;
  LOldTalkCursor := FFocus.TalkCursor;
  if not FFocus.Update(Self, FView.Bob.EyePosition(Motion), FView.Angles.ViewAngles.ToForward,
    (FUsercmd.Buttons and BUTTON_ATTACK) <> 0, FSpectating) then
    Exit;
  if not Assigned(FHud) then
    Exit;
  if LOldTalkCursor <> FFocus.TalkCursor then
    FHud.SetTalkCursor(FFocus.TalkCursor);
  LCharacter := FFocus.Character;
  if LOldCharacter <> LCharacter then
  begin
    if Assigned(LCharacter) then
      FHud.ShowCharacter(True, LCharacter.SpawnArgs.GetString('npc_name', 'Joe'))
    else
      FHud.ShowCharacter(False, '');
  end;
end;

function TD3Player.FocusLinks: TD3PlayerFocusLinks;
var
  LSelf: TD3Player;
begin
  // a local: a closure that captures the implicit Self is fragile at 64 bit
  LSelf := Self;
  Result.WriteInventory :=
    procedure(AGui: ID3HudGui)
    begin
      LSelf.WriteFocusInventory(AGui);
    end;
  Result.HandleGuiCommands :=
    procedure(AEntityGui: TD3Entity; ACommands: AnsiString)
    begin
      LSelf.HandleFocusGuiCommands(AEntityGui, ACommands);
    end;
  Result.StartSound :=
    procedure(AName: AnsiString)
    var
      LLength: Integer;
    begin
      LSelf.StartSound(AName, D3_SND_CHANNEL_ANY, 0, LLength);
    end;
end;

procedure TD3Player.WriteFocusInventory(const AGui: ID3HudGui);
var
  LMaxStamina: Single;
begin
  // going to see if we have anything in inventory a gui might be interested in
  FItems.WriteToGui(AGui, FJournal.PdaSecurity);
  if Assigned(FStaminaCVar) then
    LMaxStamina := FStaminaCVar.GetStamina
  else
    LMaxStamina := D3_DEFAULT_STAMINA;
  AGui.SetStateString('player_health', AnsiString(IntToStr(Health)));
  AGui.SetStateString('player_stamina', AnsiString(Format('%d%%', [Trunc(100.0 * GetStamina / LMaxStamina)])));
  AGui.SetStateString('player_armor', AnsiString(Format('%d%%', [FArmor])));
end;

procedure TD3Player.HandleFocusGuiCommands(const AEntityGui: TD3Entity; const ACommands: AnsiString);
begin
  if (ACommands = '') or not Assigned(Game) then
    Exit;
  // idEntity::HandleGuiCommands of the player
  if not Assigned(FGuiCommands) then
    FGuiCommands := TD3EntityGuiCommands.Create(Game, World);
  FGuiCommands.Handle(Self, AEntityGui, ACommands);
end;

function TD3Player.ActiveGui: ID3HudGui;
begin
  if Assigned(FPda) and FPda.IsOpen then
    Exit(FPda.Gui);
  Result := nil;
  if Assigned(FFocus) then
    Result := FFocus.Gui;
end;

procedure TD3Player.ClickActiveGui(const ADown: Boolean);
const
  // sys->GenerateMouseButtonEvent( 1, down ): SE_KEY with K_MOUSE1
  KEY_EVENT = 1;
var
  LGui: ID3HudGui;
  LCommands: AnsiString;
  LUpdateVisuals: Boolean;
  LEntityGui: TD3Entity;
begin
  LCommands := '';
  LGui := ActiveGui;
  if Assigned(LGui) then
    // updateVisuals: UpdateVisuals of the original is the comparison of the presenter at every frame
    LCommands := LGui.HandleEvent(KEY_EVENT, K_MOUSE1, Ord(ADown), GameTime, LUpdateVisuals);
  LEntityGui := FFocus.GuiEntity;
  if Assigned(LEntityGui) then
    HandleFocusGuiCommands(LEntityGui, LCommands)
  else
    HandleFocusGuiCommands(Self, LCommands);
end;

function TD3Player.HandleSingleGuiCommand(const AEntityGui: TD3Entity; const ALexer: TIdLexer): Boolean;
const
  // HEALTH_PER_DOSE of Player.cpp, the most health a dose gives
  HEALTH_PER_DOSE = 10;
  HEALTH_FULL = 100;
  SDoseKey: AnsiString = 'gui_parm1';
  SReadyCommand = 'ready';
var
  LToken: TIdToken;
  LCommand: string;
  LDoses, LAmount: Integer;
  LGui: ID3HudGui;
begin
  Result := False;
  LToken := TIdToken.Create;
  if not ALexer.ReadToken(LToken) then
    Exit;
  if LToken.IsText(';') then
    Exit;
  LCommand := string(LToken.Text);
  if SameText(LCommand, 'addhealth') then
  begin
    if Assigned(AEntityGui) and (Health < HEALTH_FULL) then
    begin
      LDoses := AEntityGui.SpawnArgs.GetInt(SDoseKey);
      if LDoses >= HEALTH_PER_DOSE then
        LAmount := HEALTH_PER_DOSE
      else
        LAmount := LDoses;
      Dec(LDoses, LAmount);
      AEntityGui.SpawnArgs.SetInt(SDoseKey, LDoses);
      if Assigned(AEntityGui.Guis) then
      begin
        LGui := AEntityGui.Guis.Guis[0];
        if Assigned(LGui) then
          LGui.SetStateInt(SDoseKey, LDoses);
      end;
      if Health + LAmount > HEALTH_FULL then
        ChangeHealth(HEALTH_FULL)
      else
        ChangeHealth(Health + LAmount);
    end;
    Exit(True);
  end;
  // ready is IMPULSE_17 (the ready of the multiplayer: nothing in single player)
  if SameText(LCommand, SReadyCommand) then
    Exit(True);
  // the commands of the PDA; close and playpdavideo fall through to the token put back, as in the original
  if HandlePdaCommand(LCommand) then
    Exit(True);
  ALexer.UnreadToken(LToken);
end;

// IsType( idProjectile::Type ) by the names of the type hierarchy (the projectiles are of the game, not of the player)
function IsProjectile(const AEntity: TD3Entity): Boolean;
var
  LType: TD3TypeInfo;
begin
  LType := AEntity.GetType;
  while Assigned(LType) do
  begin
    if LType.Name = SProjectileClass then
      Exit(True);
    LType := LType.Super;
  end;
  Result := False;
end;

procedure TD3Player.SetInfluenceLevel(const ALevel: Integer);
var
  LEntity: TD3Entity;
begin
  if ALevel = FInfluence.Level then
    Exit;
  if ALevel <> D3_INFLUENCE_NONE then
  begin
    // remove all projectiles
    if Assigned(Game) then
    begin
      LEntity := Game.GetSpawnedEntities.Next;
      while Assigned(LEntity) do
      begin
        if IsProjectile(LEntity) then
          LEntity.PostEventMS(Game.GetEvents.Remove, 0);
        LEntity := LEntity.SpawnNode.Next;
      end;
    end;
    FWeapons.EnterCinematic;
  end
  else
  begin
    if Assigned(FMovement.Physics) then
      FMovement.Physics.SetLinearVelocity(TIdVec3.Create(0, 0, 0));
    FWeapons.ExitCinematic;
  end;
  FInfluence.Level := ALevel;
end;

procedure TD3Player.SetInfluenceView(const AMaterial, ASkin: AnsiString; const ARadius: Single;
  const AEntity: TD3Entity);
begin
  // the skin is kept by name: the presentation of the model of the player with influenceSkin and the time offset of
  // its head (UpdateVisuals) are not ported
  FInfluence.SetView(AMaterial, ASkin, ARadius, AEntity);
end;

procedure TD3Player.SetInfluenceFov(const AFov: Single);
begin
  FInfluence.Fov := AFov;
end;

function TD3Player.GetInfluenceLevel: Integer;
begin
  Result := FInfluence.Level;
end;

procedure TD3Player.SetPrivateCameraView(const ACamera: TD3Entity);
begin
  if Assigned(Game) then
    FPrivateCameraView := TD3EntityPtr.Make(Game, ACamera);
  if Assigned(ACamera) then
  begin
    FWeapons.StopFiring;
    Hide;
  end
  else if not FSpectating then
    Show;
end;

function TD3Player.PrivateCameraView: TD3Entity;
begin
  Result := nil;
  if Assigned(Game) then
    Result := FPrivateCameraView.GetEntity(Game);
end;

function TD3Player.HasPrivateCameraView: Boolean;
var
  LCamera: TD3Entity;
begin
  LCamera := PrivateCameraView;
  Result := Assigned(LCamera);
end;

function TD3Player.IsViewFrozen: Boolean;
begin
  // gameLocal.inCinematic, gameLocal.GetCamera(), privateCameraView or an influence of level 2 (noclip and the
  // objective system are not ported)
  Result := Game.IsInCinematic or Assigned(Game.GetCamera) or HasPrivateCameraView or
    (FInfluence.Level = D3_INFLUENCE_LEVEL2);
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
  LState.Frozen := IsViewFrozen;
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
begin
  // idPlayer::UpdateViewAngles (noclip is not ported): the objective system freezes the view, not the body
  if FView.Angles.Update(ViewUsercmd(FUsercmd), IsViewFrozen or FPda.IsOpen, Health, Game.GetTime, FrameNum,
    FInfluence.Level = D3_INFLUENCE_LEVEL3) then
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
  // idPlayer::EvaluateControls: the impulses (the ones of the weapons and the PDA are ported)
  if (FUsercmd.Flags and UCF_IMPULSE_SEQUENCE) <> (FOldFlags and UCF_IMPULSE_SEQUENCE) then
  begin
    if FUsercmd.Impulse = D3_IMPULSE_19 then
      PerformPdaImpulse
    else
      FWeapons.PerformImpulse(FUsercmd.Impulse);
  end;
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
  LBobMotion: TD3PlayerMotion;
  LGui: ID3HudGui;
begin
  // latch button actions
  FOldButtons := FUsercmd.Buttons;
  // grab out usercmd
  LOldCmd := FUsercmd;
  FUsercmd := FNextUsercmd;
  // a button that talked to a character stays masked until it is released
  FButtonMask := FButtonMask and FUsercmd.Buttons;
  FUsercmd.Buttons := Byte(FUsercmd.Buttons and not FButtonMask);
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
    if FPda.IsOpen or Game.IsInCinematic or (FInfluence.Level <> D3_INFLUENCE_NONE) then
    begin
      // the pain of the player closes the PDA
      if FPda.IsOpen and Assigned(FAnimation) and FAnimation.GetFlag(SPlayerPain) then
        FPda.Toggle;
      FUsercmd.ForwardMove := 0;
      FUsercmd.RightMove := 0;
      FUsercmd.UpMove := 0;
    end;
    // the log of the moves, centerView and zoomFov
    LHasWeapon := WeaponViewOffsets(LOffsets);
    FView.BeginThink(ViewUsercmd(LOldCmd), ViewUsercmd(FUsercmd), LHasWeapon, LOffsets.ZoomFov, Game.GetTime);
    // if we have an active gui, we will unrotate the view angles as we turn the mouse movements into gui events
    LGui := ActiveGui;
    if Assigned(LGui) and (LGui <> FFocus.Gui) then
      RouteGuiMouse(LGui);
  end;
  // idPlayer::EvaluateControls: the respawn, the impulses, AdjustSpeed, then the view angles
  if Assigned(FDamage) and Assigned(Game) and FDamage.EvaluateRespawn((FUsercmd.Buttons and BUTTON_ATTACK) <> 0) then
    // in single player, we let the session handle restarting the level or loading a game
    Game.SetSessionCommand(SDied);
  EvaluateWeaponControls;
  if Assigned(Game) then
  begin
    FMovement.AdjustSpeed(FUsercmd, FSpectating, Game.GetMsec, FInfluence.Level = D3_INFLUENCE_LEVEL3);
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
    FAnimation.UpdateMoveConditions(Game.IsInCinematic or (FInfluence.Level = D3_INFLUENCE_LEVEL2),
      FInfluence.Level = D3_INFLUENCE_LEVEL2, Motion);
  if Assigned(Game) then
  begin
    // idPlayer::BobCycle: an influence of level 2 bobs as in the air
    LBobMotion := Motion;
    if FInfluence.Level = D3_INFLUENCE_LEVEL2 then
      LBobMotion.HasGroundContacts := False;
    FView.Move(LBobMotion, ViewUsercmd(FUsercmd), FSpectating, Health, Game.GetTime, Game.GetMsec);
  end;
  if Assigned(Game) and Assigned(FMovement.Physics) then
    EndMove;
  if (not FSpectating) and (Health > 0) and (not IsHidden) then
    TouchTriggers;
  // the dynamic protection, then AI_DEAD of UpdateConditions (also without the script)
  if Assigned(FDamage) and Assigned(Game) then
  begin
    FDamage.ThinkProtection;
    if not FSpectating and not Game.IsInCinematic then
      FDamage.Dead := Health <= 0;
  end;
  // update GUIs, Items, and character interactions
  UpdateFocus;
  UpdateHudLocation;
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
  if Assigned(Game) then
    UpdateAir;
  if Assigned(FHud) and Assigned(Game) then
    FHud.UpdateHud(Game.GetTime, FWeapons.ProjectilesFired, FHits.ProjectileHits);
  UpdatePowerUps;
end;

function TD3Player.Collide(const ACollision: TCollisionTrace; const AVelocity: TIdVec3): Boolean;
var
  LOther: TD3Entity;
begin
  Result := False;
  if not Assigned(Game) then
    Exit;
  LOther := Game.GetEntityByNumber(ACollision.C.EntityNum);
  if not Assigned(LOther) then
    Exit;
  // EV_SpectatorTouch is of the multiplayer
  if Spectating then
    LOther.Signal(D3_SIG_TOUCH)
  else
    LOther.TouchedBy(Self, ACollision);
end;

function TD3Player.IsInVacuum: Boolean;
var
  LPortals: ID3GamePortals;
  LAreas: TArray<Integer>;
  LCount, LArea: Integer;
begin
  // see if the player is connected to the info_vacuum
  if not Supports(Game, ID3GamePortals, LPortals) or (LPortals.GetVacuumAreaNum = -1) then
    Exit(False);
  LCount := GetPVSAreas(LAreas);
  if LCount <= 0 then
    Exit(False);
  // if the player box spans multiple areas, get the area from the origin point instead, otherwise a rotating player
  // box may poke into an outside area
  if LCount = 1 then
    LArea := LAreas[0]
  else
    LArea := LPortals.PointInArea(GetPhysics.GetOrigin);
  Result := LPortals.AreasAreConnected(LPortals.GetVacuumAreaNum, LArea, D3_PS_BLOCK_AIR);
end;

procedure TD3Player.UpdateAir;
var
  LChange: TD3PlayerAirChange;
  LLength, LDelay: Integer;
  LDef: ID3EntityDef;
begin
  if Health <= 0 then
    Exit;
  LChange := FAir.Update(IsInVacuum);
  case LChange of
    acDecompress:
      begin
        StartSound(SDecompressSound, D3_SND_CHANNEL_ANY, D3_SSF_GLOBAL, LLength);
        StartSound(SNoAirSound, D3_SND_CHANNEL_BODY2, 0, LLength);
      end;
    acRecompress:
      begin
        StartSound(SRecompressSound, D3_SND_CHANNEL_ANY, D3_SSF_GLOBAL, LLength);
        StopSound(D3_SND_CHANNEL_BODY2);
      end;
  end;
  if Assigned(FHud) and (LChange <> acNone) then
    FHud.AirChanged(FAir.Airless);
  if FAir.OutOfAir then
  begin
    LDelay := Trunc(MILLISECONDS_PER_SECOND * D3_NO_AIR_DELAY);
    LDef := World.FindEntityDef(SNoAirDamage);
    if Assigned(LDef) then
      LDelay := Trunc(Single(MILLISECONDS_PER_SECOND * LDef.GetDict.GetFloat(SNoAirDelayKey, SNoAirDelay)));
    if FAir.TakeDamage(Game.GetTime, LDelay) then
      Damage(nil, nil, TIdVec3.Create(0, 0, 0), SNoAirDamage, 1, 0);
  end;
  if Assigned(FHud) then
    FHud.SetAir(FAir.Percent);
end;

procedure TD3Player.Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3;
  const ADamageDefName: AnsiString; const AScale: Single; const ALocation: Integer);
var
  LInput: TD3PlayerDamageInput;
begin
  if not Assigned(FDamage) then
  begin
    inherited Damage(AInflictor, AAttacker, ADir, ADamageDefName, AScale, ALocation);
    Exit;
  end;
  LInput := Default(TD3PlayerDamageInput);
  LInput.Inflictor := DamageParty(AInflictor);
  LInput.Attacker := DamageParty(AAttacker);
  LInput.Dir := ADir;
  LInput.DamageDefName := ADamageDefName;
  LInput.DamageScale := AScale;
  LInput.Location := ALocation;
  LInput.TakeDamage := TakeDamage;
  LInput.Spectating := FSpectating;
  LInput.InCinematic := Assigned(Game) and Game.IsInCinematic;
  LInput.Influenced := FInfluence.Level <> D3_INFLUENCE_NONE;
  LInput.Origin := GetPhysics.GetOrigin;
  // GetDamageGroup: the damage groups of the player (damage_zone) are not ported
  LInput.DamageGroup := '';
  // the attacker of DamageFeedback
  FDamageInflictor := AInflictor;
  FDamageAttacker := AAttacker;
  try
    FDamage.Damage(LInput);
  finally
    FDamageInflictor := nil;
    FDamageAttacker := nil;
  end;
end;

procedure TD3Player.CalcDamagePoints(const AInflictor, AAttacker: TD3Entity; const ADamageDef: TIdDict;
  out AHealth, AArmor: Integer);
var
  LInput: TD3PlayerDamageInput;
begin
  AArmor := 0;
  if not Assigned(FDamage) then
  begin
    AHealth := ADamageDef.GetInt('damage', '20');
    Exit;
  end;
  LInput := Default(TD3PlayerDamageInput);
  LInput.Inflictor := DamageParty(AInflictor);
  LInput.Attacker := DamageParty(AAttacker);
  LInput.DamageScale := 1;
  LInput.Location := D3_INVALID_JOINT;
  // the attacker of DamageFeedback, as in Damage
  FDamageInflictor := AInflictor;
  FDamageAttacker := AAttacker;
  try
    FDamage.CalcDamagePoints(LInput, ADamageDef, AHealth, AArmor);
  finally
    FDamageInflictor := nil;
    FDamageAttacker := nil;
  end;
end;

function TD3Player.DamageParty(const AEntity: TD3Entity): TD3PlayerDamageParty;
var
  LEntity: TD3Entity;
  LPhysics: ID3Physics;
begin
  Result := Default(TD3PlayerDamageParty);
  // a missing inflictor or attacker is the world (idPlayer::Damage)
  LEntity := AEntity;
  if not Assigned(LEntity) then
    LEntity := World.GetWorldEntity;
  Result.IsWorld := (not Assigned(LEntity)) or (LEntity = World.GetWorldEntity);
  Result.IsSelf := LEntity = Self;
  if not Assigned(LEntity) then
    Exit;
  LPhysics := LEntity.GetPhysics;
  if Assigned(LPhysics) then
    Result.Origin := LPhysics.GetOrigin;
end;

function TD3Player.CombatModel: TD3CombatModel;
begin
  if not Assigned(FCombatModel) and Assigned(Game) and Assigned(Game.GetClip) then
    FCombatModel := TD3CombatModel.Create(Game.GetClip.Manager);
  Result := FCombatModel;
end;

function TD3Player.GetPhysicsToVisualTransform(out AOrigin: TIdVec3; out AAxis: TIdMat3): Boolean;
begin
  // the ragdoll of the player and the smoothing of the other clients are not ported
  AAxis := FViewAxis;
  AOrigin := SpawnArgs.GetVector('offsetModel', '0 0 0');
  Result := True;
end;

function TD3Player.LastDamageTime: Integer;
begin
  Result := 0;
  if Assigned(FDamage) then
    Result := FDamage.LastDamageTime;
end;

procedure TD3Player.SetupDamage;
var
  LSource: ID3PlayerDamageSource;
  LCVars: ID3PlayerDamageCVars;
  LKeys: TD3PlayerDamageKeys;
begin
  LCVars := nil;
  if Supports(Game, ID3PlayerDamageSource, LSource) then
    LCVars := LSource.GetPlayerDamageCVars;
  FreeAndNil(FDamage);
  FDamage := TD3PlayerDamage.Create(DamageLinks, LCVars);
  LKeys := Default(TD3PlayerDamageKeys);
  // SEC2MS (idMath::FtoiFast of a float)
  LKeys.PainDelay := Round(Single(SpawnArgs.GetFloat('pain_delay') * 1000.0));
  LKeys.PainThreshold := SpawnArgs.GetInt('pain_threshold');
  LKeys.RespawnDelay := SpawnArgs.GetFloat('respawn_delay');
  FDamage.SetKeys(LKeys);
  if Assigned(Game) then
    FDamage.ApplySpawnSkill;
end;

function TD3Player.DamageLinks: TD3PlayerDamageLinks;
var
  LSelf: TD3Player;
begin
  // a local: a closure that captures the implicit Self is fragile at 64 bit
  LSelf := Self;
  Result := Default(TD3PlayerDamageLinks);
  Result.Time :=
    function: Integer
    begin
      Result := 0;
      if Assigned(LSelf.Game) then
        Result := LSelf.Game.GetTime;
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
  Result.FindDamageDef :=
    function(AName: AnsiString): TIdDict
    var
      LDef: ID3EntityDef;
    begin
      Result := nil;
      LDef := LSelf.World.FindEntityDef(AName);
      if Assigned(LDef) then
        Result := LDef.GetDict;
    end;
  Result.Warning :=
    procedure(AText: AnsiString)
    begin
      if Assigned(LSelf.Game) then
        LSelf.Game.Warning(AText);
    end;
  Result.GetHealth :=
    function: Integer
    begin
      Result := LSelf.Health;
    end;
  Result.SetHealth :=
    procedure(AValue: Integer)
    begin
      LSelf.ChangeHealth(AValue);
    end;
  Result.GetArmor :=
    function: Integer
    begin
      Result := LSelf.FArmor;
    end;
  Result.SetArmor :=
    procedure(AValue: Integer)
    begin
      LSelf.FArmor := AValue;
    end;
  Result.DamageFeedback :=
    procedure(var ADamage: Integer)
    var
      LAttacker, LInflictor: TD3Entity;
    begin
      LAttacker := LSelf.FDamageAttacker;
      LInflictor := LSelf.FDamageInflictor;
      if not Assigned(LAttacker) then
        LAttacker := LSelf.World.GetWorldEntity;
      if not Assigned(LInflictor) then
        LInflictor := LSelf.World.GetWorldEntity;
      if Assigned(LAttacker) then
        LAttacker.DamageFeedback(LSelf, LInflictor, ADamage);
    end;
  Result.StartSound :=
    procedure(AKey: AnsiString; AChannel: Integer)
    var
      LLength: Integer;
    begin
      LSelf.StartSound(AKey, AChannel, 0, LLength);
    end;
  Result.StopSound :=
    procedure(AChannel: Integer)
    begin
      LSelf.StopSound(AChannel);
    end;
  Result.ViewAxis :=
    function: TIdMat3
    begin
      Result := LSelf.FViewAxis;
    end;
  Result.DamageImpulse :=
    procedure(ALocal: TIdVec3; ADef: TIdDict)
    begin
      if Assigned(LSelf.Game) then
        LSelf.FView.Feedback.DamageImpulse(ALocal, ADef, LSelf.Game.GetTime);
    end;
  Result.SetViewAngles :=
    procedure(AAngles: TIdAngles)
    begin
      LSelf.ViewAngles := AAngles;
    end;
  Result.SetPainFlag :=
    procedure(AValue: Boolean)
    begin
      if Assigned(LSelf.FAnimation) then
        LSelf.FAnimation.SetFlag(SPlayerPain, AValue);
    end;
  Result.SetDeadFlag :=
    procedure(AValue: Boolean)
    begin
      if Assigned(LSelf.FAnimation) then
        LSelf.FAnimation.SetFlag(SPlayerDead, AValue);
    end;
  Result.SetAnimState :=
    procedure(AChannel: Integer; AName: AnsiString; ABlendFrames: Integer)
    var
      LStates: ID3PlayerAnimationStates;
    begin
      if Supports(LSelf.FAnimation, ID3PlayerAnimationStates, LStates) then
        LStates.SetAnimState(AChannel, AName, ABlendFrames);
    end;
  Result.HasAnim :=
    function(AName: AnsiString): Boolean
    var
      LStates: ID3PlayerAnimationStates;
    begin
      Result := Supports(LSelf.FAnimation, ID3PlayerAnimationStates, LStates) and LStates.HasAnim(AName);
    end;
  Result.AnimPrefix :=
    function: AnsiString
    var
      LStates: ID3PlayerAnimationStates;
    begin
      Result := '';
      if Supports(LSelf.FAnimation, ID3PlayerAnimationStates, LStates) then
        Result := LStates.GetAnimPrefix;
    end;
  Result.AllowPain :=
    function: Boolean
    var
      LStates: ID3PlayerAnimationStates;
    begin
      Result := Supports(LSelf.FAnimation, ID3PlayerAnimationStates, LStates) and LStates.GetAllowPain;
    end;
  Result.ClearWaitState :=
    procedure
    var
      LStates: ID3PlayerAnimationStates;
    begin
      if Supports(LSelf.FAnimation, ID3PlayerAnimationStates, LStates) then
        LStates.ClearWaitState;
    end;
  Result.ClearAllJoints :=
    procedure
    var
      LStates: ID3PlayerAnimationStates;
    begin
      if Supports(LSelf.FAnimation, ID3PlayerAnimationStates, LStates) then
        LStates.ClearAllJoints;
    end;
  Result.NoteDamage :=
    procedure(ADamage: Integer; AKilled: Boolean)
    begin
      LSelf.NoteDamage(ADamage, AKilled);
    end;
  Result.FadeView :=
    procedure(AColor: TIdVec4; ATime: Integer)
    begin
      LSelf.FadeView(AColor, ATime);
    end;
  // the physics of the player (none in a game with no clip: no knockback)
  if not Assigned(FMovement.Physics) then
    Exit;
  Result.GetLinearVelocity :=
    function: TIdVec3
    begin
      Result := LSelf.FMovement.Physics.GetLinearVelocity;
    end;
  Result.SetLinearVelocity :=
    procedure(AValue: TIdVec3)
    begin
      LSelf.FMovement.Physics.SetLinearVelocity(AValue);
    end;
  Result.SetKnockBack :=
    procedure(AValue: Integer)
    begin
      LSelf.FMovement.Physics.SetKnockBack(AValue);
    end;
  Result.SetDeadMovement :=
    procedure
    begin
      LSelf.FMovement.Physics.SetMovementType(D3_PM_DEAD);
    end;
  Result.SetContents :=
    procedure(AValue: Integer)
    begin
      LSelf.FMovement.Physics.SetContents(AValue);
    end;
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
  // check if we should be drawing from a camera's POV (noclip is not ported)
  LCamera := PrivateCameraView;
  if not (LCamera is TD3Camera) then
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
    // idPlayer::CalcFov: the field of view of an influence first (fxFov is not ported)
    if FInfluence.Fov <> 0.0 then
      LFov := FInfluence.Fov
    else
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

function TD3Player.IsActor: Boolean;
begin
  Result := True;
end;

function TD3Player.FindInventoryItem(const AName: AnsiString): Boolean;
begin
  Result := Assigned(FItems.Find(AName));
end;

procedure TD3Player.RemoveInventoryItem(const AName: AnsiString);
begin
  FItems.Remove(AName);
end;

function TD3Player.ItemsText: string;
begin
  Result := FItems.NamesText;
end;

procedure TD3Player.SpawnToPoint(const AOrigin: TIdVec3; const AAngles: TIdAngles);
begin
  // idPlayer::Init: the weapons of the inventory and the ideal one; then the end of idPlayer::Spawn
  FWeapons.InitWeapons;
  if Assigned(FHud) then
    FHud.ClearAim;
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
  if Assigned(FHud) then
  begin
    // we can spawn with a full soul cube, so we need to make sure the hud knows this
    if (FWeapons.SoulCubeSlot > 0) and FInventory.HasWeapon(FWeapons.SoulCubeSlot) and
      (FInventory.AmmoCount(FInventory.AmmoIndex(SSoulsAmmo)) >= FInventory.MaxAmmoForAmmoClass(SSoulsAmmo)) then
      FHud.SoulCubeReady;
    FHud.SpawnPickup;
  end;
  FWeapons.ApplyWorldRules;
  if Assigned(FHud) and Assigned(Game) then
    FHud.SpawnWeapons(HudSlots, Game.GetTime);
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
  SetPrivateCameraView(nil);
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
  // teleport fx
  FlashView(TIdVec4.Create(1.0, 1.0, 1.0, 1.0), D3_TELEPORT_FLASH_TIME);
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
begin
  ADict.Clear;
  // armor (don't bother with powerups, maxhealth, maxarmor, or the clip)
  ADict.SetInt(SArmorKey, FArmor);
  FInventory.GetPersistantAmmoAndWeapons(ADict);
  // items, the pdas viewed and the selections, the pdas, videos and emails
  FItems.GetPersistantData(ADict);
  FPda.GetPersistantData(ADict);
  FJournal.GetPersistantData(ADict);
  FLevelTriggers.GetPersistantData(ADict);
  ADict.SetInt(SHealthKey, Health);
  ADict.SetInt(SCurrentWeaponKey, FWeapons.CurrentWeapon);
end;

procedure TD3Player.RestorePersistantItems;
begin
  // the items, the PDAs and their state of idInventory::RestoreInventory (the keys of a previous map)
  FItems.RestorePersistantData(SpawnArgs);
  FPda.RestorePersistantData(SpawnArgs);
  FJournal.RestorePersistantData(SpawnArgs);
  FLevelTriggers.RestorePersistantData(SpawnArgs);
end;

procedure TD3Player.RemoveWeapon(const AKey: AnsiString);
begin
  if AKey <> '' then
    FInventory.Drop(SpawnArgs.GetString(AKey));
end;

procedure TD3Player.EventLevelTrigger;
var
  LName: AnsiString;
  LEntity: TD3Entity;
begin
  for LName in FLevelTriggers.TriggersOf(Game.GetMapName) do
  begin
    LEntity := Game.FindEntity(LName);
    if Assigned(LEntity) then
      LEntity.PostEventMS(Game.GetEvents.Activate, 1, [EntityArg(Self)]);
  end;
end;

class procedure TD3Player.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents);
begin
  AType.AddEvent(AEvents.HideTip,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Player(ATarget).HideTip;
    end);
  AType.AddEvent(AEvents.LevelTrigger,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Player(ATarget).EventLevelTrigger;
    end);
end;

procedure TD3Player.ShowTip(const ATitle, AText: AnsiString; const AAutoHide: Boolean);
begin
  if not FJournal.ShowTip(ATitle, AText) then
    Exit;
  if Assigned(FHud) then
    FHud.ShowTip(ATitle, AText);
  if AAutoHide and Assigned(Game) then
    PostEventSec(Game.GetEvents.HideTip, D3_TIP_SECONDS);
end;

procedure TD3Player.HideTip;
begin
  if Assigned(FHud) then
    FHud.HideTip;
  FJournal.HideTip;
end;

procedure TD3Player.GiveObjective(const ATitle, AText, AScreenshot: AnsiString);
begin
  FJournal.GiveObjective(ATitle, AText, AScreenshot);
  if Assigned(FHud) then
    FHud.GiveObjective;
end;

procedure TD3Player.CompleteObjective(const ATitle: AnsiString);
begin
  FJournal.CompleteObjective(ATitle);
  if Assigned(FHud) then
    FHud.CompleteObjective;
end;

procedure TD3Player.HideObjective;
begin
  if Assigned(FHud) then
    FHud.HideObjective;
  FJournal.HideObjective;
end;

procedure TD3Player.GiveVideo(const AVideoName: AnsiString; const AItemArgs: TIdDict);
begin
  if AVideoName = '' then
    Exit;
  FJournal.GiveVideo(AVideoName);
  if Assigned(FHud) then
    FHud.GiveVideo(AItemArgs);
end;

procedure TD3Player.GiveEmail(const AEmailName: AnsiString);
var
  LPda: IDeclPda;
begin
  if AEmailName = '' then
    Exit;
  FJournal.GiveEmail(AEmailName);
  // GetPDA()->AddEmail (the original has always a PDA here)
  LPda := FPda.GetPda;
  if Assigned(LPda) then
    LPda.AddEmail(AEmailName);
  if Assigned(FHud) then
    FHud.GiveEmail;
end;

procedure TD3Player.SpawnHud;
var
  LSource: ID3PlayerHudSource;
  LGuis: ID3HudGuis;
begin
  // only the local player needs guis (single player: the client 0)
  if (EntityNumber <> 0) or not Supports(Game, ID3PlayerHudSource, LSource) then
    Exit;
  LGuis := LSource.GetHudGuis;
  if not Assigned(LGuis) then
    Exit;
  FHud := TD3PlayerHud.Create(LGuis, LSource.GetHudCVars);
  FHud.Load(SpawnArgs, Game.GetTime);
end;

function TD3Player.PdaLinks: TD3PlayerPdaLinks;
var
  LSelf: TD3Player;
begin
  // a local: a closure that captures the implicit Self is fragile at 64 bit
  LSelf := Self;
  Result := Default(TD3PlayerPdaLinks);
  Result.Time :=
    function: Integer
    begin
      Result := LSelf.GameTime;
    end;
  Result.Location :=
    function: AnsiString
    begin
      Result := '';
      if Assigned(LSelf.FHud) then
        Result := LSelf.FHud.Location;
    end;
  Result.PlayerName :=
    function: AnsiString
    var
      LSource: ID3PlayerPdaSource;
      LServices: ID3PlayerPdaServices;
    begin
      Result := '';
      if Supports(LSelf.Game, ID3PlayerPdaSource, LSource) then
      begin
        LServices := LSource.GetPdaServices;
        if Assigned(LServices) then
          Result := LServices.GetPlayerName;
      end;
    end;
  Result.LanguageString :=
    function(AText: AnsiString): AnsiString
    var
      LSource: ID3PlayerHudSource;
      LGuis: ID3HudGuis;
    begin
      Result := AText;
      if Supports(LSelf.Game, ID3PlayerHudSource, LSource) then
      begin
        LGuis := LSource.GetHudGuis;
        if Assigned(LGuis) then
          Result := LGuis.GetLanguageString(AText);
      end;
    end;
  Result.WeaponState :=
    function(ASlot: Integer): Integer
    begin
      Result := 0;
      if LSelf.FInventory.HasWeapon(ASlot) and
        (LSelf.SpawnArgs.GetString(AnsiString(Format('def_weapon%d', [ASlot]))) <> '') then
        Result := 1;
    end;
  Result.ShowNoPdaTip :=
    procedure
    begin
      LSelf.ShowTip(LSelf.SpawnArgs.GetString('text_infoTitle'), LSelf.SpawnArgs.GetString('text_noPDA'), True);
    end;
  Result.HidePdaPickups :=
    procedure
    begin
      if Assigned(LSelf.FHud) then
        LSelf.FHud.HidePdaPickups;
    end;
end;

procedure TD3Player.SpawnPda;
var
  LHudSource: ID3PlayerHudSource;
  LPdaSource: ID3PlayerPdaSource;
  LGuis: ID3HudGuis;
  LServices: ID3PlayerPdaServices;
  LDecls: IDeclFinder;
  LPda: IDeclPda;
begin
  // the objective system of the local player (single player: the client 0)
  if (EntityNumber <> 0) or not Assigned(Game) then
    Exit;
  LGuis := nil;
  if Supports(Game, ID3PlayerHudSource, LHudSource) then
    LGuis := LHudSource.GetHudGuis;
  LDecls := nil;
  if Supports(Game, ID3PlayerPdaSource, LPdaSource) then
  begin
    LServices := LPdaSource.GetPdaServices;
    if Assigned(LServices) then
      LDecls := LServices.GetDecls;
  end;
  FPda.Load(LGuis, LDecls);
  // add any emails from the inventory, and the clearance of the personal PDA
  LPda := FPda.GetPda;
  if Assigned(LPda) then
  begin
    AddInventoryEmailsToPda;
    LPda.SetSecurity(FPda.LanguageText(SDefaultClearanceId));
  end;
end;

procedure TD3Player.AddInventoryEmailsToPda;
var
  LPda: IDeclPda;
  LEmail: AnsiString;
begin
  LPda := FPda.GetPda;
  if not Assigned(LPda) then
    Exit;
  for LEmail in FJournal.Emails do
    LPda.AddEmail(LEmail);
end;

procedure TD3Player.GivePda(const APdaName: AnsiString; const AItemArgs: TIdDict);
var
  LName: AnsiString;
  LPda: IDeclPda;
  LIndex: Integer;
  LVideo: IDecl;
begin
  if Assigned(AItemArgs) then
    FJournal.GivePda(APdaName, AItemArgs.GetString('inv_name'))
  else
    FJournal.GivePda(APdaName, '', False);
  LName := APdaName;
  if LName = '' then
    LName := SPersonalPdaName;
  LPda := FPda.FindPdaDecl(LName);
  // copy any videos over
  if Assigned(LPda) then
    for LIndex := 0 to LPda.GetNumVideos - 1 do
    begin
      LVideo := LPda.GetVideoByIndex(LIndex);
      if Assigned(LVideo) then
        FJournal.GiveVideo(LVideo.GetName);
    end;
  // we don't want to display the 'you got a new pda' message during a map load
  if FrameNum <= D3_PDA_LOAD_FRAMES then
    Exit;
  if Assigned(LPda) and Assigned(FHud) then
    FHud.PdaPickup(LPda.GetPdaName, LPda.GetSecurity <> '');
  if FJournal.Pdas.Count = 1 then
  begin
    LPda := FPda.GetPda;
    if Assigned(LPda) then
      LPda.RemoveAddedEmailsAndVideos;
    if not FPda.IsOpen then
      FPda.Toggle;
    if Assigned(FPda.Gui) then
      FPda.Gui.HandleNamedEvent('showPDATip');
  end;
  LPda := FPda.FindPdaDecl(LName);
  if (FJournal.Pdas.Count > 1) and Assigned(LPda) and (LPda.GetNumVideos > 0) and Assigned(FHud) then
    FHud.GiveVideo(nil);
end;

procedure TD3Player.GiveSecurity(const ASecurity: AnsiString);
var
  LPda: IDeclPda;
begin
  LPda := FPda.GetPda;
  if Assigned(LPda) then
    LPda.SetSecurity(ASecurity);
  if Assigned(FHud) then
    FHud.GiveSecurity;
end;

function TD3Player.HandlePdaEscape: Boolean;
begin
  Result := FPda.IsOpen;
  if Result then
    FPda.Toggle;
end;

procedure TD3Player.RouteGuiMouse(const AGui: ID3HudGui);
const
  // sys->GenerateMouseMoveEvent: SE_MOUSE with the two deltas
  MOUSE_EVENT = 3;
var
  LUpdateVisuals: Boolean;
begin
  if (FUsercmd.Mx <> FOldMouseX) or (FUsercmd.My <> FOldMouseY) then
  begin
    AGui.HandleEvent(MOUSE_EVENT, FUsercmd.Mx - FOldMouseX, FUsercmd.My - FOldMouseY, GameTime, LUpdateVisuals);
    FOldMouseX := FUsercmd.Mx;
    FOldMouseY := FUsercmd.My;
  end;
end;

procedure TD3Player.PerformPdaImpulse;
begin
  // IMPULSE_19 opens the pda in single player: the weapon of the PDA raises and its script opens it
  if FPda.IsOpen then
    FPda.Toggle
  else if FWeapons.PdaSlot >= 0 then
    FWeapons.SelectWeapon(FWeapons.PdaSlot, True);
end;

function TD3Player.HandlePdaCommand(const ACommand: string): Boolean;
var
  LLength: Integer;
begin
  Result := True;
  if SameText(ACommand, 'updatepda') then
    FPda.UpdatePdaInfo(True)
  else if SameText(ACommand, 'updatepda2') then
    FPda.UpdatePdaInfo(False)
  else if SameText(ACommand, 'stoppdavideo') then
  begin
    if Assigned(FPda.Gui) and FPda.IsOpen and (FPda.PdaVideoWave <> '') then
      StopSound(D3_SND_CHANNEL_PDA);
  end
  else if SameText(ACommand, 'playpdaaudio') then
  begin
    // the shader of the audio log on the channel of the PDA; StartAudioLog and EV_Player_StopAudioLog (the hud of
    // the radio) are not ported
    if Assigned(FPda.Gui) and FPda.IsOpen and (FPda.PdaAudio <> '') then
      StartSoundShader(FPda.PdaAudio, D3_SND_CHANNEL_PDA, 0, LLength);
  end
  else if SameText(ACommand, 'stoppdaaudio') then
  begin
    if Assigned(FPda.Gui) and FPda.IsOpen and (FPda.PdaAudio <> '') then
      StopSound(D3_SND_CHANNEL_PDA);
  end
  else
  begin
    Result := False;
    // close and playpdavideo act and then fall through to the token put back, as in the original
    if SameText(ACommand, 'close') then
    begin
      if Assigned(FPda.Gui) and FPda.IsOpen then
        FPda.Toggle;
    end
    else if SameText(ACommand, 'playpdavideo') then
    begin
      // the reset of the cinematic of the material is not ported (no renderer of the cinematics here)
      if Assigned(FPda.Gui) and FPda.IsOpen and (FPda.PdaVideo <> '') and (FPda.PdaVideoWave <> '') then
        StartSoundShader(FPda.PdaVideoWave, D3_SND_CHANNEL_PDA, 0, LLength);
    end;
  end;
end;

function TD3Player.HudStats: TD3HudPlayerStats;
begin
  Result.Health := Health;
  Result.Armor := FArmor;
  // the heart rate (SetCurrentHeartRate) is not ported: idPlayer::Init gives BASE_HEARTRATE
  Result.HeartRate := D3_BASE_HEARTRATE;
  Result.Stamina := GetStamina;
  if Assigned(FStaminaCVar) then
    Result.MaxStamina := FStaminaCVar.GetStamina
  else
    Result.MaxStamina := D3_DEFAULT_STAMINA;
  Result.HealthPulse := FHealthPool.HealthPulse;
end;

function TD3Player.HudWeapon: TD3HudWeaponInfo;
var
  LWeapon: ID3PlayerWeapon;
begin
  Result := Default(TD3HudWeaponInfo);
  LWeapon := FWeapons.GetWeapon;
  if not Assigned(LWeapon) then
    Exit;
  Result.Present := True;
  Result.AmmoInClip := LWeapon.AmmoInClip;
  Result.AmmoAvailable := LWeapon.AmmoAvailable;
  Result.ClipSize := LWeapon.ClipSize;
  Result.LowAmmo := LWeapon.LowAmmo;
  Result.Ready := LWeapon.IsReady;
  Result.Icon := LWeapon.Icon;
  // weapon targeting crosshair: not while the player looks at a gui (!GuiActive() of idPlayer::DrawHUD)
  Result.ShowCrosshair := not FFocus.GuiActive and LWeapon.ShowCrosshair;
end;

function TD3Player.HudSlots: TD3HudWeaponSlots;
begin
  Result.SpawnArgs := SpawnArgs;
  Result.Weapons := FInventory.Weapons;
  Result.IdealWeapon := FWeapons.IdealWeapon;
end;

procedure TD3Player.UpdateHudLocation;
var
  LGame: ID3PlayerGame;
  LLocation: TD3Entity;
begin
  // idPlayer::UpdateLocation: the location entity of the area of the eye
  if not Assigned(FHud) or not Supports(Game, ID3PlayerGame, LGame) then
    Exit;
  LLocation := LGame.LocationForPoint(FView.Bob.EyePosition(Motion));
  if Assigned(LLocation) then
    // idLocationEntity::GetLocation
    FHud.UpdateLocation(True, LLocation.SpawnArgs.GetString(SLocationKey))
  else
    FHud.UpdateLocation(False, '');
end;

procedure TD3Player.DrawHud;
var
  LView: TD3HudView;
  LLength: Integer;
  LScreenSource: ID3ViewScreenSource;
begin
  if not Assigned(Game) then
    Exit;
  // idPlayerView::SingleView: if the objective system is up, don't do normal drawing (no scene, no hud)
  if FPda.IsOpen and Assigned(FPda.Gui) then
    FPda.Redraw(Game.GetTime)
  else if Assigned(FHud) then
  begin
    LView.Camera := Assigned(Game.GetCamera) or HasPrivateCameraView;
    LView.Influence := FInfluence.Level <> D3_INFLUENCE_NONE;
    LView.Spectating := FSpectating;
    FHud.Draw(LView, HudStats, HudWeapon, HudSlots, Game.GetTime);
    // the healthPulse of UpdateHudStats: cleared and heard only when the hud showed it
    if FHud.TakeHealthPulseShown then
    begin
      FHealthPool.TakePulse;
      StartSound(SHealthPulseSound, D3_SND_CHANNEL_ITEM, 0, LLength);
    end;
  end;
  // the rest of idPlayerView::SingleView after DrawHUD (pm_thirdPerson and g_skipViewEffects are off; the armor
  // pulse, the tunnel and the berserk are not ported): the BFG vision; nothing for a spectator
  if not FSpectating and Supports(Game, ID3ViewScreenSource, LScreenSource) then
    FView.DrawBfgVision(LScreenSource.GetViewScreen);
  // idPlayerView::RenderPlayerView: the fade after the view (g_skipViewEffects is off); the quad is not drawn
  FView.Fading.ScreenFade(Game.GetTime);
end;

procedure TD3Player.FadeView(const AColor: TIdVec4; const ATime: Integer);
begin
  if Assigned(Game) then
    FView.Fading.Fade(AColor, ATime, Game.GetTime)
  else
    FView.Fading.Fade(AColor, ATime, 0);
end;

procedure TD3Player.FlashView(const AColor: TIdVec4; const ATime: Integer);
begin
  if Assigned(Game) then
    FView.Fading.Flash(AColor, ATime, Game.GetTime)
  else
    FView.Fading.Flash(AColor, ATime, 0);
end;

procedure TD3Player.AmmoPickup(const AStatName, AValue: AnsiString);
var
  LName: AnsiString;
begin
  // idInventory::Give: an amount that is not zero pulses and queues the pickup name of the ammo (the original reads
  // ammo_names also without a hud: here only the hud needs it)
  if not Assigned(FHud) or (TIdCNumbers.Atoi(AValue) = 0) then
    Exit;
  FHud.AmmoPulse;
  LName := FInventory.AmmoPickupName(FInventory.AmmoIndex(AStatName));
  if LName <> '' then
    FHud.AddPickupName(LName, '');
end;

procedure TD3Player.GiveInventoryItem(const AName: AnsiString);
begin
  FItems.GiveNamed(AName);
end;

function TD3Player.GiveInventoryItem(const AItemArgs: TIdDict): Boolean;
var
  LName: AnsiString;
begin
  FItems.Give(AItemArgs);
  LName := AItemArgs.GetString('inv_name');
  if Assigned(FHud) then
    FHud.GiveInventoryItem(LName, AItemArgs.GetString('inv_icon'));
  Result := True;
end;

function TD3Player.GiveItem(const AAttributes: TIdDict): Boolean;
begin
  Result := GiveItem(AAttributes, nil);
end;

function TD3Player.GiveItem(const AAttributes, AItemArgs: TIdDict): Boolean;
var
  LKeyValue: TIdKeyValue;
  LIndex: Integer;
  LPickups: Integer;
begin
  Result := False;
  LPickups := 0;
  if Assigned(FHud) then
    LPickups := FHud.PickupCount;
  for LIndex := 0 to AAttributes.GetNumKeyVals - 1 do
    if AAttributes.TryGetKeyVal(LIndex, LKeyValue) and Give(LKeyValue.Key, LKeyValue.Value) then
      Result := True;
  if not Assigned(FHud) or not Assigned(AItemArgs) then
    Exit;
  // We need to update the weapon hud manually, but not the armor/ammo/health because they are updated every frame no
  // matter what
  if AItemArgs.MatchPrefix('inv_weapon') >= 0 then
    FHud.ItemWeaponPulse(HudSlots);
  // display the pickup feedback on the hud
  if Result and (LPickups = FHud.PickupCount) then
    FHud.AddPickupName(AItemArgs.GetString('inv_name'), AItemArgs.GetString('inv_icon'));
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
    if Assigned(FHud) then
      FHud.HealthPulse;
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
    if Assigned(FHud) then
      FHud.ArmorPulse;
  end;
  Result := True;
end;

procedure TD3Player.WarnUnknownStat(const AStatName: AnsiString);
const
  // handled elsewhere (item, icon, name) or not ported: not taken, with no warning
  SILENT_STATS: array[0..4] of AnsiString = ('item', 'icon', 'name', 'berserk', 'mega');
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
  LMilliseconds: Single;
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
  if TIdStrings.Icmp(AStatName, 'air') = 0 then
    Exit(FAir.Give(TIdCNumbers.Atoi(AValue)));
  if TIdStrings.Icmp(AStatName, 'armor') = 0 then
    Exit(GiveArmor(AValue));
  if TIdStrings.Icmpn(AStatName, 'ammo_', 5) = 0 then
  begin
    Result := FInventory.GiveAmmo(AStatName, AValue);
    if Result then
      AmmoPickup(AStatName, AValue);
    Exit;
  end;
  // the prefix is case sensitive here (idStr::FindText)
  if Pos(AnsiString('inclip_'), AStatName) = 1 then
  begin
    FInventory.SetClipForAmmo(Copy(AStatName, Length('inclip_') + 1, MaxInt), AValue);
    Exit(True);
  end;
  // idInventory::GivePowerUp (the bit and the time, not the effects of idPlayer::GivePowerUp), for
  // SEC2MS( atof( value ) ): the product in double, idMath::FtoiFast of a float
  if TIdStrings.Icmp(AStatName, 'berserk') = 0 then
  begin
    LMilliseconds := TIdCNumbers.Atof(AValue) * MILLISECONDS_PER_SECOND;
    GiveInventoryPowerUp(D3_POWERUP_BERSERK, TIdMath.FtoiFast(LMilliseconds));
    Exit(True);
  end;
  if TIdStrings.Icmp(AStatName, 'mega') = 0 then
  begin
    LMilliseconds := TIdCNumbers.Atof(AValue) * MILLISECONDS_PER_SECOND;
    GiveInventoryPowerUp(D3_POWERUP_MEGAHEALTH, TIdMath.FtoiFast(LMilliseconds));
    Exit(True);
  end;
  if TIdStrings.Icmp(AStatName, 'weapon') = 0 then
  begin
    // idInventory::Give with &idealWeapon: a weapon taken becomes the ideal one if ui_autoSwitch of the user info
    // is on
    if AutoSwitch then
    begin
      LIdealWeapon := FWeapons.IdealWeapon;
      Result := FInventory.GiveWeapons(AValue, LIdealWeapon);
      FWeapons.IdealWeapon := LIdealWeapon;
    end
    else
      Result := FInventory.GiveWeapons(AValue);
    // the newWeapon of the hud and weaponPulse, for the first weapon of the list that was taken
    if Assigned(FHud) and Assigned(Game) and (FInventory.FirstNewWeapon >= 0) then
      FHud.WeaponTaken(FInventory.FirstNewWeapon, Game.GetTime);
    Exit;
  end;

  WarnUnknownStat(AStatName);
  Result := False;
end;

procedure TD3Player.GiveInventoryPowerUp(const APowerUp, AMsec: Integer);
var
  LDef: ID3EntityDef;
  LDefTime: Integer;
begin
  LDefTime := 0;
  // get the duration from the .def files (the original asserts that the def is there)
  if AMsec = 0 then
  begin
    LDef := World.FindEntityDef(SPowerUpDefs[APowerUp]);
    if Assigned(LDef) then
      LDefTime := LDef.GetDict.GetInt('time');
  end;
  FPowerUps.Give(APowerUp, AMsec, GameTime, LDefTime);
end;

function TD3Player.GameTime: Integer;
begin
  if Assigned(Game) then
    Result := Game.GetTime
  else
    Result := 0;
end;

function TD3Player.GivePowerUp(const APowerUp, AMsec: Integer): Boolean;
var
  LDef: ID3EntityDef;
begin
  if (APowerUp < 0) or (APowerUp >= D3_MAX_POWERUPS) then
  begin
    if Assigned(Game) then
      Game.Warning(AnsiString(Format(SPowerUpOutOfRange, [APowerUp])));
    Exit(False);
  end;

  if APowerUp <> D3_POWERUP_MEGAHEALTH then
    GiveInventoryPowerUp(APowerUp, AMsec);

  case APowerUp of
    D3_POWERUP_BERSERK:
      begin
        StartPowerUpSound('snd_berserk_third', D3_SND_CHANNEL_DEMONIC);
        // the skin of the berserk (baseSkinName + "_berserk") is not ported
        FWeapons.IdealWeapon := 0;
      end;
    D3_POWERUP_INVISIBILITY:
      // the skin, the decals and the skin of the weapon are not ported
      StartPowerUpSound('snd_invisibility', D3_SND_CHANNEL_ANY);
    D3_POWERUP_ADRENALINE:
      FMovement.Speed.Stamina := D3_MAX_STAMINA;
    D3_POWERUP_MEGAHEALTH:
      begin
        StartPowerUpSound('snd_megahealth', D3_SND_CHANNEL_ANY);
        LDef := World.FindEntityDef(SPowerUpDefs[D3_POWERUP_MEGAHEALTH]);
        if Assigned(LDef) then
          ChangeHealth(LDef.GetDict.GetInt('inv_health'));
      end;
  end;

  if Assigned(FHud) then
    FHud.SpawnPickup;
  Result := True;
end;

function TD3Player.PowerUpActive(const APowerUp: Integer): Boolean;
begin
  Result := FPowerUps.Active(APowerUp);
end;

function TD3Player.PowerUpModifier(const AType: Integer): Single;
begin
  Result := FPowerUps.Modifier(AType);
end;

procedure TD3Player.DamageFeedback(const AVictim, AInflictor: TD3Entity; var ADamage: Integer);
var
  LScaled: Double;
begin
  // damage *= PowerUpModifier( BERSERK ): BERSERK is 0, the SPEED type; int * float truncated, exact in a Double
  LScaled := PowerUpModifier(D3_POWERUP_BERSERK);
  LScaled := ADamage * LScaled;
  ADamage := Trunc(LScaled);
  if (ADamage <> 0) and (AVictim <> Self) and Assigned(AVictim) and AVictim.IsActor and Assigned(Game) then
    FHits.SetLastHitTime(Game.GetTime);
end;

procedure TD3Player.AddProjectileHits(const ACount: Integer);
begin
  FHits.AddProjectileHits(ACount);
end;

procedure TD3Player.SetLastHitTime(const ATime: Integer);
begin
  FHits.SetLastHitTime(ATime);
end;

procedure TD3Player.StartPowerUpSound(const AKey: AnsiString; const AChannel: Integer);
var
  LSound: AnsiString;
  LLength: Integer;
begin
  if SpawnArgs.GetString(AKey, '', LSound) then
    StartSoundShader(LSound, AChannel, 0, LLength);
end;

procedure TD3Player.ClearPowerup(const APowerUp: Integer);
begin
  FPowerUps.Clear(APowerUp);
  // the skin of the powerup and the skin of the weapon (invisibility) are not ported
  if APowerUp = D3_POWERUP_BERSERK then
    StopSound(D3_SND_CHANNEL_DEMONIC);
end;

procedure TD3Player.UpdatePowerUps;
var
  LPowerUp: Integer;
  LHealth: Integer;
begin
  // the skins are not ported; healthTake of nightmare neither
  for LPowerUp := 0 to D3_MAX_POWERUPS - 1 do
    if FPowerUps.Active(LPowerUp) and (FPowerUps.EndTime(LPowerUp) <= GameTime) then
      ClearPowerup(LPowerUp);
  LHealth := Health;
  if FHealthPool.Pulse(LHealth, Assigned(FDamage) and FDamage.Dead, FMaxHealth, GameTime) then
    ChangeHealth(LHealth);
end;

procedure TD3Player.GiveHealthPool(const AAmount: Single);
begin
  FHealthPool.Give(AAmount, Assigned(FDamage) and FDamage.Dead, Health, FMaxHealth, GameTime);
end;

procedure TD3Player.SetSoulCubeProjectile(const AProjectile: TD3Entity);
begin
  FWeapons.SetSoulCubeProjectile(AProjectile);
end;

procedure TD3Player.AddAIKill;
var
  LSlot, LAmmo, LMaxSouls, LLength: Integer;
begin
  LSlot := FWeapons.SoulCubeSlot;
  if (LSlot < 0) or not FInventory.HasWeapon(LSlot) then
    Exit;
  LAmmo := FInventory.AmmoIndex(SSoulsAmmo);
  LMaxSouls := FInventory.MaxAmmoForAmmoClass(SSoulsAmmo);
  if FInventory.AmmoCount(LAmmo) < LMaxSouls then
  begin
    FInventory.SetAmmoCount(LAmmo, FInventory.AmmoCount(LAmmo) + 1);
    if FInventory.AmmoCount(LAmmo) >= LMaxSouls then
    begin
      if Assigned(FHud) then
        FHud.SoulCubeReady;
      StartSound(SSoulCubeReadySound, D3_SND_CHANNEL_ANY, 0, LLength);
    end;
  end;
end;

end.
