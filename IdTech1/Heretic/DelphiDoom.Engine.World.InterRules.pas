{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Heretic for items and damage (p_inter)    }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.World.InterRules;

{$I Doom32.inc}

interface

uses
  doomdef,
  h_strings,
  sounddata,
  m_rnd,
  i_system,
  am_map,
  p_local,
  p_mobj_h,
  s_sound,
  d_player;

const
// a weapon is found with two clip loads,
// a big item has five clip loads
  maxammo: array[0..Ord(NUMAMMO) - 1] of integer = (
    100,  // gold wand
     50,  // crossbow
    200,  // blaster
    200,  // skull rod
     20,  // phoenix rod
    150   // mace
  );

  GetWeaponAmmo: array[0..Ord(NUMWEAPONS) - 1] of integer = (
      0,  // staff
     25,  // gold wand
     10,  // crossbow
     30,  // blaster
     50,  // skull rod
      2,  // phoenix rod
     50,  // mace
      0,  // gauntlets
      0   // beak
  );

  GetAmmoChange: array[0..5] of weapontype_t = (
    wp_goldwand,
    wp_crossbow,
    wp_blaster,
    wp_skullrod,
    wp_phoenixrod,
    wp_mace
  );

  WeaponValue: array[0..8] of integer = (
    1,    // staff
    3,    // goldwand
    4,    // crossbow
    5,    // blaster
    6,    // skullrod
    7,    // phoenixrod
    8,    // mace
    2,    // gauntlets
    0     // beak
  );

type
  /// <summary>
  ///   What Heretic does in the item and damage code of p_inter (issue #185, step 2f-2). The routines that
  ///   are the same in the games are in IdTech1\Base\p_inter.pas; the ones that only this game has stay here
  /// </summary>
  /// <remarks>
  ///   Class of static methods, chosen by the project: no virtual call, no interface
  /// </remarks>
  TInterGameRules = class sealed
  public
    const
      /// <summary>P_GiveArmor accepts a negative armor type, that is given only to a player with no armor (Strife)</summary>
      AllowsNegativeArmor = False;
      /// <summary>P_GiveBody is the method GiveBody of the rules (Strife: the stamina and the medic of the Front)</summary>
      OwnsGiveBody = False;
      /// <summary>A dropped thing scatters on the floor with a random momentum from this engine version on (P_SpawnDroppedMobj)</summary>
      DroppedScatterVersion = VERSION207;
      /// <summary>The dice of the damage of a charging Maulotaur (P_MinotaurSlam)</summary>
      MinotaurSlamDice = 6;

    /// <summary>The player touches a special thing (pickup); the body of P_TouchSpecialThing</summary>
    class procedure TouchSpecialThing(ASpecial: Pmobj_t; AToucher: Pmobj_t); static;
    /// <summary>Damages both enemies and players; the body of P_DamageMobj</summary>
    class procedure DamageMobj(ATarget, AInflictor, ASource: Pmobj_t; ADamage: integer); static;
    /// <summary>What a pickup does when it comes back, before it is drawn again (the mace of Heretic goes to a new place)</summary>
    class procedure RepositionSpecial(AThing: Pmobj_t); static;
    /// <summary>The highest health a player can be given by P_GiveBody</summary>
    class function MaxPlayerHealth(APlayer: Pplayer_t): integer; static;
    /// <summary>The game is in the compatibility mode: the dropped things do not fall</summary>
    class function NeedsCompatibility: boolean; static;
    /// <summary>The body of P_GiveBody when OwnsGiveBody</summary>
    class function GiveBody(APlayer: Pplayer_t; ANum: integer): boolean; static;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TInterRoutines = class sealed
  public
    const
      p_maxhealth: integer = 200;
      p_maxchickenhealth: integer = 30;
      p_soulspherehealth: integer = 100;
      p_megaspherehealth: integer = 200;
      p_medikithealth: integer = 25;
      p_stimpackhealth: integer = 10;
      p_bonushealth: integer = 1;
      p_maxarmor: integer = 200;
      p_greenarmorclass: integer = 1;
      p_bluearmorclass: integer = 2;
      p_maxartifacts: integer = 16;
  public
    //==============================================================================
    //
    // P_GivePower
    //
    //==============================================================================
    /// <summary>
    ///   Gives a power-up to the player for its Heretic duration; invulnerability is refused while the player still has
    ///   more than BLINKTHRESHOLD tics left.
    /// </summary>
    class function P_GivePower(APlayer: Pplayer_t; APower: integer): boolean; static;

    //==============================================================================
    //
    // P_SetMessage
    //
    //==============================================================================
    /// <summary>
    ///   Sets the player's on-screen message unless messages are off or an ultimate message is showing; an ultimate
    ///   message locks out later ones.
    /// </summary>
    class procedure P_SetMessage(APlayer: Pplayer_t; const AMsg: string; AUltmsg: boolean = false); static;

    //==============================================================================
    //
    // P_GiveArtifact
    //
    //==============================================================================
    /// <summary>
    ///   Adds an artifact to the player's inventory, creating a new slot or increasing the count, and handles removal
    ///   of the pickup thing.
    /// </summary>
    class function P_GiveArtifact(APlayer: Pplayer_t; AArti: artitype_t; AMo: Pmobj_t): boolean; static;
  end;


implementation

uses
  c_cmds,
  d_delphi,
  info_h,
  info,
  m_fixed,
  m_menu,
  g_game,
  p_friends,
  p_common,
  p_mobj,
  p_obituaries,
  p_3dfloors,
  p_pspr,
  DelphiDoom.Engine.World.PspriteRules,
  p_pspr_h,
  p_tick,
  p_user,
  DelphiDoom.Engine.World.UserRules,
  DelphiDoom.Engine.World.PlayerArtifacts,
  DelphiDoom.Engine.World.SpecialRespawn,
  DelphiDoom.Engine.World.MinotaurSlam,
  p_enemy,
  DelphiDoom.Engine.World.EnemyRules,
  ps_main, // JVAL: Script Events
  r_defs,
  r_main,
  sb_bar,
  udmf_spec,
  tables,
  p_inter,
  DelphiDoom.Engine.World.PickupGivers;

const
  BONUSADD = 6;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TInterLocalRoutines = class sealed
  public
    class var
      ultimatemsg: boolean;
  public
    class function P_GiveAmmo(APlayer: Pplayer_t; AAmmo: ammotype_t; ANum: integer): boolean; static;
    class function P_GiveWeapon(APlayer: Pplayer_t; AWeapon: weapontype_t): boolean; static;
    class procedure P_GiveKey(APlayer: Pplayer_t; AKey: keytype_t); static;
    class procedure P_SetDormantArtifact(AArti: Pmobj_t); static;
    class procedure P_TouchWhirlwind(ATarget: Pmobj_t); static;
    class function P_ChickenMorphPlayer(APlayer: Pplayer_t): boolean; static;
    class function P_ChickenMorph(AActor: Pmobj_t): boolean; static;
    class function P_AutoUseChaosDevice(APlayer: Pplayer_t): boolean; static;
    class procedure P_KillMobj(ASource: Pmobj_t; ATarget: Pmobj_t); static;
  end;

