{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the hud of the player                     }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp, the hud part of idPlayer:    }
{  the hud and cursor of Spawn, the aim_clear of Init, UpdateHudAmmo,          }
{  UpdateHudStats, UpdateHudWeapon, DrawHUD, UpdateHud (the queue of the       }
{  pickups), UpdateLocation, ShowTip, HideTip, ShowObjective, HideObjective,   }
{  the hud events of GiveObjective, CompleteObjective, GiveVideo, GiveEmail,   }
{  GiveInventoryItem, GiveItem and Give, and of idInventory the queue of the   }
{  pickup names (AddPickupName), the pulses (ammoPulse, weaponPulse,           }
{  armorPulse) and the newWeapon event of Give.                                }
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
unit DelphiDoom.D3Game.PlayerHud;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.HudGui.Intf,
  DelphiDoom.D3Game.HudGuis.Intf, DelphiDoom.D3Game.HudCVars.Intf, DelphiDoom.D3Game.PlayerHud.Types,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   The hud of the local player (<c>idPlayer::hud</c> and <c>cursor</c>) and what the player and its inventory
  ///   keep for it: the queue of the pickups and the pulses. The player gives the numbers the hud shows (health,
  ///   ammo, weapons) at every call; this object only writes them into the state of the gui and sends the named
  ///   events, in the order of the original. Without a gui (no key <c>hud</c>, or a gui that cannot be read) every
  ///   call does nothing to a gui, as in the original with <c>hud == NULL</c>; the pulses and the queue are kept.
  ///   The guis belong to the engine (not owned)
  /// </summary>
  TD3PlayerHud = class
  strict private
    FGuis: ID3HudGuis;
    FCVars: ID3HudCVars;
    FHud: ID3HudGui;
    FCursor: ID3HudGui;
    FHudName: AnsiString;
    FPickups: TList<TD3HudPickupItem>;
    FNextItemPickup: Integer;
    FNextItemNum: Integer;
    FOnePickupTime: Integer;
    FAmmoPulse: Boolean;
    FWeaponPulse: Boolean;
    FArmorPulse: Boolean;
    FHealthPulseShown: Boolean;
    FLastGiveTime: Integer;
    FShownPickups: Integer;
    FEvents: TDictionary<AnsiString, Integer>;
    FCounts: TD3HudDrawCounts;
    procedure NamedEvent(const AEventName: AnsiString);
    function Translate(const AName: AnsiString): AnsiString;
    function ShowHud: Boolean;
  public
    /// <summary>EArgumentNilException when the guis are nil; the cvars may be nil (g_showHud on, others 0)</summary>
    constructor Create(const AGuis: ID3HudGuis; const ACVars: ID3HudCVars);
    destructor Destroy; override;
    /// <summary>
    ///   The guis of idPlayer::Spawn in single player: the key <c>hud</c> (<c>FindGui( hud, true, false, true )</c>)
    ///   and the key <c>cursor</c> (<c>FindGui( cursor, true, false, false )</c>), each activated at the time
    /// </summary>
    procedure Load(const ASpawnArgs: TIdDict; const ATime: Integer);
    /// <summary>The hud event of idPlayer::Init: <c>aim_clear</c></summary>
    procedure ClearAim;
    /// <summary>
    ///   The hud at the end of idPlayer::Spawn, before the world rules of the weapons: <c>itemPickup</c> (the player
    ///   sends <c>soulCubeReady</c> before it for a full soul cube)
    /// </summary>
    procedure SpawnPickup;
    /// <summary>The hud at the very end of idPlayer::Spawn: UpdateHudWeapon, then StateChanged at the time</summary>
    procedure SpawnWeapons(const ASlots: TD3HudWeaponSlots; const ATime: Integer);
    /// <summary>idPlayer::UpdateHudAmmo on the hud; nothing without a hud or a weapon</summary>
    procedure UpdateHudAmmo(const AWeapon: TD3HudWeaponInfo);
    /// <summary>idPlayer::UpdateHudStats on the hud (the pulses are sent once and cleared)</summary>
    procedure UpdateHudStats(const AStats: TD3HudPlayerStats; const AWeapon: TD3HudWeaponInfo;
      const ASlots: TD3HudWeaponSlots);
    /// <summary>idPlayer::UpdateHudWeapon: the weaponN states (0 none, 1 carried, 2 the ideal one)</summary>
    procedure UpdateHudWeapon(const ASlots: TD3HudWeaponSlots; const AFlashWeapon: Boolean = True);
    /// <summary>
    ///   idPlayerView::SingleView and idPlayer::DrawHUD after the scene: the stats, <c>weapicon</c>,
    ///   <c>s_debug</c>, the redraw of the hud at the time and the cursor when the weapon shows the crosshair.
    ///   False (and the reason counted) when the hud is not drawn
    /// </summary>
    function Draw(const AView: TD3HudView; const AStats: TD3HudPlayerStats; const AWeapon: TD3HudWeaponInfo;
      const ASlots: TD3HudWeaponSlots; const ATime: Integer): Boolean;
    /// <summary>
    ///   idPlayer::UpdateHud of the local player: the queue of the pickups (five slots itemtextN, itemiconN,
    ///   itemPickupN), <c>g_showProjectilePct</c>, <c>projectilepct</c> and <c>hudLag</c>
    /// </summary>
    procedure UpdateHud(const ATime, AProjectilesFired, AProjectileHits: Integer);
    /// <summary>
    ///   idPlayer::UpdateLocation: the name of the location entity at the eye, or the text of #str_02911 when there
    ///   is none (AHasLocation false)
    /// </summary>
    procedure UpdateLocation(const AHasLocation: Boolean; const ALocation: AnsiString);
    /// <summary>
    ///   idInventory::AddPickupName: a name (a #str_ id is translated) and an icon queued, unless the last one
    ///   queued has the same name (case-insensitive)
    /// </summary>
    procedure AddPickupName(const AName, AIcon: AnsiString);
    /// <summary>
    ///   The pickup of idPlayer::GiveInventoryItem: name and icon queued (no check of the last one), then
    ///   <c>itemicon</c> and <c>invPickup</c>
    /// </summary>
    procedure GiveInventoryItem(const AName, AIcon: AnsiString);
    /// <summary>The hud part of idPlayer::GiveItem for an item with an inv_weapon key</summary>
    procedure ItemWeaponPulse(const ASlots: TD3HudWeaponSlots);
    /// <summary>The <c>healthPulse</c> event of idPlayer::Give( health )</summary>
    procedure HealthPulse;
    /// <summary>
    ///   True once after UpdateHudStats sent the <c>healthPulse</c> of the health pool (the player then clears its
    ///   healthPulse and starts <c>snd_healthpulse</c>, as the original does there)
    /// </summary>
    function TakeHealthPulseShown: Boolean;
    /// <summary>The soul cube is full: the event <c>soulCubeReady</c></summary>
    procedure SoulCubeReady;
    /// <summary>The soul cube was fired: the event <c>soulCubeNotReady</c></summary>
    procedure SoulCubeNotReady;
    /// <summary>inventory.ammoPulse = true</summary>
    procedure AmmoPulse;
    /// <summary>inventory.armorPulse = true</summary>
    procedure ArmorPulse;
    /// <summary>inventory.weaponPulse = true</summary>
    procedure WeaponPulse;
    /// <summary>
    ///   A weapon of the slot taken by idInventory::Give (with updateHud): <c>newWeapon</c> if more than a second
    ///   passed since the last one, and inventory.weaponPulse = true
    /// </summary>
    procedure WeaponTaken(const ASlot, ATime: Integer);
    /// <summary>idPlayer::ShowTip, the hud part: tip, tiptitle and tipWindowUp</summary>
    procedure ShowTip(const ATitle, AText: AnsiString);
    /// <summary>idPlayer::HideTip, the hud part: tipWindowDown</summary>
    procedure HideTip;
    /// <summary>
    ///   The character of idPlayer::UpdateFocus on the hud: its name in <c>npc</c> and <c>showNPC</c>; an empty name
    ///   and <c>hideNPC</c> when there is no character (<c>AHasCharacter</c> false)
    /// </summary>
    procedure ShowCharacter(const AHasCharacter: Boolean; const ANpcName: AnsiString);
    /// <summary>The talk cursor of idPlayer::UpdateFocus: <c>talkcursor</c> of the cursor gui</summary>
    procedure SetTalkCursor(const AValue: Integer);
    /// <summary>idFuncRadioChatter on the hud: <c>radioChatterUp</c>, or <c>radioChatterDown</c></summary>
    procedure RadioChatter(const AUp: Boolean);
    /// <summary>idPlayer::UpdateAir, a player who goes out (<c>noAir</c>) or comes in (<c>Air</c>)</summary>
    procedure AirChanged(const AAirless: Boolean);
    /// <summary>The end of idPlayer::UpdateAir: <c>player_air</c>, 0 to 100</summary>
    procedure SetAir(const APercent: Integer);
    /// <summary>
    ///   The hud part of idPlayer::GiveObjective: ShowObjective( "newObjective" ) and then the same event again
    /// </summary>
    procedure GiveObjective;
    /// <summary>
    ///   The hud part of idPlayer::CompleteObjective: ShowObjective( "newObjectiveComplete" ) and the same event again
    /// </summary>
    procedure CompleteObjective;
    /// <summary>idPlayer::HideObjective, the hud part: closeObjective</summary>
    procedure HideObjective;
    /// <summary>
    ///   The hud part of idPlayer::GiveVideo: with an item its inv_name and inv_icon queued (no translation, no check
    ///   of the last one), then videoPickup
    /// </summary>
    procedure GiveVideo(const AItemArgs: TIdDict);
    /// <summary>The hud part of idPlayer::GiveEmail: emailPickup</summary>
    procedure GiveEmail;
    /// <summary>
    ///   The hud part of idPlayer::GivePDA after the first frames: <c>pda</c> 1, <c>pda_text</c> (the name with no
    ///   colors), <c>pda_security</c> 1 or 0, then pdaPickup
    /// </summary>
    procedure PdaPickup(const APdaName: AnsiString; const AHasSecurity: Boolean);
    /// <summary>The hud part of idPlayer::GiveSecurity: <c>pda_security</c> 1 and securityPickup</summary>
    procedure GiveSecurity;
    /// <summary>The hud part of idPlayer::TogglePDA when the PDA opens: pdaPickupHide and videoPickupHide</summary>
    procedure HidePdaPickups;
    /// <summary>The <c>location</c> state of the hud (empty without a hud)</summary>
    function Location: AnsiString;
    /// <summary>inventory.pickupItemNames.Num()</summary>
    function PickupCount: Integer;
    /// <summary>
    ///   The part of idInventory::Save that is kept here: nextItemPickup, nextItemNum, onePickupTime, the queue of the
    ///   pickups (icon and name), ammoPulse, weaponPulse, armorPulse and lastGiveTime; then the whole gui of the hud
    ///   (WriteUserInterface( hud ): state, time, cursor and windows)
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c>; the gui gets <c>StateChanged</c> at the time given</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame; const ATime: Integer);
    /// <summary>How many times a named event was sent to the hud (0 if never)</summary>
    function EventCount(const AEventName: AnsiString): Integer;
    /// <summary>The named events sent to the hud, sorted by name</summary>
    function EventNames: TArray<AnsiString>;
    /// <summary>The hud (nil without one)</summary>
    property Hud: ID3HudGui read FHud;
    /// <summary>The cursor (nil without one)</summary>
    property Cursor: ID3HudGui read FCursor;
    /// <summary>The name of the gui of the hud (the key hud); empty without one</summary>
    property HudName: AnsiString read FHudName;
    /// <summary>The pickups shown by UpdateHud</summary>
    property ShownPickups: Integer read FShownPickups;
    /// <summary>The counts of Draw</summary>
    property Counts: TD3HudDrawCounts read FCounts;
  end;

