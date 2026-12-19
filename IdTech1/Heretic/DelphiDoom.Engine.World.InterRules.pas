{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the rules of Heretic for items and damage (p_inter)    }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}

unit DelphiDoom.Engine.World.InterRules;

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
    class procedure TouchSpecialThing(special: Pmobj_t; toucher: Pmobj_t); static;
    /// <summary>Damages both enemies and players; the body of P_DamageMobj</summary>
    class procedure DamageMobj(target, inflictor, source: Pmobj_t; damage: integer); static;
    /// <summary>What a pickup does when it comes back, before it is drawn again (the mace of Heretic goes to a new place)</summary>
    class procedure RepositionSpecial(thing: Pmobj_t); static;
    /// <summary>The highest health a player can be given by P_GiveBody</summary>
    class function MaxPlayerHealth(player: Pplayer_t): integer; static;
    /// <summary>The game is in the compatibility mode: the dropped things do not fall</summary>
    class function NeedsCompatibility: boolean; static;
    /// <summary>The body of P_GiveBody when OwnsGiveBody</summary>
    class function GiveBody(player: Pplayer_t; num: integer): boolean; static;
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
    class function P_GivePower(player: Pplayer_t; power: integer): boolean; static;

    //==============================================================================
    //
    // P_SetMessage
    //
    //==============================================================================
    /// <summary>
    ///   Sets the player's on-screen message unless messages are off or an ultimate message is showing; an ultimate
    ///   message locks out later ones.
    /// </summary>
    class procedure P_SetMessage(player: Pplayer_t; const msg: string; ultmsg: boolean = false); static;

    //==============================================================================
    //
    // P_GiveArtifact
    //
    //==============================================================================
    /// <summary>
    ///   Adds an artifact to the player's inventory, creating a new slot or increasing the count, and handles removal
    ///   of the pickup thing.
    /// </summary>
    class function P_GiveArtifact(player: Pplayer_t; arti: artitype_t; mo: Pmobj_t): boolean; static;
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
    class function P_GiveAmmo(player: Pplayer_t; ammo: ammotype_t; num: integer): boolean; static;
    class function P_GiveWeapon(player: Pplayer_t; weapon: weapontype_t): boolean; static;
    class procedure P_GiveKey(player: Pplayer_t; key: keytype_t); static;
    class procedure P_SetDormantArtifact(arti: Pmobj_t); static;
    class procedure P_TouchWhirlwind(target: Pmobj_t); static;
    class function P_ChickenMorphPlayer(player: Pplayer_t): boolean; static;
    class function P_ChickenMorph(actor: Pmobj_t): boolean; static;
    class function P_AutoUseChaosDevice(player: Pplayer_t): boolean; static;
    class procedure P_KillMobj(source: Pmobj_t; target: Pmobj_t); static;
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
class function TInterLocalRoutines.P_GiveAmmo(player: Pplayer_t; ammo: ammotype_t; num: integer): boolean;
var
  oldammo: integer;
begin
  if ammo = am_noammo then
  begin
    result := false;
    exit;
  end;

  if (Ord(ammo) < 0) or (Ord(ammo) > Ord(NUMAMMO)) then
    I_Error('P_GiveAmmo(): bad type %d', [Ord(ammo)]);

  if player.ammo[Ord(ammo)] = player.maxammo[Ord(ammo)] then
  begin
    result := false;
    exit;
  end;

  if (TGameSession.GameSkill = sk_baby) or (TGameSession.GameSkill = sk_nightmare) then
  begin
    // extra ammo in baby mode and nightmare mode
    num := num  + num div 2
  end;

  oldammo := player.ammo[Ord(ammo)];
  player.ammo[Ord(ammo)] := player.ammo[Ord(ammo)] + num;

  if player.ammo[Ord(ammo)] > player.maxammo[Ord(ammo)] then
    player.ammo[Ord(ammo)] := player.maxammo[Ord(ammo)];

  // If non zero ammo,
  // don't change up weapons,
  // player was lower on purpose.
  if oldammo <> 0 then
  begin
    result := true;
    exit;
  end;

  // We were down to zero,
  // so select a new weapon.
  // Preferences are not user selectable.
  if (player.readyweapon = wp_staff) or
     (player.readyweapon = wp_gauntlets) then
    if player.weaponowned[Ord(GetAmmoChange[Ord(ammo)])] <> 0 then
      player.pendingweapon := GetAmmoChange[Ord(ammo)];

  result := true;
end;

//==============================================================================
//
// P_GiveWeapon
// The weapon name may have a MF_DROPPED flag ored in.
//
//==============================================================================
class function TInterLocalRoutines.P_GiveWeapon(player: Pplayer_t; weapon: weapontype_t): boolean;
var
  gaveammo: boolean;
  gaveweapon: boolean;
  ammo: ammotype_t;
begin
  ammo := TPspriteHState.wpnlev1info[Ord(weapon)].ammo;
  if TGameSession.NetGame and (TGameSession.DeathMatch <> 2) then
  begin
  // leave placed weapons forever on net games
    if player.weaponowned[Ord(weapon)] <> 0 then
    begin
      result := false;
      exit;
    end;

    player.bonuscount := player.bonuscount + BONUSADD;
    player.weaponowned[Ord(weapon)] := 1;

    P_GiveAmmo(player, ammo, Ord(GetWeaponAmmo[Ord(weapon)]));
    player.pendingweapon := weapon;

    if (player = @TGameSession.Players[TGameSession.ConsolePlayer]) then
      TSoundRoutines.S_StartSound(nil, Ord(sfx_wpnup));
    result := false;
    exit;
  end;

  if ammo <> am_noammo then
  begin
  // give one clip with a dropped weapon,
  // two clips with a found weapon
    gaveammo := P_GiveAmmo(player, ammo, GetWeaponAmmo[Ord(weapon)])
  end
  else
    gaveammo := false;

  if player.weaponowned[Ord(weapon)] <> 0 then
    gaveweapon := false
  else
  begin
    gaveweapon := true;
    player.weaponowned[Ord(weapon)] := 1;
    // Only switch to more powerful weapons
    if WeaponValue[Ord(weapon)] > WeaponValue[Ord(player.readyweapon)] then
      player.pendingweapon := weapon;
  end;

  result := gaveweapon or gaveammo;