//==============================================================================
//
// GET STUFF
//
// P_GiveAmmo
// Num is the number of clip loads,
// not the individual count (0= 1/2 clip).
// Returns false if the ammo can't be picked up at all
//
//==============================================================================
class function TInterLocalRoutines.P_GiveAmmo(APlayer: Pplayer_t; AAmmo: ammotype_t; ANum: integer): boolean;
var
  LOldammo: integer;
begin
  if AAmmo = am_noammo then
  begin
    result := false;
    exit;
  end;

  if (Ord(AAmmo) < 0) or (Ord(AAmmo) > Ord(NUMAMMO)) then
    I_Error('P_GiveAmmo(): bad type %d', [Ord(AAmmo)]);

  if APlayer.ammo[Ord(AAmmo)] = APlayer.maxammo[Ord(AAmmo)] then
  begin
    result := false;
    exit;
  end;

  if (TGameSession.GameSkill = sk_baby) or (TGameSession.GameSkill = sk_nightmare) then
  begin
    // extra ammo in baby mode and nightmare mode
    ANum := ANum  + ANum div 2
  end;

  LOldammo := APlayer.ammo[Ord(AAmmo)];
  APlayer.ammo[Ord(AAmmo)] := APlayer.ammo[Ord(AAmmo)] + ANum;

  if APlayer.ammo[Ord(AAmmo)] > APlayer.maxammo[Ord(AAmmo)] then
    APlayer.ammo[Ord(AAmmo)] := APlayer.maxammo[Ord(AAmmo)];

  // If non zero ammo,
  // don't change up weapons,
  // player was lower on purpose.
  if LOldammo <> 0 then
  begin
    result := true;
    exit;
  end;

  // We were down to zero,
  // so select a new weapon.
  // Preferences are not user selectable.
  if (APlayer.readyweapon = wp_staff) or
     (APlayer.readyweapon = wp_gauntlets) then
    if APlayer.weaponowned[Ord(GetAmmoChange[Ord(AAmmo)])] <> 0 then
      APlayer.pendingweapon := GetAmmoChange[Ord(AAmmo)];

  result := true;
end;

//==============================================================================
//
// P_GiveWeapon
// The weapon name may have a MF_DROPPED flag ored in.
//
//==============================================================================
class function TInterLocalRoutines.P_GiveWeapon(APlayer: Pplayer_t; AWeapon: weapontype_t): boolean;
var
  LGaveammo: boolean;
  LGaveweapon: boolean;
  LAmmo: ammotype_t;
begin
  LAmmo := TPspriteHState.wpnlev1info[Ord(AWeapon)].ammo;
  if TGameSession.NetGame and (TGameSession.DeathMatch <> 2) then
  begin
  // leave placed weapons forever on net games
    if APlayer.weaponowned[Ord(AWeapon)] <> 0 then
    begin
      result := false;
      exit;
    end;

    APlayer.bonuscount := APlayer.bonuscount + BONUSADD;
    APlayer.weaponowned[Ord(AWeapon)] := 1;

    P_GiveAmmo(APlayer, LAmmo, Ord(GetWeaponAmmo[Ord(AWeapon)]));
    APlayer.pendingweapon := AWeapon;

    if (APlayer = @TGameSession.Players[TGameSession.ConsolePlayer]) then
      TSoundRoutines.S_StartSound(nil, Ord(sfx_wpnup));
    result := false;
    exit;
  end;

  if LAmmo <> am_noammo then
  begin
  // give one clip with a dropped weapon,
  // two clips with a found weapon
    LGaveammo := P_GiveAmmo(APlayer, LAmmo, GetWeaponAmmo[Ord(AWeapon)])
  end
  else
    LGaveammo := false;

  if APlayer.weaponowned[Ord(AWeapon)] <> 0 then
    LGaveweapon := false
  else
  begin
    LGaveweapon := true;
    APlayer.weaponowned[Ord(AWeapon)] := 1;
    // Only switch to more powerful weapons
    if WeaponValue[Ord(AWeapon)] > WeaponValue[Ord(APlayer.readyweapon)] then
      APlayer.pendingweapon := AWeapon;
  end;

  result := LGaveweapon or LGaveammo;
end;

//==============================================================================
// P_GiveKey
//
// P_GiveCard
//
//==============================================================================
class procedure TInterLocalRoutines.P_GiveKey(APlayer: Pplayer_t; AKey: keytype_t);
begin
  if APlayer.keys[Ord(AKey)] then
    exit;

  if APlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
    TStatusBarRoutines.playerkeys := TStatusBarRoutines.playerkeys or TDelphiRoutines._SHL(1, Ord(AKey));

  APlayer.bonuscount := BONUSADD;
  APlayer.keys[Ord(AKey)] := true;
end;

//==============================================================================
//
// P_GivePower
//
//==============================================================================
class function TInterRoutines.P_GivePower(APlayer: Pplayer_t; APower: integer): boolean;
begin
  if APower = Ord(pw_invulnerability) then
  begin
    if APlayer.powers[APower] > BLINKTHRESHOLD then
    begin // Already have it
      result := false;
      exit;
    end;
    APlayer.powers[APower] := INVULNTICS;
    result := true;
    exit;
  end;

  if APower = Ord(pw_weaponlevel2) then
  begin
    if APlayer.powers[APower] > BLINKTHRESHOLD then
    begin // Already have it
      result := false;
      exit;
    end;
    APlayer.powers[APower] := WPNLEV2TICS;
    result := true;
    exit;
  end;

  if APower = Ord(pw_invisibility) then
  begin
    if APlayer.powers[APower] > BLINKTHRESHOLD then
    begin // Already have it
      result := false;
      exit;
    end;
    APlayer.powers[APower] := INVISTICS;
    APlayer.mo.flags := APlayer.mo.flags or MF_SHADOW;
    result := true;
    exit;
  end;

  if APower = Ord(pw_flight) then
  begin
    if APlayer.powers[APower] > BLINKTHRESHOLD then
    begin // Already have it
      result := false;
      exit;
    end;
    APlayer.powers[APower] := FLIGHTTICS;
    APlayer.mo.flags2 := APlayer.mo.flags2 or MF2_FLY;
    APlayer.mo.flags := APlayer.mo.flags or MF_NOGRAVITY;
    if APlayer.mo.z <= APlayer.mo.floorz then
      APlayer.flyheight := 10; // thrust the player in the air a bit
    result := true;
    exit;
  end;

  if APower = Ord(pw_infrared) then
  begin
    if APlayer.powers[APower] > BLINKTHRESHOLD then
    begin // Already have it
      result := false;
      exit;
    end;
    APlayer.powers[APower] := INFRATICS;
    result := true;
    exit;
  end;

  if APlayer.powers[APower] <> 0 then
    result := false // already got it
  else
  begin
    APlayer.powers[APower] := 1;
    result := true;
  end;
end;