implementation

uses
  System.SysUtils, System.AnsiStrings, DelphiDoom.IdLib.Math.Math, DelphiDoom.IdLib.Text.Strings,
  DelphiDoom.D3Game.GuiSave;

const
  // MAX_WEAPONS of Player.h
  D3_HUD_MAX_WEAPONS = 16;
  // the slots of the pickups of UpdateHud
  D3_HUD_PICKUP_SLOTS = 5;
  D3_HUD_PICKUP_DELAY = 400;
  D3_HUD_PICKUP_RESET = 2000;
  D3_HUD_PERCENT: Double = 100.0;
  // more pickups than a game queues: a count of a damaged file stops before the reads
  D3_HUD_MAX_SAVED_PICKUPS = 4096;
  SSavePickups = 'idPlayer::Restore: invalid number of pickups (%d)';
  // STRTABLE_ID and STRTABLE_ID_LENGTH of Common.h
  SStringTableId = '#str_';
  SNoLocation = '#str_02911';
  SHudKey = 'hud';
  SCursorKey = 'cursor';
  SWeaponDefKey = 'def_weapon%d';
  SWeaponStateKey = 'weapon%d';
  SItemText = 'itemtext%d';
  SItemIcon = 'itemicon%d';
  SItemPickupEvent = 'itemPickup%d';
  SProjectilePct = 'Hit %% %.1f';
  SNoProjectilePct = 'Hit % 0.0';