end;

//==============================================================================
// P_GiveKey
//
// P_GiveCard
//
//==============================================================================
class procedure TInterLocalRoutines.P_GiveKey(player: Pplayer_t; key: keytype_t);
begin
  if player.keys[Ord(key)] then
    exit;

  if player = @TGameSession.Players[TGameSession.ConsolePlayer] then
    TStatusBarRoutines.playerkeys := TStatusBarRoutines.playerkeys or TDelphiRoutines._SHL(1, Ord(key));

  player.bonuscount := BONUSADD;
  player.keys[Ord(key)] := true;
end;

//==============================================================================
//
// P_GivePower
//
//==============================================================================
class function TInterRoutines.P_GivePower(player: Pplayer_t; power: integer): boolean;
begin
  if power = Ord(pw_invulnerability) then
  begin
    if player.powers[power] > BLINKTHRESHOLD then
    begin // Already have it
      result := false;
      exit;
    end;
    player.powers[power] := INVULNTICS;
    result := true;
    exit;
  end;

  if power = Ord(pw_weaponlevel2) then
  begin
    if player.powers[power] > BLINKTHRESHOLD then
    begin // Already have it
      result := false;
      exit;
    end;
    player.powers[power] := WPNLEV2TICS;
    result := true;
    exit;
  end;

  if power = Ord(pw_invisibility) then
  begin
    if player.powers[power] > BLINKTHRESHOLD then
    begin // Already have it
      result := false;
      exit;
    end;
    player.powers[power] := INVISTICS;
    player.mo.flags := player.mo.flags or MF_SHADOW;
    result := true;
    exit;
  end;

  if power = Ord(pw_flight) then
  begin
    if player.powers[power] > BLINKTHRESHOLD then
    begin // Already have it
      result := false;
      exit;
    end;
    player.powers[power] := FLIGHTTICS;
    player.mo.flags2 := player.mo.flags2 or MF2_FLY;
    player.mo.flags := player.mo.flags or MF_NOGRAVITY;
    if player.mo.z <= player.mo.floorz then
      player.flyheight := 10; // thrust the player in the air a bit
    result := true;
    exit;
  end;

  if power = Ord(pw_infrared) then
  begin
    if player.powers[power] > BLINKTHRESHOLD then
    begin // Already have it
      result := false;
      exit;
    end;
    player.powers[power] := INFRATICS;
    result := true;
    exit;
  end;

  if player.powers[power] <> 0 then
    result := false // already got it
  else
  begin
    player.powers[power] := 1;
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
class function TInterRoutines.P_GiveArtifact(player: Pplayer_t; arti: artitype_t; mo: Pmobj_t): boolean;
var
  i: integer;
begin

  i := 0;
  while (player.inventory[i]._type <> Ord(arti)) and (i < player.inventorySlotNum) do
    inc(i);

  if i = player.inventorySlotNum then
  begin
    player.inventory[i].count := 1;
    player.inventory[i]._type := Ord(arti);
    inc(player.inventorySlotNum);
  end
  else
  begin
    if player.inventory[i].count >= TInterRoutines.p_maxartifacts then
    begin // Player already has 16 of this item
      result := false;
      exit;
    end;
    inc(player.inventory[i].count);
  end;

  if player.artifactCount = 0 then
    player.readyArtifact := arti;

  inc(player.artifactCount);
  if (mo <> nil) and (mo.flags and MF_COUNTITEM <> 0) then
    inc(player.itemcount);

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
class procedure TInterLocalRoutines.P_SetDormantArtifact(arti: Pmobj_t);
begin
  arti.flags := arti.flags and not MF_SPECIAL;

  if (TGameSession.DeathMatch <> 0) and (arti._type <> Ord(MT_ARTIINVULNERABILITY)) and (arti._type <> Ord(MT_ARTIINVISIBILITY)) then
    TMobjBaseRoutines.P_SetMobjState(arti, S_DORMANTARTI1)
  else // Don't respawn
    TMobjBaseRoutines.P_SetMobjState(arti, S_DEADARTI1);

  TSoundRoutines.S_StartSound(arti, Ord(sfx_artiup));
end;

//---------------------------------------------------------------------------
//
// FUNC P_TouchWhirlwind
//
//---------------------------------------------------------------------------
//
//==============================================================================
class procedure TInterLocalRoutines.P_TouchWhirlwind(target: Pmobj_t);
var
  randVal: integer;
