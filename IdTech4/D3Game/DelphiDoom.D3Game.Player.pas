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
{  the weapons (TD3PlayerWeapons). No movement, powerups, view, HUD or script   }
{  object: those need the engine around.                                        }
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
  DelphiDoom.D3Game.Camera.Types, DelphiDoom.D3Game.PlayerWeapons, DelphiDoom.D3Host.Input.Types;

type
  /// <summary>
  ///   idPlayer, reduced to its state: it takes damage (<c>fl.takedamage</c>), can be a spectator (it then touches no
  ///   trigger), has the angles of its view and an inventory of items by name. Its think runs the physics and touches
  ///   the triggers it is in.
  /// </summary>
  TD3Player = class(TD3Entity)
  strict private
    FSpectating: Boolean;
    FViewAngles: TIdAngles;
    FItemNames: TStringList;
    FInventory: TD3Inventory;
    FJournal: TD3PlayerJournal;
    FMaxHealth: Integer;
    FArmor: Integer;
    FMaxArmor: Integer;
    FStamina: Single;
    FRenderView: TD3ViewParms;
    FRenderViewTime: Integer;
    FHasRenderView: Boolean;
    FWeapons: TD3PlayerWeapons;
    FUsercmd: TD3Usercmd;
    FNextUsercmd: TD3Usercmd;
    FOldButtons: Integer;
    FOldFlags: Integer;
    FUsercmdFlagsSet: Boolean;
    function GiveHealth(const AValue: AnsiString): Boolean;
    function WeaponLinks: TD3PlayerWeaponLinks;
    procedure EvaluateWeaponControls;
    procedure UpdateWeapon;
    function GiveStamina(const AValue: AnsiString): Boolean;
    function GiveArmor(const AValue: AnsiString): Boolean;
    procedure WarnUnknownStat(const AStatName: AnsiString);
  public
    /// <summary>A player with an empty inventory; the limits are read at the spawn</summary>
    constructor Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller = nil);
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
    ///   (armor, knockback, damage_scale of the skill, god mode and the view kick are not ported)
    /// </summary>
    procedure Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3; const ADamageDefName: AnsiString;
      const AScale: Single; const ALocation: Integer); override;
    /// <summary>idPlayer::EnterCinematic (reduced): the player hides</summary>
    procedure EnterCinematic;
    /// <summary>idPlayer::ExitCinematic (reduced): the player shows again</summary>
    procedure ExitCinematic;
    /// <summary>
    ///   idPlayer::CalculateRenderView (reduced to the view of a camera): asks the camera of the game for its view,
    ///   which also lets an animation end. The first person view is not ported: the record stays empty.
    /// </summary>
    procedure CalculateRenderView;
    /// <summary>The view was calculated at that time (<c>renderView->time</c>)</summary>
    function HasRenderViewAt(const ATime: Integer): Boolean;
    /// <summary>The view of the last calculation (the one of the camera; empty for the eyes of the player)</summary>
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
    /// <summary>The angles of the view</summary>
    property ViewAngles: TIdAngles read FViewAngles write FViewAngles;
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
    property Stamina: Single read FStamina;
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
  end;

implementation

uses
  DelphiDoom.IdLib.Text.Strings, DelphiDoom.Scanner.IdCNumbers, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Camera;

const
  D3_MAX_STAMINA = 100;
  D3_TIP_SECONDS = 5.0;
  // pm_normalviewheight: the eye above the origin of a player who stands
  D3_NORMAL_VIEW_HEIGHT = 68;

  SUnknownStat = 'Unknown stat ''%s'' added to player''s inventory' + #10;

constructor TD3Player.Create(const AWorld: ID3EntityWorld; const AEventCanceller: ID3EventCanceller);
begin
  inherited Create(AWorld, AEventCanceller);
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
  FJournal.Free;
  FInventory.Free;
  FItemNames.Free;
  inherited Destroy;
end;