{ TD3PlayerHud }

constructor TD3PlayerHud.Create(const AGuis: ID3HudGuis; const ACVars: ID3HudCVars);
begin
  inherited Create;
  if not Assigned(AGuis) then
    raise EArgumentNilException.Create('AGuis');
  FGuis := AGuis;
  FCVars := ACVars;
  FPickups := TList<TD3HudPickupItem>.Create;
  FEvents := TDictionary<AnsiString, Integer>.Create;
  // idInventory::Clear
  FNextItemPickup := 0;
  FNextItemNum := 1;
  FOnePickupTime := 0;
  FLastGiveTime := 0;
end;

destructor TD3PlayerHud.Destroy;
begin
  FCursor := nil;
  FHud := nil;
  FEvents.Free;
  FPickups.Free;
  inherited Destroy;
end;

procedure TD3PlayerHud.NamedEvent(const AEventName: AnsiString);
var
  LCount: Integer;
begin
  if not Assigned(FHud) then
    Exit;
  FHud.HandleNamedEvent(AEventName);
  if not FEvents.TryGetValue(AEventName, LCount) then
    LCount := 0;
  FEvents.AddOrSetValue(AEventName, LCount + 1);
end;

function TD3PlayerHud.Translate(const AName: AnsiString): AnsiString;
begin
  // idStr::Cmpn( name, STRTABLE_ID, STRTABLE_ID_LENGTH ): case sensitive
  if Copy(AName, 1, Length(SStringTableId)) = SStringTableId then
    Result := FGuis.GetLanguageString(AName)
  else
    Result := AName;