begin
  target.angle := target.angle + Cardinal((TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * $100000);
  target.momx := target.momx + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
  target.momy := target.momy + (TEngineRandomRoutines.P_Random - TEngineRandomRoutines.P_Random) * 1024;
  if (TTickState.LevelTime and 16 <> 0) and (target.flags2 and MF2_BOSS = 0) then
  begin
    randVal := TEngineRandomRoutines.P_Random;
    if randVal > 160 then
      randVal := 160;
    target.momz := target.momz + randVal * 1024;
    if target.momz > 12 * FRACUNIT then
      target.momz := 12 * FRACUNIT;
  end;
  if TTickState.LevelTime and 7 = 0 then
    TInteractionRoutines.P_DamageMobj(target, nil, nil, 3);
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
class function TInterLocalRoutines.P_ChickenMorphPlayer(player: Pplayer_t): boolean;
var
  pmo: Pmobj_t;
  fog: Pmobj_t;
  chicken: Pmobj_t;
  x, y, z: fixed_t;
  angle: angle_t;
  oldFlags2: integer;
begin
  if player.chickenTics <> 0 then
  begin
    if (player.chickenTics < CHICKENTICS - TICRATE) and
       (player.powers[Ord(pw_weaponlevel2)] = 0) then
    begin // Make a super chicken
      TInterRoutines.P_GivePower(player, Ord(pw_weaponlevel2));
    end;
    result := false;
    exit;
  end;

  if player.powers[Ord(pw_invulnerability)] <> 0 then
  begin // Immune when invulnerable
    result := false;
    exit;
  end;

  pmo := player.mo;
  x := pmo.x;
  y := pmo.y;
  z := pmo.z;
  angle := pmo.angle;
  oldFlags2 := pmo.flags2;
  TMobjBaseRoutines.P_SetMobjState(pmo, S_FREETARGMOBJ);
  fog := TMobjBaseRoutines.P_SpawnMobj(x, y, z + TELEFOGHEIGHT, Ord(MT_TFOG));
  TSoundRoutines.S_StartSound(fog, Ord(sfx_telept));
  chicken := TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(MT_CHICPLAYER));
  chicken.special1 := Ord(player.readyweapon);
  chicken.angle := angle;
  chicken.player := player;
  player.health := TInterRoutines.p_maxchickenhealth;
  chicken.health := TInterRoutines.p_maxchickenhealth;
  player.mo := chicken;
  player.armorpoints := 0;
  player.armortype := 0;
  player.powers[Ord(pw_invisibility)] := 0;
  player.powers[Ord(pw_weaponlevel2)] := 0;
  if oldFlags2 and MF2_FLY <> 0 then
    chicken.flags2 := chicken.flags2 or MF2_FLY;
  player.chickenTics := CHICKENTICS;
  THereticWeaponActions.P_ActivateBeak(player);
  result := true;
end;

//---------------------------------------------------------------------------
//
// FUNC P_ChickenMorph
//
//---------------------------------------------------------------------------
//
//==============================================================================
class function TInterLocalRoutines.P_ChickenMorph(actor: Pmobj_t): boolean;
var
  fog: Pmobj_t;
  chicken: Pmobj_t;
  target: Pmobj_t;
  moType: integer;
  x, y, z: fixed_t;
  angle: angle_t;
  ghost: integer;
begin
  if actor.player <> nil then
  begin
    result := false;
    exit;
  end;

  moType := actor._type;
  case moType of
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

  x := actor.x;
  y := actor.y;
  z := actor.z;
  angle := actor.angle;
  ghost := actor.flags and MF_SHADOW;
  target := actor.target;
  TMobjBaseRoutines.P_SetMobjState(actor, S_FREETARGMOBJ);
  fog := TMobjBaseRoutines.P_SpawnMobj(x, y, z + TELEFOGHEIGHT, Ord(MT_TFOG));
  TSoundRoutines.S_StartSound(fog, Ord(sfx_telept));
  chicken := TMobjBaseRoutines.P_SpawnMobj(x, y, z, Ord(MT_CHICKEN));
  chicken.special2 := moType;
  chicken.special1 := CHICKENTICS + TEngineRandomRoutines.P_Random;
  chicken.flags := chicken.flags or ghost;
  chicken.target := target;
  chicken.angle := angle;
  result := true;
end;

//---------------------------------------------------------------------------
//
// FUNC P_AutoUseChaosDevice
//
//---------------------------------------------------------------------------
//
//==============================================================================
class function TInterLocalRoutines.P_AutoUseChaosDevice(player: Pplayer_t): boolean;
var
  i: integer;
begin
  for i := 0 to player.inventorySlotNum - 1 do
  begin
    if player.inventory[i]._type = Ord(arti_teleport) then
    begin
      TUserRoutines.P_PlayerUseArtifact(player, arti_teleport);
      player.health := (player.health + 1) div 2;
      player.mo.health := player.health;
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
class procedure TInterGameRules.TouchSpecialThing(special: Pmobj_t; toucher: Pmobj_t);
var
  player: Pplayer_t;
  i: integer;
  delta: fixed_t;
  sound: integer;
  respawn: boolean;