//---------------------------------------------------------------------------
//
// FUNC P_GiveArtifact
//
// Returns true if artifact accepted.
//
//---------------------------------------------------------------------------
//
//==============================================================================
class function TInterRoutines.P_GiveArtifact(APlayer: Pplayer_t; AArti: artitype_t; AMo: Pmobj_t): boolean;
var
  LI: integer;
begin

  LI := 0;
  while (APlayer.inventory[LI]._type <> Ord(AArti)) and (LI < APlayer.inventorySlotNum) do
    inc(LI);

  if LI = APlayer.inventorySlotNum then
  begin
    APlayer.inventory[LI].count := 1;
    APlayer.inventory[LI]._type := Ord(AArti);
    inc(APlayer.inventorySlotNum);
  end
  else
  begin
    if APlayer.inventory[LI].count >= TInterRoutines.p_maxartifacts then
    begin // Player already has 16 of this item
      result := false;
      exit;
    end;
    inc(APlayer.inventory[LI].count);
  end;

  if APlayer.artifactCount = 0 then
    APlayer.readyArtifact := AArti;

  inc(APlayer.artifactCount);
  if (Assigned(AMo)) and (AMo.flags and MF_COUNTITEM <> 0) then
    inc(APlayer.itemcount);

  result := true;
end;

//---------------------------------------------------------------------------
//
// PROC P_SetDormantArtifact
//
// Removes the MF_SPECIAL flag, and initiates the artifact pickup
// animation.
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure TInterLocalRoutines.P_SetDormantArtifact(AArti: Pmobj_t);
begin
  AArti.flags := AArti.flags and not MF_SPECIAL;

  if (TGameSession.DeathMatch <> 0) and (AArti._type <> Ord(MT_ARTIINVULNERABILITY)) and (AArti._type <> Ord(MT_ARTIINVISIBILITY)) then
    TMobjBaseRoutines.P_SetMobjState(AArti, S_DORMANTARTI1)
  else // Don't respawn
    TMobjBaseRoutines.P_SetMobjState(AArti, S_DEADARTI1);

  TSoundRoutines.S_StartSound(AArti, Ord(sfx_artiup));
end;

//---------------------------------------------------------------------------
//
// FUNC P_TouchWhirlwind
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure TInterLocalRoutines.P_TouchWhirlwind(ATarget: Pmobj_t);
var
  LRandVal: integer;
begin
  ATarget.angle := ATarget.angle + Cardinal((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $100000);
  ATarget.momx := ATarget.momx + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
  ATarget.momy := ATarget.momy + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
  if (TTickState.LevelTime and 16 <> 0) and (ATarget.flags2 and MF2_BOSS = 0) then
  begin
    LRandVal := TEngineRandomRoutines.P_Random;
    if LRandVal > 160 then
      LRandVal := 160;
    ATarget.momz := ATarget.momz + LRandVal * 1024;
    if ATarget.momz > 12 * FRACUNIT then
      ATarget.momz := 12 * FRACUNIT;
  end;
  if TTickState.LevelTime and 7 = 0 then
    TInteractionRoutines.P_DamageMobj(ATarget, nil, nil, 3);
end;

//---------------------------------------------------------------------------
//
// FUNC P_ChickenMorphPlayer
//
// Returns true if the player gets turned into a chicken.
//
//---------------------------------------------------------------------------
//
//==============================================================================
class function TInterLocalRoutines.P_ChickenMorphPlayer(APlayer: Pplayer_t): boolean;
var
  LPmo: Pmobj_t;
  LFog: Pmobj_t;
  LChicken: Pmobj_t;
  LX, LY, LZ: fixed_t;
  LAngle: angle_t;
  LOldFlags2: integer;
begin
  if APlayer.chickenTics <> 0 then
  begin
    if (APlayer.chickenTics < CHICKENTICS - TICRATE) and
       (APlayer.powers[Ord(pw_weaponlevel2)] = 0) then
    begin // Make a super chicken
      TInterRoutines.P_GivePower(APlayer, Ord(pw_weaponlevel2));
    end;
    result := false;
    exit;
  end;

  if APlayer.powers[Ord(pw_invulnerability)] <> 0 then
  begin // Immune when invulnerable
    result := false;
    exit;
  end;

  LPmo := APlayer.mo;
  LX := LPmo.x;
  LY := LPmo.y;
  LZ := LPmo.z;
  LAngle := LPmo.angle;
  LOldFlags2 := LPmo.flags2;
  TMobjBaseRoutines.P_SetMobjState(LPmo, S_FREETARGMOBJ);
  LFog := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ + TELEFOGHEIGHT, Ord(MT_TFOG));
  TSoundRoutines.S_StartSound(LFog, Ord(sfx_telept));
  LChicken := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_CHICPLAYER));
  LChicken.special1 := Ord(APlayer.readyweapon);
  LChicken.angle := LAngle;
  LChicken.player := APlayer;
  APlayer.health := TInterRoutines.p_maxchickenhealth;
  LChicken.health := TInterRoutines.p_maxchickenhealth;
  APlayer.mo := LChicken;
  APlayer.armorpoints := 0;
  APlayer.armortype := 0;
  APlayer.powers[Ord(pw_invisibility)] := 0;
  APlayer.powers[Ord(pw_weaponlevel2)] := 0;
  if LOldFlags2 and MF2_FLY <> 0 then
    LChicken.flags2 := LChicken.flags2 or MF2_FLY;
  APlayer.chickenTics := CHICKENTICS;
  THereticWeaponActions.P_ActivateBeak(APlayer);
  result := true;
end;

//---------------------------------------------------------------------------
//
// FUNC P_ChickenMorph
//
//---------------------------------------------------------------------------
//
//==============================================================================
class function TInterLocalRoutines.P_ChickenMorph(AActor: Pmobj_t): boolean;
var
  LFog: Pmobj_t;
  LChicken: Pmobj_t;
  LTarget: Pmobj_t;
  LMoType: integer;
  LX, LY, LZ: fixed_t;
  LAngle: angle_t;
  LGhost: integer;
begin
  if Assigned(AActor.player) then
  begin
    result := false;
    exit;
  end;

  LMoType := AActor._type;
  case LMoType of
    Ord(MT_POD),
    Ord(MT_CHICKEN),
    Ord(MT_HEAD),
    Ord(MT_MINOTAUR),
    Ord(MT_SORCERER1),
    Ord(MT_SORCERER2):
      begin
        result := false;
        exit;
      end;
  end;

  LX := AActor.x;
  LY := AActor.y;
  LZ := AActor.z;
  LAngle := AActor.angle;
  LGhost := AActor.flags and MF_SHADOW;
  LTarget := AActor.target;
  TMobjBaseRoutines.P_SetMobjState(AActor, S_FREETARGMOBJ);
  LFog := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ + TELEFOGHEIGHT, Ord(MT_TFOG));
  TSoundRoutines.S_StartSound(LFog, Ord(sfx_telept));
  LChicken := TMobjBaseRoutines.P_SpawnMobj(LX, LY, LZ, Ord(MT_CHICKEN));
  LChicken.special2 := LMoType;
  LChicken.special1 := CHICKENTICS + TEngineRandomRoutines.P_Random;
  LChicken.flags := LChicken.flags or LGhost;
  LChicken.target := LTarget;
  LChicken.angle := LAngle;
  result := true;