end;

function TD3PlayerHud.ShowHud: Boolean;
begin
  Result := not Assigned(FCVars) or FCVars.GetShowHud;
end;

procedure TD3PlayerHud.Load(const ASpawnArgs: TIdDict; const ATime: Integer);
var
  LName: AnsiString;
begin
  if ASpawnArgs.GetString(SHudKey, '', LName) then
  begin
    FHud := FGuis.FindGui(LName, False, True);
    if Assigned(FHud) then
      FHudName := LName;
  end;
  if Assigned(FHud) then
    FHud.Activate(True, ATime);
  if ASpawnArgs.GetString(SCursorKey, '', LName) then
    FCursor := FGuis.FindGui(LName, False, False);
  if Assigned(FCursor) then
    FCursor.Activate(True, ATime);
end;

procedure TD3PlayerHud.ClearAim;
begin
  NamedEvent('aim_clear');
end;

procedure TD3PlayerHud.SpawnPickup;
begin
  NamedEvent('itemPickup');
end;

procedure TD3PlayerHud.SpawnWeapons(const ASlots: TD3HudWeaponSlots; const ATime: Integer);
begin
  if not Assigned(FHud) then
    Exit;
  UpdateHudWeapon(ASlots);
  FHud.StateChanged(ATime);
end;

procedure TD3PlayerHud.UpdateHudAmmo(const AWeapon: TD3HudWeaponInfo);
var
  LInClip, LAmmoAmount: Integer;