begin
  delta := special.z - toucher.z;

  if (delta > toucher.height) or (delta < - 32 * FRACUNIT) then
  // out of reach
    exit;

  // Dead thing touching.
  // Can happen with a sliding player corpse.
  if toucher.health <= 0 then
    exit;

  sound := Ord(sfx_itemup);
  player := toucher.player;

  respawn := true;
  // Identify by sprite.
  case special.sprite of
  // armor
    Ord(SPR_PTN1): // Item_HealingPotion
      begin
        if not TInteractionRoutines.P_GiveBody(player, 10) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_ITEMHEALTH);
      end;

    Ord(SPR_SHLD): // Item_Shield1
      begin
        if not P_GiveArmor(player, 1) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_ITEMSHIELD1);
      end;

    Ord(SPR_SHD2): // Item_Shield2
      begin
        if not P_GiveArmor(player, 2) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_ITEMSHIELD2);
      end;

    Ord(SPR_BAGH): // Item_BagOfHolding
      begin
        if not player.backpack then
        begin
          for i := 0 to Ord(NUMAMMO) - 1 do
            player.maxammo[i] := player.maxammo[i] * 2;
          player.backpack := true;
        end;
        TInterLocalRoutines.P_GiveAmmo(player, am_goldwand, AMMO_GWND_WIMPY);
        TInterLocalRoutines.P_GiveAmmo(player, am_blaster, AMMO_BLSR_WIMPY);
        TInterLocalRoutines.P_GiveAmmo(player, am_crossbow, AMMO_CBOW_WIMPY);
        TInterLocalRoutines.P_GiveAmmo(player, am_skullrod, AMMO_SKRD_WIMPY);
        TInterLocalRoutines.P_GiveAmmo(player, am_phoenixrod, AMMO_PHRD_WIMPY);
        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_ITEMBAGOFHOLDING);
      end;

    Ord(SPR_SPMP): // Item_SuperMap
      begin
        if not TInterRoutines.P_GivePower(player, Ord(pw_allmap)) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_ITEMSUPERMAP);
      end;

    // Keys
    Ord(SPR_BKYY): // Key_Blue
      begin
        if not player.keys[Ord(key_blue)] then
          TInterRoutines.P_SetMessage(player, THereticTexts.TXT_GOTBLUEKEY);
        TInterLocalRoutines.P_GiveKey(player, key_blue);
        if TGameSession.NetGame then
        begin
          if special.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(special.special, @special.args, toucher);
            special.special := 0;
          end;
          exit;
        end;
        sound := Ord(sfx_keyup);
      end;

    Ord(SPR_CKYY): // Key_Yellow
      begin
        if not player.keys[Ord(key_yellow)] then
          TInterRoutines.P_SetMessage(player, THereticTexts.TXT_GOTYELLOWKEY);
        TInterLocalRoutines.P_GiveKey(player, key_yellow);
        if TGameSession.NetGame then
        begin
          if special.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(special.special, @special.args, toucher);
            special.special := 0;
          end;
          exit;
        end;
        sound := Ord(sfx_keyup);
      end;

    Ord(SPR_AKYY): // Key_Green
      begin
      if not player.keys[Ord(key_green)] then
        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_GOTGREENKEY);
        TInterLocalRoutines.P_GiveKey(player, key_green);
        if TGameSession.NetGame then
        begin
          if special.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(special.special, @special.args, toucher);
            special.special := 0;
          end;
          exit;
        end;
        sound := Ord(sfx_keyup);
      end;

    // Artifacts
    Ord(SPR_PTN2): // Arti_HealingPotion
      begin
        if TInterRoutines.P_GiveArtifact(player, arti_health, special) then
        begin
          TInterRoutines.P_SetMessage(player, THereticTexts.TXT_ARTIHEALTH);
          if special.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(special.special, @special.args, toucher);
            special.special := 0;
          end;
          TInterLocalRoutines.P_SetDormantArtifact(special);
        end;
        exit;
      end;

    Ord(SPR_SOAR): // Arti_Fly
      begin
        if TInterRoutines.P_GiveArtifact(player, arti_fly, special) then
        begin
          TInterRoutines.P_SetMessage(player, THereticTexts.TXT_ARTIFLY);
          if special.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(special.special, @special.args, toucher);
            special.special := 0;
          end;
          TInterLocalRoutines.P_SetDormantArtifact(special);
        end;
        exit;
      end;

    Ord(SPR_INVU): // Arti_Invulnerability
      begin
        if TInterRoutines.P_GiveArtifact(player, arti_invulnerability, special) then
        begin
          TInterRoutines.P_SetMessage(player, THereticTexts.TXT_ARTIINVULNERABILITY);
          if special.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(special.special, @special.args, toucher);
            special.special := 0;
          end;
          TInterLocalRoutines.P_SetDormantArtifact(special);
        end;
        exit;
      end;

    Ord(SPR_PWBK): // Arti_TomeOfPower
      begin
        if TInterRoutines.P_GiveArtifact(player, arti_tomeofpower, special) then
        begin
          TInterRoutines.P_SetMessage(player, THereticTexts.TXT_ARTITOMEOFPOWER);
          if special.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(special.special, @special.args, toucher);
            special.special := 0;
          end;
          TInterLocalRoutines.P_SetDormantArtifact(special);
        end;
        exit;
      end;

    Ord(SPR_INVS): // Arti_Invisibility
      begin
        if TInterRoutines.P_GiveArtifact(player, arti_invisibility, special) then
        begin
          TInterRoutines.P_SetMessage(player, THereticTexts.TXT_ARTIINVISIBILITY, false);
          if special.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(special.special, @special.args, toucher);
            special.special := 0;
          end;
          TInterLocalRoutines.P_SetDormantArtifact(special);
        end;
        exit;
      end;

    Ord(SPR_EGGC): // Arti_Egg
      begin
        if TInterRoutines.P_GiveArtifact(player, arti_egg, special) then
        begin
          TInterRoutines.P_SetMessage(player, THereticTexts.TXT_ARTIEGG, false);
          if special.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(special.special, @special.args, toucher);
            special.special := 0;
          end;
          TInterLocalRoutines.P_SetDormantArtifact(special);
        end;
        exit;
      end;

    Ord(SPR_SPHL): // Arti_SuperHealth
      begin
        if TInterRoutines.P_GiveArtifact(player, arti_superhealth, special) then
        begin
          TInterRoutines.P_SetMessage(player, THereticTexts.TXT_ARTISUPERHEALTH, false);
          if special.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(special.special, @special.args, toucher);
            special.special := 0;
          end;
          TInterLocalRoutines.P_SetDormantArtifact(special);
        end;
        exit;
      end;

    Ord(SPR_TRCH): // Arti_Torch
      begin
        if TInterRoutines.P_GiveArtifact(player, arti_torch, special) then
        begin
          TInterRoutines.P_SetMessage(player, THereticTexts.TXT_ARTITORCH);
          if special.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(special.special, @special.args, toucher);
            special.special := 0;
          end;
          TInterLocalRoutines.P_SetDormantArtifact(special);
        end;
        exit;
      end;

    Ord(SPR_FBMB): // Arti_FireBomb
      begin
        if TInterRoutines.P_GiveArtifact(player, arti_firebomb, special) then
        begin
          TInterRoutines.P_SetMessage(player, THereticTexts.TXT_ARTIFIREBOMB);
          if special.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(special.special, @special.args, toucher);
            special.special := 0;
          end;
          TInterLocalRoutines.P_SetDormantArtifact(special);
        end;
        exit;
      end;

    Ord(SPR_ATLP): // Arti_Teleport
      begin
        if TInterRoutines.P_GiveArtifact(player, arti_teleport, special) then
        begin
          TInterRoutines.P_SetMessage(player, THereticTexts.TXT_ARTITELEPORT);
          if special.special <> 0 then
          begin
            TUdmfSpecRoutines.P_ExecuteActorSpecial(special.special, @special.args, toucher);
            special.special := 0;
          end;
          TInterLocalRoutines.P_SetDormantArtifact(special);
        end;
        exit;
      end;

    // Ammo
    Ord(SPR_AMG1): // Ammo_GoldWandWimpy
      begin
        if not TInterLocalRoutines.P_GiveAmmo(player, am_goldwand, special.health) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_AMMOGOLDWAND1);
      end;

    Ord(SPR_AMG2): // Ammo_GoldWandHefty
      begin
        if not TInterLocalRoutines.P_GiveAmmo(player, am_goldwand, special.health) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_AMMOGOLDWAND2);
      end;

    Ord(SPR_AMM1): // Ammo_MaceWimpy
      begin
        if not TInterLocalRoutines.P_GiveAmmo(player, am_mace, special.health) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_AMMOMACE1);
      end;

    Ord(SPR_AMM2): // Ammo_MaceHefty
      begin
        if not TInterLocalRoutines.P_GiveAmmo(player, am_mace, special.health) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_AMMOMACE2);
      end;

    Ord(SPR_AMC1): // Ammo_CrossbowWimpy
      begin
        if not TInterLocalRoutines.P_GiveAmmo(player, am_crossbow, special.health) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_AMMOCROSSBOW1);
      end;

    Ord(SPR_AMC2): // Ammo_CrossbowHefty
      begin
        if not TInterLocalRoutines.P_GiveAmmo(player, am_crossbow, special.health) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_AMMOCROSSBOW2);
      end;

    Ord(SPR_AMB1): // Ammo_BlasterWimpy
      begin
        if not TInterLocalRoutines.P_GiveAmmo(player, am_blaster, special.health) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_AMMOBLASTER1);
      end;

    Ord(SPR_AMB2): // Ammo_BlasterHefty
      begin
        if not TInterLocalRoutines.P_GiveAmmo(player, am_blaster, special.health) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_AMMOBLASTER2);
      end;

    Ord(SPR_AMS1): // Ammo_SkullRodWimpy
      begin
        if not TInterLocalRoutines.P_GiveAmmo(player, am_skullrod, special.health) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_AMMOSKULLROD1);
      end;

    Ord(SPR_AMS2): // Ammo_SkullRodHefty
      begin
        if not TInterLocalRoutines.P_GiveAmmo(player, am_skullrod, special.health) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_AMMOSKULLROD2);
      end;

    Ord(SPR_AMP1): // Ammo_PhoenixRodWimpy
      begin
        if not TInterLocalRoutines.P_GiveAmmo(player, am_phoenixrod, special.health) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_AMMOPHOENIXROD1);
      end;

    Ord(SPR_AMP2): // Ammo_PhoenixRodHefty
      begin
        if not TInterLocalRoutines.P_GiveAmmo(player, am_phoenixrod, special.health) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_AMMOPHOENIXROD2);
      end;

    // Weapons
    Ord(SPR_WMCE): // Weapon_Mace
      begin
        if not TInterLocalRoutines.P_GiveWeapon(player, wp_mace) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_WPNMACE);
        sound := Ord(sfx_wpnup);
      end;

    Ord(SPR_WBOW): // Weapon_Crossbow
      begin
        if not TInterLocalRoutines.P_GiveWeapon(player, wp_crossbow) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_WPNCROSSBOW);
        sound := Ord(sfx_wpnup);
      end;

    Ord(SPR_WBLS): // Weapon_Blaster
      begin
        if not TInterLocalRoutines.P_GiveWeapon(player, wp_blaster) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_WPNBLASTER);
        sound := Ord(sfx_wpnup);
      end;

    Ord(SPR_WSKL): // Weapon_SkullRod
      begin
        if not TInterLocalRoutines.P_GiveWeapon(player, wp_skullrod) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_WPNSKULLROD);
        sound := Ord(sfx_wpnup);
      end;

    Ord(SPR_WPHX): // Weapon_PhoenixRod
      begin
        if not TInterLocalRoutines.P_GiveWeapon(player, wp_phoenixrod) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_WPNPHOENIXROD);
        sound := Ord(sfx_wpnup);
      end;

    Ord(SPR_WGNT): // Weapon_Gauntlets
      begin
        if not TInterLocalRoutines.P_GiveWeapon(player, wp_gauntlets) then
          exit;

        TInterRoutines.P_SetMessage(player, THereticTexts.TXT_WPNGAUNTLETS);
        sound := Ord(sfx_wpnup);
      end;
    else
      I_Error('P_SpecialThing(): Unknown gettable thing');
  end;

  if special.flags and MF_COUNTITEM <> 0 then
    inc(player.itemcount);

  if special.special <> 0 then
  begin
    TUdmfSpecRoutines.P_ExecuteActorSpecial(special.special, @special.args, toucher);
    special.special := 0;
  end;

  if (TGameSession.DeathMatch <> 0) and respawn and (special.flags and MF_DROPPED = 0) then
    TSpecialRespawnRoutines.P_HideSpecialThing(special)
  else
    TMobjBaseRoutines.P_RemoveMobj(special);

  player.bonuscount := player.bonuscount + BONUSADD;

  if player = @TGameSession.Players[TGameSession.ConsolePlayer] then
  begin
    TSoundRoutines.S_StartSound(nil, sound);
    //SB_PaletteFlash; // JVAL Check
  end;