end;

//---------------------------------------------------------------------------
//
// FUNC P_AutoUseChaosDevice
//
//---------------------------------------------------------------------------
//
//==============================================================================
class function TInterLocalRoutines.P_AutoUseChaosDevice(APlayer: Pplayer_t): boolean;
var
  LI: integer;
begin
  for LI := 0 to APlayer.inventorySlotNum - 1 do
  begin
    if APlayer.inventory[LI]._type = Ord(arti_teleport) then
    begin
      TUserRoutines.P_PlayerUseArtifact(APlayer, arti_teleport);
      APlayer.health := (APlayer.health + 1) div 2;
      APlayer.mo.health := APlayer.health;
      result := true;
      exit;
    end;
  end;
  result := false;
end;

//==============================================================================
//
// P_TouchSpecialThing
//
//==============================================================================
class procedure TInterGameRules.TouchSpecialThing(ASpecial: Pmobj_t; AToucher: Pmobj_t);
var
  LPlayer: Pplayer_t;
  LI: integer;
  LDelta: fixed_t;
  LSound: integer;
  LRespawn: boolean;
begin
  LDelta := ASpecial.z - AToucher.z;

  if (LDelta > AToucher.height) or (LDelta < - 32 * FRACUNIT) then
  // out of reach
    exit;

  // Dead thing touching.
  // Can happen with a sliding player corpse.
  if AToucher.health <= 0 then
    exit;

  LSound := Ord(sfx_itemup);
  LPlayer := AToucher.player;

  LRespawn := true;
  // Identify by sprite.
  case ASpecial.sprite of
  // armor
    Ord(SPR_PTN1): // Item_HealingPotion
      begin
        if not TInteractionRoutines.P_GiveBody(LPlayer, 10) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_ITEMHEALTH);
      end;

    Ord(SPR_SHLD): // Item_Shield1
      begin
        if not P_GiveArmor(LPlayer, 1) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_ITEMSHIELD1);
      end;

    Ord(SPR_SHD2): // Item_Shield2
      begin
        if not P_GiveArmor(LPlayer, 2) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_ITEMSHIELD2);
      end;

    Ord(SPR_BAGH): // Item_BagOfHolding
      begin
        if not LPlayer.backpack then
        begin
          for LI := 0 to Ord(NUMAMMO) - 1 do
            LPlayer.maxammo[LI] := LPlayer.maxammo[LI] * 2;
          LPlayer.backpack := true;
        end;
        TInterLocalRoutines.P_GiveAmmo(LPlayer, am_goldwand, AMMO_GWND_WIMPY);
        TInterLocalRoutines.P_GiveAmmo(LPlayer, am_blaster, AMMO_BLSR_WIMPY);
        TInterLocalRoutines.P_GiveAmmo(LPlayer, am_crossbow, AMMO_CBOW_WIMPY);
        TInterLocalRoutines.P_GiveAmmo(LPlayer, am_skullrod, AMMO_SKRD_WIMPY);
        TInterLocalRoutines.P_GiveAmmo(LPlayer, am_phoenixrod, AMMO_PHRD_WIMPY);
        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_ITEMBAGOFHOLDING);
      end;

    Ord(SPR_SPMP): // Item_SuperMap
      begin
        if not TInterRoutines.P_GivePower(LPlayer, Ord(pw_allmap)) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_ITEMSUPERMAP);
      end;

    // Keys
    Ord(SPR_BKYY): // Key_Blue
      begin
        if not LPlayer.keys[Ord(key_blue)] then
          TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_GOTBLUEKEY);
        TInterLocalRoutines.P_GiveKey(LPlayer, key_blue);
        if TGameSession.NetGame then
        begin
          if ASpecial.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
            ASpecial.special := 0;
          end;
          exit;
        end;
        LSound := Ord(sfx_keyup);
      end;

    Ord(SPR_CKYY): // Key_Yellow
      begin
        if not LPlayer.keys[Ord(key_yellow)] then
          TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_GOTYELLOWKEY);
        TInterLocalRoutines.P_GiveKey(LPlayer, key_yellow);
        if TGameSession.NetGame then
        begin
          if ASpecial.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
            ASpecial.special := 0;
          end;
          exit;
        end;
        LSound := Ord(sfx_keyup);
      end;

    Ord(SPR_AKYY): // Key_Green
      begin
      if not LPlayer.keys[Ord(key_green)] then
        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_GOTGREENKEY);
        TInterLocalRoutines.P_GiveKey(LPlayer, key_green);
        if TGameSession.NetGame then
        begin
          if ASpecial.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
            ASpecial.special := 0;
          end;
          exit;
        end;
        LSound := Ord(sfx_keyup);
      end;

    // Artifacts
    Ord(SPR_PTN2): // Arti_HealingPotion
      begin
        if TInterRoutines.P_GiveArtifact(LPlayer, arti_health, ASpecial) then
        begin
          TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_ARTIHEALTH);
          if ASpecial.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
            ASpecial.special := 0;
          end;
          TInterLocalRoutines.P_SetDormantArtifact(ASpecial);
        end;
        exit;
      end;

    Ord(SPR_SOAR): // Arti_Fly
      begin
        if TInterRoutines.P_GiveArtifact(LPlayer, arti_fly, ASpecial) then
        begin
          TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_ARTIFLY);
          if ASpecial.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
            ASpecial.special := 0;
          end;
          TInterLocalRoutines.P_SetDormantArtifact(ASpecial);
        end;
        exit;
      end;

    Ord(SPR_INVU): // Arti_Invulnerability
      begin
        if TInterRoutines.P_GiveArtifact(LPlayer, arti_invulnerability, ASpecial) then
        begin
          TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_ARTIINVULNERABILITY);
          if ASpecial.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
            ASpecial.special := 0;
          end;
          TInterLocalRoutines.P_SetDormantArtifact(ASpecial);
        end;
        exit;
      end;

    Ord(SPR_PWBK): // Arti_TomeOfPower
      begin
        if TInterRoutines.P_GiveArtifact(LPlayer, arti_tomeofpower, ASpecial) then
        begin
          TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_ARTITOMEOFPOWER);
          if ASpecial.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
            ASpecial.special := 0;
          end;
          TInterLocalRoutines.P_SetDormantArtifact(ASpecial);
        end;
        exit;
      end;

    Ord(SPR_INVS): // Arti_Invisibility
      begin
        if TInterRoutines.P_GiveArtifact(LPlayer, arti_invisibility, ASpecial) then
        begin
          TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_ARTIINVISIBILITY, false);
          if ASpecial.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
            ASpecial.special := 0;
          end;
          TInterLocalRoutines.P_SetDormantArtifact(ASpecial);
        end;
        exit;
      end;

    Ord(SPR_EGGC): // Arti_Egg
      begin
        if TInterRoutines.P_GiveArtifact(LPlayer, arti_egg, ASpecial) then
        begin
          TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_ARTIEGG, false);
          if ASpecial.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
            ASpecial.special := 0;
          end;
          TInterLocalRoutines.P_SetDormantArtifact(ASpecial);
        end;
        exit;
      end;

    Ord(SPR_SPHL): // Arti_SuperHealth
      begin
        if TInterRoutines.P_GiveArtifact(LPlayer, arti_superhealth, ASpecial) then
        begin
          TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_ARTISUPERHEALTH, false);
          if ASpecial.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
            ASpecial.special := 0;
          end;
          TInterLocalRoutines.P_SetDormantArtifact(ASpecial);
        end;
        exit;
      end;

    Ord(SPR_TRCH): // Arti_Torch
      begin
        if TInterRoutines.P_GiveArtifact(LPlayer, arti_torch, ASpecial) then
        begin
          TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_ARTITORCH);
          if ASpecial.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
            ASpecial.special := 0;
          end;
          TInterLocalRoutines.P_SetDormantArtifact(ASpecial);
        end;
        exit;
      end;

    Ord(SPR_FBMB): // Arti_FireBomb
      begin
        if TInterRoutines.P_GiveArtifact(LPlayer, arti_firebomb, ASpecial) then
        begin
          TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_ARTIFIREBOMB);
          if ASpecial.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
            ASpecial.special := 0;
          end;
          TInterLocalRoutines.P_SetDormantArtifact(ASpecial);
        end;
        exit;
      end;

    Ord(SPR_ATLP): // Arti_Teleport
      begin
        if TInterRoutines.P_GiveArtifact(LPlayer, arti_teleport, ASpecial) then
        begin
          TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_ARTITELEPORT);
          if ASpecial.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
            ASpecial.special := 0;
          end;
          TInterLocalRoutines.P_SetDormantArtifact(ASpecial);
        end;
        exit;
      end;

    // Ammo
    Ord(SPR_AMG1): // Ammo_GoldWandWimpy
      begin
        if not TInterLocalRoutines.P_GiveAmmo(LPlayer, am_goldwand, ASpecial.health) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_AMMOGOLDWAND1);
      end;

    Ord(SPR_AMG2): // Ammo_GoldWandHefty
      begin
        if not TInterLocalRoutines.P_GiveAmmo(LPlayer, am_goldwand, ASpecial.health) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_AMMOGOLDWAND2);
      end;

    Ord(SPR_AMM1): // Ammo_MaceWimpy
      begin
        if not TInterLocalRoutines.P_GiveAmmo(LPlayer, am_mace, ASpecial.health) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_AMMOMACE1);
      end;

    Ord(SPR_AMM2): // Ammo_MaceHefty
      begin
        if not TInterLocalRoutines.P_GiveAmmo(LPlayer, am_mace, ASpecial.health) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_AMMOMACE2);
      end;

    Ord(SPR_AMC1): // Ammo_CrossbowWimpy
      begin
        if not TInterLocalRoutines.P_GiveAmmo(LPlayer, am_crossbow, ASpecial.health) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_AMMOCROSSBOW1);
      end;

    Ord(SPR_AMC2): // Ammo_CrossbowHefty
      begin
        if not TInterLocalRoutines.P_GiveAmmo(LPlayer, am_crossbow, ASpecial.health) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_AMMOCROSSBOW2);
      end;

    Ord(SPR_AMB1): // Ammo_BlasterWimpy
      begin
        if not TInterLocalRoutines.P_GiveAmmo(LPlayer, am_blaster, ASpecial.health) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_AMMOBLASTER1);
      end;

    Ord(SPR_AMB2): // Ammo_BlasterHefty
      begin
        if not TInterLocalRoutines.P_GiveAmmo(LPlayer, am_blaster, ASpecial.health) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_AMMOBLASTER2);
      end;

    Ord(SPR_AMS1): // Ammo_SkullRodWimpy
      begin
        if not TInterLocalRoutines.P_GiveAmmo(LPlayer, am_skullrod, ASpecial.health) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_AMMOSKULLROD1);
      end;

    Ord(SPR_AMS2): // Ammo_SkullRodHefty
      begin
        if not TInterLocalRoutines.P_GiveAmmo(LPlayer, am_skullrod, ASpecial.health) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_AMMOSKULLROD2);
      end;

    Ord(SPR_AMP1): // Ammo_PhoenixRodWimpy
      begin
        if not TInterLocalRoutines.P_GiveAmmo(LPlayer, am_phoenixrod, ASpecial.health) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_AMMOPHOENIXROD1);
      end;

    Ord(SPR_AMP2): // Ammo_PhoenixRodHefty
      begin
        if not TInterLocalRoutines.P_GiveAmmo(LPlayer, am_phoenixrod, ASpecial.health) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_AMMOPHOENIXROD2);
      end;

    // Weapons
    Ord(SPR_WMCE): // Weapon_Mace
      begin
        if not TInterLocalRoutines.P_GiveWeapon(LPlayer, wp_mace) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_WPNMACE);
        LSound := Ord(sfx_wpnup);
      end;

    Ord(SPR_WBOW): // Weapon_Crossbow
      begin
        if not TInterLocalRoutines.P_GiveWeapon(LPlayer, wp_crossbow) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_WPNCROSSBOW);
        LSound := Ord(sfx_wpnup);
      end;

    Ord(SPR_WBLS): // Weapon_Blaster
      begin
        if not TInterLocalRoutines.P_GiveWeapon(LPlayer, wp_blaster) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_WPNBLASTER);
        LSound := Ord(sfx_wpnup);
      end;

    Ord(SPR_WSKL): // Weapon_SkullRod
      begin
        if not TInterLocalRoutines.P_GiveWeapon(LPlayer, wp_skullrod) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_WPNSKULLROD);
        LSound := Ord(sfx_wpnup);
      end;

    Ord(SPR_WPHX): // Weapon_PhoenixRod
      begin
        if not TInterLocalRoutines.P_GiveWeapon(LPlayer, wp_phoenixrod) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_WPNPHOENIXROD);
        LSound := Ord(sfx_wpnup);
      end;

    Ord(SPR_WGNT): // Weapon_Gauntlets
      begin
        if not TInterLocalRoutines.P_GiveWeapon(LPlayer, wp_gauntlets) then
          exit;

        TInterRoutines.P_SetMessage(LPlayer, THereticTexts.TXT_WPNGAUNTLETS);
        LSound := Ord(sfx_wpnup);
      end;
    else
      I_Error('P_SpecialThing(): Unknown gettable thing');
  end;

  if ASpecial.flags and MF_COUNTITEM <> 0 then
    inc(LPlayer.itemcount);

  if ASpecial.special <> 0 then
  begin
    TUdmfSpecRoutines.P_ExecuteActorSpecial(ASpecial.special, @ASpecial.args, AToucher);
    ASpecial.special := 0;
  end;

  if (TGameSession.DeathMatch <> 0) and LRespawn and (ASpecial.flags and MF_DROPPED = 0) then
    TSpecialRespawnRoutines.P_HideSpecialThing(ASpecial)
  else
    TMobjBaseRoutines.P_RemoveMobj(ASpecial);

  LPlayer.bonuscount := LPlayer.bonuscount + BONUSADD;

  if LPlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
  begin
    TSoundRoutines.S_StartSound(nil, LSound);
    //SB_PaletteFlash; // JVAL Check
  end;