begin
  if not Assigned(FHud) or not AWeapon.Present then
    Exit;
  LInClip := AWeapon.AmmoInClip;
  LAmmoAmount := AWeapon.AmmoAvailable;
  if (LAmmoAmount < 0) or not AWeapon.Ready then
  begin
    // show infinite ammo
    FHud.SetStateString('player_ammo', '');
    FHud.SetStateString('player_totalammo', '');
  end
  else
  begin
    // show remaining ammo
    FHud.SetStateString('player_totalammo', AnsiString(IntToStr(LAmmoAmount - LInClip)));
    if AWeapon.ClipSize <> 0 then
    begin
      // how much in the current clip
      FHud.SetStateString('player_ammo', AnsiString(IntToStr(LInClip)));
      FHud.SetStateString('player_clips', AnsiString(IntToStr(LAmmoAmount div AWeapon.ClipSize)));
    end
    else
    begin
      FHud.SetStateString('player_ammo', '--');
      FHud.SetStateString('player_clips', '--');
    end;
    FHud.SetStateString('player_allammo', AnsiString(Format('%d/%d', [LInClip, LAmmoAmount - LInClip])));
  end;
  FHud.SetStateBool('player_ammo_empty', LAmmoAmount = 0);
  FHud.SetStateBool('player_clip_empty', (AWeapon.ClipSize <> 0) and (LInClip = 0));
  FHud.SetStateBool('player_clip_low', (AWeapon.ClipSize <> 0) and (LInClip <= AWeapon.LowAmmo));
  NamedEvent('updateAmmo');
end;

procedure TD3PlayerHud.UpdateHudStats(const AStats: TD3HudPlayerStats; const AWeapon: TD3HudWeaponInfo;
  const ASlots: TD3HudWeaponSlots);
var
  LStaminaPercentage: Integer;
  LQuotient: Double;
  LPercentage: Single;
begin
  if not Assigned(FHud) then
    Exit;
  if AStats.MaxStamina = 0 then
    // stamina disabled, so show full stamina bar
    LStaminaPercentage := 100
  else
  begin
    // the same rounding at 32 and 64 bit: the product and the quotient in Double, then idMath::FtoiFast, which takes
    // a float
    LQuotient := D3_HUD_PERCENT;
    LQuotient := LQuotient * AStats.Stamina;
    LQuotient := LQuotient / AStats.MaxStamina;
    LPercentage := LQuotient;
    LStaminaPercentage := TIdMath.FtoiFast(LPercentage);
  end;

  FHud.SetStateInt('player_health', AStats.Health);
  FHud.SetStateInt('player_stamina', LStaminaPercentage);
  FHud.SetStateInt('player_armor', AStats.Armor);
  FHud.SetStateInt('player_hr', AStats.HeartRate);
  if AStats.MaxStamina = 0 then
    FHud.SetStateInt('player_nostamina', 1)
  else
    FHud.SetStateInt('player_nostamina', 0);

  NamedEvent('updateArmorHealthAir');

  // healthPulse (the health pool); the player starts snd_healthpulse when it reads HealthPulseShown. healthTake of
  // nightmare is not ported: never set
  if AStats.HealthPulse then
  begin
    NamedEvent('healthPulse');
    FHealthPulseShown := True;
  end;
  if FAmmoPulse then
  begin
    NamedEvent('ammoPulse');
    FAmmoPulse := False;
  end;
  if FWeaponPulse then
  begin
    // We need to update the weapon hud manually, but not the armor/ammo/health because they are updated every frame
    // no matter what
    UpdateHudWeapon(ASlots);
    NamedEvent('weaponPulse');
    FWeaponPulse := False;
  end;
  if FArmorPulse then
  begin
    NamedEvent('armorPulse');
    FArmorPulse := False;
  end;

  UpdateHudAmmo(AWeapon);
end;

procedure TD3PlayerHud.UpdateHudWeapon(const ASlots: TD3HudWeaponSlots; const AFlashWeapon: Boolean);
var
  LSlot, LState: Integer;
begin
  // the hud of a followed client (spectator of the multiplayer) is not ported
  if not Assigned(FHud) then
    Exit;
  for LSlot := 0 to D3_HUD_MAX_WEAPONS - 1 do
  begin
    LState := 0;
    if (ASlots.Weapons and (1 shl LSlot)) <> 0 then
    begin
      if Assigned(ASlots.SpawnArgs) and
        (ASlots.SpawnArgs.GetString(AnsiString(Format(SWeaponDefKey, [LSlot]))) <> '') then
        Inc(LState);
      if ASlots.IdealWeapon = LSlot then
        Inc(LState);
    end;
    FHud.SetStateInt(AnsiString(Format(SWeaponStateKey, [LSlot])), LState);
  end;
  if AFlashWeapon then
    NamedEvent('weaponChange');
end;

function TD3PlayerHud.Draw(const AView: TD3HudView; const AStats: TD3HudPlayerStats;
  const AWeapon: TD3HudWeaponInfo; const ASlots: TD3HudWeaponSlots; const ATime: Integer): Boolean;