end;

//==============================================================================
//
// P_KillMobj
//
//==============================================================================
class procedure TInterLocalRoutines.P_KillMobj(source: Pmobj_t; target: Pmobj_t);
var
  item: integer;
  gibhealth: integer;
  zpos: integer;
begin
  target.flags := target.flags and not (MF_SHOOTABLE or MF_FLOAT or MF_SKULLFLY);
  if target.flags3_ex and MF3_EX_NOGRAVITYDEATH = 0 then
    target.flags := target.flags and not MF_NOGRAVITY;

  target.flags3_ex := target.flags3_ex and not MF3_EX_BOUNCE;

  target.flags := target.flags or (MF_CORPSE or MF_DROPOFF);
  target.flags2 := target.flags2 and not MF2_PASSMOBJ;
  target.height := TDelphiRoutines._SHR(target.height, 2);

  TUdmfSpecRoutines.P_ExecuteActorSpecial(target.special, @target.args, target);

  if (source <> nil) and (source.player <> nil) then
  begin
    // count for intermission
    if target.flags and MF_COUNTKILL <> 0 then
      Pplayer_t(source.player).killcount := Pplayer_t(source.player).killcount + 1;

    if target.player <> nil then
    begin // Frag stuff
      if target = source then // Self-frag
        Pplayer_t(source.player).frags[TDelphiRoutines.pDiff(target.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] :=
          Pplayer_t(source.player).frags[TDelphiRoutines.pDiff(target.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] - 1
      else
      begin
        Pplayer_t(source.player).frags[TDelphiRoutines.pDiff(target.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] :=
          Pplayer_t(source.player).frags[TDelphiRoutines.pDiff(target.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] + 1;
        if source.player = @TGameSession.Players[TGameSession.ConsolePlayer] then
          TSoundRoutines.S_StartSound(nil, Ord(sfx_gfrag));
        if Pplayer_t(source.player).chickenTics <> 0 then // Make a super chicken
          TInterRoutines.P_GivePower(source.player, Ord(pw_weaponlevel2));
      end;
    end;
  end
  else if not TGameSession.NetGame and (target.flags and MF_COUNTKILL <> 0) then
  begin
    // count all monster deaths,
    // even those caused by other monsters
    TGameSession.Players[0].killcount := TGameSession.Players[0].killcount + 1;
  end;

  if target.player <> nil then
  begin
    // count environment kills against you
    if source = nil then
      Pplayer_t(target.player).frags[TDelphiRoutines.pDiff(target.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] :=
        Pplayer_t(target.player).frags[TDelphiRoutines.pDiff(target.player, @TGameSession.Players[0], SizeOf(TGameSession.Players[0]))] - 1;

    target.flags := target.flags and not MF_SOLID;
    target.flags2 := target.flags2 and not MF2_FLY;
    Pplayer_t(target.player).powers[Ord(pw_flight)] := 0;
    Pplayer_t(target.player).powers[Ord(pw_weaponlevel2)] := 0;
    Pplayer_t(target.player).playerstate := PST_DEAD;
    if Pplayer_t(target.player).attacker <> nil then
    begin
      Pplayer_t(target.player).attackerx := Pplayer_t(target.player).attacker.x;
      Pplayer_t(target.player).attackery := Pplayer_t(target.player).attacker.y;
    end;
    TPspriteRoutines.P_DropWeapon(target.player);
    if target.flags2 and MF2_FIREDAMAGE <> 0 then
    begin // Player flame death
      TMobjBaseRoutines.P_SetMobjState(target, S_PLAY_FDTH1);
      //S_StartSound(target, sfx_hedat1); // Burn sound
      exit;
    end;

    if (target.player = @TGameSession.Players[TGameSession.ConsolePlayer]) and (TAutomapRoutines.amstate = am_only) then
    begin
      // don't die in auto map,
      // switch view prior to dying
      TAutomapRoutines.amstate := am_inactive;
      TAutomapRoutines.AM_Stop;
    end;

  end;

  gibhealth := target.info.gibhealth;
  if gibhealth >= 0 then
    gibhealth := -(target.info.spawnhealth div 2);

  if (target.health < gibhealth) and (target.info.xdeathstate <> 0) then
    TMobjBaseRoutines.P_SetMobjState(target, statenum_t(target.info.xdeathstate))
  else
    TMobjBaseRoutines.P_SetMobjState(target, statenum_t(target.info.deathstate));
  target.tics := target.tics - (TEngineRandomRoutines.P_Random and 3);

//  if target.tics < 1 then
//    target.tics := 1;
  if target.player <> nil then    // JVAL: Script Events
    TScriptMainRoutines.PS_EventPlayerDied(TDelphiRoutines.pDiff(@TGameSession.Players[0], target.player, SizeOf(player_t)), source);
  TScriptMainRoutines.PS_EventActorDied(target, source); // JVAL: Script Events

  // Drop stuff.
  // This determines the kind of object spawned
  // during the death frame of a thing.

  if target.info.dropitem > 0 then
    item := target.info.dropitem
  else
    item := 0;

// JVAL: Check if dropitem is set to drop a custom item.
  if target.flags2_ex and MF2_EX_CUSTOMDROPITEM <> 0 then
    item := target.dropitem;

// JVAL: 20200301 - Fix P_SpawnDroppedMobj() bug
  if item <= 0 then
    Exit;

  if target.flags4_ex and MF4_EX_ABSOLUTEDROPITEMPOS <> 0 then
    P_SpawnDroppedMobj(target.x, target.y, target.z, item)
  else if Psubsector_t(target.subsector).sector.midsec >= 0 then // JVAL: 3d Floors
  begin
    zpos := T3dFloorRoutines.P_3dFloorHeight(target);
    P_SpawnDroppedMobj(target.x, target.y, zpos, item)
  end
  else
    P_SpawnDroppedMobj(target.x, target.y, ONFLOORZ, item);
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
class procedure TInterGameRules.DamageMobj(target, inflictor, source: Pmobj_t; damage: integer);
var
  ang: angle_t;
  saved: integer;
  player: Pplayer_t;
  thrust: fixed_t;
  mass: integer;
  ignore: boolean;
begin
  if target.flags and MF_SHOOTABLE = 0 then
  begin
  // 29/9/2009 JVAL: Display a warning message for debugging
    I_DevWarning('P_DamageMobj(): Trying to damage unshootable mobj "%s"'#13#10, [target.info.name]);
    exit; // shouldn't happen...
  end;

  // JVAL: Invulnerable monsters
  if target.flags_ex and MF_EX_INVULNERABLE <> 0 then
    exit;

  if target.flags2_ex and MF2_EX_NODAMAGE <> 0 then
    exit;

  if target.health <= 0 then
    exit;

  if target.flags and MF_SKULLFLY <> 0 then
  begin
   // Minotaur is invulnerable during charge attack
    if target._type = Ord(MT_MINOTAUR) then
      exit;

    target.momx := 0;
    target.momy := 0;
    target.momz := 0;
  end;

  if not TInteractionRoutines.P_DamageFlagFilter(target, inflictor, damage) then
    exit;

  player := target.player;
  if (player <> nil) and (TGameSession.GameSkill = sk_baby) then
    damage := TDelphiRoutines._SHR1(damage); // take half damage in trainer mode

  // Special damage types
  if inflictor <> nil then
  begin
    case inflictor._type of
      Ord(MT_EGGFX):
        begin
          if player <> nil then
            TInterLocalRoutines.P_ChickenMorphPlayer(player)
          else
            TInterLocalRoutines.P_ChickenMorph(target);
          exit; // Always return
        end;
      Ord(MT_WHIRLWIND):
        begin
          TInterLocalRoutines.P_TouchWhirlwind(target);
          exit;
        end;
      Ord(MT_MINOTAUR):
        begin
          if inflictor.flags and MF_SKULLFLY <> 0 then
          begin // Slam only when in charge mode
            TMinotaurSlamRoutines.P_MinotaurSlam(inflictor, target);
            exit;
          end;
        end;
      Ord(MT_MACEFX4): // Death ball
        begin
          if (target.flags2 and MF2_BOSS = 0) and (target._type <> Ord(MT_HEAD)) then
          begin // Don't allow cheap boss kills
            if target.player <> nil then
            begin // Player specific checks
              // Can't hurt invulnerable players
              if Pplayer_t(target.player).powers[Ord(pw_invulnerability)] = 0 then
              begin
                if TInterLocalRoutines.P_AutoUseChaosDevice(target.player) then
                begin // Player was saved using chaos device
                  exit;
                end;
                damage := 10000; // Something's gonna die
              end;
            end;
          end;
        end;
      Ord(MT_PHOENIXFX2): // Flame thrower
        begin
          if (target.player <> nil) and (TEngineRandomRoutines.P_Random < 128) then
          // Freeze player for a bit
            target.reactiontime := target.reactiontime + 4;
        end;
      Ord(MT_RAINPLR1), // Rain missiles
      Ord(MT_RAINPLR2),
      Ord(MT_RAINPLR3),
      Ord(MT_RAINPLR4):
        begin
          if target.flags2 and MF2_BOSS <> 0 then
          // Decrease damage for bosses
            damage := (TEngineRandomRoutines.P_Random and 7) + 1;
        end;
      Ord(MT_HORNRODFX2),
      Ord(MT_PHOENIXFX1):
        begin
          if (target._type = Ord(MT_SORCERER2)) and (TEngineRandomRoutines.P_Random < 96) then
          begin // D'Sparil teleports away
            THereticMonsterActions.P_DSparilTeleport(target);
            exit;
          end;
        end;
      Ord(MT_BLASTERFX1),
      Ord(MT_RIPPER):
        begin
          if target._type = Ord(MT_HEAD) then
          begin // Less damage to Ironlich bosses
            damage := TEngineRandomRoutines.P_Random and 1;
            if damage = 0 then
              exit;
          end;
        end;
    end;

    if target.flags_ex and MF_EX_FIRERESIST <> 0 then
    begin
      if damage > 1 then
        damage := TDelphiRoutines._SHR1(damage);
    end;
  end;

  // Some close combat weapons should not
  // inflict thrust and push the victim out of reach,
  // thus kick away unless using the chainsaw.
  if (inflictor <> nil) and (target.flags and MF_NOCLIP = 0) and
    ((source = nil) or (source.player = nil) or (Pplayer_t(source.player).readyweapon <> wp_gauntlets)) and
    (inflictor.flags2 and MF2_NODMGTHRUST = 0) then
  begin
    ang := TRendererMain.R_PointToAngle2(inflictor.x, inflictor.y, target.x, target.y);

    mass := target.mass;
    if mass = 0 then
    begin
      I_DevWarning('P_DamageMobj(): Target (%s) mass is zero'#13#10, [target.info.name]);
      thrust := 0;
    end
    else
      thrust := (damage * (FRACUNIT shr 3) * 150) div mass;

    // make fall forwards sometimes
    if (damage < 40) and (damage > target.health) and
       (target.z - inflictor.z > 64 * FRACUNIT) and ((TEngineRandomRoutines.P_Random and 1) <> 0) then
    begin
      ang := ang + ANG180;
      thrust := thrust * 4;
    end;

{$IFDEF FPC}
    ang := TDelphiRoutines._SHRW(ang, ANGLETOFINESHIFT);
{$ELSE}
    ang := ang shr ANGLETOFINESHIFT;
{$ENDIF}
    if (source <> nil) and (source.player <> nil) and (source = inflictor) and
       (Pplayer_t(source.player).powers[Ord(pw_weaponlevel2)] <> 0) and
       (Pplayer_t(source.player).readyweapon = wp_staff) then
    begin
      // Staff power level 2
      target.momx := target.momx + TEngineFixedRoutines.FixedMul(10 * FRACUNIT, TEngineTableRoutines.finecosine[ang]);
      target.momy := target.momy + TEngineFixedRoutines.FixedMul(10 * FRACUNIT, TEngineTableRoutines.finesine[ang]);
      if target.flags and MF_NOGRAVITY = 0 then
        target.momz := target.momz + 5 * FRACUNIT;
    end
    else
    begin
      target.momx := target.momx + TEngineFixedRoutines.FixedMul(thrust, TEngineTableRoutines.finecosine[ang]);
      target.momy := target.momy + TEngineFixedRoutines.FixedMul(thrust, TEngineTableRoutines.finesine[ang]);
    end;
  end;

  // player specific
  if player <> nil then
  begin
    // Below certain threshold,
    // ignore damage in GOD mode, or with INVUL power.
    if (damage < 1000) and
       ((player.cheats and CF_GODMODE <> 0) or (player.powers[Ord(pw_invulnerability)] <> 0)) then
      exit;

    if player.armortype <> 0 then
    begin
      if player.armortype = 1 then
        saved := damage div 2
      else
        saved := damage div 2 + damage div 4;

      if player.armorpoints <= saved then
      begin
        // armor is used up
        saved := player.armorpoints;
        player.armortype := 0;
      end;
      player.armorpoints := player.armorpoints - saved;
      damage := damage - saved;
    end;

    if (damage >= player.health) and
       ((TGameSession.GameSkill = sk_baby) or (TGameSession.DeathMatch <> 0)) and
       (player.chickenTics = 0) then
     // Try to use some inventory health
      TPlayerArtifactRoutines.P_AutoUseHealth(player, damage - player.health + 1);

    player.health := player.health - damage;  // mirror mobj health here for Dave
    if player.health < 0 then
      player.health := 0;

    player.attacker := source;
    player.damagecount := player.damagecount + damage;  // add damage after armor / invuln

    if player.damagecount > 100 then
      player.damagecount := 100;  // teleport stomp does 10k points...

    if player = @TGameSession.Players[TGameSession.ConsolePlayer] then
    begin
      // SB_PaletteFlash; // JVAL: check
    end;
  end;

  // do the damage
  target.health := target.health - damage;
  if target.health <= 0 then
  begin
    target.special1 := damage;

    // Make sure players get frags for chain-reaction kills
    if (target._type = Ord(MT_POD)) and (source <> nil) and (source._type <> Ord(MT_POD)) then
      target.target := source;

    if (player <> nil) and (inflictor <> nil) and (player.chickenTics = 0) then
    begin // Check for flame death
      if (inflictor.flags2 and MF2_FIREDAMAGE <> 0) or
         ((inflictor._type = Ord(MT_PHOENIXFX1)) and (target.health > -50) and (damage > 25)) then
        target.flags2 := target.flags2 or MF2_FIREDAMAGE;
    end;

    TInterLocalRoutines.P_KillMobj(source, target);
    TObituaryRoutines.P_Obituary(target, inflictor, source);
    exit;
  end;

  if (TEngineRandomRoutines.P_Random < target.painchance) and
     ((target.flags and MF_SKULLFLY) = 0) then
  begin
    target.flags := target.flags or MF_JUSTHIT; // fight back!
    TMobjBaseRoutines.P_SetMobjState(target, statenum_t(target.info.painstate));
  end;

  target.reactiontime := 0; // we're awake now...

  if ((target.threshold = 0) or (target.flags4_ex and MF4_EX_NOTHRESHOLD <> 0)) and
     (source <> nil) and
     (source.flags2 and MF2_BOSS = 0) and
     (source.flags4_ex and MF4_EX_DMGIGNORED = 0) and
     not ((target._type = Ord(MT_SORCERER2)) and (source._type = Ord(MT_WIZARD))) then
  begin
    // if not intent on another player,
    // chase after this one
    if TGameRoutines.G_PlayingEngineVersion >= VERSION207 then
      ignore := TFriendRoutines.P_BothFriends(target, source) or TCommonFriendActions.P_InfightingImmune(target, source)
    else
      ignore := false;

    if (target.flags2_ex and MF2_EX_DONTINFIGHTMONSTERS = 0) and not ignore then
    begin
      target.target := source;
      target.threshold := BASETHRESHOLD;
      if (target.state = @TInfoRoutines.states[target.info.spawnstate]) and
         (target.info.seestate <> Ord(S_NULL)) then
        TMobjBaseRoutines.P_SetMobjState(target, statenum_t(target.info.seestate));
    end;
  end;
end;

//==============================================================================
//
// P_SetMessage
//
//==============================================================================
class procedure TInterRoutines.P_SetMessage(player: Pplayer_t; const msg: string; ultmsg: boolean = false);
begin
  if (TInterLocalRoutines.ultimatemsg or (TMenuRoutines.showMessages = 0)) and not ultmsg then
    exit;

  player._message := ShortString(msg);
//  player.messageTics := MESSAGETICS;
//  BorderTopRefresh = true;
  if ultmsg then
    TInterLocalRoutines.ultimatemsg := true;
end;

//==============================================================================
//
// TInterGameRules.RepositionSpecial
//
//==============================================================================
class procedure TInterGameRules.RepositionSpecial(thing: Pmobj_t);
begin
  if thing._type = Ord(MT_WMACE) then
  begin // Do random mace placement
    THereticWeaponActions.P_RepositionMace(thing);
  end;
end;

//==============================================================================
//
// TInterGameRules.MaxPlayerHealth
//
//==============================================================================
class function TInterGameRules.MaxPlayerHealth(player: Pplayer_t): integer;
begin
  if player.chickenTics <> 0 then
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
class function TInterGameRules.GiveBody(player: Pplayer_t; num: integer): boolean;
begin
  result := false;
end;

end.