end;

//==============================================================================
//
// P_KillMobj
//
//==============================================================================
class procedure TInterLocalRoutines.P_KillMobj(ASource: Pmobj_t; ATarget: Pmobj_t);
var
  LItem: integer;
  LGibhealth: integer;
  LZpos: integer;
begin
  ATarget.flags := ATarget.flags and not (MF_SHOOTABLE or MF_FLOAT or MF_SKULLFLY);
  if ATarget.flags3_ex and MF3_EX_NOGRAVITYDEATH = 0 then
    ATarget.flags := ATarget.flags and not MF_NOGRAVITY;

  ATarget.flags3_ex := ATarget.flags3_ex and not MF3_EX_BOUNCE;

  ATarget.flags := ATarget.flags or (MF_CORPSE or MF_DROPOFF);
  ATarget.flags2 := ATarget.flags2 and not MF2_PASSMOBJ;
  ATarget.height := TDelphiRoutines._SHR(ATarget.height, 2);

  TUdmfSpecRoutines.P_ExecuteActorSpecial(ATarget.special, @ATarget.args, ATarget);

  if (Assigned(ASource)) and (Assigned(ASource.player)) then
  begin
    // count for intermission
    if ATarget.flags and MF_COUNTKILL <> 0 then
      Pplayer_t(ASource.player).killcount := Pplayer_t(ASource.player).killcount + 1;

    if Assigned(ATarget.player) then
    begin // Frag stuff
      if ATarget = ASource then // Self-frag
        Pplayer_t(ASource.player).frags[TDelphiRoutines.pDiff(ATarget.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] :=
          Pplayer_t(ASource.player).frags[TDelphiRoutines.pDiff(ATarget.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] - 1
      else
      begin
        Pplayer_t(ASource.player).frags[TDelphiRoutines.pDiff(ATarget.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] :=
          Pplayer_t(ASource.player).frags[TDelphiRoutines.pDiff(ATarget.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] + 1;
        if ASource.player = @TGameSession.Players[TGameSession.ConsolePlayer] then
          TSoundRoutines.S_StartSound(nil, Ord(sfx_gfrag));
        if Pplayer_t(ASource.player).chickenTics <> 0 then // Make a super chicken
          TInterRoutines.P_GivePower(ASource.player, Ord(pw_weaponlevel2));
      end;
    end;
  end
  else if not TGameSession.NetGame and (ATarget.flags and MF_COUNTKILL <> 0) then
  begin
    // count all monster deaths,
    // even those caused by other monsters
    TGameSession.Players[0].killcount := TGameSession.Players[0].killcount + 1;
  end;

  if Assigned(ATarget.player) then
  begin
    // count environment kills against you
    if not Assigned(ASource) then
      Pplayer_t(ATarget.player).frags[TDelphiRoutines.pDiff(ATarget.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] :=
        Pplayer_t(ATarget.player).frags[TDelphiRoutines.pDiff(ATarget.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] - 1;

    ATarget.flags := ATarget.flags and not MF_SOLID;
    ATarget.flags2 := ATarget.flags2 and not MF2_FLY;
    Pplayer_t(ATarget.player).powers[Ord(pw_flight)] := 0;
    Pplayer_t(ATarget.player).powers[Ord(pw_weaponlevel2)] := 0;
    Pplayer_t(ATarget.player).playerstate := PST_DEAD;
    if Assigned(Pplayer_t(ATarget.player).attacker) then
    begin
      Pplayer_t(ATarget.player).attackerx := Pplayer_t(ATarget.player).attacker.x;
      Pplayer_t(ATarget.player).attackery := Pplayer_t(ATarget.player).attacker.y;
    end;
    TPspriteRoutines.P_DropWeapon(ATarget.player);
    if ATarget.flags2 and MF2_FIREDAMAGE <> 0 then
    begin // Player flame death
      TMobjBaseRoutines.P_SetMobjState(ATarget, S_PLAY_FDTH1);
      //S_StartSound(target, sfx_hedat1); // Burn sound
      exit;
    end;

    if (ATarget.player = @TGameSession.Players[TGameSession.ConsolePlayer]) and (TAutomapRoutines.amstate = am_only) then
    begin
      // don't die in auto map,
      // switch view prior to dying
      TAutomapRoutines.amstate := am_inactive;
      TAutomapRoutines.AM_Stop;
    end;

  end;

  LGibhealth := ATarget.info.gibhealth;
  if LGibhealth >= 0 then
    LGibhealth := -(ATarget.info.spawnhealth div 2);

  if (ATarget.health < LGibhealth) and (ATarget.info.xdeathstate <> 0) then
    TMobjBaseRoutines.P_SetMobjState(ATarget, statenum_t(ATarget.info.xdeathstate))
  else
    TMobjBaseRoutines.P_SetMobjState(ATarget, statenum_t(ATarget.info.deathstate));
  ATarget.tics := ATarget.tics - (TEngineRandomRoutines.P_Random and 3);

//  if target.tics < 1 then
//    target.tics := 1;
  if Assigned(ATarget.player) then    // JVAL: Script Events
    TScriptMainRoutines.PS_EventPlayerDied(TDelphiRoutines.pDiff(@TGameSession.Players[0], ATarget.player, SizeOf(player_t)), ASource);
  TScriptMainRoutines.PS_EventActorDied(ATarget, ASource); // JVAL: Script Events

  // Drop stuff.
  // This determines the kind of object spawned
  // during the death frame of a thing.

  if ATarget.info.dropitem > 0 then
    LItem := ATarget.info.dropitem
  else
    LItem := 0;

// JVAL: Check if dropitem is set to drop a custom item.
  if ATarget.flags2_ex and MF2_EX_CUSTOMDROPITEM <> 0 then
    LItem := ATarget.dropitem;

// JVAL: 20200301 - Fix P_SpawnDroppedMobj() bug
  if LItem <= 0 then
    Exit;

  if ATarget.flags4_ex and MF4_EX_ABSOLUTEDROPITEMPOS <> 0 then
    P_SpawnDroppedMobj(ATarget.x, ATarget.y, ATarget.z, LItem)
  else if Psubsector_t(ATarget.subsector).sector.midsec >= 0 then // JVAL: 3d Floors
  begin
    LZpos := T3dFloorRoutines.P_3dFloorHeight(ATarget);
    P_SpawnDroppedMobj(ATarget.x, ATarget.y, LZpos, LItem)
  end
  else
    P_SpawnDroppedMobj(ATarget.x, ATarget.y, ONFLOORZ, LItem);
end;

//==============================================================================
//
// P_DamageMobj
// Damages both enemies and players
// "inflictor" is the thing that caused the damage
//  creature or missile, can be NULL (slime, etc)
// "source" is the thing to target after taking damage
//  creature or NULL
// Source and inflictor are the same for melee attacks.
// Source can be NULL for slime, barrel explosions
// and other environmental stuff.
//
//==============================================================================
class procedure TInterGameRules.DamageMobj(ATarget, AInflictor, ASource: Pmobj_t; ADamage: integer);
var
  LAng: angle_t;
  LSaved: integer;
  LPlayer: Pplayer_t;
  LThrust: fixed_t;
  LMass: integer;
  LIgnore: boolean;
begin
  if ATarget.flags and MF_SHOOTABLE = 0 then
  begin
  // 29/9/2009 JVAL: Display a warning message for debugging
    I_DevWarning('P_DamageMobj(): Trying to damage unshootable mobj "%s"'#13#10, [ATarget.info.name]);
    exit; // shouldn't happen...
  end;

  // JVAL: Invulnerable monsters
  if ATarget.flags_ex and MF_EX_INVULNERABLE <> 0 then
    exit;

  if ATarget.flags2_ex and MF2_EX_NODAMAGE <> 0 then
    exit;

  if ATarget.health <= 0 then
    exit;

  if ATarget.flags and MF_SKULLFLY <> 0 then
  begin
   // Minotaur is invulnerable during charge attack
    if ATarget._type = Ord(MT_MINOTAUR) then
      exit;

    ATarget.momx := 0;
    ATarget.momy := 0;
    ATarget.momz := 0;
  end;

  if not TInteractionRoutines.P_DamageFlagFilter(ATarget, AInflictor, ADamage) then
    exit;

  LPlayer := ATarget.player;
  if (Assigned(LPlayer)) and (TGameSession.GameSkill = sk_baby) then
    ADamage := TDelphiRoutines._SHR1(ADamage); // take half damage in trainer mode

  // Special damage types
  if Assigned(AInflictor) then
  begin
    case AInflictor._type of
      Ord(MT_EGGFX):
        begin
          if Assigned(LPlayer) then
            TInterLocalRoutines.P_ChickenMorphPlayer(LPlayer)
          else
            TInterLocalRoutines.P_ChickenMorph(ATarget);
          exit; // Always return
        end;
      Ord(MT_WHIRLWIND):
        begin
          TInterLocalRoutines.P_TouchWhirlwind(ATarget);
          exit;
        end;
      Ord(MT_MINOTAUR):
        begin
          if AInflictor.flags and MF_SKULLFLY <> 0 then
          begin // Slam only when in charge mode
            TMinotaurSlamRoutines.P_MinotaurSlam(AInflictor, ATarget);
            exit;
          end;
        end;
      Ord(MT_MACEFX4): // Death ball
        begin
          if (ATarget.flags2 and MF2_BOSS = 0) and (ATarget._type <> Ord(MT_HEAD)) then
          begin // Don't allow cheap boss kills
            if Assigned(ATarget.player) then
            begin // Player specific checks
              // Can't hurt invulnerable players
              if Pplayer_t(ATarget.player).powers[Ord(pw_invulnerability)] = 0 then
              begin
                if TInterLocalRoutines.P_AutoUseChaosDevice(ATarget.player) then
                begin // Player was saved using chaos device
                  exit;
                end;
                ADamage := 10000; // Something's gonna die
              end;
            end;
          end;
        end;
      Ord(MT_PHOENIXFX2): // Flame thrower
        begin
          if (Assigned(ATarget.player)) and (TEngineRandomRoutines.P_Random < 128) then
          // Freeze player for a bit
            ATarget.reactiontime := ATarget.reactiontime + 4;
        end;
      Ord(MT_RAINPLR1), // Rain missiles
      Ord(MT_RAINPLR2),
      Ord(MT_RAINPLR3),
      Ord(MT_RAINPLR4):
        begin
          if ATarget.flags2 and MF2_BOSS <> 0 then
          // Decrease damage for bosses
            ADamage := (TEngineRandomRoutines.P_Random and 7) + 1;
        end;
      Ord(MT_HORNRODFX2),
      Ord(MT_PHOENIXFX1):
        begin
          if (ATarget._type = Ord(MT_SORCERER2)) and (TEngineRandomRoutines.P_Random < 96) then
          begin // D'Sparil teleports away
            THereticMonsterActions.P_DSparilTeleport(ATarget);
            exit;
          end;
        end;
      Ord(MT_BLASTERFX1),
      Ord(MT_RIPPER):
        begin
          if ATarget._type = Ord(MT_HEAD) then
          begin // Less damage to Ironlich bosses
            ADamage := TEngineRandomRoutines.P_Random and 1;
            if ADamage = 0 then
              exit;
          end;
        end;
    end;

    if ATarget.flags_ex and MF_EX_FIRERESIST <> 0 then
    begin
      if ADamage > 1 then
        ADamage := TDelphiRoutines._SHR1(ADamage);
    end;
  end;

  // Some close combat weapons should not
  // inflict thrust and push the victim out of reach,
  // thus kick away unless using the chainsaw.
  if (Assigned(AInflictor)) and (ATarget.flags and MF_NOCLIP = 0) and
    ((ASource = nil) or (ASource.player = nil) or (Pplayer_t(ASource.player).readyweapon <> wp_gauntlets)) and // stile-ok: S14 with Assigned() the compiler emits more code
    (AInflictor.flags2 and MF2_NODMGTHRUST = 0) then
  begin
    LAng := TRendererMain.R_PointToAngle2(AInflictor.x, AInflictor.y, ATarget.x, ATarget.y);

    LMass := ATarget.mass;
    if LMass = 0 then
    begin
      I_DevWarning('P_DamageMobj(): Target (%s) mass is zero'#13#10, [ATarget.info.name]);
      LThrust := 0;
    end
    else
      LThrust := (ADamage * (FRACUNIT shr 3) * 150) div LMass;

    // make fall forwards sometimes
    if (ADamage < 40) and (ADamage > ATarget.health) and
       (ATarget.z - AInflictor.z > 64 * FRACUNIT) and ((TEngineRandomRoutines.P_Random and 1) <> 0) then
    begin
      LAng := LAng + ANG180;
      LThrust := LThrust * 4;
    end;

{$IFDEF FPC}
    LAng := TDelphiRoutines._SHRW(LAng, ANGLETOFINESHIFT);
{$ELSE}
    LAng := LAng shr ANGLETOFINESHIFT;
{$ENDIF}
    if (Assigned(ASource)) and (Assigned(ASource.player)) and (ASource = AInflictor) and
       (Pplayer_t(ASource.player).powers[Ord(pw_weaponlevel2)] <> 0) and
       (Pplayer_t(ASource.player).readyweapon = wp_staff) then
    begin
      // Staff power level 2
      ATarget.momx := ATarget.momx + TEngineFixedRoutines.FixedMul(10 * FRACUNIT, TEngineTableRoutines.finecosine[LAng]);
      ATarget.momy := ATarget.momy + TEngineFixedRoutines.FixedMul(10 * FRACUNIT, TEngineTableRoutines.finesine[LAng]);
      if ATarget.flags and MF_NOGRAVITY = 0 then
        ATarget.momz := ATarget.momz + 5 * FRACUNIT;
    end
    else
    begin
      ATarget.momx := ATarget.momx + TEngineFixedRoutines.FixedMul(LThrust, TEngineTableRoutines.finecosine[LAng]);
      ATarget.momy := ATarget.momy + TEngineFixedRoutines.FixedMul(LThrust, TEngineTableRoutines.finesine[LAng]);
    end;
  end;

  // player specific
  if Assigned(LPlayer) then
  begin
    // Below certain threshold,
    // ignore damage in GOD mode, or with INVUL power.
    if (ADamage < 1000) and
       ((LPlayer.cheats and CF_GODMODE <> 0) or (LPlayer.powers[Ord(pw_invulnerability)] <> 0)) then
      exit;

    if LPlayer.armortype <> 0 then
    begin
      if LPlayer.armortype = 1 then
        LSaved := ADamage div 2
      else
        LSaved := ADamage div 2 + ADamage div 4;

      if LPlayer.armorpoints <= LSaved then
      begin
        // armor is used up
        LSaved := LPlayer.armorpoints;
        LPlayer.armortype := 0;
      end;
      LPlayer.armorpoints := LPlayer.armorpoints - LSaved;
      ADamage := ADamage - LSaved;
    end;

    if (ADamage >= LPlayer.health) and
       ((TGameSession.GameSkill = sk_baby) or (TGameSession.DeathMatch <> 0)) and
       (LPlayer.chickenTics = 0) then
     // Try to use some inventory health
      TPlayerArtifactRoutines.P_AutoUseHealth(LPlayer, ADamage - LPlayer.health + 1);

    LPlayer.health := LPlayer.health - ADamage;  // mirror mobj health here for Dave
    if LPlayer.health < 0 then
      LPlayer.health := 0;

    LPlayer.attacker := ASource;
    LPlayer.damagecount := LPlayer.damagecount + ADamage;  // add damage after armor / invuln

    if LPlayer.damagecount > 100 then
      LPlayer.damagecount := 100;  // teleport stomp does 10k points...

    if LPlayer = @TGameSession.Players[TGameSession.ConsolePlayer] then
    begin
      // SB_PaletteFlash; // JVAL: check
    end;
  end;

  // do the damage
  ATarget.health := ATarget.health - ADamage;
  if ATarget.health <= 0 then
  begin
    ATarget.special1 := ADamage;

    // Make sure players get frags for chain-reaction kills
    if (ATarget._type = Ord(MT_POD)) and (Assigned(ASource)) and (ASource._type <> Ord(MT_POD)) then
      ATarget.target := ASource;

    if (Assigned(LPlayer)) and (Assigned(AInflictor)) and (LPlayer.chickenTics = 0) then
    begin // Check for flame death
      if (AInflictor.flags2 and MF2_FIREDAMAGE <> 0) or
         ((AInflictor._type = Ord(MT_PHOENIXFX1)) and (ATarget.health > -50) and (ADamage > 25)) then
        ATarget.flags2 := ATarget.flags2 or MF2_FIREDAMAGE;
    end;

    TInterLocalRoutines.P_KillMobj(ASource, ATarget);
    TObituaryRoutines.P_Obituary(ATarget, AInflictor, ASource);
    exit;
  end;

  if (TEngineRandomRoutines.P_Random < ATarget.painchance) and
     ((ATarget.flags and MF_SKULLFLY) = 0) then
  begin
    ATarget.flags := ATarget.flags or MF_JUSTHIT; // fight back!
    TMobjBaseRoutines.P_SetMobjState(ATarget, statenum_t(ATarget.info.painstate));
  end;

  ATarget.reactiontime := 0; // we're awake now...

  if ((ATarget.threshold = 0) or (ATarget.flags4_ex and MF4_EX_NOTHRESHOLD <> 0)) and
     (Assigned(ASource)) and
     (ASource.flags2 and MF2_BOSS = 0) and
     (ASource.flags4_ex and MF4_EX_DMGIGNORED = 0) and
     not ((ATarget._type = Ord(MT_SORCERER2)) and (ASource._type = Ord(MT_WIZARD))) then
  begin
    // if not intent on another player,
    // chase after this one
    if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
      LIgnore := TFriendRoutines.P_BothFriends(ATarget, ASource) or TCommonFriendActions.P_InfightingImmune(ATarget, ASource)
    else
      LIgnore := false;

    if (ATarget.flags2_ex and MF2_EX_DONTINFIGHTMONSTERS = 0) and not LIgnore then
    begin
      ATarget.target := ASource;
      ATarget.threshold := BASETHRESHOLD;
      if (ATarget.state = @TInfoRoutines.states[ATarget.info.spawnstate]) and
         (ATarget.info.seestate <> Ord(S_NULL)) then
        TMobjBaseRoutines.P_SetMobjState(ATarget, statenum_t(ATarget.info.seestate));
    end;
  end;
end;

//==============================================================================
//
// P_SetMessage
//
//==============================================================================
class procedure TInterRoutines.P_SetMessage(APlayer: Pplayer_t; const AMsg: string; AUltmsg: boolean = false);
begin
  if (TInterLocalRoutines.ultimatemsg or (TMenuRoutines.showMessages = 0)) and not AUltmsg then
    exit;

  APlayer._message := ShortString(AMsg);
//  player.messageTics := MESSAGETICS;
//  BorderTopRefresh = true;
  if AUltmsg then
    TInterLocalRoutines.ultimatemsg := true;
end;

//==============================================================================
//
// TInterGameRules.RepositionSpecial
//
//==============================================================================
class procedure TInterGameRules.RepositionSpecial(AThing: Pmobj_t);
begin
  if AThing._type = Ord(MT_WMACE) then
  begin // Do random mace placement
    THereticWeaponActions.P_RepositionMace(AThing);
  end;
end;

//==============================================================================
//
// TInterGameRules.MaxPlayerHealth
//
//==============================================================================
class function TInterGameRules.MaxPlayerHealth(APlayer: Pplayer_t): integer;
begin
  if APlayer.chickenTics <> 0 then
    result := TInterRoutines.p_maxchickenhealth
  else
    result := TInfoRoutines.mobjinfo[Ord(MT_PLAYER)].spawnhealth;
end;

//==============================================================================
//
// TInterGameRules.NeedsCompatibility
//
//==============================================================================
class function TInterGameRules.NeedsCompatibility: boolean;
begin
  result := TGameSession.CompatibilityMode;
end;

//==============================================================================
//
// TInterGameRules.GiveBody
//
//==============================================================================
class function TInterGameRules.GiveBody(APlayer: Pplayer_t; ANum: integer): boolean;
begin
  result := false;
end;

end.