var
  LSkip: TD3HudSkip;
begin
  Result := False;
  if not Assigned(FHud) then
    Exit;
  // idPlayerView::SingleView: a spectator sees no hud; then the returns of DrawHUD
  if AView.Spectating then
    LSkip := hsSpectating
  else if not AWeapon.Present then
    LSkip := hsNoWeapon
  else if AView.Influence then
    LSkip := hsInfluence
  else if AView.Camera then
    LSkip := hsCamera
  else if not ShowHud then
    LSkip := hsHidden
  else
    LSkip := hsNone;
  if LSkip <> hsNone then
  begin
    Inc(FCounts.Skipped[LSkip]);
    Exit;
  end;

  UpdateHudStats(AStats, AWeapon, ASlots);
  FHud.SetStateString('weapicon', AWeapon.Icon);
  // FIXME: this is temp to allow the sound meter to show up in the hud
  if Assigned(FCVars) then
    FHud.SetStateInt('s_debug', FCVars.GetShowLevelMeter)
  else
    FHud.SetStateInt('s_debug', 0);
  // idWeapon::UpdateGUI (the gui on the model of the weapon) is not ported
  FHud.Redraw(ATime);
  Inc(FCounts.Drawn);
  // weapon targeting crosshair (the player gives no crosshair while it looks at a gui: GuiActive)
  if Assigned(FCursor) and AWeapon.ShowCrosshair then
  begin
    FCursor.Redraw(ATime);
    Inc(FCounts.CursorDrawn);
  end;
  Result := True;
end;

procedure TD3PlayerHud.UpdateHud(const ATime, AProjectilesFired, AProjectileHits: Integer);
var
  LCount, LIndex: Integer;
  LItem: TD3HudPickupItem;
  LShowPct: Integer;
  LRatio: Single;
begin
  if not Assigned(FHud) then
    Exit;
  LCount := FPickups.Count;
  if (LCount > 0) and (ATime > FNextItemPickup) then
  begin
    if (FNextItemPickup <> 0) and (ATime - FNextItemPickup > D3_HUD_PICKUP_RESET) then
      FNextItemNum := 1;
    // the defect of the original: "i < 5, i < c" is the comma operator, the loop goes on while i < c (all the queue)
    for LIndex := 0 to LCount - 1 do
    begin
      LItem := FPickups[0];
      FHud.SetStateString(AnsiString(Format(SItemText, [FNextItemNum])), LItem.Name);
      FHud.SetStateString(AnsiString(Format(SItemIcon, [FNextItemNum])), LItem.Icon);
      NamedEvent(AnsiString(Format(SItemPickupEvent, [FNextItemNum])));
      Inc(FNextItemNum);
      FPickups.Delete(0);
      Inc(FShownPickups);
      // the defect of the original: nextItemNum was just incremented, it is never 1 here (onePickupTime stays)
      if FNextItemNum = 1 then
        FOnePickupTime := ATime
      else if FNextItemNum > D3_HUD_PICKUP_SLOTS then
      begin
        FNextItemNum := 1;
        FNextItemPickup := FOnePickupTime + D3_HUD_PICKUP_RESET;
      end
      else
        FNextItemPickup := ATime + D3_HUD_PICKUP_DELAY;
    end;
  end;

  // the aim of the team deathmatch is not ported
  if Assigned(FCVars) then
    LShowPct := FCVars.GetShowProjectilePct
  else
    LShowPct := 0;
  FHud.SetStateInt('g_showProjectilePct', LShowPct);
  if AProjectilesFired <> 0 then
  begin
    // ( (float) numProjectileHits / numProjectilesFired ) * 100 in floats
    LRatio := AProjectileHits / AProjectilesFired;
    LRatio := LRatio * 100;
    FHud.SetStateString('projectilepct', AnsiString(Format(SProjectilePct, [LRatio], TFormatSettings.Invariant)));
  end
  else
    FHud.SetStateString('projectilepct', SNoProjectilePct);
  // single player: never lagged
  FHud.SetStateString('hudLag', '0');
end;

procedure TD3PlayerHud.UpdateLocation(const AHasLocation: Boolean; const ALocation: AnsiString);
begin
  if not Assigned(FHud) then
    Exit;
  if AHasLocation then
    FHud.SetStateString('location', ALocation)
  else
    FHud.SetStateString('location', FGuis.GetLanguageString(SNoLocation));