class procedure TD3Player.SpawnClass(const AInstance: TD3Class);
var
  LPlayer: TD3Player;
begin
  LPlayer := TD3Player(AInstance);
  // idPlayer::RestorePersistantInfo: a player is alive unless its keys say otherwise (idEntity reads 0 by default)
  LPlayer.ChangeHealth(LPlayer.SpawnArgs.GetInt('health', '100'));
  // idInventory::RestoreInventory of the spawn args
  LPlayer.FMaxHealth := LPlayer.SpawnArgs.GetInt('maxhealth', '100');
  LPlayer.FArmor := LPlayer.SpawnArgs.GetInt('armor', '50');
  LPlayer.FMaxArmor := LPlayer.SpawnArgs.GetInt('maxarmor', '100');
  LPlayer.TakeDamage := True;
  LPlayer.BecomeActive(D3_TH_THINK);
  // allow thinking during cinematics
  LPlayer.MakeCinematic;
  // the weapon entity (none if the game has no class idWeapon)
  LPlayer.FWeapons.SetupWeaponEntity;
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
var
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
begin
  // idPlayer::CalculateFirstPersonView, reduced: the eye above the origin, the axis of the view angles (no bob,
  // no kick, no smoothing)
  LOrigin := GetPhysics.GetOrigin;
  LOrigin.Z := LOrigin.Z + D3_NORMAL_VIEW_HEIGHT;
  LAxis := TIdRotationConversions.AnglesToMat(FViewAngles);
  FWeapons.UpdateWeapon(FUsercmd, FOldButtons, LOrigin, LAxis);
end;

procedure TD3Player.Think;
begin
  // latch button actions
  FOldButtons := FUsercmd.Buttons;
  // grab out usercmd
  FUsercmd := FNextUsercmd;
  if Assigned(Game) and Game.IsInCinematic and Game.IsSkippingCinematic then
    Exit;
  EvaluateWeaponControls;
  inherited Think;
  if (not FSpectating) and (Health > 0) and (not IsHidden) then
    TouchTriggers;
  CalculateRenderView;
  if (not FSpectating) and (Health > 0) then
    UpdateWeapon;
end;

procedure TD3Player.Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3;
  const ADamageDefName: AnsiString; const AScale: Single; const ALocation: Integer);
begin
  if Assigned(Game) and Game.IsInCinematic then
    Exit;
  inherited Damage(AInflictor, AAttacker, ADir, ADamageDefName, AScale, ALocation);
end;

procedure TD3Player.EnterCinematic;
begin
  Hide;
  FWeapons.EnterCinematic;
end;

procedure TD3Player.ExitCinematic;
begin
  Show;
  FWeapons.ExitCinematic;
end;

procedure TD3Player.CalculateRenderView;
var
  LCamera: TD3Entity;
begin
  if not Assigned(Game) then
    Exit;
  FRenderView := Default(TD3ViewParms);
  FRenderViewTime := Game.GetTime;
  FHasRenderView := True;
  LCamera := Game.GetCamera;
  if Assigned(LCamera) then
    TD3Camera(LCamera).GetViewParms(FRenderView);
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
  SetOrigin(AOrigin);
  FViewAngles := AAngles;
  FWeapons.ApplyWorldRules;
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
  if FStamina >= D3_MAX_STAMINA then
    Exit(False);
  FStamina := FStamina + TIdCNumbers.Atof(AValue);
  if FStamina > D3_MAX_STAMINA then
    FStamina := D3_MAX_STAMINA;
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
    // idInventory::Give with &idealWeapon: a weapon taken becomes the ideal one
    LIdealWeapon := FWeapons.IdealWeapon;
    Result := FInventory.GiveWeapons(AValue, LIdealWeapon);
    FWeapons.IdealWeapon := LIdealWeapon;
    Exit;
  end;

  WarnUnknownStat(AStatName);
  Result := False;
end;

end.