end;

procedure TD3PlayerHud.AddPickupName(const AName, AIcon: AnsiString);
var
  LItem: TD3HudPickupItem;
begin
  if (FPickups.Count = 0) or (System.AnsiStrings.CompareText(FPickups[FPickups.Count - 1].Name, AName) <> 0) then
  begin
    LItem.Name := Translate(AName);
    LItem.Icon := AIcon;
    FPickups.Add(LItem);
  end;
end;

procedure TD3PlayerHud.GiveInventoryItem(const AName, AIcon: AnsiString);
var
  LItem: TD3HudPickupItem;
begin
  LItem.Name := Translate(AName);
  LItem.Icon := AIcon;
  FPickups.Add(LItem);
  if Assigned(FHud) then
  begin
    FHud.SetStateString('itemicon', LItem.Icon);
    NamedEvent('invPickup');
  end;
end;

procedure TD3PlayerHud.ItemWeaponPulse(const ASlots: TD3HudWeaponSlots);
begin
  if not Assigned(FHud) then
    Exit;
  UpdateHudWeapon(ASlots, False);
  NamedEvent('weaponPulse');
end;

procedure TD3PlayerHud.HealthPulse;
begin
  NamedEvent('healthPulse');
end;

function TD3PlayerHud.TakeHealthPulseShown: Boolean;
begin
  Result := FHealthPulseShown;
  FHealthPulseShown := False;
end;

procedure TD3PlayerHud.SoulCubeReady;
begin
  NamedEvent('soulCubeReady');
end;

procedure TD3PlayerHud.SoulCubeNotReady;
begin
  NamedEvent('soulCubeNotReady');
end;

procedure TD3PlayerHud.AmmoPulse;
begin
  FAmmoPulse := True;
end;

procedure TD3PlayerHud.ArmorPulse;
begin
  FArmorPulse := True;
end;

procedure TD3PlayerHud.WeaponPulse;
begin
  FWeaponPulse := True;
end;

procedure TD3PlayerHud.WeaponTaken(const ASlot, ATime: Integer);
begin
  if Assigned(FHud) and (FLastGiveTime + 1000 < ATime) then
  begin
    FHud.SetStateInt('newWeapon', ASlot);
    NamedEvent('newWeapon');
    FLastGiveTime := ATime;
  end;
  WeaponPulse;
end;

procedure TD3PlayerHud.ShowTip(const ATitle, AText: AnsiString);
begin
  if not Assigned(FHud) then
    Exit;
  FHud.SetStateString('tip', AText);
  FHud.SetStateString('tiptitle', ATitle);
  NamedEvent('tipWindowUp');
end;

procedure TD3PlayerHud.HideTip;
begin
  NamedEvent('tipWindowDown');
end;

procedure TD3PlayerHud.ShowCharacter(const AHasCharacter: Boolean; const ANpcName: AnsiString);
begin
  if not Assigned(FHud) then
    Exit;
  if AHasCharacter then
  begin
    FHud.SetStateString('npc', ANpcName);
    NamedEvent('showNPC');
  end
  else
  begin
    FHud.SetStateString('npc', '');
    NamedEvent('hideNPC');
  end;
end;

procedure TD3PlayerHud.SetTalkCursor(const AValue: Integer);
begin
  if Assigned(FCursor) then
    FCursor.SetStateInt('talkcursor', AValue);
end;

procedure TD3PlayerHud.RadioChatter(const AUp: Boolean);
begin
  if AUp then
    NamedEvent('radioChatterUp')
  else
    NamedEvent('radioChatterDown');
end;

procedure TD3PlayerHud.AirChanged(const AAirless: Boolean);
begin
  if AAirless then
    NamedEvent('noAir')
  else
    NamedEvent('Air');
end;

procedure TD3PlayerHud.SetAir(const APercent: Integer);
begin
  if Assigned(FHud) then
    FHud.SetStateInt('player_air', APercent);
end;

procedure TD3PlayerHud.GiveObjective;
begin
  NamedEvent('newObjective');
  NamedEvent('newObjective');
end;

procedure TD3PlayerHud.CompleteObjective;
begin
  NamedEvent('newObjectiveComplete');
  NamedEvent('newObjectiveComplete');
end;

procedure TD3PlayerHud.HideObjective;
begin
  NamedEvent('closeObjective');
end;

procedure TD3PlayerHud.GiveVideo(const AItemArgs: TIdDict);
var
  LItem: TD3HudPickupItem;
begin
  if Assigned(AItemArgs) then
  begin
    LItem.Name := AItemArgs.GetString('inv_name');
    LItem.Icon := AItemArgs.GetString('inv_icon');
    FPickups.Add(LItem);
  end;
  NamedEvent('videoPickup');
end;

procedure TD3PlayerHud.GiveEmail;
begin
  NamedEvent('emailPickup');
end;

procedure TD3PlayerHud.PdaPickup(const APdaName: AnsiString; const AHasSecurity: Boolean);
begin
  if not Assigned(FHud) then
    Exit;
  FHud.SetStateString('pda', '1');
  FHud.SetStateString('pda_text', TIdStrings.RemoveColors(APdaName));
  if AHasSecurity then
    FHud.SetStateString('pda_security', '1')
  else
    FHud.SetStateString('pda_security', '0');
  NamedEvent('pdaPickup');
end;

procedure TD3PlayerHud.GiveSecurity;
begin
  if not Assigned(FHud) then
    Exit;
  FHud.SetStateString('pda_security', '1');
  NamedEvent('securityPickup');
end;

procedure TD3PlayerHud.HidePdaPickups;
begin
  NamedEvent('pdaPickupHide');
  NamedEvent('videoPickupHide');
end;

function TD3PlayerHud.Location: AnsiString;
begin
  Result := '';
  if Assigned(FHud) then
    Result := FHud.GetStateString('location');
end;

function TD3PlayerHud.PickupCount: Integer;
begin
  Result := FPickups.Count;
end;

procedure TD3PlayerHud.SaveTo(const ASave: ID3SaveGame);
var
  LItem: TD3HudPickupItem;
begin
  ASave.WriteInt(FNextItemPickup);
  ASave.WriteInt(FNextItemNum);
  ASave.WriteInt(FOnePickupTime);
  ASave.WriteInt(FPickups.Count);
  for LItem in FPickups do
  begin
    ASave.WriteString(LItem.Icon);
    ASave.WriteString(LItem.Name);
  end;
  ASave.WriteBool(FAmmoPulse);
  ASave.WriteBool(FWeaponPulse);
  ASave.WriteBool(FArmorPulse);
  ASave.WriteInt(FLastGiveTime);
  // idPlayer::Save: WriteUserInterface( hud, false ), the whole gui (a frame does not write every key again: the
  // weaponN states change only with the weapon, player_clips not with infinite ammo)
  TD3GuiSave.WriteUserInterface(ASave, FHud, FHudName, False);
end;

procedure TD3PlayerHud.RestoreFrom(const ARestore: ID3RestoreGame; const ATime: Integer);
var
  LCount: Integer;
  LIndex: Integer;
  LItem: TD3HudPickupItem;
begin
  FNextItemPickup := ARestore.ReadInt;
  FNextItemNum := ARestore.ReadInt;
  FOnePickupTime := ARestore.ReadInt;
  LCount := ARestore.ReadInt;
  if (LCount < 0) or (LCount > D3_HUD_MAX_SAVED_PICKUPS) then
    ARestore.Error(AnsiString(Format(SSavePickups, [LCount])));
  FPickups.Clear;
  for LIndex := 1 to LCount do
  begin
    LItem.Icon := ARestore.ReadString;
    LItem.Name := ARestore.ReadString;
    FPickups.Add(LItem);
  end;
  FAmmoPulse := ARestore.ReadBool;
  FWeaponPulse := ARestore.ReadBool;
  FArmorPulse := ARestore.ReadBool;
  FLastGiveTime := ARestore.ReadInt;
  // ReadUserInterface( hud ): the gui of the save over the one of the player spawned again
  TD3GuiSave.ReadUserInterface(ARestore, FHud, ATime);
end;

function TD3PlayerHud.EventCount(const AEventName: AnsiString): Integer;
begin
  if not FEvents.TryGetValue(AEventName, Result) then
    Result := 0;
end;

function TD3PlayerHud.EventNames: TArray<AnsiString>;
begin
  Result := FEvents.Keys.ToArray;
  TArray.Sort<AnsiString>(Result);
end;

end.
